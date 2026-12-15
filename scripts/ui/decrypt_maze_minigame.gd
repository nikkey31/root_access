class_name DecryptMazeMinigame
extends Control

signal succeeded
signal failed

const ARENA_SIZE := Vector2(520, 300)
const PLAYER_HALF := 6.0

var _stage: int = 1
var _active: bool = false
var _simplified: bool = false
var _arena: Control
var _stage_lbl: Label
var _cursor_pos: Vector2 = Vector2(36, 240)
var _corridors: Array[Rect2] = []
var _start_rect: Rect2 = Rect2(16, 218, 48, 48)
var _goal_rect: Rect2 = Rect2()
var _spike_timer: float = 3.0
var _rng := RandomNumberGenerator.new()
var _jumpscare_triggered: bool = false
var _paused_for_error: bool = false
var _jumpscare_saved_pos: Vector2 = Vector2.ZERO
var _error_overlay: Control = null
var _scare_player: AudioStreamPlayer = null

func setup(simplified: bool = false) -> void:
	_simplified = simplified
	_stage = 1
	_active = false
	_jumpscare_triggered = false
	_paused_for_error = false
	_load_stage(1)

func _ready() -> void:
	_rng.randomize()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_load_stage(1)

func _process(delta: float) -> void:
	if _warp_grace_frames > 0:
		_warp_grace_frames -= 1
	if not _active or _paused_for_error:
		return
	if get_tree() and bool(get_tree().root.get_meta("is_test", false)):
		return
	_spike_timer -= delta
	if _spike_timer <= 0.0:
		var am := get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_sfx"):
			am.call("play_sfx", "hdd_spike", -0.5, 0.14, 1.0)
		var diff: int = GameState.current_difficulty if GameState else 0
		match diff:
			0: _spike_timer = _rng.randf_range(5.5, 9.0)
			1: _spike_timer = _rng.randf_range(3.2, 6.5)
			_: _spike_timer = _rng.randf_range(2.0, 4.5)

func _build_ui() -> void:
	if _scare_player == null:
		_scare_player = AudioStreamPlayer.new()
		_scare_player.bus = "Master"
		_scare_player.volume_db = 6.0
		add_child(_scare_player)
		var abs_path := ProjectSettings.globalize_path("res://assets/audio/jumpscare_error.wav")
		if FileAccess.file_exists(abs_path):
			_scare_player.stream = AudioStreamWAV.load_from_file(abs_path)
		elif ResourceLoader.exists("res://assets/audio/jumpscare_error.wav"):
			_scare_player.stream = load("res://assets/audio/jumpscare_error.wav") as AudioStream

	var bg := ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.72)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.1, 0.98)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.25, 0.95, 1.0, 1.0)
	sb.content_margin_left = 14
	sb.content_margin_top = 12
	sb.content_margin_right = 14
	sb.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "CRYPTO-TRACE // ТРИ СЛОЯ ЗАЩИТЫ (ВЕДИТЕ КВАДРАТ МЫШКОЙ)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(0.25, 0.95, 1.0, 1.0))
	vbox.add_child(title)

	_stage_lbl = Label.new()
	_stage_lbl.text = "Этап 1/3: Кликните на зелёный квадрат и ведите до цели"
	_stage_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_lbl.add_theme_color_override("font_color", Color(0.85, 0.95, 1.0, 1.0))
	vbox.add_child(_stage_lbl)

	_arena = Control.new()
	_arena.custom_minimum_size = ARENA_SIZE
	_arena.mouse_filter = Control.MOUSE_FILTER_STOP
	_arena.draw.connect(_on_arena_draw)
	_arena.gui_input.connect(_on_arena_gui_input)
	vbox.add_child(_arena)

	var cancel_btn := Button.new()
	cancel_btn.text = "Прервать (Сбой)"
	cancel_btn.pressed.connect(func(): emit_signal("failed"))
	vbox.add_child(cancel_btn)

