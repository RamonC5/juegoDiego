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
var _support_shapes: Dictionary = {}
var _route_sites: Array[Dictionary] = []
var _landing_context := &""
var _landing_heading := 0.0
var _landing_memory := Vector2.INF
var active_site: Dictionary = {}
var _pendulum: Node2D
var hazard_reading := false
var landing_point := Vector2.INF
var ground_landing_point := Vector2.INF
var _firm_floor: CollisionShape2D
var _firm_sections: Array[Dictionary] = []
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
	_support_shapes.clear()
	_route_sites.clear()
	_landing_context = &""
	_landing_heading = 0.0
	_landing_memory = Vector2.INF
	active_site = {}
	_pendulum = stage.get_node_or_null("SolarPendulumTrap") as Node2D
	hazard_reading = false
	_firm_floor = null
	ground_landing_point = Vector2.INF
	_firm_sections.clear()
	# Los bancos sólidos de autoría son estáticos. Indexamos sólo su
	# forma real para continuar el mismo suelo al cruzar una junta,
	# nunca para suplir un vano o un apoyo que no se ha construido.
	for child in stage.get_children():
		if child is ForestPlatform and child.is_ground:
			for shape in child.get_children():
				if shape is CollisionShape2D and shape.shape is RectangleShape2D:
					var rect := _shape_top_rect(shape)
					if rect.has_area():
						_firm_sections.append({"shape":shape,"rect":rect})
	var gate := stage.get_node_or_null("SunRuinsStation") as Node2D
	if is_instance_valid(gate):
		_entries.append(gate)
	for room in stage.get_meta(&"pyramid_chambers", []):
		if room is Node2D and is_instance_valid(room):
			_entries.append(room)
	for target: ForestThrowTarget in stage.throw_targets:
		if is_instance_valid(target) and target.has_method("landing_target") and target.has_method("camera_preview_points"):
			var points: Array = target.call("camera_preview_points")
			if not points.is_empty():
				_entries.append(target)
	for node in _entries:
		_spans[node.get_instance_id()] = room_span(node)
		var shapes: Array[CollisionShape2D] = []
		_find_support_shapes(node, shapes)
		_support_shapes[node.get_instance_id()] = shapes
	# Los seis sitios de ritmo forman parte del terreno principal. La
	# metadata delimita cada zona, pero sus apoyos se leen de colisiones
	# reales ya construidas; no de un dibujo o de una recompensa.
	for site: Dictionary in stage.get_meta(&"ruins_route_variation", []):
		var bounds: Rect2 = site.bounds
		var shapes: Array[CollisionShape2D] = []
		for child in stage.get_children():
			if child is ForestPlatform:
				var own := Rect2(stage.to_local(child.global_position), child.dimensions)
				if own.intersects(bounds.grow(160.0)) and own.position.y <= bounds.end.y + 100.0:
					_find_support_shapes(child, shapes, true)
		for mover: ForestMovingPlatform in stage.moving_platforms:
			if is_instance_valid(mover) and mover.definition.platform_id == site.get("moving_id", &""):
				_find_support_shapes(mover, shapes, true)
		_route_sites.append(site)
		_support_shapes[site.id] = shapes
	# Las nuevas cubiertas declaran sus cuerpos, no un supuesto punto
	# de aterrizaje. Incluir también los soportes de los tajos inferiores.
	for site: Dictionary in stage.get_meta(&"campaign_forks_v1", []):
		var shapes: Array[CollisionShape2D] = []
		for child in stage.get_children():
			if child.get_meta(&"ruins_roof_site", &"") == site.id:
				_find_support_shapes(child, shapes, true)
			elif child is ForestPlatform and Rect2(child.position, child.dimensions).intersects(site.bounds.grow(180.0)):
				_find_support_shapes(child, shapes, true)
		for mover: ForestMovingPlatform in stage.moving_platforms:
			if mover.definition.platform_id in site.moving_ids:
				_find_support_shapes(mover, shapes, true)
		_route_sites.append(site)
		_support_shapes[site.id] = shapes

	# Añadido V4: indexar sólo apoyos verdaderos del recinto próximo.
	# El cuerpo de la prensa y las rocas no cuentan como destinos.
	for site:Dictionary in stage.get_meta(&"ruins_expansion_camera_v4", []):
		var shapes:Array[CollisionShape2D]=[]
		var bounds:Rect2=site.bounds
		for child in stage.get_children():
			if child is ForestPlatform and Rect2(child.position,child.dimensions).intersects(bounds.grow(180.0)):
				_find_support_shapes(child,shapes,true)
		for mover:ForestMovingPlatform in site.get("movers", []):
			_find_support_shapes(mover,shapes,true)
		_route_sites.append(site)
		_support_shapes[site.id]=shapes


