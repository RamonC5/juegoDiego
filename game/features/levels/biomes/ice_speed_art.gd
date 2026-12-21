extends Node2D
## Cosmetic world-04 feedback, emitted at actual foot contact. No collision or input state.

const LIMIT := 34
const GLASS_SPEED := 158.0
const GLASS_FAST := 515.0

class Grain:
	var at := Vector2.ZERO
	var drift := Vector2.ZERO
	var age := 0.0
	var lifetime := 0.0
	var powder := false
	var width := 1.0

var stage: ForestStage
var piste: Node2D
var _grains: Array[Grain] = []
var _wake := PackedVector2Array()
var _cadence := 0.0
var _serial := 0
var _prev_speed := 0.0
var _was_snow := false
var _strength := 0.0
var _settings: ControlSettings
var _compact_wake := Vector2.ZERO
var _compact_direction := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = 24
	z_index = 1
	var session := stage.get_parent()
	if session != null:
		_settings = session.get("settings") as ControlSettings
	stage.biome_respawned.connect(_reset)


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero):
		return
	if hero.dead or hero.celebrating:
		if not _grains.is_empty() or not _wake.is_empty() or not is_zero_approx(_compact_direction):
			_reset(Vector2.ZERO)
		return

	var reduced := _settings != null and _settings.menu_reduced_motion
	var speed := absf(hero.velocity.x)
	var direction := signf(hero.velocity.x)
	var contact := hero.is_on_floor()
	var snow: bool = contact and piste.snow_at(hero.position)
	_strength = smoothstep(GLASS_SPEED, GLASS_FAST, speed) if contact and piste.sliding else 0.0
	var had_compact := not is_zero_approx(_compact_direction)
	_compact_direction = direction if reduced and _strength > 0.21 else 0.0
	if reduced:
		# La regla de impulso no desaparece. Una marca breve queda pegada
		# al pie sin partículas, historia de movimiento ni destellos.
		_compact_wake = to_local(hero.global_position) + Vector2(0, -3.0)
		if had_compact or not is_zero_approx(_compact_direction) or not _grains.is_empty() or not _wake.is_empty():
			_wake.clear()
			_grains.clear()
			queue_redraw()
		_cadence = 0.0
		_prev_speed = speed
		_was_snow = snow
		return
	if had_compact:
		queue_redraw()
	var had_wake := _wake.size() > 1
	# Keep a short record of the real contact path to avoid painting a flat
	# stripe across open air or clipping through an upturned ice face.
	if _strength > 0.21:
		var foot := to_local(hero.global_position) + Vector2(0, -2.8)
		if not _wake.is_empty() and (absf(foot.x - _wake[-1].x) > 24.0 or (foot.x - _wake[-1].x) * direction < -1.0):
			_wake.clear()
		_wake.append(foot)
		if _wake.size() > 8:
			_wake.remove_at(0)
	else:
		_wake.clear()
	if snow and not _was_snow and maxf(speed, _prev_speed) > 168.0:
		# A broad matte puff means that the snow, not a directional input, slows Diego.
		for index in 8:
			_emit(to_local(hero.global_position), signf(hero.velocity.x) if direction != 0.0 else 1.0, 0.75, true)
	if _strength > 0.02 or (snow and speed > 87.0):
		_cadence += delta * (lerpf(11.0, 42.0, _strength) if not snow else 19.0)
		while _cadence >= 1.0:
			_emit(to_local(hero.global_position), direction, _strength, snow)
			_cadence -= 1.0
	else:
		_cadence = 0.0

	var was_visible := not _grains.is_empty()
	for i in range(_grains.size() - 1, -1, -1):
		var grain := _grains[i]
		grain.age += delta
		if grain.age >= grain.lifetime:
			_grains.remove_at(i)
			continue
		grain.at += grain.drift * delta
		grain.drift.y += (65.0 if grain.powder else 235.0) * delta
	if was_visible or had_wake or _wake.size() > 1:
		queue_redraw()
	_prev_speed = speed
	_was_snow = snow


func _emit(feet: Vector2, direction: float, power: float, powder: bool) -> void:
	if _grains.size() >= LIMIT:
		_grains.pop_front()
	var grain := Grain.new()
	_serial += 1
	var spread := 0.5 + 0.5 * sin(float(_serial) * 2.399963)
	grain.at = feet + Vector2(-direction * lerpf(3.0, 15.0, spread), -2.0 - spread * 4.0)
	grain.powder = powder
	if powder:
		grain.drift = Vector2(-direction * lerpf(30.0, 110.0, spread), lerpf(-61.0, -19.0, spread))
		grain.lifetime = lerpf(0.31, 0.49, spread)
		grain.width = lerpf(3.0, 8.0, spread)
	else:
		grain.drift = Vector2(-direction * lerpf(36.0, 158.0, power), lerpf(-46.0, -18.0, spread))
		grain.lifetime = lerpf(0.17, 0.33, power)
		grain.width = lerpf(3.0, 19.0, power) * lerpf(0.70, 1.22, spread)
	_grains.append(grain)


func _reset(_at: Vector2) -> void:
	_grains.clear()
	_wake.clear()
	_cadence = 0.0
	_prev_speed = 0.0
	_was_snow = false
	_strength = 0.0
	_compact_direction = 0.0
	queue_redraw()


func _draw() -> void:
	if not is_zero_approx(_compact_direction):
		# Breve y de alto contraste incluso a 640 × 360.
		var tail := _compact_wake - Vector2(_compact_direction * lerpf(19.0, 32.0, _strength), 0.0)
		draw_line(tail, _compact_wake, Color("293e59"), 6.6, true)
		draw_line(tail + Vector2(2.5 * _compact_direction, -1.0), _compact_wake + Vector2(0, -1.0),
			Color("e0f7ff"), 3.8, true)
	for i in range(1, _wake.size()):
		var weight := float(i) / float(_wake.size() - 1)
		var amount := weight * _strength
		var thick := 4.8 + amount * 4.7
		draw_line(_wake[i - 1], _wake[i], Color(0.10, 0.26, 0.42, amount * 0.96), thick, true)
		draw_line(_wake[i - 1] + Vector2(0, -1.5), _wake[i] + Vector2(0, -1.5),
			Color(0.87, 0.98, 1.0, minf(amount * 1.27, 0.95)), thick * 0.51, true)
		if amount > 0.34 and i < _wake.size() - 1:
			draw_line(_wake[i - 1] + Vector2(0, -9.0), _wake[i] + Vector2(0, -7.0),
				Color(0.89, 0.98, 1.0, amount * 0.68), 2.0, true)
	for grain in _grains:
		var t := grain.age / grain.lifetime
		if grain.powder:
			var radius := grain.width * lerpf(0.72, 1.48, t)
			var alpha := (1.0 - t) * 0.62
			draw_circle(grain.at + Vector2(1.0, 2.0), radius, Color(0.37, 0.55, 0.68, alpha * 0.42), true, -1.0, true)
			draw_circle(grain.at, radius, Color(1.0, 0.98, 0.89, alpha), true, -1.0, true)
		else:
			var tail := Vector2(signf(grain.drift.x) * grain.width * (1.0 + t), 2.0)
			var alpha := (1.0 - t) * 0.9
			draw_line(grain.at, grain.at + tail, Color(0.16, 0.47, 0.66, alpha * 0.74), 3.2, true)
			draw_line(grain.at - Vector2(0, 0.9), grain.at + tail, Color(0.84, 0.99, 1.0, alpha), 1.5, true)
