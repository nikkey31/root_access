class_name ToastBanner
extends PanelContainer

## Всплывающая ретро-подсказка в правом нижнем углу над треем.
## Используется для системных уведомлений и подсказок на Лёгкой/Средней сложности.

@onready var title_label: Label = $Margin/VBox/HeaderRow/TitleLabel
@onready var message_label: Label = $Margin/VBox/MessageLabel
@onready var close_button: Button = $Margin/VBox/HeaderRow/CloseButton

var _hide_timer: float = 0.0

func _ready() -> void:
	visible = false
	close_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_button.pressed.connect(hide_banner)

func show_message(text: String, duration: float = 6.5, title_text: String = "Уведомление") -> void:
	var cleaned := text.strip_edges()
	if cleaned.is_empty():
		return
	if title_label:
		title_label.text = title_text
	message_label.text = cleaned
	_hide_timer = duration
	visible = true

func show_hint(text: String, duration: float = 14.0) -> void:
	show_message(text, duration, "Подсказка")
	if DisplayServer.get_name() != "headless":
		var am := get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_notify"):
			am.call("play_notify")

func hide_banner() -> void:
	visible = false
	_hide_timer = 0.0

func _process(delta: float) -> void:
	if not visible or _hide_timer <= 0.0:
		return
	_hide_timer -= delta
	if _hide_timer <= 0.0:
		hide_banner()
