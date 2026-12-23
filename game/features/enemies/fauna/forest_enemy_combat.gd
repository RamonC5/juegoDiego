extends RefCounted
## Planificación exclusiva del Bosque. Los planes se calculan con observaciones
## del cuerpo, no con los mandos. Sólo se compromete al comenzar la acción física.
const FALLBACK_REACH := {"lenguin": 143.0, "bananeco": 320.0, "velaluz": 230.0, "avellanin": 240.0, "trompiz": 235.0}
const TONGUE_CONE := PI / 12.0


static func attack_reach(enemy) -> float:
	return float(enemy.design.get("attack_reach", FALLBACK_REACH.get(enemy.kind, enemy.design.reach)))


static func vision_range(enemy) -> float:
	return float(enemy.design.get("vision_range", attack_reach(enemy) * 1.30 + 18.0))


static func engage_range(enemy) -> float:
	return float(enemy.design.get("engage_range", attack_reach(enemy) * 1.15))


static func reaction_margin(enemy) -> float:
	return float(enemy.design.get("fixed_warning", 0.42))


static func _new_plan(kind: StringName, target: Vector2, origin: Vector2, end: Vector2, duration: float,
		path: PackedVector2Array, face: float) -> Dictionary:
	return {"kind": kind, "target": target, "origin": origin, "end": end, "duration": duration,
		"path": path, "facing": face, "velocity": Vector2.ZERO, "gravity": 0.0}


static func create(enemy, observed: Vector2, observed_velocity: Vector2, face: float) -> Dictionary:
	# Posición observada hasta el compromiso. La primera aventura no
	# anticipa desplazamiento; después, admitir sólo corrección pequeña
	# por la velocidad observada, nunca una intercepción resolviendo dónde
	# acabará Diego. Los escalones físicos de potencia no buscan precisión.
	var lead := clampf(float(enemy.design.get("target_lead_seconds", 0.0)), 0.0, 0.20)
	var target := observed + (observed_velocity * lead).limit_length(45.0)
	var reach := attack_reach(enemy)
	if not enemy._forest_target_allowed(target + Vector2(0, enemy._forest_seen_foot_offset)):
		return {}
	match enemy.kind:
		"lenguin":
			return _tongue(enemy, target, face, reach)
		"bananeco":
			return _banana(enemy, target, face, reach)
		"avellanin":
			return _nut(enemy, target, face, reach)
		"velaluz":
			return _dive(enemy, target, face, reach)
		"trompiz":
			return _charge(enemy, target, face, reach)
	return {}


static func _tongue(enemy, target: Vector2, face: float, reach: float) -> Dictionary:
	var origin: Vector2 = enemy._forest_mouth_for(face)
	var aim := target - origin
	# La boca llega al cuerpo en el mismo suelo sin convertir la lengua en
	# una defensa antiaérea. Buscar otra posición si Diego ganó mucha altura.
	if absf(aim.x) > reach + 9.0 or aim.y < -64.0 or aim.y > 44.0:
		return {}
	if aim.x * face < -18.0:
		return {}
	var angle := clampf(atan2(aim.y, maxf(18.0, absf(aim.x))), -TONGUE_CONE, TONGUE_CONE)
	var ray := Vector2(face * cos(angle), sin(angle))
	var distance := clampf(maxf(52.0, aim.dot(ray) + 15.0), 52.0, reach)
	var tip: Vector2 = enemy._clip(origin, origin + ray * distance)
	var path: PackedVector2Array = enemy._forest_tongue_curve(origin, tip)
	if path.size() < 2 or path[0].distance_to(path[-1]) < minf(32.0, absf(aim.x)):
		return {}
	if path[-1].distance_to(origin) + 20.0 < maxf(0.0, aim.dot(ray)):
		return {}
	return _new_plan(&"tongue", target, origin, path[-1], 0.52, path, face)


