class_name ChessMinigame
extends Control

## Ретро-шахматы «GNU Chess 98 v4.1» из папки «Игры».
##
## Два режима:
## 1) Свободная игра (по умолчанию) против компьютерного соперника D_NESTER.
## 2) Сохранение «Мат в 2 хода» (Партия № 034 / S.RUCKLIN).

enum Mode { FREE, PUZZLE }

const FREE_START_FEN := "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
const PUZZLE_FEN := "r1k4r/1q1nQ1p1/3B2p1/2n5/p5P1/P6P/5P2/2KRR3 w - - 0 34"
const EXPECTED_FROM := ["e7", "e1"]
const EXPECTED_TO := ["e8", "e8"]

const LIGHT_SQUARE := Color(0.91, 0.84, 0.68, 1.0)
const DARK_SQUARE := Color(0.53, 0.39, 0.25, 1.0)
const SELECTED_BORDER := Color(1.0, 0.84, 0.12, 1.0)
const TARGET_BORDER := Color(0.08, 0.58, 0.18, 1.0)

const PIECE_PATHS := {
	"w_king": "res://assets/icons/games/chess/white_king.png",
	"w_queen": "res://assets/icons/games/chess/white_queen.png",
	"w_rook": "res://assets/icons/games/chess/white_rook.png",
	"w_bishop": "res://assets/icons/games/chess/white_bishop.png",
	"w_knight": "res://assets/icons/games/chess/white_knight.png",
	"w_pawn": "res://assets/icons/games/chess/white_pawn.png",
	"b_king": "res://assets/icons/games/chess/black_king.png",
	"b_queen": "res://assets/icons/games/chess/black_queen.png",
	"b_rook": "res://assets/icons/games/chess/black_rook.png",
	"b_bishop": "res://assets/icons/games/chess/black_bishop.png",
	"b_knight": "res://assets/icons/games/chess/black_knight.png",
	"b_pawn": "res://assets/icons/games/chess/black_pawn.png",
}

const KIND_NAMES := {
	"k": "king",
	"q": "queen",
	"r": "rook",
	"b": "bishop",
	"n": "knight",
	"p": "pawn",
}

const PIECE_LETTERS := {
	"k": "K",
	"q": "Q",
	"r": "R",
	"b": "B",
	"n": "N",
	"p": "",
}

var _piece_tex_cache: Dictionary = {}

var _mode: Mode = Mode.FREE
var _board: Dictionary = {}
var _cells: Array[Button] = []
var _cell_pieces: Array[TextureRect] = []
var _selected_square: String = ""
var _valid_targets: Array[String] = []
var _stage: int = 0
var _solved: bool = false
var _free_game_over: bool = false
var _free_move_number: int = 1
var _history_text: String = ""

var _board_grid: GridContainer
var _history_label: RichTextLabel
var _status_label: Label
var _stage_label: Label
var _opponent_label: Label
var _hint_button: Button
var _reset_button: Button
var _load_save_button: Button
var _free_play_button: Button
var _saves_overlay: Control = null


func _ready() -> void:
	_build_ui()
	start_free_game()


