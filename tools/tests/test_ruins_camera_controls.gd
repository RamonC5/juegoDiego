extends SceneTree
## Focos de las escenas reales seleccionables, con teclado y gestos
## clásicos modernos (Acción separada), también con espejo. El inicio
## focal se coloca en la entrada del mecanismo; ninguna solución mueve
## a Diego/espejos/arena/contrapeso por código. Combate aislado para que
## la suite mida mecanismos y cámara, no suerte en una pelea.
## RUINS_CAMERA_TINY=1 comprueba un lienzo lógico 640×360. No es un móvil.

const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const PREVIEW := preload("res://game/features/levels/biomes/solar_camera_preview.gd")
const TOUCH_MOVE := 31
const TOUCH_JUMP := 32
const TOUCH_CROUCH := 33
var checks := 0
var failures := 0
var game: Node2D
var stage: ForestStage
var hero: DiegoPlayer
var pad: HeroTouchControls
var keyboard := false
var direction := 0.0
var _moving := false
var _move_point := Vector2.ZERO
var _origin := Vector2.ZERO
var _crouch_point := Vector2.ZERO
var _crouch_down := false
var _tag := ""
var _captures := ""
var _take_capture := false


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> bool:
	checks += 1
	failures += int(not ok)
	print("%s %s: %s" % ["OK" if ok else "FALLO", _tag, label])
	return ok


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _touch(index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	root.push_input(event, true)


func _drag(index: int, point: Vector2, previous: Vector2) -> void:
	var motion := InputEventScreenDrag.new()
	motion.index = index
	motion.position = point
	motion.relative = point - previous
	root.push_input(motion, true)


func _key(action: StringName, down: bool) -> void:
	for mapping in InputMap.action_get_events(action):
		if mapping is InputEventKey:
			var event := mapping.duplicate() as InputEventKey
			event.pressed = down
			event.echo = false
			Input.parse_input_event(event)
			return


func _axis(value: float) -> void:
	if keyboard:
		var next := signf(value) if absf(value) >= 0.17 else 0.0
		if direction != next:
			if not is_zero_approx(direction):
				_key(&"move_right" if direction > 0 else &"move_left", false)
			direction = next
			if not is_zero_approx(direction):
				_key(&"move_right" if direction > 0 else &"move_left", true)
		return
	var desired := 0.0 if absf(value) < 0.14 else signf(value) * maxf(0.25, absf(value))
	if is_equal_approx(direction, desired):
		return
	if is_zero_approx(desired) or desired * direction < 0.0:
		if _moving:
			_touch(TOUCH_MOVE, _move_point, false)
		_moving = false
	if not is_zero_approx(desired):
		if not _moving:
			_origin = pad._play_area.position + pad._play_area.size * Vector2(0.74 if game.settings.left_handed else 0.26, 0.66)
			_move_point = _origin
			_touch(TOUCH_MOVE, _origin, true)
			_moving = true
		var pointer: Dictionary = pad._pointers.get(TOUCH_MOVE, {})
		var origin: Vector2 = pointer.get("origin", _origin)
		var offset := pad._axis_offset(desired, pad.WALK_RESPONSE)
		var next := Vector2(origin.x + offset, _origin.y)
		_drag(TOUCH_MOVE, next, _move_point)
		_move_point = next
	direction = desired


func _jump(down: bool) -> void:
	if keyboard:
		_key(&"jump", down)
	else:
		_touch(TOUCH_JUMP, pad.control_rect(&"jump").get_center(), down)


func _crouch(down: bool) -> void:
	if _crouch_down == down:
		return
	_crouch_down = down
	if keyboard:
		_key(&"crouch", down)
		return
	if down:
		_axis(0.0)
		var start := pad._play_area.position + pad._play_area.size * Vector2(0.74 if game.settings.left_handed else 0.26, 0.65)
		_crouch_point = start + Vector2(0.0, pad._jump_threshold * 1.65 + 12.0)
		if game._reward_toast.visible and game._reward_toast.get_global_rect().has_point(start):
			_check(false, "la tarjeta invade la zona baja destinada al gesto")
		_touch(TOUCH_CROUCH, start, true)
		_drag(TOUCH_CROUCH, _crouch_point, start)
	else:
		_touch(TOUCH_CROUCH, _crouch_point, false)


func _stop_input() -> void:
	_axis(0.0)
	_jump(false)
	_crouch(false)
	direction = 0.0
	_moving = false


func _walk(target: float, tolerance: float = 13.0) -> bool:
	_crouch(false)
	for i in 190:
		var error := target - hero.position.x - hero.velocity.x * 0.10
		_axis(clampf(error / 50.0, -0.85, 0.85))
		await _ticks(1)
		if absf(hero.position.x - target) < tolerance and absf(hero.velocity.x) < 33.0 and hero.is_on_floor():
			_axis(0.0)
			return true
		if hero.dead:
			break
	_axis(0.0)
	print("NO LLEGA ",_tag," objetivo x=",target," pie=",hero.position)
	return false


func _land_on(target: Vector2, tolerance: float = 34.0) -> bool:
	for attempt in 3:
		if hero.is_on_floor() and absf(hero.position.y - target.y) < 6.0 and absf(hero.position.x - target.x) < tolerance:
			return true
		if not hero.is_on_floor():
			return false
		_jump(true)
		var airborne := false
		for i in 105:
			var error := target.x - hero.position.x - hero.velocity.x * 0.09
			_axis(clampf(error / 50.0, -0.88, 0.88))
			await _ticks(1)
			if i == 11:
				_jump(false)
			airborne = airborne or not hero.is_on_floor()
			if hero.dead or (airborne and hero.is_on_floor() and i > 5):
				break
		_jump(false)
		_axis(0.0)
		if hero.is_on_floor() and absf(hero.position.y - target.y) < 6.0 and absf(hero.position.x - target.x) < tolerance:
			return true
		if hero.dead:
			break
	print("NO ATERRIZA ",_tag," objetivo=",target," pie=",hero.position)
	return false


func _on_sand_tray(room: Node2D, index: int, x: float, tolerance: float) -> bool:
	var deck: AnimatableBody2D = room._sand_trays[index]
	var rect: Rect2 = room.call("sand_tray_rect", index)
	var local := room.to_local(hero.global_position)
	if not hero.is_on_floor() or absf(local.y - rect.position.y) > 6.0 or absf(local.x - x) >= tolerance:
		return false
	for i in hero.get_slide_collision_count():
		var contact := hero.get_slide_collision(i)
		if contact.get_collider() == deck and contact.get_normal().dot(Vector2.UP) > 0.6:
			return true
	return false


func _land_on_sand_tray(room: Node2D, index: int, x: float, tolerance: float) -> bool:
	# La cota no es una constante después de la segunda revisión: la
	# bandeja pesa más cuando recibe arena. Seguir su cara actual por
	# contacto físico, con salto y dirección reales, nunca cambiarla.
	for attempt in 3:
		if _on_sand_tray(room,index,x,tolerance):
			return true
		if not hero.is_on_floor():
			return false
		_jump(true)
		var airborne := false
		for i in 115:
			var rect: Rect2 = room.call("sand_tray_rect", index)
			var target := _world(room,Vector2(x,rect.position.y))
			var error := target.x - hero.position.x - hero.velocity.x * 0.09
			_axis(clampf(error / 50.0,-0.88,0.88))
			await _ticks(1)
			if i == 11:
				_jump(false)
			airborne = airborne or not hero.is_on_floor()
			if hero.dead or (airborne and hero.is_on_floor() and i > 5):
				break
		_jump(false)
		_axis(0.0)
		if _on_sand_tray(room,index,x,tolerance):
			return true
		if hero.dead:
			break
	print("NO ATERRIZA BANDEJA ",_tag," índice=",index," pie=",hero.position," rect=",room.call("sand_tray_rect",index))
	return false


func _place(at: Vector2) -> void:
	stage.respawn_position = at
	stage.respawn_player()
	# El farol puede reconstruir fauna posterior. Conservar este banco
	# óptico aislado del combate en los siguientes focos también.
	for enemy in stage.enemies:
		if not is_instance_valid(enemy):
			continue
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	await _ticks(18)


func _screen(at: Vector2) -> Vector2:
	return stage.get_global_transform_with_canvas() * at


func _visible(at: Vector2) -> bool:
	var point := _screen(at)
	if not root.get_visible_rect().grow(-5.0).has_point(point):
		return false
	if game._top_panel.get_global_rect().has_point(point):
		return false
	if game._reward_toast.visible and game._reward_toast.get_global_rect().has_point(point):
		return false
	if is_instance_valid(game._story_trail) and game._story_trail.notice_rect().has_point(point):
		return false
	return true


func _world(room: Node2D, point: Vector2) -> Vector2:
	return stage.to_local(room.to_global(point))


func _points_visible(room: Node2D, local_points: Array[Vector2]) -> bool:
	var good := true
	for p in local_points:
		if not _visible(_world(room, p)):
			good = false
			print("FUERA DE CAMPO ",_tag," foco=",p," pantalla=",_screen(_world(room,p)),
				" HUD=",game._top_panel.get_global_rect()," premio=",
				game._reward_toast.get_global_rect() if game._reward_toast.visible else Rect2()," Tuti=",
				game._story_trail.notice_rect() if is_instance_valid(game._story_trail) else Rect2())
	return good



func _source_visible(room: Node2D, center: Vector2, trace: bool = true) -> bool:
	# La placa tallada de solar_ruins_art.source mide 98×78, además
	# del escarabajo de 85px. No basta con comprobar solo su símbolo:
	# los cuatro extremos y centro deben aparecer fuera del HUD/avisos.
	var points: Array[Vector2] = [center,center+Vector2(-49,-42),center+Vector2(49,-42),
		center+Vector2(-49,42),center+Vector2(49,42)]
	return _points_visible(room,points) if trace else points.all(func(point: Vector2): return _visible(_world(room,point)))


func _hero_visible() -> bool:
	return _visible(hero.position - Vector2(0, 100.0)) and _visible(hero.position - Vector2(0, 5.0))


func _camera_snapshot() -> Array:
	return [game._camera.position, game._camera.get_screen_center_position(), game._camera.zoom,
		game.backdrop.camera_x, game.backdrop.camera_y]


func _pause_check(snapshot: Callable) -> void:
	var before: Variant = snapshot.call()
	var before_at := hero.position
	var before_camera := _camera_snapshot()
	_key(&"pause", true)
	await _ticks(1)
	_key(&"pause", false)
	var latched: Variant = snapshot.call()
	var paused_at := hero.position
	var paused_camera := _camera_snapshot()
	await _ticks(14)
	# El reloj de la prueba espera a que input confirme paused; una
	# cámara que todavía terminaba de encuadrar al emitir la tecla no es
	# movimiento durante la pausa. El mecanismo NO puede avanzar ni
	# antes de la confirmación, y desde ella el actor, el centro efectivo,
	# el zoom y el paisaje deben mantenerse exactamente idénticos.
	var halted: bool = paused and snapshot.call() == latched and hero.position == paused_at and _camera_snapshot() == paused_camera
	if before_camera != paused_camera:
		print("PAUSA TRANSICIÓN ",_tag," cámara antes=",before_camera," al confirmarla=",paused_camera)
	if not halted or latched != before or before_at != paused_at:
		print("PAUSA MEDIDA ", _tag, " antes=",before," al pausar=",latched," final=",snapshot.call(),
			" actor=",hero.position-paused_at," cámara antes pausada=",paused_camera," cámara después=",_camera_snapshot())
	_check(halted and latched == before and before_at == paused_at,
		"pausa real conserva mecanismo, actor, centro efectivo, zoom y paisaje")
	_key(&"pause", true)
	await _ticks(1)
	_key(&"pause", false)
	await _ticks(4)
	_check(not paused, "resume sin soltar ni activar otro mecanismo")
	if paused:
		paused = false


func _turn(observe: Callable) -> bool:
	var before: Variant = observe.call()
	_crouch(true)
	for i in 66:
		await _ticks(1)
		if observe.call() != before or hero.dead:
			break
	var changed: bool = observe.call() != before
	_crouch(false)
	await _ticks(7)
	return changed and not hero.dead


func _capture(label: String) -> void:
	if _captures.is_empty() or not _take_capture:
		return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var size := root.get_visible_rect().size
	var name := "%dx%d-%s.webp" % [int(size.x),int(size.y),label]
	_check(frame != null and frame.save_webp(_captures.path_join(name), false, 0.90) == OK, "captura real " + name)


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capturas="):
			_captures = arg.trim_prefix("--capturas=")
	if not _captures.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_captures))
	var scratch := "user://ruins-frame-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	var initial_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var sizes := [Vector2i(640, 360)] if OS.get_environment("RUINS_CAMERA_TINY") == "1" else [Vector2i(1280,720), Vector2i(1200,540)]
	var only_phase := int(OS.get_environment("RUINS_CAMERA_ONLY_PHASE"))
	var only_mode := OS.get_environment("RUINS_CAMERA_ONLY_MODE")
	for size: Vector2i in sizes:
		root.size = size
		root.content_scale_size = size
		for phase in [1,2,3]:
			if only_phase > 0 and phase != only_phase:
				continue
			var modes := ["teclado"] if size == Vector2i(1280,720) else ["normal","espejo","teclado"]
			for mode: String in modes:
				if not only_mode.is_empty() and mode != only_mode:
					continue
				_tag = "3-%d %dx%d %s" % [phase,size.x,size.y,mode]
				_take_capture = mode == "normal" or size == Vector2i(1280,720)
				keyboard = mode == "teclado"
				var id := "world_03_level_%02d" % phase
				var path := ForestAdventureCatalog.scene_for(id,progress)
				game = (load(path) as PackedScene).instantiate()
				game.collection_progress = CollectionProgress.new(scratch + ".collection")
				root.add_child(game)
				current_scene = game
				stage = game.stage
				hero = stage.player
				pad = game.touch
				game.settings.classic_touch = true
				game.settings.legacy_touch_zones = false
				game.settings.left_handed = mode == "espejo"
				game.settings.show_touch = true
				game.settings.full_jump = true
				game.settings.automatic_run = true
				game.settings.menu_reduced_motion = mode == "espejo" and size == Vector2i(640,360)
				game._apply_settings()
				pad.refresh()
				hero.collision_mask = 1
				hero.foot_sensor.collision_mask = 0
				for enemy in stage.enemies:
					enemy.set_physics_process(false)
					enemy.collision_layer = 0
					enemy._contact.monitoring = false
				await _ticks(7)
				_check(_hero_visible() and root.get_visible_rect().encloses(game._top_panel.get_global_rect()),
					"Diego y contadores caben en la entrada")
				_check((pad.control_rect(&"jump").get_center().x > pad.size.x * 0.5) == (mode != "espejo")
					and pad.control_rect(&"jump").size.x >= 48.0 and pad.control_rect(&"action").size.x >= 48.0
					and not pad.control_rect(&"jump").intersects(pad.control_rect(&"action")),
					"gesto clásico: salto/Acción a su lado y blanco ≥48")
				match phase:
					1:
						await _first()
						if mode == "normal" or size == Vector2i(1280,720):
							await _legacy_gallery()
					2: await _sand()
					3: await _weight()
				_stop_input()
				await _ticks(10)
				_check(hero.held_object == null and not hero.controls.consume(&"grab_throw"),
					"sin Acción ni objeto accidental al girar o agachar")
				_check(game._camera.zoom == Vector2.ONE * PREVIEW.scale_for_height(size.y)
					and game.backdrop.camera_y == game._camera.get_screen_center_position().y,
					"escala fija durante el mecanismo y fondo alineado")
				var half_width := float(size.x) * 0.5
				var expected_x := clampf(hero.position.x + game._look_ahead,half_width,
					maxf(half_width,stage.DEFINITION.width - half_width))
				var hero_screen_height := _screen(hero.position).distance_to(_screen(hero.position - Vector2(0,104.0)))
				_check(absf(game._camera.position.x - expected_x) <= 1.0 and hero_screen_height >= (50.0 if size.y == 360 else 90.0),
					"seguimiento X compartido sin giro brusco ni actor diminuto (%.1f px lógicos)" % hero_screen_height)
				game.process_mode = Node.PROCESS_MODE_DISABLED
				_stop_positional_audio(game)
				await CLEANUP.flush(self)
				current_scene = null
				game.queue_free()
				await process_frame
				await physics_frame
				await physics_frame
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await CLEANUP.flush(self)
	var final_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_tag = "salida de escenas"
	_check(final_orphans <= initial_orphans, "sin nodos huérfanos acumulados (%d → %d)" % [initial_orphans,final_orphans])
	print("MANDOS Y LUZ RUINAS: %d comprobaciones, %d fallos" % [checks,failures])
	quit(0 if failures == 0 else 1)


