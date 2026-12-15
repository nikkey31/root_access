extends Node

var _errors: Array[String] = []

func _check(cond: bool, msg: String) -> void:
	if cond:
		print("[OK] " + msg)
	else:
		print("[FAIL] " + msg)
		_errors.append(msg)

func _ready() -> void:
	await get_tree().process_frame
	print("[TEST HINTS] Старт проверки системы прогрессивных подсказок...")
	get_tree().root.set_meta("is_test", true)

	var desktop: Desktop = load("res://scenes/desktop/Desktop.tscn").instantiate()
	get_tree().root.add_child(desktop)
	await get_tree().process_frame
	await get_tree().process_frame

	var hints_received: Array[String] = []
	GameState.hint_triggered.connect(func(txt: String): hints_received.append(txt))

	# 1. На HARD подсказки не срабатывают вообще
	GameState.reset_state()
	GameState.is_os_unlocked = true
	GameState.current_difficulty = GameState.Difficulty.HARD
	GameState.evaluate_stuck_hints(200.0)
	_check(hints_received.is_empty(), "На HARD подсказки застоя отключены")

	# 2. На MEDIUM подсказки редкие (не при 40с, срабатывают при >= 85с)
	GameState.reset_state()
	GameState.is_os_unlocked = true
	GameState.current_difficulty = GameState.Difficulty.MEDIUM
	GameState.evaluate_stuck_hints(40.0)
	_check(hints_received.is_empty(), "На MEDIUM через 40с подсказки ещё нет")
	GameState.evaluate_stuck_hints(50.0)
	_check(hints_received.size() == 1 and hints_received[0].contains("заметки"), "На MEDIUM через 90с появилась редкая подсказка про заметки")

	# 3. На EASY подсказки проходят все этапы и отображаются в ToastBanner с крестиком
	GameState.reset_state()
	GameState.is_os_unlocked = true
	GameState.current_difficulty = GameState.Difficulty.EASY
	hints_received.clear()

	# Этап 1: read_passwords
	GameState.evaluate_stuck_hints(36.0)
	_check(hints_received.size() == 1 and desktop.toast_banner.visible, "EASY этап 1 (Заметки): ToastBanner открылся")
	_check(desktop.toast_banner.close_button != null and desktop.toast_banner.close_button.visible, "У ToastBanner видна кнопка закрытия ×")
	desktop.toast_banner.close_button.pressed.emit()
	_check(not desktop.toast_banner.visible, "Клик по крестику × закрывает подсказку")

	# Этап 2: reveal_0417
	GameState.has_read_passwords_note = true
	GameState.evaluate_stuck_hints(20.0) # cooldown + смена этапа
	GameState.evaluate_stuck_hints(46.0)
	_check(hints_received.size() == 2 and hints_received[1].contains("Галере"), "EASY этап 2 (Фото подвала): подсказка про Галерею")

	# Этап 3: catch_pike
	GameState.is_photo_0417_revealed = true
	GameState.evaluate_stuck_hints(20.0)
	GameState.evaluate_stuck_hints(46.0)
	_check(hints_received.size() == 3 and hints_received[2].contains("Рыбалка"), "EASY этап 3 (Щука): подсказка про Рыбалку")

	# Этап 4: unlock_messenger (ускорение от неверных попыток)
	GameState.is_fishing_pike_caught = true
	GameState.evaluate_stuck_hints(20.0)
	GameState.verify_messenger_password("0000")
	GameState.verify_messenger_password("1111")
	GameState.evaluate_stuck_hints(0.5)
	_check(hints_received.size() == 4 and hints_received[3].contains("Браузер"), "EASY этап 4 (Мессенджер): срабатывает после ошибок пароля")

	# Этап 5: unlock_work
	GameState.is_messenger_unlocked = true
	GameState.evaluate_stuck_hints(20.0)
	GameState.evaluate_stuck_hints(52.0)
	_check(hints_received.size() == 5 and hints_received[4].contains("не забыть"), "EASY этап 5 (Папка Работа): подсказка про ДР Юджина и «не забыть»")

	# Этап 6: chess_for_cipher
	GameState.is_work_folder_unlocked = true
	GameState.evaluate_stuck_hints(20.0)
	GameState.evaluate_stuck_hints(52.0)
	_check(hints_received.size() == 6 and hints_received[5].contains("Шахмат"), "EASY этап 6 (Ключ шифра): подсказка про Карты и Шахматы")

	# Этап 7: decrypt_location
	GameState.is_chess_puzzle_solved = true
	GameState.evaluate_stuck_hints(20.0)
	GameState.evaluate_stuck_hints(42.0)
	_check(hints_received.size() == 7 and hints_received[6].contains("decrypt"), "EASY этап 7 (Терминал): подсказка про decrypt")

	# Этап 8: listen_record
	GameState.is_location_decrypted = true
	GameState.evaluate_stuck_hints(20.0)
	GameState.evaluate_stuck_hints(36.0)
	_check(hints_received.size() == 8 and hints_received[7].contains("record.wav"), "EASY этап 8 (Аудио): подсказка про record.wav и эквалайзер")

	# Этап 9: final_choice
	GameState.mark_audio_listened()
	GameState.evaluate_stuck_hints(19.0)
	GameState.evaluate_stuck_hints(17.0)
	_check(hints_received.size() == 9 and hints_received[8].contains("6752"), "EASY этап 9 (Финал 60с): подсказка отличить грузовик от бокса")

	GameState.reset_state()
	if _errors.is_empty():
		print("HINTS TEST: PASS - все 9 этапов подсказок проверены.")
		get_tree().quit(0)
	else:
		print("HINTS TEST: FAIL (%d)" % _errors.size())
		get_tree().quit(1)