func _get_piece_texture(key: String) -> Texture2D:
	if _piece_tex_cache.has(key):
		return _piece_tex_cache[key]
	var path: String = str(PIECE_PATHS.get(key, ""))
	if path.is_empty():
		return null
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		var abs_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
	_piece_tex_cache[key] = tex
	return tex


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color(0.75, 0.75, 0.75, 1.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 4)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_right", 4)
	margin.add_theme_constant_override("margin_bottom", 4)
	add_child(margin)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 4)
	margin.add_child(outer)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	outer.add_child(header)

	var title := Label.new()
	title.text = "ШАХМАТЫ (GNU Chess 98 v4.1)"
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color(0.08, 0.12, 0.08))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	_stage_label = Label.new()
	_stage_label.text = "Свободная игра: vs D_NESTER"
	_stage_label.add_theme_font_size_override("font_size", 10)
	_stage_label.add_theme_color_override("font_color", Color(0.2, 0.2, 0.2))
	header.add_child(_stage_label)

	var content := HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 6)
	outer.add_child(content)

	var board_panel := PanelContainer.new()
	board_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.31, 0.24, 0.17), Color(0.1, 0.08, 0.06)))
	content.add_child(board_panel)

	var board_vbox := VBoxContainer.new()
	board_vbox.add_theme_constant_override("separation", 2)
	board_panel.add_child(board_vbox)

	_opponent_label = Label.new()
	_opponent_label.text = "Соперник: D_NESTER"
	_opponent_label.add_theme_font_size_override("font_size", 11)
	_opponent_label.add_theme_color_override("font_color", Color(0.95, 0.91, 0.78))
	board_vbox.add_child(_opponent_label)

	var board_center := CenterContainer.new()
	board_vbox.add_child(board_center)

	var board_with_coords := VBoxContainer.new()
	board_with_coords.add_theme_constant_override("separation", 1)
	board_center.add_child(board_with_coords)

	var board_row := HBoxContainer.new()
	board_row.add_theme_constant_override("separation", 2)
	board_with_coords.add_child(board_row)

	var ranks_col := VBoxContainer.new()
	ranks_col.add_theme_constant_override("separation", 0)
	board_row.add_child(ranks_col)
	for rank in range(8, 0, -1):
		var r_lbl := Label.new()
		r_lbl.text = str(rank)
		r_lbl.custom_minimum_size = Vector2(14, 46)
		r_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		r_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		r_lbl.add_theme_font_size_override("font_size", 10)
		r_lbl.add_theme_color_override("font_color", Color(0.88, 0.82, 0.68))
		ranks_col.add_child(r_lbl)

	_board_grid = GridContainer.new()
	_board_grid.columns = 8
	_board_grid.add_theme_constant_override("h_separation", 0)
	_board_grid.add_theme_constant_override("v_separation", 0)
	board_row.add_child(_board_grid)

	for index in range(64):
		var cell := _create_cell(index)
		_board_grid.add_child(cell)
		_cells.append(cell)

	var files_row := HBoxContainer.new()
	files_row.add_theme_constant_override("separation", 0)
	board_with_coords.add_child(files_row)
	var corner_spacer := Control.new()
	corner_spacer.custom_minimum_size = Vector2(16, 14)
	files_row.add_child(corner_spacer)
	for file_idx in range(8):
		var f_lbl := Label.new()
		f_lbl.text = char(97 + file_idx)
		f_lbl.custom_minimum_size = Vector2(46, 14)
		f_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		f_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		f_lbl.add_theme_font_size_override("font_size", 10)
		f_lbl.add_theme_color_override("font_color", Color(0.88, 0.82, 0.68))
		files_row.add_child(f_lbl)

	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(205, 0)
	side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 4)
	content.add_child(side)

	var mode_buttons := HBoxContainer.new()
	mode_buttons.add_theme_constant_override("separation", 4)
	side.add_child(mode_buttons)

	_load_save_button = Button.new()
	_load_save_button.text = "Загрузить сохранение"
	_load_save_button.custom_minimum_size = Vector2(0, 24)
	_load_save_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_load_save_button.focus_mode = Control.FOCUS_NONE
	_load_save_button.add_theme_font_size_override("font_size", 10)
	_load_save_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_load_save_button.pressed.connect(_open_saves_dialog)
	mode_buttons.add_child(_load_save_button)

	_free_play_button = Button.new()
	_free_play_button.text = "Свободная"
	_free_play_button.custom_minimum_size = Vector2(0, 24)
	_free_play_button.focus_mode = Control.FOCUS_NONE
	_free_play_button.add_theme_font_size_override("font_size", 10)
	_free_play_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_free_play_button.pressed.connect(start_free_game)
	mode_buttons.add_child(_free_play_button)

	var history_caption := Label.new()
	history_caption.text = "История ходов"
	history_caption.add_theme_font_size_override("font_size", 10)
	history_caption.add_theme_color_override("font_color", Color(0.2, 0.2, 0.2))
	side.add_child(history_caption)

	var history_panel := PanelContainer.new()
	history_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	history_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.97, 0.96, 0.9), Color(0.42, 0.42, 0.38)))
	side.add_child(history_panel)
	var history_margin := MarginContainer.new()
	history_margin.add_theme_constant_override("margin_left", 5)
	history_margin.add_theme_constant_override("margin_top", 4)
	history_margin.add_theme_constant_override("margin_right", 5)
	history_margin.add_theme_constant_override("margin_bottom", 4)
	history_panel.add_child(history_margin)
	_history_label = RichTextLabel.new()
	_history_label.bbcode_enabled = true
	_history_label.fit_content = false
	_history_label.scroll_active = true
	_history_label.custom_minimum_size = Vector2(190, 0)
	_history_label.add_theme_font_size_override("normal_font_size", 10)
	_history_label.add_theme_font_size_override("bold_font_size", 10)
	history_margin.add_child(_history_label)

	var side_buttons := HBoxContainer.new()
	side_buttons.add_theme_constant_override("separation", 4)
	side.add_child(side_buttons)
	_hint_button = Button.new()
	_hint_button.text = "Подсказка"
	_hint_button.custom_minimum_size = Vector2(0, 26)
	_hint_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_button.focus_mode = Control.FOCUS_NONE
	_hint_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_hint_button.pressed.connect(_show_hint)
	side_buttons.add_child(_hint_button)

	_reset_button = Button.new()
	_reset_button.text = "Заново"
	_reset_button.custom_minimum_size = Vector2(0, 26)
	_reset_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reset_button.focus_mode = Control.FOCUS_NONE
	_reset_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_reset_button.pressed.connect(_on_reset_pressed)
	side_buttons.add_child(_reset_button)

	var status_panel := PanelContainer.new()
	status_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.93, 0.91, 0.82), Color(0.35, 0.35, 0.3)))
	outer.add_child(status_panel)
	var status_margin := MarginContainer.new()
	status_margin.add_theme_constant_override("margin_left", 6)
	status_margin.add_theme_constant_override("margin_top", 3)
	status_margin.add_theme_constant_override("margin_right", 6)
	status_margin.add_theme_constant_override("margin_bottom", 3)
	status_panel.add_child(status_margin)
	_status_label = Label.new()
	_status_label.text = "Свободная партия. Ваш ход (белые)."
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 10)
	_status_label.add_theme_color_override("font_color", Color(0.08, 0.08, 0.06))
	status_margin.add_child(_status_label)


