extends SceneTree
## Instrumenta la cámara que realmente dibuja el lienzo, no solo el destino.
## Entradas de pulgar auténticas, sin modificar la velocidad de Diego.

class Observer extends Node:
	signal sampled
	func _process(_delta: float) -> void:
		sampled.emit()

var observer: Observer
var game: Node2D
var hero: DiegoPlayer
var stage: ForestStage
var thumb: Vector2
var point: Vector2
var checks := 0
var failures := 0
var frames := 0
var scratch := "user://camera-reversal-%d" % OS.get_process_id()
var csv: FileAccess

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
		if arg.begins_with("--csv="):
			csv = FileAccess.open(arg.trim_prefix("--csv="), FileAccess.WRITE)
			csv.store_csv_line(PackedStringArray(["context", "frame", "dt", "hero_x", "hero_vx", "camera_x", "canvas_x", "backdrop_x", "desired"]))
	for world in range(1, 9):
		await _load_world(world, 1)
		for mirror in [false, true]:
			_setup_touch(mirror, Vector2i(1280,720) if not mirror else Vector2i(1200,540))
			hero.respawn(stage.checkpoint_positions()[0])
			await _sample_for(0.35)
			await _reversal("mundo%d-farol-%s" % [world, mirror], false, world != 4, 0.66, 1.15, world == 4)
			if world == 1:
				await _edge_and_reset(mirror)
		if world == 1:
			hero.respawn(stage.checkpoint_positions()[0])
			await _sample_for(0.35)
			await _reversal("bosque-en-aire", true)
			await _hand_swap()
		elif world == 2:
			var sea := (stage as CoralStage).ocean_paths[0]
			hero.respawn(Vector2(sea.position.x + sea.width * 0.5, sea.surface_y() + 180.0))
			await _sample_for(0.25)
			_check(hero.controls.swimming, "coral: Diego realmente sumergido")
			await _reversal("coral-buceo", false, false)
		elif world == 4:
			hero.respawn(Vector2(970,600))
			await _sample_for(0.1)
			await _reversal("hielo-deslizamiento", false, false, 0.66, 1.15, true)
			_check(hero.ice_rink_active, "hielo: prueba sobre pista activa")
		await _free_world()
	await _load_world(7,3)
	_setup_touch(false, Vector2i(1280,720))
	var flight: Node = stage.get_node("SkyFlightCourse")
	var against := -1
	for index: int in flight.fronts:
		if flight.front_direction(index) < 0.0:
			against = index
			break
	_check(against >= 0, "cielo: frente que se opone al avance")
	if against < 0:
		quit(1)
		return
	var front: Rect2 = flight.fronts[against]
	hero.respawn(Vector2(front.position.x+64.0, front.get_center().y))
	hero.jumps_used = 2
	await _sample_for(0.1)
	var jump: Vector2 = game.touch.control_rect(&"jump").get_center()
	_touch(1,jump,true)
	await _reversal("cielo-frente", false, false, 0.42,0.75)
	_check(flight.opened, "cielo: ala desplegada en la prueba")
	_touch(1,jump,false)
	await _free_world()
	if csv:
		csv.close()
	for suffix in [".p", ".p.bak", ".p.tmp", ".c", ".c.bak", ".c.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("GIRO DE CÁMARA: %d comprobaciones, %d fallos." % [checks,failures])
	quit(int(failures != 0))

func _load_world(world: int, level: int) -> void:
	var id := "world_%02d_level_%02d" % [world,level]
	var path := ForestAdventureCatalog.scene_for(id,LevelProgress.new(scratch + ".p"))
	game = (load(path) as PackedScene).instantiate()
	game.collection_progress = CollectionProgress.new(scratch + ".c")
	root.add_child(game)
	current_scene = game
	hero = game.player
	stage = game.stage
	for enemy in stage.enemies:
		enemy.collision_layer = 0
		enemy.set_physics_process(false)
		enemy._contact.monitoring = false
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	await _sample_for(0.1)

func _free_world() -> void:
	game.touch.release_all()
	game.process_mode = Node.PROCESS_MODE_DISABLED
	_stop_audio(game)
	# Dejar que el mezclador consuma la orden STOP en tiempo real antes de
	# destruir voces de la escena, especialmente con reloj simulado.
	OS.delay_msec(120)
	for i in 3:
		await observer.sampled
	current_scene = null
	game.queue_free()
	await observer.sampled
	await observer.sampled


func _stop_audio(node: Node) -> void:
	if node is AudioStreamPlayer or node is AudioStreamPlayer2D or node is AudioStreamPlayer3D:
		node.stop()
	for child in node.get_children():
		_stop_audio(child)

func _setup_touch(mirror: bool, size: Vector2i) -> void:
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
	point = thumb

func _touch(index: int, at: Vector2, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = at
	ev.pressed = down
	root.push_input(ev,true)

func _drag(direction: float) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = 0
	point = thumb + Vector2(direction * 115.0,0.0)
	ev.position = point
	root.push_input(ev,true)

func _sample_for(seconds: float, context := "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var elapsed := 0.0
	while elapsed < seconds - 0.00001:
		await observer.sampled
		var dt: float = observer.get_process_delta_time()
		elapsed += dt
		var camera: Camera2D = root.get_camera_2d()
		if not is_instance_valid(camera) or not is_instance_valid(hero):
			continue
		var canvas := root.get_canvas_transform().affine_inverse() * root.get_visible_rect().get_center()
		var value := {
			"dt": dt, "hero": hero.position, "vx": hero.velocity.x,
			"camera": camera.position, "actual": camera.get_screen_center_position(),
			"canvas": canvas, "backdrop": Vector2(game.backdrop.camera_x, game.backdrop.camera_y),
			"desired": game._horizontal_framing(root.get_visible_rect().size.x * 0.5),
		}
		result.append(value)
		frames += 1
		if csv and not context.is_empty():
			csv.store_csv_line(PackedStringArray([context, str(frames), str(dt), str(value.hero.x),str(value.vx),
				str(value.actual.x),str(value.canvas.x),str(value.backdrop.x),str(value.desired)]))
	return result

func _reversal(label: String, jump := false, require_backlook := true, warm := 0.66, duration := 1.15, slide_only := false) -> void:
	_touch(0,thumb,true)
	_drag(1.0)
	var warmup := await _sample_for(warm,label+"-avance")
	var start: Dictionary = warmup.back()
	var start_x: float = start.hero.x
	_check(hero.velocity.x > 90.0, label+": carrera inicial real %.0f" % hero.velocity.x)
	if label.begins_with("mundo1-farol"):
		_drag(-1.0)
		var brief := await _sample_for(0.05,label+"-roce")
		var last: Dictionary = brief.back()
		_check(last.vx > 12.0 and last.actual.x >= start.actual.x - 0.5
			and absf((last.actual.x-last.hero.x)-(start.actual.x-start.hero.x)) < 8.0,
			label+": corrección breve mientras aún avanza, sin tirón (%.1f px)" %
			[(last.actual.x-last.hero.x)-(start.actual.x-start.hero.x)])
		_drag(1.0)
		warmup = await _sample_for(0.35,label+"-avance")
		start = warmup.back()
		start_x = start.hero.x
	if jump:
		var action: Vector2 = game.touch.control_rect(&"jump").get_center()
		_touch(1,action,true)
		await _sample_for(0.04)
		_touch(1,action,false)
		_check(not hero.is_on_floor(), label+": inversión durante salto")
		var samples := await _sample_for(0.015)
		start = samples.back()
		start_x = start.hero.x
	_drag(-1.0)
	var samples := await _sample_for(duration,label+"-giro")
	_touch(0,point,false)
	var last := start
	var reverse_while_forward := 0.0
	var max_follow_speed := 0.0
	var max_sync_error := 0.0
	var reversed := false
	var went_left := false
	var backlook_min := 1e5
	for sample in samples:
		var dx: float = sample.hero.x - last.hero.x
		var camera_dx: float = sample.actual.x - last.actual.x
		if not reversed and sample.vx > 12.0 and dx > 0.15 and camera_dx < 0:
			reverse_while_forward -= camera_dx
		if sample.vx < -35.0:
			reversed = true
			went_left = true
			backlook_min = minf(backlook_min, sample.actual.x - sample.hero.x)
		var correction := camera_dx - dx
		max_follow_speed = maxf(max_follow_speed, absf(correction) / float(sample.dt))
		max_sync_error = maxf(max_sync_error, maxf(sample.actual.distance_to(sample.canvas), sample.actual.distance_to(sample.backdrop)))
		last = sample
	if slide_only:
		# La pista es unidireccional hasta nieve: no exigimos que un giro
		# del pulgar cambie el deslizamiento; exigimos que la cámara lo respete.
		_check(not went_left and hero.ice_rink_active and hero.position.x > start_x+45.0 and not hero.dead,
			label+": conserva deslizamiento físico a pesar de pulsar atrás (%.0f→%.0f)" % [start_x, hero.position.x])
		_check(float(last.actual.x-last.hero.x)>40.0,
			label+": el encuadre sigue mirando hacia el descenso mientras no puede girar")
	else:
		_check(went_left and not hero.dead and hero.position.x < start_x + 45.0,
			label+": retroceso físico (%.0f→%.0f)" % [start_x, hero.position.x])
	_check(reverse_while_forward < 3.5, label+": mientras Diego avanza frenando, cámara no retrocede (%.2f px)" % reverse_while_forward)
	_check(max_follow_speed < 690.0, label+": corrección sin latigazo (%.0f px/s)" % max_follow_speed)
	_check(max_sync_error < 0.75, label+": lienzo, cámara efectiva y fondo coinciden (%.3f px)" % max_sync_error)
	if require_backlook:
		_check(backlook_min < -60.0, label+": mira hacia el regreso sostenido, sin quedar atrás (%.1f px)" % backlook_min)
	await _sample_for(0.3)

func _edge_and_reset(mirror: bool) -> void:
	hero.respawn(Vector2(300,600))
	await _sample_for(0.1)
	_touch(0,thumb,true)
	_drag(-1.0)
	var samples := await _sample_for(0.42,"borde")
	_touch(0,point,false)
	var half := root.get_visible_rect().size.x * 0.5
	var edge_ok := true
	for sample in samples:
		edge_ok = edge_ok and absf(sample.canvas.x-half)<0.75 and absf(sample.backdrop.x-half)<0.75
	_check(edge_ok,"borde de mapa: fondo se mantiene con cámara limitada (%s)" % mirror)
	var before: Vector2 = root.get_camera_2d().position
	paused = true
	await _sample_for(0.2)
	_check(before.is_equal_approx(root.get_camera_2d().position),"pausa detiene encuadre (%s)" % mirror)
	paused = false
	stage.respawn_position = stage.checkpoint_positions()[0]
	stage.respawn_player()
	var recovered := await _sample_for(0.08)
	_check(absf(recovered.back().canvas.x-hero.position.x)<15.0,
		"farol: no arrastra el vistazo del tramo anterior (%s; %.1f px)" % [mirror,recovered.back().canvas.x-hero.position.x])

func _hand_swap() -> void:
	hero.respawn(stage.checkpoint_positions()[0])
	await _sample_for(0.3)
	_touch(0,thumb,true)
	_drag(1.0)
	await _sample_for(0.6)
	game._open_menu("Pausa y controles")
	var center: Vector2 = root.get_camera_2d().get_screen_center_position()
	var old := hero.position
	_setup_touch(false, root.size)
	await _sample_for(0.15)
	_check(hero.position.is_equal_approx(old) and center.is_equal_approx(root.get_camera_2d().get_screen_center_position()),
		"cambiar mano y movimiento reducido desde pausa no mueve el mundo")
	game._resume()
	await _sample_for(0.08)
	_check(absf(hero.controls.horizontal())<0.01, "reanudar tras cambiar mano no conserva el pulgar previo")
	_touch(0,thumb,true)
	_drag(-1.0)
	var samples := await _sample_for(0.25)
	_drag(1.0)
	samples.append_array(await _sample_for(0.25))
	_drag(-1.0)
	samples.append_array(await _sample_for(0.95))
	_touch(0,point,false)
	var wrong := 0.0
	for i in range(1,samples.size()):
		var dx: float = samples[i].hero.x - samples[i-1].hero.x
		var cam_dx: float = samples[i].actual.x - samples[i-1].actual.x
		if absf(dx)>0.15 and dx * cam_dx < 0.0:
			wrong += absf(cam_dx)
	_check(wrong < 2.0 and hero.velocity.x < -90.0,
		"tres inversiones sucesivas tras cambiar mano: %.2f px de contramovimiento y regreso real" % wrong)
