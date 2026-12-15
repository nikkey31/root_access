class_name ExplorerApp
extends Control

## Интерактивный Проводник («Мой компьютер») и «Корзина» в стиле Windows 98/2000.
## Поддерживает навигацию по папкам, парольную защиту для папки «Работа»
## через GameState и просмотр удалённых файлов в Корзине (включая накладную с фурой 6752).

signal directory_changed(new_path: String)
signal file_opened(file_name: String)

@export var initial_path: String = "C:\\ROOT_ACCESS"
@export var mode: String = "computer" # "computer" или "recycle"

# Узлы тулбара и адреса
@onready var btn_back: Button = $VBox/Toolbar/ToolbarRow/BtnBack
@onready var btn_forward: Button = $VBox/Toolbar/ToolbarRow/BtnForward
@onready var btn_up: Button = $VBox/Toolbar/ToolbarRow/BtnUp
@onready var btn_open: Button = $VBox/Toolbar/ToolbarRow/BtnOpen
@onready var address_label: Label = $VBox/AddressBar/AddressMargin/AddressRow/AddressEdit

# Сайдбар
@onready var sidebar_container: VBoxContainer = $VBox/ContentMargin/Split/Sidebar/SidebarMargin/SidebarVBox/SidebarItems

# Список файлов
@onready var file_list_container: VBoxContainer = $VBox/ContentMargin/Split/FilePanel/FileScroll/FileListVBox

# Статус бар
@onready var status_left: Label = $VBox/StatusBar/StatusMargin/StatusRow/StatusLeft
@onready var status_right: Label = $VBox/StatusBar/StatusMargin/StatusRow/StatusRight

# Модальное окно пароля
@onready var password_overlay: Control = $PasswordOverlay
@onready var password_input: LineEdit = $PasswordOverlay/Center/PasswordDialog/DialogVBox/ContentRow/InputVBox/PasswordInput
@onready var password_error: Label = $PasswordOverlay/Center/PasswordDialog/DialogVBox/ContentRow/InputVBox/ErrorLabel
@onready var btn_password_ok: Button = $PasswordOverlay/Center/PasswordDialog/DialogVBox/ButtonRow/BtnOk
@onready var btn_password_cancel: Button = $PasswordOverlay/Center/PasswordDialog/DialogVBox/ButtonRow/BtnCancel

# Модальное окно просмотра файла
@onready var preview_overlay: Control = $PreviewOverlay
@onready var preview_title: Label = $PreviewOverlay/Center/PreviewDialog/DialogVBox/TitleBar/TitleLabel
@onready var preview_text: RichTextLabel = $PreviewOverlay/Center/PreviewDialog/DialogVBox/TextPanel/Margin/PreviewText
@onready var btn_preview_notes: Button = $PreviewOverlay/Center/PreviewDialog/DialogVBox/ButtonRow/BtnOpenNotes
@onready var btn_preview_close: Button = $PreviewOverlay/Center/PreviewDialog/DialogVBox/ButtonRow/BtnClose

# Модальное окно аудиоплеера (record.wav)
@onready var audio_overlay: Control = $AudioOverlay
@onready var audio_time_label: Label = $AudioOverlay/Center/AudioDialog/DialogVBox/ContentMargin/VBox/WaveformPanel/WaveformMargin/WaveformVBox/WaveHeader/TimeLabel
@onready var audio_wave_visual: RichTextLabel = $AudioOverlay/Center/AudioDialog/DialogVBox/ContentMargin/VBox/WaveformPanel/WaveformMargin/WaveformVBox/WaveVisual
@onready var audio_progress: ProgressBar = $AudioOverlay/Center/AudioDialog/DialogVBox/ContentMargin/VBox/WaveformPanel/WaveformMargin/WaveformVBox/AudioProgress
@onready var audio_subtitles: RichTextLabel = $AudioOverlay/Center/AudioDialog/DialogVBox/ContentMargin/VBox/SubtitlesPanel/SubtitlesMargin/SubtitlesText
@onready var btn_play_audio: Button = $AudioOverlay/Center/AudioDialog/DialogVBox/ButtonRow/BtnPlayAudio
@onready var btn_stop_audio: Button = $AudioOverlay/Center/AudioDialog/DialogVBox/ButtonRow/BtnStopAudio
@onready var btn_close_audio: Button = $AudioOverlay/Center/AudioDialog/DialogVBox/ButtonRow/BtnCloseAudio

# Иконки
const ICON_DRIVE := preload("res://assets/icons/drive.png")
const ICON_FOLDER := preload("res://assets/icons/folder.png")
const ICON_FILE := preload("res://assets/icons/file_text.png")
const ICON_PHOTO := preload("res://assets/icons/gallery.png")
const ICON_LOCK := preload("res://assets/icons/folder_locked.png")
const ICON_RECYCLE := preload("res://assets/icons/recycle_bin.png")
const ICON_COMPUTER := preload("res://assets/icons/computer.png")
const ICON_SPEAKER := preload("res://assets/icons/speaker.svg")
var _icon_games_folder: Texture2D = null
var _game_icon_map: Dictionary = {}

static func _load_icon_texture(res_path: String, fallback: Texture2D) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var loaded := load(res_path) as Texture2D
		if loaded != null:
			return loaded
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return fallback

func _get_games_folder_icon() -> Texture2D:
	if _icon_games_folder == null:
		_icon_games_folder = _load_icon_texture("res://assets/icons/games_folder.png", ICON_FOLDER)
	return _icon_games_folder

func _get_game_icon_map() -> Dictionary:
	if _game_icon_map.is_empty():
		var fishing := _load_icon_texture("res://assets/icons/fishing.png", ICON_FILE)
		var chess := _load_icon_texture("res://assets/icons/chess.png", ICON_FILE)
		var shadow := _load_icon_texture("res://assets/icons/shadow_fight_1.png", ICON_FILE)
		_game_icon_map = {
			"fishing": fishing,
			"fishing.exe": fishing,
			"chess": chess,
			"chess.exe": chess,
			"shadow_fight_1": shadow,
			"shadow_fight_1.exe": shadow,
		}
	return _game_icon_map

# Цвета ретро-интерфейса
const C_NAVY := Color(0, 0, 0.501961, 1.0)
const C_WHITE := Color(1, 1, 1, 1)
const C_BLACK := Color(0, 0, 0, 1)
const C_GRAY := Color(0.501961, 0.501961, 0.501961, 1.0)
const C_DARK_GRAY := Color(0.25, 0.25, 0.25, 1.0)

var current_path: String = "C:\\ROOT_ACCESS"
var _history_back: Array[String] = []
var _history_forward: Array[String] = []
var _selected_item: Dictionary = {}
var _selected_row_control: Control = null
var _last_clicked_name: String = ""
var _last_click_time: float = 0.0

var _bold_font: SystemFont
var _mono_font: SystemFont
var _sans_font: SystemFont

