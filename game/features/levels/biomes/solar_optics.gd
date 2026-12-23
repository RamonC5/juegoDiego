extends RefCounted
## Óptica de los puzles de Ruinas. Los rayos no son ataques; recorren
## segmentos medidos y el primer obstáculo del entorno los detiene.
## Ninguna orientación concede la victoria por su índice.

const RECEIVER_RADIUS := 13.0
const EPS := 0.001


static func normal_angle(source: Vector2, mirror: Vector2, target: Vector2) -> float:
	var incoming := (mirror - source).normalized()
	var outgoing := (target - mirror).normalized()
	var normal := outgoing - incoming
	return incoming.orthogonal().angle() if normal.length_squared() < EPS else normal.angle()


static func reflected(incoming: Vector2, normal_angle_radians: float) -> Vector2:
	var n := Vector2.from_angle(normal_angle_radians)
	return (incoming - 2.0 * incoming.dot(n) * n).normalized()


static func _ray_polygon(origin: Vector2, direction: Vector2, polygon: PackedVector2Array,
	reach: float) -> float:
	if polygon.size() < 3:
		return INF
	if Geometry2D.is_point_in_polygon(origin, polygon):
		return 0.0
	var distance := INF
	var end := origin + direction * reach
	for i in polygon.size():
		var contact: Variant = Geometry2D.segment_intersects_segment(origin, end, polygon[i], polygon[(i + 1) % polygon.size()])
		if contact is Vector2:
			distance = minf(distance, origin.distance_to(contact))
	return distance


static func _ray_circle(origin: Vector2, direction: Vector2, center: Vector2, radius: float) -> float:
	var offset := center - origin
	var along := direction.dot(offset)
	if along <= 0.0:
		return INF
	var side_sq := offset.length_squared() - along * along
	if side_sq > radius * radius:
		return INF
	return maxf(0.0, along - sqrt(maxf(0.0, radius * radius - side_sq)))


static func trace(owner: Node2D, origin: Vector2, direction: Vector2,
	targets: PackedVector2Array, blockers: Array[PackedVector2Array], reach := 670.0,
	radius := RECEIVER_RADIUS, light_bounds := Rect2()) -> Dictionary:
	# La lista de receptores es óptica (no cuerpos de jugador). La arena
	# ocupa el polígono exacto de la pila, y las piedras se consultan
	# en el mismo servidor de física que Diego, capa de entorno 1.
	var ray := direction.normalized()
	if light_bounds.has_area() and light_bounds.grow(0.01).has_point(origin):
		# Las motas iluminadas se limitan al volumen de esta cámara; un
		# rayo errado que salga de ella se disipa, no inventa una pared.
		for axis in 2:
			if absf(ray[axis]) > EPS:
				var edge := light_bounds.end[axis] if ray[axis] > 0.0 else light_bounds.position[axis]
				reach = minf(reach, maxf(0.0, (edge - origin[axis]) / ray[axis]))
	var distance: float = reach
	var target_index := -1
	var kind := &"miss"
	for i in targets.size():
		var entry := _ray_circle(origin, ray, targets[i], radius)
		if entry < distance:
			distance = entry
			target_index = i
			kind = &"target"
	# Comprueba los obstáculos hasta el plano del centro, no solo el
	# borde de la tolerancia circular de la montura.
	if target_index >= 0:
		distance = minf(reach, ray.dot(targets[target_index] - origin))
	for polygon: PackedVector2Array in blockers:
		var entry := _ray_polygon(origin, ray, polygon, reach)
		if entry <= distance:
			distance = entry
			target_index = -1
			kind = &"sand"
	# El segmento para una diana alcanzada se comprueba incluso hasta
	# su centro, no se acepta una cara que esté dentro de una pared.
	var end := origin + ray * distance
	var query_end := end
	if owner.is_inside_tree() and query_end.distance_to(origin) > 0.8:
		var query := PhysicsRayQueryParameters2D.create(owner.to_global(origin), owner.to_global(query_end), 1)
		query.collide_with_areas = false
		# La fuente o la montura pueden quedar dentro de una piedra.
		# En ese caso el haz muere en origen, no sale del sólido.
		query.hit_from_inside = true
		var obstruction := owner.get_world_2d().direct_space_state.intersect_ray(query)
		if not obstruction.is_empty():
			end = owner.to_local(obstruction.position)
			target_index = -1
			kind = &"stone"
	# El receptor tiene una apertura, no obliga a doblar el haz hacia
	# su centro. Se devuelve EXACTAMENTE el punto de la recta comprobada;
	# así un pequeño acierto lateral no puede dibujar luz tras una piedra.
	return {"from": origin, "to": end, "hit": target_index, "kind": kind, "preview": false}


static func aim(owner: Node2D, a: Vector2, b: Vector2, blockers: Array[PackedVector2Array]) -> Dictionary:
	return trace(owner, a, b - a, PackedVector2Array([b]), blockers, a.distance_to(b) + 2.0, 3.0)


static func preview(path: Dictionary) -> Dictionary:
	var ghost := path.duplicate()
	ghost["preview"] = true
	return ghost


static func presentation_signature(paths: Array[Dictionary]) -> int:
	# El dibujo retenido necesita conocer la geometría comprobada, no
	# sólo el receptor. Cuartos de píxel evitan redibujar por ruido
	# subpíxel, pero un obstáculo que cambia de posición/forma conserva
	# su extremo, tipo y estado de previsión exactos en beam_paths.
	var signature: Array = []
	for path in paths:
		var a := Vector2(path.from) * 4.0
		var b := Vector2(path.to) * 4.0
		signature.append([Vector2i(roundi(a.x), roundi(a.y)), Vector2i(roundi(b.x), roundi(b.y)),
			path.kind, int(path.hit), bool(path.preview)])
	return hash(signature)


static func room_ornament_visible(owner: Node2D) -> bool:
	# Recinto de haces, espejos, tolvas, arena y contrapesos de las
	# cámaras ópticas. Los muros/retornos más alejados son estáticos;
	# su visibilidad no obliga a animar motas que quedan fuera.
	var bounds := Rect2(-72.0, 40.0, 704.0, 640.0)
	return (owner.get_global_transform_with_canvas() * bounds).intersects(owner.get_viewport_rect())