static func get_stage_layout(diff: int, stage: int, simplified: bool = false) -> Dictionary:
	var corridors: Array[Rect2] = []
	var start_rect := Rect2(16, 222, 46, 46)
	var goal_rect := Rect2()
	var bonus: float = 10.0 if simplified else 0.0

	if diff == 0:
		# === ЛЁГКАЯ СЛОЖНОСТЬ ===
		if stage == 1:
			var w := 48.0 + bonus
			corridors = [
				Rect2(16, 222, 250, w),
				Rect2(218, 42, w, 228),
				Rect2(218, 42, 270, w),
			]
			goal_rect = Rect2(446, 44, 44, 44)
		elif stage == 2:
			var w := 42.0 + bonus
			corridors = [
				Rect2(230, 44, 260, w),
				Rect2(230, 44, w, 214),
				Rect2(36, 216, 236, w),
			]
			goal_rect = Rect2(36, 214, 44, 44)
		else:
			var w := 36.0 + bonus
			corridors = [
				Rect2(36, 216, 150, w),
				Rect2(150, 96, w, 156),
				Rect2(150, 96, 190, w),
				Rect2(304, 96, w, 150),
				Rect2(304, 210, 184, w),
			]
			goal_rect = Rect2(452, 206, 42, 42)
	elif diff == 1:
		# === СРЕДНЯЯ СЛОЖНОСТЬ ===
		if stage == 1:
			var w := 34.0 + bonus
			corridors = [
				Rect2(16, 226, 154, w),
				Rect2(136, 56, w, 204),
				Rect2(136, 56, 184, w),
				Rect2(286, 56, w, 160),
				Rect2(286, 182, 180, w),
				Rect2(432, 42, w, 174),
			]
			goal_rect = Rect2(430, 40, 40, 40)
		elif stage == 2:
			var w := 28.0 + bonus
			corridors = [
				Rect2(320, 44, 150, w),
				Rect2(320, 44, w, 216),
				Rect2(175, 232, 173, w),
				Rect2(175, 76, w, 184),
				Rect2(40, 76, 163, w),
				Rect2(40, 76, w, 178),
			]
			goal_rect = Rect2(36, 218, 38, 38)
		else:
			var w := 24.0 + bonus
			corridors = [
				Rect2(36, 222, 34, 34),
				Rect2(42, 40, w, 216),
				Rect2(42, 40, 140, w),
				Rect2(158, 40, w, 212),
				Rect2(158, 228, 144, w),
				Rect2(278, 68, w, 184),
				Rect2(278, 68, 138, w),
				Rect2(392, 68, w, 178),
				Rect2(392, 222, 102, w),
			]
			goal_rect = Rect2(458, 214, 38, 38)
	else:
		# === СЛОЖНАЯ СЛОЖНОСТЬ (3-й этап — ЛАБИРИНТ) ===
		if stage == 1:
			var w := 24.0 + bonus
			corridors = [
				Rect2(16, 232, 112, w),
				Rect2(104, 38, w, 218),
				Rect2(104, 38, 122, w),
				Rect2(202, 38, w, 218),
				Rect2(202, 232, 128, w),
				Rect2(306, 62, w, 194),
				Rect2(306, 62, 146, w),
				Rect2(428, 40, w, 46),
				Rect2(428, 40, 56, w),
			]
			goal_rect = Rect2(448, 34, 38, 38)
		elif stage == 2:
			var w := 22.0 + bonus
			corridors = [
				Rect2(448, 36, 36, 36),
				Rect2(454, 36, w, 226),
				Rect2(348, 240, 128, w),
				Rect2(348, 52, w, 210),
				Rect2(242, 52, 128, w),
				Rect2(242, 52, w, 192),
				Rect2(136, 222, 128, w),
				Rect2(136, 76, w, 168),
				Rect2(42, 76, 116, w),
				Rect2(42, 76, w, 180),
			]
			goal_rect = Rect2(36, 220, 36, 36)
		else:
			# Настоящий лабиринт с развилками и тупиками!
			var w := 20.0 + bonus
			corridors = [
				# Старт в (36, 220) и основной извилистый путь:
				Rect2(36, 220, 36, 36),
				Rect2(44, 120, w, 136),
				Rect2(44, 120, 100, w),
				Rect2(124, 36, w, 104),
				Rect2(124, 36, 152, w),
				Rect2(256, 36, w, 124),
				Rect2(174, 140, 102, w),
				Rect2(174, 140, w, 116),
				Rect2(174, 236, 156, w),
				Rect2(310, 96, w, 160),
				Rect2(310, 96, 110, w),
				Rect2(400, 96, w, 96),
				Rect2(340, 172, 80, w),
				Rect2(340, 172, w, 88),
				Rect2(340, 240, 150, w),
				# Ложные тупики и ответвления лабиринта:
				Rect2(44, 36, w, 90),     # тупик вверх от старта
				Rect2(44, 36, 62, w),     # ответвление влево-вверх
				Rect2(64, 236, 86, w),    # тупик вправо от старта
				Rect2(144, 120, 82, w),   # тупик по центру
				Rect2(276, 36, 146, w),   # длинный тупик сверху
				Rect2(402, 36, w, 46),    # загиб верхнего тупика
				Rect2(420, 96, 68, w),    # ложный ход вправо к краю
				Rect2(468, 96, w, 110),   # тупик вдоль правой стены
			]
			goal_rect = Rect2(456, 232, 36, 36)

	var result := {
		"corridors": corridors,
		"start_rect": start_rect,
		"goal_rect": goal_rect,
	}
	if stage == 2 or stage == 3:
		var prev_layout := get_stage_layout(diff, stage - 1, simplified)
		var prev_goal: Rect2 = prev_layout["goal_rect"]
		var padded_prev := prev_goal.grow(4.0)
		corridors.push_front(padded_prev)
	return result

