class_name Desktop
extends Control

## Рабочий стол FARA OS: слой иконок, оконный менеджер, панель задач,
## меню «Пуск», трей и сюжетные часы (02:15 / 02.10.2009).
##
## Часы не читают системное время: по сценарию игра начинается в 02:15
## ночи, а время двигается только сюжетными событиями через
## set_story_time() / advance_story_time().

signal story_time_changed(hour: int, minute: int)

const WINDOW_FRAME := preload("res://scenes/ui/WindowFrame.tscn")
const APP_PREVIEW := preload("res://scenes/apps/previews/AppPreview.tscn")
const START_ITEM := preload("res://scenes/ui/StartMenuItem.tscn")

const APPS := [
	{
		"id": "computer",
		"title": "Мой компьютер",
		"icon": preload("res://assets/icons/computer.png"),
		"kind": "computer",
		"size": Vector2(780, 520),
		"min_size": Vector2(560, 360),
	},
	{
		"id": "browser",
		"title": "Браузер",
		"icon": preload("res://assets/icons/browser.png"),
		"kind": "browser",
		"size": Vector2(920, 620),
		"min_size": Vector2(640, 420),
	},
	{
		"id": "terminal",
		"title": "Терминал",
		"icon": preload("res://assets/icons/terminal.png"),
		"kind": "terminal",
		"size": Vector2(720, 470),
		"min_size": Vector2(480, 300),
	},
	{
		"id": "maps",
		"title": "Карты",
		"icon": preload("res://assets/icons/maps.png"),
		"kind": "maps",
		"size": Vector2(840, 560),
		"min_size": Vector2(560, 360),
	},
	{
		"id": "gallery",
		"title": "Галерея",
		"icon": preload("res://assets/icons/gallery.png"),
		"kind": "gallery",
		"size": Vector2(860, 580),
		"min_size": Vector2(600, 380),
	},
	{
		"id": "notes",
		"title": "Заметки",
		"icon": preload("res://assets/icons/notes.png"),
		"kind": "notes",
		"size": Vector2(660, 500),
		"min_size": Vector2(420, 300),
	},
	{
		"id": "games",
		"title": "Игры",
		"icon": null,
		"icon_path": "res://assets/icons/games_folder.png",
		"kind": "folder",
		"size": Vector2(760, 500),
		"min_size": Vector2(560, 340),
	},
	{
		"id": "recycle",
		"title": "Корзина",
		"icon": preload("res://assets/icons/recycle_bin.png"),
		"kind": "recycle",
		"size": Vector2(760, 480),
		"min_size": Vector2(520, 320),
	},
	{
		"id": "settings",
		"title": "Настройки",
		"icon": null,
		"icon_path": "res://assets/icons/settings.png",
		"kind": "settings",
		"size": Vector2(540, 390),
		"min_size": Vector2(480, 360),
	},
]

## Скрытые приложения папки C:\ROOT_ACCESS\Игры. В меню «Пуск» они не
## попадают: детектив должен найти их в Проводнике.
const GAME_APPS := [
	{
		"id": "fishing",
		"title": "Рыбалка",
		"icon": null,
		"icon_path": "res://assets/icons/fishing.png",
		"kind": "fishing",
		"size": Vector2(640, 500),
		"min_size": Vector2(480, 400),
	},
	{
		"id": "chess",
		"title": "Шахматы",
		"icon": null,
		"icon_path": "res://assets/icons/chess.png",
		"kind": "chess",
		"size": Vector2(720, 600),
		"min_size": Vector2(620, 520),
	},
	{
		"id": "shadow_fight_1",
		"title": "shadow_fight_1.exe",
		"icon": null,
		"icon_path": "res://assets/icons/shadow_fight_1.png",
		"kind": "shadow_fight_error",
		"size": Vector2(520, 300),
		"min_size": Vector2(440, 260),
	},
]

@export var single_click_to_open: bool = true
@export var story_hour: int = 2
@export var story_minute: int = 15
@export var story_date: String = "02.10.2009"
@export var crt_enabled: bool = true
@export var crt_curvature: float = 0.025
@export var crt_zoom: float = 0.975
@export var crt_corner_radius: float = 0.01
@export var crt_vignette: float = 0.14
@export var crt_aberration: float = 0.0007

@onready var icons_root: GridContainer = $DesktopSurface/Icons
@onready var window_layer: Control = $DesktopSurface/WindowLayer
@onready var taskbar: PanelContainer = $Taskbar
@onready var start_button: Button = $Taskbar/MainMargin/MainRow/StartButton
@onready var task_buttons: HBoxContainer = $Taskbar/MainMargin/MainRow/TaskButtons
@onready var time_label: Label = $Taskbar/MainMargin/MainRow/Tray/TrayMargin/TrayRow/Clock/TimeLabel
@onready var date_label: Label = $Taskbar/MainMargin/MainRow/Tray/TrayMargin/TrayRow/Clock/DateLabel
@onready var clock_box: VBoxContainer = $Taskbar/MainMargin/MainRow/Tray/TrayMargin/TrayRow/Clock
@onready var start_menu: PanelContainer = $StartMenu
@onready var start_search: LineEdit = $StartMenu/StartVBox/SearchMargin/Search
@onready var start_items: VBoxContainer = $StartMenu/StartVBox/Scroll/Items
@onready var tray_popup: PanelContainer = $TrayPopup
@onready var tray_popup_label: Label = $TrayPopup/PopupMargin/PopupLabel
@onready var shutdown_dialog: AcceptDialog = $ShutdownDialog
@onready var crt_layer: CanvasLayer = $CRTLayer
@onready var crt_effect: ColorRect = $CRTLayer/CRTEffect
@onready var crt_cursor: Control = $CursorLayer/Cursor
@onready var input_catcher: Control = $InputCatcher
@onready var thought_box: ThoughtBox = $ThoughtBox
@onready var final_timer_bar: FinalTimerBar = $FinalTimerBar
@onready var toast_banner: ToastBanner = $ToastBanner
@onready var ending_screen: Control = $EndingScreen
@onready var crisis_dialog: Control = $CrisisDialog

