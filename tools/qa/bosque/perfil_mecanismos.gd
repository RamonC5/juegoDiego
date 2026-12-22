extends SceneTree
## Perfil de render en reloj real del estado de apertura. Se activan las
## dianas con su señal normal para medir el mismo estado, no para acreditar
## una resolución por lanzamientos (eso se prueba en las suites físicas).
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var result: FileAccess
var failed := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for arg in OS.get_cmdline_args():
		if arg == "--fixed-fps" or arg.begins_with("--fixed-fps=") or arg == "--write-movie":
			push_error("La medida de render requiere reloj real.")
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
	root.size = Vector2i(1200,540)
	root.content_scale_size = root.size
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for attempt in range(1,3):
		for phase in range(1,4):
			var id := "world_01_level_%02d" % phase
			var scratch := "user://bosque-perfil-mec-%d-%d-%d" % [OS.get_process_id(),attempt,phase]
			var game := (load(ForestAdventureCatalog.scene_for(id,LevelProgress.new(scratch + ".p"))) as PackedScene).instantiate()
			game.collection_progress = CollectionProgress.new(scratch + ".c")
			root.add_child(game)
			current_scene = game
			game.settings.show_touch = true
			game.settings.menu_reduced_motion = false
			game._apply_settings()
			game.touch.refresh()
			var stage: ForestStage = game.stage
			for enemy in stage.enemies:
				enemy.collision_layer = 0
				enemy._contact.monitoring = false
				enemy.set_physics_process(false)
			var bridge := stage.bridges[0]
			await _sample(game,id,attempt,bridge,"bridge")
			var chosen: ForestRootGate
			for gate in stage.root_gates:
				if not gate.has_meta(&"forest_rhythm_passage") and gate.definition.stations.size() == 2:
					chosen = gate
					break
			if not is_instance_valid(chosen):
				failed += 1
			else:
				await _sample(game,id,attempt,chosen,"gate")
			game.process_mode = Node.PROCESS_MODE_DISABLED
			await CLEANUP.flush(self)
			current_scene = null
			game.queue_free()
			for i in 4:
				await process_frame
	await CLEANUP.flush(self)
	result.close()
	print("PERFIL MECANISMOS: %d fallos." % failed)
	quit(int(failed > 0))

func _sample(game: Node2D, id: String, attempt: int, mechanism: Node2D, kind: String) -> void:
	var hero: DiegoPlayer = game.player
	var stage: ForestStage = game.stage
	hero.respawn(mechanism.position - Vector2(125,0))
	hero.controls.clear_virtual()
	for i in 30:
		await physics_frame
	for i in 24:
		await RenderingServer.frame_post_draw
	var from := hero.position
	var health := hero.health
	var entry := Time.get_ticks_usec()
	var prev := entry
	var values: Array[float] = []
	var calls := 0.0
	for target in stage.throw_targets:
		if kind == "bridge" and target.definition.mechanism_id == mechanism.definition.mechanism_id:
			target._activate()
			break
		if kind == "gate" and mechanism.definition.stations.any(func(s): return s.mechanism_id == target.definition.mechanism_id):
			target._activate()
	# Medir una ventana real idéntica (1,25 s), no el nº de ticks virtuales.
	while prev - entry < 1250000:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		values.append((now - prev) / 1000.0)
		calls += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		prev = now
	values.sort()
	var passed: bool = not hero.dead and hero.health == health and not mechanism._shape.disabled if kind == "bridge" else not hero.dead and hero.health == health and mechanism._shape.disabled
	if kind == "bridge":
		passed = passed and mechanism.state == RootBridge.State.OPEN
	else:
		passed = passed and mechanism.is_open
	failed += int(not passed)
	var sum := 0.0
	for x in values:
		sum += x
	var row := {"id":id,"kind":kind,"attempt":attempt,"ok":passed,"from":str(from),"to":str(hero.position),
		"frames":values.size(),"p95_ms":snappedf(values[ceili(0.95 * values.size())-1],0.01),
		"mean_ms":snappedf(sum / values.size(),0.01),"draw_calls":snappedf(calls / values.size(),0.1),
		"texture_bytes":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
		"render":RenderingServer.get_video_adapter_name()}
	result.store_line(JSON.stringify(row))
	result.flush()
	print("PERFIL MEC ",JSON.stringify(row))