var _is_audio_playing: bool = false
var _audio_playback_time: float = 0.0
const AUDIO_DURATION: float = 11.0
var _current_audio_duration: float = 11.0
var _current_audio_file: String = "record.wav"
var _clean_playback_completed: bool = false
var _eq_low_slider: HSlider = null
var _eq_mid_slider: HSlider = null
var _eq_high_slider: HSlider = null
var _eq_row_low: HBoxContainer = null
var _eq_row_mid: HBoxContainer = null
var _eq_row_high: HBoxContainer = null
var _eq_low_label: Label = null
var _eq_mid_label: Label = null
var _eq_high_label: Label = null
var _eq_status_label: Label = null
var _eq_clarity_bar: ProgressBar = null
var _audio_player: AudioStreamPlayer = null
var _noise_low_player: AudioStreamPlayer = null
var _noise_mid_player: AudioStreamPlayer = null
var _noise_high_player: AudioStreamPlayer = null
var _wav_cache: Dictionary = {}
var _voice_bus_idx: int = -1

func _ready() -> void:
	_init_fonts()
	_connect_signals()
	
	password_overlay.visible = false
	preview_overlay.visible = false
	if audio_overlay:
		audio_overlay.visible = false
		_init_audio_equalizer_ui()
	
	if mode == "recycle":
		current_path = "C:\\ROOT_ACCESS\\Корзина"
	elif initial_path != "":
		current_path = initial_path
	
	if GameState:
		if not GameState.location_decrypted.is_connected(_on_location_decrypted):
			GameState.location_decrypted.connect(_on_location_decrypted)
		if not GameState.folder_unlocked.is_connected(_on_folder_unlocked):
			GameState.folder_unlocked.connect(_on_folder_unlocked)
	
	_build_sidebar()
	navigate_to(current_path, false)

func _process(delta: float) -> void:
	if _is_audio_playing:
		_audio_playback_time += delta
		if audio_progress:
			audio_progress.max_value = _current_audio_duration
			audio_progress.value = minf(_audio_playback_time, _current_audio_duration)
		if audio_time_label:
			var sec := int(_audio_playback_time)
			var tot := int(ceil(_current_audio_duration))
			audio_time_label.text = "%02d:%02d / %02d:%02d" % [sec / 60, sec % 60, tot / 60, tot % 60]
		for np in [_noise_low_player, _noise_mid_player, _noise_high_player]:
			if np and np.stream != null and not np.playing:
				np.play()
		
		if audio_wave_visual:
			var t := int(_audio_playback_time * 10) % 4
			match t:
				0: audio_wave_visual.text = " ▂▃▅▆▇██▇▆▅▃▂  ▂▃▄▅▆▇████▇▆▅▄▃▂   ▂▃▄▅▆▇██▇▆▅▃▂"
				1: audio_wave_visual.text = "▃▅▆▇████▇▆▅▃▂   ▂▃▄▅▆▇██▇▆▅▄▃▂  ▂▃▄▅▆▇████▇▆▅▃"
				2: audio_wave_visual.text = "▇████▇▆▅▄▃▂  ▂▃▄▅▆▇████▇▆▅▄▃▂   ▂▃▄▅▆▇██▇▆▅▄▃▂"
				3: audio_wave_visual.text = "▅▆▇██▇▆▅▃▂   ▂▃▄▅▆▇████▇▆▅▄▃▂  ▂▃▄▅▆▇████▇▆▅▃▂"
		
		if _audio_playback_time >= _current_audio_duration:
			_on_audio_finished()

func _init_fonts() -> void:
	_sans_font = SystemFont.new()
	_sans_font.font_names = PackedStringArray(["Tahoma", "MS Sans Serif", "Segoe UI", "Arial"])
	_sans_font.antialiasing = 0
	_sans_font.subpixel_positioning = 0
	_sans_font.hinting = 1

	_bold_font = SystemFont.new()
	_bold_font.font_names = PackedStringArray(["Tahoma", "MS Sans Serif", "Segoe UI", "Arial"])
	_bold_font.font_weight = 700
	_bold_font.antialiasing = 0
	_bold_font.subpixel_positioning = 0
	_bold_font.hinting = 1

	_mono_font = SystemFont.new()
	_mono_font.font_names = PackedStringArray(["Lucida Console", "Consolas", "Courier New", "DejaVu Sans Mono"])
	_mono_font.antialiasing = 0
	_mono_font.subpixel_positioning = 0
	_mono_font.hinting = 1

func _connect_signals() -> void:
	btn_back.pressed.connect(_go_back)
	btn_forward.pressed.connect(_go_forward)
	btn_up.pressed.connect(_go_up)
	btn_open.pressed.connect(_on_btn_open_pressed)
	
	btn_password_ok.pressed.connect(_on_password_ok_pressed)
	btn_password_cancel.pressed.connect(_on_password_cancel_pressed)
	password_input.text_submitted.connect(func(_t): _on_password_ok_pressed())
	password_input.text_changed.connect(_on_work_password_text_changed)
	
	btn_preview_close.pressed.connect(func(): preview_overlay.visible = false)
	btn_preview_notes.pressed.connect(_on_preview_open_in_notes)
	
	if btn_play_audio:
		btn_play_audio.pressed.connect(_play_audio_record)
	if btn_stop_audio:
		btn_stop_audio.pressed.connect(_stop_audio_record)
	if btn_close_audio:
		btn_close_audio.pressed.connect(func():
			_stop_audio_record()
			if audio_overlay:
				audio_overlay.visible = false
		)

func _build_sidebar() -> void:
	for child in sidebar_container.get_children():
		child.queue_free()

	_add_sidebar_item("Мой компьютер", "Мой компьютер", ICON_COMPUTER)
	_add_sidebar_item("Локальный диск (C:)", "C:\\ROOT_ACCESS", ICON_DRIVE)
	_add_sidebar_item("Мои документы", "C:\\ROOT_ACCESS\\Мои документы", ICON_FOLDER)
	_add_sidebar_item("Архив_2008", "C:\\ROOT_ACCESS\\Архив_2008", ICON_FOLDER)
	_add_sidebar_item("Фото", "APP:gallery", ICON_PHOTO)
	_add_sidebar_item("Загрузки", "C:\\ROOT_ACCESS\\Загрузки", ICON_FOLDER)
	_add_sidebar_item("Игры", "C:\\ROOT_ACCESS\\Игры", _get_games_folder_icon())
	_add_sidebar_item("Windows", "C:\\ROOT_ACCESS\\Windows", ICON_FOLDER)
	
	var is_locked = not (GameState and GameState.is_work_folder_unlocked)
	_add_sidebar_item("Работа", "C:\\ROOT_ACCESS\\Работа", ICON_FOLDER, is_locked)
	_add_sidebar_item("Корзина", "C:\\ROOT_ACCESS\\Корзина", ICON_RECYCLE)

func _add_sidebar_item(title: String, target_path: String, icon: Texture2D, show_lock: bool = false) -> void:
	var btn := Button.new()
	btn.text = "  " + title
	btn.icon = icon
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.custom_minimum_size = Vector2(0, 24)
	btn.add_theme_font_override("font", _sans_font)
	btn.add_theme_font_size_override("font_size", 11)
	btn.add_theme_constant_override("icon_max_width", 16)
	
	if show_lock:
		var lock_tex := TextureRect.new()
		lock_tex.texture = ICON_LOCK
		lock_tex.custom_minimum_size = Vector2(14, 14)
		lock_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_tex.anchor_left = 1.0
		lock_tex.anchor_right = 1.0
		lock_tex.anchor_top = 0.5
		lock_tex.anchor_bottom = 0.5
		lock_tex.offset_left = -20
		lock_tex.offset_top = -7
		lock_tex.offset_right = -6
		lock_tex.offset_bottom = 7
		btn.add_child(lock_tex)
	
	btn.pressed.connect(func():
		_on_sidebar_item_clicked(title, target_path)
	)
	sidebar_container.add_child(btn)

