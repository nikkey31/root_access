class_name LockScreen
extends Control

signal unlocked

var _root_ctrl: Control
var _password_input: LineEdit
var _hint_label: Label
var _error_label: Label
var _protocol_panel: PanelContainer
var _difficulty_btn: Button
var _difficulty_popup: PanelContainer
var _selected_difficulty: int = 0
var _fail_count: int = 0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size
	z_index = 50
	mouse_filter = Control.MOUSE_FILTER_STOP
	if get_tree() and bool(get_tree().root.get_meta("is_test", false)):
		visible = false
		return
	_root_ctrl = Control.new()
	_root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root_ctrl)
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.0, 0.35, 0.45, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_root_ctrl.add_child(bg)

	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 20
	top_bar.offset_top = 14
	top_bar.offset_right = -20
	top_bar.add_theme_constant_override("separation", 10)
	_root_ctrl.add_child(top_bar)

	var sys_lbl := Label.new()
	sys_lbl.text = "FARA OS // Panasonic Toughbook CF-27"
	sys_lbl.add_theme_color_override("font_color", Color(0.75, 0.85, 0.98, 1.0))
	sys_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(sys_lbl)

	var clock_lbl := Label.new()
	clock_lbl.text = "02:15 | 02.10.2009"
	clock_lbl.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0, 1.0))
	top_bar.add_child(clock_lbl)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ctrl.add_child(center)

	var has_save: bool = GameState != null and GameState.has_save_data()

	var panel := PanelContainer.new()
	panel.name = "LoginPanel"
	panel.custom_minimum_size = Vector2(460, 290)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.75, 0.75, 0.75, 1.0)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.95, 0.95, 0.95, 1.0)
	sb.content_margin_left = 18
	sb.content_margin_top = 14
	sb.content_margin_right = 18
	sb.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var header := ColorRect.new()
	header.color = Color(0.0, 0.0, 0.5, 1.0)
	header.custom_minimum_size = Vector2(0, 28)
	vbox.add_child(header)

	var header_row := HBoxContainer.new()
	header_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	header_row.offset_left = 4
	header_row.offset_right = -3
	header_row.offset_top = 2
	header_row.offset_bottom = -2
	header_row.add_theme_constant_override("separation", 6)
	header.add_child(header_row)

	var header_lbl := Label.new()
	header_lbl.text = " Вход в систему (FARA OS)"
	header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header_lbl.add_theme_color_override("font_color", Color.WHITE)
	header_row.add_child(header_lbl)

	var settings_btn := Button.new()
	settings_btn.name = "LockSettingsButton"
	settings_btn.tooltip_text = "Настройки"
	settings_btn.custom_minimum_size = Vector2(24, 22)
	settings_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var gear_tex := _load_settings_icon()
	if gear_tex != null:
		settings_btn.icon = gear_tex
		settings_btn.expand_icon = true
	else:
		settings_btn.text = "⚙"
	settings_btn.pressed.connect(_open_settings_overlay)
	header_row.add_child(settings_btn)

	# Переключатель сверху того же окна
	var toggle_row := HBoxContainer.new()
	toggle_row.add_theme_constant_override("separation", 8)
	vbox.add_child(toggle_row)

	var group := ButtonGroup.new()

	var btn_new_mode := Button.new()
	btn_new_mode.text = "Начать расследование"
	btn_new_mode.toggle_mode = true
	btn_new_mode.button_group = group
	btn_new_mode.button_pressed = true
	btn_new_mode.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggle_row.add_child(btn_new_mode)

	var btn_acc_mode := Button.new()
	btn_acc_mode.text = "Войти в аккаунт"
	btn_acc_mode.toggle_mode = true
	btn_acc_mode.button_group = group
	btn_acc_mode.disabled = not has_save
	btn_acc_mode.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggle_row.add_child(btn_acc_mode)

	var user_lbl := Label.new()
	user_lbl.text = "Учётная запись: S.RUCKLIN"
	user_lbl.add_theme_color_override("font_color", Color.BLACK)
	vbox.add_child(user_lbl)

	_hint_label = Label.new()
	_hint_label.text = "Пароль: имя кошки + год её рождения (капсом)"
	_hint_label.add_theme_color_override("font_color", Color(0.15, 0.15, 0.15, 1.0))
	vbox.add_child(_hint_label)

	_password_input = LineEdit.new()
	_password_input.placeholder_text = "Введите пароль..."
	_password_input.secret = true
	_password_input.text_changed.connect(_on_password_text_changed)
	_password_input.text_submitted.connect(_on_password_submitted)
	vbox.add_child(_password_input)

	_error_label = Label.new()
	_error_label.text = ""
	_error_label.add_theme_color_override("font_color", Color(0.55, 0.0, 0.0, 1.0))
	vbox.add_child(_error_label)

	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 8)
	vbox.add_child(diff_row)

	var diff_lbl := Label.new()
	diff_lbl.text = "Сложность:"
	diff_lbl.add_theme_color_override("font_color", Color.BLACK)
	diff_row.add_child(diff_lbl)

	const DIFF_NAMES := ["Лёгкая", "Средняя", "Сложная"]
	_difficulty_btn = Button.new()
	_difficulty_btn.text = "Лёгкая"
	_difficulty_btn.custom_minimum_size = Vector2(150, 0)
	_difficulty_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	diff_row.add_child(_difficulty_btn)

	var arrow_lbl := Label.new()
	arrow_lbl.text = "▼"
	arrow_lbl.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	arrow_lbl.offset_left = -22
	arrow_lbl.offset_right = -6
	arrow_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	arrow_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arrow_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow_lbl.add_theme_font_size_override("font_size", 10)
	arrow_lbl.add_theme_color_override("font_color", Color.BLACK)
	_difficulty_btn.add_child(arrow_lbl)

	_difficulty_popup = PanelContainer.new()
	_difficulty_popup.visible = false
	_difficulty_popup.z_index = 20
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.83, 0.82, 0.78, 1.0)
	ps.border_width_left = 2
	ps.border_width_top = 2
	ps.border_width_right = 2
	ps.border_width_bottom = 2
	ps.border_color = Color(0.25, 0.25, 0.25, 1.0)
	ps.content_margin_left = 2
	ps.content_margin_top = 2
	ps.content_margin_right = 2
	ps.content_margin_bottom = 2
	_difficulty_popup.add_theme_stylebox_override("panel", ps)
	_root_ctrl.add_child(_difficulty_popup)

	var pop_vbox := VBoxContainer.new()
	pop_vbox.add_theme_constant_override("separation", 1)
	_difficulty_popup.add_child(pop_vbox)

	var normal_item := StyleBoxFlat.new()
	normal_item.bg_color = Color(0.83, 0.82, 0.78, 1.0)
	normal_item.content_margin_left = 8
	normal_item.content_margin_right = 8
	normal_item.content_margin_top = 3
	normal_item.content_margin_bottom = 3
	var hover_item := StyleBoxFlat.new()
	hover_item.bg_color = Color(0.0, 0.0, 0.5, 1.0)
	hover_item.content_margin_left = 8
	hover_item.content_margin_right = 8
	hover_item.content_margin_top = 3
	hover_item.content_margin_bottom = 3

	for i in range(DIFF_NAMES.size()):
		var item_btn := Button.new()
		item_btn.text = DIFF_NAMES[i]
		item_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item_btn.custom_minimum_size = Vector2(146, 0)
		item_btn.add_theme_stylebox_override("normal", normal_item)
		item_btn.add_theme_stylebox_override("hover", hover_item)
		item_btn.add_theme_stylebox_override("pressed", hover_item)
		item_btn.add_theme_color_override("font_color", Color.BLACK)
		item_btn.add_theme_color_override("font_hover_color", Color.WHITE)
		item_btn.add_theme_color_override("font_pressed_color", Color.WHITE)
		var idx := i
		item_btn.pressed.connect(func():
			_set_difficulty_ui(idx, DIFF_NAMES)
			_difficulty_popup.visible = false
		)
		pop_vbox.add_child(item_btn)

	_difficulty_btn.pressed.connect(func():
		if _difficulty_btn.disabled:
			return
		_difficulty_popup.visible = not _difficulty_popup.visible
		if _difficulty_popup.visible:
			_difficulty_popup.position = _difficulty_btn.global_position + Vector2(0, _difficulty_btn.size.y)
			_difficulty_popup.size = Vector2(_difficulty_btn.size.x, 0)
	)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)

	var login_btn := Button.new()
	login_btn.text = "Войти"
	login_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_row.add_child(login_btn)

	var dossier_btn := Button.new()
	dossier_btn.text = "Досье по делу"
	dossier_btn.pressed.connect(_open_dossier_overlay)
	btn_row.add_child(dossier_btn)

	# Несворачиваемое уведомление-календарь в правом нижнем углу
	var cal_panel := PanelContainer.new()
	cal_panel.name = "CalendarNotification"
	cal_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cal_panel.offset_left = -320
	cal_panel.offset_top = -125
	cal_panel.offset_right = -20
	cal_panel.offset_bottom = -20
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.98, 0.96, 0.85, 1.0)
	csb.border_width_left = 2
	csb.border_width_top = 2
	csb.border_width_right = 2
	csb.border_width_bottom = 2
	csb.border_color = Color(0.25, 0.25, 0.3, 1.0)
	csb.content_margin_left = 12
	csb.content_margin_top = 10
	csb.content_margin_right = 12
	csb.content_margin_bottom = 10
	cal_panel.add_theme_stylebox_override("panel", csb)
	_root_ctrl.add_child(cal_panel)

	var cal_lbl := Label.new()
	cal_lbl.text = "Уведомление: Календарь\nСобытия, назначенные на сегодня:\n«День рождения Мурки, 5 лет 🎂»"
	cal_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cal_lbl.add_theme_color_override("font_color", Color.BLACK)
	cal_panel.add_child(cal_lbl)

	var is_account_mode := [false]
	btn_new_mode.pressed.connect(func():
		is_account_mode[0] = false
		if GameState:
			GameState.reset_state()
			GameState.current_difficulty = _selected_difficulty as GameState.Difficulty
		_difficulty_btn.disabled = false
		_difficulty_popup.visible = false
		_hint_label.visible = true
		_password_input.visible = true
		_error_label.visible = true
		cal_panel.visible = true
		login_btn.text = "Войти"
		_error_label.text = ""
	)
	btn_acc_mode.pressed.connect(func():
		is_account_mode[0] = true
		if GameState:
			GameState.load_game()
			_set_difficulty_ui(int(GameState.current_difficulty), DIFF_NAMES)
		_difficulty_btn.disabled = true
		_difficulty_popup.visible = false
		_hint_label.visible = false
		_password_input.visible = false
		_error_label.visible = false
		cal_panel.visible = false
		login_btn.text = "Войти под пользователем"
		_error_label.text = ""
	)
	login_btn.pressed.connect(func():
		if is_account_mode[0]:
			_unlock_existing_session()
		else:
			_on_password_submitted(_password_input.text)
	)