var _windows: Array[WindowFrame] = []
var _task_buttons: Dictionary = {}
var _active_window: WindowFrame = null
var _selected_icon: DesktopIcon = null
var _cascade_index: int = 0
var _tray_kind: String = ""
var _forwarding_input: bool = false
var _time_tween: Tween = null
var _crt_glitch_tween: Tween = null

func _ready() -> void:
	_build_desktop_icons()
	_build_start_menu()
	_connect_tray()
	_connect_game_state()
	_update_clock()
	if crisis_dialog:
		if crisis_dialog.has_signal("bribe_cancelled"):
			crisis_dialog.bribe_cancelled.connect(_on_crisis_bribe_cancelled)
		if crisis_dialog.has_signal("phishing_accepted"):
			crisis_dialog.phishing_accepted.connect(_on_crisis_phishing_accepted)
	start_menu.visible = false
	tray_popup.visible = false
	start_button.pressed.connect(_on_start_button_pressed)
	get_viewport().size_changed.connect(_on_viewport_resized)
	var am := get_node_or_null("/root/AudioManager")
	if am:
		if DisplayServer.get_name() != "headless":
			crt_enabled = bool(am.get("crt_enabled"))
		if am.has_signal("crt_setting_changed") and not am.crt_setting_changed.is_connected(set_crt_enabled):
			am.crt_setting_changed.connect(set_crt_enabled)
	_apply_crt_settings()
	_play_audio("start_ambient")

func _build_desktop_icons() -> void:
	for child in icons_root.get_children():
		var icon := child as DesktopIcon
		if icon == null:
			continue
		var app := _find_app(icon.app_id)
		if not app.is_empty():
			var tex := _get_app_icon(app)
			if tex != null:
				icon.icon_texture = tex
		icon.single_click_opens = single_click_to_open
		icon.pressed.connect(_on_icon_pressed)
		icon.activated.connect(_on_icon_activated)
		icon.focus_entered.connect(_on_icon_focused.bind(icon))

func _build_start_menu() -> void:
	for app in APPS:
		var item: StartMenuItem = START_ITEM.instantiate()
		item.app_id = app["id"]
		item.item_title = app["title"]
		item.item_icon = _get_app_icon(app)
		item.activated.connect(_on_start_item_activated)
		start_items.add_child(item)
	start_search.text_changed.connect(_on_start_search_changed)
	start_search.text_submitted.connect(_on_start_search_submitted)

func _connect_tray() -> void:
	var tray_row := $Taskbar/MainMargin/MainRow/Tray/TrayMargin/TrayRow
	var volume: Button = tray_row.get_node("VolumeButton")
	var network: Button = tray_row.get_node("NetworkButton")
	var battery: Button = tray_row.get_node("BatteryButton")
	volume.pressed.connect(_on_tray_pressed.bind("volume"))
	network.pressed.connect(_on_tray_pressed.bind("network"))
	battery.pressed.connect(_on_tray_pressed.bind("battery"))

	var is_test: bool = get_tree() != null and bool(get_tree().root.get_meta("is_test", false))
	if not is_test and (not has_node("/root/GameState") or not get_node("/root/GameState").is_os_unlocked):
		_show_lock_screen()

func _show_lock_screen() -> void:
	var existing := get_node_or_null("LockScreen")
	if existing:
		return
	var lock_script = load("res://scripts/ui/lock_screen.gd")
	if lock_script:
		var lock_screen := Control.new()
		lock_screen.set_script(lock_script)
		lock_screen.name = "LockScreen"
		add_child(lock_screen)
		if input_catcher:
			move_child(lock_screen, input_catcher.get_index())

func _update_clock() -> void:
	time_label.text = "%02d:%02d" % [story_hour, story_minute]
	date_label.text = story_date
	clock_box.tooltip_text = "%02d:%02d · %s" % [story_hour, story_minute, story_date]

## Публичный API для сюжетных скриптов: точное время.
func set_story_time(hour: int, minute: int) -> void:
	story_hour = posmod(hour, 24)
	story_minute = posmod(minute, 60)
	_update_clock()
	story_time_changed.emit(story_hour, story_minute)

## Публичный API для сюжетных скриптов: сдвиг времени вперёд (например,
## после дешифровки location.enc с 02:15 до 03:40).
func advance_story_time(minutes: int) -> void:
	var total := story_hour * 60 + story_minute + minutes
	total = posmod(total, 24 * 60)
	story_hour = int(total / 60.0)
	story_minute = total % 60
	_update_clock()
	story_time_changed.emit(story_hour, story_minute)

func get_story_time_string() -> String:
	return "%02d:%02d" % [story_hour, story_minute]

