class_name EndingScreen
extends Control

signal restart_requested
signal close_requested

@onready var title_label: Label = $Panel/Margin/VBox/Header/TitleLabel
@onready var badge_label: Label = $Panel/Margin/VBox/Header/BadgeLabel
@onready var date_label: Label = $Panel/Margin/VBox/Header/DateLabel
@onready var text_label: RichTextLabel = $Panel/Margin/VBox/Scroll/TextLabel
@onready var stats_label: Label = $Panel/Margin/VBox/StatsLabel
@onready var restart_button: Button = $Panel/Margin/VBox/Buttons/RestartButton
@onready var close_button: Button = $Panel/Margin/VBox/Buttons/CloseButton

const ENDING_IMAGES := {
	1: "res://assets/endings/ending_1_salvation.png",
	2: "res://assets/endings/ending_2_false_trail.png",
	3: "res://assets/endings/ending_3_timeout.png",
	4: "res://assets/endings/ending_4_horror.png",
	5: "res://assets/endings/ending_5_corruption.png",
	6: "res://assets/endings/ending_6_accidental_wipe.png",
}

const ENDING_MUSIC := {
	1: "res://assets/audio/music/ending_1_salvation.ogg",
	2: "res://assets/audio/music/ending_2_false_trail.ogg",
	3: "res://assets/audio/music/ending_3_timeout.ogg",
	4: "res://assets/audio/music/ending_4_horror.ogg",
	5: "res://assets/audio/music/ending_5_corruption.ogg",
	6: "res://assets/audio/music/ending_6_accidental_wipe.ogg",
}

@export var show_credits := false

const CREDIT_BLOCKS := [
	{
		"side": "left",
		"slot": 0,
		"text": "СОЗДАТЕЛИ\nИдея и сценарий: Никита Буд-Гусаим\nГлавный разработчик: Семен Рахлин\nПомощник разработчика: Евгений Ревенко\nСекретный гость: Михаил Юхнович",
	},
	{
		"side": "right",
		"slot": 0,
		"text": "В РОЛЯХ\nНик Будхайм: Никита Буд-Гусаим\nСаймон Раклин: Семен Рахлин\nМишель Юхнова: Михаил Юхнович\nЮджин Рейвенс: Евгений Ревенко\nМурка: Мурка\nКарлик: Евгений Ревенко\nПротивник в шахматах: Дмитрий Нестерук\nОчкарик: Евгений Ревенко",
	},
	{
		"side": "left",
		"slot": 1,
		"text": "ГОЛОСА И ТЕСТИРОВАНИЕ\nГолос Саймона: Семен Рахлин\nГолос Юджина: Евгений Ревенко\nТестирование: Секретный гость\nОсобая благодарность: Михаил Юхнович",
	},
]

const COLOR_SALVATION: String = "#00e676"
const COLOR_FALSE: String = "#ff5252"
const COLOR_TIMEOUT: String = "#ff1744"
const COLOR_HORROR: String = "#d50000"
const COLOR_CORRUPTION: String = "#ffd600"

var _full_text: String = ""
var _char_index: int = 0
var _typewriter_speed: float = 0.015
var _typewriter_timer: float = 0.0

var _newspaper_layer: MarginContainer = null
var _newspaper_rect: TextureRect = null
var _fs_close_btn: Button = null
var _fs_restart_btn: Button = null

var _black_curtain: ColorRect = null
var _flash_rect: ColorRect = null
var _nick_panel: PanelContainer = null
var _nick_text_label: Label = null
var _nick_prompt_label: Label = null
var _credits_layer: Control = null
var _credits_done_label: Label = null

var _music := AudioStreamPlayer.new()
var _sfx_players: Dictionary = {}
var _clock_player: AudioStreamPlayer = null
var _car_player: AudioStreamPlayer = null
var _key_player: AudioStreamPlayer = null
var _wav_cache: Dictionary = {}

var _waiting_for_click: bool = false
var _click_received: bool = false
var _can_restart: bool = false
var _sequence_id: int = 0


func _ready() -> void:
	visible = false
	_music.name = "EndingMusic"
	add_child(_music)
	hidden.connect(_music.stop)
	_build_newspaper_layout()
	_build_cinematic_layers()
	if restart_button:
		restart_button.pressed.connect(_on_restart_pressed)
	if close_button:
		close_button.pressed.connect(_on_close_pressed)


