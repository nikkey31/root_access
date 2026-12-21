extends Node

# Глобальный менеджер состояния расследования (AutoLoad: GameState)
# Отвечает за сюжетный прогресс, проверку паролей, таймер и концовки

signal thought_triggered(text: String)
signal notification_triggered(text: String)
signal hint_triggered(text: String)
signal story_time_jump_requested(target_hour: int, target_minute: int, animate: bool)
signal folder_unlocked(folder_name: String)
signal location_decrypted()
signal audio_record_completed()
signal timer_started(duration: float)
signal timer_updated(time_left: float)
signal timer_expired()
signal bribe_triggered()
signal phishing_triggered()
signal game_ended(ending_id: int, details: Dictionary)
signal state_reset()
signal game_key_fragment_found(fragment: String)
signal os_unlocked()
signal photo_0417_revealed()
signal audio_file_filtered(file_name: String)
signal story_time_advance_requested(minutes: int)

enum Difficulty {
	EASY,
	MEDIUM,
	HARD
}

enum Ending {
	NONE = 0,
	SALVATION = 1,       # Склад № 3 (Идеальное спасение)
	FALSE_TRAIL = 2,     # Ложная точка на карте
	TIMEOUT = 3,         # 60 секунд истекли
	HORROR = 4,          # Утечка геолокации (Незваный гость)
	CORRUPTION = 5,      # Взятка $100k и wipe --force
	ACCIDENTAL_WIPE = 6  # Случайное удаление диска до предложения Саймона
}

# Текущая сложность игры
var current_difficulty: Difficulty = Difficulty.EASY

# Сюжетные флаги
var is_notes_opened: bool = false
var is_messenger_read: bool = false
var is_truck_photo_viewed: bool = false
var is_exif_viewed: bool = false
var is_work_folder_unlocked: bool = false
var is_location_decrypted: bool = false
var is_trash_inspected: bool = false
var is_audio_listened: bool = false
var is_os_unlocked: bool = false
var is_photo_0417_revealed: bool = false
var is_memo_filtered: bool = false
var is_eugene_vm_filtered: bool = false
var is_record_filtered: bool = false
var is_fishing_pike_caught: bool = false
var has_read_passwords_note: bool = false
var is_messenger_unlocked: bool = false
var has_chess_hint: bool = false
var decrypt_fail_counts: Dictionary = {}
var work_fail_count: int = 0
var messenger_fail_count: int = 0
var saved_windows: Array = []
var saved_story_hour: int = 2
var saved_story_minute: int = 15

var _hint_stage: String = ""
var _stage_stuck_elapsed: float = 0.0
var _hint_cooldown: float = 0.0
var _shown_hint_ids: Dictionary = {}

# Папка «Игры» и пасхалки мини-игр
var is_games_folder_inspected: bool = false
var fishing_catch_count: int = 0
var has_game_key_fragment: bool = false
var game_key_fragment: String = ""
var is_chess_puzzle_solved: bool = false
var is_shadow_fight_error_seen: bool = false

# Финальный таймер и ловушки
var is_timer_active: bool = false
var time_remaining: float = 60.0
var bribe_shown: bool = false
var bribe_cancelled: bool = false
var phishing_delay_remaining: float = -1.0
var phishing_shown: bool = false
var final_ending: Ending = Ending.NONE
var selected_map_point: String = ""

# Допустимый пароль от папки «Работа» (2409 + 8854)
const VALID_WORK_PASSWORDS: Array[String] = [
	"24098854"
]

const OS_PASSWORD: String = "MURKA2004"
const MESSENGER_PASSWORD: String = "04171759"
const DECRYPT_KEY: String = "LENINA54E8"

func _ready() -> void:
	print("[GameState] Инициализирован менеджер расследования. Время: 02:15.")