func _set_difficulty_ui(index: int, names: Array) -> void:
	_selected_difficulty = clampi(index, 0, names.size() - 1)
	if _difficulty_btn:
		_difficulty_btn.text = str(names[_selected_difficulty])
	if GameState:
		GameState.current_difficulty = _selected_difficulty as GameState.Difficulty

func _unlock_existing_session() -> void:
	if GameState:
		GameState.is_os_unlocked = true
		GameState.emit_signal("os_unlocked")
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	visible = false
	emit_signal("unlocked")
	queue_free()

func _on_difficulty_selected(index: int) -> void:
	if GameState:
		GameState.current_difficulty = index as GameState.Difficulty

func _on_password_text_changed(new_text: String) -> void:
	if _password_input == null:
		return
	var filtered := ""
	for i in range(new_text.length()):
		var ch := new_text[i]
		var code := ch.unicode_at(0)
		var is_latin_upper := code >= 65 and code <= 90
		var is_latin_lower := code >= 97 and code <= 122
		var is_digit := code >= 48 and code <= 57
		if is_latin_upper or is_latin_lower or is_digit:
			filtered += ch
	if filtered != new_text:
		var caret := _password_input.caret_column
		_password_input.text = filtered
		_password_input.caret_column = mini(caret, filtered.length())

