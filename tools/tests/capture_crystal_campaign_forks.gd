extends SceneTree
## Capturas diagnósticas V2: mismos puntos X/Y en comparación del
## túnel; el punto alto corresponde a la nueva caverna física.
## Se coloca a Diego sólo para comparar el encuadre; no acredita tránsito.
const HIGH := [Vector2(7580,285),Vector2(29580,270),Vector2(29000,250)]
const LOW := [Vector2(7580,600),Vector2(29580,600),Vector2(29000,600)]

func _initialize() -> void:
	_run.call_deferred()

func _ticks(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame

func _run() -> void:
	if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().size()!=1:
		quit(2)
		return
	var out: String=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	AudioServer.set_bus_mute(0,true)
	var count:=0
	var failed:=0
	for dims:Vector2i in [Vector2i(1280,720),Vector2i(640,360)]:
		root.size=dims
		root.content_scale_size=dims
		for n in [1,2,3]:
			seed(456+n)
			var m=(load("res://game/boot/campaign/world_05/level_%02d.tscn"%n) as PackedScene).instantiate()
			var profile: String="user://probe-cristal-%d-%d-%d"%[OS.get_process_id(),dims.x,n]
			m.collection_progress=CollectionProgress.new(profile+".collection")
			root.add_child(m)
			current_scene=m
			m.progress=LevelProgress.new(profile)
			m.settings.left_handed=dims.x==640
			m.settings.show_touch=true
			m.settings.classic_touch=true
			m.settings.legacy_touch_zones=false
			m._apply_settings()
			m.touch.refresh()
			await _ticks(35)
			for kind in ["alto","bajo"]:
				if not OS.get_environment("CRISTAL_V2_CAPTURE_LANE").is_empty() and OS.get_environment("CRISTAL_V2_CAPTURE_LANE")!=kind:
					continue
				var at: Vector2=(HIGH if kind=="alto" else LOW)[n-1]
				m.player.respawn(at)
				m._camera_look_reset=true
				await _ticks(14)
				await RenderingServer.frame_post_draw
				var img:=root.get_texture().get_image()
				var f:=out.path_join("cristal-%d-%d-%s.png"%[n,dims.x,kind])
				var status:=img.save_png(f)
				count+=1
				failed+=int(status!=OK)
				print("CRISTAL A/B ",f," ",m.player.position," resultado ",status)
			await preload("res://tools/tests/audio_cleanup.gd").retire_scene(self,m)
			for suffix in ["",".collection",".collection.bak",".collection.tmp"]:
				DirAccess.remove_absolute(profile+suffix)
	print("CRISTAL BIFURCACIONES ARTE ",count," muestras, ",failed," errores")
	quit(0 if failed==0 else 1)
