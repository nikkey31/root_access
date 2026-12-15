class_name NotesApp
extends Control

## Текстовый процессор «Заметки» (Notes / Notepad).
## Отображает список ключевых заметок слева и содержимое файла справа.
## Содержимое динамически читается из VFS.

signal note_opened(note_name: String)

@onready var notes_list: ItemList = $VBox/ContentMargin/Split/LeftPanel/NotesList
@onready var file_path_label: Label = $VBox/ContentMargin/Split/RightPanel/HeaderPanel/HeaderRow/FilePathLabel
@onready var date_label: Label = $VBox/ContentMargin/Split/RightPanel/HeaderPanel/HeaderRow/DateLabel
@onready var text_display: RichTextLabel = $VBox/ContentMargin/Split/RightPanel/TextPanel/Margin/TextDisplay
@onready var status_left: Label = $VBox/StatusBar/StatusMargin/StatusRow/StatusLeft
@onready var status_encoding: Label = $VBox/StatusBar/StatusMargin/StatusRow/StatusEncoding

const ICON_FILE := preload("res://assets/icons/file_text.png")

const DEFAULT_NOTES: Array[String] = [
	"список_дел.txt",
	"дела_на_неделю.txt",
	"покупки.txt",
	"контакты.txt",
	"гараж_инвентарь.txt",
	"пароли.txt",
	"долги.txt",
	"рецепт_плова.txt",
	"черновик_объявления.txt",
	"сон_29_09.txt",
	"заметка_шум.txt"
]

var current_file: String = ""

func _ready() -> void:
	_populate_notes_list()
	notes_list.item_selected.connect(_on_note_selected)
	notes_list.gui_input.connect(_on_notes_list_gui_input)
	text_display.gui_input.connect(_on_text_display_gui_input)
	
	if notes_list.item_count > 0:
		notes_list.select(0)
		_on_note_selected(0)
		
	if GameState:
		GameState.is_notes_opened = true

func _on_notes_list_gui_input(event: InputEvent) -> void:
	var scroll := notes_list.get_v_scroll_bar()
	if not scroll:
		return
	if event is InputEventPanGesture:
		scroll.value += event.delta.y * 30.0
		accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.is_pressed():
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				scroll.value -= scroll.step * 3.0
				accept_event()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				scroll.value += scroll.step * 3.0
				accept_event()

func _on_text_display_gui_input(event: InputEvent) -> void:
	var scroll := text_display.get_v_scroll_bar()
	if not scroll:
		return
	if event is InputEventPanGesture:
		scroll.value += event.delta.y * 30.0
		accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.is_pressed():
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				scroll.value -= scroll.step * 3.0
				accept_event()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				scroll.value += scroll.step * 3.0
				accept_event()

func _populate_notes_list() -> void:
	notes_list.clear()
	for file_name in DEFAULT_NOTES:
		var idx = notes_list.add_item(file_name, ICON_FILE)
		notes_list.set_item_tooltip(idx, file_name)

func _on_note_selected(index: int) -> void:
	if index < 0 or index >= notes_list.item_count:
		return
	var file_name = notes_list.get_item_text(index)
	open_note(file_name)

## Публичный API для открытия любой заметки по имени файла или пути.
func open_note(file_name: String) -> void:
	current_file = file_name
	var vfs = VFS.get_vfs() if VFS else null
	var content = ""
	var full_path = "C:\\ROOT_ACCESS\\" + file_name
	var date_str = "02.10.2009 01:47"

	if vfs:
		var res = vfs.read_file(file_name)
		if res.get("success", false):
			content = res.get("content", "")
			full_path = res.get("full_path", full_path)
		else:
			content = "[color=#cc0000]Ошибка: " + res.get("error", "Не удалось прочитать файл") + "[/color]"
		
		if vfs.files_database.has(full_path):
			var node = vfs.files_database[full_path]
			date_str = node.get("date_str", date_str)

	if file_name.get_file().to_lower() == "пароли.txt":
		if GameState:
			GameState.has_read_passwords_note = true
		content = _build_passwords_note_text()

	file_path_label.text = full_path
	date_label.text = date_str
	
	text_display.text = content
	status_left.text = "Файл: %s  |  Длина: %d симв." % [file_name.get_file(), content.length()]
	note_opened.emit(file_name)
	
	# Убеждаемся, что элемент выделен в списке
	for i in range(notes_list.item_count):
		if notes_list.get_item_text(i) == file_name:
			notes_list.select(i)
			break

func _build_passwords_note_text() -> String:
	var diff: int = GameState.current_difficulty if GameState else 0
	var messenger_line := ""
	var work_line := ""
	match diff:
		0: # Лёгкая: слегка визуально выделены, текст максимально прямой
			messenger_line = "[b][color=#0f4c81]веб-мессенджер: 1-я половина на стене подвала (фото в Галерее) + цена щуки из игры «Рыбалка», слитно[/color][/b]"
			work_line = "[b][color=#0f4c81]Папка Работа: др Юджина ДДММ + папка не забыть[/color][/b]"
		1: # Средняя: без выделения, текст более расплывчатый
			messenger_line = "веб-мессенджер: 1-я половина на стене подвала + цена щуки из игры"
			work_line = "Папка Работа: др Юджина ДДММ + папка не забыть"
		_: # Сложная: без выделения, минимум конкретики
			messenger_line = "веб-мессенджер: стена подвала + цена щуки"
			work_line = "Папка Работа: др Юджина ДДММ + папка не забыть"

	return """=== ПАРОЛИ (не терять!) ===

рабочая: murzik_77_work   (старая: murzik77)
автофорум: garage_king / murzik77
mail.ru: murzik_77
gmail: Murzik77!
форум железа: garage_king_77
скайп: simon_r77 или murzik_77 не помню
%s
ICQ забыл, восстанавливать
Накладную удалил потом очистить корзину
банк: НЕ ЗАПИСЫВАТЬ
%s
вайфай (мой) Rakhlinhom_77
вайфай у брата: jenya_wifi
домофон 380
кодовый замок гаража 1507
старый ноут (вход) . пусто""" % [messenger_line, work_line]