func _on_sidebar_item_clicked(title: String, target_path: String) -> void:
	if target_path == "APP:gallery":
		_open_desktop_app("gallery")
		return
	if title == "Windows" or target_path.ends_with("\\Windows"):
		_show_preview("C:\\Windows", "[color=#800000][b]Доступ запрещён.[/b][/color]\n\nСистемный каталог защищён от просмотра текущим пользователем.", false)
		return
	if title == "Работа" or target_path.ends_with("\\Работа"):
		if GameState and not GameState.is_work_folder_unlocked:
			_show_password_dialog()
			return
	navigate_to(target_path)

func _open_desktop_app(app_id: String) -> void:
	var parent_node := get_parent()
	while parent_node:
		if parent_node.has_method("open_app"):
			parent_node.call("open_app", app_id)
			return
		parent_node = parent_node.get_parent()

## Главный метод навигации по путям
func navigate_to(path: String, add_to_history: bool = true) -> void:
	if path.ends_with("\\Windows") or path == "Windows":
		_show_preview("C:\\Windows", "[color=#800000][b]Доступ запрещён.[/b][/color]\n\nСистемный каталог защищён от просмотра текущим пользователем.", false)
		return
	# Проверка на закрытую папку Работа
	if (path.ends_with("\\Работа") or path == "Работа") and GameState and not GameState.is_work_folder_unlocked:
		_show_password_dialog()
		return

	if add_to_history and current_path != path:
		_history_back.append(current_path)
		_history_forward.clear()

	current_path = path
	_update_nav_buttons()
	_update_address_bar()
	_render_directory_contents()
	directory_changed.emit(current_path)
	
	if current_path.ends_with("\\Корзина") and GameState:
		GameState.is_trash_inspected = true
	if current_path.ends_with("\\Игры") and GameState:
		GameState.mark_games_folder_inspected()

func _update_nav_buttons() -> void:
	btn_back.disabled = _history_back.is_empty()
	btn_forward.disabled = _history_forward.is_empty()
	btn_up.disabled = (current_path == "Мой компьютер")

func _update_address_bar() -> void:
	if current_path.ends_with("\\Корзина"):
		address_label.text = "Корзина"
	elif current_path == "Мой компьютер":
		address_label.text = "Мой компьютер"
	elif current_path == "C:\\ROOT_ACCESS":
		address_label.text = "C:\\"
	else:
		address_label.text = current_path.replace("C:\\ROOT_ACCESS\\", "C:\\")

func _go_back() -> void:
	if _history_back.is_empty():
		return
	var prev = _history_back.pop_back()
	_history_forward.append(current_path)
	navigate_to(prev, false)

func _go_forward() -> void:
	if _history_forward.is_empty():
		return
	var next_path = _history_forward.pop_back()
	_history_back.append(current_path)
	navigate_to(next_path, false)

func _go_up() -> void:
	if current_path == "Мой компьютер":
		return
	if current_path == "C:\\ROOT_ACCESS" or current_path == "C:\\":
		navigate_to("Мой компьютер")
		return
	navigate_to("C:\\ROOT_ACCESS")

func _render_directory_contents() -> void:
	for child in file_list_container.get_children():
		child.queue_free()
	
	_selected_item = {}
	_selected_row_control = null
	
	var vfs = VFS.get_vfs() if VFS else null
	var items: Array = []
	if vfs:
		items = vfs.list_dir(current_path)
	
	# Фильтрация технических дубликатов верхнего регистра если есть русские аналоги
	var filtered: Array = []
	var has_doc_ru = false
	var has_work_ru = false
	var has_pic_ru = false
	var has_rec_ru = false
	for it in items:
		if it["name"] == "Документы": has_doc_ru = true
		if it["name"] == "Работа": has_work_ru = true
		if it["name"] == "Изображения": has_pic_ru = true
		if it["name"] == "Корзина": has_rec_ru = true
	
	for it in items:
		var n = it["name"]
		if has_doc_ru and n == "DOCUMENTS": continue
		if has_work_ru and n == "WORK": continue
		if has_pic_ru and n == "PICTURES": continue
		if has_rec_ru and n == "RECYCLE_BIN": continue
		# В корне показываем только папки и ключевые файлы, чтобы вид был чистым
		filtered.append(it)

	for i in range(filtered.size()):
		var it = filtered[i]
		var row := _create_file_row(it, i % 2 == 1)
		file_list_container.add_child(row)

	status_left.text = "%d объектов" % filtered.size()
	if current_path.ends_with("\\Корзина"):
		status_right.text = "1,8 КБ"
	else:
		status_right.text = "12,4 ГБ свободно"

func _create_file_row(item_data: Dictionary, alt_bg: bool) -> PanelContainer:
	var row := PanelContainer.new()
	row.set_meta("item_data", item_data)
	
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.96, 0.96, 0.96) if alt_bg else C_WHITE
	style.content_margin_left = 4.0
	style.content_margin_top = 2.0
	style.content_margin_right = 4.0
	style.content_margin_bottom = 2.0
	style.border_width_bottom = 1
	style.border_color = Color(0.9, 0.9, 0.9, 1)
	row.add_theme_stylebox_override("panel", style)
	
	var hbox := HBoxContainer.new()
	hbox.custom_minimum_size = Vector2(0, 24)
	hbox.add_theme_constant_override("separation", 6)
	row.add_child(hbox)
	
	# Иконка
	var icon_tex := _get_icon_for_item(item_data)
	var icon_rect := TextureRect.new()
	icon_rect.texture = icon_tex
	icon_rect.custom_minimum_size = Vector2(18, 18)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(icon_rect)
	
	# Имя
	var name_label := Label.new()
	name_label.text = item_data["name"]
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_override("font", _sans_font)
	name_label.add_theme_font_size_override("font_size", 11)
	name_label.add_theme_color_override("font_color", C_BLACK)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(name_label)
	
	# Если это заблокированная папка Работа
	if item_data["name"] == "Работа" and GameState and not GameState.is_work_folder_unlocked:
		var lock := TextureRect.new()
		lock.texture = ICON_LOCK
		lock.custom_minimum_size = Vector2(14, 14)
		lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock.tooltip_text = "Папка защищена паролем"
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(lock)

	# Тип
	var type_label := Label.new()
	type_label.text = item_data.get("type_str", "Папка" if item_data["is_dir"] else "Документ")
	type_label.custom_minimum_size = Vector2(130, 0)
	type_label.add_theme_font_override("font", _sans_font)
	type_label.add_theme_font_size_override("font_size", 11)
	type_label.add_theme_color_override("font_color", C_DARK_GRAY)
	type_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(type_label)
	
	# Размер
	var size_label := Label.new()
	size_label.text = item_data.get("size_str", "")
	size_label.custom_minimum_size = Vector2(80, 0)
	size_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	size_label.add_theme_font_override("font", _sans_font)
	size_label.add_theme_font_size_override("font_size", 11)
	size_label.add_theme_color_override("font_color", C_DARK_GRAY)
	size_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(size_label)

	# Дата
	var date_label := Label.new()
	date_label.text = item_data.get("date_str", "02.10.2009 01:45")
	date_label.custom_minimum_size = Vector2(120, 0)
	date_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	date_label.add_theme_font_override("font", _sans_font)
	date_label.add_theme_font_size_override("font_size", 10)
	date_label.add_theme_color_override("font_color", C_GRAY)
	date_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(date_label)
	
	row.gui_input.connect(func(event: InputEvent):
		_on_row_gui_input(event, row, item_data)
	)
	
	return row

