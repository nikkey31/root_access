class_name SettingsApp
extends Control

## Приложение «Настройки» FARA OS (Звук, Экран, ЭЛТ-монитор).
## Используется как отдельное окно на рабочем столе и как фиксированная
## модальная панель на экране блокировки.

signal close_requested

const C_FACE := Color(0.753, 0.753, 0.753, 1.0)
const C_NAVY := Color(0.0, 0.0, 0.502, 1.0)
const C_BORDER_LIGHT := Color(0.95, 0.95, 0.95, 1.0)
const C_BORDER_DARK := Color(0.32, 0.32, 0.32, 1.0)

@export var show_close_button: bool = false

var _master_slider: HSlider
var _master_pct: Label
var _sfx_slider: HSlider
var _sfx_pct: Label
var _ambient_slider: HSlider
var _ambient_pct: Label
var _mute_check: CheckBox
var _crt_check: CheckBox
var _fullscreen_check: CheckBox
var _close_btn: Button
var _syncing: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build_ui()
	_sync_from_audio_manager()
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_signal("settings_changed") and not am.settings_changed.is_connected(_sync_from_audio_manager):
		am.settings_changed.connect(_sync_from_audio_manager)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = C_FACE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 12)
	margin.add_child(root_vbox)

	# --- Секция: Звук ---
	var audio_box := _make_group_box("Параметры звука")
	root_vbox.add_child(audio_box["panel"])
	var audio_vbox: VBoxContainer = audio_box["vbox"]

	var master_row := _make_slider_row("Общая громкость:")
	audio_vbox.add_child(master_row["row"])
	_master_slider = master_row["slider"]
	_master_pct = master_row["pct"]
	_master_slider.value_changed.connect(_on_master_changed)

	var sfx_row := _make_slider_row("Эффекты (SFX):")
	audio_vbox.add_child(sfx_row["row"])
	_sfx_slider = sfx_row["slider"]
	_sfx_pct = sfx_row["pct"]
	_sfx_slider.value_changed.connect(_on_sfx_changed)

	var amb_row := _make_slider_row("Фон (дождь, ЭЛТ):")
	audio_vbox.add_child(amb_row["row"])
	_ambient_slider = amb_row["slider"]
	_ambient_pct = amb_row["pct"]
	_ambient_slider.value_changed.connect(_on_ambient_changed)

	var mute_row := HBoxContainer.new()
	mute_row.add_theme_constant_override("separation", 10)
	audio_vbox.add_child(mute_row)

	_mute_check = CheckBox.new()
	_mute_check.text = "Отключить весь звук (Mute)"
	RetroWidgets.apply_retro_checkbox(_mute_check)
	_mute_check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mute_check.toggled.connect(_on_mute_toggled)
	mute_row.add_child(_mute_check)

	var test_snd_btn := Button.new()
	test_snd_btn.text = "Проверить звук"
	test_snd_btn.pressed.connect(_on_test_sound_pressed)
	mute_row.add_child(test_snd_btn)

	# --- Секция: Экран ---
	var video_box := _make_group_box("Экран и изображение")
	root_vbox.add_child(video_box["panel"])
	var video_vbox: VBoxContainer = video_box["vbox"]

	_fullscreen_check = CheckBox.new()
	_fullscreen_check.text = "Полноэкранный режим"
	RetroWidgets.apply_retro_checkbox(_fullscreen_check)
	_fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	video_vbox.add_child(_fullscreen_check)

	_crt_check = CheckBox.new()
	_crt_check.text = "Эффект ЭЛТ-монитора (искривление и сканлайны)"
	RetroWidgets.apply_retro_checkbox(_crt_check)
	_crt_check.toggled.connect(_on_crt_toggled)
	video_vbox.add_child(_crt_check)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(spacer)

	# --- Нижняя панель кнопок ---
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	root_vbox.add_child(footer)

	var info_lbl := Label.new()
	info_lbl.text = "Настройки сохраняются автоматически"
	info_lbl.add_theme_color_override("font_color", Color(0.25, 0.25, 0.25, 1.0))
	info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(info_lbl)

	var reset_btn := Button.new()
	reset_btn.text = "По умолчанию"
	reset_btn.pressed.connect(_on_reset_pressed)
	footer.add_child(reset_btn)

	_close_btn = Button.new()
	_close_btn.text = "Закрыть"
	_close_btn.visible = show_close_button
	_close_btn.pressed.connect(func():
		_play_click()
		close_requested.emit()
	)
	footer.add_child(_close_btn)


