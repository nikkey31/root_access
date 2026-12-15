extends Node

func _ready() -> void:
	get_tree().root.set_meta("is_test", true)
	print("====================================================")
	print("ЗАПУСК ТЕСТИРОВАНИЯ ПАРЫ 4 (ЗАДАЧА #17 - НИКИТА)")
	print("====================================================")

	if GameState:
		GameState.reset_state()

	# 1. Тест LockScreen (MURKA2004)
	var lock_script = load("res://scripts/ui/lock_screen.gd")
	var lock := Control.new()
	lock.set_script(lock_script)
	add_child(lock)
	await get_tree().process_frame

	lock.call("_on_password_submitted", "wrong1")
	lock.call("_on_password_submitted", "murka2004")
	assert(not GameState.is_os_unlocked, "Нижний регистр murka2004 или неверный пароль не должен открывать ОС")
	lock.call("_on_password_submitted", "MURKA2004")
	assert(GameState.is_os_unlocked, "Пароль MURKA2004 должен разблокировать ОС")
	print("[OK] LockScreen (MURKA2004) пройден")

	# 2. Тест проявки тёмного фото IMG_0417_night.png
	var preview_scene: PackedScene = load("res://scenes/apps/previews/AppPreview.tscn")
	var gallery = preview_scene.instantiate()
	gallery.set("kind", "gallery")
	add_child(gallery)
	await get_tree().process_frame

	assert(gallery.select_photo_by_filename("IMG_0417_night.png"), "IMG_0417_night.png должен быть в Галерее")
	gallery.call("_open_photo_viewer")
	gallery.call("set_forensic_adjustments", 3.5, 1.4)
	assert(GameState.is_photo_0417_revealed, "После проявки должен открыться код 0417")
	print("[OK] Проявка тёмного фото IMG_0417_night.png (0417) пройдена")

	# 3. Тест частотного эквалайзера для 3 .wav файлов
	var explorer_scene: PackedScene = load("res://scenes/apps/Explorer.tscn")
	var explorer = explorer_scene.instantiate()
	add_child(explorer)
	await get_tree().process_frame

	explorer.call("_show_audio_player", "memo_0922.wav")
	explorer.call("set_audio_equalizer", 320.0, 2950.0, 1850.0)
	assert(GameState.is_memo_filtered, "memo_0922.wav должен очиститься")
	explorer.call("_show_audio_player", "eugene_vm.wav")
	explorer.call("set_audio_equalizer", 540.0, 5750.0, 750.0)
	assert(GameState.is_eugene_vm_filtered, "eugene_vm.wav должен очиститься")
	explorer.call("_show_audio_player", "record.wav")
	explorer.call("set_audio_equalizer", 850.0, 3600.0, 2150.0)
	assert(GameState.is_record_filtered, "record.wav должен очиститься")
	print("[OK] Частотный эквалайзер для всех 3 .wav файлов пройден")

	# 4. Тест входа в Мессенджер (04171759)
	assert(not GameState.verify_messenger_password("1234"), "Неверный пароль мессенджера не должен пускать")
	assert(GameState.verify_messenger_password("04171759"), "Пароль 04171759 должен открывать мессенджер")
	assert(GameState.is_messenger_unlocked, "Флаг is_messenger_unlocked должен стать true")
	print("[OK] Пароль мессенджера (04171759) пройден")

	# 5. Тест мини-игры Тоннель мышкой (3 этапа + провал)
	var maze_script = load("res://scripts/ui/decrypt_maze_minigame.gd")
	var maze := Control.new()
	maze.set_script(maze_script)
	add_child(maze)
	await get_tree().process_frame
	var m_won := [false]
	var m_fail := [false]
	maze.connect("succeeded", func(): m_won[0] = true)
	maze.connect("failed", func(): m_fail[0] = true)
	maze.set("_active", true)
	maze.call("check_cursor_position", Vector2(468, 66))  # Этап 1 -> 2
	maze.call("check_cursor_position", Vector2(58, 236))  # Этап 2 -> 3
	maze.call("check_cursor_position", Vector2(473, 227)) # Этап 3 -> Красный квадрат!
	assert(m_won[0], "3-этапный тоннель мышкой должен завершаться победой на красном квадрате")
	maze.call("setup", false)
	maze.set("_active", true)
	maze.call("check_cursor_position", Vector2(100, 224)) # Центр в коридоре (y>=222), но край квадрата (224-6=218) касается стены!
	assert(m_fail[0], "Касание стены краем квадрата должно вызывать провал")
	print("[OK] Мини-игра Тоннель мышкой (3 этапа + квадратная коллизия) пройдена")

	# 6. Проверка полного удаления diary.enc из VFS
	var vfs = VFS.get_vfs()
	assert(not vfs.files_database.has("C:\\ROOT_ACCESS\\Работа\\diary.enc"), "diary.enc должен быть полностью удалён из VFS")
	print("[OK] Проверка удаления diary.enc пройдена")

	print("====================================================")
	print("ВСЕ ПРОВЕРКИ ПАРЫ 4 (#17) ПРОЙДЕНЫ УСПЕШНО!")
	print("====================================================")
	get_tree().quit(0)
