extends RefCounted

const Harness = preload("res://tests/harness.gd")
const Clips = preload("res://presentation/fighter_clips.gd")

func run() -> Dictionary:
	var h = Harness.new()
	var c = Clips.new()
	h.eq(c.frame_size, Vector2i(24, 32), "frame size")
	h.eq(c.frames("idle"), 4, "idle frames")
	h.eq(c.frames("attack"), 6, "attack frames")
	h.eq(c.frames("hurt"), 2, "hurt frames")
	h.eq(c.frames("death"), 4, "death frames")
	h.ok(absf(c.duration("attack") - 0.5) < 0.001, "attack duration")
	h.eq(c.frame_at("idle", 100.0), (int(100.0 * 6)) % 4, "idle loops")
	h.eq(c.frame_at("death", 100.0), 3, "death holds last frame")
	h.ok(c.ranks.has("general"), "general listed")
	for side in ["red", "black"]:
		for line in c.describe("general", side):
			print(line)
	return h.report()