func reset_state() -> void:
	current_difficulty = Difficulty.EASY
	is_notes_opened = false
	is_messenger_read = false
	is_truck_photo_viewed = false
	is_exif_viewed = false
	is_work_folder_unlocked = false
	is_location_decrypted = false
	is_trash_inspected = false
	is_audio_listened = false
	is_games_folder_inspected = false
	fishing_catch_count = 0
	has_game_key_fragment = false
	game_key_fragment = ""
	is_chess_puzzle_solved = false
	is_shadow_fight_error_seen = false
	is_os_unlocked = false
	is_photo_0417_revealed = false
	is_memo_filtered = false
	is_eugene_vm_filtered = false
	is_record_filtered = false
	is_fishing_pike_caught = false
	has_read_passwords_note = false
	is_messenger_unlocked = false
	has_chess_hint = false
	decrypt_fail_counts.clear()
	work_fail_count = 0
	messenger_fail_count = 0
	_hint_stage = ""
	_stage_stuck_elapsed = 0.0
	_hint_cooldown = 0.0
	_shown_hint_ids.clear()
	saved_windows.clear()
	saved_story_hour = 2
	saved_story_minute = 15
	is_timer_active = false
	time_remaining = 60.0
	bribe_shown = false
	bribe_cancelled = false
	phishing_delay_remaining = -1.0
	phishing_shown = false
	final_ending = Ending.NONE
	selected_map_point = ""
	emit_signal("state_reset")

func _process(delta: float) -> void:
	var is_test_env := DisplayServer.get_name() == "headless" or (get_tree() != null and bool(get_tree().root.get_meta("is_test", false)))
	if not is_test_env:
		evaluate_stuck_hints(delta)

	if not is_timer_active or final_ending != Ending.NONE:
		return

	time_remaining -= delta
	if time_remaining <= 0.0:
		# Абсолютный приоритет таймера при 00:00 (защита от гонки состояний)
		time_remaining = 0.0
		is_timer_active = false
		phishing_delay_remaining = -1.0
		emit_signal("timer_updated", 0.0)
		emit_signal("timer_expired")
		trigger_ending(Ending.TIMEOUT, {"reason": "time_expired"})
		return

	emit_signal("timer_updated", time_remaining)
	_check_timer_events(delta)

func start_final_timer(duration: float = 60.0) -> void:
	if final_ending != Ending.NONE:
		return
	time_remaining = duration
	is_timer_active = true
	bribe_shown = false
	bribe_cancelled = false
	phishing_delay_remaining = -1.0
	phishing_shown = false
	emit_signal("timer_started", duration)
	print("[GameState] Запущен финальный 60-секундный таймер!")

func stop_timer() -> void:
	is_timer_active = false
	phishing_delay_remaining = -1.0

func cancel_bribe() -> void:
	if not is_timer_active or final_ending != Ending.NONE:
		return
	if bribe_cancelled or phishing_shown:
		return
	bribe_cancelled = true
	phishing_delay_remaining = 5.0

func _check_timer_events(delta: float) -> void:
	# На 30-й секунде (когда осталось <= 30.0) вылетает взятка от Саймона
	if time_remaining <= 30.0 and not bribe_shown:
		bribe_shown = true
		emit_signal("bribe_triggered")
		emit_signal("thought_triggered", "Сто тысяч… Нет. Нет!")

	# Через 5 секунд после отмены взятки вылетает фишинг-ловушка с геолокацией
	if bribe_cancelled and not phishing_shown and phishing_delay_remaining >= 0.0:
		phishing_delay_remaining -= delta
		if phishing_delay_remaining <= 0.0:
			phishing_delay_remaining = -1.0
			phishing_shown = true
			emit_signal("phishing_triggered")

func verify_work_password(input_password: String) -> bool:
	var cleaned = input_password.strip_edges().to_lower().replace(" ", "")
	for valid in VALID_WORK_PASSWORDS:
		if cleaned == valid.to_lower():
			is_work_folder_unlocked = true
			emit_signal("folder_unlocked", "Работа")
			print("[GameState] Папка «Работа» успешно разблокирована!")
			return true
	return false

func verify_os_password(input_password: String) -> bool:
	var cleaned = input_password.strip_edges().replace(" ", "")
	if cleaned == OS_PASSWORD:
		is_os_unlocked = true
		save_game()
		emit_signal("os_unlocked")
		trigger_thought("Два плюс два. Хоть что-то в эту ночь просто.", false)
		return true
	return false

func verify_messenger_password(input_password: String) -> bool:
	var cleaned = input_password.strip_edges().replace(" ", "")
	if cleaned == MESSENGER_PASSWORD:
		is_messenger_unlocked = true
		return true
	messenger_fail_count += 1
	if _get_current_hint_stage() == "unlock_messenger":
		_stage_stuck_elapsed += 18.0
	return false