func _stop_positional_audio(node: Node) -> void:
	if node is AudioStreamPlayer2D:
		node.stop()
	elif node is AudioStreamPlayer3D:
		node.stop()
	for child in node.get_children():
		_stop_positional_audio(child)


func _first() -> void:
	var station := stage.get_node_or_null("SunRuinsStation") as SunRuinsStation
	if not _check(is_instance_valid(station) and station.optical_enabled, "primera puerta física con reflexión"):
		return
	var control: Vector2 = _world(station, station.control_points()[0])
	await _place(control - Vector2(92,0))
	_check(_points_visible(station, [station.source_center(), station.mirror_center(), station.receiver_center()]) and _hero_visible(),
		"fuente, espejo, receptor y Diego visibles antes de pisar el pedal")
	if not _check(await _walk(control.x), "llega al pedal usando su mando"):
		return
	_crouch(true)
	var preview := false
	for i in 70:
		await _ticks(1)
		preview = preview or station.beam_paths.any(func(ray): return bool(ray.preview))
		if station.orientation_index == 1:
			break
	_check(station.orientation_index == 1 and preview and not station.is_open, "un giro produce tramo anticipado sin abrir puerta")
	await _capture("3-1-giro")
	await _pause_check(func(): return [station.orientation_index, station.angle, station._light_clock])
	_crouch(false)
	await _ticks(20)
	_check(not station.receiver_lit and not station.is_open and not station._barrier.disabled,
		"orientación equivocada mantiene receptor apagado y barrera física")
	if not _check(await _turn(func(): return station.orientation_index), "suelta y vuelve a girar con el mismo gesto"):
		return
	for i in 100:
		await _ticks(1)
		if station.is_open and station._barrier.disabled:
			break
	_check(station.is_open and station.receiver_lit and station._barrier.disabled,
		"la luz correcta y estable abre realmente la puerta")
	_check(_points_visible(station, [station.source_center(), station.mirror_center(),station.receiver_center()]),
		"el tramo resuelto y su receptor siguen en cuadro")
	await _capture("3-1-reflejo")
	var far_control: Vector2 = _world(station, station.control_points()[1])
	var health := hero.health
	if _check(await _walk(far_control.x), "atraviesa el hueco físico a su regreso"):
		await _turn(func(): return station.orientation_index)
		_check(station.is_open and station._barrier.disabled and hero.health == health,
			"puede rectificar al otro lado sin volver a bajar la piedra")