## Ускоренная перемотка часов (например, 02:15 -> 03:40 после дешифровки) с помехой ЭЛТ.
func animate_story_time_to(target_hour: int, target_minute: int, duration: float = 1.1) -> void:
	var start_total := story_hour * 60 + story_minute
	var end_total := posmod(target_hour, 24) * 60 + posmod(target_minute, 60)
	if end_total < start_total:
		end_total += 24 * 60

	if _time_tween and _time_tween.is_running():
		_time_tween.kill()

	play_crt_glitch(duration)
	if duration <= 0.0:
		set_story_time(target_hour, target_minute)
		return

	_time_tween = create_tween()
	_time_tween.set_trans(Tween.TRANS_CUBIC)
	_time_tween.set_ease(Tween.EASE_IN_OUT)
	_time_tween.tween_method(_apply_interpolated_minutes, float(start_total), float(end_total), duration)
	_time_tween.tween_callback(set_story_time.bind(target_hour, target_minute))

func _apply_interpolated_minutes(total_minutes: float) -> void:
	var m := posmod(int(round(total_minutes)), 24 * 60)
	story_hour = m / 60
	story_minute = m % 60
	_update_clock()

## Кратковременная помеха ЭЛТ-экрана (полоса сдвига и хроматическая аберрация).
func play_crt_glitch(duration: float = 0.8) -> void:
	if not crt_enabled or crt_effect == null:
		return
	var material := crt_effect.material as ShaderMaterial
	if material == null:
		return
	if _crt_glitch_tween and _crt_glitch_tween.is_running():
		_crt_glitch_tween.kill()
	_crt_glitch_tween = create_tween()
	_crt_glitch_tween.set_parallel(true)
	_crt_glitch_tween.tween_method(
		func(v: float) -> void: material.set_shader_parameter("glitch_intensity", v),
		0.0, 0.85, duration * 0.2
	)
	_crt_glitch_tween.tween_method(
		func(v: float) -> void: material.set_shader_parameter("glitch_intensity", v),
		0.85, 0.0, duration * 0.8
	).set_delay(duration * 0.2)

func _connect_game_state() -> void:
	if not has_node("/root/GameState"):
		return
	var gs := get_node("/root/GameState")
	if not gs.thought_triggered.is_connected(_on_game_thought_triggered):
		gs.thought_triggered.connect(_on_game_thought_triggered)
	if not gs.notification_triggered.is_connected(_on_game_notification_triggered):
		gs.notification_triggered.connect(_on_game_notification_triggered)
	if gs.has_signal("hint_triggered") and not gs.hint_triggered.is_connected(_on_game_hint_triggered):
		gs.hint_triggered.connect(_on_game_hint_triggered)
	if not gs.story_time_jump_requested.is_connected(_on_game_time_jump_requested):
		gs.story_time_jump_requested.connect(_on_game_time_jump_requested)
	if not gs.timer_started.is_connected(_on_game_timer_started):
		gs.timer_started.connect(_on_game_timer_started)
	if not gs.timer_updated.is_connected(_on_game_timer_updated):
		gs.timer_updated.connect(_on_game_timer_updated)
	if not gs.timer_expired.is_connected(_on_game_timer_expired):
		gs.timer_expired.connect(_on_game_timer_expired)
	if not gs.game_ended.is_connected(_on_game_ended):
		gs.game_ended.connect(_on_game_ended)
	if gs.has_signal("bribe_triggered") and not gs.bribe_triggered.is_connected(_on_game_bribe_triggered):
		gs.bribe_triggered.connect(_on_game_bribe_triggered)
	if gs.has_signal("phishing_triggered") and not gs.phishing_triggered.is_connected(_on_game_phishing_triggered):
		gs.phishing_triggered.connect(_on_game_phishing_triggered)
	if gs.has_signal("story_time_advance_requested") and not gs.story_time_advance_requested.is_connected(_on_game_time_advance_requested):
		gs.story_time_advance_requested.connect(_on_game_time_advance_requested)
	if gs.has_signal("state_reset") and not gs.state_reset.is_connected(_on_game_state_reset):
		gs.state_reset.connect(_on_game_state_reset)
	if gs.has_signal("os_unlocked") and not gs.os_unlocked.is_connected(_on_game_os_unlocked):
		gs.os_unlocked.connect(_on_game_os_unlocked)

func _disconnect_game_state() -> void:
	if not has_node("/root/GameState"):
		return
	var gs := get_node("/root/GameState")
	if gs.thought_triggered.is_connected(_on_game_thought_triggered):
		gs.thought_triggered.disconnect(_on_game_thought_triggered)
	if gs.notification_triggered.is_connected(_on_game_notification_triggered):
		gs.notification_triggered.disconnect(_on_game_notification_triggered)
	if gs.has_signal("hint_triggered") and gs.hint_triggered.is_connected(_on_game_hint_triggered):
		gs.hint_triggered.disconnect(_on_game_hint_triggered)
	if gs.story_time_jump_requested.is_connected(_on_game_time_jump_requested):
		gs.story_time_jump_requested.disconnect(_on_game_time_jump_requested)
	if gs.timer_started.is_connected(_on_game_timer_started):
		gs.timer_started.disconnect(_on_game_timer_started)
	if gs.timer_updated.is_connected(_on_game_timer_updated):
		gs.timer_updated.disconnect(_on_game_timer_updated)
	if gs.timer_expired.is_connected(_on_game_timer_expired):
		gs.timer_expired.disconnect(_on_game_timer_expired)
	if gs.game_ended.is_connected(_on_game_ended):
		gs.game_ended.disconnect(_on_game_ended)
	if gs.has_signal("bribe_triggered") and gs.bribe_triggered.is_connected(_on_game_bribe_triggered):
		gs.bribe_triggered.disconnect(_on_game_bribe_triggered)
	if gs.has_signal("phishing_triggered") and gs.phishing_triggered.is_connected(_on_game_phishing_triggered):
		gs.phishing_triggered.disconnect(_on_game_phishing_triggered)
	if gs.has_signal("state_reset") and gs.state_reset.is_connected(_on_game_state_reset):
		gs.state_reset.disconnect(_on_game_state_reset)
	if gs.has_signal("os_unlocked") and gs.os_unlocked.is_connected(_on_game_os_unlocked):
		gs.os_unlocked.disconnect(_on_game_os_unlocked)

