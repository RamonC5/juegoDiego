extends RefCounted
## Encuadre de navegación aérea. Lee apoyos de colisión, no el paisaje ni un
## punto de interés ficticio. No reserva un destino ni altera el vuelo.

const EDGE_ZONE := 340.0
const MIN_DECK_WIDTH := 94.0
const LANDING_MARGIN := 29.0
const SEARCH_PADDING := 160.0
const MIN_ACTOR_MARGIN := 38.0
const VIEW_AHEAD_LIMIT := 420.0
const THREAT_FEET_MARGIN := 9.0
const THREAT_HUD_MARGIN := 5.0

var stage: ForestStage
var course: Node2D
var _supports: Array[Node2D] = []
var _falling_actors: Array[Node2D] = []
var _route_forks: Array[Dictionary] = []
var route_choice: StringName = &"none"
var route_fork_id: StringName = &""
var falling_threat := Rect2()
var target := Rect2()
var aim := Vector2.ZERO
var strength := 0.0
var horizontal_lead := 0.0
var vertical_shift := 0.0


func setup(level: ForestStage) -> void:
	stage = level
	course = level.get_node_or_null("SkyFlightCourse") as Node2D
	_route_forks.assign(stage.get_meta(&"sky_route_forks_v9", []))
	# La travesía V2 tiene sus propias islas físicas inferiores, no
	# anticipar el siguiente macizo de la otra ruta al caminar debajo.
	for fork:Dictionary in stage.get_meta(&"campaign_fork_routes_v2",[]):
		for route:Dictionary in fork.routes:
			if route.id=="archipielago":
				_route_forks.append({"id":fork.id,"span":Vector2(fork.start.x+34.0,fork.merge.x-34.0),
					"decks":route.get("supports",[])})

	# _ready del escenario ya ha construido las islas, las repisas añadidas
	# por la ruta y los relevos. Los huecos en la gruta y los límites no se
	# deducen del recurso antiguo. Las velas se consultan en posición actual.
	for node in stage.get_children():
		_register(node)
	for enemy in stage.enemies:
		if enemy.has_method(&"is_nimbon") and enemy.call(&"is_nimbon") and enemy.has_method(&"sky_falling_threat_rect"):
			_falling_actors.append(enemy)
	if is_instance_valid(course):
		for node in course.get_children():
			_register(node)
	for node in stage.get_tree().get_nodes_in_group(&"sky_camera_landings"):
		if stage.is_ancestor_of(node):
			_register(node)


func _register(node: Node) -> void:
	if not node is Node2D or _supports.has(node):
		return
	if node is ForestPlatform or node is ForestMovingPlatform or node.has_method("camera_landing_rect"):
		_supports.append(node)


func _surface(node: Node2D) -> Rect2:
	if node is CollisionObject2D and (node.collision_layer & 1) == 0:
		return Rect2()
	if node.has_method("camera_landing_rect"):
		return node.call("camera_landing_rect")
	if node is ForestMovingPlatform:
		if not node.is_visible_in_tree() or not is_instance_valid(node.support) or node.support.disabled:
			return Rect2()
		var p := stage.to_local(node.global_position)
		return Rect2(p - Vector2(node.definition.width * 0.5, 0), Vector2(node.definition.width, 24))
	if node is ForestPlatform:
		var box := Rect2(stage.to_local(node.global_position), node.dimensions)
		# Las paredes de límite nunca son un destino de salto. Una roca
		# invisible por dibujarse en el curso solo cuenta si tiene su cara
		# superior real por debajo del techo de la ruta.
		if box.position.y < 120.0 or box.position.y > 820.0:
			return Rect2()
		if not node.is_visible_in_tree() and (not is_instance_valid(course) or (node.is_ground and box.position.y < 340.0)):
			return Rect2()
		return box
	return Rect2()


func _crossing_strength(x: float) -> float:
	if not is_instance_valid(course):
		return 0.0
	var result := 0.0
	for pair: Vector2 in course.get("crossings"):
		if x < pair.x - EDGE_ZONE or x > pair.y + EDGE_ZONE:
			continue
		result = maxf(result, smoothstep(0.0, EDGE_ZONE, minf(x - pair.x + EDGE_ZONE, pair.y + EDGE_ZONE - x)))
	return result


func _near_fork(at: Vector2) -> Dictionary:
	# La posición real, no una elección persistente ni un botón, decide
	# qué rama se está usando. Las dos rutas vuelven al mismo objetivo.
	for fork in _route_forks:
		var span: Vector2 = fork.get("span", Vector2.ZERO)
		if at.x >= span.x - 180.0 and at.x <= span.y + 180.0:
			return fork
	return {}


