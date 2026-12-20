extends SceneTree
## Las parejas se capturan desde los mismos puntos de las escenas reales.
## Pasar un directorio después de -- y ejecutar con Compatibility visible.

const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var output_dir := ""
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var args := OS.get_cmdline_user_args()
	output_dir = "user://ice-sky-readability" if args.is_empty() else args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	var collection := CollectionProgress.new("user://ice-sky-readability-%d" % OS.get_process_id())
	for world in [4, 7]:
		for number in [1, 2, 3]:
			var id := "world_%02d_level_%02d" % [world, number]
			var main: Node2D = (load("res://game/boot/campaign/world_%02d/level_%02d.tscn" % [world, number]) as PackedScene).instantiate()
			main.collection_progress = collection
			root.add_child(main)
			current_scene = main
			var stage: ForestStage = main.stage
			var hero: DiegoPlayer = main.player
			for enemy in stage.enemies:
				enemy.set_physics_process(false)
				enemy.collision_layer = 0
				enemy._contact.monitoring = false
			hero.controls.full_jump = true
			hero.controls.automatic_run = true
			await _ticks(4)
			if world == 4:
				await _capture_ice(stage, hero, id, number)
			else:
				await _capture_sky(stage, hero, id, number)
			main.queue_free()
			await _ticks(3)
	await AUDIO.flush(self)
	print("LEGIBILIDAD HIELO/CIELO: %d capturas fallidas." % failures)
	quit(0 if failures == 0 else 1)


func _capture_ice(stage: ForestStage, hero: DiegoPlayer, id: String, number: int) -> void:
	var ice := stage.get_node("IcePeaksRuns") as IcePeaksRuns
	match number:
		1:
			var bay: Rect2 = ice.snow_bays[0]
			hero.respawn(Vector2(bay.position.x + 82, bay.position.y))
			await _ticks(20)
			await _save(id + "-nieve-hielo")
		2:
			var alcove: Node2D = ice.alcoves[0]
			hero.respawn(alcove.position - Vector2(585, 0))
			await _ticks(8)
			hero.controls.set_virtual_axis(1.0)
			for i in 145:
				await _ticks(1)
				if alcove.state == 1 and alcove.elapsed >= 0.39:
					await _save(id + "-aviso")
					break
				if i == 144:
					failures += 1
			for i in 75:
				await _ticks(1)
				if alcove.state == 2 and alcove.elapsed >= 0.25:
					await _save(id + "-caida")
					break
				if i == 74:
					failures += 1
		3:
			var cornice := ice.cornices[0]
			hero.respawn(cornice.position + Vector2(0, cornice.high.position.y - 2))
			await _ticks(19)
			await _save(id + "-cornisa")


func _capture_sky(stage: ForestStage, hero: DiegoPlayer, id: String, number: int) -> void:
	var course := stage.get_node("SkyFlightCourse")
	var lane: int = course.soaring_lanes.keys()[0]
	var deck: float = course.soaring_lanes[lane]
	if number == 1:
		hero.respawn(Vector2(deck - 25.0, 615.0))
		await _ticks(18)
		await _save(id + "-cubierta")
		hero.controls.request_tap_jump()
		hero.controls.touch_jump_held = true
		await _ticks(27)
		await _save(id + "-termica")
	elif number == 2:
		var relay_index: int = course.relays.keys()[0]
		var relay: Node2D = course.relays[relay_index]
		hero.respawn(relay.position + Vector2(0, -72))
		hero.controls.touch_jump_held = true
		await _ticks(21)
		await _save(id + "-vela")
	else:
		var front_index := -1
		for index: int in course.fronts:
			if course.front_direction(index) < 0:
				front_index = index
				break
		if front_index < 0:
			failures += 1
			return
		var front: Rect2 = course.fronts[front_index]
		hero.respawn(front.get_center() + Vector2(-105, -25))
		hero.controls.touch_jump_held = true
		await _ticks(22)
		await _save(id + "-frente")


func _ticks(count: int) -> void:
	for _index in count:
		await physics_frame
		await process_frame


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.save_png(output_dir.path_join(name + ".png")) != OK:
		failures += 1
		print("No se guardó ", name)
