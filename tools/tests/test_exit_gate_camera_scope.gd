extends SceneTree
## Encuadre del portón (no un recorrido de campaña ni una prueba de victoria).
## Se colocan las 24 posturas para medir la composición real en viewport y
## control espejo, sin alterar la geometría. El giro final de Volcán sí usa
## mandos reales y mueve la cápsula sobre la calzada existente.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var scratch := "user://exit-gate-camera-%d" % OS.get_process_id()
var progress := LevelProgress.new(scratch + ".p")
var scene: Node2D
var stage: ForestStage
var hero: DiegoPlayer


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])


func _sample(count: int) -> void:
	for _i in count:
		await physics_frame
		await process_frame


func _viewport(width: int, height: int, mirror: bool) -> void:
	root.size = Vector2i(width, height)
	root.content_scale_size = root.size
	scene.settings.classic_touch = true
	scene.settings.legacy_touch_zones = false
	scene.settings.show_touch = true
	scene.settings.left_handed = mirror
	scene.settings.menu_reduced_motion = mirror
	scene._apply_settings()
	scene.touch.refresh()


func _load(id: String) -> void:
	var path := ForestAdventureCatalog.scene_for(id, progress)
	scene = (load(path) as PackedScene).instantiate()
	scene.collection_progress = CollectionProgress.new(scratch + ".c")
	root.add_child(scene)
	current_scene = scene
	stage = scene.stage
	hero = stage.player
	for e: ForestEnemy in stage.enemies:
		e.set_physics_process(false)
	# En la prueba de composición no se confunde una lesión o muerte del
	# héroe con un fallo de cámara. En la última prueba el héroe se mueve
	# realmente; no se deshabilitan sus colisiones con el escenario.
	hero.set_physics_process(false)
	await _sample(3)


func _retire() -> void:
	await CLEANUP.retire_scene(self, scene)
	scene = null
	stage = null
	hero = null


func _screen(world: Vector2) -> Vector2:
	return root.get_canvas_transform() * world


func _screen_rect(local: Rect2, node: Node2D) -> Rect2:
	return Rect2(_screen(node.to_global(local.position)), _screen(node.to_global(local.end)) - _screen(node.to_global(local.position)))