func _create_cell(index: int) -> Button:
	var cell := Button.new()
	cell.custom_minimum_size = Vector2(46, 46)
	cell.focus_mode = Control.FOCUS_NONE
	cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cell.pressed.connect(_on_cell_pressed.bind(index))
	var piece := TextureRect.new()
	piece.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	piece.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(piece)
	piece.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	piece.offset_left = 4
	piece.offset_top = 4
	piece.offset_right = -4
	piece.offset_bottom = -4
	_cell_pieces.append(piece)
	return cell


func start_free_game() -> void:
	_mode = Mode.FREE
	_stage = 0
	_solved = false
	_free_game_over = false
	_free_move_number = 1
	_selected_square = ""
	_valid_targets.clear()
	_load_fen(FREE_START_FEN)
	_history_text = "[color=#000080][b]Свободная игра[/b][/color]\nПротивник: D_NESTER (GNU Chess 98)\n"
	_history_label.text = _history_text
	_status_label.text = "Свободная партия. Ход белых."
	_stage_label.text = "Свободная игра: vs D_NESTER"
	if _opponent_label:
		_opponent_label.text = "Соперник: D_NESTER"
	_free_play_button.disabled = true
	_refresh_board()


func load_saved_puzzle() -> void:
	_mode = Mode.PUZZLE
	_reset_puzzle()


func _reset_puzzle() -> void:
	_mode = Mode.PUZZLE
	_stage = 0
	_solved = false
	_free_game_over = false
	_selected_square = ""
	_valid_targets.clear()
	_load_fen(PUZZLE_FEN)
	_history_text = "[color=#000080][b]Партия № 034[/b][/color] / S.RUCKLIN vs GNU Chess 98 / Ход белых. Мат в 2 хода.\n"
	_history_label.text = _history_text
	_status_label.text = "Ход белых. Партия остановлена на 34-м ходу."
	_stage_label.text = "Партия № 034 / S.RUCKLIN"
	if _opponent_label:
		_opponent_label.text = "Соперник: GNU Chess 98"
	_free_play_button.disabled = false
	_refresh_board()


func _on_reset_pressed() -> void:
	if _mode == Mode.FREE:
		start_free_game()
	else:
		_reset_puzzle()


