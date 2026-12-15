extends Node

func _ready() -> void:
	await get_tree().process_frame
	print("[TEST SETTINGS] Старт проверки Настроек и экрана блокировки...")

	# 1. Проверка LockScreen + шестерёнка + фиксированная модалка
	var lock_scene := LockScreen.new()
	get_tree().root.add_child(lock_scene)
	await get_tree().process_frame

	var btn: Button = lock_scene.find_child("LockSettingsButton", true, false)
	assert(btn != null, "На LockScreen есть кнопка LockSettingsButton")
	btn.pressed.emit()
	await get_tree().process_frame

	var overlay: Control = lock_scene.find_child("SettingsOverlay", true, false)
	assert(overlay != null and overlay.visible, "Клик по шестерёнке открывает SettingsOverlay")

	# 2. Проверка AudioManager настроек
	var am := get_node("/root/AudioManager")
	am.set_sfx_volume(0.4)
	am.set_ambient_volume(0.25)
	am.set_crt_enabled(false)
	assert(absf(am.sfx_volume - 0.4) < 0.01, "sfx_volume обновился")
	assert(absf(am.ambient_volume - 0.25) < 0.01, "ambient_volume обновился")
	assert(am.crt_enabled == false, "crt_enabled обновился")
	am.reset_settings()
	assert(absf(am.sfx_volume - 1.0) < 0.01 and am.crt_enabled == true, "reset_settings сбрасывает значения")

	lock_scene.queue_free()

	# 3. Проверка Desktop.open_app("settings")
	get_tree().root.set_meta("is_test", true)
	var desktop: Desktop = load("res://scenes/desktop/Desktop.tscn").instantiate()
	get_tree().root.add_child(desktop)
	await get_tree().process_frame
	await get_tree().process_frame

	desktop.open_app("settings")
	await get_tree().process_frame
	var win: WindowFrame = desktop._find_window("settings")
	assert(win != null and win.visible, "Desktop.open_app('settings') открывает окно Настройки")

	print("SETTINGS TEST: PASS — все проверки Настроек и LockScreen пройдены.")
	get_tree().quit(0)
