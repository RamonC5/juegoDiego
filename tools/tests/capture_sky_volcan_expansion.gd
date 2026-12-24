extends SceneTree
## Capturas diagnósticas de materiales/poses de las seis aventuras V4.
## La colocación inicial se declara: no acredita partida continua.
const CLEAN:=preload("res://tools/tests/audio_cleanup.gd")
func _initialize()->void:run.call_deferred()

func run()->void:
	if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().is_empty():quit(2);return
	var folder:=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	AudioServer.set_bus_mute(0,true)
	var count:=0
	var worlds:Array=[7,8]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--world="):worlds=[int(arg.trim_prefix("--world="))]
	for world in worlds:
		for phase in [1,2,3]:
			for compact in [false,true]:
				root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
				root.content_scale_size=root.size
				var id:="world_%02d_level_%02d"%[world,phase]
				var game:Node2D=(load(ForestAdventureCatalog.scene_for(id,LevelProgress.new("user://v4-cap-progress"),true)) as PackedScene).instantiate()
				game.collection_progress=CollectionProgress.new("user://v4-cap-collection")
				root.add_child(game);current_scene=game
				for i in 12:await physics_frame
				var stage:ForestStage=game.stage
				var hero:DiegoPlayer=game.player
				var at:=Vector2.ZERO
				var frames:=24
				if world==7:
					var course:=stage.get_node("SkyFlightCourse")
					match phase:
						1:
							var carriers:Array=stage.moving_platforms.filter(func(p):return p.get_script().resource_path.ends_with("sky_expansion_transport.gd") and p.profile==&"carrier")
							at=carriers[0].position-Vector2(0,40)
							frames=50
						2:
							var ix:int=course.crossings.size()-5
							var relay:Node2D=course.relays[ix]
							at=relay.position-Vector2(0,35)
							frames=34
						3:
							var gap:Vector2=course.crossings[course.crossings.size()-2]
							at=Vector2(lerpf(gap.x,gap.y,.32),470)
							frames=16
				else:
					var crosses:Array=stage.get_meta(&"volcan_expansion_v4_crossings")
					match phase:
						1:
							var crossing:Node2D=crosses[3]
							at=crossing.bridge_route.surface_point(62)-Vector2(0,27)
							frames=28
						2:
							var crossing:Node2D=crosses[1]
							at=crossing.pistons[0].position-Vector2(0,34)
							frames=66
						3:
							var crossing:Node2D=crosses[1]
							at=Vector2((crossing.left_bank+crossing.right_bank)*.5,496)
							frames=80
				hero.respawn(at,3)
				game._camera_look_reset=true
				if world==7 and phase==3:
					hero.controls.set_virtual_axis(.65)
					hero.controls.touch_jump_held=true
				for i in frames:await physics_frame
				if is_instance_valid(game._story_trail) and is_instance_valid(game._story_trail._banner):
					game._story_trail._banner._process(5.0)
				if is_instance_valid(game._reward_toast) and game._intro_toast:
					game._toast_seconds=0.0;game._reward_toast.hide()
				await process_frame
				await RenderingServer.frame_post_draw
				var out:=folder.path_join("%d-%d-%d.webp"%[world,phase,640 if compact else 1280])
				count+=int(root.get_texture().get_image().save_webp(out,true,.87)==OK)
				print("V4 CAPTURA ",out," pies=",hero.position," cámara=",game._camera.get_screen_center_position()," apoyo=",hero.is_on_floor()," vida=",hero.health)
				await CLEAN.retire_scene(self,game)
	await CLEAN.flush(self)
	print("V4 CAPTURAS ",count,"/",worlds.size()*6)
	quit(int(count!=worlds.size()*6))