func _load_stage(stage: int) -> void:
	_stage = stage
	var diff: int = GameState.current_difficulty if GameState else 0
	var layout := get_stage_layout(diff, stage, _simplified)
	_corridors = layout["corridors"]
	_start_rect = layout["start_rect"]
	_goal_rect = layout["goal_rect"]

	if stage > 1 and (not get_tree() or not bool(get_tree().root.get_meta("is_test", false))):
		var am := get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_sfx"):
			am.call("play_sfx", "hdd_spike", -2.0, 0.08, 1.05)

	var diff_name := "Лёгкий" if diff == 0 else ("Средний" if diff == 1 else "Сложный")
	if _stage_lbl:
		if stage == 1:
			_stage_lbl.text = "Этап 1/3 (%s): Кликните на зелёный квадрат и ведите до жёлтого" % diff_name
		elif stage == 2:
			_stage_lbl.text = "Этап 2/3 (%s): Карта сменилась! Ведите квадрат до жёлтого" % diff_name
		else:
			if diff == 2:
				_stage_lbl.text = "Этап 3/3 (ЛАБИРИНТ): Найдите путь к КРАСНОМУ квадрату!"
			else:
				_stage_lbl.text = "Этап 3/3 (%s): Финальный слой! Дойдите до КРАСНОГО квадрата" % diff_name

	if _arena:
		_arena.queue_redraw()

func _on_arena_gui_input(event: InputEvent) -> void:
	if _paused_for_error:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if not _active and _stage == 1:
			if _start_rect.has_point(event.position):
				_active = true
				_cursor_pos = event.position
				_spike_timer = _rng.randf_range(2.2, 5.0)
				_arena.queue_redraw()
	elif event is InputEventMouseMotion and _active:
		check_cursor_position(event.position)

func _is_point_safe(pt: Vector2) -> bool:
	if _goal_rect.has_point(pt):
		return true
	if _stage == 1 and _start_rect.has_point(pt):
		return true
	for r in _corridors:
		if r.has_point(pt):
			return true
	return false

func check_cursor_position(pos: Vector2) -> void:
	if _paused_for_error:
		return
	if _warp_grace_frames > 0 and pos.distance_to(_jumpscare_saved_pos) > 36.0:
		return
	_cursor_pos = pos
	var player_rect := Rect2(pos - Vector2(PLAYER_HALF, PLAYER_HALF), Vector2(PLAYER_HALF * 2.0, PLAYER_HALF * 2.0))

	var is_test_mode: bool = get_tree() != null and bool(get_tree().root.get_meta("is_test", false))
	if _stage == 3 and not _jumpscare_triggered and not is_test_mode:
		if pos.distance_to(_goal_rect.get_center()) < 120.0:
			_trigger_stage3_jumpscare(pos)
			return

	if _goal_rect.grow(-2.0).has_point(pos):
		if _stage < 3:
			_load_stage(_stage + 1)
		else:
			_active = false
			emit_signal("succeeded")
		return

	# Проверяем все 9 контрольных точек квадрата игрока (углы, середины рёбер, центр)
	var offsets := [
		Vector2(0, 0),
		Vector2(-PLAYER_HALF, -PLAYER_HALF),
		Vector2(PLAYER_HALF, -PLAYER_HALF),
		Vector2(-PLAYER_HALF, PLAYER_HALF),
		Vector2(PLAYER_HALF, PLAYER_HALF),
		Vector2(0, -PLAYER_HALF),
		Vector2(0, PLAYER_HALF),
		Vector2(-PLAYER_HALF, 0),
		Vector2(PLAYER_HALF, 0),
	]
	for off in offsets:
		if not _is_point_safe(pos + off):
			_active = false
			emit_signal("failed")
			return

	if _arena:
		_arena.queue_redraw()

func _on_arena_draw() -> void:
	_arena.draw_rect(Rect2(Vector2.ZERO, ARENA_SIZE), Color(0.14, 0.04, 0.06))
	for r in _corridors:
		_arena.draw_rect(r, Color(0.12, 0.24, 0.34))

	if not _active and _stage == 1:
		_arena.draw_rect(_start_rect, Color(0.2, 0.95, 0.3))

	var goal_col := Color(0.95, 0.15, 0.15) if _stage == 3 else Color(0.95, 0.85, 0.15)
	_arena.draw_rect(_goal_rect, goal_col)

	if _active:
		_arena.draw_rect(Rect2(_cursor_pos - Vector2(PLAYER_HALF, PLAYER_HALF), Vector2(PLAYER_HALF * 2.0, PLAYER_HALF * 2.0)), Color(0.3, 1.0, 1.0))

