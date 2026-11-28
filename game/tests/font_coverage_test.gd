extends RefCounted

## Every Chinese character written in the game's scripts must exist in the bundled font.
## Without this, a missing character shows as a hex-code box (this is what a browser
## and a Linux machine without Chinese fonts would show with no bundled font).

const Harness = preload("res://tests/harness.gd")
const FONT_PATH := "res://assets/fonts/fusion-pixel-12px-proportional-zh_tw.ttf"
const SOURCE_DIRS: PackedStringArray = ["res://engine", "res://presentation", "res://scenes"]

func run() -> Dictionary:
	var h = Harness.new()
	var font := load(FONT_PATH) as Font
	h.ok(font != null, "bundled font loads")
	if font == null:
		return h.report()
	h.eq(ProjectSettings.get_setting("gui/theme/custom_font"), FONT_PATH, "project uses the bundled font")
	var seen := {}
	for dir in SOURCE_DIRS:
		_collect(dir, seen)
	h.ok(seen.size() > 50, "found the game's Chinese text (%d characters)" % seen.size())
	for code in seen:
		h.ok(font.has_char(code), "font has U+%04X %s (%s)" % [code, char(code), seen[code]])
	return h.report()

func _collect(dir_path: String, seen: Dictionary) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		_collect(dir_path + "/" + sub, seen)
	for file_name in dir.get_files():
		if not (file_name.ends_with(".gd") or file_name.ends_with(".tscn")):
			continue
		var text := FileAccess.get_file_as_string(dir_path + "/" + file_name)
		for line in text.split("\n"):
			if line.strip_edges().begins_with("#"):
				continue # comments are never drawn
			for i in line.length():
				var code := line.unicode_at(i)
				if code > 127 and not seen.has(code):
					seen[code] = file_name