func _sync_windows_to_game_state() -> void:
	if not has_node("/root/GameState"):
		return
	var gs := get_node("/root/GameState")
	var arr: Array = []
	for window in _windows:
		if not is_instance_valid(window) or not window.has_meta("app_id"):
			continue
		arr.append({
			"app_id": str(window.get_meta("app_id")),
			"x": int(window.position.x),
			"y": int(window.position.y),
			"w": int(window.size.x),
			"h": int(window.size.y),
			"minimized": not window.visible,
		})
	gs.saved_windows = arr
	gs.saved_story_hour = story_hour
	gs.saved_story_minute = story_minute

func _on_game_os_unlocked() -> void:
	if not has_node("/root/GameState"):
		return
	var gs := get_node("/root/GameState")
	if not _windows.is_empty() or gs.saved_windows.is_empty():
		return
	set_story_time(gs.saved_story_hour, gs.saved_story_minute)
	var to_restore: Array = gs.saved_windows.duplicate(true)
	for item in to_restore:
		if not (item is Dictionary):
			continue
		var app_id := str(item.get("app_id", ""))
		if app_id.is_empty():
			continue
		open_app(app_id)
		var frame := _find_window(app_id)
		if frame:
			if item.has("x") and item.has("y"):
				frame.position = Vector2(float(item["x"]), float(item["y"]))
			if item.has("w") and item.has("h"):
				frame.size = Vector2(float(item["w"]), float(item["h"]))
			if bool(item.get("minimized", false)):
				frame.minimize()
	_sync_windows_to_game_state()

func _on_game_state_reset() -> void:
	for window in _windows:
		if is_instance_valid(window):
			window.queue_free()
	_windows.clear()
	for btn in _task_buttons.values():
		if is_instance_valid(btn):
			btn.queue_free()
	_task_buttons.clear()
	_active_window = null
	_cascade_index = 0
	set_story_time(2, 15)
	_close_start_menu()
	_hide_tray_popup()
	if crisis_dialog:
		crisis_dialog.visible = false

func _is_ending_active() -> bool:
	if ending_screen and ending_screen.visible:
		return true
	if has_node("/root/GameState") and get_node("/root/GameState").final_ending != GameState.Ending.NONE:
		return true
	return false

func _on_game_thought_triggered(text: String) -> void:
	if _is_ending_active():
		return
	if thought_box:
		thought_box.enqueue_thought(text)

func _on_game_notification_triggered(text: String) -> void:
	if _is_ending_active():
		return
	if toast_banner:
		toast_banner.show_message(text)

func _on_game_hint_triggered(text: String) -> void:
	if _is_ending_active():
		return
	if toast_banner:
		toast_banner.show_hint(text)

func _on_game_time_jump_requested(target_hour: int, target_minute: int, animate: bool) -> void:
	if animate:
		animate_story_time_to(target_hour, target_minute, 1.1)
	else:
		set_story_time(target_hour, target_minute)

func _on_game_time_advance_requested(minutes: int) -> void:
	advance_story_time(minutes)

func _on_game_timer_started(duration: float) -> void:
	if thought_box:
		thought_box.set_compact_top_mode(true)
	if final_timer_bar:
		final_timer_bar.start_display(duration)

func _on_game_timer_updated(time_left: float) -> void:
	if final_timer_bar:
		final_timer_bar.update_time(time_left)

func _on_game_timer_expired() -> void:
	if final_timer_bar:
		final_timer_bar.show_expired()
	if crisis_dialog and crisis_dialog.has_method("close_dialog"):
		crisis_dialog.close_dialog()

func _on_game_bribe_triggered() -> void:
	open_app("terminal")
	if crisis_dialog and crisis_dialog.has_method("show_bribe"):
		crisis_dialog.show_bribe()
	elif toast_banner:
		toast_banner.show_message("Анонимный пейджер: $100 000 зачистят всё. Введи wipe --force и забудь.")

func _on_game_phishing_triggered() -> void:
	if crisis_dialog and crisis_dialog.has_method("show_phishing"):
		crisis_dialog.show_phishing()
	elif toast_banner:
		toast_banner.show_message("ТРЕВОГА: Обнаружена внешняя трассировка IP! Утечка координат.")

func _on_crisis_bribe_cancelled() -> void:
	if has_node("/root/GameState"):
		get_node("/root/GameState").cancel_bribe()

