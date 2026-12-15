class_name RetroWidgets
extends RefCounted

static var _grabber_normal: ImageTexture = null
static var _grabber_highlight: ImageTexture = null
static var _grabber_disabled: ImageTexture = null

static func apply_retro_slider(slider: HSlider, dark_bg: bool = false) -> void:
	if slider == null:
		return
	_ensure_grabber_textures()

	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.16, 0.19, 0.23, 1.0) if dark_bg else Color(0.55, 0.54, 0.51, 1.0)
	track.border_width_left = 1
	track.border_width_top = 1
	track.border_width_right = 1
	track.border_width_bottom = 1
	track.border_color = Color(0.06, 0.08, 0.1, 1.0) if dark_bg else Color(0.25, 0.25, 0.25, 1.0)
	track.content_margin_top = 3
	track.content_margin_bottom = 3

	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.06, 0.48, 0.54, 1.0) if dark_bg else Color(0.0, 0.0, 0.5, 1.0)
	fill.content_margin_top = 3
	fill.content_margin_bottom = 3

	var fill_hl := StyleBoxFlat.new()
	fill_hl.bg_color = Color(0.1, 0.62, 0.68, 1.0) if dark_bg else Color(0.08, 0.22, 0.68, 1.0)
	fill_hl.content_margin_top = 3
	fill_hl.content_margin_bottom = 3

	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_hl)
	slider.add_theme_icon_override("grabber", _grabber_normal)
	slider.add_theme_icon_override("grabber_highlight", _grabber_highlight)
	slider.add_theme_icon_override("grabber_disabled", _grabber_disabled)
	slider.add_theme_constant_override("center_grabber", 1)
	slider.custom_minimum_size.y = maxf(slider.custom_minimum_size.y, 18.0)
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

static func apply_retro_progress_bar(bar: ProgressBar, fill_color: Color = Color(0.0, 0.0, 0.5, 1.0)) -> void:
	if bar == null:
		return
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.75, 0.74, 0.71, 1.0)
	bg.border_width_left = 1
	bg.border_width_top = 1
	bg.border_width_right = 1
	bg.border_width_bottom = 1
	bg.border_color = Color(0.25, 0.25, 0.25, 1.0)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.border_width_left = 1
	fill.border_width_top = 1
	fill.border_width_right = 1
	fill.border_width_bottom = 1
	fill.border_color = fill_color.lightened(0.25)

	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)

static func _ensure_grabber_textures() -> void:
	if _grabber_normal != null:
		return
	_grabber_normal = _build_win98_grabber(
		Color(0.78, 0.77, 0.74, 1.0),
		Color(0.98, 0.98, 0.98, 1.0),
		Color(0.50, 0.50, 0.48, 1.0),
		Color(0.18, 0.18, 0.18, 1.0),
		Color(0.45, 0.45, 0.43, 1.0)
	)
	_grabber_highlight = _build_win98_grabber(
		Color(0.86, 0.85, 0.82, 1.0),
		Color(1.0, 1.0, 1.0, 1.0),
		Color(0.0, 0.0, 0.55, 1.0),
		Color(0.08, 0.08, 0.28, 1.0),
		Color(0.0, 0.0, 0.5, 1.0)
	)
	_grabber_disabled = _build_win98_grabber(
		Color(0.65, 0.65, 0.63, 1.0),
		Color(0.78, 0.78, 0.76, 1.0),
		Color(0.45, 0.45, 0.44, 1.0),
		Color(0.32, 0.32, 0.32, 1.0),
		Color(0.5, 0.5, 0.5, 1.0)
	)

static func _build_win98_grabber(
	face: Color,
	light: Color,
	mid_shadow: Color,
	dark_shadow: Color,
	grip: Color
) -> ImageTexture:
	var w := 11
	var h := 18
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(face)
	for x in range(w):
		img.set_pixel(x, 0, light)
		img.set_pixel(x, h - 1, dark_shadow)
		if x > 0 and x < w - 1:
			img.set_pixel(x, h - 2, mid_shadow)
	for y in range(h):
		img.set_pixel(0, y, light)
		img.set_pixel(w - 1, y, dark_shadow)
		if y > 0 and y < h - 1:
			img.set_pixel(w - 2, y, mid_shadow)
	for y in range(4, h - 4):
		img.set_pixel(4, y, grip)
		img.set_pixel(6, y, grip)
	return ImageTexture.create_from_image(img)


static var _checkbox_unchecked: ImageTexture = null
static var _checkbox_checked: ImageTexture = null

static func apply_retro_checkbox(cb: CheckBox) -> void:
	if cb == null:
		return
	_ensure_checkbox_textures()
	var empty := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		cb.add_theme_stylebox_override(st, empty)
	cb.add_theme_icon_override("unchecked", _checkbox_unchecked)
	cb.add_theme_icon_override("checked", _checkbox_checked)
	cb.add_theme_icon_override("unchecked_disabled", _checkbox_unchecked)
	cb.add_theme_icon_override("checked_disabled", _checkbox_checked)
	cb.add_theme_constant_override("h_separation", 8)
	for col in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		cb.add_theme_color_override(col, Color.BLACK)
	cb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

static func _ensure_checkbox_textures() -> void:
	if _checkbox_unchecked != null:
		return
	_checkbox_unchecked = _build_win98_checkbox(false)
	_checkbox_checked = _build_win98_checkbox(true)

static func _build_win98_checkbox(checked: bool) -> ImageTexture:
	var s := 14
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var dark_outer := Color(0.32, 0.32, 0.32, 1.0)
	var dark_inner := Color(0.14, 0.14, 0.14, 1.0)
	var light_outer := Color(0.98, 0.98, 0.98, 1.0)
	var light_inner := Color(0.75, 0.75, 0.75, 1.0)
	for i in range(s):
		img.set_pixel(i, 0, dark_outer)
		img.set_pixel(0, i, dark_outer)
		img.set_pixel(i, s - 1, light_outer)
		img.set_pixel(s - 1, i, light_outer)
	for i in range(1, s - 1):
		img.set_pixel(i, 1, dark_inner)
		img.set_pixel(1, i, dark_inner)
		img.set_pixel(i, s - 2, light_inner)
		img.set_pixel(s - 2, i, light_inner)
	if checked:
		var pts := [
			Vector2i(3, 7), Vector2i(3, 8),
			Vector2i(4, 8), Vector2i(4, 9),
			Vector2i(5, 9), Vector2i(5, 10),
			Vector2i(6, 8), Vector2i(6, 9),
			Vector2i(7, 7), Vector2i(7, 8),
			Vector2i(8, 6), Vector2i(8, 7),
			Vector2i(9, 5), Vector2i(9, 6),
			Vector2i(10, 4), Vector2i(10, 5),
		]
		for p in pts:
			img.set_pixel(p.x, p.y, Color.BLACK)
	return ImageTexture.create_from_image(img)
