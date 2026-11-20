extends RefCounted
## Reads assets/fighters/clips.json and loads the horizontal sprite strips.

const DIR := "res://assets/fighters/"

var frame_size := Vector2i(24, 32)
var clips: Dictionary = {}
var ranks: Array = []
var sides: Array = []
var pattern := "{rank}_{side}_{clip}.png"
var _cache: Dictionary = {}

func _init(path: String = DIR + "clips.json") -> void:
	load_file(path)

func load_file(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		return false
	var size: Array = data.get("frame_size", [24, 32])
	frame_size = Vector2i(int(size[0]), int(size[1]))
	clips = data.get("clips", {})
	ranks = data.get("ranks", [])
	sides = data.get("sides", [])
	pattern = str(data.get("file_pattern", pattern))
	return not clips.is_empty()

func frames(clip: String) -> int:
	return int(clips[clip]["frames"]) if clips.has(clip) else 0

func duration(clip: String) -> float:
	if not clips.has(clip):
		return 0.0
	return float(clips[clip]["frames"]) / float(clips[clip]["fps"])

## Frame index at `elapsed` seconds into a clip; loops or holds the last frame.
func frame_at(clip: String, elapsed: float) -> int:
	var count := frames(clip)
	if count == 0:
		return 0
	var index := int(maxf(elapsed, 0.0) * float(clips[clip]["fps"]))
	if bool(clips[clip].get("loop", false)):
		return index % count
	return mini(index, count - 1)

func inject(rank: String, side: String, clip: String, tex: Texture2D) -> void:
	_cache[_key(rank, side, clip)] = tex

func texture(rank: String, side: String, clip: String) -> Texture2D:
	var key: String = _key(rank, side, clip)
	if _cache.has(key):
		return _cache[key]
	var path := DIR + pattern.format({"rank": rank, "side": side, "clip": clip})
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	elif FileAccess.file_exists(path):
		var image := Image.load_from_file(ProjectSettings.globalize_path(path))
		if image != null and not image.is_empty():
			tex = ImageTexture.create_from_image(image)
	if tex != null:
		_cache[key] = tex
	return tex

## True when every clip strip exists for this rank and side.
func available(rank: String, side: String) -> bool:
	if clips.is_empty():
		return false
	for clip in clips:
		if texture(rank, side, clip) == null:
			return false
	return true

func describe(rank: String, side: String) -> Array[String]:
	var lines: Array[String] = []
	for clip in clips:
		var tex := texture(rank, side, clip)
		lines.append("%s %s %s: %d frames, %d fps, %.2f s, strip %s" % [
			rank, side, clip, frames(clip), int(clips[clip]["fps"]), duration(clip),
			"found" if tex != null else "missing"])
	return lines

func _key(rank: String, side: String, clip: String) -> String:
	return "%s/%s/%s" % [rank, side, clip]
