extends Node2D
## Cauce físico de las tres aventuras. Una misma cota define dibujo, caída
## y nacimiento de los proyectiles; el aliviadero puede bajar esa cota.
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const VIEW := preload("res://game/assets/textures/entrance/adventure_scenes_v001.png")
const MAGMA_CROP := Rect2(529, 1458, 478, 76)
const NORMAL_Y := 714.0
const BASE_LIFT := [244.0, 276.0, 312.0]
const CLEARANCE := [110.0, 121.0, 137.0]
const VALVE_MODES := [1, 2]
const BALL_RADIUS := 15.0
const WARNING := 1.03
const SPAN_PAD := 5.0
const GRAVITY := 1700.0
const LOCAL_VIEW := 950.0
const EXHALATION_CYCLE := 6.40
const EXHALATION_LAUNCH := [2.55, 4.95]
var stage: CampaignStage
var pools: Array[Dictionary] = []
var visible_slots: Array[int] = []
var _draw_time := 0.0
var _art_tick := -1
var _last_view_x := INF


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = 14
	z_index = -6
	stage.biome_respawned.connect(_reset)
	var ground := stage.DEFINITION.ground_sections.duplicate()
	ground.sort_custom(func(a: Rect2, b: Rect2): return a.position.x < b.position.x)
	var controlled: Array = stage.get_meta(&"obsidian_pressure_crossings", [])
	var bank := 0.0
	for land: Rect2 in ground:
		if land.position.x - bank > 13.0:
			var overlay := false
			for crossing in controlled:
				if minf(land.position.x, crossing.right_bank) - maxf(bank, crossing.left_bank) > 2.0:
					overlay = true
					break
			if not overlay:
				_add_pool(bank, land.position.x, null)
		bank = maxf(bank, land.end.x)
	for crossing in controlled:
		_add_pool(crossing.left_bank, crossing.right_bank, crossing)
	pools.sort_custom(func(a: Dictionary, b: Dictionary): return a.left < b.left)


func _add_pool(left: float, right: float, crossing: Node2D) -> void:
	# La cámara secreta se queda seca y conserva su suelo; tampoco se
	# introducen surtidores en claros, faroles ni en la arena de Calderón.
	var lower := stage.campaign_secret
	if is_instance_valid(lower) and lower.lower and left < lower.position.x + lower.WIDTH and right > lower.position.x:
		if left < lower.position.x - 20.0:
			_add_pool(left, lower.position.x - 2.0, null)
		if right > lower.position.x + lower.WIDTH + 20.0:
			_add_pool(lower.position.x + lower.WIDTH + 2.0, right, null)
		return
	var slot := pools.size()
	var vent := (left + right) * 0.5
	if is_instance_valid(crossing):
		var decks: Array[Rect2] = crossing.supports_for(1)
		# En hueco entre apoyos, nunca sobre la posición de aterrizaje.
		# Alternar lado; los pasos de aprendizaje solo tienen un surtidor.
		if decks.size() >= 3:
			var at := mini(decks.size() - 2, floori((decks.size() - 2) / 2.0) + slot % 2)
			vent = (decks[at].end.x + decks[at + 1].position.x) * 0.5
	if is_instance_valid(crossing) and is_instance_valid(crossing.get("bridge_route")):
		# La pausa cerca del eje siempre es un refugio y el géiser nunca
		# nace bajo la bandeja del pistón. Castiga el salto de desembarco.
		vent = right - (252.0 if crossing.phase_number == 1 else 224.0)
	var phase := stage.DEFINITION.level_number - 1
	var period: float = [4.55, 4.12, 3.75][phase]
	var lift: float = BASE_LIFT[phase]
	if is_instance_valid(crossing):
		# Alcanzar el arco del salto incluso cuando está abierta la galería
		# alta. Tomar los apoyos de ambos circuitos; cambiar de válvula nunca
		# cambia la velocidad de una bola que ya está en el aire.
		var highest_deck := NORMAL_Y
		for mode in VALVE_MODES:
			for deck: Rect2 in crossing.supports_for(mode):
				highest_deck = minf(highest_deck, deck.position.y)
		var launch_surface: float = crossing.lava_surface() if crossing.phase_number == 3 else NORMAL_Y
		lift = maxf(lift, launch_surface - highest_deck + CLEARANCE[phase])
	var offset := float(slot % 3) * 0.17
	var velocity := sqrt(2.0 * GRAVITY * lift)
	var normal_launch := period - offset
	var schedule: Array[Vector2] = [Vector2(vent, normal_launch)]
	var cycle := normal_launch + 2.0 * velocity / GRAVITY + 0.085
	if is_instance_valid(crossing) and crossing.has_method("alternate_nozzles"):
		var alternate: Array[float] = crossing.call("alternate_nozzles")
		if alternate.size() == 2:
			schedule = [Vector2(alternate[0], EXHALATION_LAUNCH[0]), Vector2(alternate[1], EXHALATION_LAUNCH[1])]
			cycle = EXHALATION_CYCLE
	pools.append({"left": left, "right": right, "cross": crossing, "vent": vent,
		"period": period, "velocity": velocity, "lift": lift, "cycle": cycle, "schedule": schedule,
		"clock": 0.0, "offset": offset, "spent": false, "vented": right - left >= 86.0})