func _sand() -> void:
	var room: Node2D = stage.get_meta(&"ruins_sand_decision", null)
	if not _check(is_instance_valid(room), "cámara óptica única de arena"):
		return
	var niche: Rect2 = room.get("niche_rect")
	var landing := _world(room, Vector2(niche.get_center().x,niche.position.y))
	await _place(_world(room, Vector2(-32,600)))
	var mirror: Array[Vector2] = room.call("mirror_positions")
	var receivers: Array[Vector2] = room.call("receiver_positions")
	_check(_hero_visible() and _points_visible(room, [mirror[1], mirror[2], receivers[0]]),
		"se anticipa la decisión de reflector desde el suelo")
	if not _check(await _land_on(landing, 34.0), "salto real al nicho de lectura"):
		return
	await _walk(landing.x)
	# Se lee el techo desde la repisa, sin mirar una fuente cortada por
	# el HUD ni descender el plano mientras la arena avisa.
	var source: Vector2 = room.SAND_SOURCE
	# El teclado puede aterrizar un instante antes que el gesto. La
	# pista funcional (símbolos y centros) debe leerse inmediatamente;
	# conceder como máximo nueve ticks físicos al amortiguador suave
	# para completar los bordes de la placa, no esperar una cámara
	# ciega ni pedir al jugador que se quede parado un segundo.
	var immediate := _hero_visible() and _points_visible(room, [source, mirror[0], mirror[1], mirror[2],receivers[0]])
	var landed_at := Engine.get_physics_frames()
	while not _source_visible(room,source,false) and Engine.get_physics_frames() - landed_at < 9:
		await _ticks(1)
	var settling := Engine.get_physics_frames() - landed_at
	_check(immediate and settling <= 9 and _source_visible(room,source) and _hero_visible(),
		"desde el nicho caben todos los símbolos inmediatamente y placa completa en %.3fs" % (settling / 60.0))
	if not _check(await _turn(func(): return room.get("selected_route")), "gira el selector con gesto en nicho"):
		return
	await _ticks(12)
	_check(int(room.get("selected_route")) == 0 and bool(room.call("is_blocked",0)) and not bool(room.get("receiver_lit"))
		and int(room.get("passage")) == 0, "haz bloqueado por arena no abre receptor")
	var warned := false
	for i in 350:
		await _ticks(1)
		if float(room.get("warning_remaining")) > 0.6:
			warned = true
			break
	var outlet: Vector2 = room.call("_sand_outlet", int(room.get("next_spill")))
	_check(warned and _points_visible(room, [outlet,mirror[1],mirror[2],receivers[0]]) and _hero_visible(),
		"sombra del siguiente derrame, reflectores y nicho visibles durante aviso")
	await _pause_check(func(): return [room.get("sand_elapsed"), room.get("warning_remaining"), room.get("sand_cover").duplicate()])
	await _capture("3-2-alerta-nicho")
	# Se puede rectificar desde el nicho. El lado libre puede cambiar
	# mientras gira, pero la puerta solo abre si llega luz verdadera.
	await _turn(func(): return room.get("selected_route"))
	await _ticks(22)
	for i in 560:
		await _ticks(1)
		if int(room.get("passage")) == 1 and room._upper.disabled:
			break
	if not _check(int(room.get("passage")) == 1 and room._upper.disabled and not hero.dead,
			"rectificación por lado libre permite apertura física estable"):
		return
	# Llegada real a la llave del reto, sin mover a Diego a la galería.
	if not _check(await _land_on_sand_tray(room,1,283.0,36.0) and
			await _land_on(_world(room,Vector2(395,378)),36.0), "salta sobre los dos apoyos de salida"):
		return
	var far_control: Vector2 = _world(room,Vector2(613,378))
	if _check(await _walk(far_control.x) and not hero.dead, "alcanza llave al cruzar el apoyo"):
		_check(stage.collected_keys.has(1), "llave central ganada físicamente")
		await _turn(func(): return room.get("selected_route"))
		await _walk(_world(room,Vector2(480,378)).x)
		_check(int(room.get("passage")) == 1 and room._upper.disabled and not hero.dead,
			"vuelta por la luz ya resuelta sin atrapamiento")


