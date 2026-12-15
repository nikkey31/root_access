class_name AppPreview
extends Control

## Лёгкие макеты содержимого шести приложений рабочего стола.
##
## Это именно заглушки для Issue #10: настоящие Проводник, Терминал, Карты,
## Галерея, Заметки и Корзина будут подключены отдельными задачами. Каждая
## заглушка повторяет композицию будущего приложения и использует общий
## ретро-хром, чтобы окно выглядело целостно уже на этапе каркаса.

@export_enum("computer", "terminal", "maps", "gallery", "notes", "recycle")
var kind: String = "computer"

const C_FACE := Color(0.752941, 0.752941, 0.752941, 1.0)
const C_NAVY := Color(0, 0, 0.501961, 1.0)
const C_GRAY := Color(0.501961, 0.501961, 0.501961, 1.0)
const C_DARK_GRAY := Color(0.25, 0.25, 0.25, 1.0)
const C_WHITE := Color(1, 1, 1, 1)
const C_RED := Color(0.72, 0.12, 0.12, 1.0)
const C_GREEN := Color(0.2, 1.0, 0.2, 1.0)

const ICON_DRIVE := preload("res://assets/icons/drive.png")
const ICON_FOLDER := preload("res://assets/icons/folder.png")
const ICON_FILE := preload("res://assets/icons/file_text.png")
const ICON_PHOTO := preload("res://assets/icons/gallery.png")
const ICON_LOCK := preload("res://assets/icons/folder_locked.png")
const ICON_NOTES := preload("res://assets/icons/notes.png")
const ICON_RECYCLE := preload("res://assets/icons/recycle_bin.png")
const ICON_TERMINAL := preload("res://assets/icons/terminal.png")

const PHOTO_TRUCK := preload("res://assets/previews/photo_truck.png")
const PHOTO_PICKUP := preload("res://assets/previews/photo_pickup.png")
const PHOTO_GAS := preload("res://assets/previews/photo_gas.png")
const PHOTO_CAT := preload("res://assets/previews/photo_cat.png")
const PHOTO_PICNIC := preload("res://assets/previews/photo_picnic.png")
const PHOTO_RAIN := preload("res://assets/previews/photo_rain.png")

const INFO_CARD := preload("res://scenes/ui/InfoCard.tscn")

const PHOTOS := [
	{
		"id": "photo_night_0417",
		"texture": null,
		"file": "IMG_0417_night.jpg",
		"date": "25.09.2009",
		"time": "03:11",
		"camera": "Canon PowerShot A590 IS",
		"resolution": "640 × 480",
		"size": "1,4 МБ",
	},
	{
		"texture": PHOTO_TRUCK,
		"file": "IMG_2042.jpg",
		"date": "24.09.2009",
		"time": "18:42",
		"camera": "Canon PowerShot A590 IS",
		"resolution": "3264 × 2448",
		"size": "2,8 МБ",
	},
	{
		"texture": PHOTO_PICKUP,
		"file": "IMG_2041.jpg",
		"date": "24.09.2009",
		"time": "18:17",
		"camera": "Canon PowerShot A590 IS",
		"resolution": "3264 × 2448",
		"size": "2,6 МБ",
	},
	{
		"texture": PHOTO_GAS,
		"file": "IMG_2038.jpg",
		"date": "17.09.2009",
		"time": "22:05",
		"camera": "Canon PowerShot A590 IS",
		"resolution": "3264 × 2448",
		"size": "3,1 МБ",
	},
	{
		"texture": PHOTO_CAT,
		"file": "IMG_2026.jpg",
		"date": "02.09.2009",
		"time": "23:12",
		"camera": "Canon PowerShot A590 IS",
		"resolution": "3264 × 2448",
		"size": "2,2 МБ",
	},
	{
		"texture": PHOTO_PICNIC,
		"file": "IMG_2019.jpg",
		"date": "16.08.2009",
		"time": "14:30",
		"camera": "Canon PowerShot A590 IS",
		"resolution": "3264 × 2448",
		"size": "2,9 МБ",
	},
	{
		"texture": PHOTO_RAIN,
		"file": "IMG_2007.jpg",
		"date": "05.08.2009",
		"time": "02:14",
		"camera": "Canon PowerShot A590 IS",
		"resolution": "3264 × 2448",
		"size": "2,4 МБ",
	},
]

@onready var menu_row: HBoxContainer = $VBox/MenuBar/MenuRow
@onready var toolbar_row: HBoxContainer = $VBox/Toolbar/ToolbarRow
@onready var content: Control = $VBox/ContentMargin/Content
@onready var status_row: HBoxContainer = $VBox/StatusBar/StatusMargin/StatusRow

var _bold_font: SystemFont
var _mono_font: SystemFont
var _toolbar_buttons: Dictionary = {}
var _photos: Array[Dictionary] = []
var _gallery_cards: Array[PanelContainer] = []
var _gallery_captions: Array[Label] = []
var _selected_photo_index: int = 0
var _map_info_card: InfoCard
var _active_map_marker: Dictionary = {}
var _photo_info_card: InfoCard
var _photo_viewer_overlay: PanelContainer = null
var _photo_viewer_viewport: Control = null
var _photo_viewer_texture: TextureRect = null
var _photo_viewer_title: Label = null
var _photo_missing_label: Label = null
var _photo_zoom: float = 1.0
var _photo_pan: Vector2 = Vector2.ZERO
var _photo_dragging: bool = false
var _photo_shader_mat: ShaderMaterial = null
var _exposure_slider: HSlider = null
var _exposure_val_label: Label = null
var _contrast_slider: HSlider = null
var _contrast_val_label: Label = null
var _forensic_badge: Label = null

func _ready() -> void:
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

	match kind:
		"terminal":
			_build_terminal()
		"maps":
			_build_maps()
		"gallery":
			_build_gallery()
		"notes":
			_build_notes()
		"recycle":
			_build_recycle()
		_:
			_build_computer()