func surface(pool: Dictionary) -> float:
	var crossing = pool.cross
	return crossing.lava_surface() if is_instance_valid(crossing) and crossing.phase_number == 3 else NORMAL_Y


func vents_open(pool: Dictionary) -> bool:
	var crossing = pool.cross
	# El lecho drenado es la alternativa que evita las erupciones.
	if not pool.vented:
		return false
	if is_instance_valid(crossing) and crossing.has_method("quiet_lava_vent") and crossing.quiet_lava_vent():
		return false
	return not (is_instance_valid(crossing) and crossing.phase_number == 3
		and crossing.mode == 1 and crossing.lava_surface() > 766.0)


func _reset(at: Vector2) -> void:
	for pool in pools:
		pool.clock = 0.0
		pool.spent = false
	_last_view_x = INF
	_update_art(at.x)
	queue_redraw()


func lava_camera_floor(at: Vector2) -> float:
	# Conservar una banda del cauce en pantalla durante el salto cerca
	# del borde. La cámara no persigue un desagüe muy por debajo de Diego.
	var framing := 0.0
	for pool in pools:
		var dist := maxf(maxf(pool.left - at.x, at.x - pool.right), 0.0)
		if dist > 285.0:
			continue
		var horizon := surface(pool)
		if horizon - at.y > 485.0:
			continue
		framing = maxf(framing, (horizon + 57.0) * (1.0 - smoothstep(118.0, 285.0, dist))
			+ (at.y + 120.0) * smoothstep(118.0, 285.0, dist))
	return framing


func ball_at(pool: Dictionary, clock_at: float) -> Vector2:
	var y := surface(pool)
	for nozzle: Vector2 in pool.schedule:
		var ball := _nozzle_ball(nozzle, pool.velocity, clock_at, y)
		if ball.is_finite():
			return ball
	return Vector2.INF


func _nozzle_ball(nozzle: Vector2, velocity_y: float, clock_at: float, surface_y: float) -> Vector2:
	var elapsed := clock_at - nozzle.y
	var air := elapsed * velocity_y - 0.5 * GRAVITY * elapsed * elapsed
	if elapsed < 0.0 or air <= 0.0:
		return Vector2.INF
	return Vector2(nozzle.x, surface_y - air)


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or hero.celebrating or stage.completed:
		return
	var at := hero.position
	_update_art(at.x)
	_draw_time += delta
	var draw_tick := floori(_draw_time * 24.0)
	if draw_tick != _art_tick and not visible_slots.is_empty():
		_art_tick = draw_tick
		queue_redraw()
	for i in visible_slots:
		var pool := pools[i]
		var y := surface(pool)
		if at.x > pool.left + SPAN_PAD and at.x < pool.right - SPAN_PAD and at.y >= y + 1.0:
			stage.call_deferred("fall_into_volcano")
			return
		if not vents_open(pool) or at.x < pool.left - 295.0 or at.x > pool.right + 295.0:
			if pool.clock > 0.0:
				pool.clock = 0.0
				pool.spent = false
			continue
		var before := ball_at(pool, pool.clock)
		pool.clock += delta
		if pool.clock > pool.cycle:
			pool.clock = 0.0
			pool.spent = false
		_ball_hit(hero, pool, before)


func _ball_hit(hero: DiegoPlayer, pool: Dictionary, before: Vector2) -> void:
	var pair: bool = pool.schedule.size() == 2
	if pool.spent and not pair:
		return
	var now := ball_at(pool, pool.clock)
	if not now.is_finite():
		return
	if pair and (not before.is_finite() or not is_equal_approx(before.x, now.x)):
		# Cada bola puede dañar una sola vez. Un cambio de boca no
		# crea un barrido invisible horizontal entre respiraderos.
		pool.spent = false
		before = Vector2.INF
	if pool.spent or absf(hero.position.x - now.x) > 48.0:
		return
	var last := before if before.is_finite() else Vector2(now.x, surface(pool))
	var core := hero.position - Vector2(0, 23.0 if hero.crouching else 43.0)
	var contact := Geometry2D.get_closest_point_to_segment(core, last, now)
	if contact.distance_squared_to(core) > pow(BALL_RADIUS + 14.0, 2.0):
		return
	# No golpear desde abajo a través de una plataforma ya alcanzada.
	var query := PhysicsRayQueryParameters2D.create(contact, core, 1)
	if contact.distance_squared_to(core) < 1.0 or get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		pool.spent = hero.take_damage(contact)