var _phishing_doom_pending: bool = false

func _on_crisis_phishing_accepted() -> void:
	if not has_node("/root/GameState"):
		return
	var gs := get_node("/root/GameState")
	var is_test_mode: bool = DisplayServer.get_name() == "headless" or (get_tree() != null and bool(get_tree().root.get_meta("is_test", false)))
	if is_test_mode:
		gs.trigger_ending(GameState.Ending.HORROR, {"reason": "phishing_geotag_leaked"})
		return
	if _phishing_doom_pending:
		return
	_phishing_doom_pending = true
	await get_tree().create_timer(5.0).timeout
	if is_inside_tree() and _phishing_doom_pending:
		_phishing_doom_pending = false
		gs.trigger_ending(GameState.Ending.HORROR, {"reason": "phishing_geotag_leaked"})

func _on_game_ended(ending_id: int, details: Dictionary) -> void:
	_phishing_doom_pending = false
	if crisis_dialog and crisis_dialog.has_method("close_dialog"):
		crisis_dialog.close_dialog()
	if toast_banner:
		toast_banner.hide_banner()
	if thought_box:
		thought_box.clear_thoughts()
		thought_box.visible = false
		thought_box.set_compact_top_mode(false)
	if final_timer_bar:
		final_timer_bar.stop_display()
	if ending_screen:
		ending_screen.display_ending(ending_id, details)


# ---------------------------------------------------------------------------
# Иконки и выбор
# ---------------------------------------------------------------------------

func _on_icon_pressed(icon: DesktopIcon) -> void:
	_play_audio("play_mouse_click")
	_select_icon(icon)

func _on_icon_focused(icon: DesktopIcon) -> void:
	_select_icon(icon)

func _on_icon_activated(app_id: String) -> void:
	open_app(app_id)

func _select_icon(icon: DesktopIcon) -> void:
	if _selected_icon == icon:
		return
	if is_instance_valid(_selected_icon):
		_selected_icon.selected = false
	_selected_icon = icon
	if is_instance_valid(icon):
		icon.selected = true

func _clear_selection() -> void:
	for icon in icons_root.get_children():
		if icon is DesktopIcon:
			icon.selected = false
	_selected_icon = null

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if start_menu.visible:
		return
	if _selected_icon == null or not _selected_icon.has_focus():
		return
	var delta := 0
	if key.keycode == KEY_UP or key.keycode == KEY_LEFT:
		delta = -1
	elif key.keycode == KEY_DOWN or key.keycode == KEY_RIGHT:
		delta = 1
	if delta == 0:
		return
	var index := _selected_icon.get_index()
	var next_index := clampi(index + delta, 0, icons_root.get_child_count() - 1)
	var next_icon := icons_root.get_child(next_index) as DesktopIcon
	if next_icon:
		next_icon.grab_focus()
		_select_icon(next_icon)
		get_viewport().set_input_as_handled()

# ---------------------------------------------------------------------------
# Оконный менеджер
# ---------------------------------------------------------------------------

func open_app(app_id: String) -> void:
	_close_start_menu()
	_hide_tray_popup()

	var existing := _find_window(app_id)
	if existing:
		if not existing.visible:
			existing.restore()
		_bring_to_front(existing)
		return

	var app := _find_app(app_id)
	if app.is_empty():
		push_warning("Неизвестное приложение: %s" % app_id)
		return

	var app_content: Control
	if app_id == "browser":
		var browser_scene: PackedScene = load("res://scenes/apps/Browser.tscn")
		app_content = browser_scene.instantiate()
	elif app_id == "terminal":
		var term_scene: PackedScene = load("res://scenes/apps/Terminal.tscn")
		app_content = term_scene.instantiate()
	elif app_id == "notes":
		var notes_scene: PackedScene = load("res://scenes/apps/Notes.tscn")
		app_content = notes_scene.instantiate()
	elif app_id == "settings":
		var settings_scene: PackedScene = load("res://scenes/apps/Settings.tscn")
		app_content = settings_scene.instantiate()
	elif app_id == "computer":
		var explorer_scene: PackedScene = load("res://scenes/apps/Explorer.tscn")
		var explorer: ExplorerApp = explorer_scene.instantiate()
		explorer.mode = "computer"
		explorer.initial_path = "Мой компьютер"
		app_content = explorer
	elif app_id == "games":
		var explorer_scene: PackedScene = load("res://scenes/apps/Explorer.tscn")
		var explorer: ExplorerApp = explorer_scene.instantiate()
		explorer.mode = "computer"
		explorer.initial_path = "C:\\ROOT_ACCESS\\Игры"
		app_content = explorer
	elif app_id == "fishing":
		var fishing_scene: PackedScene = load("res://scenes/apps/FishingMinigame.tscn")
		app_content = fishing_scene.instantiate()
	elif app_id == "chess":
		var chess_scene: PackedScene = load("res://scenes/apps/ChessMinigame.tscn")
		app_content = chess_scene.instantiate()
	elif app_id == "shadow_fight_1":
		var error_scene: PackedScene = load("res://scenes/apps/ShadowFightError.tscn")
		app_content = error_scene.instantiate()
	elif app_id == "recycle":
		var explorer_scene: PackedScene = load("res://scenes/apps/Explorer.tscn")
		var explorer: ExplorerApp = explorer_scene.instantiate()
		explorer.mode = "recycle"
		explorer.initial_path = "C:\\ROOT_ACCESS\\Корзина"
		app_content = explorer
	else:
		var preview: AppPreview = APP_PREVIEW.instantiate()
		preview.kind = app["kind"]
		app_content = preview

	var frame: WindowFrame = WINDOW_FRAME.instantiate()
	frame.window_title = app["title"]
	frame.window_icon = _get_app_icon(app)
	frame.min_window_size = app["min_size"]
	frame.set_meta("app_id", app_id)
	window_layer.add_child(frame)
	frame.embed_app(app_content)
	frame.close_requested.connect(_on_window_close.bind(frame))
	frame.minimize_requested.connect(_on_window_minimize.bind(frame))
	frame.focus_requested.connect(_on_window_focus.bind(frame))

	_place_window(frame, app["size"])
	_windows.append(frame)
	_cascade_index += 1
	_add_task_button(frame)
	_bring_to_front(frame)
	_play_audio("play_window_open")
	_sync_windows_to_game_state()