static func _ballistic_path(enemy, origin: Vector2, initial: Vector2, gravity: float, seconds: float) -> PackedVector2Array:
	var path := PackedVector2Array([origin])
	# Rayos cortos a lo largo de la parábola; el proyectil no puede saltar
	# una rama fina entre dos muestras físicas.
	var samples := clampi(ceili(seconds * maxf(absf(initial.x), absf(initial.y) + gravity * seconds) / 18.0), 12, 72)
	for i in range(1, samples + 1):
		var t := seconds * float(i) / float(samples)
		var point := origin + initial * t + Vector2(0, gravity * t * t * 0.5)
		var clipped: Vector2 = enemy._clip(path[-1], point)
		if not clipped.is_equal_approx(point):
			path.append(clipped)
			break
		path.append(point)
	return path


static func _banana(enemy, target: Vector2, face: float, reach: float) -> Dictionary:
	var origin: Vector2 = enemy._forest_launch_socket(face)
	var aim := target - origin
	if absf(aim.x) > reach + 12.0 or absf(aim.y) > 320.0 or aim.x * face < -14.0:
		return {}
	# Escalones de potencia, no intercepción exacta.
	var span := _power_distance(absf(aim.x), reach)
	var seconds := clampf(0.58 + span / 670.0, 0.64, 1.30)
	var gravity := 580.0
	var initial := Vector2(face * span / seconds, snappedf(aim.y / seconds - gravity * seconds * 0.5, 12.0))
	if absf(initial.y) > 520.0:
		return {}
	var path := _ballistic_path(enemy, origin, initial, gravity, seconds)
	if absf(path[-1].x - origin.x) < span * 0.82:
		return {}
	var plan := _new_plan(&"banana", target, origin, path[-1], 0.26, path, face)
	plan.merge({"velocity": initial, "gravity": gravity, "flight_time": seconds, "radius": 10.0, "reach": reach}, true)
	return plan


static func _nut(enemy, target: Vector2, face: float, reach: float) -> Dictionary:
	var origin: Vector2 = enemy._forest_launch_socket(face)
	var aim := target - origin
	if absf(aim.x) > reach + 14.0 or aim.x * face < -12.0 or absf(aim.y) > 138.0:
		return {}
	# El punto observado es el centro de Diego. El pie de su cápsula se
	# contrasta con el apoyo físico, no con una cota fija del escenario.
	var target_foot := target.y + float(enemy._forest_seen_foot_offset)
	var own_ground := float(enemy.global_position.y)
	var radius := 12.0
	if absf(target_foot - own_ground) <= 24.0:
		# Soltar la avellana por delante de la pata; aterriza y sigue
		# rodando únicamente por el mismo soporte.
		var dx := _power_distance(absf(aim.x) + 14.0, reach)
		var end_x := origin.x + face * dx
		var drop_x := origin.x + face * minf(29.0, dx * 0.52)
		var drop_floor: Dictionary = enemy._forest_floor_at(drop_x, own_ground, 20.0)
		if not drop_floor.is_empty():
			var landing: Vector2 = drop_floor.position - Vector2(0, radius + 1.0)
			landing.x = drop_x
			var seconds := 0.22
			var gravity := 550.0
			var initial := (landing - origin) / seconds - Vector2(0, gravity * seconds * 0.5)
			var path := _ballistic_path(enemy, origin, initial, gravity, seconds)
			if path[-1].distance_to(landing) < 3.0:
				var last := landing
				var span := absf(end_x - drop_x)
				var count := maxi(1, ceili(span / 14.0))
				for i in range(1, count + 1):
					var x := lerpf(drop_x, end_x, float(i) / float(count))
					var floor_hit: Dictionary = enemy._forest_floor_at(x, last.y + radius + 1.0, 12.0)
					if floor_hit.is_empty():
						break
					var next := Vector2(x, float(floor_hit.position.y) - radius - 1.0)
					if not enemy._clear(last, next):
						break
					last = next
					path.append(next)
				if absf(last.x - origin.x) >= maxf(14.0, dx * 0.82):
					var speed := clampf(192.0 + reach * 0.20, 220.0, 275.0)
					var roll := _new_plan(&"nut_roll", target, origin, last, 0.29, path, face)
					roll.merge({"velocity": initial, "gravity": gravity, "flight_time": seconds,
						"landing": landing, "roll_speed": speed, "radius": radius, "reach": reach}, true)
					return roll
		# La repisa termina: no lanzar una rodadura atravesando el vacío.
		return {}
	# Diego gana una cota moderada: arco corto y físicamente comprobable.
	if target_foot < own_ground - 120.0 or target_foot > own_ground + 50.0:
		return {}
	var span := _power_distance(absf(aim.x), reach)
	var seconds := clampf(0.40 + span / 540.0, 0.48, 1.04)
	var gravity := 550.0
	var initial := Vector2(face * span / seconds, snappedf(aim.y / seconds - gravity * seconds * 0.5, 12.0))
	var path := _ballistic_path(enemy, origin, initial, gravity, seconds)
	if absf(path[-1].x - origin.x) < span * 0.82:
		return {}
	var plan := _new_plan(&"nut_arc", target, origin, path[-1], 0.26, path, face)
	plan.merge({"velocity": initial, "gravity": gravity, "flight_time": seconds, "radius": radius, "reach": reach}, true)
	return plan