func _update_art(at: float) -> void:
	if absf(at - _last_view_x) < 24.0:
		return
	_last_view_x = at
	var fresh: Array[int] = []
	for i in pools.size():
		var p := pools[i]
		if p.left <= at + LOCAL_VIEW and p.right >= at - LOCAL_VIEW:
			fresh.append(i)
	if fresh != visible_slots:
		for i in visible_slots:
			if not fresh.has(i):
				pools[i].clock = 0.0
				pools[i].spent = false
		visible_slots = fresh
		queue_redraw()


func _draw() -> void:
	for i in visible_slots:
		var p := pools[i]
		var y := surface(p)
		var left: float = p.left
		var right: float = p.right
		var width := right - left
		var bank := PackedVector2Array([Vector2(left, y), Vector2(right, y), Vector2(right, y + 330.0), Vector2(left, y + 330.0)])
		draw_polygon(bank, PackedColorArray([Color("eb702c"), Color("d65326"), Color("492237"), Color("5a2534")]))
		var cursor := left
		while cursor < right:
			var span := minf(338.0, right - cursor)
			var art := Rect2(MAGMA_CROP.position, Vector2(MAGMA_CROP.size.x * span / 338.0, MAGMA_CROP.size.y))
			draw_texture_rect_region(VIEW, Rect2(cursor, y + 5.0, span, 96.0), art, Color(1.0, 0.67, 0.40, 0.41), false, true)
			cursor += span
		var deep := PackedVector2Array([Vector2(left, y + 62.0), Vector2(right, y + 62.0), Vector2(right, y + 102.0), Vector2(left, y + 102.0)])
		draw_polygon(deep, PackedColorArray([Color(1.0, 0.31, 0.1, 0.0), Color(1.0, 0.31, 0.1, 0.0),
			Color("bc4833"), Color("c55135")]))
		_draw_molten_skin(left, right, y)
		_draw_ambient_bubbles(left, right, y, i)
		if vents_open(p):
			var pair: bool = p.schedule.size() == 2
			for nozzle: Vector2 in p.schedule:
				if pair:
					_draw_nozzle_mouth(Vector2(nozzle.x, y))
				_draw_vent(p, y, nozzle)


func _draw_molten_skin(left: float, right: float, y: float) -> void:
	var lip := PackedVector2Array()
	var lower := PackedVector2Array()
	var hues := PackedColorArray()
	# Pequeña ondulación superficial, pero la cresta no se aleja de la
	# cota que usa la caída. No se dibuja oscuro por encima del peligro.
	var count := maxi(2, ceili((right - left) / 29.0))
	for i in range(count + 1):
		var x := lerpf(left, right, float(i) / count)
		var pulse := sin((x - left) * 0.036 - _draw_time * 2.0)
		var veins := sin((x - left) * 0.019 + _draw_time * 1.32)
		lip.append(Vector2(x, y + pulse * 1.6))
		lower.append(Vector2(x, y + 33.0 + 8.0 * veins + 3.0 * pulse))
		hues.append(Color("ff9f3c").lerp(Color("ffd27a"), 0.52 + 0.45 * veins))
	var strip := lip.duplicate()
	lower.reverse()
	strip.append_array(lower)
	for x in lower:
		hues.append(Color(0.98, 0.35, 0.09, 0.14))
	draw_polygon(strip, hues)
	draw_polyline(lip, Color("ffdd91"), 3.7, true)
	for i in range(1, count, 3):
		var first := lip[i] + Vector2(0, 10.0 + sin(_draw_time * 1.45 + float(i)) * 3.2)
		var last := lip[mini(count, i + 1)] + Vector2(9.0, 11.0)
		draw_line(first, last, Color("ffdd87b8"), 2.2, true)


