extends SceneTree
## Puntos repetibles para comparación y tres demostraciones con movimiento real.
## Se puede ejecutar el mismo guion absoluto en una copia anterior con --antes.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const VIEWS := [Vector2(13453.0, 575.0), Vector2(12155.0, 583.0), Vector2(18042.0, 459.0)]
var out := ""
var failed := 0
var images := 0
var hero: DiegoPlayer


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		push_error("Se necesita un directorio de salida y un servidor gráfico.")
		quit(2)
		return
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(640, 360) if "--telefono" in args else Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	var baseline := "--antes" in args
	var only_cue := "--aviso" in args
	var phases := PackedInt32Array([2]) if only_cue else PackedInt32Array([1, 2, 3])
	for phase in phases:
		var main: Node2D = load("res://game/boot/campaign/world_04/level_%02d.tscn" % phase).instantiate()
		var collection := CollectionProgress.new("user://ice-rhythm-view-%d" % OS.get_process_id())
		collection.collected["world_01_level_01/leaf/310/551"] = {"level": "world_01_level_01", "kind": "leaf"}
		main.collection_progress = collection
		root.add_child(main)
		current_scene = main
		var stage := main.stage as ForestStage
		hero = main.player as DiegoPlayer
		var course := stage.get_node("IcePeaksRuns") as Node2D
		hero.controls.full_jump = true
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await _ticks(8)
		if only_cue:
			await _shelter_cue(main, course.get_node("PasarelaDelNicho"), "--normal" not in args)
		else:
			hero.respawn(VIEWS[phase - 1])
			await _ticks(20)
			await _save("4-%d-mismo-paso" % phase)
		if not baseline and not only_cue:
			match phase:
				1: await _crest(hero, course.get_node("CrestaDeLaLlave"))
				2: await _shelter(hero, course.get_node("PasarelaDelNicho"))
				3: await _relay(course)
		main.queue_free()
		current_scene = null
		await _ticks(5)
	await CLEANUP.flush(self)
	print("CAPTURAS RITMO HIELO: %d capturas, %d fallos." % [images, failed])
	quit(int(failed > 0))


func _crest(hero: DiegoPlayer, crest: Node2D) -> void:
	hero.respawn(crest.global_position - Vector2(164.0, 0.0))
	hero.controls.automatic_run = true
	await _ticks(9)
	hero.controls.set_virtual_axis(1.0)
	for i in 145:
		var local := crest.to_local(hero.global_position)
		if hero.is_on_floor() and local.x >= 228.0 and local.x <= 267.0:
			hero.controls.request_tap_jump()
			await _ticks(16)
			await _save("4-1-impulso")
			hero.controls.clear_virtual()
			return
		await physics_frame
	hero.controls.clear_virtual()
	_error("No hubo despegue desde la nueva cresta.")


func _shelter(hero: DiegoPlayer, site: Node2D) -> void:
	hero.respawn(site.global_position - Vector2(112.0, 0.0))
	hero.controls.automatic_run = false
	await _ticks(9)
	hero.controls.set_virtual_axis(0.73)
	var waiting := false
	for i in 300:
		await physics_frame
		if hero.is_on_floor() and bool(site.call("rough_at", hero.global_position)):
			waiting = true
			break
	hero.controls.clear_virtual()
	if not waiting:
		_error("No se alcanzó la zona cubierta.")
		return
	var told := false
	var dropped := false
	for i in 130:
		await physics_frame
		var state := int(site.get("state"))
		var elapsed := float(site.get("elapsed"))
		if not told and state == 1 and elapsed >= 0.37:
			told = true
			await _save("4-2-nicho")
		if not dropped and state == 2 and elapsed >= 0.25:
			dropped = true
			await _save("4-2-cae-la-pasarela")
		if state == 3:
			break
	if int(site.get("state")) != 3:
		_error("No se posó la pasarela.")
		return
	hero.controls.set_virtual_axis(1.0)
	for i in 285:
		await physics_frame
		if hero.is_on_floor() and hero.position.x > site.global_position.x + 511.0 				and hero.position.x < site.global_position.x + 606.0:
			await _save("4-2-pasarela")
			hero.controls.clear_virtual()
			return
	hero.controls.clear_virtual()
	_error("No se abordó la pasarela asentada.")


