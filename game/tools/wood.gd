# The wooden set of the other look: a plank tile and the two sides of a turned wooden chessman.
extends RefCounted

const OUT := "res://assets/stacks/"

static func _h(x: int, y: int) -> float:
	return fposmod(sin(x * 127.1 + y * 311.7) * 43758.5453, 1.0)

static func bake() -> void:
	_planks()
	_piece("wood_piece", Color("e9c58a"), false)
	_piece("wood_back", Color("b9813f"), true)

# Four planks, seamless both ways: grain lines, knots and a seam under each plank.
static func _planks() -> void:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		var plank := y / 16
		var base := Color("c4904f") if plank % 2 == 0 else Color("b98546")
		for x in 64:
			var c := base
			var wave := int(sin((x + plank * 23) * TAU / 64.0) * 2.0)
			if (y + wave) % 5 == 0 and _h(x / 9, y + plank) > 0.3:
				c = base.darkened(0.14)
			elif _h(x, y) > 0.96:
				c = base.lightened(0.1)
			if y % 16 == 15 or x == (plank * 29) % 64:
				c = Color("6e4824")
			elif y % 16 == 0:
				c = base.lightened(0.16)
			img.set_pixel(x, y, c)
	img.save_png(OUT + "wood_board.png")

# A thick round chessman seen slightly from below the top: 32 x 36, the face centred on (16, 16).
static func _piece(name: String, face: Color, carved: bool) -> void:
	var img := Image.create(32, 36, false, Image.FORMAT_RGBA8)
	var inside := func(x: int, y: int, cy: float, r: float) -> bool:
		return Vector2(x + 0.5 - 16.0, y + 0.5 - cy).length() <= r
	for y in 36:
		for x in 32:
			var d := Vector2(x + 0.5 - 16.0, y + 0.5 - 16.0).length()
			if inside.call(x, y, 16.0, 15.0):
				var c := face
				if int(d * 1.3 + _h(x / 3, y / 3) * 2.0) % 4 == 0:
					c = face.darkened(0.07) # growth rings
				if d > 13.5:
					c = face.lightened(0.18) if y + x < 32 else face.darkened(0.2)
				elif d > 10.5 and d <= 11.7:
					c = face.darkened(0.32) # turned groove
				elif carved and (absi(x - 16) + absi(y - 16) in [6, 7] or d <= 2.5):
					c = face.darkened(0.38)
				img.set_pixel(x, y, c)
			elif inside.call(x, y, 19.0, 15.0):
				img.set_pixel(x, y, face.darkened(0.42 if x < 16 else 0.52))
	var out := img.duplicate() as Image
	for y in 36:
		for x in 32:
			if img.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var q := Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < 32 and q.y < 36 and img.get_pixelv(q).a > 0.0:
					out.set_pixel(x, y, Color("3a2412"))
					break
	out.save_png(OUT + name + ".png")