static func _dive(enemy, target: Vector2, face: float, reach: float) -> Dictionary:
	var origin: Vector2 = enemy._source()
	var aim := target - origin
	# Seleccionar cotas reales; no perseguir en un picado hacia arriba ni
	# girar al entrar por una rama. La caja se desplaza por el carril avisado.
	if aim.y < 8.0 or aim.y > reach + 30.0 or aim.length() > reach + 18.0:
		return {}
	var travel := float(enemy.design.get("attack_travel", reach))
	var angle := snappedf(atan2(aim.y, maxf(1.0, absf(aim.x))), deg_to_rad(5.0))
	var end := origin + Vector2(face * cos(angle), sin(angle)) * _power_distance(aim.length(), travel)
	var shift: Vector2 = enemy._forest_air_limit(end - origin, 12.0)
	end = origin + shift
	if shift.length() < 28.0 or shift.length() < minf(aim.length(), travel) * 0.80:
		return {}
	var speed := float(enemy.design.get("strike_speed", 450.0))
	var seconds := maxf(0.65, shift.length() / speed + speed / 2000.0 + 0.12)
	return _new_plan(&"dive", target, origin, end, seconds, PackedVector2Array([origin, end]), face)


static func _charge(enemy, target: Vector2, face: float, reach: float) -> Dictionary:
	var origin: Vector2 = enemy._source()
	var aim := target - origin
	if absf(aim.y) > 76.0 or absf(aim.x) > reach + float(enemy._half_width) or aim.x * face < -15.0:
		return {}
	var travel := float(enemy.design.get("attack_travel", reach))
	# Una carga cercana es corta; una larga ocupa un carril con salida.
	var distance := maxf(40.0, _power_distance(absf(aim.x) - float(enemy._half_width) * 0.3 + 15.0, travel))
	var actual: float = enemy._forest_ground_limit(face, distance)
	if actual < 24.0 or absf(aim.x) > actual + float(enemy._half_width) + 10.0:
		return {}
	var speed := float(enemy.design.get("strike_speed", 340.0))
	var seconds := maxf(0.56, actual / speed + speed / 1350.0 + 0.12)
	var end := origin + Vector2(face * actual, 0)
	return _new_plan(&"charge", target, origin, end, seconds, PackedVector2Array([origin, end]), face)


static func _power_distance(distance: float, reach: float) -> float:
	# Potencias discretas de brazo/impulso, no puntería matemática exacta.
	return clampf(ceilf(distance / maxf(reach * 0.10, 1.0)) * reach * 0.10,
		minf(20.0, reach), reach)
