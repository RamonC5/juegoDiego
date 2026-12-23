extends "res://tools/tests/test_forest_route.gd"
## Revisión adversarial de los tres mecanismos de docs/specs/gameplay/03-ruinas.md.
## Las escenas son las del catálogo real. Solo se coloca a Diego en suelo firme
## al preparar cada ensayo; giro, espera, cambios de lado, saltos y recuperación
## se realizan por gesto clásico normal/espejo y teclado. Fauna aislada para
## medir pura geometría y mecanismo; no se asigna invulnerabilidad de prueba.

const PROFILE := "user://ruinas-optical-stress-"
const MOVE_TOUCH := 31
const JUMP_TOUCH := 32
var _mirror := false
var _keyboard := false
var _moving := false
var _axis_value := 0.0
var _down_value := false
var _touch_origin := Vector2.ZERO
var _last_touch := Vector2.ZERO
var _profile := ""


func _run() -> void:
	root.size = Vector2i(1200, 540)
	root.content_scale_size = root.size
	_profile = PROFILE + str(OS.get_process_id()) + "-" + str(Time.get_ticks_usec())
	for phase in [1, 2, 3]:
		await _open(phase)
		match phase:
			1:
				await _stress_reflection()
				await _stress_gallery_low()
			2: await _stress_sand()
			3: await _stress_weight()
		await _close()
	for n in [1, 2, 3]:
		for suffix in ["", ".tmp", ".bak"]:
			var path: String = _profile + "-%d.collection" % n + suffix
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(path)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("RUINAS · ESTRÉS ÓPTICO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _open(phase: int) -> void:
	var id := "world_03_level_%02d" % phase
	var path := ForestAdventureCatalog.scene_for(id, LevelProgress.new(_profile + ".progress"))
	main = (load(path) as PackedScene).instantiate()
	main.collection_progress = CollectionProgress.new(_profile + "-%d.collection" % phase)
	root.add_child(main)
	current_scene = main
	stage = main.stage
	hero = stage.player
	_mirror = phase == 2
	_keyboard = phase == 3
	main.settings.classic_touch = true
	main.settings.legacy_touch_zones = false
	main.settings.left_handed = _mirror
	main.settings.show_touch = true
	main.settings.automatic_run = true
	main.settings.full_jump = true
	main.settings.gesture_scale = 1.0
	main._apply_settings()
	main.touch.refresh()
	_touch_origin = Vector2(900.0 if _mirror else 300.0, 310.0)
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	await step(6)
	check(stage.DEFINITION.level_id == id and stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2 and stage.authored_rest_positions().size() == 3,
		id + ": carga del catálogo real, tres llaves, dos faroles jugables y tres claros")
	check(hero.invulnerability == 0.0 and main.touch.control_rect(&"jump").size.x >= 48.0,
		id + ": sin protección artificial y Salto en región táctil propia")


func _close() -> void:
	_stop()
	# El tacto imperfecto hereda este cierre. Drenar audio con la
	# escena aún viva, sin reducir checks ni ignorar excepciones.
	await preload("res://tools/tests/audio_cleanup.gd").retire_scene(self, main)


func _place(at: Vector2) -> void:
	hero.respawn(at)
	await step(10)


func _touch(index: int, point: Vector2, value: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = value
	root.push_input(event, true)


func _drag(point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = MOVE_TOUCH
	event.position = point
	event.relative = point - _last_touch
	_last_touch = point
	root.push_input(event, true)


func _key(action: StringName, down: bool) -> void:
	for binding in InputMap.action_get_events(action):
		if binding is InputEventKey:
			var event := binding.duplicate() as InputEventKey
			event.pressed = down
			event.echo = false
			Input.parse_input_event(event)
			return


func _gesture(axis: float, down: bool = false) -> void:
	var desired := 0.0 if absf(axis) < 0.14 else clampf(axis, -1.0, 1.0)
	if _keyboard:
		var sign_value := signf(desired)
		if sign_value != _axis_value:
			if not is_zero_approx(_axis_value):
				_key(&"move_right" if _axis_value > 0 else &"move_left", false)
			if not is_zero_approx(sign_value):
				_key(&"move_right" if sign_value > 0 else &"move_left", true)
			_axis_value = sign_value
		if down != _down_value:
			_key(&"crouch", down)
			_down_value = down
		return
	if _moving and is_equal_approx(desired, _axis_value) and down == _down_value:
		return
	if _moving:
		_touch(MOVE_TOUCH, _last_touch, false)
	_moving = false
	_axis_value = desired
	_down_value = down
	if is_zero_approx(desired) and not down:
		return
	_last_touch = _touch_origin
	_touch(MOVE_TOUCH, _touch_origin, true)
	_moving = true
	var displacement := Vector2.ZERO
	if down:
		displacement.y = 80.0
		_drag(_touch_origin + displacement)
	if not is_zero_approx(desired):
		displacement.x = signf(desired) * maxf(15.0, 6.0 + pow(absf(desired), 1.0 / 0.82) * 43.0)
		_drag(_touch_origin + displacement)


func _jump(value: bool) -> void:
	if _keyboard:
		_key(&"jump", value)
	else:
		_touch(JUMP_TOUCH, main.touch.control_rect(&"jump").get_center(), value)


func _stop() -> void:
	_gesture(0.0, false)
	_jump(false)
	hero.controls.clear_virtual()


func _wait(seconds: float) -> void:
	var start := stage.seconds
	for frame in 2000:
		if hero.dead or stage.seconds - start >= seconds:
			return
		await step(1)


func _until(test: Callable, seconds: float, guide: Callable = Callable()) -> bool:
	var start := stage.seconds
	for frame in 2200:
		if test.call():
			return true
		if hero.dead or stage.seconds - start >= seconds:
			break
		if guide.is_valid():
			guide.call()
		await step(1)
	return test.call()


func _guide(goal: float) -> void:
	var error := goal - hero.position.x - hero.velocity.x * 0.09
	_gesture(clampf(error / 45.0, -0.91, 0.91) if absf(error) > 5.0 else 0.0)


func _walk(goal: float, seconds: float = 6.0) -> bool:
	var ok := await _until(func(): return absf(hero.position.x - goal) < 12.0 and absf(hero.velocity.x) < 35.0,
		seconds, func(): _guide(goal))
	_gesture(0.0)
	await step(5)
	return ok and not hero.dead and absf(hero.position.x - goal) < 18.0


func _jump_real(land: Vector2, second: bool = false) -> bool:
	for attempt in 2:
		if hero.dead or not hero.is_on_floor():
			return false
		if absf(hero.position.y - land.y) < 5.0 and absf(hero.position.x - land.x) < 25.0:
			return true
		var start := stage.seconds
		var jumped_twice := false
		_gesture(0.0)
		_jump(true)
		for frame in range(250):
			var elapsed := stage.seconds - start
			_guide(land.x)
			if elapsed > 0.12 and not jumped_twice:
				_jump(false)
			if second and not jumped_twice and elapsed > 0.33 and not hero.is_on_floor() and (absf(hero.position.x - land.x) > 40.0 or land.y < hero.position.y - 18.0):
				_jump(true)
				jumped_twice = true
			if jumped_twice and elapsed > 0.44:
				_jump(false)
			await step(1)
			if hero.dead or elapsed > 2.8:
				break
			if elapsed > 0.24 and hero.is_on_floor():
				break
		_stop()
		await step(5)
		if hero.is_on_floor() and absf(hero.position.y - land.y) < 6.0 and absf(hero.position.x - land.x) < 40.0:
			return true
	return false


func _press(seconds: float = 0.32) -> void:
	_gesture(0.0, true)
	await _wait(seconds)
	_gesture(0.0, false)
	await _wait(0.16)


func _pause_unchanged(snapshot: Callable) -> bool:
	var before: Variant = snapshot.call()
	main._toggle_pause()
	for i in 20:
		await process_frame
	var result: bool = paused and snapshot.call() == before
	main._resume_button.pressed.emit()
	await step(4)
	return result and not paused


func _lit_segment(paths: Array, at: Vector2) -> bool:
	for path in paths:
		if path is Dictionary and not bool(path.get("preview", false)) and Vector2(path.get("to", Vector2.INF)).distance_to(at) < 8.0:
			return true
	return false


func _stress_reflection() -> void:
	var station := stage.get_node_or_null("SunRuinsStation") as SunRuinsStation
	if not check(is_instance_valid(station) and bool(station.get("optical_enabled")), "3-1: primera puerta de reflejo óptico, no contador de pulsaciones"):
		return
	var plate: float = station.discs[0]
	var life := hero.health
	var start_time := stage.seconds
	await _place(Vector2(plate - 72.0, 600.0))
	if not check(await _walk(plate) and hero.is_on_floor(), "3-1: acercamiento real al primer mando en firme"):
		return
	var initial := int(station.get("orientation_index"))
	# Intentar atravesar ANTES de iluminar: el obstáculo no es un dibujo.
	_gesture(1.0)
	await _wait(0.82)
	_gesture(0.0)
	check(hero.position.x < station.shutter_x - 35.0 and hero.is_on_wall() and not station._barrier.disabled,
		"3-1: la puerta apagada impide realmente avanzar, sin daño ni apoyo falso")
	if not check(await _walk(plate), "3-1: puede retroceder del obturador cerrado hasta su mando"):
		return
	await _press(0.10)
	check(int(station.get("orientation_index")) == initial and not station.is_open and not station._barrier.disabled,
		"3-1: una presión demasiado breve no cuenta ni elimina el obturador")
	var visited: Array[int] = [initial]
	var receiver: Vector2 = station.call("receiver_center")
	var required := int(station.get("required_orientation"))
	check(not bool(station.get("receiver_lit")) and not _lit_segment(station.get("beam_paths"), receiver),
		"3-1: orientación inicial errónea no lleva haz estable al receptor")
	for attempt in 2:
		var old := int(station.get("orientation_index"))
		_gesture(0.0, true)
		var turning := await _until(func(): return int(station.get("orientation_index")) != old, 1.2)
		_gesture(0.0, false)
		if not check(turning, "3-1: giro real del espejo con abajo sostenido y suelto"):
			return
		if attempt == 0:
			check((station.get("beam_paths") as Array).any(func(path): return bool(path.get("preview", false))) and not station.is_open,
				"3-1: el giro anticipa un segundo tramo que aún no abre la puerta")
			check(await _pause_unchanged(func(): return [station.get("angle"), station.get("orientation_index"), station.get("receiver_lit"), station.is_open]),
				"3-1: pausa en plena rotación conserva ángulo, trayecto y puerta")
		await _wait(0.55)
		var orientation := int(station.get("orientation_index"))
		visited.append(orientation)
		if orientation != required:
			check(not bool(station.get("receiver_lit")) and not station.is_open and not station._barrier.disabled and not _lit_segment(station.get("beam_paths"), receiver),
				"3-1: otra orientación errónea no atraviesa el receptor ni la puerta")
	check(visited.size() == 3 and visited.duplicate().all(func(i): return i in [0,1,2]) and visited[0] != visited[1] and visited[1] != visited[2] and visited[0] != visited[2],
		"3-1: las tres orientaciones se ensayan sin escribir estado")
	if not check(int(station.get("orientation_index")) == required and bool(station.get("receiver_lit")) and _lit_segment(station.get("beam_paths"), receiver),
		"3-1: el único acierto ilumina el mismo receptor físico"):
		return
	var matched := [true]
	var partial := [false]
	var inspect_door := func():
		if station.is_open and not station._barrier.disabled:
			var remaining := (station._barrier.shape as RectangleShape2D).size.y
			partial[0] = partial[0] or remaining < station.FLOOR_Y - station.DOOR_TOP - 2.0
			matched[0] = matched[0] and absf(remaining - (station.FLOOR_Y-station.DOOR_TOP) * (1.0-smoothstep(0.0,1.0,station._opening))) < 1.0
	if not check(await _until(func(): return station.is_open and station._barrier.disabled, 2.0, inspect_door),
		"3-1: apertura visual completa y paso físico"):
		return
	check(partial[0] and matched[0], "3-1: durante recogida, el cuerpo de piedra conserva exactamente su altura dibujada")
	var right := station.shutter_x + 90.0
	if not check(await _walk(right) and hero.health == life, "3-1: atraviesa la puerta por contacto real"):
		return
	await _press()
	await _wait(0.52)
	check(station.is_open and station._barrier.disabled, "3-1: rectificar desde el otro lado no cierra el paso resuelto")
	check(await _walk(plate) and hero.health == life and hero.invulnerability == 0.0, "3-1: vuelve físicamente por el hueco sin daño")
	print("ESTRES 3-1 %.2fs simulados, salud %d a %d" % [stage.seconds-start_time, life, hero.health])


func _stairs_match(room: Node2D) -> bool:
	# El recorte de cada losa visual en la nueva galería debe ser el
	# mismo recorte de colisión, tanto al desplegar como al recoger.
	var risers: Array = room.RISERS
	var stairs: Array = room.get("_stairs")
	for i in risers.size():
		var width: float = Rect2(risers[i]).size.x * float(room.call("_stair_reveal", i))
		var slab := stairs[i] as CollisionShape2D
		var shape := slab.shape as RectangleShape2D
		# La forma almacenada antes del primer despliegue no colisiona;
		# un slab deshabilitado y de ancho visible cero no crea suelo.
		if slab.disabled and width < 1.0:
			continue
		if absf(shape.size.x - maxf(width, 0.1)) > 1.0 or absf(slab.position.x - (Rect2(risers[i]).end.x - width * 0.5)) > 1.0:
			return false
	return true


func _stress_gallery_low() -> void:
	var room: Node2D
	for candidate in stage.get_meta(&"pyramid_mirrors", []):
		if candidate.get("allows_low"):
			room = candidate
			break
	if not check(is_instance_valid(room) and bool(room.get("optical_enabled")), "3-1: la galería de elección también utiliza reflejos reales"):
		return
	var x := room.position.x
	var plates: Array = room.get("_plate_data")
	var selector := int(room.get("_selector_start"))
	var life := hero.health
	await _place(room.to_global(Vector2(plates[0]) - Vector2(70,0)))
	if not check(await _walk(x + Vector2(plates[0]).x) and hero.is_on_floor(), "3-1: llega al relevo desde apoyo real"):
		return
	await _press(0.06)
	check(int(room.get("lit")) == 0 and int(room.get("passage")) == 0 and (room.get("_stairs") as Array).all(func(slab): return slab.disabled),
		"3-1: pulsación breve en la galería no materializa ni abre escalones")
	_gesture(0.0, true)
	if not check(await _until(func(): return int(room.get("_pending")) == 0 or int(room.get("lit")) == 1, 0.8), "3-1: giro real del primer relé"):
		return
	_gesture(0.0, false)
	var deploying := [true]
	var partial := [false]
	check(await _until(func(): return float(room.get("_deploy")) >= 0.999, 2.4,
		func():
			deploying[0] = deploying[0] and _stairs_match(room)
			partial[0] = partial[0] or (float(room.get("_deploy")) > 0.0 and float(room.get("_deploy")) < 0.99)),
		"3-1: el relé descubre los tres peldaños por movimiento físico")
	check(partial[0] and deploying[0] and int(room.get("lit")) == 1 and bool((room.get("receiver_hits") as Array)[0]),
		"3-1: apoyo parcial coincide con el relieve iluminado mientras se despliega")
	var mirrors: Array = room.call("mirror_positions")
	var receivers: Array = room.call("receiver_positions")
	var bounds: Rect2 = room.LIGHT_BOUNDS
	check((room.get("beam_paths") as Array).all(func(path): return bounds.grow(0.5).has_point(Vector2(path.from)) and bounds.grow(0.5).has_point(Vector2(path.to)))
		and _lit_segment(room.get("beam_paths"), receivers[0]) and mirrors.size() == plates.size(),
		"3-1: rayos acotados al recinto, no atraviesan paredes o salen al decorado")
	if not check(await _jump_real(room.to_global(Vector2(185,526))) and await _jump_real(room.to_global(Vector2(283,452))) and await _jump_real(room.to_global(plates[selector + 1])),
		"3-1: alcanza el selector del rombo bajo por peldaños reales"):
		return
	await step(12)
	var source: Vector2 = room.call("_source_at", selector + 1)
	var points: Array = room.call("camera_preview_points")
	check(points.has(source) and points.has(mirrors[selector+1]) and points.has(receivers[selector+1]) and bool(main.get("_ruins_puzzle_notice")),
		"3-1: la cámara y avisos laterales reconocen fuente, lente y receptor de la alternativa concreta")
	var source_screen := stage.get_global_transform_with_canvas() * room.to_global(source)
	var receptor_screen := stage.get_global_transform_with_canvas() * room.to_global(receivers[selector+1])
	check(root.get_visible_rect().grow(-6).has_point(source_screen) and root.get_visible_rect().grow(-6).has_point(receptor_screen)
		and not main._top_panel.get_global_rect().has_point(source_screen) and not main._top_panel.get_global_rect().has_point(receptor_screen),
		"3-1: antes de escoger se leen juntos fuente alta y receptor en el campo útil")
	_gesture(0.0, true)
	if not check(await _until(func(): return int(room.get("passage")) == room.OPEN_LOW or int(room.get("_pending")) == selector+1, 0.8),
		"3-1: elige el desvío bajo con el mando físico, no un índice"):
		return
	_gesture(0.0, false)
	var retracting := [true]
	var moving := [false]
	if not check(await _until(func(): return float(room.get("_deploy")) < 0.001 and int(room.get("passage")) == room.OPEN_LOW and (room.get("_shutters") as Array)[1].disabled, 2.3,
		func():
			retracting[0] = retracting[0] and _stairs_match(room)
			moving[0] = moving[0] or (float(room.get("_deploy")) > 0.0 and float(room.get("_deploy")) < 0.99)),
		"3-1: recogida del escalón y abertura baja sincronizan dibujo y colisión"):
		return
	check(retracting[0] and moving[0] and await _until(func(): return hero.is_on_floor() and absf(hero.position.y - 600.0) < 6.0, 2.0) and hero.health == life,
		"3-1: al escoger el paso bajo, la caída desde el selector llega a suelo firme sin aplastamiento")
	check((room.get("_shutters") as Array)[0].disabled == false and (room.get("_shutters") as Array)[1].disabled,
		"3-1: solo abre la hoja elegida; no cruza la piedra cerrada de arriba")
	var hits: Array = room.get("receiver_hits")
	check(hits[selector+1] and not hits[0] and not hits[selector] and _lit_segment(room.get("beam_paths"), receivers[selector+1]),
		"3-1: el desvío bajo alimenta solo su relé; la antigua escalera retraída ya no aparece iluminada")
	_gesture(1.0)
	await _wait(0.65)
	_gesture(0.0)
	check(hero.position.x < x + room.WALL_X and hero.is_on_wall() and hero.health == life, "3-1: el arco bajo bloquea realmente la postura de pie")
	_gesture(1.0, true)
	if not check(await _until(func(): return hero.position.x > x + 525.0 and hero.is_on_floor(), 2.4), "3-1: cruza agachado hasta el interior del arco"):
		return
	_gesture(0.0, false)
	await _wait(0.18)
	check(hero.crouching and not hero.can_stand() and hero.health == life,
		"3-1: soltar abajo dentro del arco no permite ponerse de pie ni incrustarse")
	_gesture(1.0)
	if not check(await _until(func(): return hero.position.x > x + 595.0 and hero.is_on_floor(), 2.6), "3-1: sale por el lado de la llave sin gesto nuevo"):
		return
	_gesture(0.0)
	await step(6)
	check(hero.can_stand() and not hero.crouching and hero.health == life, "3-1: recupera postura al salir, sin daño ni bloqueo")
	_gesture(-1.0, true)
	if not check(await _until(func(): return hero.position.x < x + 445.0 and hero.is_on_floor(), 3.4), "3-1: volver por el mismo paso bajo sigue siendo alcanzable"):
		return
	_gesture(1.0, true)
	if not check(await _until(func(): return hero.position.x > x + 600.0 and hero.is_on_floor(), 3.5), "3-1: tras volver, puede cruzar otra vez hacia la llave sin rearmar"):
		return
	_gesture(0.0)
	if not await _walk(x + 798.0):
		check(false, "3-1: alcanza el extremo de la escalera de retorno")
		return
	if not check(await _jump_real(room.to_global(Vector2(798,526))) and await _jump_real(room.to_global(Vector2(704,452))) and await _jump_real(room.to_global(Vector2(613,378))),
		"3-1: la escalera del lado de salida permite alcanzar la llave por ruta baja"):
		return
	check(stage.collected_keys.has(1) and not stage.exit_door.is_open and hero.health == life,
		"3-1: la elección baja no evita la segunda llave ni desbloquea sin las otras")


func _stress_sand() -> void:
	var room := stage.get_meta(&"ruins_sand_decision", null) as Node2D
	if not check(is_instance_valid(room), "3-2: cámara de arena óptica en la ruta real"):
		return
	var points: Array = room.call("control_points")
	if not check(points.size() >= 3, "3-2: mandos de nicho, suelo y retorno"):
		return
	var niche: Vector2 = room.to_global(points[0])
	var selector: Vector2 = room.to_global(points[1])
	var rear: Vector2 = room.to_global(points[2])
	var health := hero.health
	var start_time := stage.seconds
	await _place(room.position + Vector2(90.0, 600.0))
	if not check(await _jump_real(niche) and hero.is_on_floor(), "3-2: toque de salto espejo alcanza el nicho con apoyo físico"):
		return
	var warned := await _until(func(): return float(room.get("warning_remaining")) > 0.15, 12.0)
	if not check(warned, "3-2: esperar desde el nicho revela el aviso físico de derrame"):
		return
	check(await _pause_unchanged(func(): return [room.get("sand_cover"), room.get("next_spill"), room.get("warning_remaining"), room.get("selected_route")]),
		"3-2: pausa en el aviso congela la arena y el siguiente derrame")
	var before := int(room.get("next_spill"))
	check(await _until(func(): return room.call("is_blocked", before), 9.0) and hero.is_on_floor() and hero.health == health,
		"3-2: el derrame anunciado tapa su reflector mientras Diego descansa sin daño")
	# Entrar tarde: intentar dirigir al reflector que aún está libre pero
	# que anuncia su derrame. Si el tramo se interrumpe antes del tiempo
	# estable no puede abrir, incluso si se llegó a ver luz en el símbolo.
	if not check(await _until(func(): return int(room.get("next_spill")) == 0 and not bool(room.call("is_blocked",0)) and float(room.get("warning_remaining")) > 0.56 and float(room.get("warning_remaining")) < 0.78, 14.0),
		"3-2: espera al aviso tardío de la otra lente todavía libre"):
		return
	_gesture(0.0, true)
	if not check(await _until(func(): return int(room.get("selected_route")) == 0, 0.60), "3-2: elige esa ruta durante el aviso tardío"):
		return
	_gesture(0.0, false)
	var saw_light := bool(room.get("receiver_lit"))
	var max_charge := 0.0
	var closed := true
	var begin := stage.seconds
	while stage.seconds - begin < 3.2 and not bool(room.call("is_blocked",0)) and not hero.dead:
		await step(1)
		saw_light = saw_light or bool(room.get("receiver_lit"))
		max_charge = maxf(max_charge, float(room.get("_light_hold")))
		closed = closed and int(room.get("passage")) != 1
	check(saw_light and max_charge > 0.0 and max_charge < float(room.LIGHT_HOLD) and closed,
		"3-2: la luz breve de la ruta que escogió tarde (%.2fs) no completa la recepción" % max_charge)
	if not check(await _until(func(): return bool(room.call("is_blocked",0)) and not bool(room.call("is_blocked",1)), 4.0),
		"3-2: aparece fase de dos reflectores opuestos, 0 cubierto, 1 libre"):
		return
	await step(2)
	var selected := int(room.get("selected_route"))
	var sand_trace: bool = (room.get("beam_paths") as Array).any(func(path): return not bool(path.get("preview",false)) and str(path.get("kind")) == "sand" and int(path.get("hit",-2)) == -1)
	if not check(selected == 0 and bool(room.call("is_blocked", 0)) and sand_trace and not bool(room.get("receiver_lit")) and int(room.get("passage")) != 1,
		"3-2: la traza real del reflector cubierto termina en arena, no ilumina ni abre"):
		print("Arena selector ",selected," cobertura ",room.get("sand_cover")," receptor ",room.get("receiver_lit")," traza ",room.get("beam_paths"))
		return
	if not check(await _walk(room.position.x - 12.0) and await _until(func(): return absf(hero.position.y - 600.0) < 6.0 and hero.is_on_floor(), 1.5) and await _walk(selector.x) and absf(hero.position.y - selector.y) < 6.0 and hero.is_on_floor(),
		"3-2: desciende del nicho al mando del otro lado sin traslado"):
		return
	await _press()
	await _wait(0.50)
	check(int(room.get("selected_route")) == 1, "3-2: rectifica la selección con el mismo gesto en la otra posición")
	if not check(await _until(func(): return int(room.get("passage")) == 1 and (room.get("_upper") as CollisionShape2D).disabled, 18.0),
		"3-2: el haz libre abre la galería real"):
		return
	# El acceso alto se mantiene independiente de la fase de arena.
	# Las bandejas siguen moviéndose tras el enclavamiento: no basta con
	# comprobar la altura histórica de una repisa inmóvil.
	if not check(await _ascend(room), "3-2: alcanza suelo de la galería por sus apoyos físicos"):
		return
	if not check(await _walk(rear.x) and absf(hero.position.y - rear.y) < 6.0, "3-2: cruza hasta el mando de retorno al otro lado de la puerta"):
		return
	var old := int(room.get("selected_route"))
	await _press()
	await _wait(0.55)
	check(int(room.get("selected_route")) != old and (room.get("_upper") as CollisionShape2D).disabled,
		"3-2: desde la salida puede rectificar sin reactivar la piedra")
	check(await _walk(room.position.x + 470.0) and absf(hero.position.y - 378.0) < 6.0 and hero.health == health and not hero.dead,
		"3-2: la galería deja volver durante alternancia de arena sin atrapamiento")
	print("ESTRES 3-2 %.2fs simulados, salud %d a %d" % [stage.seconds-start_time, health, hero.health])


func _ascend(room: Node2D) -> bool:
	if int(room.get("phase")) == 3:
		# La losa fija termina físicamente a y378 y puede recibir el salto
		# que sobrevuela la repisa intermedia. Exigir su contacto real.
		var first := room.to_global(Vector2(170, 548))
		var lift: AnimatableBody2D = room.get("_lift")
		if not await _walk(first.x) or not await _jump_real(first):
			return false
		if not await _jump_real(lift.global_position, true) or not rides_floor(lift):
			print("No toca elevador: ",hero.position," / ",lift.global_position)
			return false
		return await _walk(room.position.x + 465.0) and absf(hero.position.y - 378.0) < 6.0 and hero.is_on_floor()
	# Desde el mando del suelo, probar ambos apoyos móviles reales con
	# un dedo de dirección y otro de Salto; sin recolocar a Diego, fijar
	# el reloj de arena ni considerar válido un salto que evita la losa.
	var trays: Array = room.get("_sand_trays")
	if not await _walk(room.position.x + 185.0):
		return false
	if not check(await _jump_live_tray(trays[0], -45.0), "3-2: el primer apoyo de arena móvil recibe el salto en su superficie real"):
		return false
	if not check(await _jump_live_tray(trays[1], -20.0), "3-2: el segundo apoyo de arena móvil recibe el salto desde la primera bandeja"):
		return false
	return await _jump_real(room.to_global(Vector2(397,378)), true)


func _jump_live_tray(tray: AnimatableBody2D, offset: float) -> bool:
	if not is_instance_valid(tray):
		return false
	for attempt in 4:
		if hero.dead or not hero.is_on_floor():
			return false
		if rides_floor(tray) and absf(hero.position.y-tray.global_position.y) < 4.0:
			return true
		_gesture(0.0)
		_jump(true)
		var start := stage.seconds
		var air := false
		for tick in 220:
			var elapsed := stage.seconds - start
			_guide(tray.global_position.x + offset)
			if elapsed > 0.18:
				_jump(false)
			await step(1)
			if hero.dead:
				break
			air = air or not hero.is_on_floor()
			if air and hero.is_on_floor() and elapsed > 0.22:
				break
			if elapsed > 2.8:
				break
		_stop()
		await step(2)
		if rides_floor(tray) and absf(hero.position.y-tray.global_position.y) < 4.0:
			return true
	print("No se alcanzó bandeja real ",tray.global_position," pie ",hero.position)
	return false

func _orient(room: Node2D, control: int, target: int) -> bool:
	var points: Array = room.call("control_points")
	var at: Vector2 = room.to_global(points[control])
	if not await _walk(at.x) or absf(hero.position.y - at.y) > 6.0:
		return false
	for attempt in 3:
		if int(room.call("orientation", control)) == target:
			return true
		await _press()
		await _wait(0.40)
	return int(room.call("orientation", control)) == target


func _weight(room: Node2D, until: Callable, timeout: float = 3.2) -> bool:
	var points: Array = room.call("control_points")
	var at: Vector2 = room.to_global(points[2])
	if not await _walk(at.x) or absf(hero.position.y - at.y) > 6.0:
		return false
	_gesture(0.0, true)
	return await _until(until, timeout)


func _stress_weight() -> void:
	var room := stage.get_meta(&"ruins_weight_ascent", null) as Node2D
	if not check(is_instance_valid(room), "3-3: cámara de doble alineación del contrapeso real"):
		return
	var health := hero.health
	var start_time := stage.seconds
	var points: Array = room.call("control_points")
	var required_lower := int(room.call("required_orientation", 0))
	var required_upper := int(room.call("required_orientation", 1))
	# Contacto inicial con el farol verdadero; prepara el caso sin escribir
	# checkpoint_active ni respawn_position. El reintento posterior sí
	# tendrá que llegar por la caída y el botón del menú.
	var checkpoint := stage.checkpoint_positions()[1]
	await _place(checkpoint)
	if not check(stage.active_checkpoint_index == 1 and stage.respawn_position == checkpoint + Vector2(55,0),
		"3-3: contacto real con el segundo farol activa su posición de retorno"):
		return
	await _place(room.position + Vector2(50.0, 600.0))
	if not check(await _weight(room, func(): return float(room.get("lift_fraction")) > 0.42), "3-3: mantener abajo eleva físicamente la lente"):
		return
	var lift: AnimatableBody2D = room.get("_lift")
	var raised := lift.position
	_gesture(0.0, false)
	if not check(await _until(func(): return float(room.get("lift_fraction")) < 0.03, 3.2) and lift.position.distance_to(raised) > 20.0,
		"3-3: soltar demasiado pronto hace caer la lente real, no continúa por reloj"):
		return
	check(not bool(room.get("locked")) and int(room.get("passage")) != 1 and not (room.get("_upper") as CollisionShape2D).disabled,
		"3-3: peso incompleto no fija ni abre la galería")
	# Puede intentar subir antes del cierre, sin arrancar ningún apoyo ni
	# obligarle a morir para corregir. La puerta continúa físicamente cerrada.
	if not check(await _jump_real(lift.global_position) and rides_floor(lift),
		"3-3: después de soltar temprano, puede abordar la lente recuperada a su cota inferior"):
		return
	var upper := room.to_global(Vector2(461,378))
	if not check(await _jump_real(upper, true), "3-3: un salto temprano permite inspeccionar la entrada alta cerrada"):
		return
	_gesture(1.0)
	await _wait(0.75)
	_gesture(0.0)
	check(hero.position.x < room.position.x + 510.0 and hero.is_on_wall() and not (room.get("_upper") as CollisionShape2D).disabled and hero.health == health,
		"3-3: no puede evitar el doble cierre por un salto; la puerta no se le incrusta")
	if not check(await _walk(room.position.x + 90.0) and await _until(func(): return hero.is_on_floor() and absf(hero.position.y - 600.0) < 6.0, 1.8),
		"3-3: se retira de la entrada cerrada y vuelve al mando inferior"):
		return
	if not check(await _orient(room, 0, required_lower) and await _orient(room, 1, (required_upper + 1) % 3),
		"3-3: prepara deliberadamente un haz correcto y el otro erróneo"):
		return
	if not check(await _weight(room, func(): return float(room.get("lift_fraction")) >= 0.97, 3.5), "3-3: eleva con solo un espejo bien orientado"):
		return
	await _wait(0.6)
	var hits: Array = room.get("receiver_hits")
	check(bool(hits[0]) and not bool(hits[1]) and not bool(room.get("locked")) and int(room.get("passage")) != 1,
		"3-3: solo el receptor inferior no basta para fijar")
	_gesture(0.0, false)
	await _until(func(): return float(room.get("lift_fraction")) < 0.03, 3.2)
	# También probar la tercera orientación superior, con la inferior válida.
	if not check(await _orient(room, 1, (required_upper + 2) % 3) and await _weight(room, func(): return float(room.get("lift_fraction")) >= 0.97, 3.5),
		"3-3: ensaya la tercera orientación superior a altura completa"):
		return
	await _wait(0.6)
	hits = room.get("receiver_hits")
	check(bool(hits[0]) and not bool(hits[1]) and not bool(room.get("locked")) and int(room.get("passage")) != 1,
		"3-3: la tercera orientación superior no fija aun con el inferior correcto")
	_gesture(0.0, false)
	await _until(func(): return float(room.get("lift_fraction")) < 0.03, 3.2)
	if not check(await _orient(room, 0, (required_lower + 1) % 3) and await _orient(room, 1, required_upper),
		"3-3: invierte la orientación: solo la lente superior correcta"):
		return
	if not check(await _weight(room, func(): return float(room.get("lift_fraction")) >= 0.97, 3.5), "3-3: repite peso con el otro haz individual"):
		return
	await _wait(0.6)
	hits = room.get("receiver_hits")
	check(not bool(hits[0]) and bool(hits[1]) and not bool(room.get("locked")) and int(room.get("passage")) != 1,
		"3-3: solo el receptor superior tampoco abre")
	_gesture(0.0, false)
	await _until(func(): return float(room.get("lift_fraction")) < 0.03, 3.2)
	# También probar la tercera orientación inferior, con la superior válida.
	if not check(await _orient(room, 0, (required_lower + 2) % 3) and await _weight(room, func(): return float(room.get("lift_fraction")) >= 0.97, 3.5),
		"3-3: ensaya la tercera orientación inferior a altura completa"):
		return
	await _wait(0.6)
	hits = room.get("receiver_hits")
	check(not bool(hits[0]) and bool(hits[1]) and not bool(room.get("locked")) and int(room.get("passage")) != 1,
		"3-3: la tercera orientación inferior no fija aun con el superior correcto")
	_gesture(0.0, false)
	await _until(func(): return float(room.get("lift_fraction")) < 0.03, 3.2)
	if not check(await _orient(room, 0, required_lower), "3-3: coloca ambos espejos en la orientación válida con mandos reales"):
		return
	if not check(await _weight(room, func(): return (room.get("receiver_hits") as Array).all(func(hit): return bool(hit)), 3.5),
		"3-3: ambos haces coinciden simultáneamente al elevar la lente"):
		return
	check(not bool(room.get("locked")) and int(room.get("passage")) != 1,
		"3-3: ver dos haces un instante aún no equivale a fijación")
	_gesture(0.0, false)
	check(await _until(func(): return float(room.get("lift_fraction")) < 0.03, 3.2) and not bool(room.get("locked")),
		"3-3: soltar incluso tras ver dos luces, antes de enclavar, permite corregir y reintentar")
	if not check(await _weight(room, func(): return bool(room.get("locked")), 5.0), "3-3: presión completa fija ambos haces"):
		return
	_gesture(0.0, false)
	await _wait(0.65)
	check(float(room.get("lift_fraction")) >= 0.97 and lift.position.y < raised.y and bool(room.get("locked"))
		and int(room.get("passage")) == 1 and (room.get("_upper") as CollisionShape2D).disabled,
		"3-3: la fijación correcta conserva altura y apertura después de soltar")
	if not check(await _ascend(room), "3-3: asciende por los apoyos reales con la alineación fijada"):
		return
	var key: LevelKey = stage.level_keys[2]
	check(await _walk(key.position.x) and stage.collected_keys.has(2) and not stage.exit_door.is_open,
		"3-3: recoge la llave del último templo; las otras dos siguen siendo necesarias")
	check(await _walk(room.position.x + 470.0) and absf(hero.position.y - 378.0) < 6.0 and hero.health == health and hero.invulnerability == 0.0,
		"3-3: tras éxito conserva recorrido inverso sin daño ni aplastamiento")

	print("ESTRES 3-3 %.2fs simulados hasta la llave y vuelta, salud %d a %d" % [stage.seconds-start_time, health, hero.health])
	# Regreso real a la orilla del foso anterior y caída deliberada. Nada
	# se recoloca desde el inicio de la maniobra. La llave y premios del
	# intento sobreviven al botón Volver al farol, el cierre se rearma.
	var preserved: Array[String] = []
	for item in stage.collectibles:
		if item.taken and main.collection_progress.has_item(item.persistent_id):
			preserved.append(str(item.persistent_id))
	var gap_right := 40000.0
	if not check(await _walk(gap_right + 50.0, 10.0) and await _until(func(): return hero.is_on_floor() and absf(hero.position.y - 600.0) < 6.0, 1.8),
		"3-3: desciende a la bancada del pozo anterior sin recolocar a Diego"):
		return
	var ferry: ForestMovingPlatform
	for platform in stage.moving_platforms:
		if minf(platform.definition.start_position.x, platform.definition.end_position.x) > gap_right - 1080.0 and maxf(platform.definition.start_position.x, platform.definition.end_position.x) < gap_right:
			ferry = platform
			break
	if not check(is_instance_valid(ferry) and await _until(func(): return ferry.global_position.x < gap_right - 420.0, 12.0),
		"3-3: espera a que el transporte real deje libre el barranco"):
		return
	_gesture(-1.0)
	await _until(func(): return hero.dead, 3.2)
	_stop()
	await step(80)
	if not check(hero.dead and paused and main._menu.visible and main._resume_button.text == "Volver al farol", "3-3: una caída física abre el menú real de reintento"):
		return
	var resume_at: Vector2 = main._resume_button.get_global_rect().get_center()
	_touch(33, resume_at, true)
	_touch(33, resume_at, false)
	await step(10)
	check(not hero.dead and not paused and hero.position.distance_to(checkpoint + Vector2(55,0)) < 8.0,
		"3-3: toque real de Volver al farol devuelve control en el guardado activo")
	check(stage.collected_keys.has(2) and stage.level_keys[2].taken and not stage.exit_door.is_open,
		"3-3: conserva la llave verdadera anterior sin abrir por sí sola la salida")
	check(not bool(room.get("locked")) and int(room.get("passage")) == 0 and is_zero_approx(float(room.get("lift_fraction"))) and not (room.get("_upper") as CollisionShape2D).disabled,
		"3-3: rearma el contrapeso y collider posterior al farol, no bloquea la siguiente tentativa")
	var reloaded := CollectionProgress.new(main.collection_progress.path)
	check(not preserved.is_empty() and preserved.all(func(id: String): return reloaded.has_item(id)), "3-3: conserva %d premios de IDs históricos al recargar el perfil" % preserved.size())