func _get_icon_for_item(item_data: Dictionary) -> Texture2D:
	var name: String = item_data["name"]
	var lower_name := name.to_lower()
	var ntype: String = str(item_data.get("node_type", ""))
	if ntype == "device" or ntype == "dir_link":
		return ICON_DRIVE
	var game_icons := _get_game_icon_map()
	if ntype == "app_link":
		return game_icons.get(str(item_data.get("app_id", "")), ICON_PHOTO)
	if item_data.get("is_dir", false):
		if name == "Корзина" or name == "RECYCLE_BIN":
			return ICON_RECYCLE
		if name == "Игры" or name == "GAMES":
			return _get_games_folder_icon()
		if name == "Работа" and GameState and not GameState.is_work_folder_unlocked:
			return ICON_LOCK
		return ICON_FOLDER
	if game_icons.has(lower_name):
		return game_icons[lower_name]
	if name.ends_with(".enc"):
		return ICON_LOCK
	if name.ends_with(".wav"):
		return ICON_SPEAKER
	if lower_name.ends_with(".jpg") or lower_name.ends_with(".png"):
		return ICON_PHOTO
	return ICON_FILE

func _on_row_gui_input(event: InputEvent, row: PanelContainer, item_data: Dictionary) -> void:
	if not (event is InputEventMouseButton):
		return
	var mouse := event as InputEventMouseButton
	if not mouse.pressed or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
		
	var now = Time.get_ticks_msec() / 1000.0
	var is_double = (_last_clicked_name == item_data["name"] and (now - _last_click_time) < 0.4)
	_last_clicked_name = item_data["name"]
	_last_click_time = now
	
	_select_row(row, item_data)
	
	if is_double or mouse.double_click:
		_activate_item(item_data)

func _select_row(row: PanelContainer, item_data: Dictionary) -> void:
	if is_instance_valid(_selected_row_control) and _selected_row_control != row:
		_unstyle_row(_selected_row_control)
		
	_selected_row_control = row
	_selected_item = item_data
	
	# Стиль выделения Windows 98 (тёмно-синий фон, белый текст)
	var style := StyleBoxFlat.new()
	style.bg_color = C_NAVY
	style.content_margin_left = 4.0
	style.content_margin_top = 2.0
	style.content_margin_right = 4.0
	style.content_margin_bottom = 2.0
	row.add_theme_stylebox_override("panel", style)
	
	var hbox = row.get_child(0) as HBoxContainer
	for child in hbox.get_children():
		if child is Label:
			child.add_theme_color_override("font_color", C_WHITE)
			
	status_left.text = "Выбран объект: %s (%s)" % [item_data["name"], item_data.get("type_str", "")]

func _unstyle_row(row: PanelContainer) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = C_WHITE
	style.content_margin_left = 4.0
	style.content_margin_top = 2.0
	style.content_margin_right = 4.0
	style.content_margin_bottom = 2.0
	style.border_width_bottom = 1
	style.border_color = Color(0.9, 0.9, 0.9, 1)
	row.add_theme_stylebox_override("panel", style)
	
	var hbox = row.get_child(0) as HBoxContainer
	for child in hbox.get_children():
		if child is Label:
			child.add_theme_color_override("font_color", C_BLACK)

func _activate_item(item_data: Dictionary) -> void:
	var name: String = item_data["name"]
	var ntype: String = str(item_data.get("node_type", ""))

	if ntype == "device":
		_play_audio("play_error")
		_show_preview(name, "[color=#800000][b]%s[/b][/color]" % item_data.get("error_msg", "Устройство не готово."), false)
		return
	if ntype == "dir_link":
		_play_audio("play_mouse_click")
		var target_path: String = str(item_data.get("target", "C:\\ROOT_ACCESS"))
		navigate_to(target_path)
		return
	if ntype == "app_link":
		_play_audio("play_mouse_click")
		_open_desktop_app(str(item_data.get("app_id", "gallery")))
		return
	if bool(item_data.get("access_denied", false)):
		_play_audio("play_error")
		_show_preview("C:\\" + name, "[color=#800000][b]Доступ запрещён.[/b][/color]\n\nСистемный каталог защищён от просмотра.", false)
		return
	if ntype == "unsupported":
		_play_audio("play_error")
		_show_preview(name, "[color=#800000][b]Нет программы для открытия[/b][/color]\n\n%s" % item_data.get("error_msg", "Формат не поддерживается."), false)
		return
	if ntype == "image" or name.to_lower().ends_with(".jpg") or name.to_lower().ends_with(".png"):
		_play_audio("play_mouse_click")
		_open_desktop_app("gallery")
		return

	if item_data.get("is_dir", false):
		_play_audio("play_mouse_click")
		if name == "Работа" or name == "WORK":
			if GameState and not GameState.is_work_folder_unlocked:
				_show_password_dialog()
				return
		var next_path = current_path + "\\" + name
		navigate_to(next_path)
		return
		
	# Если это файл
	var file_path = current_path + "\\" + name
	if name.ends_with(".enc"):
		_play_audio("play_error")
		_show_preview("Ошибка чтения: " + name, 
			"[color=#800000][b]НЕВОЗМОЖНО ОТКРЫТЬ ФАЙЛ[/b][/color]\n\n" +
			"Формат файла не распознан или данные зашифрованы (заголовок 0x7F454C46).\n" +
			"Отображение содержимого в текстовом режиме недоступно.\n\n" +
			"[b]Подсказка:[/b] Для дешифрования контейнера используйте Терминал: [code]decrypt location.enc -k <ключ>[/code]. См. файл «инструкция_шифрование.txt» в текущей папке.",
			false
		)
		return

	if name.ends_with(".wav"):
		_show_audio_player(name)
		file_opened.emit(name)
		return
		
	if name.ends_with(".txt"):
		var vfs = VFS.get_vfs() if VFS else null
		var text_content = ""
		if vfs:
			var res = vfs.read_file(file_path)
			text_content = res.get("content", "Не удалось прочесть файл.")
			
		_show_preview(name, text_content, true)
		file_opened.emit(name)
		
		if name.contains("накладная_доставка") and GameState:
			GameState.is_trash_inspected = true

func _on_btn_open_pressed() -> void:
	if not _selected_item.is_empty():
		_activate_item(_selected_item)

# ---------------------------------------------------------------------------
# Модальное окно ввода пароля от папки «Работа»
# ---------------------------------------------------------------------------

func _show_password_dialog() -> void:
	password_input.text = ""
	password_error.text = ""
	password_overlay.visible = true
	password_input.grab_focus()

