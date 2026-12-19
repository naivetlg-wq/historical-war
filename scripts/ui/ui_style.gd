extends RefCounted
## Ortak arayüz stili: sıcak krem yazılar, koyu şeffaf paneller, ince altın çerçeve.

const CREAM := Color(0.98, 0.94, 0.86)
const GOLD := Color(0.93, 0.74, 0.38)
const INK := Color(0.09, 0.06, 0.04)
static var _font: Font


static func font() -> Font:
	if _font == null:
		_font = load("res://assets/fonts/Cinzel.ttf")
	return _font


static func label(text: String, size: int, col: Color, shadow := false, serif := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if serif or size >= 36:
		l.add_theme_font_override("font", font())
	if shadow:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
		l.add_theme_constant_override("shadow_offset_x", 2)
		l.add_theme_constant_override("shadow_offset_y", 3)
		l.add_theme_constant_override("shadow_outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _box(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	s.content_margin_left = 18; s.content_margin_right = 18
	s.content_margin_top = 8; s.content_margin_bottom = 8
	s.shadow_color = Color(0, 0, 0, 0.3)
	s.shadow_size = 8
	return s


static func button(text: String, size: int, min_size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_override("font", font())
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_hover_color", Color(1, 0.9, 0.65))
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_stylebox_override("normal", _box(Color(0.1, 0.07, 0.05, 0.62), Color(0.93, 0.74, 0.38, 0.55)))
	b.add_theme_stylebox_override("hover", _box(Color(0.16, 0.1, 0.06, 0.75), GOLD))
	b.add_theme_stylebox_override("pressed", _box(Color(0.25, 0.15, 0.08, 0.85), GOLD))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


static func dim_panel() -> Control:
	var c := ColorRect.new()
	c.color = Color(0.05, 0.035, 0.02, 0.55)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	return c