func _trigger_stage3_jumpscare(pos: Vector2) -> void:
	_jumpscare_triggered = true
	_paused_for_error = true
	_jumpscare_saved_pos = pos

	if _scare_player and _scare_player.stream != null:
		_scare_player.play(0.0)

	if _error_overlay and is_instance_valid(_error_overlay):
		_error_overlay.queue_free()

	var overlay := ColorRect.new()
	overlay.name = "JumpscareErrorOverlay"
	overlay.color = Color(0.0, 0.0, 0.0, 0.72)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 50
	add_child(overlay)
	_error_overlay = overlay

	var flash := ColorRect.new()
	flash.color = Color(1.0, 0.12, 0.12, 0.88)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(flash)
	var flash_tw := create_tween()
	flash_tw.tween_property(flash, "color:a", 0.0, 0.18)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var dialog := PanelContainer.new()
	dialog.custom_minimum_size = Vector2(560, 260)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.84, 0.83, 0.80, 1.0)
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 3
	sb.border_color = Color(0.98, 0.98, 0.98, 1.0)
	dialog.add_theme_stylebox_override("panel", sb)
	center.add_child(dialog)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	dialog.add_child(vbox)

	var title_bar := ColorRect.new()
	title_bar.color = Color(0.68, 0.0, 0.0, 1.0)
	title_bar.custom_minimum_size = Vector2(0, 32)
	vbox.add_child(title_bar)

	var title_lbl := Label.new()
	title_lbl.text = "  [!] КРИТИЧЕСКАЯ СИСТЕМНАЯ ОШИБКА: KERNEL32.DLL"
	title_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 13)
	title_lbl.add_theme_color_override("font_color", Color.WHITE)
	title_bar.add_child(title_lbl)

	var body_margin := MarginContainer.new()
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_margin.add_theme_constant_override("margin_left", 22)
	body_margin.add_theme_constant_override("margin_right", 22)
	body_margin.add_theme_constant_override("margin_top", 10)
	body_margin.add_theme_constant_override("margin_bottom", 14)
	vbox.add_child(body_margin)

	var body_vbox := VBoxContainer.new()
	body_vbox.add_theme_constant_override("separation", 16)
	body_margin.add_child(body_vbox)

	var msg_lbl := Label.new()
	msg_lbl.text = "FATAL ERROR 0x800F0417 // SECTOR CORRUPTION\n\nОбнаружено несанкционированное обращение к location.enc.\nПамять ядра повреждена. Поток ввода экстренно остановлен."
	msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	msg_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	msg_lbl.add_theme_font_size_override("font_size", 13)
	msg_lbl.add_theme_color_override("font_color", Color.BLACK)
	body_vbox.add_child(msg_lbl)

	var skip_btn := Button.new()
	skip_btn.text = "Пропустить"
	skip_btn.custom_minimum_size = Vector2(160, 34)
	skip_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	skip_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	skip_btn.pressed.connect(_dismiss_jumpscare_error)
	body_vbox.add_child(skip_btn)
	skip_btn.grab_focus()

	var shake_tw := create_tween()
	for i in range(8):
		var ox := 14.0 if i % 2 == 0 else -14.0
		var oy := -8.0 if i % 3 == 0 else 8.0
		shake_tw.tween_property(center, "position", Vector2(ox, oy), 0.03)
	shake_tw.tween_property(center, "position", Vector2.ZERO, 0.03)

var _warp_grace_frames: int = 0

func _dismiss_jumpscare_error() -> void:
	if _error_overlay and is_instance_valid(_error_overlay):
		_error_overlay.queue_free()
	_error_overlay = null
	_cursor_pos = _jumpscare_saved_pos
	_warp_grace_frames = 4
	_paused_for_error = false
	if _arena and is_inside_tree():
		var target_ui_pos := _arena.get_global_rect().position + _jumpscare_saved_pos
		var node: Node = self
		var warped_via_desktop := false
		while node:
			if node.has_method("warp_cursor_to_ui"):
				node.call("warp_cursor_to_ui", target_ui_pos)
				warped_via_desktop = true
				break
			node = node.get_parent()
		if not warped_via_desktop:
			get_viewport().warp_mouse(target_ui_pos)
		_arena.queue_redraw()
