extends BiomeEnemy
## Variantes locales que conservan las cinco especies y sus sprites.
## La misma ficha de Brincamar distingue una balsa abierta de una emboscada
## en profundidad; nunca salta desde una cueva sellada hacia el aire.

var water: CoralWater
var deep_ambush: bool
var swimming_ray: bool
var _lane_start: Vector2
var _lane_end: Vector2
var _bank_pitch: float


func _ready() -> void:
	var scene := get_parent() as Node2D
	var body_height := float(design.height)
	var center := global_position - Vector2(0, body_height * 0.55)
	for volume: CoralWater in scene.get("dive_waters"):
		if volume.covers_x(center.x) and center.y >= volume.surface_y() + 6.0 and center.y < volume.floor_y():
			if water == null or volume.surface_y() > water.surface_y():
				water = volume
	if is_instance_valid(water):
		deep_ambush = kind == "brincamar" and (water.sealed or global_position.y - water.surface_y() > 137.0)
		swimming_ray = kind == "rayaleta"
		design = design.duplicate()
		if deep_ambush:
			design["windup"] = 0.84
			design["reach"] = 178.0
			design["recovery"] = 2.15
			design["warning"] = "Una columna de burbujas anuncia el ascenso desde el fondo."
			design["counter"] = "Nada hacia un lado y cruza al regresar al fondo."
		elif swimming_ray:
			design["habitat"] = "water"
			design["attack"] = "torpedo"
			design["windup"] = 0.86
			design["reach"] = 196.0
			design["speed"] = 122.0
			design["warning"] = "La raya inclina las aletas y marca su diagonal con una estela."
			design["counter"] = "Cambia de profundidad para apartarte de la estela."
		elif kind == "pinzamarea":
			design["counter"] = "Nada por encima de la pinza abierta o da marcha atrás."
		elif kind == "erifaro":
			design["counter"] = "Rodea el erizo por arriba y espera a que vuelva a esconder las púas."
		if not is_flyer():
			# Seguir agarrado a la misma repisa, sin caminar fuera de su agua.
			var margin := ground_edge_margin()
			var lane := Vector2(water.global_position.x + margin, water.global_position.x + water.width - margin)
			movement_bounds = Vector2(maxf(movement_bounds.x, lane.x), minf(movement_bounds.y, lane.y))
			patrol = Vector2(maxf(patrol.x, lane.x), minf(patrol.y, lane.y))
	super._ready()


func flight_position(seconds: float) -> Vector2:
	if not swimming_ray:
		return super.flight_position(seconds)
	# La raya nada de banco a banco con una onda vertical más amplia que
	# el antiguo planeo seco. Se mantiene en su carril y el ataque fija su rumbo.
	var half := clampf((patrol.y - patrol.x) * 0.5, 0.0, 136.0)
	var phase := seconds * 1.24 + float(spawn_index % 8) * 0.43
	return _home + Vector2(sin(phase) * half * 0.88,
		sin(phase * 0.78) * 23.0 + cos(phase * 0.42) * 10.0)


func _entrance_depth_matches() -> bool:
	# Los peces de las balsas también pueden avisar al pasar por arriba.
	# La fauna de arrecife solo sale si Diego está dentro del mismo volumen.
	return super._entrance_depth_matches() and (not _needs_same_water() or player.swim_water == water)


func _needs_same_water() -> bool:
	return is_instance_valid(water) and (kind != "brincamar" or deep_ambush)


func _inside_sanctuary(at: Vector2) -> bool:
	var coast := get_parent() as CoralStage
	return super._inside_sanctuary(at) or (coast != null and coast.sheltered(at - Vector2(0, 49)))


func _eligible() -> bool:
	if not is_instance_valid(player) or player.dead or player.celebrating 			or _inside_sanctuary(player.global_position):
		return false
	if _needs_same_water() and player.swim_water != water:
		return false
	if deep_ambush:
		var difference := _player_center() - _source()
		return absf(difference.x) < 98.0 and difference.y < -34.0 and difference.y > -184.0 			and _clear(_source(), _player_center())
	if swimming_ray:
		var difference := _player_center() - _source()
		return absf(difference.x) >= 50.0 and difference.length() <= float(design.reach) 			and absf(difference.y) < 132.0 and _clear(_source(), _player_center())
	return super._eligible()


func _hit_point(from: Vector2, to: Vector2, radius: float, source: Vector2) -> bool:
	if _needs_same_water() and (not is_instance_valid(player) or player.swim_water != water):
		return false
	return super._hit_point(from, to, radius, source)


