extends SceneTree
## Same-camera focal performance comparison at the real goals, not a full playtest.
## GL Compatibility + software Mesa is not a mobile FPS benchmark.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _frames(n: int) -> void:
	for _i in n:
		await process_frame
		await RenderingServer.frame_post_draw

func _metric() -> Dictionary:
	return {
		"texture_mib":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0,
		"video_mib":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,
		"nodes":int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"orphans":int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"draw_calls":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"objects":int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	}

func _percentile(samples: Array[float], value: float) -> float:
	samples.sort()
	return samples[clampi(int(ceil(value*samples.size()))-1,0,samples.size()-1)]

func _run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	Engine.max_fps=60
	AudioServer.set_bus_mute(0,true)
	var scratch:="user://exit-gates-profile-%d"%OS.get_process_id()
	var profile:=CollectionProgress.new(scratch)
	await _frames(12)
	var b:=_metric()
	print("EXIT_GATE_PROFILE ",JSON.stringify({"label":"base_tree","metrics":b}))
	for w in range(1,9):
		var id:="world_%02d_level_01"%w
		var load_start:=Time.get_ticks_usec()
		var scene:Node2D=(load(ForestAdventureCatalog.scene_for(id,LevelProgress.new(scratch))) as PackedScene).instantiate()
		scene.collection_progress=profile
		root.add_child(scene)
		current_scene=scene
		scene.player.respawn(scene.stage.DEFINITION.goal-Vector2(185,0))
		var load_ms:=(Time.get_ticks_usec()-load_start)/1000.0
		await _frames(30)
		if OS.get_environment("GATE_PROFILE_SAME_CAMERA")=="1":
			# Cámara de la base medida previamente en cada meta, comparación
			# de dibujo a la misma posición y escala, no prueba de navegación.
			var xs:= [40410.0,63215.0,46945.0,23850.0,42955.0,34865.0,40730.0,33220.0]
			scene.set_process(false)
			scene._camera.zoom=Vector2.ONE
			scene._camera.position=Vector2(xs[w-1],396.5353 if w==7 else 360.0)
			scene._camera.force_update_scroll()
			var center:Vector2=scene._camera.get_screen_center_position()
			scene.backdrop.camera_x=center.x
			scene.backdrop.camera_y=center.y
			await _frames(8)
		var frames:Array[float]=[]
		var calls:Array[float]=[]
		var objects:Array[float]=[]
		var start:=Time.get_ticks_usec()
		for i in 60:
			await _frames(1)
			var now:=Time.get_ticks_usec()
			frames.append((now-start)/1000.0)
			start=now
			calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			objects.append(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		print("EXIT_GATE_PROFILE ",JSON.stringify({"label":id,"position":str(scene.player.position),"camera":str(scene._camera.get_screen_center_position()),"load_ms":load_ms,"frame_ms50":_percentile(frames,.5),"frame_ms95":_percentile(frames,.95),"fps_observed":1000.0/(frames.reduce(func(a,b):return a+b,0.0)/frames.size()),"fps_min_sample":1000.0/frames.max(),"draw_calls50":_percentile(calls,.5),"draw_calls95":_percentile(calls,.95),"objects50":_percentile(objects,.5),"metrics":_metric()}))
		await AUDIO.retire_scene(self,scene)
		scene=null
		await _frames(16)
		var after:=_metric()
		print("EXIT_GATE_PROFILE ",JSON.stringify({"label":id+"_released","metrics":after}))
		if after.nodes!=b.nodes or after.orphans>b.orphans:
			failures+=1
	await AUDIO.flush(self)
	print("EXIT_GATE_PROFILE failures=",failures)
	quit(0 if failures==0 else 1)
