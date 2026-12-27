extends SceneTree
## Encuadre del destino con el lienzo real y controles clásicos táctiles.
## Las posiciones iniciales aíslan la aproximación a la cubierta; después no
## se impone velocidad, posición, fase del viento ni transformación de cámara.

class Observer extends Node:
	signal sampled
	func _process(_delta: float) -> void:
		sampled.emit()

var observer: Observer
var game: Node2D
var hero: DiegoPlayer
var stage: ForestStage
var flight: Node2D
var thumb: Vector2
var thumb_position: Vector2
var jump_position: Vector2
var checks := 0
var failures := 0
var scratch := "user://sky-camera-%d" % OS.get_process_id()
var capture_path := ""
var captured := false

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])

func _run() -> void:
	observer = Observer.new()
	observer.process_mode = Node.PROCESS_MODE_ALWAYS
	observer.process_priority = 100
	root.add_child(observer)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			capture_path = arg.trim_prefix("--capture=")
	for phase in [1, 2, 3]:
		await _load(phase)
		if phase == 1 and not capture_path.is_empty():
			# Captura consistente tras haber leído el primer mensaje de
			# historia y colección, al esperar con controles reales.
			_setup(false, Vector2i(1280,720))
			_touch(0,thumb,true)
			_drag(1.0)
			await _ticks(0.86)
			_stop()
			await _ticks(12.0)
		for mirror in [false, true]:
			_setup(mirror, Vector2i(1280,720) if not mirror else Vector2i(1200,540))
			await _bank(phase, 1.0 if not mirror else -1.0)
			await _reset_and_pause("7-%d %s" % [phase, "espejo" if mirror else "normal"])
		if phase == 1 and "precision_shelves" in flight:
			_setup(true, Vector2i(1200,540))
			await _precision_port()
		if phase == 2:
			_setup(true, Vector2i(1200,540))
			await _relay()
		if phase >= 2 and "rescue_sails" in flight:
			_setup(true, Vector2i(1200,540))
			for index: int in flight.rescue_sails:
				await _rescue_port(phase,index)
		if phase == 3:
			_setup(false, Vector2i(1200,540))
			await _recovery()
			_setup(false, Vector2i(640,360))
			await _small_view()
		await _free()
	for suffix in [".p", ".p.bak", ".p.tmp", ".c", ".c.bak", ".c.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("VISTA DE ATERRIZAJES CIELO: %d comprobaciones, %d fallos." % [checks,failures])
	quit(int(failures != 0))

func _load(phase: int) -> void:
	var id := "world_07_level_%02d" % phase
	var path := ForestAdventureCatalog.scene_for(id, LevelProgress.new(scratch + ".p"))
	game = (load(path) as PackedScene).instantiate()
	game.collection_progress = CollectionProgress.new(scratch + ".c")
	root.add_child(game)
	current_scene = game
	hero = game.player
	stage = game.stage
	flight = stage.get_node("SkyFlightCourse")
	# Aislar el encuadre del azar de contacto con la fauna; los apoyos,
	# obstáculos, corrientes, control y colisiones del terreno son reales.
	for enemy in stage.enemies:
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
		enemy.set_physics_process(false)
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	await _ticks(0.1)

func _free() -> void:
	game.touch.release_all()
	game.process_mode = Node.PROCESS_MODE_DISABLED
	_stop_audio(game)
	OS.delay_msec(120)
	await _ticks(0.05)
	current_scene = null
	game.queue_free()
	await _ticks(0.05)

func _stop_audio(node: Node) -> void:
	if node is AudioStreamPlayer or node is AudioStreamPlayer2D or node is AudioStreamPlayer3D:
		node.stop()
	for child in node.get_children():
		_stop_audio(child)

func _setup(mirror: bool, size: Vector2i) -> void:
	root.size = size
	root.content_scale_size = size
	game.settings.show_touch = true
	game.settings.classic_touch = true
	game.settings.legacy_touch_zones = false
	game.settings.left_handed = mirror
	game.settings.menu_reduced_motion = mirror
	game.settings.automatic_run = true
	game._apply_settings()
	game.touch.refresh()
	thumb = Vector2(size.x * (0.25 if not mirror else 0.75), size.y * 0.49)
	thumb_position = thumb
	jump_position = game.touch.control_rect(&"jump").get_center()

func _touch(index: int, at: Vector2, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = at
	ev.pressed = down
	root.push_input(ev,true)

func _drag(direction: float) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = 0
	thumb_position = thumb + Vector2(direction * minf(115.0, root.size.x * 0.16),0.0)
	ev.position = thumb_position
	root.push_input(ev,true)

func _start_at(at: Vector2, direction: float, glide: bool) -> void:
	game.touch.release_all()
	hero.respawn(at)
	# Emular una aproximación después de gastar los saltos. El ala se abre
	# por la entrada real; no asignamos nada a la velocidad ni al curso.
	hero.jumps_used = 2
	_touch(0, thumb, true)
	_drag(direction)
	if glide:
		_touch(1, jump_position, true)

func _stop() -> void:
	_touch(0, thumb_position, false)
	_touch(1, jump_position, false)
	game.touch.release_all()

func _ticks(seconds: float) -> void:
	var t := 0.0
	while t < seconds - 0.00001:
		await observer.sampled
		t += observer.get_process_delta_time()

func _view() -> Rect2:
	return root.get_canvas_transform().affine_inverse() * root.get_visible_rect()

func _visible(point: Vector2, margin: float) -> bool:
	return _view().grow(-margin / root.get_camera_2d().zoom.x).has_point(point)

func _bank(phase: int, direction: float) -> void:
	# Los extremos proceden de la geometría real del primer cruce de cada
	# aventura; las configuraciones nuevas pueden variar sus dimensiones.
	var gap: Vector2 = flight.crossings[0]
	var edge := gap.y if direction > 0 else gap.x
	var deck := Rect2()
	for node in stage.get_children():
		if not node is ForestPlatform or not node.is_ground or (node.collision_layer & 1) == 0:
			continue
		var box := Rect2(node.position,node.dimensions)
		if direction > 0 and absf(box.position.x-edge)<4.0 or direction < 0 and absf(box.end.x-edge)<4.0:
			deck = box
			break
	var label := "7-%d salida %s %dx%d" % [phase, "derecha" if direction > 0 else "izquierda", root.size.x,root.size.y]
	_check(deck.has_area(), label+": isla física en el extremo")
	if not deck.has_area():
		return
	var destination := Vector2(edge + direction * minf(86.0, deck.size.x * 0.45), deck.position.y)
	var start := Vector2(edge - direction * minf(1200.0, (gap.y-gap.x)*0.75), deck.position.y-245.0)
	_start_at(start, direction, true)
	var elapsed := 0.0
	var visible_early := 0.0
	var best_lead := 0.0
	var body_margin := INF
	var wing_margin := INF
	var stable_scale := true
	var initial_zoom := -1.0
	var drift := 0.0
	var largest_y := 0.0
	var backwards := 0.0
	var flight_frames := 0
	var samples := 0
	var prev_center := Vector2.ZERO
	var prev_at := Vector2.ZERO
	while elapsed < 2.9:
		await observer.sampled
		var dt := observer.get_process_delta_time()
		elapsed += dt
		var center := root.get_camera_2d().get_screen_center_position()
		var scene_center := root.get_canvas_transform().affine_inverse() * root.get_visible_rect().get_center()
		var view := _view()
		var zoom := root.get_camera_2d().zoom.x
		if initial_zoom < 0.0:
			initial_zoom = zoom
		stable_scale = stable_scale and is_equal_approx(initial_zoom, zoom)
		body_margin = minf(body_margin, zoom * minf(hero.position.y - 98.0 - view.position.y, view.end.y - hero.position.y))
		if flight.opened and hero.paraglider_pose_active:
			var wing := hero.paraglider_grip(0).lerp(hero.paraglider_grip(1),0.5).y - 128.0
			wing_margin = minf(wing_margin, zoom * (wing-view.position.y))
		drift = maxf(drift, maxf(center.distance_to(scene_center), center.distance_to(Vector2(game.backdrop.camera_x, game.backdrop.camera_y))))
		var remaining := (destination.x-hero.position.x)*direction
		var height := destination.y - hero.position.y
		if flight.opened:
			flight_frames += 1
		if remaining > 155.0 and height > 120.0 and not hero.is_on_floor():
			if _visible(destination, 24.0):
				visible_early += dt
				best_lead = maxf(best_lead, remaining)
			if not captured and phase == 1 and direction < 0.0 and elapsed > 1.45 and elapsed < 1.55 and not capture_path.is_empty():
				captured = true
				print("CAPTURA hero=%s camara=%s destino=%s" % [hero.position, center,destination])
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(capture_path)
		if samples > 0:
			largest_y = maxf(largest_y, absf(center.y-prev_center.y-(hero.position.y-prev_at.y))/dt)
			if absf(hero.position.x-prev_at.x)>0.25 and (hero.position.x-prev_at.x)*(center.x-prev_center.x)<0.0:
				backwards += absf(center.x-prev_center.x)
		prev_center = center
		prev_at = hero.position
		samples += 1
		if remaining < 4.0 or hero.dead:
			break
	_stop()
	_check(flight_frames >= 8 and not hero.dead, label+": aproximación con ala real (%d muestras)" % flight_frames)
	_check(visible_early >= 0.20 and best_lead >= 560.0,
		label+": superficie visible ANTES de llegar, aún >120 px por debajo (%.2f s, %.0f px de antelación)" % [visible_early,best_lead])
	_check(body_margin >= 18.0, label+": cuerpo dentro del cuadro durante la aproximación (%.1f px)" % body_margin)
	_check(stable_scale and initial_zoom >= (0.769 if root.size.y <= 400 else 0.819) and initial_zoom <= 1.0, label+": campo visual fijo (%.3f), sin zoom al volar" % initial_zoom)
	_check(wing_margin >= 5.0, label+": ala no recortada por borde superior (%.1f px)" % wing_margin)
	_check(drift < 0.75, label+": cámara, lienzo y paisaje sincronizados (%.3f px)" % drift)
	_check(largest_y < 680.0 and backwards < 3.0, label+": ajuste vertical limitado (%.0f px/s), sin contramovimiento horizontal (%.2f px)" % [largest_y,backwards])

func _reset_and_pause(label: String) -> void:
	var at := hero.position
	var center := root.get_camera_2d().get_screen_center_position()
	paused = true
	await _ticks(0.15)
	_check(at.is_equal_approx(hero.position) and center.is_equal_approx(root.get_camera_2d().get_screen_center_position()),label+": pausa congela vuelo y encuadre")
	paused = false
	stage.respawn_position = stage.checkpoint_positions()[0]
	stage.respawn_player()
	await _ticks(0.05)
	var actual := root.get_camera_2d().get_screen_center_position()
	_check(absf(actual.x-hero.position.x)<15.0 and _visible(hero.position, 6.0),label+": farol sin inercia de otro cruce")

func _relay() -> void:
	_check(not flight.relays.is_empty(),"7-2: existe vela móvil real")
	if flight.relays.is_empty():
		return
	var relay: ForestMovingPlatform = flight.relays[flight.relays.keys()[0]]
	relay.reset_cycle()
	await _ticks(0.08)
	var start := relay.global_position + Vector2(-150,-185)
	_start_at(start,1.0,false)
	var elapsed := 0.0
	var early := 0.0
	var landed := false
	var initial := start.x
	while elapsed < 1.45 and not hero.dead:
		await observer.sampled
		var dt := observer.get_process_delta_time()
		elapsed += dt
		var difference: Vector2 = relay.global_position - hero.position
		if difference.y > 60.0 and _visible(relay.global_position,24.0):
			early += dt
		if absf(difference.x) < relay.definition.width * 0.33:
			_drag(0.0)
		if relay.carries(hero):
			landed = true
			break
	_stop()
	_check(early >= 0.12,"7-2: se ve el apoyo físico de la vela móvil antes de caer (%.2f s)" % early)
	_check(landed and hero.position.x > initial+60.0 and not hero.dead,"7-2: aterrizaje físico con tacto a la cubierta")

func _recovery() -> void:
	var deck := Rect2()
	if not flight.soaring_lanes.is_empty():
		var key: int = flight.soaring_lanes.keys()[0]
		var center: float = flight.soaring_lanes[key]
		for node in stage.get_children():
			if node is ForestPlatform and (node.collision_layer & 1) != 0 and absf(node.position.x+node.dimensions.x*0.5-center)<1.0:
				deck = Rect2(node.position,node.dimensions)
				break
	_check(deck.has_area(),"7-3: existe cubierta de rescate física")
	if not deck.has_area():
		return
	var target := Vector2(deck.get_center().x,deck.position.y)
	_start_at(target+Vector2(-105,-245),1.0,true)
	await _ticks(0.32)
	_touch(1,jump_position,false)
	var elapsed := 0.0
	var early := 0.0
	var landed := false
	while elapsed<1.6 and not hero.dead:
		await observer.sampled
		var dt := observer.get_process_delta_time()
		elapsed += dt
		if target.y-hero.position.y>102.0 and _visible(target,24.0):
			early += dt
		if absf(hero.position.x-target.x)<deck.size.x*0.28:
			_drag(0.0)
		if hero.is_on_floor() and absf(hero.position.y-target.y)<10.0 and absf(hero.position.x-target.x)<deck.size.x*0.5:
			landed = true
			break
	_stop()
	_check(early>=0.15,"7-3: se ve la cubierta inferior al plegar el ala (%.2f s)" % early)
	_check(landed and not hero.dead,"7-3: aterrizaje real al perder sustentación")

func _small_view() -> void:
	stage.respawn_player()
	await _ticks(0.12)
	_check(_visible(hero.position, 16.0) and _visible(hero.position-Vector2(0,98),16.0),"640x360: el cuerpo entero sigue dentro del encuadre fijo")


func _precision_port() -> void:
	_check(flight.precision_shelves.has(0),"7-1: existe balcón real de precisión")
	if not flight.precision_shelves.has(0):
		return
	var shelf: Rect2 = flight.precision_shelves[0]
	var inlet_x: float = flight.crossings[0].y - 151.0
	var at := Vector2(shelf.get_center().x,shelf.position.y)
	_start_at(Vector2(inlet_x,shelf.position.y+100.0),0.0,true)
	var elapsed := 0.0
	var early := 0.0
	var recognised := false
	while elapsed < 2.2 and not hero.dead:
		await observer.sampled
		var dt := observer.get_process_delta_time()
		elapsed += dt
		if _visible(at,24.0):
			early += dt
		if "_sky_camera_preview" in game and game._sky_camera_preview.target == shelf:
			recognised = true
		if hero.position.y < shelf.position.y - 56.0:
			break
	_check(elapsed>=0.25 and early>=elapsed-0.05 and recognised,"7-1: balcón real visible durante el ascenso (%.2f/%.2f s antes de salir lateralmente)" % [early,elapsed])
	var advanced := false
	elapsed = 0.0
	while elapsed < 2.0 and not hero.dead:
		await observer.sampled
		elapsed += observer.get_process_delta_time()
		var error: float = at.x - (hero.position.x + hero.velocity.x * 0.14)
		_drag(signf(error) if absf(error)>26.0 else 0.0)
		if not advanced and hero.position.x > shelf.position.x + 23.0:
			advanced = true
			_touch(1,jump_position,false)
		if hero.is_on_floor():
			break
	_stop()
	_check(not hero.dead and hero.is_on_floor() and absf(hero.position.y-shelf.position.y)<4.0,"7-1: aterrizaje alto real al soltar el ala con el tacto")


func _rescue_port(phase: int, index: int) -> void:
	var shelf: Rect2 = flight.rescue_sails[index]
	var target := Vector2(shelf.get_center().x,shelf.position.y)
	# En 7-2 la caída de prueba empieza ya por debajo del enlace móvil;
	# 7-3 empieza debajo del techo de tormenta, aún a 225 px del rescate.
	var height := 92.0 if phase == 2 else 225.0
	_start_at(target - Vector2(0,height),0.0,false)
	var early := 0.0
	var elapsed := 0.0
	var recognised := false
	var on_deck := false
	while elapsed<1.35 and not hero.dead:
		await observer.sampled
		var dt := observer.get_process_delta_time()
		elapsed += dt
		if target.y-hero.position.y>height*0.52 and _visible(target,24.0):
			early += dt
		if "_sky_camera_preview" in game and game._sky_camera_preview.target == shelf:
			recognised = true
		if hero.is_on_floor() and absf(hero.position.y-target.y)<4.0:
			on_deck = true
			break
	_stop()
	_check(early>=0.12 and recognised,"7-%d rescate %d: apoyo inferior real visible antes del contacto (%.2f s)" % [phase,index,early])
	_check(on_deck and not hero.dead and not flight.opened,"7-%d rescate %d: aterriza en lona, con vuelo plegado" % [phase,index])
