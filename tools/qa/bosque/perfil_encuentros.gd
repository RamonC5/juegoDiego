extends SceneTree
## Serie local de tiempo real de cámara, fauna, materiales y paso corto.
## Se mide lejos del contacto inevitable, con fauna y avisos activos.
## No usa --fixed-fps; la GPU software no representa un dispositivo móvil.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const SITES := {
	"world_01_level_01": Vector2(9040,600),
	"world_01_level_02": Vector2(20650,600),
	"world_01_level_03": Vector2(32240,600)
}
var failures := 0
var result: FileAccess

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for arg in OS.get_cmdline_args():
		if arg == "--fixed-fps" or arg.begins_with("--fixed-fps=") or arg == "--write-movie":
			push_error("La medida requiere reloj real.")
			quit(2)
			return
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		quit(2)
		return
	result = FileAccess.open(args[0], FileAccess.WRITE)
	if result == null:
		quit(2)
		return
	root.size = Vector2i(960,540)
	root.content_scale_size = Vector2i(1280,720)
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var scratch := "user://bosque-perfil-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch + ".progress")
	var book := CollectionProgress.new(scratch + ".collection")
	for attempt in range(1,4):
		for id in SITES:
			var before := Time.get_ticks_usec()
			var game := (load(ForestAdventureCatalog.scene_for(id,progress)) as PackedScene).instantiate()
			game.collection_progress = book
			root.add_child(game)
			current_scene = game
			await RenderingServer.frame_post_draw
			var first_frame := (Time.get_ticks_usec() - before) / 1000.0
			game.settings.show_touch = true
			game.settings.automatic_run = false
			game.settings.menu_reduced_motion = false
			game._apply_settings()
			game.touch.refresh()
			await _sample(game,id,attempt,first_frame)
			game.process_mode = Node.PROCESS_MODE_DISABLED
			await CLEANUP.flush(self)
			current_scene = null
			game.queue_free()
			for i in 4:
				await process_frame
	await CLEANUP.flush(self)
	result.close()
	print("PERFIL BOSQUE: 9 muestras, %d fallos." % failures)
	quit(int(failures > 0))

func _sample(game: Node2D, id: String, attempt: int, load_ms: float) -> void:
	var hero: DiegoPlayer = game.player
	var stage: ForestStage = game.stage
	hero.respawn(SITES[id] - Vector2(0,6))
	hero.controls.clear_virtual()
	for tick in 9:
		await physics_frame
	for i in 20:
		await RenderingServer.frame_post_draw
	var from := hero.position
	var health := hero.health
	var finish_x := from.x + 120.0
	var started := Time.get_ticks_usec()
	var prev := started
	var frames: Array[float] = []
	var calls := 0.0
	var reached := false
	hero.controls.set_virtual_axis(0.35)
	for i in 480:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		frames.append((now - prev) / 1000.0)
		prev = now
		calls += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		if hero.dead or hero.health != health:
			break
		if hero.position.x >= finish_x:
			reached = true
			break
		if now - started > 5_000_000:
			break
	hero.controls.clear_virtual()
	frames.sort()
	var passed := reached and frames.size() >= 15 and absf(hero.position.y - float(from.y)) < 14.0
	failures += int(not passed)
	var sum := 0.0
	for frame in frames:
		sum += frame
	var row := {"id":id, "attempt":attempt,"ok":passed,"from":str(from),"to":str(hero.position),
		"health":[health,hero.health],"frames":frames.size(),"p95_ms":snappedf(frames[ceili(0.95 * frames.size())-1],0.01),
		"mean_ms":snappedf(sum / frames.size(),0.01),"draw_calls":snappedf(calls / frames.size(),0.1),
		"texture_bytes":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
		"load_ms":snappedf(load_ms,0.01),"node_count":get_node_count(),
		"render":RenderingServer.get_video_adapter_name(),"logical_size":str(root.content_scale_size),"window":str(root.size)}
	result.store_line(JSON.stringify(row))
	result.flush()
	print("PERFIL ",JSON.stringify(row))