func _framing(label: String, compact: bool) -> void:
	var gate := stage.exit_door
	var camera: Camera2D = scene._camera
	camera.force_update_scroll()
	var bounds: Rect2 = gate.camera_bounds()
	var visual := _screen_rect(bounds, gate)
	var safe := root.get_visible_rect()
	var hud: Rect2 = scene._top_panel.get_global_rect()
	var action: Rect2 = scene.touch.control_rect(&"action")
	var jump: Rect2 = scene.touch.control_rect(&"jump")
	var hero_pos := _screen(hero.global_position)
	var hero_head := _screen(hero.global_position - Vector2(26.0, 110.0))
	var console := _screen(gate.terminal_socket_world(1))
	# La caja artística declarada incluye placa, consolas, marco, soportes
	# de decorado de la salida y topes. Intersectar la geometría visible,
	# no el tamaño del antiguo panel de 204px.
	_check(safe.grow(0.5).encloses(visual), label + ": arte completo en lienzo (" + str(visual) + ")")
	_check(visual.position.y >= hud.end.y - 0.5, label + ": corona por debajo del HUD")
	_check(safe.grow(0.5).has_point(hero_pos) and safe.grow(0.5).has_point(hero_head), label + ": Diego visible de cabeza a pies")
	_check(safe.has_point(console) and not action.has_point(console) and not jump.has_point(console), label + ": consola visible sin toque superpuesto")
	_check(not action.has_point(hero_pos) and not jump.has_point(hero_pos), label + ": pies fuera de los botones")
	if compact:
		var slot_px := 0.0
		var counter_px := 0.0
		var key_px := 0.0
		var cue_clear := false
		if is_instance_valid(gate.gate_art):
			var sockets: Array = gate.gate_art.get("_upper_sockets")
			var keys: Array = gate.gate_art.get("_upper_keys")
			var count_label := gate.gate_art.get("_count") as Label
			if sockets.size() == 3 and keys.size() == 3 and is_instance_valid(count_label):
				var socket: Sprite2D = sockets[0]
				var key: Sprite2D = keys[0]
				slot_px = socket.get_rect().size.x * absf(socket.global_scale.x) * camera.zoom.x
				key_px = key.get_rect().size.y * absf(key.global_scale.y) * camera.zoom.y
				counter_px = count_label.get_theme_font_size("font_size") * absf(count_label.scale.x) * camera.zoom.x
			cue_clear = not gate.gate_art.has_node("PistaDeAccion")
			if is_instance_valid(scene._gate_guide) and scene._gate_guide.visible:
				var guide: Rect2 = scene._gate_guide.get_global_rect()
				var face_area := Rect2(_screen(hero.global_position + Vector2(-20.0,-109.0)), Vector2(40.0,28.0) * camera.zoom)
				cue_clear = cue_clear and safe.encloses(guide) and not guide.intersects(face_area) \
					and not guide.intersects(hud) and not guide.intersects(action) and not guide.intersects(jump) and not guide.intersects(visual)
				if not cue_clear: print("DETALLE CONSEJO ",label," guía=",guide," cara=",face_area," arte=",visual)
		_check(slot_px >= 14.0 and counter_px >= 11.0 and key_px >= 14.0,
			label + ": ranuras %.1fpx, llaves %.1fpx, contador %.1fpx efectivos" % [slot_px,key_px,counter_px])
		_check(cue_clear, label + ": sin texto flotante; guía de 1-1 fuera de cara, puerta, HUD y controles")
		# Comprobar la fila real; una placa perfectamente encuadrada no
		# compensa que Pausa quede recortada fuera de la pantalla.
		var cards_fit := true
		for card: HudCounter in [scene._health_counter,scene._keys_card,scene._leaves_counter,scene._crystals_counter]:
			cards_fit = cards_fit and card.visible and card.value_label.visible and safe.grow(0.5).encloses(card.get_global_rect()) \
				and card.get_global_rect().grow(0.5).encloses(card.value_label.get_global_rect())
		_check(cards_fit and scene._key_counter.visible, label + ": cuatro estadísticas y llaves recogidas visibles")
		var buttons_fit := true
		var button_count := 0
		for button: Control in scene.touch.excluded_controls:
			if button.accessibility_name not in ["Pausa y opciones", "Colección y vestuario"]:
				continue # avisos/cuento también registran controles excluidos
			button_count += 1
			buttons_fit = buttons_fit and button.visible and safe.grow(0.5).encloses(button.get_global_rect()) \
				and button.size.x >= 48.0 and button.size.y >= 48.0
			if not safe.grow(0.5).encloses(button.get_global_rect()):
				print("DETALLE HUD ",label," ",button.accessibility_name," ",button.get_global_rect())
		_check(buttons_fit and button_count == 2, label + ": vestuario y Pausa enteros con blanco ≥48px")
	var actual := camera.get_screen_center_position()
	var canvas := root.get_canvas_transform().affine_inverse() * root.get_visible_rect().get_center()
	_check(actual.distance_to(canvas) <= 0.75 and actual.distance_to(Vector2(scene.backdrop.camera_x, scene.backdrop.camera_y)) <= 0.75,
		label + ": cámara efectiva, lienzo y fondo sincronizados")


func _place(world: Vector2) -> void:
	hero.global_position = world
	hero.velocity = Vector2.ZERO
	scene._camera_look_reset = true
	await _sample(12)


func _all_levels() -> void:
	for w in range(1, 9):
		for n in range(1, 4):
			root.size = Vector2i(1280,720)
			root.content_scale_size = root.size
			var id := "world_%02d_level_%02d" % [w,n]
			await _load(id)
			var gate := stage.exit_door
			_check(is_instance_valid(gate.gate_art) and gate.camera_bounds().size.y >= 235.0, id + ": arte final, no marcador antiguo")
			var g := gate.global_position
			_viewport(1280,720,false)
			await _place(g - Vector2(185,0))
			_framing(id + " 1280 llegada", false)
			_viewport(640,360,false)
			await _place(gate.approach_point_world(1))
			_framing(id + " 640 cierre normal", true)
			_viewport(640,360,true)
			await _place(gate.approach_point_world(1))
			_framing(id + " 640 cierre espejo", true)
			# Estado de cuadro posterior al vano, sin llamar a completar. La
			# prueba de cruce físico real está en su propia suite.
			await _place(g + Vector2(105,0))
			_framing(id + " 640 salida posterior", true)
			var before: Vector2 = scene._camera.zoom
			var pos: Vector2 = scene._camera.position
			paused = true
			await _sample(5)
			_check(before.is_equal_approx(scene._camera.zoom) and pos.is_equal_approx(scene._camera.position), id + ": pausa conserva la cámara")
			paused = false
			await _place(g - Vector2(1150,0))
			var base: Vector2 = scene._exit_gate_camera._base_zoom
			_check(not scene._exit_gate_camera._applied and scene._exit_gate_camera._blend <= 0.0001 and scene._camera.zoom.is_equal_approx(base),
				id + ": retirada fuera del portón retorna al zoom propio")
			_viewport(1280,720,false)
			await _sample(8)
			_check(scene._health_counter.custom_minimum_size.x == 108.0 \
				and scene._keys_card.value_label.get_theme_font_size("font_size") == 28 \
				and scene._wardrobe_button.custom_minimum_size.x == 100.0 and not scene._exit_gate_tiny_hud,
				id + ": al ampliar conserva tamaños históricos de HUD")
			await _retire()