func _on_work_password_text_changed(new_text: String) -> void:
	if password_input == null:
		return
	var filtered := ""
	for i in range(new_text.length()):
		var code := new_text.unicode_at(i)
		if code >= 48 and code <= 57:
			filtered += new_text[i]
	if filtered != new_text:
		var caret := password_input.caret_column
		password_input.text = filtered
		password_input.caret_column = mini(caret, filtered.length())

func _on_password_ok_pressed() -> void:
	var pwd = password_input.text.strip_edges()
	if pwd == "":
		password_error.text = "Введите пароль!"
		return
		
	var is_valid = false
	if GameState:
		is_valid = pwd in GameState.VALID_WORK_PASSWORDS
	else:
		is_valid = (pwd == "24098854")

	if is_valid:
		password_overlay.visible = false
		var is_test_mode: bool = DisplayServer.get_name() == "headless" or (get_tree() != null and bool(get_tree().root.get_meta("is_test", false)))
		if not is_test_mode:
			_launch_work_blocks_minigame(pwd)
		else:
			if GameState:
				GameState.verify_work_password(pwd)
			_complete_work_folder_unlock()
	else:
		password_error.text = "Неверный пароль. Доступ запрещен!"
		if GameState and GameState.has_method("register_work_fail"):
			GameState.register_work_fail()
		_play_audio("play_error")
		password_input.select_all()

func _complete_work_folder_unlock() -> void:
	_build_sidebar()
	navigate_to("C:\\ROOT_ACCESS\\Работа")
	if GameState and GameState.current_difficulty == GameState.Difficulty.EASY:
		GameState.trigger_thought("Пароль подошёл! Папка «Работа» открыта. Посмотрим на улики...", true)

func _launch_work_blocks_minigame(pwd: String) -> void:
	var mg_script = load("res://scripts/ui/decrypt_blocks_minigame.gd")
	if mg_script == null:
		if GameState:
			GameState.verify_work_password(pwd)
		_complete_work_folder_unlock()
		return
	var mg := Control.new()
	mg.set_script(mg_script)
	add_child(mg)
	var diff := int(GameState.current_difficulty) if GameState else 0
	if mg.has_method("setup"):
		mg.call("setup", false, diff)
	mg.connect("succeeded", func():
		if is_instance_valid(mg):
			mg.queue_free()
		if GameState:
			GameState.verify_work_password(pwd)
		_complete_work_folder_unlock()
	)
	mg.connect("failed", func():
		if is_instance_valid(mg):
			mg.queue_free()
	)

func _on_password_cancel_pressed() -> void:
	password_overlay.visible = false

# ---------------------------------------------------------------------------
# Модальное окно быстрого просмотра текста
# ---------------------------------------------------------------------------

var _preview_current_file: String = ""

func _show_preview(title: String, content: String, can_open_in_notes: bool) -> void:
	_preview_current_file = title
	preview_title.text = "Просмотр файла: " + title
	preview_text.text = content
	btn_preview_notes.visible = can_open_in_notes
	preview_overlay.visible = true

func _on_preview_open_in_notes() -> void:
	preview_overlay.visible = false
	# Находим рабочий стол и открываем Заметки
	var desktop = _find_desktop()
	if desktop:
		desktop.open_app("notes")
		var notes_window = desktop._find_window("notes")
		if notes_window and notes_window.content_container.get_child_count() > 0:
			var notes_app = notes_window.content_container.get_child(0) as NotesApp
			if notes_app:
				notes_app.open_note(_preview_current_file)

func _find_desktop() -> Desktop:
	var node: Node = self
	while node:
		if node is Desktop:
			return node
		node = node.get_parent()
	return null

# ---------------------------------------------------------------------------
# Модальное окно аудиоплеера (record.wav)
# ---------------------------------------------------------------------------