func _shelter_cue(main: Node2D, site: Node2D, reduced: bool) -> void:
	# La cámara solo se fija en esta prueba para comparar el mismo encuadre
	# del anclaje en cada estado. La llegada se juega con el mando normal.
	main.settings.menu_reduced_motion = reduced
	main._apply_settings()
	hero.respawn(site.global_position - Vector2(112.0, 0.0))
	hero.controls.automatic_run = false
	await _ticks(9)
	main.set_process(false)
	var camera := main.get("_camera") as Camera2D
	camera.position = site.global_position + Vector2(412.0, -156.0)
	camera.force_update_scroll()
	main.backdrop.camera_x = camera.position.x
	main.backdrop.camera_y = camera.position.y
	var draws := {}
	site.draw.connect(func():
		var state := int(site.get("state"))
		draws[state] = int(draws.get(state, 0)) + 1)
	var hung := await _save("4-2-aviso-0-anclado")
	if not is_instance_valid(hung):
		return
	hero.controls.set_virtual_axis(0.73)
	for i in 270:
		await physics_frame
		if hero.is_on_floor() and bool(site.call("rough_at", hero.global_position)):
			break
	hero.controls.clear_virtual()
	var frames: Array[Image] = []
	var tests: Array[Vector3] = [Vector3(1.0, 0.15, 0.30), Vector3(1.0, 0.45, 0.56), Vector3(2.0, 0.25, 0.32)]
	var names := ["4-2-aviso-1-tension", "4-2-aviso-2-tension", "4-2-aviso-3-caida"]
	for sample_id in tests.size():
		var sample := tests[sample_id]
		for i in 105:
			await physics_frame
			if float(site.get("state")) == sample.x and float(site.get("elapsed")) >= sample.y:
				break
			if float(site.get("state")) > sample.x:
				break
		var elapsed := float(site.get("elapsed"))
		if float(site.get("state")) != sample.x or elapsed > sample.z:
			_error("Se perdió la ventana de imagen para %s, t=%.3f." % [names[sample_id], elapsed])
			return
		var image := await _save(names[sample_id])
		if not is_instance_valid(image):
			return
		frames.push_back(image)
		print("AVISO HIELO · %s · %.3f s · redibujos aviso=%d" % [names[sample_id], elapsed, int(draws.get(1, 0))])
	if int(draws.get(1, 0)) != 1 or int(draws.get(2, 0)) < 1:
		_error("La señal no se activó una sola vez antes de la caída en pantalla: %s." % str(draws))
	# Región fija de la señal, sin el personaje ni controles. Comparamos
	# los dos fotogramas de aviso y verificamos que la caída sí la cambia.
	var cue_pixel := site.get_global_transform_with_canvas() * Vector2(473.0, -170.0)
	var scale := Vector2(frames[0].get_size()) / root.get_visible_rect().size
	var area := Rect2i(Vector2i((cue_pixel - Vector2(41, 28)) * scale), Vector2i(Vector2(102, 110) * scale))
	var start := _changes(hung, frames[0], area)
	var hold := _changes(frames[0], frames[1], area)
	var fall := _changes(frames[1], frames[2], area)
	print("AVISO HIELO · diferencia en recorte: entrada=%d píxeles · pausa de tensión=%d píxeles · caída=%d píxeles" % [start, hold, fall])
	if start < 35 or fall < 75 or hold > mini(start, fall) / 4.0:
		_error("La grieta no se mantiene quieta entre los dos instantes del aviso.")


func _changes(a: Image, b: Image, area: Rect2i) -> int:
	var different := 0
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var front := a.get_pixel(x, y)
			var rear := b.get_pixel(x, y)
			if absf(front.r - rear.r) + absf(front.g - rear.g) + absf(front.b - rear.b) >= 0.30:
				different += 1
	return different


func _relay(course: Node2D) -> void:
	var edge := course.get_node("AristaQuebradiza2") as Node2D
	var rects: Array = edge.get("_slab_rects")
	var left: Rect2 = rects[1]
	var right: Rect2 = rects[3]
	for take in 2:
		# Distintos contactos para leer cada aviso por separado. La
		# ejecución continua del relevo se comprueba en la prueba de juego.
		hero.respawn(edge.global_position - Vector2(454.0, 0.0))
		await _ticks(8)
		edge.call("reset_for_respawn", Vector2.ZERO)
		var deck := left if take == 0 else right
		hero.respawn(edge.to_global(Vector2(deck.get_center().x, deck.position.y - 39.0)))
		await _ticks(26)
		var clocks: PackedFloat32Array = edge.get("_relay_start")
		if hero.is_on_floor() and clocks[take] >= 0.0 and clocks[1 - take] < 0.0:
			await _save("4-3-aviso-primera-banda" if take == 0 else "4-3-aviso-segunda-banda")
		else:
			_error("No se capturó el aviso aislado de la banda %d, posición %s." % [take + 1, hero.position])
	hero.respawn(edge.global_position - Vector2(454.0, 0.0))
	await _ticks(8)
	edge.call("reset_for_respawn", Vector2.ZERO)
	hero.respawn(edge.to_global(Vector2(left.get_center().x, left.position.y - 2.0)))
	await _ticks(97)
	if hero.is_on_floor() and hero.position.y > edge.global_position.y + 75.0:
		await _save("4-3-rescate")
	else:
		_error("No se observó el carril de rescate.")


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _save(name: String) -> Image:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.save_png(out.path_join(name + ".png")) != OK:
		_error("No se guardó %s." % name)
	else:
		images += 1
		print("CAPTURA RITMO HIELO · ", name)
	return image


func _error(message: String) -> void:
	failed += 1
	push_error(message)