# ---------------------------------------------------------------------------
# Общий «хром» приложения
# ---------------------------------------------------------------------------

func _build_chrome(menus: Array, tools: Array, status_left: String, status_right: String, toolbar_right: String = "") -> void:
	_toolbar_buttons.clear()
	for menu_text in menus:
		var label := _make_label(menu_text, 11, Color.BLACK)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		menu_row.add_child(label)

	for item in tools:
		if item.get("sep", false):
			var sep := VSeparator.new()
			sep.custom_minimum_size = Vector2(7, 0)
			toolbar_row.add_child(sep)
		else:
			var button := _make_toolbar_button(item.get("text", ""))
			toolbar_row.add_child(button)
			_toolbar_buttons[button.text] = button

	if toolbar_right != "":
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		toolbar_row.add_child(spacer)
		var right := _make_label(toolbar_right, 11, C_DARK_GRAY)
		right.mouse_filter = Control.MOUSE_FILTER_IGNORE
		toolbar_row.add_child(right)

	var left := _make_label(status_left, 11, Color.BLACK)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_row.add_child(left)
	var status_spacer := Control.new()
	status_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_row.add_child(status_spacer)
	var right := _make_label(status_right, 11, Color.BLACK)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_row.add_child(right)

func _make_toolbar_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(0, 23)
	button.add_theme_font_size_override("font_size", 11)
	button.tooltip_text = "Макет: функция появится в следующей задаче"
	return button

func _make_label(text: String, font_size: int = 12, color: Color = Color.BLACK) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label

func _make_heading(text: String, font_size: int = 12, color: Color = Color.BLACK) -> Label:
	var label := _make_label(text, font_size, color)
	label.add_theme_font_override("font", _bold_font)
	return label

func _make_sidebar(parent: HBoxContainer, width: float) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = C_FACE
	style.border_width_right = 1
	style.border_color = C_GRAY
	style.content_margin_left = 6.0
	style.content_margin_top = 6.0
	style.content_margin_right = 6.0
	style.content_margin_bottom = 6.0
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	panel.add_child(box)
	return box

func _sidebar_header(box: VBoxContainer, text: String) -> void:
	var label := _make_heading(text.to_upper(), 10, C_NAVY)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(label)
	var line := HSeparator.new()
	box.add_child(line)

func _sidebar_item(box: VBoxContainer, icon: Texture2D, text: String, selected: bool = false, lock: bool = false) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 22)
	row.add_theme_constant_override("separation", 4)
	if selected:
		var panel := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = C_NAVY
		style.content_margin_left = 3.0
		style.content_margin_right = 3.0
		panel.add_theme_stylebox_override("panel", style)
		box.add_child(panel)
		panel.add_child(row)
	else:
		box.add_child(row)

	if icon:
		var texture := TextureRect.new()
		texture.texture = icon
		texture.custom_minimum_size = Vector2(16, 16)
		texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(texture)

	var label := _make_label(text, 11, C_WHITE if selected else Color.BLACK)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)

	if lock:
		var lock_icon := TextureRect.new()
		lock_icon.texture = ICON_LOCK
		lock_icon.custom_minimum_size = Vector2(14, 14)
		lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(lock_icon)

func _make_white_panel(parent: Container, expand: bool = true) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = C_WHITE
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = C_GRAY
	style.content_margin_left = 2.0
	style.content_margin_top = 2.0
	style.content_margin_right = 2.0
	style.content_margin_bottom = 2.0
	panel.add_theme_stylebox_override("panel", style)
	if expand:
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	return panel

func _row_style(bg: Color, border_bottom: bool = true) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.content_margin_left = 4.0
	style.content_margin_top = 1.0
	style.content_margin_right = 4.0
	style.content_margin_bottom = 1.0
	if border_bottom:
		style.border_width_bottom = 1
		style.border_color = Color(0.88, 0.88, 0.88, 1)
	return style

# ---------------------------------------------------------------------------
# Мой компьютер
# ---------------------------------------------------------------------------

func _build_computer() -> void:
	_build_chrome(
		["Файл", "Правка", "Вид", "Избранное", "Справка"],
		[{"text": "Назад"}, {"text": "Вперёд"}, {"text": "Вверх"}, {"sep": true}, {"text": "Поиск"}],
		"6 объектов",
		"12,4 ГБ свободно",
		"Значки"
	)

	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 4)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(root)

	var sidebar := _make_sidebar(root, 168.0)
	_sidebar_header(sidebar, "Быстрый доступ")
	_sidebar_item(sidebar, ICON_FOLDER, "Рабочий стол")
	_sidebar_item(sidebar, ICON_FOLDER, "Документы")
	_sidebar_item(sidebar, ICON_PHOTO, "Изображения")
	_sidebar_item(sidebar, ICON_FOLDER, "Загрузки")
	_sidebar_item(sidebar, ICON_RECYCLE, "Корзина")
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sidebar.add_child(spacer)
	_sidebar_item(sidebar, ICON_FOLDER, "Работа", false, true)
	var hint := _make_label("Защищённая папка", 10, C_DARK_GRAY)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sidebar.add_child(hint)

	var list_panel := _make_white_panel(root)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	list_panel.add_child(list)

	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", _row_style(Color(0.84, 0.84, 0.84)))
	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 6)
	var header_name := _make_heading("Имя", 11, Color.BLACK)
	header_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(header_name)
	var header_type := _make_heading("Тип", 11, Color.BLACK)
	header_type.custom_minimum_size = Vector2(96, 0)
	header_row.add_child(header_type)
	var header_size := _make_heading("Размер", 11, Color.BLACK)
	header_size.custom_minimum_size = Vector2(84, 0)
	header_size.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header_row.add_child(header_size)
	header.add_child(header_row)
	list.add_child(header)

	_add_file_row(list, ICON_DRIVE, "Локальный диск (C:)", "Локальный диск", "12,4 ГБ", {})
	_add_file_row(list, ICON_DRIVE, "Локальный диск (D:)", "Локальный диск", "4,1 ГБ", {"alt": true})
	_add_file_row(list, ICON_FOLDER, "Работа", "Папка", "Защищено", {"lock": true})
	_add_file_row(list, ICON_FOLDER, "Документы", "Папка", "8 объектов", {"alt": true})
	_add_file_row(list, ICON_PHOTO, "Изображения", "Папка", "18 объектов", {})
	_add_file_row(list, ICON_RECYCLE, "Корзина", "Корзина", "3 объекта", {"alt": true})

