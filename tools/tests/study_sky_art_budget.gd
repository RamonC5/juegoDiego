extends SceneTree
## Muestra A/B de costes de dibujo en Compatibility, no mide un móvil.
## Misma trayectoria de cámara/escena en ambas revisiones, fauna no modificada.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")

func _initialize() -> void:
	_run.call_deferred()

func _ticks(frames: int) -> void:
	for _index in frames:
		await physics_frame
		await process_frame

func _p(samples: Array[float], percentile: float) -> float:
	var sorted := samples.duplicate()
	sorted.sort()
	return sorted[clampi(ceili(sorted.size() * percentile) - 1, 0, sorted.size() - 1)]

func _run() -> void:
	root.size = Vector2i(960, 540)
	root.content_scale_size = Vector2i(1280,720)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var collection := CollectionProgress.new("user://sky-art-budget-%d" % OS.get_process_id())
	for phase in [1,2,3]:
		var main = (load("res://game/boot/campaign/world_07/level_%02d.tscn" % phase) as PackedScene).instantiate()
		main.collection_progress = collection
		root.add_child(main)
		current_scene = main
		var stage: ForestStage = main.stage
		var course = stage.get_node("SkyFlightCourse")
		var hero: DiegoPlayer = main.player
		hero.set_physics_process(false)
		hero.invulnerability = 10000.0
		var pair: Vector2 = course.crossings[0]
		var anchors: Array[Vector2] = [Vector2(pair.x - 250.0,600), Vector2(pair.x + 450.0,420)]
		for index in anchors.size():
			hero.position = anchors[index]
			await _ticks(17)
			var times: Array[float] = []
			var calls: Array[float] = []
			var objects: Array[float] = []
			var memory: Array[float] = []
			for i in 80:
				var clock := Time.get_ticks_usec()
				await process_frame
				await RenderingServer.frame_post_draw
				times.append((Time.get_ticks_usec() - clock) / 1000.0)
				calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
				objects.append(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
				memory.append(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0)
				hero.position.x = anchors[index].x + i * 2.5
			print("SKY_ART 7-%d:%d median=%.3f p95=%.3f calls=%.1f objs=%.1f texture_MiB=%.2f" % [
				phase,index,_p(times,0.5),_p(times,0.95),_p(calls,0.5),_p(objects,0.5),_p(memory,0.5)])
		main.queue_free()
		await _ticks(4)
	await AUDIO.flush(self)
	quit()
