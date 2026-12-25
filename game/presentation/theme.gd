extends RefCounted

## Shared colors of the dusk look, the rounded box of panels and buttons, and crisp text sizes. No match fields.

const CREAM := Color("#140f23") # panel ground
const PAGE := Color("#0c0a14")
const FRAME := Color("#d4a237")
const INK := Color("#e8e0f5") # text on the ground
const HIDDEN := Color("#8a9ac8")
const FACE := Color("#F7F3EA")
const RED := Color("#ff6b5b")
const BLACK := Color("#8fd0ff") # the black side, readable on the dark ground
const GREEN := Color("#7be08c")
const SIDES := {"red": RED, "black": BLACK, "green": GREEN}
const BUTTON := Color("#2b2140")
const BUTTON_EDGE := Color("#6c5a8a")
const CHOSEN := Color("#a94f00") # white text on it reads at 5:1
const CHOSEN_EDGE := Color("#ffd27a")

static func box(bg: Color, edge: Color, width: int = 2, margin: float = 6.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = edge
	style.set_border_width_all(width)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(margin)
	return style

## Screen pixels per design pixel; main.gd keeps it up to date.
static var scale := 1.0

## The font is drawn on a 12-dot grid: the size nearest `size` at which one dot is a whole number
## of screen pixels, so that no stroke comes out thinner than its neighbour.
static func crisp(size: float) -> int:
	if scale < 1.0: # a window too small for the grid: snapping would only distort the layout
		return int(roundf(size))
	var dot := maxf(1.0, roundf(size * scale / 12.0))
	return int(roundf(12.0 * dot / scale))

## Gives a label or button its text size; resize_text() applies it again when the window changes.
static func set_text_size(control: Control, size: int) -> void:
	control.set_meta("text_size", size)
	_apply_text_size(control)

static func resize_text(root: Node) -> void:
	for node in root.find_children("*", "Control", true, false):
		if node.has_meta("text_size"):
			_apply_text_size(node)

static func _apply_text_size(control: Control) -> void:
	var size := crisp(control.get_meta("text_size"))
	var dot := maxi(1, int(roundf(size / 12.0)))
	control.add_theme_font_size_override("font_size", size)
	if control is Button:
		control.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
		control.add_theme_constant_override("outline_size", dot * 2)
	else: # one dot of drop shadow gives the thin strokes an edge
		control.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		control.add_theme_constant_override("shadow_offset_x", dot)
		control.add_theme_constant_override("shadow_offset_y", dot)