func _add_file_row(list: VBoxContainer, icon: Texture2D, name: String, type: String, size_text: String, opts: Dictionary) -> void:
	var selected: bool = opts.get("selected", false)
	var alt: bool = opts.get("alt", false)
	var lock: bool = opts.get("lock", false)
	var row := PanelContainer.new()
	var bg := C_NAVY if selected else (Color(0.97, 0.97, 0.97) if alt else C_WHITE)
	row.add_theme_stylebox_override("panel", _row_style(bg))
	var row_box := HBoxContainer.new()
	row_box.custom_minimum_size = Vector2(0, 26)
	row_box.add_theme_constant_override("separation", 6)
	row.add_child(row_box)

	var texture := TextureRect.new()
	texture.texture = icon
	texture.custom_minimum_size = Vector2(20, 20)
	texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row_box.add_child(texture)

	var name_label := _make_label(name, 12, C_WHITE if selected else Color.BLACK)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row_box.add_child(name_label)

	if lock:
		var lock_icon := TextureRect.new()
		lock_icon.texture = ICON_LOCK
		lock_icon.custom_minimum_size = Vector2(14, 14)
		lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_icon.tooltip_text = "Папка защищена паролем"
		row_box.add_child(lock_icon)

	var type_label := _make_label(type, 11, C_WHITE if selected else C_DARK_GRAY)
	var type_width: float = opts.get("type_width", 96.0)
	type_label.custom_minimum_size = Vector2(type_width, 0)
	type_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row_box.add_child(type_label)

	var size_label := _make_label(size_text, 11, C_WHITE if selected else C_DARK_GRAY)
	var size_width: float = opts.get("size_width", 84.0)
	size_label.custom_minimum_size = Vector2(size_width, 0)
	size_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	size_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row_box.add_child(size_label)

	list.add_child(row)

# ---------------------------------------------------------------------------
# Терминал
# ---------------------------------------------------------------------------

func _build_terminal() -> void:
	_build_chrome(
		["Файл", "Правка", "Вид", "Терминал", "Справка"],
		[{"text": "Очистить"}, {"text": "Шрифт"}, {"text": "Свойства"}],
		"Готово к вводу  |  Tab: дополнение",
		"C:\\ROOT_ACCESS",
		"DOS / WIN98"
	)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 1)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.25, 0.25, 0.25, 1)
	style.content_margin_left = 10.0
	style.content_margin_top = 8.0
	style.content_margin_right = 8.0
	style.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override("panel", style)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(panel)

	var output := RichTextLabel.new()
	output.bbcode_enabled = true
	output.scroll_following = true
	output.selection_enabled = true
	output.fit_content = false
	output.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	output.size_flags_vertical = Control.SIZE_EXPAND_FILL
	output.add_theme_font_override("normal_font", _mono_font)
	output.add_theme_font_override("mono_font", _mono_font)
	output.add_theme_font_size_override("normal_font_size", 13)
	output.add_theme_font_size_override("mono_font_size", 13)
	output.add_theme_color_override("default_color", C_GREEN)
	output.text = """[color=#33ff33]RootAccess Terminal v2.4[/color]
[color=#1f9f1f](C) 1998-2009 FARA Systems. All rights reserved.[/color]

C:\\ROOT_ACCESS> [color=#ffffff]dir[/color]
 Том в устройстве C имеет метку ROOT_ACCESS
 Содержимое папки C:\\ROOT_ACCESS

[color=#33ff33][DIR][/color]          WORK
[color=#33ff33][DIR][/color]          PHOTOS
               NOTES.TXT          1 024  02.10.2009 01:47
               LOCATION.ENC       4 096  02.10.2009 02:03

C:\\ROOT_ACCESS> [color=#ffffff]decrypt location.enc -k <ключ>[/color]
[color=#33ff33][████████████████████] 100% COMPLETE[/color]
[color=#33ff33][OK][/color] Файл расшифрован.

C:\\ROOT_ACCESS> [color=#ffffff]█[/color]
"""
	panel.add_child(output)

# ---------------------------------------------------------------------------
# Карты
# ---------------------------------------------------------------------------