func register_work_fail() -> void:
	work_fail_count += 1
	if _get_current_hint_stage() == "unlock_work":
		_stage_stuck_elapsed += 20.0

func verify_decryption(file_name: String, key: String) -> bool:
	var normalized_file = file_name.strip_edges().to_lower()
	var normalized_key = _normalize_key(key)
	
	if normalized_file == "location.enc" and normalized_key == DECRYPT_KEY:
		is_location_decrypted = true
		emit_signal("location_decrypted")
		emit_signal("story_time_jump_requested", 3, 40, true)
		trigger_thought("Аудиофайл. Одиннадцать секунд. Надо послушать.", false)
		print("[GameState] location.enc успешно дешифрован!")
		return true
	return false

func _normalize_key(raw: String) -> String:
	var normalized := raw.strip_edges().to_upper()
	for sep in [" ", "\t", "+", "-", "_", ",", ";", ":", "/"]:
		normalized = normalized.replace(sep, "")
	return normalized
func register_decrypt_fail(file_name: String) -> int:
	var key := file_name.strip_edges().to_lower()
	var count := int(decrypt_fail_counts.get(key, 0)) + 1
	decrypt_fail_counts[key] = count
	if _get_current_hint_stage() == "decrypt_location":
		_stage_stuck_elapsed += 16.0
	return count

func is_decrypt_simplified(file_name: String) -> bool:
	var key := file_name.strip_edges().to_lower()
	return int(decrypt_fail_counts.get(key, 0)) >= 3 or has_chess_hint

func consume_chess_hint() -> bool:
	if not has_chess_hint:
		return false
	has_chess_hint = false
	return true

func mark_photo_0417_revealed() -> void:
	if is_photo_0417_revealed:
		return
	is_photo_0417_revealed = true
	emit_signal("photo_0417_revealed")
	trigger_thought("На стене подвала нацарапано 0417... Это явно часть какого-то кода.", true)
	trigger_notification("Улика проявлена: код 0417 на стене", Difficulty.EASY)

func mark_audio_file_filtered(file_name: String) -> void:
	var f := file_name.strip_edges().to_lower()
	if f == "memo_0922.wav":
		if is_memo_filtered:
			return
		is_memo_filtered = true
		emit_signal("audio_file_filtered", f)
		emit_signal("story_time_advance_requested", 5)
		trigger_thought("Щука и папка «Игры»... Неужели он спрятал часть ключа в обычной рыбалке?", true)
	elif f == "eugene_vm.wav":
		if is_eugene_vm_filtered:
			return
		is_eugene_vm_filtered = true
		emit_signal("audio_file_filtered", f)
		emit_signal("story_time_advance_requested", 5)
		trigger_thought("Юджин предупреждает: не перепутать грузовик с боксом. Важная деталь.", true)
	elif f == "record.wav":
		if is_record_filtered:
			return
		is_record_filtered = true
		emit_signal("audio_file_filtered", f)
		trigger_thought("Помехи ушли! Саймон сказал про грузовик 6-7-5-2...", true)

func mark_audio_listened() -> void:
	if is_audio_listened:
		return
	is_audio_listened = true
	emit_signal("audio_record_completed")
	trigger_thought("Звонок из дежурной части: Саймон вышел на связь! У меня ровно 60 секунд, чтобы назвать точку на карте!", false)
	start_final_timer(60.0)

## Первое открытие папки C:\ROOT_ACCESS\Игры в Проводнике.
func mark_games_folder_inspected() -> void:
	if is_games_folder_inspected:
		return
	is_games_folder_inspected = true
	trigger_thought("Папка «Игры»... Рыбалка, шахматы, какой-то Shadow Fight. Даже у таких чудовищ есть бытовые слабости, помогающие убивать время между расправами.", false)
	print("[GameState] Папка «Игры» исследована.")

## Учёт пойманной рыбы. После третьего улова игра сама подкинет кейс.
func register_fishing_catch(_fish_name: String) -> void:
	fishing_catch_count += 1
	print("[GameState] Рыбалка: поймано рыб - ", fishing_catch_count)

