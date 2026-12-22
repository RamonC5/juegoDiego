extends SceneTree
## Diagnóstico local de cuadros reales cerca de los ejemplares nuevos.
## A/B/A con el mismo guion y resolución; no estima FPS de Android.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const SITES := [
	[1, "velaluz", 16272.0,16404.0],
	[2, "avellanin", 20665.0,20786.0],
	[3, "trompiz", 29815.0,29966.0],
]
var output: FileAccess
var failed := 0
var count := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless" or Array(OS.get_cmdline_args()).any(func(v: String):
		return v.begins_with("--fixed-fps") or v == "--write-movie"):
		push_error("El perfil usa reloj real y Compatibility.")
		quit(1)
		return
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		quit(1)
		return
	output = FileAccess.open(args[0], FileAccess.WRITE)
	if output == null:
		quit(1)
		return
	root.size = Vector2i(960, 540)
	root.content_scale_size = Vector2i(1280,720)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for site in SITES:
		for attempt in range(2):
			await _sample(site, attempt)
	output.close()
	await CLEANUP.flush(self)
	print("PERFIL REAL FAUNA: %d muestras, %d fallos." % [count, failed])
	quit(int(failed > 0))


func _sample(site: Array, attempt: int) -> void:
	var scratch := "user://perfil-tamanos-%d" % OS.get_process_id()
	var id := "world_01_level_%02d" % site[0]
	var scene := ForestAdventureCatalog.scene_for(id, LevelProgress.new(scratch + ".p"))
	var loaded_at := Time.get_ticks_usec()
	var m := (load(scene) as PackedScene).instantiate()
	m.collection_progress = CollectionProgress.new(scratch + ".c")
	root.add_child(m)
	current_scene = m
	await RenderingServer.frame_post_draw
	var start_ms := (Time.get_ticks_usec() - loaded_at) / 1000.0
	var hero: DiegoPlayer = m.player
	var stage: ForestStage = m.stage
	m.settings.show_touch = true
	m.settings.menu_reduced_motion = false
	m.settings.automatic_run = false
	m._apply_settings()
	m.touch.refresh()
	hero.respawn(Vector2(site[2],600))
	hero.controls.clear_virtual()
	for i in 12:
		await physics_frame
	for i in 25:
		await RenderingServer.frame_post_draw
	var initial := hero.position
	var health := hero.health
	var times: Array[float] = []
	var calls: Array[float] = []
	var start := Time.get_ticks_usec()
	var last := start
	var finished := false
	var goal: float = site[3]
	hero.controls.set_virtual_axis(0.34)
	for i in 420:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		calls.append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		if hero.dead or hero.health != health or now - start > 12_000_000:
			break
		if hero.position.x >= goal:
			finished = absf(hero.position.y - 600.0) < 14.0
			break
	hero.controls.clear_virtual()
	times.sort()
	var passed := finished and times.size() >= 15 and absf(hero.position.x - goal) < 15.0
	if not passed:
		failed += 1
	var average: float = float(times.reduce(func(a,b): return a+b,0.0)) / times.size()
	var average_calls: float = float(calls.reduce(func(a,b): return a+b,0.0)) / calls.size()
	var record := {"id":id,"encuentro":site[1],"intento":attempt + 1,"bien":passed,"cuadros":times.size(),
		"desde":[initial.x,initial.y],"hasta":[hero.position.x,hero.position.y],"salud":[health,hero.health],
		"medio_ms":snappedf(average,.01),"p95_ms":snappedf(times[ceili(.95 * times.size()) - 1],.01),
		"draws_promedio":snappedf(average_calls,.1),"texturas_B":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
		"carga_ms":snappedf(start_ms,.01),"render":RenderingServer.get_video_adapter_name()}
	output.store_line(JSON.stringify(record))
	print(JSON.stringify(record))
	count += 1
	m.process_mode = Node.PROCESS_MODE_DISABLED
	await CLEANUP.flush(self)
	current_scene = null
	m.queue_free()
	await process_frame
	await physics_frame