func _open_saves_dialog() -> void:
	if _saves_overlay and is_instance_valid(_saves_overlay):
		_saves_overlay.queue_free()

	var overlay := ColorRect.new()
	overlay.name = "ChessSavesOverlay"
	overlay.color = Color(0.0, 0.0, 0.0, 0.45)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	_saves_overlay = overlay

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var dialog := PanelContainer.new()
	dialog.custom_minimum_size = Vector2(320, 0)
	dialog.add_theme_stylebox_override("panel", _make_panel_style(Color(0.84, 0.83, 0.8), Color(0.0, 0.0, 0.5)))
	center.add_child(dialog)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	dialog.add_child(vbox)

	var title_bar := ColorRect.new()
	title_bar.color = Color(0.0, 0.0, 0.5, 1.0)
	title_bar.custom_minimum_size = Vector2(0, 22)
	vbox.add_child(title_bar)

	var title_lbl := Label.new()
	title_lbl.text = " Сохранённые партии (S.RUCKLIN)"
	title_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 11)
	title_lbl.add_theme_color_override("font_color", Color.WHITE)
	title_bar.add_child(title_lbl)

	var save_btn := Button.new()
	save_btn.text = "Мат в 2 хода (Партия № 034, S.RUCKLIN)"
	save_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	save_btn.custom_minimum_size = Vector2(0, 32)
	save_btn.focus_mode = Control.FOCUS_NONE
	save_btn.add_theme_font_size_override("font_size", 11)
	save_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	save_btn.pressed.connect(func():
		if is_instance_valid(overlay):
			overlay.queue_free()
		_saves_overlay = null
		load_saved_puzzle()
	)
	vbox.add_child(save_btn)

	var cancel_btn := Button.new()
	cancel_btn.text = "Закрыть"
	cancel_btn.custom_minimum_size = Vector2(0, 24)
	cancel_btn.focus_mode = Control.FOCUS_NONE
	cancel_btn.pressed.connect(func():
		if is_instance_valid(overlay):
			overlay.queue_free()
		_saves_overlay = null
	)
	vbox.add_child(cancel_btn)


func _load_fen(fen: String) -> void:
	_board.clear()
	var rows := fen.split(" ")[0].split("/")
	for row_index in range(mini(8, rows.size())):
		var file_index := 0
		var row_text: String = rows[row_index]
		for char_index in range(row_text.length()):
			var symbol := row_text.substr(char_index, 1)
			if symbol.is_valid_int():
				file_index += int(symbol)
				continue
			if file_index >= 8:
				break
			var color := "w" if symbol == symbol.to_upper() else "b"
			var kind := symbol.to_lower()
			var square := _coords_to_square(file_index, 8 - row_index)
			_board[square] = {"color": color, "kind": kind}
			file_index += 1


func _refresh_board() -> void:
	for index in range(64):
		var square := _index_to_square(index)
		var piece: Dictionary = _board.get(square, {})
		var piece_rect := _cell_pieces[index]
		if piece.is_empty():
			piece_rect.texture = null
			piece_rect.visible = false
		else:
			var key := "%s_%s" % [piece["color"], KIND_NAMES[piece["kind"]]]
			piece_rect.texture = _get_piece_texture(key)
			piece_rect.visible = true
		_style_cell(index, square)


