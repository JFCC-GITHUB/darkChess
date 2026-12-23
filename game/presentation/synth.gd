extends RefCounted

## Makes every sound from code: short effects (a swing and a hit for each rank) and one looping tune.
## 16-bit mono 22050 Hz AudioStreamWAV buffers. No audio file is read or written.

const RATE := 22050
const EFFECT_NAMES: PackedStringArray = [
	"flip", "slide", "fight", "refuse", "undo", "resign", "win", "draw", "tick", "click",
	"fall",
	"swing_general", "hit_general", "swing_advisor", "hit_advisor", "swing_elephant", "hit_elephant",
	"swing_chariot", "hit_chariot", "swing_horse", "hit_horse", "swing_cannon", "hit_cannon",
	"swing_soldier", "hit_soldier",
]
const _EFFECT_PEAK := 0.9
const _MUSIC_PEAK := 0.5
const _MUSIC_SECONDS := 24.0
# C D E G A over two octaves: a calm pentatonic set.
const _SCALE: Array = [
	261.63, 293.66, 329.63, 392.0, 440.0,
	523.25, 587.33, 659.25, 784.0, 880.0,
]
# Half-second steps, 48 of them = 24 s. -1 is a rest.
const _MELODY: Array = [
	4, -1, 2, -1, 3, -1, 2, 1, 0, -1, 1, -1, 2, -1, -1, -1,
	5, -1, 6, -1, 7, -1, 6, 4, 5, -1, 3, -1, 4, -1, -1, -1,
	4, -1, 2, -1, 3, -1, 2, 1, 0, -1, 1, -1, 0, -1, -1, -1,
]
# One soft bass note every four seconds.
const _BASS: Array = [130.81, 110.0, 98.0, 110.0, 130.81, 98.0]


