extends RefCounted

## Shared colors of the dusk look, and the rounded box the panels and buttons use. No match fields.

const CREAM := Color("#140f23") # panel ground
const PAGE := Color("#0c0a14")
const FRAME := Color("#d4a237")
const INK := Color("#e8e0f5") # text on the ground
const HIDDEN := Color("#8a9ac8")
const FACE := Color("#F7F3EA")
const RED := Color("#ff6b5b")
const BLACK := Color("#8fd0ff") # the black side, readable on the dark ground
const BUTTON := Color("#2b2140")
const BUTTON_EDGE := Color("#6c5a8a")
const CHOSEN := Color("#e67e22")
const CHOSEN_EDGE := Color("#ffd27a")

static func box(bg: Color, edge: Color, width: int = 2, margin: float = 6.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = edge
	style.set_border_width_all(width)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(margin)
	return style