func _draw_ambient_bubbles(left: float, right: float, y: float, slot: int) -> void:
	var count := clampi(ceili((right - left) / 136.0), 1, 12)
	for i in count:
		var seed := float(i + slot * 13)
		var x := lerpf(left + 8.0, right - 8.0, (float(i) + 0.5 + 0.25 * sin(seed * 1.57)) / count)
		var age := fposmod(_draw_time * (0.66 + 0.09 * cos(seed)) + seed * 0.217, 1.0)
		# Las microburbujas quedan bajo la línea de contacto; solo el
		# surtidor con aviso levanta proyectiles por encima de la lava.
		var at := Vector2(x, y + 9.0 + _bubble_depth(age, seed))
		if age < 0.67:
			var size := lerpf(3.0, 10.5, age / 0.67)
			draw_circle(at, size, Color("ae492cb5"), true, -1.0, true)
			draw_arc(at, size - 0.6, PI * 0.99, TAU * 0.92, 12, Color("ffd580"), 2.1, true)
			draw_circle(at + Vector2(-size * 0.27, -size * 0.48), 1.5, Color("fff7bd"), true, -1.0, true)
		elif age < 0.88:
			var wave := inverse_lerp(0.67, 0.88, age)
			var tint := Color(1.0, 0.77, 0.34, 0.81 * (1.0 - wave))
			var radius := 8.0 + 10.0 * wave
			draw_arc(at, radius, PI * 0.13, PI * 0.82, 11, tint, 1.7, true)


func _bubble_depth(age: float, seed: float) -> float:
	return 5.0 + 16.0 * (1.0 - age) + 4.0 * sin(seed * 0.84)


func _draw_nozzle_mouth(at: Vector2) -> void:
	# Perfil mineral fijo, no una rueda ni un apoyo por encima de la lava.
	var hollow := PackedVector2Array([at + Vector2(-21, 11), at + Vector2(-15, -3),
		at + Vector2(16, -3), at + Vector2(22, 11)])
	ART.facet(self, hollow, Rect2(at + Vector2(-22.0, -3.0), Vector2(45.0, 14.0)),
		ART.IRON, Color("b18c82"), Color("764750"))
	draw_line(at + Vector2(-12, 0), at + Vector2(13, 0), Color("3b252e"), 4.0, true)
	draw_line(at + Vector2(-17, 7), at + Vector2(17, 7), Color("c2745d"), 2.0, true)


func _draw_vent(p: Dictionary, y: float, nozzle: Vector2) -> void:
	var at := Vector2(nozzle.x, y)
	var elapsed: float = p.clock - nozzle.y
	var warning_age := elapsed + WARNING
	if warning_age >= 0.0 and warning_age < WARNING:
		var charge := warning_age / WARNING
		for i in 3:
			var beat := fposmod(charge * 2.0 + i / 3.0, 1.0)
			var u := 9.0 + 19.0 * beat
			var puff := at + Vector2(sin(float(i + 1) * 2.14 + beat * 2.4) * 11.0, -8.0 - 38.0 * beat)
			ART.steam(self, puff, Vector2(24.0, 19.0) + Vector2(36.0, 17.0) * beat, sin(beat * PI) * (0.63 + 0.31 * charge))
			draw_arc(at + Vector2(0, -5.0 - 12.0 * beat), u, PI, TAU, 15,
				Color(1.0, 0.78, 0.38, 1.0 - beat * 0.60), 3.2, true)
		draw_line(at + Vector2(-14, 1), at + Vector2(14, 1), Color("fff3b7"), 4.0, true)
	var ball := _nozzle_ball(nozzle, p.velocity, p.clock, y)
	if not ball.is_finite():
		return
	var age := elapsed
	var direction := -1.0 if age * GRAVITY > p.velocity else 1.0
	for i in [3, 2, 1]:
		var trail := ball + Vector2(sin(float(i) * 2.6) * 7.0, direction * float(i) * 8.0)
		draw_circle(trail, 9.0 - float(i) * 1.55, Color(1.0, 0.52, 0.18, 0.66 - 0.12 * i), true, -1.0, true)
	var rock := PackedVector2Array()
	var glow := PackedColorArray()
	for i in 12:
		var ray := Vector2.from_angle(float(i) * TAU / 12.0 + age * 0.9)
		var deform := sin(float(i) * 3.5 + age * 6.0) * 2.2
		rock.append(ball + ray * (BALL_RADIUS + deform))
		glow.append(Color("873d27").lerp(Color("ef7d29"), clampf(0.5 - ray.y * 0.4, 0.0, 1.0)))
	draw_polygon(rock, glow)
	draw_polyline(rock + PackedVector2Array([rock[0]]), Color("572d27"), 2.2, true)
	draw_circle(ball - Vector2(1.0, 3.5), 7.5, Color("ffac4c"), true, -1.0, true)
	draw_line(ball + Vector2(-4.0, 3.0), ball + Vector2(3.0, -6.0), Color("ffe199"), 2.8, true)