func _build_maps() -> void:
	_build_chrome(
		["Файл", "Правка", "Вид", "Маршрут", "Справка"],
		[{"text": "Найти"}, {"text": "Маршрут"}, {"sep": true}, {"text": "Слои: Метки"}],
		"%d точек интереса" % MapPreview.MARKERS.size(),
		"Масштаб 100%",
		"ГОРОДСКАЯ КАРТА"
	)

	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 4)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(root)

	var map := MapPreview.new()
	map.custom_minimum_size = Vector2(360, 260)
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map.marker_clicked.connect(_on_map_marker_clicked)
	root.add_child(map)

	var sidebar := _make_sidebar(root, 218.0)
	_sidebar_header(sidebar, "Точки интереса (%d)" % MapPreview.MARKERS.size())

	var search_edit := LineEdit.new()
	search_edit.placeholder_text = "Найти метку..."
	search_edit.clear_button_enabled = true
	search_edit.custom_minimum_size = Vector2(0, 24)
	search_edit.add_theme_font_size_override("font_size", 11)
	sidebar.add_child(search_edit)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sidebar.add_child(scroll)

	var list_box := VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 2)
	scroll.add_child(list_box)

	var poi_buttons: Array[Dictionary] = []
	for marker in MapPreview.MARKERS:
		var btn := Button.new()
		btn.text = str(marker["name"])
		btn.flat = true
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.custom_minimum_size = Vector2(0, 22)
		btn.add_theme_font_size_override("font_size", 11)
		btn.pressed.connect(_on_map_marker_clicked.bind(marker))
		list_box.add_child(btn)
		poi_buttons.append({"button": btn, "marker": marker})

	search_edit.text_changed.connect(func(query: String) -> void:
		var needle := query.strip_edges().to_lower()
		map.set_search_filter(needle)
		for entry in poi_buttons:
			var m: Dictionary = entry["marker"]
			var b: Button = entry["button"]
			b.visible = needle.is_empty() or str(m["name"]).to_lower().contains(needle) or str(m["address"]).to_lower().contains(needle)
	)

	var find_btn := _toolbar_buttons.get("Найти") as Button
	if find_btn:
		find_btn.tooltip_text = "Поиск по названию метки"
		find_btn.pressed.connect(func() -> void: search_edit.grab_focus())

	var route_btn := _toolbar_buttons.get("Маршрут") as Button
	if route_btn:
		route_btn.tooltip_text = "Построить маршрут"
		route_btn.pressed.connect(func() -> void:
			if _map_info_card:
				_map_info_card.open("Маршрут", "Маршрутизатор недоступен без сети.")
		)

	var layers_btn := _toolbar_buttons.get("Слои: Метки") as Button
	if layers_btn:
		layers_btn.tooltip_text = "Переключить слой: Метки / Транспорт"
		layers_btn.pressed.connect(func() -> void:
			var next_state := not map.is_transport_layer()
			map.set_transport_layer(next_state)
			layers_btn.text = "Слои: Транспорт" if next_state else "Слои: Метки"
		)

	var hint := _make_label("Клик по метке: карточка места", 10, C_DARK_GRAY)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sidebar.add_child(hint)

	_map_info_card = INFO_CARD.instantiate()
	_map_info_card.action_pressed.connect(_on_map_dispatch_confirmed)
	add_child(_map_info_card)

func _on_map_marker_clicked(marker: Dictionary) -> void:
	if _map_info_card == null:
		return
	_active_map_marker = marker
	var title: String = marker["name"]
	var address: String = marker.get("card_address", "Address: " + marker["address"])
	var note: String = marker.get("note", "")
	var body := "[b]%s[/b]\n\n%s" % [address, note]
	var in_finale: bool = has_node("/root/GameState") and bool(get_node("/root/GameState").get("is_timer_active"))
	_map_info_card.open(
		title,
		body,
		marker.get("action", "") if in_finale else "",
		marker.get("action_result", "") if in_finale else ""
	)
	if str(marker.get("id", "")) == "my_home" and has_node("/root/GameState"):
		var gs := get_node("/root/GameState")
		if in_finale:
			gs.trigger_thought("Дом Саймона. Времени нет.", false)
		else:
			gs.trigger_thought("«Мой дом»… Значит, это его дом. Дом Саймона.", false)

func _on_map_dispatch_confirmed() -> void:
	if not has_node("/root/GameState"):
		return
	var gs := get_node("/root/GameState")
	if not gs.is_timer_active:
		return
	var point_name: String = str(_active_map_marker.get("name", ""))
	gs.selected_map_point = point_name
	if point_name == "Склад № 3":
		gs.trigger_ending(gs.Ending.SALVATION, {"point": point_name})
	else:
		gs.trigger_ending(gs.Ending.FALSE_TRAIL, {"point": point_name})

# ---------------------------------------------------------------------------
# Галерея
# ---------------------------------------------------------------------------

func _load_gallery_photos() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var json_path := "res://data/files.json"
	if FileAccess.file_exists(json_path):
		var file := FileAccess.open(json_path, FileAccess.READ)
		if file:
			var parsed: Variant = JSON.parse_string(file.get_as_text())
			if parsed is Dictionary and parsed.has("photos") and parsed["photos"] is Array:
				for entry in parsed["photos"]:
					if not (entry is Dictionary):
						continue
					var img_path: String = str(entry.get("path", "res://assets/photos/" + str(entry.get("filename", ""))))
					var tex: Texture2D = null
					if ResourceLoader.exists(img_path):
						tex = load(img_path) as Texture2D
					if tex == null:
						var abs_path := ProjectSettings.globalize_path(img_path)
						if FileAccess.file_exists(abs_path):
							var img := Image.load_from_file(abs_path)
							if img != null and not img.is_empty():
								tex = ImageTexture.create_from_image(img)
					result.append({
						"id": str(entry.get("id", "")),
						"texture": tex,
						"missing": tex == null,
						"file": str(entry.get("filename", "IMG.JPG")),
						"title": str(entry.get("title", "")),
						"date": str(entry.get("date", "01.09.2009")),
						"time": str(entry.get("time", "12:00")),
						"camera": str(entry.get("camera", "Sony DSC-W120")),
						"resolution": str(entry.get("resolution", "1280 × 956")),
						"size": str(entry.get("size", "250 КБ")),
						"description": str(entry.get("description", "")),
					})
	if result.is_empty():
		for item in PHOTOS:
			result.append(item)
	return result

