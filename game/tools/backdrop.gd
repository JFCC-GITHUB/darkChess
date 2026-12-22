# The flat parts of the courtyard (mountains, sun, moon, ground) as seamless PNGs,
# taken from stack_lab in jfcc-github/html5Ninja.
# Saved at 2x because tiled drawing is 1 texel : 1 pixel and the whole scene uses 2-pixel dots.
extends RefCounted

static func _h(x: int, y: int) -> float:
	return fposmod(sin(x * 127.1 + y * 311.7) * 43758.5453, 1.0)

static func _save(img: Image, name: String) -> void:
	img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
	img.save_png("res://assets/stacks/bg_%s.png" % name)

static func _img(w: int, h: int) -> Image:
	return Image.create(w, h, false, Image.FORMAT_RGBA8)

static func bake() -> void:
	# Three ridges, farthest first; the later (nearer) the darker. Second set = blood moon.
	_ridge("far", 74, 0, ["8a4a78", "6d3a70", "f0b0a8"], ["6a2038", "501830", "c05050"])
	_ridge("mid", 58, 5, ["57326c", "432860", "57326c"], ["43142c", "320e24", "43142c"])
	_ridge("near", 36, 11, ["33224f", "281a42", "33224f"], ["260a1e", "1c0716", "260a1e"])
	_disc("sun", 40, Color("ffd27a"), Color("ffb04a"), true)
	_disc("moon", 34, Color("ff6a50"), Color("d8302e"), false)
	_grass()
	_wall()
	_rampart()

# Periodic over 512 dots, so it tiles without a seam.
static func _ridge(name: String, h: int, phase: int, dusk: Array, moon: Array) -> void:
	var w := 512
	var tops := PackedInt32Array()
	for x in w:
		var v := 0.0
		for o: Array in [[5, 0.5], [9, 0.3], [21, 0.14], [47, 0.06]]: # triangle waves give sharp peaks
			var f := fposmod(float(x) * o[0] / w + phase * 0.37 * o[0], 1.0)
			v += o[1] * (1.0 - absf(f * 2.0 - 1.0))
		tops.append(int(h * (1.0 - v * 0.95)))
	for set_i in 2:
		var c: Array = [dusk, moon][set_i]
		var img := _img(w, h)
		for x in w:
			var lit := tops[(x + 3) % w] < tops[x] # rising to the right = faces left, towards the light
			for y in range(tops[x], h):
				var col := Color(c[0] if lit != (_h(x / 2, y / 3) > 0.86) else c[1])
				if tops[x] < h * 0.3 and y - tops[x] < 6 - int(_h(x, 3) * 4.0):
					col = Color(c[2])
				img.set_pixel(x, y, col)
		_save(img, name + ("_moon" if set_i == 1 else ""))

static func _disc(name: String, r: int, rim: Color, core: Color, stripes: bool) -> void:
	var img := _img(2 * r, 2 * r)
	for y in 2 * r:
		for x in 2 * r:
			var d := Vector2(x + 0.5 - r, y + 0.5 - r).length()
			if d > r or (stripes and y > r and (y - r) % 7 < 1 + (y - r) / 12):
				continue
			var c := rim if d > r - 4 else core
			if not stripes and d < r - 4 and _h(x / 5, y / 4) > 0.8:
				c = core.darkened(0.2)
			img.set_pixel(x, y, c)
	_save(img, name)

static func _grass() -> void:
	var img := _img(128, 64)
	for y in 64:
		for x in 128:
			var n := _h(x / 7, y / 3) * 0.6 + _h(x, y) * 0.4
			img.set_pixel(x, y, Color("4a6b4a") if n > 0.72 else (Color("35513f") if n < 0.25 else Color("3f5e45")))
	for i in 46: # tufts
		var x := int(_h(i, 1) * 128)
		var y := 3 + int(_h(i, 2) * 60)
		for d: Vector2i in [Vector2i(0, 0), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, -2), Vector2i(-1, -2)]:
			img.set_pixel(posmod(x + d.x, 128), y + d.y, Color("6f9458"))
		if i % 9 == 0:
			img.set_pixel(x, y - 2, Color("f2a0bf")) # a fallen petal
	_save(img, "grass")

static func _wall() -> void:
	var img := _img(96, 18)
	for y in 18:
		for x in 96:
			var row := y / 6
			var xx := posmod(x + row * 8, 16)
			var c := Color("5c566c") if _h((x + row * 8) / 16, row) > 0.4 else Color("514b62")
			if y % 6 == 5 or xx == 0:
				c = Color("1c1728")
			elif y % 6 == 0:
				c = c.lightened(0.12)
			img.set_pixel(x, y, c)
	_save(img, "wall")

# The distant city wall: battlements on top of courses of brick.
static func _rampart() -> void:
	var img := _img(48, 20)
	for y in 20:
		for x in 48:
			var merlon := x % 12 < 8
			if y < 5 and not merlon:
				continue
			var row := y / 4
			var c := Color("6a5468") if _h((x + row * 6) / 12, row) > 0.4 else Color("5d495e")
			if y % 4 == 3 or (x + row * 6) % 12 == 0:
				c = Color("2e2238")
			elif y == 0 or y == 5:
				c = c.lightened(0.16)
			img.set_pixel(x, y, c)
	_save(img, "rampart")

