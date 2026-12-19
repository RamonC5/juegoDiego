extends SceneTree
## Medición manual en escenas reales. Usar XDG_DATA_HOME temporal.
## No constituye un test de FPS del dispositivo ni un recorrido del jugador.
const ROUTES := [Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 3), Vector2i(5, 3), Vector2i(8, 3)]


func _initialize() -> void:
	_run.call_deferred()


func _tick(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _percentile(samples: Array[float], percentile: float) -> float:
	var sorted := samples.duplicate()
	sorted.sort()
	return sorted[clampi(ceili(sorted.size() * percentile) - 1, 0, sorted.size() - 1)]


func _run() -> void:
	root.size = Vector2i(800, 450)
	root.content_scale_size = Vector2i(1280, 720)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var scratch := "user://estudio-render-%d.json" % Time.get_ticks_usec()
	for route: Vector2i in ROUTES:
		var id := "world_%02d_level_%02d" % [route.x, route.y]
		var entry: Dictionary = ForestAdventureCatalog.levels_for("world_%02d" % route.x)[route.y - 1]
		var main: Node2D = (load(entry.scene) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch)
		root.add_child(main)
		current_scene = main
		var stage: ForestStage = main.stage
		var hero: DiegoPlayer = main.player
		hero.invulnerability = 10000.0
		hero.set_physics_process(false)
		var anchors: Array[Vector2] = []
		if stage is CoralStage:
			var water: CoralWater = stage.ocean_paths.front()
			anchors.assign([Vector2(water.position.x + 125.0, 660.0),
				Vector2(water.position.x + water.width / 2.0, 855.0)])
		else:
			anchors.assign([stage.DEFINITION.spawn + Vector2(795, 0),
				stage.DEFINITION.checkpoints.front() + Vector2(720, 0)])
		for index in anchors.size():
			hero.position = anchors[index]
			await _tick(16)
			var times: Array[float] = []
			var calls: Array[float] = []
			var objects: Array[float] = []
			for i in 82:
				var at := Time.get_ticks_usec()
				await process_frame
				if DisplayServer.get_name() != "headless":
					await RenderingServer.frame_post_draw
				times.append((Time.get_ticks_usec() - at) / 1000.0)
				calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
				objects.append(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
				hero.position.x = anchors[index].x + float(i) * 3.1
			print("PERF %s:%d median=%.3f p95=%.3f max=%.3f calls=%.1f objs=%.1f" % [
				id, index, _percentile(times, 0.5), _percentile(times, 0.95),
				_percentile(times, 1.0), _percentile(calls, 0.5), _percentile(objects, 0.5)])
		main.queue_free()
		await _tick(3)
		await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	quit()
