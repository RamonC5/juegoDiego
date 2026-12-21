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
	for phase in range(1, 4):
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
		hero.respawn(VIEWS[phase - 1])
		await _ticks(20)
		await _save("4-%d-mismo-paso" % phase)
		if not baseline:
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


func _relay(course: Node2D) -> void:
	var edge := course.get_node("AristaQuebradiza2") as Node2D
	var inputs: Script = load("res://tools/tests/ice_route_inputs.gd")
	var access: Rect2 = edge.get("relay_access")[0]
	var rects: Array = edge.get("_slab_rects")
	var left: Rect2 = rects[1]
	var right: Rect2 = rects[3]
	var west := edge.to_global(Vector2(left.get_center().x, left.position.y))
	var east := edge.to_global(Vector2(right.get_center().x, right.position.y))
	for take in 2:
		edge.call("reset_for_respawn", Vector2.ZERO)
		hero.respawn(edge.to_global(Vector2(access.position.x - 19.0, 0.0)))
		hero.controls.automatic_run = false
		hero.controls.full_jump = true
		await step(19)
		var arrived: bool = hero.is_on_floor() and await inputs.approach_high_relay(self, course)
		hero.controls.automatic_run = false
		var first: bool = arrived and await inputs.guided_jump(self, west, 33.0)
		await step(4)
		if not first:
			_error("No se abordó la primera banda, posición %s." % [hero.position])
			continue
		if take == 0:
			await _save("4-3-aviso-primera-banda")
		else:
			var second: bool = await inputs.guided_jump(self, east, 36.0)
			await step(6)
			if second:
				await _save("4-3-aviso-segunda-banda")
			else:
				_error("No se completó el relevo de la segunda arista, posición %s." % [hero.position])
	edge.call("reset_for_respawn", Vector2.ZERO)
	hero.respawn(edge.to_global(Vector2(left.get_center().x, left.position.y - 2.0)))
	await _ticks(97)
	if hero.is_on_floor() and hero.position.y > edge.global_position.y + 75.0:
		await _save("4-3-rescate")
	else:
		_error("No se observó el carril de rescate.")


func step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.save_png(out.path_join(name + ".png")) != OK:
		_error("No se guardó %s." % name)
	else:
		images += 1
		print("CAPTURA RITMO HIELO · ", name)


func _error(message: String) -> void:
	failed += 1
	push_error(message)
