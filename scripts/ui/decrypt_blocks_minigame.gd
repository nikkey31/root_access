class_name DecryptBlocksMinigame
extends Control

signal succeeded
signal failed

const TILE_SIZE: int = 44

const BOX_COLORS: Array[Color] = [
	Color(0.95, 0.55, 0.15), # 0: Оранжевый
	Color(0.25, 0.68, 1.0),  # 1: Синий
	Color(0.78, 0.38, 0.98), # 2: Фиолетовый
]

var _grid_w: int = 7
var _grid_h: int = 5
var _difficulty: int = 0
var _player: Vector2i = Vector2i(1, 2)
var _boxes: Array[Vector2i] = []
var _targets: Array[Vector2i] = []
var _walls: Array[Vector2i] = []
var _simplified: bool = false
var _board_ctrl: Control
var _info_lbl: Label

func setup(simplified: bool = false, difficulty: int = -1) -> void:
	_simplified = simplified
	if difficulty >= 0:
		_difficulty = difficulty
	elif GameState:
		_difficulty = int(GameState.current_difficulty)
	else:
		_difficulty = 0 if simplified else 1
	_reset_board()

func _ready() -> void:
	if GameState and _difficulty == 0 and not _simplified:
		_difficulty = int(GameState.current_difficulty)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_reset_board()

func _reset_board() -> void:
	_walls.clear()
	_boxes.clear()
	_targets.clear()

	if _difficulty == 0 or _simplified:
		# Лёгкая: 8x6, 2 цветных блока с перекрёстными целями и препятствиями (18 ходов мин.)
		_grid_w = 8
		_grid_h = 6
		_walls.append(Vector2i(3, 1))
		_walls.append(Vector2i(4, 3))
		_walls.append(Vector2i(5, 1))
		_player = Vector2i(1, 2)
		_boxes = [Vector2i(2, 2), Vector2i(3, 3)]
		_targets = [Vector2i(6, 4), Vector2i(6, 2)]
	elif _difficulty == 1:
		# Средняя: 9x7, 3 цветных блока с перекрёстными целями и тупиками (47 ходов мин.)
		_grid_w = 9
		_grid_h = 7
		_walls.append(Vector2i(3, 1))
		_walls.append(Vector2i(3, 4))
		_walls.append(Vector2i(4, 1))
		_walls.append(Vector2i(5, 2))
		_walls.append(Vector2i(5, 4))
		_walls.append(Vector2i(6, 5))
		_player = Vector2i(1, 3)
		_boxes = [Vector2i(2, 2), Vector2i(2, 3), Vector2i(2, 4)]
		_targets = [Vector2i(7, 5), Vector2i(7, 1), Vector2i(7, 3)]
	else:
		# Сложная: 10x7, 3 цветных блока, узкие проходы и перестановка блоков (65 ходов мин.)
		_grid_w = 10
		_grid_h = 7
		_walls.append(Vector2i(4, 1))
		_walls.append(Vector2i(4, 2))
		_walls.append(Vector2i(4, 4))
		_walls.append(Vector2i(5, 5))
		_walls.append(Vector2i(6, 2))
		_walls.append(Vector2i(7, 4))
		_walls.append(Vector2i(3, 5))
		_player = Vector2i(1, 2)
		_boxes = [Vector2i(2, 2), Vector2i(2, 3), Vector2i(3, 3)]
		_targets = [Vector2i(8, 5), Vector2i(8, 1), Vector2i(8, 3)]

	for x in range(_grid_w):
		_walls.append(Vector2i(x, 0))
		_walls.append(Vector2i(x, _grid_h - 1))
	for y in range(_grid_h):
		_walls.append(Vector2i(0, y))
		_walls.append(Vector2i(_grid_w - 1, y))

	if _board_ctrl:
		_board_ctrl.custom_minimum_size = Vector2(_grid_w * TILE_SIZE, _grid_h * TILE_SIZE)
		_board_ctrl.queue_redraw()
	if _info_lbl:
		var diff_str := "Лёгкий" if _difficulty == 0 else ("Средний" if _difficulty == 1 else "Сложный")
		_info_lbl.text = "Сложность: %s. Задвиньте каждый блок в слот СВОЕГО цвета (R: сброс)" % diff_str

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.72)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.12, 0.98)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.3, 0.95, 0.5, 1.0)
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
	title.text = "SECTOR-LOCK // ВЗЛОМ ДОСТУПА К ПАПКЕ «РАБОТА»"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(0.3, 0.95, 0.5, 1.0))
	vbox.add_child(title)

	_info_lbl = Label.new()
	_info_lbl.text = "WASD или Стрелки: задвиньте каждый блок в слот СВОЕГО цвета"
	_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info_lbl.add_theme_color_override("font_color", Color(0.88, 0.95, 0.9, 1.0))
	vbox.add_child(_info_lbl)

	var board_wrap := CenterContainer.new()
	vbox.add_child(board_wrap)

	_board_ctrl = Control.new()
	_board_ctrl.custom_minimum_size = Vector2(_grid_w * TILE_SIZE, _grid_h * TILE_SIZE)
	_board_ctrl.draw.connect(_on_board_draw)
	board_wrap.add_child(_board_ctrl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)

	var reset_btn := Button.new()
	reset_btn.text = "Сбросить (R)"
	reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_btn.pressed.connect(_reset_board)
	btn_row.add_child(reset_btn)

	var cancel_btn := Button.new()
	cancel_btn.text = "Отмена"
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_btn.pressed.connect(func(): emit_signal("failed"))
	btn_row.add_child(cancel_btn)

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_W, KEY_UP:
				step_move(Vector2i(0, -1))
				get_viewport().set_input_as_handled()
			KEY_S, KEY_DOWN:
				step_move(Vector2i(0, 1))
				get_viewport().set_input_as_handled()
			KEY_A, KEY_LEFT:
				step_move(Vector2i(-1, 0))
				get_viewport().set_input_as_handled()
			KEY_D, KEY_RIGHT:
				step_move(Vector2i(1, 0))
				get_viewport().set_input_as_handled()
			KEY_R:
				_reset_board()
				get_viewport().set_input_as_handled()

