# godot --headless --path game --script res://tools/bake.gd
# Writes assets/stacks/: one atlas per model (columns = angles, rows = poses), stacks.json and the backdrop.
extends SceneTree

const Models := preload("res://tools/stack_models.gd")
const StackModel := preload("res://tools/stack_model.gd")
const Backdrop := preload("res://tools/backdrop.gd")
const Wood := preload("res://tools/wood.gd")
const OUT := "res://assets/stacks/"
const ANGLES := 16
const PROP_ANGLES := 8
const ELEV := 40.0

func _init() -> void:
	var meta := {}
	for side: String in Models.TEAM:
		for rank: String in Models.RANKS:
			var poses: Array = []
			for pose: int in [0, 1, -1]:
				poses.append(Models.fighter(rank, side, pose))
			_bake(meta, "%s_%s" % [side, rank], poses, ANGLES)
	_bake(meta, "coin", [Models.coin()], 1)
	for name: String in Models.PROPS:
		# The gate is only ever seen from the front.
		_bake(meta, name, [Models.prop(name)], 1 if name == "gate" else PROP_ANGLES)
	for name: String in Models.MOVING:
		_bake(meta, name, [Models.prop(name, 0), Models.prop(name, 1), Models.prop(name, -1)], 1)
	var out := FileAccess.open(OUT + "stacks.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(meta, "\t"))
	Backdrop.bake()
	Wood.bake()
	quit()

func _bake(meta: Dictionary, name: String, poses: Array, angles: int) -> void:
	var first: StackModel = poses[0]
	var f := StackModel.frame_info(first.w, first.l, first.h, ELEV)
	var atlas := Image.create(f.fw * angles, f.fh * poses.size(), false, Image.FORMAT_RGBA8)
	for p in poses.size():
		for a in angles:
			atlas.blit_rect((poses[p] as StackModel).bake_frame(TAU * a / angles, ELEV), Rect2i(0, 0, f.fw, f.fh), Vector2i(a * f.fw, p * f.fh))
	atlas.save_png(OUT + name + ".png")
	meta[name] = {"fw": f.fw, "fh": f.fh, "px": f.px, "py": f.py, "poses": poses.size(), "angles": angles}