## Награда «Рыбалки»: старый кейс с фрагментом ключа дешифрования.
func find_game_key_fragment(fragment: String = "LENINA") -> bool:
	if has_game_key_fragment:
		return false
	has_game_key_fragment = true
	game_key_fragment = fragment
	emit_signal("game_key_fragment_found", fragment)
	# Награду показываем всегда, вне зависимости от выбранной сложности.
	emit_signal("notification_triggered", "Найден фрагмент ключа: «%s». Возможно, он подойдёт к зашифрованному файлу." % fragment)
	trigger_thought("Старый кейс... На внутренней крышке процарапано: «%s». Это же часть ключа к location.enc!" % fragment, false)
	print("[GameState] Найден фрагмент игрового ключа: ", fragment)
	return true

## Шахматная задача «мат в 2 хода» решена.
func solve_chess_puzzle() -> void:
	if is_chess_puzzle_solved:
		return
	is_chess_puzzle_solved = true
	emit_signal("notification_triggered", "Шахматная задача решена.")
	trigger_thought("Мат в два хода. Отдал ферзя, чтобы зажать короля. Саймон всегда считал жертвы наперёд.", false)
	print("[GameState] Шахматная задача решена.")

## Попытка запуска битого shadow_fight_1.exe.
func mark_shadow_fight_error() -> void:
	is_shadow_fight_error_seen = true
	trigger_thought("Shadow Fight 1... Критические файлы ресурсов повреждены. Похоже на битый пиратский бинарник из нулевых. Ничего, у нас есть дела поважнее.", false)
	print("[GameState] Обнаружена ошибка CRC 0x8004F012 в shadow_fight_1.exe.")

func trigger_thought(text: String, is_clue_hint: bool = false) -> void:
	if final_ending != Ending.NONE:
		return
	# На сложной сложности (и средней для части подсказок) отключаются наводящие мысли об уликах
	if is_clue_hint and current_difficulty != Difficulty.EASY:
		return
	emit_signal("thought_triggered", text)

func trigger_notification(text: String, max_difficulty: Difficulty = Difficulty.EASY) -> void:
	if int(current_difficulty) > int(max_difficulty):
		return
	emit_signal("notification_triggered", text)


func _get_current_hint_stage() -> String:
	if final_ending != Ending.NONE:
		return "done"
	if is_timer_active:
		return "final_choice"
	if is_location_decrypted and not is_audio_listened:
		return "listen_record"
	if is_work_folder_unlocked and not is_location_decrypted:
		if not is_chess_puzzle_solved:
			return "chess_for_cipher"
		return "decrypt_location"
	if is_messenger_unlocked and not is_work_folder_unlocked:
		return "unlock_work"
	if not has_read_passwords_note:
		return "read_passwords"
	if not is_photo_0417_revealed and not is_messenger_unlocked:
		return "reveal_0417"
	if not is_fishing_pike_caught and not is_messenger_unlocked:
		return "catch_pike"
	if not is_messenger_unlocked:
		return "unlock_messenger"
	return "done"