func step_move(dir: Vector2i) -> void:
	var next_p := _player + dir
	if _walls.has(next_p):
		return
	var box_idx := _boxes.find(next_p)
	if box_idx != -1:
		var next_b := next_p + dir
		if _walls.has(next_b) or _boxes.has(next_b):
			return
		_boxes[box_idx] = next_b
	_player = next_p

	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.call("play_sfx", "key_click", -12.0, 0.05, 1.0)

	if _board_ctrl:
		_board_ctrl.queue_redraw()

	if _is_solved():
		emit_signal("succeeded")

func _is_solved() -> bool:
	if _boxes.size() != _targets.size():
		return false
	for i in range(_targets.size()):
		if _boxes[i] != _targets[i]:
			return false
	return true

func _on_board_draw() -> void:
	for y in range(_grid_h):
		for x in range(_grid_w):
			var cell := Vector2i(x, y)
			var rect := Rect2(x * TILE_SIZE, y * TILE_SIZE, TILE_SIZE - 2, TILE_SIZE - 2)
			if _walls.has(cell):
				_board_ctrl.draw_rect(rect, Color(0.18, 0.22, 0.28))
			else:
				_board_ctrl.draw_rect(rect, Color(0.09, 0.12, 0.16))

	# Целевые ячейки своего цвета
	for i in range(_targets.size()):
		var t: Vector2i = _targets[i]
		var col := BOX_COLORS[i % BOX_COLORS.size()]
		var rect := Rect2(t.x * TILE_SIZE, t.y * TILE_SIZE, TILE_SIZE - 2, TILE_SIZE - 2)
		_board_ctrl.draw_rect(rect.grow(-5), Color(col.r, col.g, col.b, 0.18))
		_board_ctrl.draw_rect(rect.grow(-5), col, false, 2.5)

	# Блоки своего цвета
	for i in range(_boxes.size()):
		var b: Vector2i = _boxes[i]
		var col := BOX_COLORS[i % BOX_COLORS.size()]
		var b_rect := Rect2(b.x * TILE_SIZE + 6, b.y * TILE_SIZE + 6, TILE_SIZE - 14, TILE_SIZE - 14)
		_board_ctrl.draw_rect(b_rect, col)
		if i < _targets.size() and b == _targets[i]:
			_board_ctrl.draw_rect(b_rect.grow(2.0), Color(0.3, 1.0, 0.45), false, 2.0)

	var p_rect := Rect2(_player.x * TILE_SIZE + 10, _player.y * TILE_SIZE + 10, TILE_SIZE - 22, TILE_SIZE - 22)
	_board_ctrl.draw_rect(p_rect, Color(0.95, 0.98, 1.0))
