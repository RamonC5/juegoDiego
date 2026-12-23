extends SceneTree
## Microperfil A/B, no partida: cámara fija y Diego en puntos idénticos.
## XDG_DATA_HOME temporal obligatorio. Se miden 8 retornos reales al mapa.
func _initialize() -> void:
	_run.call_deferred()

func _frames(n:int) -> void:
	for i in n:
		await process_frame
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw

func _pct(v:Array[float], f:float)->float:
	v.sort()
	return v[clampi(ceili(float(v.size())*f)-1,0,v.size()-1)]

func _run()->void:
	if OS.get_environment("XDG_DATA_HOME").is_empty():
		push_error("Aislar los datos de perfil mediante XDG_DATA_HOME.")
		quit(2)
		return
	root.size=Vector2i(640,360)
	root.content_scale_size=Vector2i(1280,720)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	var scratch:="user://forest-budget-%d"%OS.get_process_id()
	var initial_orphans:=int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	for repeat in 8:
		var n:=repeat%3+1
		var m:Node2D=load(ForestAdventureCatalog.scene_for("world_01_level_%02d"%n, LevelProgress.new(scratch+".p"))).instantiate()
		m.collection_progress=CollectionProgress.new(scratch)
		root.add_child(m)
		current_scene=m
		var hero:DiegoPlayer=m.player
		var stage:ForestStage=m.stage
		await _frames(20)
		# La invulnerabilidad de esta fixture de medición NO pertenece al
		# juego ni a las pruebas de equidad. Permite conservar la posición.
		hero.invulnerability=100000.0
		hero.set_physics_process(false)
		var anchors: Array[Vector2]=[stage.DEFINITION.spawn+Vector2(795,0), stage.DEFINITION.checkpoints.front()+Vector2(720,0)]
		if repeat<3:
			for i in anchors.size():
				hero.position=anchors[i]
				m.set_process(false)
				m._camera.position=anchors[i]+Vector2(0,-100)
				m._camera.reset_smoothing()
				m._camera.force_update_scroll()
				await _frames(30)
				var times:Array[float]=[]
				var draws:Array[float]=[]
				var objs:Array[float]=[]
				var cpu:Array[float]=[]
				var scans_before:=0
				for foe in stage.enemies:
					if "forest_perception_scans" in foe:scans_before+=int(foe.forest_perception_scans)
				for k in 100:
					var at:=Time.get_ticks_usec()
					await _frames(1)
					times.append((Time.get_ticks_usec()-at)/1000.0)
					draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
					objs.append(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
					cpu.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0)
				var scans_after:=0
				for foe in stage.enemies:
					if "forest_perception_scans" in foe:scans_after+=int(foe.forest_perception_scans)
				print("PERF phase=%d point=%s camera=%s render_ms_p50/p95=%.3f/%.3f physics_ms_p50/p95=%.3f/%.3f draws_p50/p95=%.0f/%.0f objects_p50=%.0f scans=%d"%[n,hero.position,m._camera.get_screen_center_position(),_pct(times,.5),_pct(times,.95),_pct(cpu,.5),_pct(cpu,.95),_pct(draws,.5),_pct(draws,.95),_pct(objs,.5),scans_after-scans_before])
		m._return_to_map()
		await _frames(15)
		var map:=current_scene
		print("MAP RETURN %d orphans=%d delta=%d texture_mib=%.3f static_mib=%.3f nodes=%d"%[repeat+1,Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))-initial_orphans,Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0,Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0,Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
		await preload("res://tools/tests/audio_cleanup.gd").retire_scene(self,map)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	quit()