func room_span(node: Node2D) -> Vector2:
	if node.has_method("landing_target"):
		var point := _stage_point(node, node.call("landing_target"))
		return Vector2(point.x - 156.0, point.x + 156.0)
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
	if node.has_method("camera_preview_points") and (not node is SunRuinsStation or node.optical_enabled or node.relay_enabled):
		_append_all(points, node, node.call("camera_preview_points"))
		if node is SunRuinsStation:
			_append(points, node, Vector2(0, 600.0))
		elif not node.has_method("landing_target") and not node.has_method("support_targets"):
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
		for method in ["control_points", "mirror_positions", "receiver_positions", "support_targets"]:
			if node.has_method(method):
				_append_all(points, node, node.call(method))
		if "niche_rect" in node:
			var niche: Rect2 = node.get("niche_rect")
			if niche.has_area():
				_append(points, node, Vector2(niche.get_center().x, niche.position.y))
		if not node.has_method("support_targets"):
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


func _find_support_shapes(node: Node, result: Array[CollisionShape2D], include_solid := false) -> void:
	# Los escalones reales no son todos ForestPlatform: las ópticas
	# incorporan cuerpos estáticos y losas animadas propias. Guardar
	# referencias, no posiciones, para seguir la cota física actual.
	for child in node.get_children():
		if child is CollisionShape2D and (child.one_way_collision or include_solid) and child.shape is RectangleShape2D:
			var body := child.get_parent() as CollisionObject2D
			if is_instance_valid(body) and body.collision_layer & 1:
				result.append(child)
		elif not child is CollisionObject2D or child is PhysicsBody2D:
			_find_support_shapes(child, result, include_solid)


func _shape_top_rect(shape: CollisionShape2D) -> Rect2:
	if not is_instance_valid(shape) or shape.disabled or not shape.shape is RectangleShape2D:
		return Rect2()
	var size: Vector2 = shape.shape.size
	var a := _stage_point(shape, -size * 0.5)
	var b := _stage_point(shape, size * 0.5)
	# La cámara no convierte una pieza inclinada en una supuesta losa.
	var top_right := _stage_point(shape, Vector2(size.x * 0.5, -size.y * 0.5))
	if absf(top_right.y - a.y) > 2.0:
		return Rect2()
	return Rect2(a, b - a).abs()


func _physical_supports(key: Variant) -> Array[Rect2]:
	var result: Array[Rect2] = []
	for shape: CollisionShape2D in _support_shapes.get(key, []):
		var rect := _shape_top_rect(shape)
		if rect.has_area():
			result.append(rect)
	return result


func _ground_on_rect(rect: Rect2, at: Vector2) -> bool:
	return rect.has_area() and at.x >= rect.position.x and at.x <= rect.end.x and at.y <= rect.position.y + 4.0


