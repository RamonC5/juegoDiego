extends SceneTree
## Diagnóstico SOLO del área del raster de las mismas instancias.
## No modifica física, cuerpo, producción ni escena en disco. Alterna la
## talla visual con la composición congelada para separar el área de los
## cambios de estado de juego. No es una medición de juego en móvil.
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
const SITES := [
	[1, 9430, "bananeco", Vector2(9140,515)],
	[2, 21100, "avellanin", Vector2(20930,600)],
	[3, 29360, "trompiz", Vector2(29185,600)],
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless" or Array(OS.get_cmdline_args()).any(func(v: String):
		return v.begins_with("--fixed-fps") or v == "--write-movie"):
		quit(1)
		return
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		quit(1)
		return
	var out := FileAccess.open(args[0], FileAccess.WRITE)
	if out == null:
		quit(1)
		return
	root.size = Vector2i(960,540)
	root.content_scale_size = Vector2i(1280,720)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var reversed := args.has("--inverso")
	for sample in SITES:
		var id := "world_01_level_%02d" % sample[0]
		var scratch := "user://bosque-area-raster-%d" % OS.get_process_id()
		var scene := ForestAdventureCatalog.scene_for(id, LevelProgress.new(scratch + ".p"))
		var m := (load(scene) as PackedScene).instantiate()
		m.collection_progress = CollectionProgress.new(scratch + ".c")
		root.add_child(m)
		current_scene = m
		var stage: ForestStage = m.stage
		var hero: DiegoPlayer = m.player
		hero.respawn(sample[3])
		hero.invulnerability = 5.0
		var target: BiomeEnemy
		for e in stage.enemies:
			if e is BiomeEnemy and e.kind == String(sample[2]) and absf(e._home.x - float(sample[1])) < 2.0:
				target = e
				break
		if not is_instance_valid(target) or not target.design.has("forest_size_rank"):
			push_error("No está la variante que debe comparar: " + id)
			quit(1)
			return
		for t in 100:
			await physics_frame
			if t > 16 and target.entrance_ready and target.action == BiomeEnemy.Action.TELL:
				break
		# La cámara encuadró la escena real y el aviso está en posición.
		# Congelar también la interfaz, además de todas las patrullas.
		m.process_mode = Node.PROCESS_MODE_DISABLED
		var nodes := []
		for e in stage.enemies:
			if e is BiomeEnemy and e.design.has("forest_size_rank"):
				var actual := e._visual.scale
				var ratio: float = (float(BiomeFauna.profile(e.kind).height) + 8.0) / (e._height + 8.0)
				nodes.append([e._visual, actual, ratio])
		for attempt in 6:
			var candidate := attempt % 2 == (0 if reversed else 1)
			for r in nodes:
				r[0].scale = r[1] * (1.0 if candidate else r[2])
			for i in 16:
				await RenderingServer.frame_post_draw
			var last := Time.get_ticks_usec()
			var times: Array[float] = []
			var calls: Array[float] = []
			for i in 90:
				await RenderingServer.frame_post_draw
				var n := Time.get_ticks_usec()
				times.append((n - last) / 1000.0)
				last = n
				calls.append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
			times.sort()
			var row := {"site":id, "encuentro":sample[2], "modo":"candidata" if candidate else "base_raster",
				"pasada":attempt + 1, "medio":times.reduce(func(a,b): return a + b, 0.0) / times.size(),
				"p95":times[ceili(.95 * times.size()) - 1], "draws":calls.reduce(func(a,b): return a + b, 0.0) / calls.size(),
				"tex":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)}
			out.store_line(JSON.stringify(row))
			out.flush()
			print(JSON.stringify(row))
		# Restaurar la escala antes de liberar la escena de prueba.
		for r in nodes:
			r[0].scale = r[1]
		await CLEAN.flush(self)
		current_scene = null
		m.queue_free()
		await process_frame
	out.close()
	await CLEAN.flush(self)
	print("ÁREA FAUNA REAL: 18 perfiles (90 cuadros cada uno).")
	quit()
