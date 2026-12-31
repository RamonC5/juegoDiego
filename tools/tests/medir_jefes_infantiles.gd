extends SceneTree
## Medición de tiempo de pared desde presentaciones reales. Sin --fixed-fps ni VSync.
## No equipara mesa/Windows con rendimiento en teléfono físico.

var output := ""
var samples := 120
var problems := 0
var only_world := 0

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--output="): output=arg.trim_prefix("--output=")
		if arg.begins_with("--world="): only_world=arg.trim_prefix("--world=").to_int()
		if arg.begins_with("--samples="): samples=clampi(arg.trim_prefix("--samples=").to_int(),30,600)
	_bench.call_deferred()

func _bench() -> void:
	if DisplayServer.get_name()=="headless" or output.is_empty() or not output.is_absolute_path() or "--fixed-fps" in OS.get_cmdline_args():
		push_error("Sólo render real, sin tiempo sintético; use --output=/ruta")
		quit(2)
		return
	if DirAccess.make_dir_recursive_absolute(output)!=OK:
		quit(2)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	var catalog=load("res://game/features/world_map/forest_adventure_catalog.gd")
	var results: Array[Dictionary]=[]
	for i in range(1,9):
		if only_world and only_world!=i: continue
		var world:="world_%02d"%i
		var stage_file:String=catalog.levels_for(world)[3].scene
		var stage=load(stage_file).instantiate()
		root.add_child(stage)
		current_scene=stage
		for j in 35: await RenderingServer.frame_post_draw
		var stage_name: String=stage.level_definition.level_id
		var hud=stage._boss_label
		if stage_name!=world+"_boss" or not is_instance_valid(hud) or not hud.is_visible_in_tree() or not hud.has_method("filled_segments"):
			problems+=1
			push_error("No hay arena/HUD real: "+world)
		var frames: Array[float]=[]
		var previous:=Time.get_ticks_usec()
		var start:=previous
		for j in samples:
			await RenderingServer.frame_post_draw
			var stamp:=Time.get_ticks_usec()
			frames.append(float(stamp-previous)/1000.0)
			previous=stamp
		frames.sort()
		var image:=root.get_texture().get_image()
		if image==null or image.is_empty() or image.save_png(output.path_join(stage_name+".png"))!=OK:
			problems+=1
			push_error("No se pudo guardar "+world)
		results.append({"id":stage_name,"n":frames.size(),"mean_fps":snappedf(1000000.0*frames.size()/(previous-start),.01),"p50_ms":snappedf(frames[roundi((frames.size()-1)*.5)],.01),"p95_ms":snappedf(frames[ceili((frames.size()-1)*.95)],.01),"worst_ms":snappedf(frames.back(),.01),"width":root.size.x,"height":root.size.y,"static_memory_bytes":int(Performance.get_monitor(Performance.MEMORY_STATIC)),"static_peak_bytes":int(Performance.get_monitor(Performance.MEMORY_STATIC_MAX)),"video_memory_bytes":int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))})
		print("RENDER SAMPLE ",JSON.stringify(results.back()))
		stage.process_mode=Node.PROCESS_MODE_DISABLED
		paused=false
		var voices=stage.find_children("*","AudioStreamPlayer",true,false)
		voices.append_array(stage.find_children("*","AudioStreamPlayer2D",true,false))
		for voice in voices: voice.stop()
		await process_frame
		OS.delay_msec(100)
		for voice in voices: voice.stream=null
		current_scene=null
		stage.queue_free()
		await process_frame
		OS.delay_msec(100)
		await process_frame
	var f:=FileAccess.open(output.path_join("render-%02d.json"%only_world),FileAccess.WRITE)
	if not f:
		quit(2)
		return
	f.store_string(JSON.stringify({"engine":Engine.get_version_info().string,"rendering_method":RenderingServer.get_current_rendering_method(),"driver":RenderingServer.get_video_adapter_name(),"physics_hz":Engine.physics_ticks_per_second,"simulated_frames":false,"resolution":str(root.size),"results":results},"\t"))
	f.close()
	print("RENDER GUARDIAN: ",results.size()," escenas, ",problems," errores.")
	quit(1 if problems else 0)