func _ordinary_jump_ground(hero: DiegoPlayer, at: Vector2, reset: bool) -> Vector2:
	if reset:
		_firm_floor = null
	if hero.is_on_floor():
		# No proyectar una superficie a partir de la altura de Diego:
		# guardar la forma que realmente le sostiene por su cara superior.
		_firm_floor = null
		for i in hero.get_slide_collision_count():
			var contact := hero.get_slide_collision(i)
			var body := contact.get_collider()
			if not is_instance_valid(body) or contact.get_normal().dot(Vector2.UP) <= 0.6:
				continue
			if body is ForestPlatform:
				for child in body.get_children():
					if child is CollisionShape2D:
						var rect := _shape_top_rect(child)
						if _ground_on_rect(rect, at) and absf(rect.position.y - at.y) < 6.0:
							_firm_floor = child
							break
			elif body is ForestMovingPlatform and body.carries(hero):
				# La cara física de la losa cambia de cota. Se conserva
				# su referencia, no su posición ni el destino del raíl.
				var rect := _shape_top_rect(body.support)
				if _ground_on_rect(rect, at) and absf(rect.position.y - at.y) < 6.0:
					_firm_floor = body.support
			if is_instance_valid(_firm_floor):
				break
		return Vector2.INF
	if not is_instance_valid(_firm_floor):
		return Vector2.INF
	var rect := _shape_top_rect(_firm_floor)
	if not rect.has_area() or at.y > rect.position.y + 4.0:
		return Vector2.INF
	if not _ground_on_rect(rect, at):
		# Al cruzar una junta, sólo una sección sólida realmente continua
		# a la misma cota puede sustituir la forma del despegue. En un
		# foso no hay objetivo y, si Diego vuelve, puede leerse su orilla.
		var old_body := _firm_floor.get_parent() as ForestPlatform
		if not is_instance_valid(old_body) or not old_body.is_ground:
			return Vector2.INF
		var continuous := Rect2()
		for entry: Dictionary in _firm_sections:
			var next_shape: CollisionShape2D = entry.shape
			var next_rect: Rect2 = entry.rect
			if not is_instance_valid(next_shape) or next_shape.disabled or not _ground_on_rect(next_rect, at):
				continue
			if absf(next_rect.position.y - rect.position.y) <= 1.0:
				# La igualdad de cota no basta si hay un vano intermedio.
				# Sólo formas que tocan la sección que se acaba de dejar.
				var gap := maxf(next_rect.position.x - rect.end.x, rect.position.x - next_rect.end.x)
				if gap <= 1.0:
					continuous = next_rect
					_firm_floor = next_shape
					break
		if not continuous.has_area():
			return Vector2.INF
		rect = continuous
	var inset := minf(12.0, rect.size.x * 0.25)
	var x := clampf(at.x + clampf(hero.velocity.x * 0.12, -70.0, 70.0), rect.position.x + inset, rect.end.x - inset)
	return Vector2(x, rect.position.y)


func _site_near(at: Vector2) -> Dictionary:
	for site: Dictionary in _route_sites:
		var bounds: Rect2 = site.bounds
		if at.x >= bounds.position.x - 195.0 and at.x <= bounds.end.x + 120.0:
			return site
	return {}


func _site_has_player(site: Dictionary, at: Vector2) -> bool:
	if site.is_empty():
		return false
	var bounds: Rect2 = site.bounds
	return at.x >= bounds.position.x - 30.0 and at.x <= bounds.end.x + 30.0


