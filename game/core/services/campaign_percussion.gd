extends RefCounted
## Contrapunto sólo en guardianes y fuga. Ocho colores de percusión
## originales y silencios para conservar los avisos por encima de la música.

const RATE := 16000
const BPM := [160, 146, 160, 152, 156, 144, 156, 164]
const FREQ := [145.0, 112.0, 172.0, 193.0, 215.0, 121.0, 168.0, 98.0]
const HITS := [
	[0.0, 1.5, 2.75], [0.0, 1.75, 3.0], [0.0, 1.0, 2.5], [0.0, 2.0, 2.5, 3.5],
	[0.0, 1.25, 2.0, 3.25], [0.0, 1.67, 2.67], [0.0, 0.75, 2.0, 3.5], [0.0, 1.0, 2.5, 3.25],
]
static var _cache: Dictionary = {}


static func layer_for(world: int) -> AudioStreamWAV:
	if world < 1 or world > BPM.size():
		return null
	if _cache.has(world):
		return _cache[world]
	var i := world - 1
	var beat := 60.0 / float(BPM[i])
	var beats := 3.5 if world == 3 else 4.0
	var frames := roundi(beat * beats * RATE)
	var recording := PackedByteArray()
	recording.resize(frames * 2)
	for hit_index in HITS[i].size():
		var start := roundi(HITS[i][hit_index] * beat * RATE)
		var chord: float = FREQ[i] * (1.0 if hit_index == 0 else (1.14 if hit_index % 2 == 0 else 0.81))
		var tail := minf(beat * 0.38, 0.17)
		for j in mini(roundi(tail * RATE), frames - start):
			var t := j / float(RATE)
			var env := smoothstep(0.0, 0.005, t) * (1.0 - smoothstep(tail * 0.17, tail, t))
			var wave := sin(TAU * chord * (t + 0.018 * (1.0 - exp(-t * 29))))
			var rim := sin(TAU * chord * (2.53 + 0.09 * i) * t) * exp(-t * (46.0 - i))
			var gain := 0.44 if hit_index == 0 else 0.26
			recording.encode_s16((start + j) * 2, int((wave * 0.76 + rim * 0.24) * env * gain * 32767))
	var layer := AudioStreamWAV.new()
	layer.format = AudioStreamWAV.FORMAT_16_BITS
	layer.mix_rate = RATE
	layer.data = recording
	layer.loop_mode = AudioStreamWAV.LOOP_FORWARD
	layer.loop_end = frames
	_cache[world] = layer
	return layer
