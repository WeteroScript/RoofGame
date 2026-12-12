extends RefCounted

const ICE := Color("#56f6df")
const INK := Color("#10182e")
const WHITE := Color("#f0f8ff")
const GOLD := Color("#ffbd58")

static func style(fill: Color, radius := 14) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(radius)
	box.content_margin_left = 18
	box.content_margin_right = 18
	box.content_margin_top = 9
	box.content_margin_bottom = 9
	return box

static func label(parent: Node, title: String, px: int, tint := WHITE) -> Label:
	var item := Label.new()
	item.text = title
	item.add_theme_font_size_override("font_size",px)
	item.add_theme_color_override("font_color",tint)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	return item

static func button(parent: Node, title: String, action: Callable, primary := false) -> Button:
	var item := Button.new()
	item.text = title
	item.custom_minimum_size = Vector2(0,58)
	item.add_theme_font_size_override("font_size",21)
	var ink := INK if primary else WHITE
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		item.add_theme_color_override(state,ink)
	var fill := ICE if primary else Color("#263957")
	item.add_theme_stylebox_override("normal",style(fill))
	item.add_theme_stylebox_override("hover",style(fill.lightened(0.13)))
	item.add_theme_stylebox_override("pressed",style(fill.darkened(0.16)))
	item.pressed.connect(action)
	parent.add_child(item)
	return item