func _build_gallery() -> void:
	_photos = _load_gallery_photos()
	_gallery_cards.clear()
	_gallery_captions.clear()
	_selected_photo_index = 0

	var total := _photos.size()
	_build_chrome(
		["Файл", "Правка", "Вид", "Слайд-шоу", "Справка"],
		[
			{"text": "Все фото"},
			{"text": "Открыть"},
			{"sep": true},
			{"text": "Свойства / Подробнее"},
		],
		"%d фото в архиве" % total,
		"Сортировка: дата съёмки",
		"Sony DSC-W120"
	)

	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 4)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(root)

	var sidebar := _make_sidebar(root, 154.0)
	_sidebar_header(sidebar, "Библиотека")
	_sidebar_item(sidebar, ICON_PHOTO, "Все фото  %d" % total, true)
	_sidebar_item(sidebar, ICON_PHOTO, "Сентябрь 2009")
	_sidebar_header(sidebar, "Альбомы")
	_sidebar_item(sidebar, ICON_FOLDER, "Дом")
	_sidebar_item(sidebar, ICON_FOLDER, "Гаражи")
	_sidebar_item(sidebar, ICON_FOLDER, "Промзона")
	_sidebar_item(sidebar, ICON_FOLDER, "Поездки")
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sidebar.add_child(spacer)
	var hint := _make_label("Клик: выбрать,\n2× клик: открыть,\nколесо: зум,\ndrag: панорама", 10, C_DARK_GRAY)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sidebar.add_child(hint)

	var panel := _make_white_panel(root)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 6)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_right", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	scroll.add_child(margin)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(grid)

	for index in range(_photos.size()):
		_add_photo_card(grid, index)
	_apply_photo_selection()

	var all_button := _toolbar_buttons.get("Все фото") as Button
	if all_button:
		all_button.tooltip_text = "Вернуться к сетке фотографий"
		all_button.pressed.connect(_close_photo_viewer)

	var open_button := _toolbar_buttons.get("Открыть") as Button
	if open_button:
		open_button.tooltip_text = "Открыть выбранное фото крупно"
		open_button.pressed.connect(_open_photo_viewer)

	var properties_button := _toolbar_buttons.get("Свойства / Подробнее") as Button
	if properties_button:
		properties_button.tooltip_text = "Свойства выбранного фото (EXIF)"
		properties_button.pressed.connect(_open_photo_properties)

	_build_photo_viewer_overlay()

	_photo_info_card = INFO_CARD.instantiate()
	add_child(_photo_info_card)

func _build_photo_viewer_overlay() -> void:
	_photo_viewer_overlay = PanelContainer.new()
	_photo_viewer_overlay.visible = false
	_photo_viewer_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.08, 0.08, 0.09, 0.98)
	bg_style.content_margin_left = 10.0
	bg_style.content_margin_top = 8.0
	bg_style.content_margin_right = 10.0
	bg_style.content_margin_bottom = 8.0
	_photo_viewer_overlay.add_theme_stylebox_override("panel", bg_style)
	add_child(_photo_viewer_overlay)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_photo_viewer_overlay.add_child(vbox)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 6)
	vbox.add_child(top_bar)

	var back_btn := _make_toolbar_button("← К альбому")
	back_btn.tooltip_text = "Закрыть просмотр"
	back_btn.pressed.connect(_close_photo_viewer)
	top_bar.add_child(back_btn)

	var prev_btn := _make_toolbar_button("‹ Пред.")
	prev_btn.tooltip_text = "Предыдущее фото"
	prev_btn.pressed.connect(_step_photo_viewer.bind(-1))
	top_bar.add_child(prev_btn)

	var next_btn := _make_toolbar_button("След. ›")
	next_btn.tooltip_text = "Следующее фото"
	next_btn.pressed.connect(_step_photo_viewer.bind(1))
	top_bar.add_child(next_btn)

	_photo_viewer_title = _make_label("", 12, Color(0.92, 0.92, 0.92, 1.0))
	_photo_viewer_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_photo_viewer_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_bar.add_child(_photo_viewer_title)

	var props_btn := _make_toolbar_button("Свойства / Подробнее")
	props_btn.tooltip_text = "Открыть EXIF-данные снимка"
	props_btn.pressed.connect(_open_photo_properties)
	top_bar.add_child(props_btn)

	_photo_viewer_viewport = Control.new()
	_photo_viewer_viewport.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_photo_viewer_viewport.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_photo_viewer_viewport.clip_contents = true
	_photo_viewer_viewport.mouse_filter = Control.MOUSE_FILTER_STOP
	_photo_viewer_viewport.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_photo_viewer_viewport.gui_input.connect(_on_photo_viewer_gui_input)
	_photo_viewer_viewport.resized.connect(_update_photo_transform)
	vbox.add_child(_photo_viewer_viewport)

	_photo_missing_label = _make_label("", 13, Color(0.88, 0.88, 0.88, 1.0))
	_photo_missing_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_photo_missing_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_photo_missing_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_photo_missing_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_photo_missing_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_photo_missing_label.visible = false
	_photo_viewer_viewport.add_child(_photo_missing_label)

	_photo_viewer_texture = TextureRect.new()
	_photo_viewer_texture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_photo_viewer_texture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_photo_viewer_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo_viewer_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_photo_viewer_texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float exposure : hint_range(-1.0, 5.0) = 0.0;
