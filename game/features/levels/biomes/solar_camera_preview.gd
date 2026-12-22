extends RefCounted
## Encuadre exclusivamente para las tres aventuras de Ruinas del Sol.
## No cambia posición/velocidad de Diego, la geometría, los mandos ni el
## amortiguador horizontal compartido. Busca la ventana común de suelo,
## acción, señales/reflectores y siguiente apoyo que la escena realmente
## tiene. Los rayos/controles de las nuevas ópticas declaran sus puntos.

const EDGE_BEFORE := 320.0
const EDGE_AFTER := 180.0
const EDGE_RAMP := 210.0
const FOLLOW_SPEED := 560.0
const REDUCED_FOLLOW_SPEED := 380.0
const DEFAULT_ROOM_WIDTH := 870.0
const HERO_HEIGHT := 108.0

var stage: ForestStage
var _entries: Array[Node2D] = []
var _spans: Dictionary = {}
var active_room: Node2D
var visible_points: Array[Vector2] = []
var vertical_offset := 0.0
var requested_center := 0.0
var applied_center := 0.0


static func scale_for_height(height: float) -> float:
	# La cámara no hace zoom al resolver ni al entrar/salir de la sala.
	# Solo un lienzo lógico compacto necesita más campo. Un soporte
	# a y600 y un reflector a y205 deben caber junto con el HUD también
	# en una ventana de 640×360. La interfaz CanvasLayer no se escala.
	if height >= 640.0:
		return 1.0
	if height >= 540.0:
		return lerpf(0.88, 1.0, (height - 540.0) / 100.0)
	return lerpf(0.52, 0.88, smoothstep(360.0, 540.0, height))


func setup(level: ForestStage) -> void:
	stage = level
	_entries.clear()
	_spans.clear()
	var gate := stage.get_node_or_null("SunRuinsStation") as Node2D
	if is_instance_valid(gate):
		_entries.append(gate)
	for room in stage.get_meta(&"pyramid_chambers", []):
		if room is Node2D and is_instance_valid(room):
			_entries.append(room)
	for node in _entries:
		_spans[node.get_instance_id()] = room_span(node)


func room_span(node: Node2D) -> Vector2:
	if node is SunRuinsStation:
		var low := float(node.shutter_x)
		for position in node.discs:
			low = minf(low, position)
		return Vector2(low - 95.0, node.shutter_x + 45.0)
	var constants: Dictionary = node.get_script().get_script_constant_map()
	var width := float(constants.get("WIDTH", DEFAULT_ROOM_WIDTH))
	var origin := stage.to_local(node.global_position)
	return Vector2(origin.x, origin.x + width)


func _stage_point(node: Node2D, at: Vector2) -> Vector2:
	return stage.to_local(node.to_global(at))


func _append(points: Array[Vector2], node: Node2D, at: Vector2) -> void:
	if not at.is_finite():
		return
	var world := _stage_point(node, at)
	if not points.any(func(item: Vector2): return item.distance_squared_to(world) < 4.0):
		points.append(world)


func _append_all(points: Array[Vector2], node: Node2D, values: Variant) -> void:
	if values is Array or values is PackedVector2Array:
		for item in values:
			if item is Vector2:
				_append(points, node, item)


func points_for(node: Node2D) -> Array[Vector2]:
	var points: Array[Vector2] = []
	if node.has_method("camera_preview_points") and (not node is SunRuinsStation or bool(node.get("optical_enabled"))):
		_append_all(points, node, node.call("camera_preview_points"))
		if node is SunRuinsStation:
			_append(points, node, Vector2(0, 600.0))
		else:
			_append(points, node, Vector2(560.0, 378.0))
		return points
	# Los pies siguen leyendo el suelo y el siguiente escalón, incluso
	# si aún no hay luz/arena ni una animación activa.
	if node is SunRuinsStation:
		var origin := stage.to_local(node.global_position)
		if node.has_method("mirror_center") and bool(node.get("optical_enabled")):
			for method in ["source_center", "mirror_center", "receiver_center"]:
				_append(points, node, node.call(method))
		else:
			var left := float(node.shutter_x)
			for position in node.discs:
				left = minf(left, position)
				_append(points, node, Vector2(position - origin.x, 547.0))
			_append(points, node, Vector2(left - origin.x - 76.0, 388.0))
			_append(points, node, Vector2(0, 415.0))
		_append(points, node, Vector2(0, 600.0))
	elif node.has_method("control_points"):
		for method in ["control_points", "mirror_positions", "receiver_positions"]:
			if node.has_method(method):
				_append_all(points, node, node.call(method))
		if "niche_rect" in node:
			var niche: Rect2 = node.get("niche_rect")
			if niche.has_area():
				_append(points, node, Vector2(niche.get_center().x, niche.position.y))
		_append(points, node, Vector2(560.0, 378.0))
		_append(points, node, Vector2(92.0, 600.0))
	else:
		# Galerías históricas: leer las cotas físicas de reflector, duna,
		# peldaños y poleas. Este fallback no fabrica una ruta nueva.
		for point in [Vector2(95, 600), Vector2(180, 526), Vector2(283, 452),
				Vector2(57, 245), Vector2(530, 211), Vector2(595, 378)]:
			_append(points, node, point)
		if "_plate_data" in node:
			for plate: Vector2 in node.get("_plate_data"):
				_append(points, node, plate - Vector2(0, 53.0))
		for key in ["_left", "_right"]:
			if key in node:
				var body: Node2D = node.get(key)
				if is_instance_valid(body):
					_append(points, node, body.position)
		if "_dune" in node and is_instance_valid(node.get("_dune")):
			var dune: Node2D = node.get("_dune")
			_append(points, node, Vector2(280.0, minf(600.0, 454.0 + dune.position.y)))
	# La previsualización no interpreta una trayectoria diferente: usa
	# exactamente los extremos locales que el mecanismo va a dibujar.
	if "beam_paths" in node and not node.has_method("camera_preview_points"):
		var paths: Variant = node.get("beam_paths")
		if paths is Array:
			for segment in paths:
				if not segment is Dictionary or int(segment.get("hit", -1)) < 0 or bool(segment.get("preview", false)):
					continue
				for key in ["from", "to"]:
					var point = segment.get(key, Vector2.INF)
					if point is Vector2 and point.y >= 140.0 and point.y <= 630.0:
						_append(points, node, point)
	return points