var _icon_cache: Dictionary = {}

func _get_app_icon(app: Dictionary) -> Texture2D:
	var direct = app.get("icon", null)
	if direct is Texture2D:
		return direct
	var path := str(app.get("icon_path", ""))
	if path.is_empty():
		return null
	if _icon_cache.has(path):
		return _icon_cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		var abs_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
	_icon_cache[path] = tex
	return tex

func _find_app(app_id: String) -> Dictionary:
	for app in APPS:
		if app["id"] == app_id:
			return app
	for app in GAME_APPS:
		if app["id"] == app_id:
			return app
	return {}

func _find_window(app_id: String) -> WindowFrame:
	for window in _windows:
		if is_instance_valid(window) and window.get_meta("app_id", "") == app_id:
			return window
	return null

func _place_window(frame: WindowFrame, requested_size: Vector2) -> void:
	var area := window_layer.size
	var target := Vector2(
		minf(requested_size.x, area.x - 24.0),
		minf(requested_size.y, area.y - 24.0)
	)
	frame.size = target
	var base := (area - target) * 0.5
	var step := float(_cascade_index % 5) * 22.0
	var position := base + Vector2(step - 44.0, step - 36.0)
	position.x = clampf(position.x, 8.0, maxf(8.0, area.x - target.x - 8.0))
	position.y = clampf(position.y, 8.0, maxf(8.0, area.y - target.y - 8.0))
	frame.position = position

func _add_task_button(frame: WindowFrame) -> void:
	var button := Button.new()
	button.text = frame.window_title
	button.icon = frame.window_icon
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.clip_text = true
	button.custom_minimum_size = Vector2(124, 36)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 11)
	button.add_theme_constant_override("icon_max_width", 16)
	button.tooltip_text = frame.window_title
	button.pressed.connect(_on_task_button_pressed.bind(frame))
	task_buttons.add_child(button)
	_task_buttons[frame] = button

func _on_task_button_pressed(frame: WindowFrame) -> void:
	if not is_instance_valid(frame):
		return
	if not frame.visible:
		frame.restore()
		_bring_to_front(frame)
	elif frame == _active_window:
		frame.minimize()
	else:
		_bring_to_front(frame)

func _bring_to_front(window: WindowFrame) -> void:
	if not is_instance_valid(window) or not window.visible:
		return
	window_layer.move_child(window, window_layer.get_child_count() - 1)
	for candidate in _windows:
		if is_instance_valid(candidate):
			candidate.set_active(candidate == window)
	_active_window = window
	_update_task_buttons()

func _on_window_focus(window: WindowFrame) -> void:
	_bring_to_front(window)

func _on_window_minimize(window: WindowFrame) -> void:
	_play_audio("play_window_close")
	_update_task_buttons()
	if window == _active_window:
		_active_window = null
		_activate_topmost_visible()
	_sync_windows_to_game_state()

func _on_window_close(window: WindowFrame) -> void:
	_play_audio("play_window_close")
	_windows.erase(window)
	if _task_buttons.has(window):
		var button: Button = _task_buttons[window]
		_task_buttons.erase(window)
		button.queue_free()
	if is_instance_valid(window):
		window.visible = false
	if window == _active_window:
		_active_window = null
		_activate_topmost_visible()
	else:
		_update_task_buttons()
	_sync_windows_to_game_state()

func _activate_topmost_visible() -> void:
	for i in range(window_layer.get_child_count() - 1, -1, -1):
		var frame := window_layer.get_child(i) as WindowFrame
		if frame and frame.visible:
			_bring_to_front(frame)
			return
	for candidate in _windows:
		if is_instance_valid(candidate):
			candidate.set_active(false)
	_active_window = null
	_update_task_buttons()

func _update_task_buttons() -> void:
	for frame in _task_buttons.keys():
		if not is_instance_valid(frame):
			continue
		var button: Button = _task_buttons[frame]
		button.button_pressed = (frame == _active_window and frame.visible)

func _window_at(global_point: Vector2) -> WindowFrame:
	for i in range(window_layer.get_child_count() - 1, -1, -1):
		var frame := window_layer.get_child(i) as WindowFrame
		if frame and frame.visible and frame.get_global_rect().has_point(global_point):
			return frame
	return null

# ---------------------------------------------------------------------------
# Меню «Пуск», трей и системные клики
# ---------------------------------------------------------------------------