func _begin_tell() -> void:
	super._begin_tell()
	if not deep_ambush and not swimming_ray:
		return
	_lane_start = _source()
	var aim := aimed_at - _lane_start
	if deep_ambush:
		aim = Vector2(clampf(aim.x, -42.0, 42.0), -clampf(-aim.y + 21.0, 65.0, 186.0))
	else:
		aim = aim.limit_length(float(design.reach))
	# Los avisos y el ataque comparten el carril fijado en el primer cuadro.
	# Ni las paredes del arrecife ni el borde del volumen se atraviesan.
	var source_offset := _lane_start - global_position
	var destination := _water_position(_lane_start + aim - source_offset) + source_offset
	_lane_end = _clip(_lane_start, destination)


func _body_strike(attack: String, u: float, delta: float) -> void:
	if not deep_ambush and not swimming_ray:
		super._body_strike(attack, u, delta)
		return
	var before := _source()
	var fraction := sin(u * PI) if deep_ambush else smoothstep(0.0, 1.0, u)
	var target := (get_parent() as Node2D).to_local(takeoff + (_lane_end - _lane_start) * fraction)
	_travel_air(target, 620.0, delta)
	if not _struck:
		_struck = _hit_point(before, _source(), maxf(24.0, _half_width + 9.0), _source())


func _water_position(at: Vector2) -> Vector2:
	var left := water.global_position.x + _half_width + 9.0
	var right := water.global_position.x + water.width - _half_width - 9.0
	var top := water.surface_y() + _height + 7.0
	var bottom := water.floor_y() - 8.0
	return Vector2(clampf(at.x, left, maxf(left, right)), clampf(at.y, top, maxf(top, bottom)))


func _travel_air(goal: Vector2, speed: float, delta: float) -> void:
	if not deep_ambush and not swimming_ray:
		super._travel_air(goal, speed, delta)
		return
	var parent := get_parent() as Node2D
	super._travel_air(parent.to_local(_water_position(parent.to_global(goal))), speed, delta)


func _follow_between_attacks() -> bool:
	return false if swimming_ray else super._follow_between_attacks()


func _animate(delta: float) -> void:
	super._animate(delta)
	if not swimming_ray and not deep_ambush:
		return
	# El giro afecta solo a las aletas y al dibujo; la caja no cambia.
	var motion := velocity
	if action == Action.TELL:
		motion = _lane_end - _lane_start
	var face := _turn if action in [Action.TELL, Action.STRIKE] else _direction
	var max_pitch := 0.94 if deep_ambush else 0.53
	var pitch := clampf(atan2(motion.y, maxf(22.0, absf(motion.x))), -max_pitch, max_pitch) * face
	if motion.length_squared() < 36.0:
		pitch = 0.0
	_bank_pitch = lerpf(_bank_pitch, pitch, 1.0 - exp(-delta * 9.0))
	_visual.rotation = _bank_pitch


func _draw_warning(attack: String, progress: float) -> void:
	if deep_ambush or swimming_ray:
		var start := to_local(_lane_start)
		var end := to_local(_lane_end)
		var outline := Color(0.06, 0.13, 0.18, 0.9)
		var light: Color = design.color
		if deep_ambush:
			# Atravesar esta columna de burbujas es peligroso solo tras el aviso.
			draw_dashed_line(start, end, outline, 6.0, 13.0, true, true)
			draw_dashed_line(start, end, light, 2.5, 13.0, true, true)
			for index in 5:
				var phase := fposmod(progress + float(index) * 0.18, 1.0)
				var bubble := start.lerp(end, phase) + Vector2(sin(phase * TAU + index) * 9.0, 0.0)
				draw_arc(bubble, 4.0 + phase * 3.0, 0, TAU, 12, light, 2.1, true)
		else:
			draw_dashed_line(start, end, outline, 7.0, 15.0, true, true)
			draw_dashed_line(start, end, light, 3.0, 15.0, true, true)
			var direction := start.direction_to(end)
			var normal := direction.orthogonal()
			for index in 3:
				var tip := start.lerp(end, minf(0.91, 0.28 + index * 0.24 + progress * 0.07))
				draw_polyline(PackedVector2Array([tip - direction * 11.0 + normal * 7.0,
					tip, tip - direction * 11.0 - normal * 7.0]), light, 2.6, true)
		return
	if is_instance_valid(water) and attack in ["ink", "spikes"]:
		var center := to_local(_source())
		var reach := float(design.reach)
		var color: Color = design.color
		if attack == "ink":
			draw_circle(center, reach * (0.32 + progress * 0.23), Color(0.17, 0.06, 0.27, 0.46))
			draw_dashed_line(center - Vector2(18, 0), center + Vector2(18, 0), color, 3, 5, true, true)
			draw_arc(center, reach, 0.0, TAU, 40, Color(color, 0.76), 2.5, true)
		else:
			for index in 8:
				var radial := Vector2.RIGHT.rotated(index * TAU / 8.0)
				draw_line(center + radial * (reach - 13.0), center + radial * reach, color, 3.0, true)
			draw_arc(center, reach, 0.0, TAU, 32, Color(color, 0.63), 2.0, true)
		return
	super._draw_warning(attack, progress)