func _init_audio_equalizer_ui() -> void:
	var vbox := audio_overlay.get_node_or_null("Center/AudioDialog/DialogVBox/ContentMargin/VBox")
	if vbox == null:
		return

	var eq_panel := PanelContainer.new()
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.86, 0.86, 0.86, 1.0)
	panel_sb.border_width_left = 1
	panel_sb.border_width_top = 1
	panel_sb.border_width_right = 1
	panel_sb.border_width_bottom = 1
	panel_sb.border_color = Color(0.5, 0.5, 0.5, 1.0)
	panel_sb.content_margin_left = 8
	panel_sb.content_margin_top = 6
	panel_sb.content_margin_right = 8
	panel_sb.content_margin_bottom = 6
	eq_panel.add_theme_stylebox_override("panel", panel_sb)

	var eq_vbox := VBoxContainer.new()
	eq_vbox.add_theme_constant_override("separation", 4)
	eq_panel.add_child(eq_vbox)

	var title_lbl := Label.new()
	title_lbl.text = "3-полосный эквалайзер (Шумоподавление):"
	title_lbl.add_theme_font_override("font", _bold_font)
	title_lbl.add_theme_font_size_override("font_size", 11)
	title_lbl.add_theme_color_override("font_color", Color(0.0, 0.0, 0.5, 1.0))
	eq_vbox.add_child(title_lbl)

	var retro_widgets := preload("res://scripts/ui/retro_widgets.gd")

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 6)
	eq_vbox.add_child(row1)
	_eq_row_low = row1

	var l_lbl := Label.new()
	l_lbl.text = "НЧ:"
	l_lbl.custom_minimum_size = Vector2(36, 0)
	l_lbl.add_theme_font_override("font", _sans_font)
	l_lbl.add_theme_font_size_override("font_size", 11)
	l_lbl.add_theme_color_override("font_color", C_BLACK)
	row1.add_child(l_lbl)

	_eq_low_slider = HSlider.new()
	_eq_low_slider.min_value = 80.0
	_eq_low_slider.max_value = 1000.0
	_eq_low_slider.step = 10.0
	_eq_low_slider.value = 160.0
	_eq_low_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_eq_low_slider.value_changed.connect(_on_eq_slider_changed)
	retro_widgets.apply_retro_slider(_eq_low_slider, false)
	row1.add_child(_eq_low_slider)

	_eq_low_label = Label.new()
	_eq_low_label.text = "160 Гц"
	_eq_low_label.custom_minimum_size = Vector2(56, 0)
	_eq_low_label.add_theme_font_override("font", _mono_font)
	_eq_low_label.add_theme_font_size_override("font_size", 11)
	_eq_low_label.add_theme_color_override("font_color", C_BLACK)
	row1.add_child(_eq_low_label)

	var row_mid := HBoxContainer.new()
	row_mid.add_theme_constant_override("separation", 6)
	eq_vbox.add_child(row_mid)
	_eq_row_mid = row_mid

	var m_lbl := Label.new()
	m_lbl.text = "СЧ:"
	m_lbl.custom_minimum_size = Vector2(36, 0)
	m_lbl.add_theme_font_override("font", _sans_font)
	m_lbl.add_theme_font_size_override("font_size", 11)
	m_lbl.add_theme_color_override("font_color", C_BLACK)
	row_mid.add_child(m_lbl)

	_eq_mid_slider = HSlider.new()
	_eq_mid_slider.min_value = 500.0
	_eq_mid_slider.max_value = 2500.0
	_eq_mid_slider.step = 25.0
	_eq_mid_slider.value = 2200.0
	_eq_mid_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_eq_mid_slider.value_changed.connect(_on_eq_slider_changed)
	retro_widgets.apply_retro_slider(_eq_mid_slider, false)
	row_mid.add_child(_eq_mid_slider)

	_eq_mid_label = Label.new()
	_eq_mid_label.text = "2200 Гц"
	_eq_mid_label.custom_minimum_size = Vector2(56, 0)
	_eq_mid_label.add_theme_font_override("font", _mono_font)
	_eq_mid_label.add_theme_font_size_override("font_size", 11)
	_eq_mid_label.add_theme_color_override("font_color", C_BLACK)
	row_mid.add_child(_eq_mid_label)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 6)
	eq_vbox.add_child(row2)
	_eq_row_high = row2

	var h_lbl := Label.new()
	h_lbl.text = "ВЧ:"
	h_lbl.custom_minimum_size = Vector2(36, 0)
	h_lbl.add_theme_font_override("font", _sans_font)
	h_lbl.add_theme_font_size_override("font_size", 11)
	h_lbl.add_theme_color_override("font_color", C_BLACK)
	row2.add_child(h_lbl)

	_eq_high_slider = HSlider.new()
	_eq_high_slider.min_value = 1500.0
	_eq_high_slider.max_value = 6500.0
	_eq_high_slider.step = 50.0
	_eq_high_slider.value = 2000.0
	_eq_high_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_eq_high_slider.value_changed.connect(_on_eq_slider_changed)
	retro_widgets.apply_retro_slider(_eq_high_slider, false)
	row2.add_child(_eq_high_slider)

	_eq_high_label = Label.new()
	_eq_high_label.text = "2000 Гц"
	_eq_high_label.custom_minimum_size = Vector2(56, 0)
	_eq_high_label.add_theme_font_override("font", _mono_font)
	_eq_high_label.add_theme_font_size_override("font_size", 11)
	_eq_high_label.add_theme_color_override("font_color", C_BLACK)
	row2.add_child(_eq_high_label)

	_eq_status_label = Label.new()
	_eq_status_label.text = "[ЧИСТОТА: 0%]"
	_eq_status_label.add_theme_font_override("font", _mono_font)
	_eq_status_label.add_theme_font_size_override("font_size", 10)
	_eq_status_label.add_theme_color_override("font_color", Color(0.65, 0.2, 0.0, 1.0))
	eq_vbox.add_child(_eq_status_label)

	_eq_clarity_bar = ProgressBar.new()
	_eq_clarity_bar.min_value = 0.0
	_eq_clarity_bar.max_value = 100.0
	_eq_clarity_bar.value = 0.0
	_eq_clarity_bar.custom_minimum_size = Vector2(0, 14)
	_eq_clarity_bar.show_percentage = false
	retro_widgets.apply_retro_progress_bar(_eq_clarity_bar, Color(0.0, 0.0, 0.5, 1.0))
	eq_vbox.add_child(_eq_clarity_bar)

	if audio_progress:
		retro_widgets.apply_retro_progress_bar(audio_progress, Color(0.0, 0.55, 0.15, 1.0))

	var sub_idx := vbox.get_child_count() - 1
	var sub_panel := vbox.get_node_or_null("SubtitlesPanel")
	if sub_panel:
		sub_idx = sub_panel.get_index()
	vbox.add_child(eq_panel)
	vbox.move_child(eq_panel, sub_idx)

	_ensure_voice_eq_bus()
	if _audio_player == null:
		_audio_player = AudioStreamPlayer.new()
		_audio_player.bus = "VoiceEQ"
		add_child(_audio_player)
	for np_ref_idx in range(3):
		var np := AudioStreamPlayer.new()
		np.bus = "Master"
		add_child(np)
		match np_ref_idx:
			0: _noise_low_player = np
			1: _noise_mid_player = np
			2: _noise_high_player = np

func _on_eq_slider_changed(_value: float) -> void:
	if _eq_low_slider == null or _eq_high_slider == null:
		return
	var mid_hz: float = _eq_mid_slider.value if _eq_mid_slider else 1350.0
	set_audio_equalizer(_eq_low_slider.value, _eq_high_slider.value, mid_hz)

func _ensure_voice_eq_bus() -> void:
	_voice_bus_idx = AudioServer.get_bus_index("VoiceEQ")
	if _voice_bus_idx == -1:
		AudioServer.add_bus()
		_voice_bus_idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_voice_bus_idx, "VoiceEQ")
		AudioServer.set_bus_send(_voice_bus_idx, "Master")

	if AudioServer.get_bus_effect_count(_voice_bus_idx) < 3:
		while AudioServer.get_bus_effect_count(_voice_bus_idx) > 0:
			AudioServer.remove_bus_effect(_voice_bus_idx, 0)
		var hp := AudioEffectHighPassFilter.new()
		hp.db = AudioEffectFilter.FILTER_24DB
		hp.resonance = 0.7
		hp.cutoff_hz = 100.0
		AudioServer.add_bus_effect(_voice_bus_idx, hp, 0)

		var lp := AudioEffectLowPassFilter.new()
		lp.db = AudioEffectFilter.FILTER_24DB
		lp.resonance = 0.7
		lp.cutoff_hz = 5500.0
		AudioServer.add_bus_effect(_voice_bus_idx, lp, 1)

		var dist := AudioEffectDistortion.new()
		dist.mode = AudioEffectDistortion.MODE_OVERDRIVE
		dist.drive = 0.75
		dist.pre_gain = 8.0
		AudioServer.add_bus_effect(_voice_bus_idx, dist, 2)

func _load_wav_stream(res_path: String) -> AudioStream:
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

const EQ_TARGETS := {
	"memo.wav": {"low": 735.0, "mid": 1025.0, "high": 4925.0, "start_low": 160.0, "start_mid": 2200.0, "start_high": 2000.0},
	"memo_0922.wav": {"low": 320.0, "mid": 1850.0, "high": 2950.0, "start_low": 880.0, "start_mid": 650.0, "start_high": 5800.0},
	"eugene_vm.wav": {"low": 540.0, "mid": 750.0, "high": 5750.0, "start_low": 140.0, "start_mid": 2300.0, "start_high": 1800.0},
	"record.wav": {"low": 850.0, "mid": 2150.0, "high": 3600.0, "start_low": 180.0, "start_mid": 700.0, "start_high": 6000.0},
}

func _get_eq_profile() -> Dictionary:
	var f := _current_audio_file.strip_edges().to_lower()
	var base: Dictionary = EQ_TARGETS.get(f, EQ_TARGETS["record.wav"]).duplicate()
	var diff: int = int(GameState.current_difficulty) if GameState else 0
	match diff:
		0: # Лёгкая: 1 эквалайзер (НЧ), широкий диапазон
			base["bands"] = 1
			base["low_tol"] = 110.0
			base["mid_tol"] = 180.0
			base["high_tol"] = 350.0
		1: # Средняя: 2 эквалайзера (НЧ + СЧ), средний диапазон
			base["bands"] = 2
			base["low_tol"] = 65.0
			base["mid_tol"] = 110.0
			base["high_tol"] = 220.0
		_: # Сложная: 3 эквалайзера (НЧ + СЧ + ВЧ), узкий диапазон
			base["bands"] = 3
			base["low_tol"] = 35.0
			base["mid_tol"] = 60.0
			base["high_tol"] = 120.0
	return base

