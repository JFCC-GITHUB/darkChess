extends RefCounted

## Makes every sound from code: ten short effects and one looping tune.
## 16-bit mono 22050 Hz AudioStreamWAV buffers. No audio file is read or written.

const RATE := 22050
const EFFECT_NAMES: PackedStringArray = [
	"flip", "slide", "fight", "refuse", "undo", "resign", "win", "draw", "tick", "click",
	"swing", "hit", "fall",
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
		"swing":
			buf = _empty(0.3)
			_glide(buf, 0.0, 0.25, 300.0, 1400.0, 0.3, 9.0)
			_noise(buf, 0.0, 0.2, 0.35, 12.0)
		"hit":
			buf = _empty(0.45)
			_noise(buf, 0.0, 0.06, 0.8, 70.0)
			_tone(buf, 0.0, 0.4, 880.0, 0.35, 11.0)
			_tone(buf, 0.0, 0.4, 1320.0, 0.25, 13.0)
			_tone(buf, 0.0, 0.3, 90.0, 0.7, 14.0)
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