func _on_password_submitted(text: String) -> void:
	if GameState and text.strip_edges().replace(" ", "") == GameState.OS_PASSWORD:
		GameState.reset_state()
		GameState.current_difficulty = _selected_difficulty as GameState.Difficulty
		GameState.clear_save_data()
		GameState.verify_os_password(text)
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
		visible = false
		emit_signal("unlocked")
		queue_free()
		return

	_fail_count += 1
	if _error_label:
		_error_label.text = "Неверный пароль. Попробуйте снова."

func _show_lock_thought(text: String) -> void:
	if _root_ctrl == null:
		return
	var existing := _root_ctrl.get_node_or_null("LockThoughtBox")
	if existing:
		existing.queue_free()
	var box := PanelContainer.new()
	box.name = "LockThoughtBox"
	box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	box.offset_left = 120
	box.offset_right = -120
	box.offset_top = -74
	box.offset_bottom = -18
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.03, 0.04, 0.94)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.75, 0.75, 0.75, 1.0)
	sb.content_margin_left = 14
	sb.content_margin_top = 10
	sb.content_margin_right = 14
	sb.content_margin_bottom = 10
	box.add_theme_stylebox_override("panel", sb)
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", Color.WHITE)
	box.add_child(lbl)
	_root_ctrl.add_child(box)