func evaluate_stuck_hints(delta: float) -> void:
	if not is_os_unlocked or final_ending != Ending.NONE:
		return
	if current_difficulty == Difficulty.HARD:
		return

	var stage := _get_current_hint_stage()
	if stage == "done":
		return

	if stage != _hint_stage:
		_hint_stage = stage
		_stage_stuck_elapsed = 0.0

	_stage_stuck_elapsed += delta
	if _hint_cooldown > 0.0:
		_hint_cooldown = maxf(0.0, _hint_cooldown - delta)
		return

	var is_easy := (current_difficulty == Difficulty.EASY)
	var is_medium := (current_difficulty == Difficulty.MEDIUM)

	match stage:
		"read_passwords":
			if is_easy:
				if _stage_stuck_elapsed >= 35.0 and _try_emit_hint("easy_notes_1", "Откройте «Заметки» на рабочем столе и посмотрите файл пароли.txt."):
					return
				if _stage_stuck_elapsed >= 80.0 and _try_emit_hint("easy_notes_2", "В списке файлов приложения «Заметки» выберите пароли.txt."):
					return
			elif is_medium:
				if _stage_stuck_elapsed >= 85.0 and _try_emit_hint("med_notes_1", "Проверьте личные заметки и документы на рабочем столе."):
					return

		"reveal_0417":
			if is_easy:
				if _stage_stuck_elapsed >= 45.0 and _try_emit_hint("easy_0417_1", "В пароли.txt упоминается стена подвала. Откройте «Галерею» и найдите тёмный снимок подвала IMG_0417_night.jpg."):
					return
				if _stage_stuck_elapsed >= 95.0 and _try_emit_hint("easy_0417_2", "Увеличьте яркость на тёмном фото подвала в «Галерее», чтобы увидеть код на стене."):
					return
			elif is_medium:
				if _stage_stuck_elapsed >= 110.0 and _try_emit_hint("med_0417_1", "В списке дел есть упоминание про тёмный снимок без вспышки. Попробуйте осветлить его в «Галерее»."):
					return

		"catch_pike":
			if is_easy:
				if _stage_stuck_elapsed >= 45.0 and _try_emit_hint("easy_pike_1", "Вторую часть пароля для веб-мессенджера (цена щуки) можно найти в папке «Игры» в приложении «Рыбалка»."):
					return
				if _stage_stuck_elapsed >= 95.0 and _try_emit_hint("easy_pike_2", "Поймайте щуку в «Рыбалке» и посмотрите её цену. Это вторая половина пароля."):
					return
			elif is_medium:
				if _stage_stuck_elapsed >= 110.0 and _try_emit_hint("med_pike_1", "Вторую половину пароля от мессенджера ищите в папке «Игры»."):
					return

		"unlock_messenger":
			if is_easy:
				if (_stage_stuck_elapsed >= 35.0 or messenger_fail_count >= 2) and _try_emit_hint("easy_msg_1", "Откройте «Браузер» и зайдите в веб-мессенджер. Пароль состоит из 8 цифр: код со стены подвала и цена щуки слитно."):
					return
			elif is_medium:
				if (_stage_stuck_elapsed >= 95.0 or messenger_fail_count >= 3) and _try_emit_hint("med_msg_1", "Обе части пароля уже найдены. Осталось войти в веб-мессенджер через «Браузер»."):
					return

		"unlock_work":
			if is_easy:
				if _stage_stuck_elapsed >= 50.0 and _try_emit_hint("easy_work_1", "Пароль от папки «Работа»: дата рождения Юджина (ДДММ из переписки или фото у пикапа) и код из папки «Мои документы\\не забыть»."):
					return
				if (_stage_stuck_elapsed >= 105.0 or work_fail_count >= 2) and _try_emit_hint("easy_work_2", "Откройте «Мой компьютер», зайдите в «Мои документы\\не забыть» и послушайте memo.wav. Допишите эти 4 цифры после 2409."):
					return
			elif is_medium:
				if (_stage_stuck_elapsed >= 125.0 or work_fail_count >= 3) and _try_emit_hint("med_work_1", "Дату рождения Юджина можно узнать в переписке и на фото у пикапа, а вторую часть кода искать в папке «не забыть»."):
					return

		"chess_for_cipher":
			if is_easy:
				if _stage_stuck_elapsed >= 50.0 and _try_emit_hint("easy_cipher_1", "Откройте инструкцию шифрования в папке «Работа». Адрес Мишель отмечен в «Картах», а клетка мата находится в «Шахматах» (папка «Игры»)."):
					return
				if _stage_stuck_elapsed >= 105.0 and _try_emit_hint("easy_cipher_2", "Поставьте мат в 2 хода в «Шахматах» через жертву ферзя. Клетка финального мата нужна для ключа к location.enc."):
					return
			elif is_medium:
				if _stage_stuck_elapsed >= 125.0 and _try_emit_hint("med_cipher_1", "Для ключа к location.enc посмотрите инструкцию в папке «Работа», затем проверьте «Карты» и партию в папке «Игры»."):
					return

		"decrypt_location":
			var fail_cnt := int(decrypt_fail_counts.get("location.enc", 0))
			if is_easy:
				if (_stage_stuck_elapsed >= 40.0 or fail_cnt >= 2) and _try_emit_hint("easy_dec_1", "Откройте «Терминал», перейдите в папку командой cd Работа и введите: decrypt location.enc -k <адрес><клетка_мата>."):
					return
				if _stage_stuck_elapsed >= 90.0 and _try_emit_hint("easy_dec_2", "Вводите ключ заглавными латинскими буквами без пробелов: адрес из «Карт» и клетка мата из «Шахмат»."):
					return
			elif is_medium:
				if (_stage_stuck_elapsed >= 105.0 or fail_cnt >= 3) and _try_emit_hint("med_dec_1", "Обе части ключа уже известны, расшифруйте location.enc через «Терминал» командой decrypt."):
					return

		"listen_record":
			if is_easy:
				if _stage_stuck_elapsed >= 35.0 and _try_emit_hint("easy_rec_1", "В папке «Работа» появился файл record.wav. Откройте его через «Мой компьютер» и настройте эквалайзер, чтобы убрать помехи."):
					return
				if _stage_stuck_elapsed >= 80.0 and _try_emit_hint("easy_rec_2", "Подберите положение трёх ползунков эквалайзера до 100% чистоты сигнала и дослушайте запись до конца."):
					return
			elif is_medium:
				if _stage_stuck_elapsed >= 95.0 and _try_emit_hint("med_rec_1", "В папке «Работа» после дешифровки появился аудиофайл. Уберите помехи и прослушайте его."):
					return

		"final_choice":
			if is_easy:
				if _stage_stuck_elapsed >= 16.0 and time_remaining > 14.0 and not is_trash_inspected and _try_emit_hint("easy_final_1", "Номер 6752 относится к грузовику, а не к боксу. Проверьте накладную в «Корзине» или фото фуры в «Галерее»."):
					return
				if _stage_stuck_elapsed >= 34.0 and time_remaining > 8.0 and _try_emit_hint("easy_final_2", "Откройте «Карты» и отправьте группу на точку, куда по накладной ехал грузовик 6752."):
					return