func _build_newspaper_layout() -> void:
	_newspaper_layer = MarginContainer.new()
	_newspaper_layer.name = "FullscreenNewspaper"
	_newspaper_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_newspaper_layer.add_theme_constant_override("margin_left", 0)
	_newspaper_layer.add_theme_constant_override("margin_top", 0)
	_newspaper_layer.add_theme_constant_override("margin_right", 0)
	_newspaper_layer.add_theme_constant_override("margin_bottom", 8)
	add_child(_newspaper_layer)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_newspaper_layer.add_child(vbox)

	_newspaper_rect = TextureRect.new()
	_newspaper_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_newspaper_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_newspaper_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_newspaper_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var feather_shader := Shader.new()
	feather_shader.code = """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float fx = smoothstep(0.0, 0.085, UV.x) * smoothstep(1.0, 0.915, UV.x);
	float fy = smoothstep(0.0, 0.065, UV.y) * smoothstep(1.0, 0.935, UV.y);
	float mask = fx * fy;
	c.a *= mask * mask;
	COLOR = c;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = feather_shader
	_newspaper_rect.material = mat
	vbox.add_child(_newspaper_rect)

	var btn_margin := MarginContainer.new()
	btn_margin.add_theme_constant_override("margin_right", 12)
	vbox.add_child(btn_margin)

	var btn_bar := HBoxContainer.new()
	btn_bar.alignment = BoxContainer.ALIGNMENT_END
	btn_bar.add_theme_constant_override("separation", 10)
	btn_margin.add_child(btn_bar)

	_fs_close_btn = Button.new()
	_fs_close_btn.text = "Осмотреть рабочий стол"
	_fs_close_btn.custom_minimum_size = Vector2(180, 26)
	_fs_close_btn.pressed.connect(_on_close_pressed)
	btn_bar.add_child(_fs_close_btn)

	_fs_restart_btn = Button.new()
	_fs_restart_btn.text = "Начать заново"
	_fs_restart_btn.custom_minimum_size = Vector2(150, 26)
	_fs_restart_btn.pressed.connect(_on_restart_pressed)
	btn_bar.add_child(_fs_restart_btn)


func _build_cinematic_layers() -> void:
	_credits_layer = Control.new()
	_credits_layer.name = "CreditsLayer"
	_credits_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_credits_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_credits_layer.z_index = 4
	add_child(_credits_layer)

	_credits_done_label = Label.new()
	_credits_done_label.text = "[ Нажмите в любом месте, чтобы вернуться в главное меню ]"
	_credits_done_label.visible = false
	_credits_done_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_credits_done_label.offset_left = 20.0
	_credits_done_label.offset_top = -34.0
	_credits_done_label.offset_right = 560.0
	_credits_done_label.offset_bottom = -10.0
	_credits_done_label.add_theme_font_size_override("font_size", 12)
	_credits_done_label.add_theme_color_override("font_color", Color(0.78, 0.80, 0.82, 0.9))
	_credits_layer.add_child(_credits_done_label)

	_black_curtain = ColorRect.new()
	_black_curtain.name = "BlackCurtain"
	_black_curtain.color = Color(0.0, 0.0, 0.0, 0.0)
	_black_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black_curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	_black_curtain.visible = false
	_black_curtain.z_index = 10
	add_child(_black_curtain)

	_nick_panel = PanelContainer.new()
	_nick_panel.name = "NickEndingDialogue"
	_nick_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_nick_panel.offset_left = -360.0
	_nick_panel.offset_top = -175.0
	_nick_panel.offset_right = 360.0
	_nick_panel.offset_bottom = -32.0
	_nick_panel.visible = false
	_nick_panel.z_index = 15
	_nick_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nsb := StyleBoxFlat.new()
	nsb.bg_color = Color(0.04, 0.04, 0.05, 0.94)
	nsb.border_width_left = 2
	nsb.border_width_top = 2
	nsb.border_width_right = 2
	nsb.border_width_bottom = 2
	nsb.border_color = Color(0.55, 0.56, 0.60, 1.0)
	nsb.content_margin_left = 18
	nsb.content_margin_top = 12
	nsb.content_margin_right = 18
	nsb.content_margin_bottom = 10
	_nick_panel.add_theme_stylebox_override("panel", nsb)
	add_child(_nick_panel)

	var nvbox := VBoxContainer.new()
	nvbox.add_theme_constant_override("separation", 6)
	nvbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nick_panel.add_child(nvbox)

	var speaker := Label.new()
	speaker.text = "НИК БУДХАЙМ"
	speaker.add_theme_font_size_override("font_size", 11)
	speaker.add_theme_color_override("font_color", Color(0.58, 0.78, 0.95, 1.0))
	nvbox.add_child(speaker)

	_nick_text_label = Label.new()
	_nick_text_label.text = ""
	_nick_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_nick_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_nick_text_label.add_theme_font_size_override("font_size", 14)
	_nick_text_label.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95, 1.0))
	nvbox.add_child(_nick_text_label)

	_nick_prompt_label = Label.new()
	_nick_prompt_label.text = "[клик: далее]"
	_nick_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_nick_prompt_label.add_theme_font_size_override("font_size", 11)
	_nick_prompt_label.add_theme_color_override("font_color", Color(0.68, 0.70, 0.75, 1.0))
	_nick_prompt_label.visible = false
	nvbox.add_child(_nick_prompt_label)

	_flash_rect = ColorRect.new()
	_flash_rect.name = "FlashRect"
	_flash_rect.color = Color(1.0, 1.0, 1.0, 0.0)
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.visible = false
	_flash_rect.z_index = 30
	add_child(_flash_rect)


func _load_ending_texture(res_path: String) -> Texture2D:
	if res_path.is_empty():
		return null
	if ResourceLoader.exists(res_path):
		var loaded := load(res_path) as Texture2D
		if loaded != null:
			return loaded
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


func _load_wav(res_path: String) -> AudioStream:
	if _wav_cache.has(res_path):
		return _wav_cache[res_path]
	var stream: AudioStream = null
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		stream = AudioStreamWAV.load_from_file(abs_path)
	if stream == null and ResourceLoader.exists(res_path):
		stream = load(res_path) as AudioStream
	_wav_cache[res_path] = stream
	return stream


func _play_wav_once(res_path: String, volume_db: float = 0.0) -> AudioStreamPlayer:
	if DisplayServer.get_name() == "headless":
		return null
	var stream := _load_wav(res_path)
	if stream == null:
		return null
	var p: AudioStreamPlayer = _sfx_players.get(res_path, null)
	if p == null:
		p = AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_players[res_path] = p
	p.stream = stream
	p.volume_db = volume_db
	p.play(0.0)
	return p


func _start_room_ambience() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _clock_player == null:
		_clock_player = AudioStreamPlayer.new()
		_clock_player.bus = "Master"
		add_child(_clock_player)
	var tick_stream := _load_wav("res://assets/audio/clock_tick.wav")
	if tick_stream:
		if tick_stream is AudioStreamWAV:
			(tick_stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			(tick_stream as AudioStreamWAV).loop_end = int(tick_stream.get_length() * 44100.0)
		_clock_player.stream = tick_stream
		_clock_player.volume_db = -22.0
		_clock_player.play()

	if _car_player == null:
		_car_player = AudioStreamPlayer.new()
		_car_player.bus = "Master"
		add_child(_car_player)
	var car_stream := _load_wav("res://assets/audio/distant_car.wav")
	if car_stream:
		_car_player.stream = car_stream
		_car_player.volume_db = -26.0
		_car_player.play()


func _stop_room_ambience() -> void:
	if _clock_player and _clock_player.playing:
		_clock_player.stop()
	if _car_player and _car_player.playing:
		_car_player.stop()


func _stop_laptop_hum() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("stop_ambient"):
		am.call("stop_ambient")


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var clicked := false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked = true
	elif event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER):
		clicked = true

	if not clicked:
		return

	if _waiting_for_click:
		_click_received = true
		get_viewport().set_input_as_handled()
	elif _can_restart:
		_can_restart = false
		get_viewport().set_input_as_handled()
		_on_restart_pressed()


func _wait_for_click(seq_id: int) -> bool:
	_waiting_for_click = true
	_click_received = false
	if _nick_prompt_label:
		_nick_prompt_label.visible = true
	while not _click_received and is_inside_tree() and seq_id == _sequence_id:
		await get_tree().process_frame
	_waiting_for_click = false
	if _nick_prompt_label:
		_nick_prompt_label.visible = false
	return is_inside_tree() and seq_id == _sequence_id


func _type_nick_text(target_text: String, append_mode: bool, char_delay: float, seq_id: int, play_clicks: bool = true) -> bool:
	var prefix := ""
	if append_mode and not _nick_text_label.text.is_empty():
		prefix = _nick_text_label.text + "\n"
	else:
		_nick_text_label.text = ""

	for i in range(target_text.length()):
		if not is_inside_tree() or seq_id != _sequence_id:
			return false
		_nick_text_label.text = prefix + target_text.substr(0, i + 1)
		var ch := target_text[i]
		if play_clicks and ch != " " and ch != "\n" and i % 2 == 0:
			_play_wav_once("res://assets/audio/key_click.wav", -18.0)
		await get_tree().create_timer(char_delay).timeout
	return is_inside_tree() and seq_id == _sequence_id


func _process(delta: float) -> void:
	if not visible or _char_index >= _full_text.length():
		return
	
	_typewriter_timer -= delta
	if _typewriter_timer <= 0.0:
		_typewriter_timer = _typewriter_speed
		_char_index = mini(_char_index + 3, _full_text.length())
		text_label.text = _full_text.substr(0, _char_index)


func display_ending(ending_id: int, details: Dictionary = {}) -> void:
	visible = true
	_music.stop()
	_sequence_id += 1
	var seq_id := _sequence_id
	_waiting_for_click = false
	_click_received = false
	_can_restart = false
	if _credits_done_label:
		_credits_done_label.visible = false
	for child in _credits_layer.get_children():
		if child != _credits_done_label:
			child.queue_free()

	var allow_close := not (ending_id in [4, 5, 6])
	if close_button:
		close_button.visible = allow_close
	if _fs_close_btn:
		_fs_close_btn.visible = allow_close

	var tex := _load_ending_texture(str(ENDING_IMAGES.get(ending_id, "")))
	if _newspaper_rect and _newspaper_layer:
		_newspaper_rect.texture = tex
		_newspaper_rect.scale = Vector2.ONE
		_newspaper_rect.pivot_offset = _newspaper_rect.size * 0.5
		_newspaper_layer.visible = (tex != null)
	var panel := get_node_or_null("Panel") as Control
	if panel:
		panel.visible = (tex == null)

	var point_name: String = str(details.get("point", "Не указана"))
	date_label.text = "02.10.2009 03:41 // ДЕТЕКТИВ: НИК БУДХАЙМ (NICK BUDHEIM)"
	
	match ending_id:
		1: # SALVATION
			badge_label.text = "[ ДЕЛО ЗАКРЫТО: ЗАЛОЖНИЦА СПАСЕНА ]"
			badge_label.modulate = Color(COLOR_SALVATION)
			title_label.text = "КОНЦОВКА 1: ГЕРОЙ НОЧИ"
			_full_text = "03:41: Спецназ полиции штурмовал Склад № 3 в Северной промзоне."
			stats_label.text = "Итоговая оценка: ОТЛИЧНО (Идеальный исход) | Цель: %s" % point_name
		2: # FALSE_TRAIL
			badge_label.text = "[ ОПЕРАТИВНЫЙ ПРОВАЛ: ЛОЖНЫЙ СЛЕД ]"
			badge_label.modulate = Color(COLOR_FALSE)
			title_label.text = "КОНЦОВКА 2: РОКОВАЯ ОШИБКА"
			_full_text = "03:41: Оперативная группа штурмовала адрес: «%s»." % point_name
			stats_label.text = "Итоговая оценка: ПРОВАЛ РАССЛЕДОВАНИЯ | Ошибочная цель: %s" % point_name
		3: # TIMEOUT
			badge_label.text = "[ ОПЕРАТИВНЫЙ ТУПИК: ВРЕМЯ ИСТЕКЛО ]"
			badge_label.modulate = Color(COLOR_TIMEOUT)
			title_label.text = "КОНЦОВКА 3: ОПОЗДАНИЕ"
			_full_text = "03:41: 60 секунд истекли."
			stats_label.text = "Итоговая оценка: НЕУДАЧА (Превышен лимит времени)"
		4: # HORROR
			badge_label.text = "[ ЧРЕЗВЫЧАЙНОЕ ПРОИСШЕСТВИЕ: НЕЗВАНЫЙ ГОСТЬ ]"
			badge_label.modulate = Color(COLOR_HORROR)
			title_label.text = "КОНЦОВКА 4: НЕЗВАНЫЙ ГОСТЬ"
			_full_text = "Юджин Рейвенс выследил домашний адрес криминалиста по сетевому сигналу ноутбука."
			stats_label.text = "Итоговая оценка: КРИТИЧЕСКИЙ ПРОВАЛ (Нападение Юджина Рейвенса)"
		5: # CORRUPTION
			badge_label.text = "[ ДЕЛО СДАНО В АРХИВ: СДЕЛКА С ДЬЯВОЛОМ ]"
			badge_label.modulate = Color(COLOR_CORRUPTION)
			title_label.text = "КОНЦОВКА 5: СДЕЛКА С ДЬЯВОЛОМ"
			_full_text = "03:41: Ключ от банковской ячейки № 442 со $100 000 наличными забран, улики уничтожены."
			stats_label.text = "Итоговая оценка: КОРРУПЦИОННЫЙ ИСХОД (Улики стёрты)"
		6: # ACCIDENTAL_WIPE
			badge_label.text = "[ СИСТЕМА ЗАБЛОКИРОВАНА: ДИСК УНИЧТОЖЕН ]"
			badge_label.modulate = Color(COLOR_FALSE)
			title_label.text = "КОНЦОВКА 6: ПРОВАЛ (СЛУЧАЙНОЕ СТИРАНИЕ)"
			_full_text = "Команда 'wipe --force' выполнена до завершения расследования."
			stats_label.text = "Итоговая оценка: ПРОИГРЫШ (Доступ заблокирован, улики потеряны)"
		_:
			badge_label.text = "[ РАССЛЕДОВАНИЕ ЗАВЕРШЕНО ]"
			title_label.text = "ФИНАЛ РАССЛЕДОВАНИЯ"
			_full_text = "Материалы дела переданы в архив."
			stats_label.text = ""

	_char_index = 0
	_typewriter_timer = 0.0
	text_label.text = ""

	var is_test_mode: bool = DisplayServer.get_name() == "headless" or (get_tree() != null and bool(get_tree().root.get_meta("is_test", false)))
	if is_test_mode:
		if _black_curtain:
			_black_curtain.visible = false
		return

	if ending_id == 4:
		_run_ending_4_cinematic(seq_id)
	elif ending_id in [1, 2, 3, 5, 6]:
		_run_standard_cinematic(ending_id, seq_id)


func _run_standard_cinematic(ending_id: int, seq_id: int) -> void:
	var fade_dur := 2.0
	var fade_sfx := ""
	var phrase1 := ""
	var phrase2 := ""
	match ending_id:
		1:
			fade_dur = 2.5
			fade_sfx = "res://assets/audio/sirens_fade.wav"
			phrase1 = "Жива."
			phrase2 = "Девять минут на дорогу, и ни секундой больше. Сверхурочные оформлю утром."
		2:
			fade_dur = 2.0
			fade_sfx = "res://assets/audio/radio_static_fade.wav"
			phrase1 = "Все улики были перед глазами."
			phrase2 = "Я смотрел и не видел."
		3:
			fade_dur = 1.0
			fade_sfx = "res://assets/audio/timer_beep_short.wav"
			phrase1 = "Ноль."
			phrase2 = "Секунды просто испарились. Может, стоило взять те деньги…"
		5:
			fade_dur = 2.0
			fade_sfx = "res://assets/audio/disk_spindown.wav"
			phrase1 = "Сто тысяч."
			phrase2 = "Дёшево я себя оценил."
		6:
			fade_dur = 1.5
			fade_sfx = "res://assets/audio/disk_spindown.wav"
			phrase1 = "Я хотел просто посмотреть…"
			phrase2 = "…что она делает."

	if _newspaper_layer:
		_newspaper_layer.visible = false
	var backdrop := get_node_or_null("Backdrop") as Control
	if backdrop:
		backdrop.visible = false
	_black_curtain.visible = true
	_black_curtain.color = Color(0.0, 0.0, 0.0, 0.0)
	_stop_laptop_hum()

	var fade_player: AudioStreamPlayer = null
	if not fade_sfx.is_empty():
		fade_player = _play_wav_once(fade_sfx, -4.0)

	var fade_tw := create_tween()
	fade_tw.tween_property(_black_curtain, "color:a", 1.0, fade_dur)
	await fade_tw.finished
	if not is_inside_tree() or seq_id != _sequence_id:
		return
	if backdrop:
		backdrop.visible = true
	if ending_id == 6 and fade_player and fade_player.playing:
		fade_player.stop()

	# 2.0s чёрный экран + едва слышный фон комнаты (тиканье часов, далёкая машина)
	_start_room_ambience()
	await get_tree().create_timer(2.0).timeout
	if not is_inside_tree() or seq_id != _sequence_id:
		return

	# Окно реплики Ника
	_nick_panel.modulate.a = 1.0
	_nick_panel.visible = true
	if not await _type_nick_text(phrase1, false, 0.032, seq_id):
		return
	if not await _wait_for_click(seq_id):
		return
	if not await _type_nick_text(phrase2, true, 0.028, seq_id):
		return
	if not await _wait_for_click(seq_id):
		return

	# Исчезновение окна за 0.3с + ещё 1.5с чёрного экрана
	var hide_tw := create_tween()
	hide_tw.tween_property(_nick_panel, "modulate:a", 0.0, 0.3)
	await hide_tw.finished
	if not is_inside_tree() or seq_id != _sequence_id:
		return
	_nick_panel.visible = false

	await get_tree().create_timer(1.5).timeout
	if not is_inside_tree() or seq_id != _sequence_id:
		return

	_stop_room_ambience()

	# Вспышка затвора (0.1с) + газета по центру + лёгкий шелест бумаги
	_play_wav_once("res://assets/audio/camera_shutter.wav", -2.0)
	_play_wav_once("res://assets/audio/paper_rustle.wav", -6.0)
	_black_curtain.visible = false
	_show_newspaper(ending_id)

	_flash_rect.visible = true
	_flash_rect.color = Color(1.0, 1.0, 1.0, 1.0)
	var fl_tw := create_tween()
	fl_tw.tween_property(_flash_rect, "color:a", 0.0, 0.1)
	await fl_tw.finished
	if not is_inside_tree() or seq_id != _sequence_id:
		return
	_flash_rect.visible = false

	await get_tree().create_timer(1.0).timeout
	if not is_inside_tree() or seq_id != _sequence_id:
		return
	_finish_reveal(seq_id)


func _run_ending_4_cinematic(seq_id: int) -> void:
	if _newspaper_layer:
		_newspaper_layer.visible = false
	var backdrop := get_node_or_null("Backdrop") as Control
	if backdrop:
		backdrop.visible = false
	_black_curtain.visible = true
	_black_curtain.color = Color(0.0, 0.0, 0.0, 0.0)
	_stop_laptop_hum()

	# Экран гаснет за 1 с
	var fade_tw := create_tween()
	fade_tw.tween_property(_black_curtain, "color:a", 1.0, 1.0)
	await fade_tw.finished
	if not is_inside_tree() or seq_id != _sequence_id:
		return
	if backdrop:
		backdrop.visible = true

	# 4.5 с чёрный экран и тишина
	await get_tree().create_timer(4.5).timeout
	if not is_inside_tree() or seq_id != _sequence_id:
		return

	# Один громкий стук (загруженный сэмпл)
	_play_wav_once("res://assets/audio/triple_knock_dry.wav", 6.0)
	await get_tree().create_timer(2.4).timeout
	if not is_inside_tree() or seq_id != _sequence_id:
		return

	# 2 с тишины
	await get_tree().create_timer(2.0).timeout
	if not is_inside_tree() or seq_id != _sequence_id:
		return

	# Реплика Ника без клика и без звука клавиш
	_nick_panel.modulate.a = 1.0
	_nick_panel.visible = true
	if not await _type_nick_text("Кто стучит в такой час?..", false, 0.065, seq_id, false):
		return
	await get_tree().create_timer(1.5).timeout
	if not is_inside_tree() or seq_id != _sequence_id:
		return

	# 2.5 с тишины перед выстрелом
	_nick_panel.visible = false
	await get_tree().create_timer(2.5).timeout
	if not is_inside_tree() or seq_id != _sequence_id:
		return

	# Один громкий выстрел и белая вспышка (1-2 кадра), сразу чёрный
	_play_wav_once("res://assets/audio/gunshot.wav", 6.0)
	_flash_rect.visible = true
	_flash_rect.color = Color(1.0, 1.0, 1.0, 1.0)
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree() or seq_id != _sequence_id:
		return
	_flash_rect.color.a = 0.0
	_flash_rect.visible = false

	# 3.5 с полная темнота и абсолютная тишина
	await get_tree().create_timer(3.5).timeout
	if not is_inside_tree() or seq_id != _sequence_id:
		return

	# Музыка начинается вместе с проявлением газеты после паузы.
	_show_newspaper(4)

	var rev_tw := create_tween()
	rev_tw.tween_property(_black_curtain, "color:a", 0.0, 1.0)
	await rev_tw.finished
	if not is_inside_tree() or seq_id != _sequence_id:
		return
	_black_curtain.visible = false

	await get_tree().create_timer(1.0).timeout
	if not is_inside_tree() or seq_id != _sequence_id:
		return
	_finish_reveal(seq_id)


func _show_newspaper(ending_id: int) -> void:
	_newspaper_layer.visible = _newspaper_rect.texture != null
	var music_path: String = str(ENDING_MUSIC.get(ending_id, ""))
	_music.stream = load(music_path) as AudioStream if not music_path.is_empty() else null
	if _music.stream:
		_music.play()
	_start_newspaper_zoom()


func _start_newspaper_zoom() -> void:
	if _newspaper_rect == null:
		return
	_newspaper_rect.pivot_offset = _newspaper_rect.size * 0.5
	_newspaper_rect.scale = Vector2.ONE
	var z_tw := create_tween()
	z_tw.tween_property(_newspaper_rect, "scale", Vector2(1.03, 1.03), 12.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _finish_reveal(seq_id: int) -> void:
	if show_credits:
		await _run_credits(seq_id)
	if is_inside_tree() and seq_id == _sequence_id:
		_can_restart = true
		_credits_done_label.visible = true


func _run_credits(seq_id: int) -> void:
	var serif_font := SystemFont.new()
	serif_font.font_names = PackedStringArray(["Georgia", "Times New Roman", "Liberation Serif", "Serif"])

	var vp_size := get_viewport_rect().size
	var left_y_cursor := 34.0
	var right_y_cursor := 34.0
	var last_tw: Tween = null

	for i in range(CREDIT_BLOCKS.size()):
		if not is_inside_tree() or seq_id != _sequence_id:
			return
		var block: Dictionary = CREDIT_BLOCKS[i]
		var lbl := Label.new()
		lbl.text = str(block["text"])
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.custom_minimum_size = Vector2(270, 0) if str(block["side"]) == "left" else Vector2(265, 0)
		lbl.add_theme_font_override("font", serif_font)
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(0.84, 0.85, 0.87, 1.0))
		_credits_layer.add_child(lbl)
		await get_tree().process_frame
		if not is_inside_tree() or seq_id != _sequence_id:
			return

		var target_x := 20.0 if str(block["side"]) == "left" else (vp_size.x - 285.0)
		var target_y := left_y_cursor if str(block["side"]) == "left" else right_y_cursor
		if str(block["side"]) == "left":
			left_y_cursor += lbl.size.y + 34.0
		else:
			right_y_cursor += lbl.size.y + 34.0

		var start_y := vp_size.y + 20.0
		lbl.position = Vector2(target_x, start_y)
		var dist := start_y - target_y
		var dur := maxf(dist / 40.0, 1.0)
		var tw := create_tween()
		tw.tween_property(lbl, "position:y", target_y, dur).set_trans(Tween.TRANS_LINEAR)
		last_tw = tw

		if i < CREDIT_BLOCKS.size() - 1:
			await get_tree().create_timer(2.5).timeout

	if last_tw:
		await last_tw.finished
	if not is_inside_tree() or seq_id != _sequence_id:
		return


func _on_restart_pressed() -> void:
	_music.stop()
	_sequence_id += 1
	_waiting_for_click = false
	_can_restart = false
	_stop_room_ambience()
	emit_signal("restart_requested")
	if has_node("/root/GameState"):
		get_node("/root/GameState").reset_state()
	if has_node("/root/VFS"):
		get_node("/root/VFS").reset_vfs()
	get_tree().reload_current_scene()


func _on_close_pressed() -> void:
	_music.stop()
	_sequence_id += 1
	_waiting_for_click = false
	_can_restart = false
	_stop_room_ambience()
	visible = false
	emit_signal("close_requested")