func _is_fork_deck(fork: Dictionary, rect: Rect2) -> bool:
	for deck: Rect2 in fork.get("decks", []):
		if rect.is_equal_approx(deck):
			return true
	return false


func _route_mode(fork: Dictionary, hero: DiegoPlayer, at: Vector2) -> StringName:
	if fork.is_empty():
		return &"none"
	var span: Vector2 = fork.span
	if at.x < span.x or at.x > span.y:
		return &"approach"
	var close_deck := false
	for deck: Rect2 in fork.get("decks", []):
		if deck.position.x - 126.0 <= at.x and at.x <= deck.end.x + 126.0 and absf(deck.position.y - at.y) < 172.0:
			close_deck = true
			break
	if close_deck and not hero.paraglider_pose_active:
		return &"platform"
	if hero.paraglider_pose_active:
		return &"air"
	return &"approach"


func update(hero: DiegoPlayer, half: Vector2, reduced_motion: bool, view_scale: float, hud_bottom: float) -> void:
	var at := stage.to_local(hero.global_position)
	var fork := _near_fork(at)
	route_choice = _route_mode(fork, hero, at)
	route_fork_id = StringName(fork.get("id", &""))
	var intent := hero.controls.horizontal()
	var direction := 0.0
	# Igual que el encuadre base: mientras Diego frena, cuenta su velocidad
	# física y no el pulgar que acaba de pedir la dirección contraria.
	if absf(hero.velocity.x) > 12.0:
		direction = signf(hero.velocity.x)
	elif absf(intent) > 0.32:
		direction = signf(intent)
	strength = _crossing_strength(at.x)
	target = Rect2()
	aim = at
	horizontal_lead = 0.0
	# En pantallas bajas, incluso fuera del vuelo, ambos pies tienen que
	# permanecer dentro del lienzo. La escala fija del lienzo ya se ha aplicado en la escena.
	var safe_idle_center := maxf(-240.0, MIN_ACTOR_MARGIN - half.y)
	vertical_shift = safe_idle_center + 240.0
	falling_threat = Rect2()
	if strength <= 0.0:
		vertical_shift = 240.0 + _fit_falling_threat(at, safe_idle_center, half, view_scale, hud_bottom, not hero.is_on_floor())
		return
	var max_ahead := maxf(0.0, minf(VIEW_AHEAD_LIMIT, minf(half.x * 0.63, half.x - 112.0)))
	var reach_x := half.x + max_ahead + SEARCH_PADDING
	var best := INF
	var falling := hero.velocity.y > 50.0
	for node in _supports:
		if not is_instance_valid(node):
			continue
		var rect := _surface(node)
		if rect.size.x < MIN_DECK_WIDTH or not rect.has_area():
			continue
		var dy := rect.position.y - at.y
		# Un techo ya sobrepasado al caer no es una recuperación. El resto
		# del intervalo conserva las repisas altas mientras aún se asciende.
		if dy < -235.0 or dy > half.y * 1.65 + 140.0:
			continue
		if dy < -30.0 and falling and not hero.controls.jump_hold():
			continue
		var inside := at.x >= rect.position.x and at.x <= rect.end.x
		if inside and absf(dy) <= 23.0:
			continue # apoyo del que Diego acaba de despegar, no otro destino
		if inside and dy < 24.0 and falling:
			continue
		var inset := minf(64.0, rect.size.x * 0.32)
		var inner_left := rect.position.x + inset
		var inner_right := rect.end.x - inset
		var x := clampf(at.x, inner_left, inner_right)
		var dx := x - at.x
		if direction != 0.0 and dx * direction < -40.0:
			continue
		if direction == 0.0 and not inside and absf(dx) > half.x * 0.45:
			continue
		if absf(dx) > reach_x:
			continue
		# La superficie baja directamente debajo es una opción real de
		# rescate. Cuando se sube a una columna preferimos, en cambio, una
		# salida cercana que no requiera soltar todo el avance horizontal.
		var score := absf(dx) + absf(dy) * (0.25 if falling else 0.50)
		if inside and not falling:
			score += 96.0
		if dy < -30.0:
			score += 42.0
		if rect.size.x < 130.0:
			score += 24.0
		if not fork.is_empty():
			var lower := _is_fork_deck(fork, rect)
			# En la rama baja, el próximo peldaño real prima sobre el
			# puerto alto remoto. Con ala y ascenso, no perseguir el banco
			# inferior decorativamente; en descenso sí cuenta como rescate.
			if lower and route_choice == &"platform" and dy >= -190.0 and dy <= 155.0:
				score -= 90.0
			elif lower and route_choice == &"air" and hero.velocity.y < 35.0 and dy > 125.0:
				score += minf(170.0, dy * 0.5)
		if score < best:
			best = score
			target = rect
			aim = Vector2(x, rect.position.y)
	if target.has_area() and direction != 0.0:
		# La punta interior de la cubierta entra con aire antes del salto;
		# nunca empujar a Diego al margen ni tratar de mostrar una isla que
		# está a kilómetros mientras aún cruza la térmica anterior.
		var desired := maxf(0.0, (aim.x - at.x) * direction + 160.0 / view_scale - half.x)
		horizontal_lead = direction * minf(max_ahead, desired) * strength
	# En descenso el horizonte baja para ofrecer una salida visible. En
	# ascenso se deja aproximadamente otro cuarto de pantalla al viento.
	# Movimiento reducido conserva el mismo encuadre accesible (sin
	# anticipación extra dependiente de la velocidad vertical).
	var ascent := 0.0 if reduced_motion else smoothstep(20.0, 330.0, -hero.velocity.y)
	var air_center := -half.y * lerpf(0.22, 0.56, ascent)
	if target.has_area():
		var dy := aim.y - at.y
		air_center = maxf(air_center, dy + LANDING_MARGIN / view_scale - half.y)
		# Una repisa por arriba también debe salir de detrás del HUD, pero
		# no perseguir una roca imposible por encima de la vista de Diego.
		if dy < -36.0:
			air_center = minf(air_center, dy + half.y - 72.0)
	# Reservar la zona del HUD y las dimensiones reales del piloto/ala. El
	# punto más alto lo comunica el equipo que dibuja el ala, incluidas
	# sus bandas y la inclinación física observada.
	# En un lienzo extremo en que no quepan las dos cosas, la caída plegada
	# gana espacio de apoyo sin perder nunca de vista el cuerpo de Diego.
	var head_room := 104.0 + (hud_bottom + 5.0) / view_scale
	if hero.paraglider_pose_active:
		var top_y := stage.to_local(hero.paraglider_visual_top()).y
		var canopy_height := maxf(104.0, at.y - top_y)
		head_room = minf(half.y * 2.0 - MIN_ACTOR_MARGIN, canopy_height + maxf(35.0, hud_bottom - 6.0) / view_scale)
	air_center = clampf(air_center, MIN_ACTOR_MARGIN - half.y, maxf(MIN_ACTOR_MARGIN - half.y, half.y - head_room))
	var base_center := lerpf(safe_idle_center, air_center, strength)
	vertical_shift = _fit_falling_threat(at, base_center, half, view_scale, hud_bottom, not hero.is_on_floor()) + 240.0


