class_name BossRhythm
extends RefCounted
## Una cadena termina antes de abrir la defensa: nunca se solapan amenazas.

const HEALTH := {
	"nudor": 6,
	"corazan": 6,
	"escaral": 6,
	"ventisquin": 7,
	"amatista": 7,
	"manglon": 7,
	"alisol": 8,
	"calderon": 9,
}

var _chain: Array[String] = []
var _step := 0
var _opening_hits := 0
var _seen_launches: Dictionary = {}


static func phase_for(id: String, health: int, maximum: int) -> int:
	if id == "calderon":
		# Cada tercio tiene sus propios ataques, incluso con tiros dobles.
		if health * 3 > maximum * 2:
			return 1
		return 2 if health * 3 > maximum else 3
	return 1 if health * 2 > maximum else 2


func reset() -> void:
	_chain.clear()
	_step = 0
	_opening_hits = 0
	_seen_launches.clear()


func start(id: String, patterns: Array, cycle: int, phase: int) -> String:
	_step = 0
	var first := str(patterns[cycle % patterns.size()])
	var second := str(patterns[(cycle + 1) % patterns.size()])
	_chain.assign([first, second])
	match id:
		"nudor":
			# Enseña el salto primero. La última raíz siempre se atasca y abre la bellota.
			_chain.assign(["sweep", "slam"])
			if phase == 2 and cycle % 2 == 0:
				_chain.assign(["slam", "sweep", "slam"])
		"corazan":
			if phase == 2 and cycle % 2 == 1:
				_chain.assign(["wave", "claw", "wave"])
		"escaral", "manglon":
			if phase == 2 and cycle % 2 == 0:
				_chain.assign(["strike", "wave", "strike"])
		"ventisquin":
			if phase == 2 and cycle % 2 == 1:
				_chain.assign(["wave", "charge", "wave"])
		"amatista":
			if phase == 2 and cycle % 2 == 1:
				_chain.assign(["pillars", "dive", "pillars"])
		"alisol":
			if phase == 2 and cycle % 2 == 0:
				_chain.assign(["dive", "wave", "dive"])
		"calderon":
			if phase == 2:
				# Brasa y pisotón alternan el orden. La segunda brasa requiere volver a saltar.
				_chain.assign([first, second, first])
			elif phase == 3:
				_chain.assign(["strike", "pillars", "wave"] if cycle % 2 == 0
					else ["wave", "pillars", "strike"])
	return _chain[0]


func following() -> String:
	_step += 1
	return _chain[_step] if _step < _chain.size() else ""


func warning_index() -> int:
	return _step


func begin_opening() -> void:
	_opening_hits = 0


func accept_throw(object: ThrowableObject, limit: int) -> bool:
	if _opening_hits >= limit:
		return false
	var launch_id := "%d:%d" % [object.get_instance_id(), object.launch_serial]
	if _seen_launches.has(launch_id):
		return false
	_seen_launches[launch_id] = true
	_opening_hits += 1
	return true


func opening_full(limit: int) -> bool:
	return _opening_hits >= limit