func update(hero: DiegoPlayer, view: Vector2, camera_x: float, base_y: float, scale: float,
		hud_bottom: float, delta: float, reduced_motion: bool, reset: bool) -> float:
	var at := stage.to_local(hero.global_position)
	var half := view * 0.5
	var half_world := half / scale
	var top_margin := maxf(hud_bottom + 6.0, 22.0)
	var bottom_margin := 12.0
	var min_y := at.y - HERO_HEIGHT
	var max_y := at.y + 14.0
	var hero_lower := max_y - (half.y - bottom_margin) / scale
	var hero_upper := min_y + (half.y - top_margin) / scale
	# Elegir la cámara más cercana, con transición previa al muro. No
	# fijar el lienzo en una Y absoluta por entrar en cualquier sala:
	# eso ocultaba el suelo en 1200×540 y todo Diego en 640×360.
	var proximity := 0.0
	active_room = null
	visible_points.clear()
	for node in _entries:
		if not is_instance_valid(node):
			continue
		var span: Vector2 = _spans[node.get_instance_id()]
		if span.x > camera_x + half_world.x or span.y < camera_x - half_world.x:
			continue
		var vicinity := minf(smoothstep(span.x - EDGE_BEFORE, span.x - EDGE_BEFORE + EDGE_RAMP, at.x),
			1.0 - smoothstep(span.y + EDGE_AFTER - EDGE_RAMP * 0.5, span.y + EDGE_AFTER, at.x))
		if vicinity > proximity:
			proximity = vicinity
			active_room = node
	if is_instance_valid(active_room):
		# Desde el nicho de lectura se ve la fuente alta de arena; desde
		# el suelo, antes de subir, se priorizan el espejo y receptor.
		# No fijar simultáneamente la losa inferior cuando Diego ya está
		# en un descanso alto, salvo que haya iniciado un descenso real.
		var capacity := (view.y - top_margin - bottom_margin) / scale
		var prospective: Array[Vector2] = []
		var drop := clampf(maxf(hero.velocity.y, 0.0) * 0.24, 0.0, 170.0)
		for point in points_for(active_room):
			if absf(point.x - camera_x) > half_world.x - 12.0:
				continue
			if point.y > at.y + 72.0 + drop:
				continue
			var upper_pad := 42.0 if point.y < 230.0 else 10.0
			if max_y - (point.y - upper_pad) > capacity or point.y + 8.0 - min_y > capacity:
				continue
			prospective.append(point)
		prospective.sort_custom(func(a: Vector2, b: Vector2):
			return absf(a.y - at.y + HERO_HEIGHT * 0.5) < absf(b.y - at.y + HERO_HEIGHT * 0.5))
		for point in prospective:
			var pad_above := 42.0 if point.y < 230.0 else 10.0
			var next_min := minf(min_y, point.y - pad_above)
			var next_max := maxf(max_y, point.y + 8.0)
			if next_max - next_min <= capacity:
				visible_points.append(point)
				min_y = next_min
				max_y = next_max
	var lower := max_y - (half.y - bottom_margin) / scale
	var upper := min_y + (half.y - top_margin) / scale
	var goal := clampf(base_y, lower, upper) if lower <= upper else (lower + upper) * 0.5
	# En una ventana extrema podría no caber toda la arquitectura; la
	# silueta y los pies siempre tienen prioridad. Los puntos funcionales
	# de las ópticas nuevas caben en la ventana pequeña prevista.
	if hero_lower <= hero_upper:
		goal = clampf(goal, hero_lower, hero_upper)
	requested_center = lerpf(base_y, goal, proximity)
	var target_offset := requested_center - base_y
	if reset:
		vertical_offset = target_offset
	else:
		vertical_offset = move_toward(vertical_offset, target_offset,
			delta * (REDUCED_FOLLOW_SPEED if reduced_motion else FOLLOW_SPEED))
	applied_center = base_y + vertical_offset
	if hero_lower <= hero_upper:
		applied_center = clampf(applied_center, hero_lower, hero_upper)
	vertical_offset = applied_center - base_y
	return applied_center