func _fit_falling_threat(at: Vector2, center: float, half: Vector2, scale: float, hud_bottom: float, keep_landing: bool = true) -> float:
	# Solo encuadrar criaturas comprometidas o preparándose en las plazas
	# de caída cercanas. No mirar por delante al origen de una patrulla, ni
	# abandonar la cubierta real para mostrar un enemigo demasiado alto.
	var available_top := (hud_bottom + THREAT_HUD_MARGIN) / scale
	# Con los pies en el banco, el apoyo actual ya está dentro del cuadro;
	# no reservar espacio para una isla lejana que aún no se va a alcanzar.
	# Nueve píxeles lógicos siguen protegiendo el cuerpo entero.
	var min_center := THREAT_FEET_MARGIN - half.y
	if keep_landing and target.has_area():
		min_center = maxf(min_center, aim.y - at.y + LANDING_MARGIN / scale - half.y)
	var best := INF
	var result := center
	for actor in _falling_actors:
		if not is_instance_valid(actor):
			continue
		var global_rect: Rect2 = actor.call(&"sky_falling_threat_rect")
		if not global_rect.has_area():
			continue
		var rect := Rect2(stage.to_local(global_rect.position), global_rect.size)
		var dx := rect.get_center().x - at.x - horizontal_lead
		if absf(dx) + rect.size.x * 0.5 > half.x * 0.71:
			continue
		var max_center := rect.position.y - at.y + half.y - available_top
		if max_center < min_center or center - max_center > 112.0:
			continue # no cabe amenaza y llegada a la vez: no forzar cámara
		var score := absf(dx) + absf(rect.get_center().y - at.y) * 0.45
		if score < best:
			best = score
			falling_threat = rect
			result = minf(center, max_center)
	return result