func _load_portrait_texture(base_name: String) -> Texture2D:
	for ext in ["png", "jpg", "jpeg", "webp"]:
		var res_path := "res://assets/portraits/%s.%s" % [base_name, ext]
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

func _open_dossier_overlay() -> void:
	if _root_ctrl == null:
		return
	var existing := _root_ctrl.get_node_or_null("DossierOverlay")
	if existing:
		existing.visible = true
		return

	var overlay := ColorRect.new()
	overlay.name = "DossierOverlay"
	overlay.color = Color(0.0, 0.0, 0.0, 0.6)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 40
	_root_ctrl.add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var win := PanelContainer.new()
	win.custom_minimum_size = Vector2(920, 650)
	var wsb := StyleBoxFlat.new()
	wsb.bg_color = Color(0.75, 0.75, 0.75, 1.0)
	wsb.border_width_left = 2
	wsb.border_width_top = 2
	wsb.border_width_right = 2
	wsb.border_width_bottom = 2
	wsb.border_color = Color(0.95, 0.95, 0.95, 1.0)
	wsb.content_margin_left = 8
	wsb.content_margin_top = 8
	wsb.content_margin_right = 8
	wsb.content_margin_bottom = 8
	win.add_theme_stylebox_override("panel", wsb)
	center.add_child(win)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	win.add_child(vbox)

	var title_bar := PanelContainer.new()
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.0, 0.0, 0.5, 1.0)
	tsb.content_margin_left = 8
	tsb.content_margin_right = 6
	tsb.content_margin_top = 4
	tsb.content_margin_bottom = 4
	title_bar.add_theme_stylebox_override("panel", tsb)
	vbox.add_child(title_bar)

	var title_row := HBoxContainer.new()
	title_bar.add_child(title_row)

	var title_lbl := Label.new()
	title_lbl.text = "ДЕЛО №412: МАТЕРИАЛЫ ДОСЬЕ"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_color_override("font_color", Color.WHITE)
	title_row.add_child(title_lbl)

	var close_x := Button.new()
	close_x.text = " X "
	close_x.pressed.connect(func(): overlay.queue_free())
	title_row.add_child(close_x)

	var img_frame := PanelContainer.new()
	img_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.12, 0.12, 0.14, 1.0)
	fsb.border_width_left = 2
	fsb.border_width_top = 2
	fsb.border_width_right = 2
	fsb.border_width_bottom = 2
	fsb.border_color = Color(0.3, 0.3, 0.3, 1.0)
	img_frame.add_theme_stylebox_override("panel", fsb)
	vbox.add_child(img_frame)

	var tex_rect := TextureRect.new()
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	img_frame.add_child(tex_rect)

	var pages: Array[Texture2D] = [
		_load_portrait_texture("dossier_1"),
		_load_portrait_texture("dossier_2"),
	]
	var cur_idx := [0]

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	vbox.add_child(footer)

	var prev_btn := Button.new()
	prev_btn.text = "◄ Лист 1"
	footer.add_child(prev_btn)

	var page_lbl := Label.new()
	page_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page_lbl.add_theme_color_override("font_color", Color.BLACK)
	footer.add_child(page_lbl)

	var next_btn := Button.new()
	next_btn.text = "Лист 2 ►"
	footer.add_child(next_btn)

	var close_btn := Button.new()
	close_btn.text = "Закрыть"
	close_btn.pressed.connect(func(): overlay.queue_free())
	footer.add_child(close_btn)

	var update_page := func(idx: int) -> void:
		cur_idx[0] = clampi(idx, 0, pages.size() - 1)
		tex_rect.texture = pages[cur_idx[0]]
		page_lbl.text = "Лист %d из %d" % [cur_idx[0] + 1, pages.size()]
		prev_btn.disabled = (cur_idx[0] == 0)
		next_btn.disabled = (cur_idx[0] == pages.size() - 1)

	prev_btn.pressed.connect(func(): update_page.call(cur_idx[0] - 1))
	next_btn.pressed.connect(func(): update_page.call(cur_idx[0] + 1))
	update_page.call(0)