func _compute_eq_errors(low_hz: float, high_hz: float, mid_hz: float) -> Dictionary:
	var p := _get_eq_profile()
	var bands: int = int(p["bands"])

	var low_min: float = float(p["low"]) - float(p["low_tol"])
	var low_max: float = float(p["low"]) + float(p["low_tol"])
	var low_err := 0.0
	if low_hz < low_min:
		low_err = (low_min - low_hz) / maxf(low_min - 80.0, 120.0)
	elif low_hz > low_max:
		low_err = (low_hz - low_max) / maxf(1000.0 - low_max, 120.0)
	low_err = clampf(low_err, 0.0, 1.0)

	var mid_err := 0.0
	if bands >= 2:
		var mid_min: float = float(p["mid"]) - float(p["mid_tol"])
		var mid_max: float = float(p["mid"]) + float(p["mid_tol"])
		if mid_hz < mid_min:
			mid_err = (mid_min - mid_hz) / maxf(mid_min - 500.0, 200.0)
		elif mid_hz > mid_max:
			mid_err = (mid_hz - mid_max) / maxf(2500.0 - mid_max, 200.0)
		mid_err = clampf(mid_err, 0.0, 1.0)

	var high_err := 0.0
	if bands >= 3:
		var high_min: float = float(p["high"]) - float(p["high_tol"])
		var high_max: float = float(p["high"]) + float(p["high_tol"])
		if high_hz < high_min:
			high_err = (high_min - high_hz) / maxf(high_min - 1500.0, 400.0)
		elif high_hz > high_max:
			high_err = (high_hz - high_max) / maxf(6500.0 - high_max, 400.0)
		high_err = clampf(high_err, 0.0, 1.0)

	var clarity := 1.0
	if low_err > 0.0 or mid_err > 0.0 or high_err > 0.0:
		var avg_err := clampf((low_err + mid_err + high_err) / float(bands), 0.0, 1.0)
		clarity = clampf(1.0 - maxf(avg_err, maxf(low_err, maxf(mid_err, high_err)) * 0.65), 0.0, 0.99)
	return {"low": low_err, "mid": mid_err, "high": high_err, "clarity": clarity}

func _compute_eq_clarity(low_hz: float, high_hz: float, mid_hz: float) -> float:
	return float(_compute_eq_errors(low_hz, high_hz, mid_hz)["clarity"])

func _apply_voice_dsp(low_hz: float, high_hz: float, mid_hz: float) -> float:
	_ensure_voice_eq_bus()
	var errs := _compute_eq_errors(low_hz, high_hz, mid_hz)
	var clarity: float = errs["clarity"]
	var dist_norm := 1.0 - clarity
	var clear_curve := pow(clarity, 2.2)

	if _voice_bus_idx != -1 and AudioServer.get_bus_effect_count(_voice_bus_idx) >= 3:
		var hp := AudioServer.get_bus_effect(_voice_bus_idx, 0) as AudioEffectHighPassFilter
		if hp:
			var target_hp := clampf(low_hz * 0.45, 40.0, 3000.0)
			hp.cutoff_hz = lerpf(1800.0, target_hp, clear_curve)
		var lp := AudioServer.get_bus_effect(_voice_bus_idx, 1) as AudioEffectLowPassFilter
		if lp:
			var target_lp := clampf(high_hz * 0.65, 200.0, 16000.0)
			lp.cutoff_hz = lerpf(360.0, target_lp, clear_curve)
		var dist := AudioServer.get_bus_effect(_voice_bus_idx, 2) as AudioEffectDistortion
		if dist:
			dist.drive = clampf(dist_norm * 0.95, 0.0, 0.95)
			dist.pre_gain = dist_norm * 14.0
		AudioServer.set_bus_volume_db(_voice_bus_idx, lerpf(-18.0, 4.0, clear_curve))

	if _noise_low_player:
		var le: float = errs["low"]
		_noise_low_player.volume_db = -60.0 if le <= 0.0 else lerpf(-34.0, -12.0, pow(le, 1.5))
	if _noise_mid_player:
		var me: float = errs["mid"]
		_noise_mid_player.volume_db = -60.0 if me <= 0.0 else lerpf(-32.0, -10.0, pow(me, 1.5))
	if _noise_high_player:
		var he: float = errs["high"]
		_noise_high_player.volume_db = -60.0 if he <= 0.0 else lerpf(-35.0, -13.0, pow(he, 1.5))

	return clarity

func _refresh_eq_difficulty_ui() -> void:
	var diff: int = int(GameState.current_difficulty) if GameState else 0
	if _eq_row_low:
		_eq_row_low.visible = true
	if _eq_row_mid:
		_eq_row_mid.visible = (diff >= 1)
	if _eq_row_high:
		_eq_row_high.visible = (diff >= 2)
	if _eq_status_label:
		_eq_status_label.visible = (diff == 0)
	if _eq_clarity_bar:
		_eq_clarity_bar.visible = (diff == 1)

func set_audio_equalizer(low_hz: float, high_hz: float, mid_hz: float = 1025.0) -> void:
	if _eq_low_slider and not is_equal_approx(_eq_low_slider.value, low_hz):
		_eq_low_slider.set_value_no_signal(low_hz)
	if _eq_mid_slider and not is_equal_approx(_eq_mid_slider.value, mid_hz):
		_eq_mid_slider.set_value_no_signal(mid_hz)
	if _eq_high_slider and not is_equal_approx(_eq_high_slider.value, high_hz):
		_eq_high_slider.set_value_no_signal(high_hz)
	if _eq_low_label:
		_eq_low_label.text = "%d Гц" % int(round(low_hz))
	if _eq_mid_label:
		_eq_mid_label.text = "%d Гц" % int(round(mid_hz))
	if _eq_high_label:
		_eq_high_label.text = "%d Гц" % int(round(high_hz))

	_refresh_eq_difficulty_ui()
	var clarity := _compute_eq_clarity(low_hz, high_hz, mid_hz)
	var is_clear := (clarity >= 1.0)
	var is_test_mode: bool = get_tree() != null and bool(get_tree().root.get_meta("is_test", false))

	if not is_clear:
		_clean_playback_completed = false

	if not is_test_mode:
		_apply_voice_dsp(low_hz, high_hz, mid_hz)

	if _eq_clarity_bar:
		_eq_clarity_bar.value = clarity * 100.0

	if is_clear:
		if _eq_status_label:
			_eq_status_label.text = "[ЧИСТОТА: 100%, СИГНАЛ ОЧИЩЕН]"
			_eq_status_label.add_theme_color_override("font_color", Color(0.0, 0.5, 0.15, 1.0))
		if GameState:
			GameState.mark_audio_file_filtered(_current_audio_file)
	else:
		if _eq_status_label:
			var p := _get_eq_profile()
			_eq_status_label.text = "[ЧИСТОТА: %d%%] Цель НЧ: %d-%d Гц" % [
				int(round(clarity * 100.0)),
				int(round(float(p["low"]) - float(p["low_tol"]))),
				int(round(float(p["low"]) + float(p["low_tol"])))
			]
			_eq_status_label.add_theme_color_override("font_color", Color(0.65, 0.2, 0.0, 1.0))

	if audio_subtitles:
		if is_test_mode:
			audio_subtitles.text = _get_audio_subtitle(_current_audio_file, clarity)
		elif is_clear and _clean_playback_completed:
			audio_subtitles.text = _get_audio_subtitle(_current_audio_file, 1.0)
		elif is_clear:
			audio_subtitles.text = "[color=#1b5e20][СИГНАЛ ОЧИЩЕН: ПРОСЛУШАЙТЕ ЗАПИСЬ ДО КОНЦА][/color]"
		else:
			audio_subtitles.text = "[color=#555555][ПОМЕХИ: НАСТРОЙТЕ ЭКВАЛАЙЗЕР][/color]"

	if not is_test_mode and _is_audio_playing:
		_sync_audio_stream()