func _on_start_button_pressed() -> void:
	_play_audio("play_mouse_click")
	if start_menu.visible:
		_close_start_menu()
	else:
		_open_start_menu()

func _open_start_menu() -> void:
	start_menu.visible = true
	start_button.set_pressed_no_signal(true)
	start_search.text = ""
	_on_start_search_changed("")
	_hide_tray_popup()
	start_search.grab_focus()

func _close_start_menu() -> void:
	if not start_menu.visible:
		return
	start_menu.visible = false
	start_button.set_pressed_no_signal(false)
	start_search.release_focus()

func _on_start_item_activated(app_id: String) -> void:
	open_app(app_id)
	_close_start_menu()

func _on_start_search_changed(query: String) -> void:
	var needle := query.strip_edges().to_lower()
	for item in start_items.get_children():
		if item is StartMenuItem:
			item.visible = needle.is_empty() or item.item_title.to_lower().contains(needle)

func _on_start_search_submitted(_query: String) -> void:
	for item in start_items.get_children():
		if item is StartMenuItem and item.visible:
			_on_start_item_activated(item.app_id)
			return

func _on_tray_pressed(kind: String) -> void:
	_play_audio("play_mouse_click")
	if tray_popup.visible and _tray_kind == kind:
		_hide_tray_popup()
		return
	_tray_kind = kind
	match kind:
		"volume":
			var am := get_node_or_null("/root/AudioManager")
			var pct := int(am.call("get_volume_percent")) if am and am.has_method("get_volume_percent") else 68
			var muted := bool(am.get("is_muted")) if am else false
			var state_str := "выключен (Mute)" if muted else "включён"
			tray_popup_label.text = "Громкость: %d%%\nЗвук ноутбука %s." % [pct, state_str]
		"network":
			tray_popup_label.text = "Сеть: нет подключения\nЛокальный сеанс, без внешней сети."
		"battery":
			tray_popup_label.text = "Батарея: 84%\nПитание от сети."
		_:
			tray_popup_label.text = ""
	tray_popup.visible = true
	call_deferred("_position_tray_popup")