func _real_turn() -> void:
	await _load("world_08_level_03")
	_viewport(640,360,true)
	var g := stage.exit_door.global_position
	hero.respawn(g - Vector2(890,0))
	hero.set_physics_process(true)
	await _sample(8)
	var base_zoom: float = scene._camera.zoom.x
	var previous_zoom := base_zoom
	var previous_screen := _screen(hero.global_position)
	var max_zoom_rate := 0.0
	var max_screen_rate := 0.0
	var max_error := 0.0
	var saw_close := false
	var reversed := false
	var samples := 0
	# Se empuja el mando real, no se asigna velocidad a Diego.
	Input.action_press("move_right")
	for i in 420:
		await process_frame
		var dt := maxf(0.001, scene.get_process_delta_time())
		var zoom: float = scene._camera.zoom.x
		var screen := _screen(hero.global_position)
		max_zoom_rate = maxf(max_zoom_rate, absf(zoom - previous_zoom) / dt)
		max_screen_rate = maxf(max_screen_rate, screen.distance_to(previous_screen) / dt)
		var center: Vector2 = scene._camera.get_screen_center_position()
		max_error = maxf(max_error, center.distance_to(Vector2(scene.backdrop.camera_x,scene.backdrop.camera_y)))
		previous_zoom = zoom
		previous_screen = screen
		samples += 1
		if hero.position.x > g.x - 270.0:
			saw_close = true
			Input.action_release("move_right")
			Input.action_press("move_left")
			break
	for i in 420:
		await process_frame
		var dt := maxf(0.001, scene.get_process_delta_time())
		var zoom: float = scene._camera.zoom.x
		var screen := _screen(hero.global_position)
		max_zoom_rate = maxf(max_zoom_rate, absf(zoom - previous_zoom) / dt)
		max_screen_rate = maxf(max_screen_rate, screen.distance_to(previous_screen) / dt)
		var center: Vector2 = scene._camera.get_screen_center_position()
		max_error = maxf(max_error, center.distance_to(Vector2(scene.backdrop.camera_x,scene.backdrop.camera_y)))
		previous_zoom = zoom
		previous_screen = screen
		samples += 1
		reversed = reversed or hero.velocity.x < -40.0
		if hero.position.x < g.x - 875.0:
			break
	Input.action_release("move_left")
	Input.action_release("move_right")
	await _sample(20)
	_check(saw_close and reversed and hero.global_position.x < g.x - 710.0 and not hero.dead,
		"8-3: entrada y regreso con movimiento físico, %d muestras" % samples)
	_check(max_zoom_rate < 1.8 and max_screen_rate < 980.0 and max_error < 0.75,
		"8-3: giro sin bloqueo/latigazo, escala %.3f/s, pantalla %.1fpx/s, fondo %.3fpx" % [max_zoom_rate,max_screen_rate,max_error])
	_check(is_equal_approx(scene._camera.zoom.x, base_zoom) and not scene._exit_gate_camera._applied,
		"8-3: al salir recupera zoom original sin cambiar tramo")
	await _retire()


func _run() -> void:
	if "--turn-only" not in OS.get_cmdline_user_args():
		await _all_levels()
	await _real_turn()
	await CLEANUP.flush(self)
	print("ENCUADRE PORTONES: %d comprobaciones, %d fallos" % [checks,failures])
	quit(int(failures > 0))