func _load_settings_icon() -> Texture2D:
	var path := "res://assets/icons/settings.png"
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


func _open_settings_overlay() -> void:
	if _root_ctrl == null:
		return
	var existing := _root_ctrl.get_node_or_null("SettingsOverlay")
	if existing != null:
		return

	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_window_open"):
		am.call("play_window_open")

	var overlay := ColorRect.new()
	overlay.name = "SettingsOverlay"
	overlay.color = Color(0.0, 0.0, 0.0, 0.45)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 40
	_root_ctrl.add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var win := PanelContainer.new()
	win.custom_minimum_size = Vector2(540, 420)
	var wsb := StyleBoxFlat.new()
	wsb.bg_color = Color(0.75, 0.75, 0.75, 1.0)
	wsb.border_width_left = 2
	wsb.border_width_top = 2
	wsb.border_width_right = 2
	wsb.border_width_bottom = 2
	wsb.border_color = Color(0.95, 0.95, 0.95, 1.0)
	wsb.content_margin_left = 4
	wsb.content_margin_top = 4
	wsb.content_margin_right = 4
	wsb.content_margin_bottom = 4
	win.add_theme_stylebox_override("panel", wsb)
	center.add_child(win)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	win.add_child(vbox)

	var title_bar := PanelContainer.new()
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.0, 0.0, 0.5, 1.0)
	tsb.content_margin_left = 6
	tsb.content_margin_right = 4
	tsb.content_margin_top = 4
	tsb.content_margin_bottom = 4
	title_bar.add_theme_stylebox_override("panel", tsb)
	vbox.add_child(title_bar)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 6)
	title_bar.add_child(title_row)

	var gear_tex := _load_settings_icon()
	if gear_tex != null:
		var ico := TextureRect.new()
		ico.texture = gear_tex
		ico.custom_minimum_size = Vector2(18, 18)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		title_row.add_child(ico)

	var title_lbl := Label.new()
	title_lbl.text = "Настройки (FARA OS)"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_color_override("font_color", Color.WHITE)
	title_row.add_child(title_lbl)

	var close_overlay := func() -> void:
		var audio := get_node_or_null("/root/AudioManager")
		if audio and audio.has_method("play_window_close"):
			audio.call("play_window_close")
		overlay.queue_free()

	var close_x := Button.new()
	close_x.text = " X "
	close_x.pressed.connect(close_overlay)
	title_row.add_child(close_x)

	var settings_scene: PackedScene = load("res://scenes/apps/Settings.tscn")
	var settings_app: Control = settings_scene.instantiate()
	settings_app.set("show_close_button", true)
	settings_app.size_flags_vertical = Control.SIZE_EXPAND_FILL
	settings_app.connect("close_requested", close_overlay)
	vbox.add_child(settings_app)