func _sync_audio_stream() -> void:
	if _audio_player:
		var f_lower := _current_audio_file.to_lower()
		var stream_path := "res://assets/audio/record_clear.wav"
		if f_lower == "memo.wav":
			stream_path = "res://assets/audio/memo.wav"
		elif f_lower == "eugene_vm.wav":
			stream_path = "res://assets/audio/eugene_vm.wav"
		var voice_stream := _load_wav_stream(stream_path)
		if voice_stream:
			if _audio_player.stream != voice_stream:
				_audio_player.stream = voice_stream
			if not _audio_player.playing:
				_audio_player.play(_audio_playback_time)
	var noise_map := [
		[_noise_low_player, "res://assets/audio/eq_noise_low.wav"],
		[_noise_mid_player, "res://assets/audio/eq_noise_mid.wav"],
		[_noise_high_player, "res://assets/audio/eq_noise_high.wav"],
	]
	for entry in noise_map:
		var np: AudioStreamPlayer = entry[0]
		var npath: String = entry[1]
		if np:
			var nstream := _load_wav_stream(npath)
			if nstream:
				if np.stream != nstream:
					np.stream = nstream
				if not np.playing:
					np.play()

func _get_audio_subtitle(file_name: String, clarity: Variant = true) -> String:
	var clarity_val: float = (1.0 if clarity else 0.0) if clarity is bool else float(clarity)
	var is_clear := clarity_val >= 1.0
	var f := file_name.strip_edges().to_lower()
	if not is_clear:
		return "[color=#555555][ПОМЕХИ: НАСТРОЙТЕ ЭКВАЛАЙЗЕР][/color]"
	if f == "memo.wav":
		return "[color=#000000][b]Саймон:[/b] «Восемь, восемь, пять, четыре»[/color]"
	if f == "memo_0922.wav":
		return "[color=#000000][b]Саймон:[/b] «Надо не забыть про ту самую щуку... В папке Игры лежит не только развлечение.»[/color]"
	if f == "eugene_vm.wav":
		return "[color=#000000][b]Юджин:[/b] «Запасной вариант готов. Не перепутай грузовик с боксом, а то номера похожи.»[/color]"
	return "[color=#000000][b]Саймон:[/b] «...время почти вышло. Грузовик 6-7-5-2... Она останется здесь навсегда...»[/color]"

func _show_audio_player(file_name: String = "record.wav") -> void:
	if not audio_overlay:
		return
	_current_audio_file = file_name
	_clean_playback_completed = false
	var f_lower := file_name.to_lower()
	if f_lower == "memo.wav":
		_current_audio_duration = 5.22
	elif f_lower == "eugene_vm.wav":
		_current_audio_duration = 7.24
	else:
		_current_audio_duration = AUDIO_DURATION
	var title_lbl := audio_overlay.get_node_or_null("Center/AudioDialog/DialogVBox/TitleBar/TitleLabel") as Label
	if title_lbl:
		title_lbl.text = "Звукозапись: %s (Voice Recorder v1.2)" % file_name
	var p := _get_eq_profile()
	if _eq_low_slider and _eq_mid_slider and _eq_high_slider:
		_eq_low_slider.set_value_no_signal(float(p["start_low"]))
		_eq_mid_slider.set_value_no_signal(float(p["start_mid"]))
		_eq_high_slider.set_value_no_signal(float(p["start_high"]))
	_refresh_eq_difficulty_ui()
	audio_overlay.visible = true
	_play_audio_record()

func _play_audio_record() -> void:
	_is_audio_playing = true
	_audio_playback_time = 0.0
	_clean_playback_completed = false
	if btn_play_audio:
		btn_play_audio.disabled = true
	if btn_stop_audio:
		btn_stop_audio.disabled = false
	if audio_progress:
		audio_progress.max_value = _current_audio_duration
		audio_progress.value = 0.0
	if audio_time_label:
		var tot := int(ceil(_current_audio_duration))
		audio_time_label.text = "00:00 / %02d:%02d" % [tot / 60, tot % 60]
	var is_test_mode: bool = get_tree() != null and bool(get_tree().root.get_meta("is_test", false))
	if is_test_mode and audio_subtitles:
		audio_subtitles.text = _get_audio_subtitle(_current_audio_file, 1.0)
	elif _eq_low_slider and _eq_high_slider:
		var mid_hz: float = _eq_mid_slider.value if _eq_mid_slider else 1025.0
		set_audio_equalizer(_eq_low_slider.value, _eq_high_slider.value, mid_hz)
	elif audio_subtitles:
		audio_subtitles.text = "[color=#333333][Аудиопоток: прослушайте запись в динамиках][/color]"

func _stop_audio_record() -> void:
	_is_audio_playing = false
	if _audio_player and _audio_player.playing:
		_audio_player.stop()
	for np in [_noise_low_player, _noise_mid_player, _noise_high_player]:
		if np and np.playing:
			np.stop()
	if btn_play_audio:
		btn_play_audio.disabled = false
	if btn_stop_audio:
		btn_stop_audio.disabled = true
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("stop_loop_sfx"):
		am.call("stop_loop_sfx", "record_static")

func _play_audio(method_name: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method(method_name):
		am.call(method_name)

func _on_audio_finished() -> void:
	_stop_audio_record()
	if audio_progress:
		audio_progress.value = _current_audio_duration
	if audio_time_label:
		var tot := int(ceil(_current_audio_duration))
		audio_time_label.text = "%02d:%02d / %02d:%02d" % [tot / 60, tot % 60, tot / 60, tot % 60]
	var low_v: float = _eq_low_slider.value if _eq_low_slider else 730.0
	var mid_v: float = _eq_mid_slider.value if _eq_mid_slider else 1025.0
	var high_v: float = _eq_high_slider.value if _eq_high_slider else 4900.0
	if _compute_eq_clarity(low_v, high_v, mid_v) >= 1.0:
		_clean_playback_completed = true
		if audio_subtitles:
			audio_subtitles.text = _get_audio_subtitle(_current_audio_file, 1.0)
	if GameState and _current_audio_file.to_lower() == "record.wav":
		GameState.mark_audio_listened()

## Быстрый вызов завершения аудио для автотестов
func simulate_audio_finish() -> void:
	_show_audio_player("record.wav")
	_on_audio_finished()

func _on_location_decrypted() -> void:
	_render_directory_contents()

func _on_folder_unlocked(_folder: String) -> void:
	_build_sidebar()
	_render_directory_contents()

