extends "res://tools/tests/test_forest_route.gd"
## Puzles reales de las tres aventuras. Se prepara cada cámara en tierra
## firme; después solo actúan los mandos de Diego, los rayos y la gravedad.

const OPTICS := preload("res://game/features/levels/biomes/solar_optics.gd")
const GALLERY := preload("res://game/features/levels/biomes/solar_pyramid_room.gd")
const ROOM := preload("res://game/features/levels/biomes/solar_optical_room.gd")
const FLUSH := preload("res://tools/tests/audio_cleanup.gd")
var scratch := "user://ruinas-optica-%d" % OS.get_process_id()


func step(count: int) -> void:
	# Los ticks físicos son 60 Hz tanto con render fijo a 30 como a 60.
	for frame in count:
		await physics_frame


func _seconds(seconds: float) -> void:
	await step(ceili(seconds * Engine.physics_ticks_per_second))


func _until(condition: Callable, seconds: float) -> bool:
	for i in ceili(seconds * Engine.physics_ticks_per_second):
		if condition.call():
			return true
		if hero.dead:
			break
		await step(1)
	return bool(condition.call())


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	await _load(1)
	await _first_door()
	await _gallery_relays()
	await _close()
	await _load(2)
	await _legacy_relays(2)
	await _sand()
	await _close()
	await _load(3)
	await _legacy_relays(3)
	await _weights()
	await _close()
	print("ÓPTICA DE RUINAS: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _load(number: int) -> void:
	main = (load("res://game/boot/campaign/world_03/level_%02d.tscn" % number) as PackedScene).instantiate()
	main.collection_progress = CollectionProgress.new(scratch + str(number))
	root.add_child(main)
	current_scene = main
	stage = main.stage
	hero = main.player
	hero.controls.full_jump = true
	hero.controls.automatic_run = true
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	# Combate se integra en la partida continua y se prueba aparte.
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	await step(10)


func _close() -> void:
	hero.controls.clear_virtual()
	main.process_mode = Node.PROCESS_MODE_DISABLED
	await FLUSH.flush(self)
	current_scene = null
	main.queue_free()
	await step(5)
	await process_frame


func _walk(at: Vector2) -> bool:
	hero.controls.clear_virtual()
	for tick in 220:
		var error := at.x - hero.position.x - hero.velocity.x * 0.075
		if absf(at.x - hero.position.x) < 9.0 and absf(hero.velocity.x) < 22.0 and hero.is_on_floor():
			hero.controls.clear_virtual()
			await step(6)
			return absf(hero.position.y - at.y) < 6.0
		hero.controls.set_virtual_axis(clampf(error / 35.0, -0.85, 0.85) if absf(error) > 3.2 else 0.0)
		await step(1)
	hero.controls.clear_virtual()
	return false


func _jump(at: Vector2) -> bool:
	hero.controls.clear_virtual()
	hero.controls.request_tap_jump()
	for tick in 125:
		var error := at.x - hero.position.x - hero.velocity.x * 0.075
		hero.controls.set_virtual_axis(clampf(error / 35.0, -1.0, 1.0) if absf(error) > 5.0 else 0.0)
		await step(1)
		if tick > 12 and hero.is_on_floor() and absf(hero.position.y - at.y) < 4.0 and absf(hero.position.x - at.x) < 24.0:
			hero.controls.clear_virtual()
			await step(5)
			return true
	hero.controls.clear_virtual()
	return false


func _jump_body(body: AnimatableBody2D, target_x: float, top_offset := 0.0) -> bool:
	hero.controls.clear_virtual()
	hero.controls.request_tap_jump()
	var second := false
	for tick in 155:
		var target_y := stage.to_local(body.global_position).y + top_offset
		var error := target_x - hero.position.x - hero.velocity.x * 0.075
		hero.controls.set_virtual_axis(clampf(error / 35.0, -1.0, 1.0) if absf(error) > 5.0 else 0.0)
		if tick > 10 and not second and not hero.is_on_floor() and hero.velocity.y > -35.0 and hero.position.y > target_y + 2.0:
			hero.controls.request_tap_jump()
			second = true
		await step(1)
		if tick > 12 and rides_floor(body) and absf(hero.position.x - target_x) < 28.0:
			hero.controls.clear_virtual()
			await step(4)
			return rides_floor(body) and absf(hero.position.y - stage.to_local(body.global_position).y - top_offset) < 4.0
	hero.controls.clear_virtual()
	return false


func _press(seconds: float = 0.36, wait: float = 0.42) -> void:
	hero.controls.set_virtual_action(&"crouch", true)
	await _seconds(seconds)
	hero.controls.clear_virtual()
	await _seconds(wait)


func _at(node: Node2D, local: Vector2) -> Vector2:
	return stage.to_local(node.to_global(local))


func _clipped(paths: Array, kind: StringName) -> bool:
	return paths.any(func(path: Dictionary) -> bool: return not bool(path.preview) and path.kind == kind and int(path.hit) < 0)


func _first_door() -> void:
	var station := stage.get_node("SunRuinsStation") as SunRuinsStation
	var point := _at(station, station.control_points()[0])
	hero.respawn(point - Vector2(70.0, 0))
	await step(8)
	var health := hero.health
	check(station.optical_enabled and station.orientation_index == 0 and not station.receiver_lit and not station.is_open,
		"3-1: la primera orientación existe y no abre la puerta")
	check(await _walk(point), "3-1: alcanza el pedal de pie desde la izquierda")
	check(station.preview_active and not station.preview_clear and station.beam_paths.any(func(path: Dictionary) -> bool: return bool(path.preview))
		and station.orientation_index == 0 and not station.receiver_lit,
		"3-1: antes de agacharse se anuncia el siguiente giro errado sin avanzar la óptica")
	hero.controls.set_virtual_action(&"crouch", true)
	if not check(await _until(func(): return station.orientation_index == 1, 0.5), "3-1: un apoyo/agachada gira una posición"):
		return
	await step(3)
	var angle_before := station.angle
	var progress_before := station._opening
	check(station.beam_paths.any(func(path: Dictionary) -> bool: return bool(path.preview)) and absf(angle_before - station._angle_for(1)) > 0.01,
		"3-1: durante el giro se ve el siguiente segmento punteado sin activarlo")
	paused = true
	await step(40)
	check(station.angle == angle_before and station._opening == progress_before and station.orientation_index == 1,
		"3-1: pausa en plena rotación conserva orientación y puerta")
	paused = false
	await _seconds(1.0)
	check(station.orientation_index == 1 and not station.receiver_lit and not station.is_open and _clipped(station.beam_paths, &"stone"),
		"3-1: segunda orientación tropieza con la piedra y mantener pulsado no gira otra vez")
	hero.controls.clear_virtual()
	await step(6)
	check(station.preview_active and station.preview_clear and station.orientation_index == 1 and not station.receiver_lit and not station.is_open,
		"3-1: al soltar, el pronóstico del siguiente detente acierta sin encender receptor")
	# Obstáculo de prueba real (capa de escenario) justo en la trayectoria
	# correcta. La óptica debe consultarlo, no premiar un índice elegido.
	var wall := StaticBody2D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	wall.position = station.mirror_center().lerp(station.receiver_center(), 0.5)
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(22.0, 42.0)
	shape.shape = rectangle
	wall.add_child(shape)
	station.add_child(wall)
	await step(4)
	main.settings.menu_reduced_motion = true
	main._apply_settings()
	hero.controls.full_jump = true
	var still := station._light_clock
	await _press(0.39, 0.95)
	check(is_equal_approx(still, station._light_clock) and station.orientation_index == 2,
		"3-1: movimiento reducido congela polvo, no el giro")
	check(station.orientation_index == station.required_orientation and not station.receiver_lit and not station.is_open and _clipped(station.beam_paths, &"stone"),
		"3-1: un obstáculo físico también impide la orientación correcta")
	# Incluso un origen envuelto por piedra debe cortarse en el
	# origen: un raycast que ignore el interior saldría del sólido.
	var safely_retreated := await _walk(point - Vector2(80.0, 0.0))
	wall.position = station.source_center()
	await step(8)
	check(safely_retreated and not station.receiver_lit and not station.is_open and _clipped(station.beam_paths, &"stone")
		and Vector2(station.beam_paths[0].to).distance_to(station.source_center()) < 1.0,
		"3-1: un emisor dentro de piedra tampoco puede emitir hacia fuera")
	wall.position = station.mirror_center()
	await step(8)
	var no_sand: Array[PackedVector2Array] = []
	var test_ray := OPTICS.trace(station, station.mirror_center(), station.receiver_center() - station.mirror_center(),
		PackedVector2Array([station.receiver_center()]), no_sand)
	check(not station.receiver_lit and not station.is_open and test_ray.kind == &"stone" and int(test_ray.hit) < 0
		and Vector2(test_ray.to).distance_to(station.mirror_center()) < 1.0,
		"3-1: un reflector dentro de piedra corta también un haz que nazca en su montura")
	wall.queue_free()
	await process_frame
	check(await _until(func(): return station.is_open, 1.0) and station.receiver_lit and station.aligned == 1,
		"3-1: retirar la oclusión permite que el reflejo real abra la primera puerta")
	check(await _until(func(): return station._barrier.disabled, 1.0), "3-1: el límite de colisión asciende hasta desaparecer")
	var far := _at(station, station.control_points()[1])
	check(await _walk(far), "3-1: la puerta se cruza por el hueco físico sin saltos ocultos")
	await _press()
	check(station.orientation_index == 0 and not station.receiver_lit and station.is_open and station._barrier.disabled,
		"3-1: rectifica desde el lado opuesto; la puerta enclavada no aplasta")
	check(await _walk(point) and hero.health == health, "3-1: retorno real sin perder corazón")
	stage.respawn_position = far + Vector2(75, 0)
	stage.respawn_player()
	await step(5)
	check(station.is_open and station._barrier.disabled, "3-1: reaparición posterior conserva la hoja abierta")
	stage.respawn_position = stage.DEFINITION.spawn
	stage.respawn_player()
	await step(8)
	check(not station.is_open and station.orientation_index == 0 and not station._barrier.disabled,
		"3-1: reaparición anterior rearma el primer espejo y su sólido")


func _gallery_relays() -> void:
	var galleries: Array = stage.get_meta(&"pyramid_mirrors")
	check(galleries.size() == 4 and galleries.all(func(g): return g.optical_enabled),
		"3-1: cuatro relevos reales detrás del patio inicial; no nuevos circuitos")
	for value in galleries:
		var gallery := value as GALLERY
		var choices := [true, false] if gallery.allows_low else [false]
		for choose_low in choices:
			stage.respawn_position = _at(gallery, Vector2(46.0, GALLERY.BASE))
			stage.respawn_player()
			await step(8)
			var health := hero.health
			var first := _at(gallery, gallery._plate_data[0])
			if not check(await _walk(first), "3-1 sala %d: llega físicamente al primer relé" % gallery.room_number):
				return
			check(gallery.preview_slot == 0 and gallery.preview_clear and gallery.lit == 0 and not gallery.receiver_hits[0],
				"3-1 sala %d: anticipación en reposo anuncia el relé sin desplegar la grada" % gallery.room_number)
			var blocker: StaticBody2D
			if gallery.room_number == 0:
				# El mismo servidor físico debe impedir que se desplieguen
				# peldaños por un reflejo oculto detrás de una piedra.
				blocker = StaticBody2D.new()
				blocker.collision_layer = 1
				blocker.collision_mask = 0
				blocker.position = gallery.mirror_positions()[0].lerp(gallery.receiver_positions()[0], 0.5)
				var shape := CollisionShape2D.new()
				var rectangle := RectangleShape2D.new()
				rectangle.size = Vector2(25.0, 36.0)
				shape.shape = rectangle
				blocker.add_child(shape)
				gallery.add_child(blocker)
				await step(4)
			await _press(0.24, 0.25)
			if is_instance_valid(blocker):
				check(gallery.lit == 0 and not gallery.receiver_hits[0] and gallery._stairs[0].disabled and _clipped(gallery.beam_paths, &"stone"),
					"3-1 relé: un sólido real impide tanto el receptor como la escalera")
				blocker.queue_free()
				await process_frame
			if not check(await _until(func(): return gallery.lit == 1 and gallery.receiver_hits[0] and gallery._stair_reveal(0) >= 1.0, 1.3),
				"3-1 sala %d: único giro correcto enciende su relé y despliega peldaños" % gallery.room_number):
				return
			var first_step := _at(gallery, Vector2(187, 526))
			var second_step := _at(gallery, Vector2(283, 452))
			if not check(await _jump(first_step) and await _jump(second_step),
				"3-1 sala %d: las losas visibles sostienen los dos saltos" % gallery.room_number):
				return
			if gallery._selector_start == 2:
				if not check(gallery.passage == 0 and await _walk(_at(gallery, gallery._plate_data[1])),
					"3-1 relevo final: llega al espejo de altura sin abrir antes"):
					return
				await _press(0.28)
				check(gallery.lit == 2 and gallery.receiver_hits[1] and gallery.passage == 0,
					"3-1 relevo final: segundo haz en su receptor, último aún pendiente")
			var crest_x := 395.0
			if gallery._selector_start >= 0:
				var chosen := gallery._selector_start + int(choose_low)
				crest_x = gallery._plate_data[chosen].x
				if not check(await _jump(_at(gallery, Vector2(crest_x, GALLERY.CREST))),
					"3-1 sala %d: llega al selector superior" % gallery.room_number):
					return
				await _press(0.29, 0.08)
				if not check(await _until(func(): return gallery.passage != 0, 0.8) and gallery.receiver_hits[chosen],
					"3-1 sala %d: solo el receptor físicamente seleccionado actúa" % gallery.room_number):
					return
			else:
				if not await _jump(_at(gallery, Vector2(crest_x, GALLERY.CREST))):
					check(false, "3-1: salto a la cima de la primera galería")
					return
			var clear := GALLERY.OPEN_LOW if choose_low else GALLERY.OPEN_HIGH
			if not check(await _until(func(): return gallery._shutters[clear - 1].disabled, 1.4) and gallery.passage == clear and not gallery._shutters[1 if clear == GALLERY.OPEN_HIGH else 0].disabled,
				"3-1 sala %d: se retira la hoja real elegida, la contraria sigue sólida" % gallery.room_number):
				return
			if choose_low:
				check(not gallery.receiver_hits[0] and gallery.receiver_hits[gallery._selector_start + 1]
					and gallery._latched[0] and not gallery._active_relay(0),
					"3-1 ruta baja: deriva la fuente del relé alto; conserva el enclavamiento sin luz falsa")
				if not check(await _until(func(): return hero.is_on_floor() and absf(hero.position.y - GALLERY.BASE) < 3.0, 2.0) and gallery._stairs.all(func(slab: CollisionShape2D): return slab.disabled),
					"3-1: las gradas se retiran de verdad, Diego cae con suavidad al pasaje bajo"):
					return
				var low_far := _at(gallery, Vector2(613, GALLERY.BASE))
				var low_near := _at(gallery, Vector2(460, GALLERY.BASE))
				check(await _crouch_walk(low_far) and await _crouch_walk(low_near),
					"3-1: paso bajo de ida y vuelta agachado sin colisión invisible")
			else:
				var far := _at(gallery, Vector2(616, GALLERY.CREST))
				var near := _at(gallery, Vector2(473, GALLERY.CREST))
				check(await _walk(far) and await _walk(near),
					"3-1 sala %d: salida alta y regreso sobre apoyo real" % gallery.room_number)
			check(hero.health == health and not hero.dead,
				"3-1 sala %d: ninguna hoja ni retracción daña a Diego" % gallery.room_number)


func _crouch_walk(at: Vector2) -> bool:
	hero.controls.clear_virtual()
	hero.controls.set_virtual_action(&"crouch", true)
	for tick in 220:
		var error := at.x - hero.position.x - hero.velocity.x * 0.075
		if absf(at.x - hero.position.x) < 9.0 and absf(hero.velocity.x) < 20.0:
			hero.controls.clear_virtual()
			await step(4)
			return hero.is_on_floor() and absf(hero.position.y - at.y) < 4.0
		hero.controls.set_virtual_axis(clampf(error / 30.0, -0.85, 0.85) if absf(error) > 3.0 else 0.0)
		await step(1)
	hero.controls.clear_virtual()
	return false


func _legacy_relays(number: int) -> void:
	var station := stage.get_node("SunRuinsStation") as SunRuinsStation
	if not check(station.relay_enabled and station.discs.size() == number and not station.is_open,
		"3-%d: los mismos pedales de entrada son relés ópticos locales" % number):
		return
	hero.respawn(_at(station, station.control_points()[0] - Vector2(70.0, 0.0)))
	await step(8)
	var health := hero.health
	for i in station.discs.size():
		var feet := _at(station, station.control_points()[i])
		var supported := true
		for source_or_receiver in [station.relay_source(i), station.relay_receiver(i)]:
			var floor_point := station.to_global(Vector2(source_or_receiver.x, station.FLOOR_Y))
			var ray := PhysicsRayQueryParameters2D.create(floor_point - Vector2(0, 7), floor_point + Vector2(0, 7), 1)
			var floor_hit := station.get_world_2d().direct_space_state.intersect_ray(ray)
			supported = supported and not floor_hit.is_empty() and absf(floor_hit.position.y - floor_point.y) < 1.0
		check(supported and await _walk(feet),
			"3-%d relé %d: postes de emisor y receptor sobre terreno real, pedal accesible" % [number, i])
		check(station.aligned == i and station.preview_active and station.preview_clear and not station.relay_hits[i],
			"3-%d relé %d: la previsión llega a su propia medalla antes del giro sin abrir" % [number, i])
		if number == 2 and i == 0:
			# Un sólido real entre espejo y medalla impide el relevo. Se
			# comprueba también rectificar el detente sin sumar un índice.
			var obstruction := StaticBody2D.new()
			obstruction.collision_layer = 1
			obstruction.collision_mask = 0
			obstruction.position = station.relay_mirror(i).lerp(station.relay_receiver(i), 0.5)
			var shape := CollisionShape2D.new()
			var square := RectangleShape2D.new()
			square.size = Vector2(22, 18)
			shape.shape = square
			obstruction.add_child(shape)
			station.add_child(obstruction)
			await step(4)
			check(station.preview_active and not station.preview_clear and station.aligned == 0,
				"3-2: el pronóstico del relé corta el nuevo obstáculo real")
			await _press()
			check(await _until(func(): return station.relay_blocked_time > 0.65, 1.2) and station._relay_pending == 0
				and not station.relay_hits[0] and station.aligned == 0 and not station.is_open,
				"3-2: giro correcto obstruido no suma progreso, anuncia que puede rectificarse")
			await _press()
			check(station._relay_pending == -1 and station.aligned == 0 and not station.relay_hits[0],
				"3-2: una nueva presión cancela el intento bloqueado sin premiar un contador")
			obstruction.queue_free()
			await process_frame
			await step(5)
			check(station.aligned == 0 and station.preview_clear,
				"3-2: sin piedra, la previsión libre invita a volver a girar; todavía no está activado")
		hero.controls.set_virtual_action(&"crouch", true)
		await _seconds(0.36)
		hero.controls.clear_virtual()
		if not check(await _until(func(): return station.aligned == i + 1, 1.0) and station.relay_hits[i],
			"3-%d relé %d: el giro real llega al receptor y consolida una única posición" % [number, i]):
			return
	if not check(station.is_open and await _until(func(): return station._opening > 0.18, 0.6) and not station._barrier.disabled,
		"3-%d: la hoja empieza a subir pero la colisión sigue presente" % number):
		return
	var depth := (station.FLOOR_Y - station.DOOR_TOP) * (1.0 - smoothstep(0.0, 1.0, station._opening))
	var shape := station._barrier.shape as RectangleShape2D
	check(absf(shape.size.y - depth) < 0.05 and absf(station._barrier.position.y + shape.size.y * 0.5 - station.DOOR_TOP - depth) < 0.05,
		"3-%d: grosor inferior visible y sólido son la misma cota" % number)
	var progress := station._opening
	var size := shape.size
	paused = true
	await step(35)
	check(progress == station._opening and size == shape.size and not station._barrier.disabled,
		"3-%d: pausa detiene piedra y colisión en la apertura intermedia" % number)
	paused = false
	check(await _until(func(): return station._barrier.disabled, 1.0),
		"3-%d: la hoja pierde colisión solo al terminar de retirarse" % number)
	check(await _walk(_at(station, Vector2(88.0, station.FLOOR_Y))) and await _walk(_at(station, Vector2(-110.0, station.FLOOR_Y))) and hero.health == health,
		"3-%d: ambos sentidos por el vano físico, sin consumir salud" % number)


func _sand() -> void:
	var room := stage.get_meta(&"ruins_sand_decision") as ROOM
	var niche := _at(room, room.control_points()[0])
	var health := hero.health
	hero.respawn(_at(room, Vector2(52.0, 600.0)))
	await step(8)
	if not check(await _jump(niche) and rides_floor(room._rock), "3-2: salto al nicho fijo, apoyo real fuera del derrame"):
		return
	check(room.sand_started and room.is_blocked(0) and not room.is_blocked(1) and room.selected_route == -1,
		"3-2: los reflectores se distinguen, izquierda enterrada, derecha libre")
	check(room.preview_control == 0 and room.preview_route == 0 and not room.preview_clear and room.selected_route == -1,
		"3-2: desde el nicho se anticipa la rama cubierta antes de girar")
	await _press()
	check(room.selected_route == 0 and room.is_blocked(0) and not room.receiver_lit and room.passage == ROOM.CLOSED and _clipped(room.beam_paths, &"sand"),
		"3-2: seleccionar el reflector tapado detiene el haz ANTES de la cara")
	check(room.preview_route == 1 and room.preview_clear and not room.receiver_lit,
		"3-2: anuncia la alternativa libre sin cargar aún el receptor")
	if not check(await _until(func(): return room.warning_remaining > 0.0 and room.warning_remaining < 0.8, 6.0) and room.next_spill == 1 and not room.falling,
		"3-2: sombra previa anuncia que el siguiente derrame es el de la derecha"):
		return
	var before := room.sand_elapsed
	var cover := room.sand_cover.duplicate()
	paused = true
	await step(45)
	check(room.sand_elapsed == before and room.sand_cover == cover and not room.falling,
		"3-2: pausa conserva aviso, cantidad y reflector tapado")
	paused = false
	# La derecha estaba libre pero la sombra anunciaba su enterramiento:
	# no alcanza a cargar el receptor antes de que caiga la arena.
	await _press(0.34, 0.18)
	check(room.selected_route == 1 and room.passage == ROOM.CLOSED, "3-2: maniobra a derecha durante la advertencia no concede paso prematuro")
	if not check(await _until(func(): return room.falling and room.sand_cover[1] > 0.15, 2.0), "3-2: comienza físicamente el derrame anunciado"):
		return
	var before_fall := room.sand_elapsed
	var fall_cover := room.sand_cover.duplicate()
	paused = true
	await step(35)
	check(room.sand_elapsed == before_fall and room.sand_cover == fall_cover and room.falling,
		"3-2: pausa detiene la cobertura durante el derrame")
	paused = false
	check(await _until(func(): return room.is_blocked(1) and not room.is_blocked(0) and not room.falling, 2.0),
		"3-2: la arena alterna el espejo enterrado")
	check(room.passage == ROOM.CLOSED and not room.receiver_lit and _clipped(room.beam_paths, &"sand"),
		"3-2: al quedar enterrada la derecha tampoco activa el receptor")
	await _press()
	check(room.selected_route == 0 and await _until(func(): return room.receiver_lit, 0.8),
		"3-2: se rectifica desde el nicho hacia el reflector libre")
	if not check(await _until(func(): return room.passage != ROOM.CLOSED and room._upper.disabled, 3.0),
		"3-2: la luz sostenida activa y retira realmente la puerta alta"):
		return
	var left_tray := room._sand_trays[0]
	var right_tray := room._sand_trays[1]
	var crest := _at(room, Vector2(395.0, ROOM.CREST))
	var far := _at(room, room.control_points()[2])
	if not check(await _jump_body(left_tray, _at(room, Vector2(181.0, 0.0)).x),
		"3-2: desde el nicho aterriza en bandeja de arena física y móvil"):
		return
	if not check(await _ride_sand_tray(room, left_tray), "3-2: sobre la bandeja vive dos cambios de altura tras resolver el haz, con pausa y sin perder contacto"):
		return
	if not check(await _jump_body(right_tray, _at(room, Vector2(283.0, 0.0)).x) and await _jump(crest),
		"3-2: ascenso por bandejas móviles reales y cresta fija"):
		return
	check(await _walk(far) and stage.level_keys[1].taken, "3-2: cruce físico recoge la segunda llave")
	await _press()
	check(room.selected_route == 1 and room.passage == ROOM.OPEN_HIGH and room._upper.disabled,
		"3-2: el pedal al otro lado modifica óptica, no cierra el paso")
	check(await _walk(_at(room, Vector2(465.0, ROOM.CREST))) and hero.health == health,
		"3-2: retorno sobre la galería segura sin daño por derrame ni puerta")
	stage.respawn_position = _at(room, Vector2(ROOM.WIDTH + 80.0, ROOM.BASE))
	stage.respawn_player()
	await step(6)
	check(room.passage == ROOM.OPEN_HIGH and room._upper.disabled, "3-2: farol posterior conserva solución")
	stage.respawn_position = stage.DEFINITION.spawn
	stage.respawn_player()
	await step(8)
	check(room.passage == ROOM.CLOSED and room.selected_route == -1 and room.is_blocked(0) and not room._upper.disabled,
		"3-2: farol previo reinicia ciclo, selección y puerta")


func _ride_sand_tray(room: ROOM, tray: AnimatableBody2D) -> bool:
	var start_y := tray.position.y
	var min_y := start_y
	var max_y := start_y
	var previous_y := start_y
	var rose := false
	var fell := false
	var paused_once := false
	var contacts := 0
	var samples := 0
	for tick in 800:
		await step(1)
		var dy := tray.position.y - previous_y
		if dy < -0.02:
			rose = true
		elif dy > 0.02:
			fell = true
		previous_y = tray.position.y
		min_y = minf(min_y, previous_y)
		max_y = maxf(max_y, previous_y)
		samples += 1
		if rides_floor(tray) and absf(hero.position.y - stage.to_local(tray.global_position).y) < 5.0:
			contacts += 1
		if not paused_once and absf(dy) > 0.05:
			var before := tray.position
			var hero_before := hero.position
			var time_before := room.sand_elapsed
			paused = true
			await step(30)
			var frozen := tray.position == before and hero.position == hero_before and room.sand_elapsed == time_before
			paused = false
			if not frozen:
				return false
			paused_once = true
		if rose and fell and max_y - min_y >= 31.0 and paused_once and samples > 100:
			break
		if hero.dead or absf(hero.position.x - tray.global_position.x) > ROOM.TRAY_BASES[0].size.x * 0.5 + 6.0:
			return false
	print("BANDEJA FÍSICA: %.1f..%.1f, %d/%d contactos" % [min_y, max_y, contacts, samples])
	return rose and fell and paused_once and max_y - min_y >= 31.0 and contacts >= int(float(samples) * 0.90)


func _reject_upper_at_top(room: ROOM, upper: Vector2, weight: Vector2, expected_index: int) -> bool:
	if not await _walk(weight):
		return false
	hero.controls.set_virtual_action(&"crouch", true)
	if not await _until(func(): return room.lift_fraction >= 0.999 and absf(room._lift.position.y - ROOM.CREST) < 1.0, 2.2):
		hero.controls.clear_virtual()
		return false
	await _seconds(0.65)
	var rejected := room.orientation(1) == expected_index and not room.receiver_hits[1] and not room.locked and room.passage == ROOM.CLOSED
	hero.controls.clear_virtual()
	var fell := await _until(func(): return room.lift_fraction < 0.002, 2.0)
	var returned := await _walk(upper)
	return rejected and fell and returned


func _weights() -> void:
	var room := stage.get_meta(&"ruins_weight_ascent") as ROOM
	var points := room.control_points()
	var lower := _at(room, points[0])
	var upper := _at(room, points[1])
	var weight := _at(room, points[2])
	hero.respawn(lower - Vector2(45.0, 0))
	await step(8)
	var health := hero.health
	check(await _walk(lower) and room.orientation(0) == 0 and room.orientation(1) == 0 and not room.receiver_hits[0] and not room.receiver_hits[1],
		"3-3: dos ópticas independientes empiezan sin alinear")
	check(room.preview_control == 0 and room.preview_route == 1 and room.preview_clear and not room.receiver_hits[0],
		"3-3: previsualiza el giro del espejo bajo antes de pulsar")
	await _press()
	check(room.orientation(0) == 1 and room.receiver_hits[0] and not room.receiver_hits[1], "3-3: el primer disco recoge luz sin conceder la llave")
	await _press()
	check(room.orientation(0) == 2 and not room.receiver_hits[0], "3-3: tercera orientación baja no ilumina su receptor")
	check(await _walk(upper), "3-3: alcanza el segundo pedal sin teletransporte")
	check(await _reject_upper_at_top(room, upper, weight, 0),
		"3-3: primera normal alta no acierta ni siquiera en la cota superior real")
	await _press()
	check(room.orientation(1) == 1 and not room.receiver_hits[1], "3-3: orientación intermedia de lente alta no basta")
	check(await _reject_upper_at_top(room, upper, weight, 1),
		"3-3: segunda normal alta falla también en la cota superior; hay que rectificar")
	await _press()
	check(room.orientation(1) == 2 and not room.receiver_hits[1] and room.upper_alignment_preview() and room.beam_paths.any(func(p: Dictionary) -> bool: return bool(p.preview) and int(p.hit) >= 0),
		"3-3: previsión alta físicamente trazada anuncia la alineación; la lente baja no activa el receptor")
	check(await _walk(weight), "3-3: el contrapeso se alcanza por el suelo fuera de la losa móvil")
	hero.controls.set_virtual_action(&"crouch", true)
	if not check(await _until(func(): return room.lift_fraction > 0.35, 1.0) and room.weight_held and room._lift.position.y < ROOM.LIFT_FLOOR - 12.0,
		"3-3: el contacto de peso eleva físicamente la losa y su lente"):
		return
	var lift_before := room._lift.position
	var counter_before := room._counterweight.position
	var fraction_before := room.lift_fraction
	check(counter_before.y > ROOM.COUNTER_TOP + 10.0 and lift_before.y < ROOM.LIFT_FLOOR - 12.0,
		"3-3: la lente sube y su contrapeso desciende en el mismo movimiento físico")
	paused = true
	await step(45)
	check(room._lift.position == lift_before and room._counterweight.position == counter_before and room.lift_fraction == fraction_before and not room.locked,
		"3-3: pausa durante la elevación, sin avanzar ninguna pieza")
	paused = false
	hero.controls.clear_virtual()
	check(await _until(func(): return room.lift_fraction < 0.002, 2.0) and not room.locked and room.passage == ROOM.CLOSED,
		"3-3: soltar demasiado pronto devuelve la lente y la losa")
	await step(4)
	var shaft_x := room._lift.global_position.x
	var ray := PhysicsRayQueryParameters2D.create(Vector2(shaft_x, ROOM.LIFT_FLOOR - 12.0), Vector2(shaft_x, ROOM.LIFT_FLOOR + 12.0), 1)
	var landed := room.get_world_2d().direct_space_state.intersect_ray(ray)
	check(not landed.is_empty() and landed.collider == room._lift and absf(landed.position.y - ROOM.LIFT_FLOOR) < 2.0
		and absf(room._counterweight.position.y - ROOM.COUNTER_TOP) < 1.0,
		"3-3: tras caer, ambos apoyos verdaderos vuelven a su altura de origen")
	hero.controls.set_virtual_action(&"crouch", true)
	check(await _until(func(): return room.lift_fraction >= 0.999 and room.receiver_hits[1], 2.0),
		"3-3: a máxima elevación solo acierta el receptor alto")
	await _seconds(0.8)
	check(not room.receiver_hits[0] and not room.locked and room.passage == ROOM.CLOSED and not room._upper.disabled,
		"3-3: un solo haz jamás fija la compuerta aunque se mantenga el peso")
	hero.controls.clear_virtual()
	await _seconds(1.4)
	check(await _walk(lower), "3-3: regresa al primer control para corregir su orientación")
	await _press()
	check(room.orientation(0) == 0 and not room.receiver_hits[0], "3-3: vuelta del disco por el lado derecho sin quedarse bloqueado")
	await _press()
	check(room.orientation(0) == 1 and room.receiver_hits[0], "3-3: recupera la alineación baja")
	check(await _walk(weight), "3-3: vuelve a alcanzar el contrapeso")
	main.settings.menu_reduced_motion = true
	main._apply_settings()
	hero.controls.full_jump = true
	var clock := room._clock
	hero.controls.set_virtual_action(&"crouch", true)
	if not check(await _until(func(): return room.locked, 3.0) and room.receiver_hits[0] and room.receiver_hits[1] and absf(room._lift.position.y - ROOM.CREST) < 1.1 and room._clock == clock,
		"3-3: peso y dos rayos reales fijan a altura física, incluso con movimiento reducido"):
		return
	hero.controls.clear_virtual()
	await _seconds(1.0)
	check(room.locked and room.lift_fraction == 1.0 and room._upper.disabled and absf(room._counterweight.position.y - ROOM.COUNTER_BOTTOM) < 1.0,
		"3-3: liberado el contrapeso, ambos apoyos permanecen fijados y la puerta termina de abrir")
	check(await _jump_body(room._counterweight, _at(room, Vector2(ROOM.COUNTER_X, 0.0)).x) and await _jump(_at(room, Vector2(470.0, ROOM.CREST))),
		"3-3: desde el peso se asciende físicamente por el contrapeso descendido sin el paseo de regreso")
	var ledge := _at(room, Vector2(165.0, 548.0))
	var middle := _at(room, Vector2(300.0, 454.0))
	var deck := _at(room, Vector2(350.0, ROOM.CREST))
	var far := _at(room, Vector2(620.0, ROOM.CREST))
	if not check(await _walk(_at(room, Vector2(70.0, ROOM.BASE))) and await _jump(ledge) and await _jump(middle) and await _jump(deck) and rides_floor(room._lift),
		"3-3: ascenso por las gradas y aterrizaje sobre la losa real fijada"):
		return
	check(await _walk(far) and stage.level_keys[2].taken, "3-3: llegada física a la tercera llave a través de la compuerta alta")
	check(await _walk(deck) and room.locked and hero.health == health,
		"3-3: retorno sin bajar la losa ni perder corazón")
	stage.respawn_position = _at(room, Vector2(ROOM.WIDTH + 85.0, ROOM.BASE))
	stage.respawn_player()
	await step(7)
	check(room.locked and room._upper.disabled, "3-3: conserva el enclavamiento ante reaparición posterior")
	stage.respawn_position = stage.DEFINITION.spawn
	stage.respawn_player()
	await step(8)
	check(not room.locked and room.lift_fraction == 0.0 and absf(room._lift.position.y - ROOM.LIFT_FLOOR) < 1.0
		and absf(room._counterweight.position.y - ROOM.COUNTER_TOP) < 1.0 and not room._upper.disabled,
		"3-3: reaparición previa devuelve todos los apoyos y rayos al inicio")