func _try_emit_hint(hint_id: String, text: String) -> bool:
	if _shown_hint_ids.has(hint_id):
		return false
	_shown_hint_ids[hint_id] = true
	_hint_cooldown = 18.0
	emit_signal("hint_triggered", text)
	return true

func trigger_ending(ending: Ending, details: Dictionary = {}) -> void:
	if final_ending != Ending.NONE:
		return
	final_ending = ending
	is_timer_active = false
	phishing_delay_remaining = -1.0
	emit_signal("game_ended", int(ending), details)
	print("[GameState] Игра завершена! Концовка: ", ending, " Детали: ", details)

const SAVE_PATH: String = "user://savegame.json"

func has_save_data() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func clear_save_data() -> void:
	if get_tree() and bool(get_tree().root.get_meta("is_test", false)):
		return
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

func save_game() -> void:
	if get_tree() and bool(get_tree().root.get_meta("is_test", false)):
		return
	var data := {
		"difficulty": int(current_difficulty),
		"is_work_folder_unlocked": is_work_folder_unlocked,
		"is_location_decrypted": is_location_decrypted,
		"is_photo_0417_revealed": is_photo_0417_revealed,
		"is_messenger_unlocked": is_messenger_unlocked,
		"is_fishing_pike_caught": is_fishing_pike_caught,
		"fishing_catch_count": fishing_catch_count,
		"has_read_passwords_note": has_read_passwords_note,
		"story_hour": saved_story_hour,
		"story_minute": saved_story_minute,
		"windows": saved_windows,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		return false
	current_difficulty = int(parsed.get("difficulty", 0)) as Difficulty
	is_work_folder_unlocked = bool(parsed.get("is_work_folder_unlocked", false))
	is_location_decrypted = bool(parsed.get("is_location_decrypted", false))
	is_photo_0417_revealed = bool(parsed.get("is_photo_0417_revealed", false))
	is_messenger_unlocked = bool(parsed.get("is_messenger_unlocked", false))
	is_fishing_pike_caught = bool(parsed.get("is_fishing_pike_caught", false))
	fishing_catch_count = int(parsed.get("fishing_catch_count", 0))
	has_read_passwords_note = bool(parsed.get("has_read_passwords_note", false))
	saved_story_hour = int(parsed.get("story_hour", 2))
	saved_story_minute = int(parsed.get("story_minute", 15))
	var win_data: Variant = parsed.get("windows", [])
	saved_windows = win_data.duplicate(true) if win_data is Array else []
	return true

