extends SceneTree
## Ejecutar sin --fixed-fps en un perfil temporal con render Compatibility.
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_args().has("--fixed-fps"):
		push_error("La medición exige render y reloj real")
		quit(1)
		return
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	print("EQUIPO ", OS.get_processor_name(), " | ", RenderingServer.get_video_adapter_name(), " | ", root.size)
	for i in range(1, 9):
		var stage: Dictionary = ForestAdventureCatalog.levels_for("world_%02d" % i)[1]
		var begin := Time.get_ticks_usec()
		var scene := (load(stage.scene) as PackedScene).instantiate() as Node2D
		root.add_child(scene)
		current_scene = scene
		scene.player.set_physics_process(false)
		scene.player.invulnerability = 9999
		await RenderingServer.frame_post_draw
		var loaded := (Time.get_ticks_usec() - begin) * 0.001
		for j in 10:
			await RenderingServer.frame_post_draw
		var samples: Array[float] = []
		var calls := 0.0
		var start := Time.get_ticks_usec()
		var last := start
		for j in 90:
			scene.player.position.x += 3.0
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			samples.append((now - last) * 0.001)
			last = now
			calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		samples.sort()
		print("MEDIDA ", JSON.stringify({"id":stage.id, "carga_ms":loaded, "fps_medios":90000000.0/(last-start),
			"fps_min":1000.0/samples[-1], "ms_p50":samples[44], "ms_p95":samples[85], "ms_max":samples[-1],
			"llamadas":calls/90, "memoria_motor":OS.get_static_memory_usage(),
			"texturas":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)}))
		scene.queue_free()
		await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	quit()