static func effect(name: String) -> AudioStreamWAV:
	var buf: PackedFloat32Array
	match name:
		"tick":
			buf = _empty(0.05)
			_tone(buf, 0.0, 0.05, 1800.0, 0.5, 110.0)
		"click":
			buf = _empty(0.09)
			_noise(buf, 0.0, 0.03, 0.3, 140.0)
			_tone(buf, 0.0, 0.09, 900.0, 0.5, 55.0)
		"flip":
			buf = _empty(0.15)
			_noise(buf, 0.0, 0.06, 0.5, 80.0)
			_tone(buf, 0.0, 0.15, 620.0, 0.5, 38.0)
		"slide":
			buf = _empty(0.14)
			_tone(buf, 0.0, 0.14, 330.0, 0.6, 32.0)
			_tone(buf, 0.0, 0.14, 165.0, 0.4, 28.0)
			_noise(buf, 0.0, 0.08, 0.15, 50.0)
		"fight":
			buf = _empty(1.0)
			_tone(buf, 0.0, 1.0, 110.0, 0.7, 6.0)
			_noise(buf, 0.0, 0.1, 0.5, 40.0)
			for hit in [0.15, 0.35, 0.55]:
				_tone(buf, hit, 0.25, 660.0, 0.35, 14.0)
				_tone(buf, hit, 0.25, 990.0, 0.25, 16.0)
				_noise(buf, hit, 0.05, 0.3, 90.0)
			_tone(buf, 0.75, 0.25, 98.0, 0.6, 8.0)
		"swing_general": # a rising charge with two horns
			buf = _empty(0.7)
			_glide(buf, 0.0, 0.65, 110.0, 880.0, 0.35, 1.2)
			_tone(buf, 0.0, 0.7, 196.0, 0.3, 2.5)
			_tone(buf, 0.05, 0.65, 293.66, 0.25, 2.5)
			_noise(buf, 0.45, 0.22, 0.25, 9.0)
		"hit_general": # a great gong over a boom
			buf = _empty(1.0)
			_noise(buf, 0.0, 0.1, 0.8, 35.0)
			_tone(buf, 0.0, 1.0, 65.0, 0.9, 4.0)
			_tone(buf, 0.0, 1.0, 196.0, 0.4, 3.5)
			_tone(buf, 0.0, 0.9, 293.0, 0.3, 4.5)
			_tone(buf, 0.0, 0.6, 1175.0, 0.2, 6.0)
		"swing_advisor": # three chimes on a breath of wind
			buf = _empty(0.5)
			_glide(buf, 0.0, 0.45, 500.0, 1100.0, 0.12, 3.0)
			_noise(buf, 0.0, 0.3, 0.08, 6.0)
			for i in 3:
				_tone(buf, i * 0.09, 0.3, [880.0, 1175.0, 1568.0][i], 0.35, 9.0)
		"hit_advisor": # a climbing shimmer
			buf = _empty(0.55)
			for i in 8:
				_tone(buf, i * 0.035, 0.22, _SCALE[2 + i] * 2.0, 0.3, 12.0)
			_noise(buf, 0.0, 0.4, 0.2, 7.0)
		"swing_elephant": # a trumpet call
			buf = _empty(0.55)
			for voice: Array in [[1.0, 0.45], [2.0, 0.25], [3.0, 0.14]]:
				_glide(buf, 0.0, 0.22, 220.0 * voice[0], 520.0 * voice[0], voice[1], 1.0)
				_glide(buf, 0.22, 0.3, 520.0 * voice[0], 330.0 * voice[0], voice[1], 3.0)
		"hit_elephant": # two deep thuds and a rumble
			buf = _empty(0.7)
			_tone(buf, 0.0, 0.6, 48.0, 1.0, 6.0)
			_tone(buf, 0.0, 0.4, 72.0, 0.6, 9.0)
			_noise(buf, 0.0, 0.12, 0.7, 25.0)
			_tone(buf, 0.14, 0.5, 40.0, 0.8, 8.0)
			_noise(buf, 0.14, 0.4, 0.22, 8.0)
		"swing_chariot": # wheels clattering faster and louder
			buf = _empty(0.45)
			for i in 9:
				var at := 0.45 * (1.0 - pow(1.0 - i / 9.0, 1.6))
				_noise(buf, at, 0.025, 0.2 + i * 0.05, 120.0)
				_tone(buf, at, 0.05, 140.0 + i * 12.0, 0.3 + i * 0.03, 60.0)
		"hit_chariot": # a splintering crush
			buf = _empty(0.4)
			_noise(buf, 0.0, 0.25, 0.8, 14.0)
			_tone(buf, 0.0, 0.3, 110.0, 0.6, 12.0)
			_glide(buf, 0.0, 0.25, 600.0, 150.0, 0.3, 9.0)
			_noise(buf, 0.09, 0.06, 0.6, 60.0)
		"swing_horse": # hooves, then a whinny
			buf = _empty(0.55)
			for at: float in [0.0, 0.07, 0.18, 0.25]:
				_noise(buf, at, 0.02, 0.4, 150.0)
				_tone(buf, at, 0.07, 260.0, 0.6, 45.0)
			for i in 6:
				_glide(buf, 0.28 + i * 0.04, 0.04, 1150.0 - i * 110.0, 800.0 - i * 90.0, 0.3, 3.0)
		"hit_horse": # a double stamp and a blade
			buf = _empty(0.4)
			_noise(buf, 0.0, 0.05, 0.7, 60.0)
			_tone(buf, 0.0, 0.2, 180.0, 0.7, 20.0)
			_tone(buf, 0.08, 0.2, 140.0, 0.7, 20.0)
			_glide(buf, 0.0, 0.22, 2400.0, 500.0, 0.3, 13.0)
		"swing_cannon": # the arm lets go, the stone whistles over
			buf = _empty(0.65)
			_glide(buf, 0.0, 0.15, 90.0, 200.0, 0.6, 8.0)
			_noise(buf, 0.0, 0.05, 0.4, 50.0)
			_glide(buf, 0.12, 0.5, 1500.0, 550.0, 0.22, 1.5)
		"hit_cannon": # an explosion
			buf = _empty(0.8)
			_noise(buf, 0.0, 0.55, 0.9, 7.0)
			_tone(buf, 0.0, 0.7, 55.0, 0.9, 5.0)
			_glide(buf, 0.0, 0.4, 200.0, 40.0, 0.6, 7.0)
			_noise(buf, 0.2, 0.4, 0.25, 7.0)
		"swing_soldier": # one quick thrust
			buf = _empty(0.1)
			_noise(buf, 0.0, 0.06, 0.3, 45.0)
			_glide(buf, 0.0, 0.08, 700.0, 1900.0, 0.4, 20.0)
		"hit_soldier": # steel home
			buf = _empty(0.22)
			_noise(buf, 0.0, 0.03, 0.5, 120.0)
			_tone(buf, 0.0, 0.2, 1500.0, 0.35, 25.0)
			_tone(buf, 0.0, 0.2, 2100.0, 0.25, 28.0)
			_tone(buf, 0.0, 0.15, 160.0, 0.5, 22.0)
		"fall":
			buf = _empty(0.6)
			_glide(buf, 0.0, 0.2, 220.0, 70.0, 0.4, 10.0)
			_tone(buf, 0.18, 0.4, 60.0, 0.8, 12.0)
			_noise(buf, 0.18, 0.08, 0.5, 40.0)
			_noise(buf, 0.3, 0.1, 0.2, 30.0)
		"refuse":
			buf = _empty(0.2)
			_tone(buf, 0.0, 0.09, 220.0, 0.5, 20.0)
			_tone(buf, 0.09, 0.11, 165.0, 0.5, 18.0)
		"undo":
			buf = _empty(0.18)
			_glide(buf, 0.0, 0.17, 600.0, 300.0, 0.5, 14.0)
		"resign":
			buf = _empty(0.4)
			_glide(buf, 0.0, 0.38, 400.0, 120.0, 0.6, 6.0)
		"win":
			buf = _empty(0.8)
			var notes: Array = [523.25, 587.33, 659.25, 784.0, 1046.5]
			for i in notes.size():
				_tone(buf, i * 0.1, 0.8 - i * 0.1, notes[i], 0.4, 6.0)
		"draw":
			buf = _empty(0.5)
			_tone(buf, 0.0, 0.3, 392.0, 0.45, 8.0)
			_tone(buf, 0.2, 0.3, 392.0, 0.45, 8.0)
		_:
			return null
	_normalize(buf, _EFFECT_PEAK)
	return _wav(buf, false)


