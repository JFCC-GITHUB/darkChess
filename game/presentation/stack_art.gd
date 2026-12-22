extends RefCounted
## Draws the baked sprite-stack atlases in assets/stacks (made by tools/bake.gd).

const DIR := "res://assets/stacks/"

var meta: Dictionary = {}
var _textures: Dictionary = {}

func _init() -> void:
	meta = JSON.parse_string(FileAccess.get_file_as_string(DIR + "stacks.json"))

func texture(name: String) -> Texture2D:
	if not _textures.has(name):
		_textures[name] = load(DIR + name + ".png")
	return _textures[name]

## `foot` is the ground point under the model; `pose` 0 stands, 1 and 2 are the walk halves.
func draw(ci: CanvasItem, name: String, foot: Vector2, scale: float, angle: float, pose: int = 0, tint: Color = Color.WHITE) -> void:
	var m: Dictionary = meta[name]
	var size := Vector2(m["fw"], m["fh"])
	var column := posmod(roundi(angle / TAU * float(m["angles"])), int(m["angles"]))
	var row := mini(pose, int(m["poses"]) - 1)
	ci.draw_texture_rect_region(texture(name), Rect2((foot - Vector2(m["px"], m["py"]) * scale).round(), size * scale),
		Rect2(Vector2(column, row) * size, size), tint)