uniform float contrast : hint_range(0.5, 4.0) = 1.0;
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 col = tex.rgb * pow(2.0, exposure);
	col = (col - 0.5) * contrast + 0.5;
	COLOR = vec4(clamp(col, 0.0, 1.0), tex.a);
}
"""
	_photo_shader_mat = ShaderMaterial.new()
	_photo_shader_mat.shader = shader
	_photo_viewer_texture.material = _photo_shader_mat
	_photo_viewer_viewport.add_child(_photo_viewer_texture)

	_forensic_badge = _make_label("", 11, Color(0.95, 0.85, 0.35, 1.0))
	_forensic_badge.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_forensic_badge.offset_top = -28.0
	_forensic_badge.offset_bottom = -4.0
	_forensic_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_forensic_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_forensic_badge.visible = false
	_photo_viewer_viewport.add_child(_forensic_badge)

	var forensic_bar := HBoxContainer.new()
	forensic_bar.add_theme_constant_override("separation", 8)
	vbox.add_child(forensic_bar)

	var exp_lbl := _make_label("Экспозиция:", 11, Color(0.88, 0.88, 0.88, 1.0))
	forensic_bar.add_child(exp_lbl)

	var retro_widgets := preload("res://scripts/ui/retro_widgets.gd")
	_exposure_slider = HSlider.new()
	_exposure_slider.min_value = -1.0
	_exposure_slider.max_value = 5.0
	_exposure_slider.step = 0.1
	_exposure_slider.value = 0.0
	_exposure_slider.custom_minimum_size = Vector2(95, 18)
	_exposure_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_exposure_slider.value_changed.connect(_on_forensic_slider_changed)
	retro_widgets.apply_retro_slider(_exposure_slider, true)
	forensic_bar.add_child(_exposure_slider)

	_exposure_val_label = _make_label("+0.00", 11, Color(0.75, 0.92, 1.0, 1.0))
	_exposure_val_label.custom_minimum_size = Vector2(40, 0)
	forensic_bar.add_child(_exposure_val_label)

	var con_lbl := _make_label("Контраст:", 11, Color(0.88, 0.88, 0.88, 1.0))
	forensic_bar.add_child(con_lbl)

	_contrast_slider = HSlider.new()
	_contrast_slider.min_value = 0.5
	_contrast_slider.max_value = 4.0
	_contrast_slider.step = 0.05
	_contrast_slider.value = 1.0
	_contrast_slider.custom_minimum_size = Vector2(95, 18)
	_contrast_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_contrast_slider.value_changed.connect(_on_forensic_slider_changed)
	retro_widgets.apply_retro_slider(_contrast_slider, true)
	forensic_bar.add_child(_contrast_slider)

	_contrast_val_label = _make_label("1.00x", 11, Color(0.75, 0.92, 1.0, 1.0))
	_contrast_val_label.custom_minimum_size = Vector2(42, 0)
	forensic_bar.add_child(_contrast_val_label)

	var reset_btn := _make_toolbar_button("Сброс")
	reset_btn.tooltip_text = "Сбросить фильтры проявки"
	reset_btn.pressed.connect(_reset_forensic_adjustments)
	forensic_bar.add_child(reset_btn)

func _open_photo_viewer() -> void:
	if _photo_viewer_overlay == null or _photos.is_empty():
		return
	var data: Dictionary = _photos[_selected_photo_index]
	var texture: Texture2D = data.get("texture", null)
	_photo_viewer_texture.texture = texture
	_photo_viewer_texture.visible = texture != null
	_photo_missing_label.visible = texture == null
	_photo_missing_label.text = "%s\n\nФайл не найден в res://assets/photos/\nПоказан плейсхолдер." % data["file"]
	_reset_photo_view()
	_reset_forensic_adjustments()
	_photo_viewer_title.text = "%s  (%d / %d)" % [data["file"], _selected_photo_index + 1, _photos.size()]
	_photo_viewer_overlay.visible = true
	_update_photo_title()
	_notify_photo_viewed(data)

func _on_forensic_slider_changed(_value: float) -> void:
	if _exposure_slider == null or _contrast_slider == null:
		return
	set_forensic_adjustments(_exposure_slider.value, _contrast_slider.value)

func _reset_forensic_adjustments() -> void:
	if not _photos.is_empty() and str(_photos[_selected_photo_index].get("id", "")) == "photo_night_0417":
		set_forensic_adjustments(1.0, 4.0)
	else:
		set_forensic_adjustments(0.0, 1.0)

func set_forensic_adjustments(exposure: float, contrast: float) -> void:
	if _exposure_slider and not is_equal_approx(_exposure_slider.value, exposure):
		_exposure_slider.set_value_no_signal(exposure)
	if _contrast_slider and not is_equal_approx(_contrast_slider.value, contrast):
		_contrast_slider.set_value_no_signal(contrast)
	if _exposure_val_label:
		_exposure_val_label.text = "%+.2f" % exposure
	if _contrast_val_label:
		_contrast_val_label.text = "%.2fx" % contrast
	if _photo_shader_mat:
		_photo_shader_mat.set_shader_parameter("exposure", exposure)
		_photo_shader_mat.set_shader_parameter("contrast", contrast)
	_evaluate_forensic_clue(exposure, contrast)

func _evaluate_forensic_clue(exposure: float, contrast: float) -> void:
	if _forensic_badge == null or _photos.is_empty():
		return
	var data: Dictionary = _photos[_selected_photo_index]
	var photo_id := str(data.get("id", ""))
	if photo_id == "photo_night_0417":
		_forensic_badge.visible = true
		if exposure > 3.0 and contrast < 1.60:
			_forensic_badge.text = "[ПРОЯВЛЕНО] НА СТЕНЕ ПОДВАЛА НАЦАРАПАНО: 0417"
			_forensic_badge.add_theme_color_override("font_color", Color(0.25, 1.0, 0.45, 1.0))
			if has_node("/root/GameState"):
				get_node("/root/GameState").mark_photo_0417_revealed()
		else:
			_forensic_badge.text = "[ТЁМНЫЙ СНИМОК] Подберите Экспозицию (> +3.00) и Контраст (< 1.60)"
			_forensic_badge.add_theme_color_override("font_color", Color(0.95, 0.82, 0.35, 1.0))
	else:
		_forensic_badge.visible = false

func _close_photo_viewer() -> void:
	if _photo_viewer_overlay:
		_photo_viewer_overlay.visible = false
	_photo_dragging = false
	if _photo_viewer_viewport:
		_photo_viewer_viewport.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _step_photo_viewer(delta: int) -> void:
	if _photos.is_empty():
		return
	_selected_photo_index = posmod(_selected_photo_index + delta, _photos.size())
	_apply_photo_selection()
	_open_photo_viewer()

func _reset_photo_view() -> void:
	_photo_zoom = 1.0
	_photo_pan = Vector2.ZERO
	_photo_dragging = false
	_update_photo_transform()

func _update_photo_transform() -> void:
	if _photo_viewer_texture == null or _photo_viewer_viewport == null:
		return
	_photo_viewer_texture.size = _photo_viewer_viewport.size
	_photo_viewer_texture.position = Vector2.ZERO
	_photo_viewer_texture.pivot_offset = _photo_viewer_texture.size * 0.5
	_photo_viewer_texture.scale = Vector2(_photo_zoom, _photo_zoom)
	_photo_viewer_texture.position = _photo_pan
	_update_photo_title()

func _update_photo_title() -> void:
	if _photo_viewer_title == null or _photos.is_empty():
		return
	var data: Dictionary = _photos[_selected_photo_index]
	_photo_viewer_title.text = "%s  (%d / %d)  ·  %d%%" % [
		data["file"],
		_selected_photo_index + 1,
		_photos.size(),
		int(round(_photo_zoom * 100.0)),
	]

func _on_photo_viewer_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_WHEEL_UP and mouse.pressed:
			_set_photo_zoom(_photo_zoom * 1.2, _photo_viewer_viewport.get_local_mouse_position())
			_photo_viewer_viewport.accept_event()
		elif mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN and mouse.pressed:
			_set_photo_zoom(_photo_zoom / 1.2, _photo_viewer_viewport.get_local_mouse_position())
			_photo_viewer_viewport.accept_event()
		elif mouse.button_index == MOUSE_BUTTON_LEFT:
			if mouse.pressed and _photo_zoom > 1.0:
				_photo_dragging = true
				_photo_viewer_viewport.mouse_default_cursor_shape = Control.CURSOR_DRAG
				_photo_viewer_viewport.accept_event()
			elif not mouse.pressed:
				_photo_dragging = false
				_photo_viewer_viewport.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				_photo_viewer_viewport.accept_event()
	elif event is InputEventMouseMotion and _photo_dragging:
		var motion := event as InputEventMouseMotion
		_photo_pan += motion.relative
		_clamp_photo_pan()
		_update_photo_transform()
		_photo_viewer_viewport.accept_event()

func _set_photo_zoom(target_zoom: float, focus_point: Vector2) -> void:
	var new_zoom := clampf(target_zoom, 1.0, 6.0)
	if is_equal_approx(new_zoom, _photo_zoom):
		return
	var ratio := new_zoom / _photo_zoom
	var center := _photo_viewer_viewport.size * 0.5
	_photo_pan = (focus_point - center) * (1.0 - ratio) + _photo_pan * ratio
	_photo_zoom = new_zoom
	_clamp_photo_pan()
	_update_photo_transform()

func _clamp_photo_pan() -> void:
	if _photo_viewer_viewport == null:
		return
	var limit := _photo_viewer_viewport.size * 0.5 * maxf(_photo_zoom - 1.0, 0.0)
	_photo_pan.x = clampf(_photo_pan.x, -limit.x, limit.x)
	_photo_pan.y = clampf(_photo_pan.y, -limit.y, limit.y)

func _notify_photo_viewed(data: Dictionary) -> void:
	if not has_node("/root/GameState") or data.get("missing", false):
		return
	var gs := get_node("/root/GameState")
	if data.get("id", "") == "photo_truck":
		gs.is_truck_photo_viewed = true

func select_photo_by_filename(target_filename: String) -> bool:
	for i in range(_photos.size()):
		if str(_photos[i].get("file", "")).to_lower() == target_filename.to_lower():
			_selected_photo_index = i
			_apply_photo_selection()
			return true
	return false

func _photo_card_style(selected: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = C_WHITE
	style.border_width_left = 2 if selected else 1
	style.border_width_top = 2 if selected else 1
	style.border_width_right = 2 if selected else 1
	style.border_width_bottom = 2 if selected else 1
	style.border_color = C_NAVY if selected else C_GRAY
	style.content_margin_left = 3.0
	style.content_margin_top = 3.0
	style.content_margin_right = 3.0
	style.content_margin_bottom = 3.0
	return style

func _add_photo_card(grid: GridContainer, index: int) -> void:
	var data: Dictionary = _photos[index]
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _photo_card_style(false))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 152)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.tooltip_text = data["file"]
	card.gui_input.connect(_on_photo_card_gui_input.bind(index))
	grid.add_child(card)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	card.add_child(box)

	if data.get("missing", false):
		var placeholder := PanelContainer.new()
		var placeholder_style := StyleBoxFlat.new()
		placeholder_style.bg_color = Color(0.9, 0.9, 0.88, 1.0)
		placeholder_style.border_width_left = 1
		placeholder_style.border_width_top = 1
		placeholder_style.border_width_right = 1
		placeholder_style.border_width_bottom = 1
		placeholder_style.border_color = C_GRAY
		placeholder_style.content_margin_left = 6.0
		placeholder_style.content_margin_top = 6.0
		placeholder_style.content_margin_right = 6.0
		placeholder_style.content_margin_bottom = 6.0
		placeholder.add_theme_stylebox_override("panel", placeholder_style)
		placeholder.custom_minimum_size = Vector2(0, 122)
		placeholder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var missing_box := VBoxContainer.new()
		missing_box.alignment = BoxContainer.ALIGNMENT_CENTER
		placeholder.add_child(missing_box)
		var missing_title := _make_heading("НЕТ ФАЙЛА", 11, C_RED)
		missing_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		missing_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		missing_box.add_child(missing_title)
		var missing_name := _make_label(str(data["file"]), 10, C_DARK_GRAY)
		missing_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		missing_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		missing_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		missing_box.add_child(missing_name)
		box.add_child(placeholder)
	else:
		var texture := TextureRect.new()
		texture.texture = data["texture"]
		texture.custom_minimum_size = Vector2(0, 122)
		texture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texture.size_flags_vertical = Control.SIZE_EXPAND_FILL
		texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(texture)

	var caption := _make_label(data["file"], 10, C_DARK_GRAY)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(caption)

	_gallery_cards.append(card)
	_gallery_captions.append(caption)

func _on_photo_card_gui_input(event: InputEvent, index: int) -> void:
	if not (event is InputEventMouseButton):
		return
	var mouse := event as InputEventMouseButton
	if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed:
		_selected_photo_index = index
		_apply_photo_selection()
		_notify_photo_viewed(_photos[index])
		if mouse.double_click:
			_open_photo_viewer()

func _apply_photo_selection() -> void:
	for index in range(_gallery_cards.size()):
		var selected := index == _selected_photo_index
		_gallery_cards[index].add_theme_stylebox_override("panel", _photo_card_style(selected))
		_gallery_captions[index].add_theme_color_override("font_color", C_NAVY if selected else C_DARK_GRAY)

func _open_photo_properties() -> void:
	if _photo_info_card == null or _photos.is_empty():
		return
	var data: Dictionary = _photos[_selected_photo_index]
	if data.get("id", "") == "photo_pickup_birthday" and has_node("/root/GameState"):
		get_node("/root/GameState").is_exif_viewed = true
	var body := "[b]Файл:[/b] %s\n[b]Тип:[/b] JPEG\n[b]Размер:[/b] %s\n\n[b]Дата съёмки:[/b] %s %s\n[b]Камера:[/b] %s\n[b]Разрешение:[/b] %s" % [
		data["file"],
		data["size"],
		data["date"],
		data["time"],
		data["camera"],
		data["resolution"],
	]
	_photo_info_card.open("Свойства изображения", body)

# ---------------------------------------------------------------------------
# Заметки
# ---------------------------------------------------------------------------

func _build_notes() -> void:
	_build_chrome(
		["Файл", "Правка", "Формат", "Вид", "Справка"],
		[{"text": "Открыть"}, {"text": "Сохранить"}, {"sep": true}, {"text": "Найти"}],
		"Строка 4, столбец 12",
		"UTF-8",
		"Блокнот"
	)

	var page := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = C_WHITE
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = C_GRAY
	style.content_margin_left = 12.0
	style.content_margin_top = 10.0
	style.content_margin_right = 12.0
	style.content_margin_bottom = 10.0
	page.add_theme_stylebox_override("panel", style)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(page)

	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = false
	text.selection_enabled = true
	text.scroll_active = true
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text.add_theme_font_override("normal_font", _mono_font)
	text.add_theme_font_size_override("normal_font_size", 14)
	text.add_theme_color_override("default_color", Color(0.1, 0.1, 0.1, 1))
	text.text = """[color=#000080]C:\\ROOT_ACCESS\\NOTES\\пароли.txt[/color]

Пароль от папки Работа: [bgcolor=#fff59d]др Юджина[/bgcolor]
(день и месяц, 4 цифры: ДДММ)

Накладную удалил, надо бы потом
очистить корзину.

- не забыть посмотреть свойства фото
  у ржавого пикапа

[color=#808080]------------------------------------------------[/color]
[color=#808080]24.09: день рождения Юджина[/color]

█
"""
	page.add_child(text)

# ---------------------------------------------------------------------------
# Корзина
# ---------------------------------------------------------------------------

func _build_recycle() -> void:
	_build_chrome(
		["Файл", "Правка", "Вид", "Справка"],
		[{"text": "Восстановить"}, {"text": "Очистить корзину"}],
		"3 объекта",
		"1,8 КБ",
		"Корзина"
	)

	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 4)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(root)

	var sidebar := _make_sidebar(root, 156.0)
	_sidebar_header(sidebar, "Задачи корзины")
	_sidebar_item(sidebar, ICON_RECYCLE, "Очистить корзину")
	_sidebar_item(sidebar, ICON_FILE, "Восстановить все")
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sidebar.add_child(spacer)
	var hint := _make_label("Удалённые файлы\nхранятся 30 дней", 10, C_DARK_GRAY)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sidebar.add_child(hint)

	var list_panel := _make_white_panel(root)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	list_panel.add_child(list)

	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", _row_style(Color(0.84, 0.84, 0.84)))
	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 6)
	var header_name := _make_heading("Имя", 11, Color.BLACK)
	header_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(header_name)
	var header_date := _make_heading("Дата удаления", 11, Color.BLACK)
	header_date.custom_minimum_size = Vector2(96, 0)
	header_row.add_child(header_date)
	var header_size := _make_heading("Размер", 11, Color.BLACK)
	header_size.custom_minimum_size = Vector2(58, 0)
	header_size.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header_row.add_child(header_size)
	header.add_child(header_row)
	list.add_child(header)

	_add_file_row(list, ICON_FILE, "старый_чек_автосервис.txt", "12.09.2009", "612 Б", {"type_width": 96.0, "size_width": 58.0})
	_add_file_row(list, ICON_FILE, "черновик_письма.txt", "28.09.2009", "1,0 КБ", {"alt": true, "type_width": 96.0, "size_width": 58.0})
	_add_file_row(list, ICON_FILE, "накладная_доставка.txt", "01.10.2009", "1,2 КБ", {"selected": true, "type_width": 96.0, "size_width": 58.0})

	var selected_hint := _make_label("Ключевой документ: накладная на аренду фургона", 10, C_RED)
	selected_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_child(selected_hint)
