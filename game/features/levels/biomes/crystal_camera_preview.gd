extends RefCounted
## Exclusivamente para las tres aventuras de Cristal. Lee las posiciones
## físicas de Diego, los apoyos y las formas de los receptores. No dirige
## al jugador, altera colisiones ni fija la cámara a un dibujo.
const HERO_HEIGHT := 108.0
const FOOT_MARGIN := 24.0
const CUE_MARGIN := 22.0
const FOLLOW_SPEED := 530.0
var stage: ForestStage
var mechanisms: Array[Node2D] = []
var active_mechanism: Node2D
var cue_points: Array[Vector2] = []
var support_points: Array[Vector2] = []
var ground_landing_point := Vector2.INF
var requested_center := 0.0
var actual_center := 0.0
var _offset := 0.0
var _last_hero_y := NAN

static func scale_for_height(height: float) -> float:
	# Escala fija del lienzo; sin pulsos de zoom al pisar notas o caer.
	if height >= 640.0:
		return 1.0
	if height >= 540.0:
		return lerpf(0.88, 1.0, (height - 540.0) / 100.0)
	return lerpf(0.56, 0.88, smoothstep(360.0, 540.0, height))

func setup(level: ForestStage) -> void:
	stage = level
	mechanisms.clear()
	for node in stage.get_children():
		if node is Node2D and node.has_method("camera_preview_points"):
			mechanisms.append(node)
	_offset = 0.0
	_last_hero_y = NAN

func _add_support(hero: DiegoPlayer, x: float, y: float, half_width: float, camera_x: float, depth := 250.0) -> void:
	if absf(x - camera_x) > half_width - 24.0:
		return
	# Rayo contra la geometría ACTUAL. Si sólo hay decoración o un vano,
	# no añadir una falsa cota. Consultar desde encima del pie, no por
	# debajo de una losa atravesable que no se podría pisar.
	var ray := PhysicsRayQueryParameters2D.create(stage.to_global(Vector2(x,y-8.0)),
		stage.to_global(Vector2(x,y+depth+15.0)),1,[hero.get_rid()])
	var hit := stage.get_world_2d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or Vector2(hit.normal).y > -0.5:
		return
	var point := stage.to_local(hit.position)
	if absf(point.y-y) > depth:
		return
	support_points.append(point)
	if absf(x-hero.position.x)<2.0:
		ground_landing_point = point

func update(hero: DiegoPlayer, view: Vector2, camera_x: float, hud_bottom: float, delta: float,
		reduced: bool, reset: bool) -> float:
	var scale := scale_for_height(view.y)
	var half := view / (2.0 * scale)
	var at := stage.to_local(hero.global_position)
	var top_margin := maxf(hud_bottom + 10.0, 86.0) / scale
	var bottom_margin := 12.0 / scale
	# Intervalo duro: todo el cuerpo de Diego visible, incluyendo pies.
	var body_low := at.y + FOOT_MARGIN - half.y + bottom_margin
	var body_high := maxf(body_low, at.y - HERO_HEIGHT + half.y - top_margin)
	var low := body_low
	var high := body_high
	var base := at.y - minf(240.0, half.y * 0.68)
	var target := clampf(base,low,high)
	active_mechanism = null
	cue_points.clear()
	support_points.clear()
	ground_landing_point = Vector2.INF
	# Seleccionar la próxima recepción que pueda entrar en el encuadre.
	# No enfocar todas las placas a la vez ni seguir una onda fuera de cámara.
	var candidate_points: Array[Vector2] = []
	var best := INF
	for node in mechanisms:
		if not is_instance_valid(node):
			continue
		# Acotar consulta a mecanismo cercano. Los puentes tienen origen
		# en la orilla, por lo que permitir 1200 px, no toda la fase.
		if absf(stage.to_local(node.global_position).x-at.x)>1200.0:
			continue
		var points: Array[Vector2] = []
		var distance := INF
		for local in node.call("camera_preview_points"):
			if not local is Vector2 or not local.is_finite():
				continue
			var point := stage.to_local(node.to_global(local))
			if absf(point.x - camera_x) > half.x-20.0 or absf(point.y-at.y)>390.0:
				continue
			points.append(point)
			distance = minf(distance, point.distance_squared_to(at))
		if distance<best and not points.is_empty():
			best = distance
			candidate_points = points
			active_mechanism = node
	# Suelo y desembarco reales. Priorizar el actual, luego el que está
	# delante de la velocidad física. En reposo basta el apoyo bajo Diego.
	_add_support(hero,at.x,at.y,half.x,camera_x)
	var ahead := clampf(hero.velocity.x * 0.48,-174.0,174.0)
	if absf(ahead)>18.0:
		# Ver el recibidor inferior antes de abandonar una cornisa alta.
		# Solo el rayo adelantado amplía su alcance; el apoyo bajo Diego
		# conserva la prueba física de 250 px del contrato anterior.
		_add_support(hero,at.x+ahead,at.y,half.x,camera_x,330.0)
	for support in support_points:
		var next_low := maxf(low,support.y+FOOT_MARGIN-half.y+bottom_margin)
		if next_low<=high:
			low = next_low
	# Las pistas que caben se priorizan por cercanía. Si una forma no cabe
	# junto al pie, queda en el siguiente encuadre; nunca se oculta Diego.
	candidate_points.sort_custom(func(a:Vector2,b:Vector2):return a.distance_squared_to(at)<b.distance_squared_to(at))
	for point in candidate_points:
		var next_low := maxf(low,point.y+CUE_MARGIN-half.y+bottom_margin)
		var next_high := minf(high,point.y-CUE_MARGIN+half.y-top_margin)
		if next_low<=next_high:
			low = next_low
			high = next_high
			cue_points.append(point)
	requested_center = clampf(target,low,high)
	if reset or is_nan(_last_hero_y):
		_offset = requested_center-base
	else:
		# Los receptores y rayos proponen un destino, no un límite físico.
		# Una losa inferior puede entrar en el rayo en un único tick. El
		# clamp anterior saltaba hasta ella y retenía después la cámara.
		var dt := minf(delta, 0.1)
		var speed := 360.0 if reduced else FOLLOW_SPEED
		var shift := clampf((requested_center-base-_offset) * (1.0-exp(-10.0*dt)),
			-speed*dt, speed*dt)
		# En caída, no frenar la cámara contra el movimiento físico del
		# cuerpo. El encuadre conserva continuidad aunque desaparezca
		# una pista o cambie el apoyo durante el descenso.
		var fall := at.y-_last_hero_y
		if fall > 0.01 and shift < 0.0:
			shift = maxf(shift, -fall*0.65)
		_offset += shift
	# Solo la silueta y el HUD son límites duros. Las pistas y el terreno
	# siguen siendo objetivos de encuadre, nunca anclas que lo bloqueen.
	actual_center = clampf(base+_offset,body_low,body_high)
	_offset = actual_center-base
	_last_hero_y = at.y
	return actual_center