func _weight() -> void:
	var room: Node2D = stage.get_meta(&"ruins_weight_ascent", null)
	if not _check(is_instance_valid(room), "cámara óptica única de contrapeso"):
		return
	var control: Array[Vector2] = room.call("control_points")
	await _place(_world(room,Vector2(-32,600)))
	if not _check(await _walk(_world(room,control[0]).x) and await _turn(func(): return room.call("orientation",0)),
			"activa orientación inferior usando el pedal"):
		return
	if not _check(await _walk(_world(room,control[1]).x) and await _turn(func(): return room.call("orientation",1))
			and await _turn(func(): return room.call("orientation",1)),
			"dos giros distintos alinean la lente superior"):
		return
	if not _check(await _walk(_world(room,control[2]).x), "llega al contrapeso a nivel de suelo"):
		return
	# Simular solo la presentación de una recompensa recién ganada, como
	# en los ensayos de 6-1. No escribir colección ni cambiar mecanismo.
	game._on_reward_unlocked("fern_vest")
	await _ticks(4)
	_check(game._reward_toast.visible or (game._story_notice_visible and game._ruins_deferred_reward),
		"el aviso de colección se presenta o espera su turno, nunca se descarta")
	_crouch(true)
	for i in 65:
		await _ticks(1)
		if float(room.get("lift_fraction")) >= 0.30:
			break
	_check(float(room.get("lift_fraction")) > 0.25 and float(room.get("lift_fraction")) < 0.98
		and not bool(room.get("locked")), "peso alza la lente, sin enclavar anticipadamente")
	var mirrors: Array[Vector2] = room.call("mirror_positions")
	var receivers: Array[Vector2] = room.call("receiver_positions")
	_check(_points_visible(room,[room.WEIGHT_SOURCE_LOW,room.WEIGHT_SOURCE_HIGH,mirrors[0],mirrors[1],receivers[0],receivers[1]])
		and _source_visible(room,room.WEIGHT_SOURCE_HIGH) and _hero_visible(),
		"las fuentes, dos lentes y receptores caben durante ascenso y aviso")
	await _capture("3-3-peso-aviso")
	await _pause_check(func(): return [room.get("lift_fraction"),room._lift.position,room.get("receiver_hits").duplicate()])
	_crouch(false)
	for i in 100:
		await _ticks(1)
		if float(room.get("lift_fraction")) <= 0.01:
			break
	_check(float(room.get("lift_fraction")) <= 0.01 and not bool(room.get("locked"))
		and int(room.get("passage")) == 0, "soltar peso hace descender la lente y no abre la puerta")
	_crouch(true)
	for i in 190:
		await _ticks(1)
		if bool(room.get("locked")) and room._upper.disabled:
			break
	_crouch(false)
	_check(bool(room.get("locked")) and room._upper.disabled and float(room.get("lift_fraction")) >= 0.999
		and room.get("receiver_hits") == [true,true], "los dos haces reales enclavan lente y puerta")
	mirrors = room.call("mirror_positions")
	_check(_points_visible(room,[room.WEIGHT_SOURCE_LOW,room.WEIGHT_SOURCE_HIGH,mirrors[0],mirrors[1],receivers[0],receivers[1]])
		and _source_visible(room,room.WEIGHT_SOURCE_HIGH) and _hero_visible(),
		"alineación final de ambas alturas legible antes de subir")
	await _capture("3-3-doble-haz")
	if not _check(await _walk(_world(room,Vector2(145,600)).x) and
			await _land_on(_world(room,Vector2(145,548)),40.0) and
			await _land_on(_world(room,Vector2(270,454)),35.0) and
			await _land_on(_world(room,Vector2(350,378)),35.0), "subida física por escalones y lente ya fijada"):
		return
	_check(await _walk(_world(room,Vector2(613,378)).x) and stage.collected_keys.has(2) and not hero.dead,
		"recoge llave final desde la galería sin atravesar piedra")
	_check(await _walk(_world(room,Vector2(480,378)).x,18.0) and bool(room.get("locked"))
		and room._upper.disabled and hero.position.x < _world(room,Vector2(room.WALL_X - 12.0,378)).x,
		"puede volver por la puerta fijada sin aplastamiento")