func _style_cell(index: int, square: String) -> void:
	var file_index := _square_file(square)
	var rank_index := _square_rank(square)
	var is_light := ((file_index + (8 - rank_index)) % 2 == 0)
	var base := LIGHT_SQUARE if is_light else DARK_SQUARE
	var border := Color(0, 0, 0, 0)
	var border_width := 0
	if square == _selected_square:
		border = SELECTED_BORDER
		border_width = 3
	elif _valid_targets.has(square):
		border = TARGET_BORDER
		border_width = 3
	var style := _make_cell_style(base, base.lightened(0.06), border, border_width)
	var cell := _cells[index]
	cell.add_theme_stylebox_override("normal", style)
	cell.add_theme_stylebox_override("hover", style)
	cell.add_theme_stylebox_override("pressed", style)
	cell.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _make_cell_style(base: Color, _hover: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = base
	style.content_margin_left = 0.0
	style.content_margin_top = 0.0
	style.content_margin_right = 0.0
	style.content_margin_bottom = 0.0
	if border_width > 0:
		style.border_width_left = border_width
		style.border_width_top = border_width
		style.border_width_right = border_width
		style.border_width_bottom = border_width
		style.border_color = border
	return style


func _on_cell_pressed(index: int) -> void:
	if _mode == Mode.PUZZLE and _solved:
		return
	if _mode == Mode.FREE and _free_game_over:
		return

	var square := _index_to_square(index)
	if _selected_square == "":
		var piece: Dictionary = _board.get(square, {})
		if piece.is_empty() or piece.get("color", "") != "w":
			_status_label.text = "Выбери белую фигуру."
			return
		_selected_square = square
		if _mode == Mode.PUZZLE:
			_valid_targets.clear()
			if square == EXPECTED_FROM[_stage]:
				_valid_targets.append(EXPECTED_TO[_stage])
				_status_label.text = "Фигура выбрана. Куда поведёт форсированный вариант?"
			else:
				_status_label.text = "S.RUCKLIN видел только один форсированный ход. Ищи жертву."
		else:
			_valid_targets = _get_legal_moves_for_square(square, "w")
			_status_label.text = "Фигура выбрана." if not _valid_targets.is_empty() else "У этой фигуры нет ходов."
		_refresh_board()
		return

	if square == _selected_square:
		_selected_square = ""
		_valid_targets.clear()
		_refresh_board()
		return

	var target_piece: Dictionary = _board.get(square, {})
	if not target_piece.is_empty() and target_piece.get("color", "") == "w":
		_selected_square = square
		if _mode == Mode.PUZZLE:
			_valid_targets.clear()
			if square == EXPECTED_FROM[_stage]:
				_valid_targets.append(EXPECTED_TO[_stage])
		else:
			_valid_targets = _get_legal_moves_for_square(square, "w")
		_status_label.text = "Фигура выбрана."
		_refresh_board()
		return

	var from := _selected_square
	_selected_square = ""
	_valid_targets.clear()
	if _mode == Mode.PUZZLE:
		_attempt_puzzle_move(from, square)
	else:
		_attempt_free_move(from, square)


func _attempt_puzzle_move(from: String, to: String) -> bool:
	if _solved or _stage < 0 or _stage >= EXPECTED_FROM.size():
		return false
	if from != EXPECTED_FROM[_stage] or to != EXPECTED_TO[_stage]:
		_status_label.text = "Неверно. Ищи единственный форсированный ход."
		_refresh_board()
		_play_audio("play_error")
		return false

	_apply_move(from, to)
	if _stage == 0:
		_history_text += "[color=#000080]34. Qe8+![/color]"
		_apply_move("h8", "e8")
		_history_text += " [color=#000080]Rxe8[/color]\n"
		_stage = 1
		_stage_label.text = "Мат в 1 ход"
		_status_label.text = "Шах! Чёрные ответили единственным образом. Теперь ставь мат."
		_play_audio("play_notify")
	else:
		_history_text += "[color=#000080]35. Rxe8#[/color]  [b]1-0[/b]\n"
		_solved = true
		_stage = 2
		_stage_label.text = "Матовое положение"
		_status_label.text = "МАТ!"
		_play_audio("play_success")
		if GameState:
			GameState.solve_chess_puzzle()

	_history_label.text = _history_text
	_history_label.scroll_to_line(_history_label.get_line_count())
	_refresh_board()
	return true


func _attempt_free_move(from: String, to: String) -> bool:
	var legal := _get_legal_moves_for_square(from, "w")
	if not legal.has(to):
		_status_label.text = "Недопустимый ход."
		_refresh_board()
		_play_audio("play_error")
		return false

	var move_str := _format_move(from, to)
	_apply_move_with_promotion(from, to)
	_history_text += "[color=#000080]%d. %s[/color]" % [_free_move_number, move_str]
	_play_audio("play_notify")

	var black_moves := _get_all_legal_moves("b")
	if black_moves.is_empty():
		if _is_king_in_check("b", _board):
			_history_text += "#  [b]1-0[/b]\n"
			_status_label.text = "МАТ! Победа белых."
			_play_audio("play_success")
		else:
			_history_text += "  [b]1/2-1/2[/b]\n"
			_status_label.text = "ПАТ! Ничья."
		_free_game_over = true
		_history_label.text = _history_text
		_history_label.scroll_to_line(_history_label.get_line_count())
		_refresh_board()
		return true

	# Ход соперника D_NESTER
	var chosen: Dictionary = _pick_bot_move(black_moves)
	var b_move_str := _format_move(str(chosen["from"]), str(chosen["to"]))
	_apply_move_with_promotion(str(chosen["from"]), str(chosen["to"]))
	_history_text += " [color=#202020]%s[/color]\n" % b_move_str
	_free_move_number += 1

	var white_moves := _get_all_legal_moves("w")
	if white_moves.is_empty():
		if _is_king_in_check("w", _board):
			_history_text += "[b]0-1[/b]\n"
			_status_label.text = "МАТ! Победил D_NESTER."
		else:
			_history_text += "[b]1/2-1/2[/b]\n"
			_status_label.text = "ПАТ! Ничья."
		_free_game_over = true
	else:
		_status_label.text = "D_NESTER сходил %s. Ваш ход." % b_move_str

	_history_label.text = _history_text
	_history_label.scroll_to_line(_history_label.get_line_count())
	_refresh_board()
	return true


func _pick_bot_move(moves: Array[Dictionary]) -> Dictionary:
	var captures: Array[Dictionary] = []
	for m in moves:
		if _board.has(m["to"]):
			captures.append(m)
	if not captures.is_empty():
		return captures[randi() % captures.size()]
	return moves[randi() % moves.size()]


func _format_move(from: String, to: String) -> String:
	var piece: Dictionary = _board.get(from, {})
	var kind := str(piece.get("kind", "p"))
	var prefix := str(PIECE_LETTERS.get(kind, ""))
	var cap := "x" if _board.has(to) else ""
	if kind == "p" and cap == "x":
		prefix = from.substr(0, 1)
	return "%s%s%s" % [prefix, cap, to]


func _apply_move(from: String, to: String) -> void:
	var piece: Dictionary = _board.get(from, {})
	if piece.is_empty():
		return
	_board.erase(from)
	_board[to] = piece


func _apply_move_with_promotion(from: String, to: String) -> void:
	_apply_move(from, to)
	var moved: Dictionary = _board.get(to, {})
	if moved.get("kind", "") == "p":
		var r := _square_rank(to)
		if (moved["color"] == "w" and r == 8) or (moved["color"] == "b" and r == 1):
			moved["kind"] = "q"
			_board[to] = moved


func _get_all_legal_moves(color: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sq in _board.keys():
		var p: Dictionary = _board[sq]
		if p.get("color", "") == color:
			for target in _get_legal_moves_for_square(sq, color):
				out.append({"from": sq, "to": target})
	return out


func _get_legal_moves_for_square(from: String, color: String) -> Array[String]:
	var pseudo := _get_pseudo_moves(from, _board)
	var legal: Array[String] = []
	for to in pseudo:
		var sim := _board.duplicate(true)
		var p: Dictionary = sim[from]
		sim.erase(from)
		sim[to] = p
		if not _is_king_in_check(color, sim):
			legal.append(to)
	return legal


func _is_king_in_check(color: String, board: Dictionary) -> bool:
	var king_sq := ""
	for sq in board.keys():
		var p: Dictionary = board[sq]
		if p.get("color", "") == color and p.get("kind", "") == "k":
			king_sq = sq
			break
	if king_sq.is_empty():
		return false
	var opp := "b" if color == "w" else "w"
	for sq in board.keys():
		var p: Dictionary = board[sq]
		if p.get("color", "") == opp:
			if _get_pseudo_moves(sq, board).has(king_sq):
				return true
	return false


func _get_pseudo_moves(sq: String, board: Dictionary) -> Array[String]:
	var moves: Array[String] = []
	var p: Dictionary = board.get(sq, {})
	if p.is_empty():
		return moves
	var color := str(p["color"])
	var kind := str(p["kind"])
	var f := _square_file(sq)
	var r := _square_rank(sq)

	if kind == "p":
		var dir := 1 if color == "w" else -1
		var start_rank := 2 if color == "w" else 7
		if r + dir >= 1 and r + dir <= 8:
			var fwd := _coords_to_square(f, r + dir)
			if not board.has(fwd):
				moves.append(fwd)
				if r == start_rank:
					var fwd2 := _coords_to_square(f, r + dir * 2)
					if not board.has(fwd2):
						moves.append(fwd2)
			for df in [-1, 1]:
				if f + df >= 0 and f + df < 8:
					var cap_sq := _coords_to_square(f + df, r + dir)
					if board.has(cap_sq) and board[cap_sq]["color"] != color:
						moves.append(cap_sq)
	elif kind == "n":
		for d in [[1,2],[2,1],[2,-1],[1,-2],[-1,-2],[-2,-1],[-2,1],[-1,2]]:
			var nf: int = f + int(d[0])
			var nr: int = r + int(d[1])
			if nf >= 0 and nf < 8 and nr >= 1 and nr <= 8:
				var t := _coords_to_square(nf, nr)
				if not board.has(t) or board[t]["color"] != color:
					moves.append(t)
	elif kind == "k":
		for df in [-1, 0, 1]:
			for dr in [-1, 0, 1]:
				if df == 0 and dr == 0:
					continue
				var nf: int = f + int(df)
				var nr: int = r + int(dr)
				if nf >= 0 and nf < 8 and nr >= 1 and nr <= 8:
					var t := _coords_to_square(nf, nr)
					if not board.has(t) or board[t]["color"] != color:
						moves.append(t)
	else:
		var dirs: Array = []
		if kind == "r" or kind == "q":
			dirs.append_array([[1,0],[-1,0],[0,1],[0,-1]])
		if kind == "b" or kind == "q":
			dirs.append_array([[1,1],[1,-1],[-1,1],[-1,-1]])
		for d in dirs:
			var nf: int = f + int(d[0])
			var nr: int = r + int(d[1])
			while nf >= 0 and nf < 8 and nr >= 1 and nr <= 8:
				var t := _coords_to_square(nf, nr)
				if not board.has(t):
					moves.append(t)
				else:
					if board[t]["color"] != color:
						moves.append(t)
					break
				nf += int(d[0])
				nr += int(d[1])
	return moves


func _show_hint() -> void:
	if _mode == Mode.FREE:
		if _free_game_over:
			_status_label.text = "Партия завершена. Нажмите «Заново»."
			return
		var legal := _get_all_legal_moves("w")
		if not legal.is_empty():
			var m: Dictionary = legal[0]
			for cand in legal:
				if _board.has(cand["to"]):
					m = cand
					break
			_selected_square = str(m["from"])
			_valid_targets = [str(m["to"])]
			_status_label.text = "Подсказка: можно пойти %s → %s." % [m["from"], m["to"]]
			_refresh_board()
		return

	if _solved:
		_status_label.text = "Задача уже решена."
		return
	if _stage == 0:
		_status_label.text = "Подсказка: единственный шах делается ферзём с e7 на e8. Это жертва."
	else:
		_status_label.text = "Подсказка: ладья входит по открытой линии e и ставит мат."


func _coords_to_square(file_index: int, rank: int) -> String:
	return "%s%d" % [char(97 + file_index), rank]


func _square_file(square: String) -> int:
	return square.unicode_at(0) - 97


func _square_rank(square: String) -> int:
	return int(square.substr(1, 1))


func _index_to_square(index: int) -> String:
	var row := index / 8
	var col := index % 8
	return _coords_to_square(col, 8 - row)


func _make_panel_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = border
	style.content_margin_left = 4.0
	style.content_margin_top = 3.0
	style.content_margin_right = 4.0
	style.content_margin_bottom = 3.0
	return style


func _play_audio(method_name: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method(method_name):
		am.call(method_name)


## --- Публичный API для автотестов ------------------------------------------

func try_move(from: String, to: String) -> bool:
	_selected_square = ""
	_valid_targets.clear()
	if _mode == Mode.PUZZLE:
		return _attempt_puzzle_move(from, to)
	return _attempt_free_move(from, to)


func get_stage() -> int:
	return _stage


func is_puzzle_solved() -> bool:
	return _solved


func get_history_text() -> String:
	return _history_text


func get_status_text() -> String:
	return _status_label.text if _status_label else ""


func get_board_piece(square: String) -> Dictionary:
	return _board.get(square, {})