func _make_group_box(title: String) -> Dictionary:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.79, 0.79, 0.79, 1.0)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = C_BORDER_DARK
	sb.content_margin_left = 10
	sb.content_margin_top = 8
	sb.content_margin_right = 10
	sb.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", sb)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var hdr := Label.new()
	hdr.text = title
	hdr.add_theme_color_override("font_color", C_NAVY)
	vbox.add_child(hdr)

	return {"panel": panel, "vbox": vbox}


func _make_slider_row(label_text: String) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(155, 0)
	lbl.add_theme_color_override("font_color", Color.BLACK)
	row.add_child(lbl)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	RetroWidgets.apply_retro_slider(slider, false)
	row.add_child(slider)

	var pct := Label.new()
	pct.text = "100%"
	pct.custom_minimum_size = Vector2(44, 0)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pct.add_theme_color_override("font_color", Color.BLACK)
	row.add_child(pct)

	return {"row": row, "slider": slider, "pct": pct}


func _sync_from_audio_manager() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am == null:
		return
	_syncing = true
	var mv := float(am.get("master_volume"))
	var sv := float(am.get("sfx_volume"))
	var av := float(am.get("ambient_volume"))
	var muted := bool(am.get("is_muted"))
	var crt := bool(am.get("crt_enabled"))
	var fs := bool(am.get("fullscreen"))

	_master_slider.value = round(mv * 100.0)
	_master_pct.text = "%d%%" % int(round(mv * 100.0))
	_sfx_slider.value = round(sv * 100.0)
	_sfx_pct.text = "%d%%" % int(round(sv * 100.0))
	_ambient_slider.value = round(av * 100.0)
	_ambient_pct.text = "%d%%" % int(round(av * 100.0))
	_mute_check.button_pressed = muted
	_crt_check.button_pressed = crt
	_fullscreen_check.button_pressed = fs
	_syncing = false


func _on_master_changed(val: float) -> void:
	if _syncing:
		return
	_master_pct.text = "%d%%" % int(round(val))
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_master_volume"):
		am.call("set_master_volume", val / 100.0)


func _on_sfx_changed(val: float) -> void:
	if _syncing:
		return
	_sfx_pct.text = "%d%%" % int(round(val))
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_sfx_volume"):
		am.call("set_sfx_volume", val / 100.0)


func _on_ambient_changed(val: float) -> void:
	if _syncing:
		return
	_ambient_pct.text = "%d%%" % int(round(val))
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_ambient_volume"):
		am.call("set_ambient_volume", val / 100.0)


func _on_mute_toggled(pressed: bool) -> void:
	if _syncing:
		return
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_muted"):
		am.call("set_muted", pressed)


func _on_crt_toggled(pressed: bool) -> void:
	if _syncing:
		return
	_play_click()
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_crt_enabled"):
		am.call("set_crt_enabled", pressed)


func _on_fullscreen_toggled(pressed: bool) -> void:
	if _syncing:
		return
	_play_click()
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_fullscreen"):
		am.call("set_fullscreen", pressed)


func _on_test_sound_pressed() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_notify"):
		am.call("play_notify")


func _on_reset_pressed() -> void:
	_play_click()
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("reset_settings"):
		am.call("reset_settings")


func _play_click() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_mouse_click"):
		am.call("play_mouse_click")