func _approaching_landing(hero: DiegoPlayer, room: Node2D, site: Dictionary, at: Vector2, reset: bool) -> Vector2:
	# Los heliostatos se accionan ATERRIZANDO. Su disco real permanece
	# en cuadro hasta el contacto, incluso en el ápice de un salto.
	if is_instance_valid(room) and room.has_method("landing_target"):
		_landing_context = StringName("relay/" + str(room.get_instance_id()))
		_landing_memory = Vector2.INF
		_landing_heading = 0.0
		if room is ForestThrowTarget and not room.active:
			return Vector2.INF
		var pedal := _stage_point(room, room.call("landing_target"))
		if absf(pedal.x - at.x) <= 228.0 and at.y <= pedal.y + 22.0 and pedal.y - at.y <= 275.0:
			return pedal
		return Vector2.INF
	var route := not site.is_empty() and (_site_has_player(site, at) or not is_instance_valid(room))
	var context: Variant = site.id if route else room.get_instance_id() if is_instance_valid(room) else null
	var token := StringName("site/" + str(site.id)) if route else StringName("room/" + str(room.get_instance_id())) if is_instance_valid(room) else &""
	if token != _landing_context or reset:
		_landing_context = token
		_landing_heading = 0.0
		_landing_memory = Vector2.INF
	if context == null:
		return Vector2.INF
	var wall := INF
	var passage := 1
	if not route:
		if not ("passage" in room):
			return Vector2.INF
		# En una cámara aún cerrada las fuentes del acertijo tienen
		# prioridad; no sugerir un apoyo tras una hoja de piedra.
		passage = int(room.get("passage"))
		var local := room.to_local(hero.global_position)
		if passage == 0 and local.x < 545.0:
			return Vector2.INF
		if hero.is_on_floor() and local.y >= 580.0:
			return Vector2.INF
		wall = stage.to_local(room.global_position).x + 530.0
	# Dirección física antes que el pulgar al frenar. Retenerla solo
	# en la misma zona, por ejemplo si se para justo en el borde.
	var direction := hero.velocity.x if absf(hero.velocity.x) > 22.0 else hero.controls.horizontal()
	if absf(direction) > 0.22:
		_landing_heading = signf(direction)
	if is_zero_approx(_landing_heading):
		return Vector2.INF
	var supports := _physical_supports(context)
	var current := Rect2()
	if hero.is_on_floor():
		for rect: Rect2 in supports:
			if absf(rect.position.y - at.y) < 9.0 and at.x >= rect.position.x - 12.0 and at.x <= rect.end.x + 12.0:
				if not current.has_area() or (rect.get_center().x - current.get_center().x) * _landing_heading > 0.0:
					current = rect
		if not current.has_area():
			_landing_memory = Vector2.INF
			return Vector2.INF
		var lip := current.end.x if _landing_heading > 0.0 else current.position.x
		if (lip - at.x) * _landing_heading > 158.0:
			_landing_memory = Vector2.INF
			return Vector2.INF
	elif _landing_memory.is_finite():
		# Retener el apoyo elegido al despegar. Si es móvil, leer su
		# altura actual en la forma física, no recordar una cota falsa.
		var best_y := INF
		var error := INF
		for rect: Rect2 in supports:
			if _landing_memory.x < rect.position.x - 12.0 or _landing_memory.x > rect.end.x + 12.0:
				continue
			var distance := absf(rect.position.y - _landing_memory.y)
			if distance < error:
				best_y = rect.position.y
				error = distance
		if error <= 110.0 and absf(_landing_memory.x - at.x) <= 315.0 and best_y - at.y <= 290.0 \
				and (_landing_memory.x - at.x) * _landing_heading >= -75.0:
			_landing_memory.y = best_y
			return _landing_memory
		_landing_memory = Vector2.INF
		if hero.velocity.y < -15.0:
			return Vector2.INF
	elif hero.velocity.y < -15.0:
		return Vector2.INF
	var best := Vector2.INF
	var distance := INF
	for rect: Rect2 in supports:
		if rect == current:
			continue
		var x := rect.get_center().x
		if rect.size.x > 260.0:
			# Un patio largo de rescate necesita mostrar el suelo próximo,
			# no su centro a cientos de píxeles de los pies.
			var inset := minf(36.0, rect.size.x * 0.25)
			x = clampf(at.x + _landing_heading * 104.0, rect.position.x + inset, rect.end.x - inset)
		var point := Vector2(x, rect.position.y)
		var drop := point.y - at.y
		var advance := (point.x - at.x) * _landing_heading
		var max_drop := 320.0 if route else 185.0
		var min_drop := -135.0 if route and hero.is_on_floor() else (18.0 if hero.is_on_floor() else -8.0)
		if drop < min_drop or drop > max_drop or advance < -12.0 or advance > 295.0:
			continue
		if hero.is_on_floor() and advance < 12.0:
			continue
		if passage != 1 and (at.x - wall) * (point.x - wall) < 0.0:
			continue
		var cost := maxf(0.0, advance) + absf(drop) * 0.45
		# En una escalada con opción de caída, la cornisa siguiente es
		# el objetivo del salto; el fondo se encuadra aparte de rescate.
		if route and hero.is_on_floor() and drop <= 8.0:
			cost -= 112.0
		if cost < distance:
			distance = cost
			best = point
	_landing_memory = best
	return best