func _play_audio(method_name: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method(method_name):
		am.call(method_name)

func _position_tray_popup() -> void:
	if not tray_popup.visible:
		return
	var popup_size := tray_popup.get_combined_minimum_size()
	tray_popup.size = popup_size
	tray_popup.position = Vector2(
		taskbar.position.x + taskbar.size.x - popup_size.x - 8.0,
		taskbar.position.y - popup_size.y - 6.0
	)

func _hide_tray_popup() -> void:
	tray_popup.visible = false
	_tray_kind = ""

func _on_viewport_resized() -> void:
	if tray_popup.visible:
		_position_tray_popup()
	for window in _windows:
		if is_instance_valid(window):
			window.call("_clamp_to_parent")
	_apply_crt_settings()

# ---------------------------------------------------------------------------
# CRT-линза и синхронизация программного курсора
# ---------------------------------------------------------------------------

func set_crt_enabled(value: bool) -> void:
	crt_enabled = value
	_apply_crt_settings()

func _crt_aspect() -> float:
	var viewport_size := get_viewport_rect().size
	return viewport_size.x / maxf(viewport_size.y, 1.0)

func _apply_crt_settings() -> void:
	if not is_node_ready():
		return
	crt_layer.visible = crt_enabled
	crt_cursor.visible = false
	input_catcher.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not crt_enabled:
		_set_os_cursor_hidden(false)
		return

	_set_os_cursor_hidden(true)
	var material := crt_effect.material as ShaderMaterial
	if material:
		material.set_shader_parameter("aspect", _crt_aspect())
		material.set_shader_parameter("curvature", crt_curvature)
		material.set_shader_parameter("zoom", crt_zoom)
		material.set_shader_parameter("corner_radius", crt_corner_radius)
		material.set_shader_parameter("vignette_strength", crt_vignette)
		material.set_shader_parameter("aberration", crt_aberration)

## Экранная точка (координаты вьюпорта) -> координаты интерфейса внутри линзы.
func crt_screen_to_ui(screen: Vector2) -> Vector2:
	var viewport_size := get_viewport_rect().size
	var uv := Vector2(screen.x / viewport_size.x, screen.y / viewport_size.y)
	var aspect := _crt_aspect()
	var p := (uv - Vector2(0.5, 0.5)) * 2.0
	p.x *= aspect
	var r2 := p.length_squared() / (aspect * aspect + 1.0)
	p *= 1.0 - crt_curvature * r2
	var src_uv := Vector2(0.5, 0.5) + (p / Vector2(aspect, 1.0)) * 0.5
	src_uv = (src_uv - Vector2(0.5, 0.5)) / crt_zoom + Vector2(0.5, 0.5)
	return Vector2(src_uv.x * viewport_size.x, src_uv.y * viewport_size.y)

## Обратное преобразование (для тестов и позиционирования элементов).
func crt_ui_to_screen(ui_pos: Vector2) -> Vector2:
	var viewport_size := get_viewport_rect().size
	var uv := Vector2(ui_pos.x / viewport_size.x, ui_pos.y / viewport_size.y)
	var aspect := _crt_aspect()
	var p := (uv - Vector2(0.5, 0.5)) * 2.0
	p.x *= aspect
	var source_radius := p.length()
	if source_radius < 0.00001:
		return ui_pos
	var direction := p / source_radius
	var target := source_radius * crt_zoom
	var max_q := sqrt(aspect * aspect + 1.0) * 1.25
	var low := 0.0
	var high := max_q
	for _i in range(24):
		var middle := (low + high) * 0.5
		var mapped := middle * (1.0 - crt_curvature * middle * middle / (aspect * aspect + 1.0))
		if mapped < target:
			low = middle
		else:
			high = middle
	var q := (low + high) * 0.5
	var screen_uv := Vector2(0.5, 0.5) + (direction * q / Vector2(aspect, 1.0)) * 0.5
	return Vector2(screen_uv.x * viewport_size.x, screen_uv.y * viewport_size.y)

## Видна ли экранная точка внутри скруглённого стекла кинескопа.
func crt_is_visible(screen: Vector2) -> bool:
	var viewport_size := get_viewport_rect().size
	if not Rect2(Vector2.ZERO, viewport_size).has_point(screen):
		return false
	var aspect := _crt_aspect()
	var p := (Vector2(screen.x / viewport_size.x, screen.y / viewport_size.y) - Vector2(0.5, 0.5)) * 2.0
	p.x *= aspect
	var q := p.abs() - Vector2(aspect - crt_corner_radius, 1.0 - crt_corner_radius)
	var sd := q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - crt_corner_radius
	return sd <= 0.0

func _update_crt_cursor(ui_pos: Vector2, screen_pos: Vector2) -> void:
	if not crt_enabled:
		crt_cursor.visible = false
		return
	crt_cursor.position = ui_pos
	crt_cursor.visible = crt_is_visible(screen_pos)

func warp_cursor_to_ui(ui_pos: Vector2) -> void:
	var screen_pos := crt_ui_to_screen(ui_pos) if crt_enabled else ui_pos
	_update_crt_cursor(ui_pos, screen_pos)
	if DisplayServer.get_name() != "headless":
		get_viewport().warp_mouse(screen_pos)

## InputCatcher отдаёт сюда сырые экранные координаты. Пересчитываем их
## в координаты интерфейса и отправляем уже исправленное событие в GUI.
func handle_crt_gui_input(event: InputEvent) -> void:
	if not crt_enabled or not (event is InputEventMouse):
		return
	var mouse_event := event as InputEventMouse
	var screen_point := mouse_event.position
	var mapped := crt_screen_to_ui(screen_point)
	var forwarded := event.duplicate() as InputEventMouse
	forwarded.position = mapped
	forwarded.global_position = mapped
	if forwarded is InputEventMouseMotion and mouse_event is InputEventMouseMotion:
		var motion := mouse_event as InputEventMouseMotion
		var forwarded_motion := forwarded as InputEventMouseMotion
		forwarded_motion.relative = mapped - crt_screen_to_ui(screen_point - motion.relative)
	_update_crt_cursor(mapped, screen_point)

	_forwarding_input = true
	var previous_filter := input_catcher.mouse_filter
	input_catcher.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().push_input(forwarded, true)
	input_catcher.mouse_filter = previous_filter
	_forwarding_input = false

func _set_os_cursor_hidden(hidden: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN if hidden else Input.MOUSE_MODE_VISIBLE)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_ENTER and crt_enabled:
		_set_os_cursor_hidden(true)
	elif what == NOTIFICATION_WM_MOUSE_EXIT:
		_set_os_cursor_hidden(false)
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		if has_node("/root/GameState"):
			var gs := get_node("/root/GameState")
			if gs.is_os_unlocked:
				_sync_windows_to_game_state()
				gs.save_game()

func _exit_tree() -> void:
	_disconnect_game_state()
	_set_os_cursor_hidden(false)

func _on_shutdown_pressed() -> void:
	_close_start_menu()
	if has_node("/root/GameState"):
		var gs := get_node("/root/GameState")
		_sync_windows_to_game_state()
		gs.save_game()
		gs.is_os_unlocked = false
	_show_lock_screen()

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
			if start_menu.visible:
				_close_start_menu()
				get_viewport().set_input_as_handled()
			elif tray_popup.visible:
				_hide_tray_popup()
				get_viewport().set_input_as_handled()
		return

	if event is InputEventMouse:
		var mouse_event := event as InputEventMouse
		var screen_point := mouse_event.position
		if crt_enabled:
			var mapped := crt_screen_to_ui(screen_point)
			if event is InputEventMouseMotion:
				var motion := event as InputEventMouseMotion
				var previous := crt_screen_to_ui(screen_point - motion.relative)
				motion.relative = mapped - previous
			mouse_event.position = mapped
			mouse_event.global_position = mapped
			_update_crt_cursor(mapped, screen_point)
		else:
			crt_cursor.visible = false

	if not (event is InputEventMouseButton):
		return
	var mouse := event as InputEventMouseButton
	if not mouse.pressed or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	var point := mouse.position

	# Клики внутри плавающих панелей не должны их закрывать.
	if start_menu.visible and start_menu.get_global_rect().has_point(point):
		return
	if tray_popup.visible and tray_popup.get_global_rect().has_point(point):
		return

	if start_menu.visible and not start_button.get_global_rect().has_point(point):
		_close_start_menu()
	if tray_popup.visible:
		_hide_tray_popup()

	if point.y >= taskbar.position.y:
		return

	var clicked := _window_at(point)
	if clicked:
		_bring_to_front(clicked)

func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mouse := event as InputEventMouseButton
	if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		_clear_selection()