static func music() -> AudioStreamWAV:
	var buf := _empty(_MUSIC_SECONDS)
	for step in _MELODY.size():
		var degree: int = _MELODY[step]
		if degree < 0:
			continue
		var f: float = _SCALE[degree]
		_tone(buf, step * 0.5, 1.6, f, 0.35, 2.4, true)
		_tone(buf, step * 0.5, 1.0, f * 2.0, 0.1, 4.0, true)
	for i in _BASS.size():
		_tone(buf, i * 4.0, 4.0, _BASS[i], 0.3, 0.6, true)
	_normalize(buf, _MUSIC_PEAK)
	return _wav(buf, true)


static func _empty(seconds: float) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(int(seconds * RATE))
	return buf


## Add a decaying sine. With `wrap`, samples past the end wrap to the start so a loop has no seam.
static func _tone(buf: PackedFloat32Array, start: float, dur: float, freq: float, amp: float, decay: float, wrap: bool = false) -> void:
	var n := buf.size()
	var first := int(start * RATE)
	var count := int(dur * RATE)
	for i in count:
		var t := float(i) / RATE
		var env := amp * exp(-t * decay) * minf(1.0, t / 0.01)
		if env < 0.0005 and t > 0.05:
			break
		var at := first + i
		if at >= n:
			if not wrap:
				break
			at %= n
		buf[at] += sin(TAU * freq * t) * env


static func _glide(buf: PackedFloat32Array, start: float, dur: float, from_hz: float, to_hz: float, amp: float, decay: float) -> void:
	var n := buf.size()
	var first := int(start * RATE)
	var count := int(dur * RATE)
	var phase := 0.0
	for i in count:
		var t := float(i) / RATE
		var freq := lerpf(from_hz, to_hz, float(i) / maxf(1.0, count))
		phase += TAU * freq / RATE
		var at := first + i
		if at >= n:
			break
		buf[at] += sin(phase) * amp * exp(-t * decay) * minf(1.0, t / 0.004)


static func _noise(buf: PackedFloat32Array, start: float, dur: float, amp: float, decay: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261119
	var n := buf.size()
	var first := int(start * RATE)
	for i in int(dur * RATE):
		var at := first + i
		if at >= n:
			break
		var t := float(i) / RATE
		buf[at] += rng.randf_range(-1.0, 1.0) * amp * exp(-t * decay)


static func _normalize(buf: PackedFloat32Array, peak: float) -> void:
	var top := 0.0
	for v in buf:
		top = maxf(top, absf(v))
	if top <= 0.0:
		return
	var scale := peak / top
	for i in buf.size():
		buf[i] *= scale


static func _wav(buf: PackedFloat32Array, looping: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in buf.size():
		bytes.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	if looping:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = buf.size()
	return wav