func _route_recovery(site: Dictionary, at: Vector2, primary: Vector2, max_roof_drop: float = 405.0) -> Vector2:
	if site.is_empty():
		return Vector2.INF
	# Desde la azotea se debe poder elegir volver a la galería incluso
	# al soltar el mando. Leer únicamente los cuerpos reales, incluidos
	# los dos estribos y las losas actuales de los tajos.
	if site.has("panels") and at.y < 550.0:
		var low := Vector2.INF
		var cost := INF
		for rect: Rect2 in _physical_supports(site.id):
			var drop := rect.position.y - at.y
			if drop < 38.0 or drop > minf(max_roof_drop,405.0):
				continue
			var inset := minf(26.0,rect.size.x*0.25)
			var x := clampf(at.x+_landing_heading*95.0,rect.position.x+inset,rect.end.x-inset)
			var distance := absf(x-at.x)
			if distance > 255.0:
				continue
			var rank := distance*0.45 - drop
			if rank < cost:
				cost = rank
				low = Vector2(x,rect.position.y)
		return low
	# El fondo de la cantera/patio ya debe leerse al llegar a la cornisa,
	# incluso con el pulgar suelto. Así no se exige correr más despacio
	# con cámara reducida para que alcance una repisa profunda.
	var perch: bool = site.id == &"losa_ascendente" and at.y < 300.0
	var observe: bool = site.id in [&"cantera_doble", &"patio_hundido"] or perch or bool(site.get("expansion_v4",false))
	if not primary.is_finite() and not observe:
		return Vector2.INF
	# Solo superficies declaradas y que tienen colisión real. Desde la
	# percha alta también son destinos físicos sus dos escalones de
	# retorno, no una indicación para recoger el cristal obligatorio.
	var targets: Array = site.get("rescue", []).duplicate()
	targets.append_array(site.get("ground", []))
	if perch:
		targets.append_array(site.get("raised", []))
	var best := Vector2.INF
	var distance := INF
	var lower_than := primary.y + 18.0 if primary.is_finite() else at.y + 32.0
	for rect: Rect2 in _physical_supports(site.id):
		if not targets.has(rect) or rect.position.y < lower_than or rect.position.y - at.y > (320.0 if perch else 270.0):
			continue
		var inset := minf(30.0, rect.size.x * 0.25)
		var x := clampf(at.x + _landing_heading * 110.0, rect.position.x + inset, rect.end.x - inset)
		var advance := absf(x - at.x)
		if advance > 270.0:
			continue
		var cost := advance * 0.15 - rect.position.y
		if cost < distance:
			distance = cost
			best = Vector2(x, rect.position.y)
	return best


func _hazard_points(at: Vector2) -> Array[Vector2]:
	hazard_reading = false
	var points: Array[Vector2] = []
	if not is_instance_valid(_pendulum) or not _pendulum.has_method("camera_preview_points"):
		return points
	# La vía de arena inferior no necesita mirar una trampa opcional.
	# Solo quien se ha subido al contrafuerte ve su arco antes del aviso.
	if active_site.get("id", &"") != &"contrafuerte" or at.y > 550.0:
		return points
	var distance := absf(stage.to_local(_pendulum.global_position).x - at.x)
	if distance > 310.0:
		return points
	_append_all(points, _pendulum, _pendulum.call("camera_preview_points"))
	hazard_reading = not points.is_empty()
	return points