func _legacy_gallery() -> void:
	# La galería final de 3-1 conserva la llave histórica; además de la
	# puerta nueva, la cámara debe leer sus relevos de luz de suelo a
	# cornisa. Se resuelve usando la secuencia real de pedales.
	var rooms: Array = stage.get_meta(&"pyramid_mirrors", [])
	if not _check(not rooms.is_empty(), "galería histórica de tres relevos conservada"):
		return
	var room: Node2D = rooms.back()
	if not _check(room.has_method("camera_preview_points") and room.has_method("control_points")
			and bool(room.get("optical_enabled")), "galería declara puntos físicos de cámara"):
		return
	var controls: Array[Vector2] = room.call("control_points")
	var mirrors: Array[Vector2] = room.call("mirror_positions")
	var receivers: Array[Vector2] = room.call("receiver_positions")
	if not _check(controls.size() == 3 and mirrors.size() == 3 and receivers.size() == 3,
			"galería final tiene tres alturas de acción, tres espejos y receptores"):
		return
	await _place(_world(room,controls[0] - Vector2(70.0,0.0)))
	if not _check(await _walk(_world(room,controls[0]).x), "accede al primer pedal de la galería real"):
		return
	for i in 3:
		if i == 1:
			if not _check(await _land_on(_world(room,Vector2(185.0,526.0)),36.0)
					and await _land_on(_world(room,controls[i]),34.0), "pasa a la segunda luz por gradas físicas"):
				return
		elif i == 2:
			if not _check(await _land_on(_world(room,controls[i]),34.0),
					"pasa al selector alto con salto real"):
				return
		if not _check(await _walk(_world(room,controls[i]).x,18.0), "se coloca sobre el pedestal %d" % (i+1)):
			return
		var source: Vector2 = room.call("_source_at",i)
		var points: Array[Vector2] = room.call("camera_preview_points")
		_check(source in points and mirrors[i] in points and receivers[i] in points
			and controls[i] in points and _points_visible(room,[source,mirrors[i],receivers[i]])
			and _source_visible(room,source) and _hero_visible(),
			"fuente, espejo, receptor y cuerpo visibles en relevo %d" % (i+1))
		if i == 2:
			game._on_reward_unlocked("fern_vest")
			await _ticks(4)
			_check(game._ruins_puzzle_notice and _points_visible(room,[source,mirrors[i],receivers[i]])
				and _source_visible(room,source) and _hero_visible() and (game._reward_toast.visible or game._ruins_deferred_reward),
				"la fuente alta de la galería no se tapa con aviso temporal")
			await _capture("3-1-galeria-alta-aviso")
		_crouch(true)
		var changed := false
		for j in 80:
			await _ticks(1)
			if int(room.get("_pending")) == i or int(room.get("lit")) > i:
				changed = true
				break
		_crouch(false)
		for j in 100:
			await _ticks(1)
			if int(room.get("lit")) > i:
				break
		if not _check(changed and int(room.get("lit")) == i+1 and bool(room.receiver_hits[i]),
				"relevo %d acepta rayo físico tras agachado" % (i+1)):
			return
	for i in 70:
		await _ticks(1)
		if room._shutters[0].disabled:
			break
	_check(int(room.get("passage")) == 1 and room._shutters[0].disabled and not room._shutters[1].disabled,
		"solo se abre la hoja alta resuelta")
	_check(await _walk(_world(room,Vector2(613,378)).x,18.0) and stage.collected_keys.has(2) and not hero.dead,
		"llave histórica final alcanzada al cruzar el hueco físico")
	_check(await _walk(_world(room,Vector2(480,378)).x,18.0) and room._shutters[0].disabled
		and hero.position.x < _world(room,Vector2(room.WALL_X-12.0,378.0)).x and not hero.dead,
		"regreso seguro por galería de luz real")