func update(hero: DiegoPlayer, view: Vector2, camera_x: float, base_y: float, scale: float,
		hud_bottom: float, delta: float, reduced_motion: bool, reset: bool) -> float:
	var at := stage.to_local(hero.global_position)
	ground_landing_point = _ordinary_jump_ground(hero, at, reset)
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
	var selection := 0.0
	active_room = null
	active_site = _site_near(at)
	visible_points.clear()
	for node in _entries:
		if not is_instance_valid(node):
			continue
		var span: Vector2 = _spans[node.get_instance_id()]
		if span.x > camera_x + half_world.x or span.y < camera_x - half_world.x:
			continue
		var vicinity := minf(smoothstep(span.x - EDGE_BEFORE, span.x - EDGE_BEFORE + EDGE_RAMP, at.x),
			1.0 - smoothstep(span.y + EDGE_AFTER - EDGE_RAMP * 0.5, span.y + EDGE_AFTER, at.x))
		var quality := vicinity
		if node.has_method("landing_target") and node is ForestThrowTarget and node.active:
			var pedal := _stage_point(node, node.call("landing_target"))
			if absf(pedal.x - at.x) <= 210.0 and absf(pedal.y - at.y) <= 275.0:
				quality += 0.11
		if quality > selection:
			selection = quality
			proximity = vicinity
			active_room = node
	landing_point = _approaching_landing(hero, active_room, active_site, at, reset)
	var landing_targets: Array[Vector2] = []
	if landing_point.is_finite():
		landing_targets.append(landing_point)
	if _site_has_player(active_site, at):
		var roof_pad := 5.0 if view.y < 440.0 else 22.0
		var roof_drop := (view.y - top_margin - bottom_margin) / scale - HERO_HEIGHT - roof_pad
		var recovery := _route_recovery(active_site, at, landing_point, roof_drop)
		if recovery.is_finite():
			landing_targets.append(recovery)
	# No sustituye una repisa prevista de las ópticas o del recorrido.
	# Es la salida sencilla de los saltos sobre suelo firme del combate.
	if landing_targets.is_empty() and ground_landing_point.is_finite():
		landing_targets.append(ground_landing_point)
	for target: Vector2 in landing_targets:
		if absf(target.x - camera_x) > half_world.x - 18.0:
			continue
		# Mostrar la cara superior y parte del canto antes de abandonar
		# el apoyo. La silueta conserva prioridad sobre la repisa.
		var pad := 5.0 if active_site.has("panels") and view.y < 440.0 else 22.0
		var landing_bottom := target.y + pad
		var span_capacity := (view.y - top_margin - bottom_margin) / scale
		if landing_bottom - min_y <= span_capacity:
			visible_points.append(target)
			max_y = maxf(max_y, landing_bottom)
			proximity = 1.0
	# El eje y los dos extremos de aviso son puntos de peligro, nunca
	# destinos de aterrizaje. Mantenerlos fuera del HUD/avisos siempre
	# que coexistan con la silueta y el apoyo físico ya elegido.
	for cue: Vector2 in _hazard_points(at):
		if absf(cue.x - camera_x) > half_world.x - 24.0:
			continue
		var cue_min := minf(min_y, cue.y - 24.0)
		var cue_max := maxf(max_y, cue.y + 12.0)
		if cue_max - cue_min <= (view.y - top_margin - bottom_margin) / scale:
			visible_points.append(cue)
			min_y = cue_min
			max_y = cue_max
			proximity = 1.0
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
		var follow := REDUCED_FOLLOW_SPEED if reduced_motion else FOLLOW_SPEED
		# La cámara acompaña la componente vertical física. Cuando el
		# apoyo sigue siendo destino del salto, compensar esa componente
		# evita que el suelo desaparezca en el ápice (no acelera la X).
		if not landing_targets.is_empty():
			follow = maxf(follow, absf(hero.velocity.y))
		vertical_offset = move_toward(vertical_offset, target_offset, delta * follow)
	applied_center = base_y + vertical_offset
	if hero_lower <= hero_upper:
		applied_center = clampf(applied_center, hero_lower, hero_upper)
	vertical_offset = applied_center - base_y
	return applied_center
