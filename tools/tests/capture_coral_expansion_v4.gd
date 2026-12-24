extends SceneTree
## Capturas diagnósticas en escena física real. La ubicación inicial de
## Diego se fija sólo para mostrar mecanismos, no como prueba de ruta.
const CLEAN:=preload("res://tools/tests/audio_cleanup.gd")
func _initialize()->void:_run.call_deferred()
func _ticks(n:int)->void:
	for i in n:
		await physics_frame
		await process_frame
func _run()->void:
	if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().is_empty():quit(2);return
	var folder:String=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	AudioServer.set_bus_mute(0,true)
	var count:=0
	for dims:Vector2i in [Vector2i(1280,720),Vector2i(640,360)]:
		root.size=dims;root.content_scale_size=dims
		for phase in [1,2,3]:
			seed(39751+phase)
			var save:="user://coral-expansion-cap-%d-%d-%d"%[OS.get_process_id(),dims.x,phase]
			var scene:Node2D=(load("res://game/boot/coral_level_%02d.tscn"%phase) as PackedScene).instantiate()
			scene.progress=LevelProgress.new(save);scene.collection_progress=CollectionProgress.new(save+".c")
			root.add_child(scene);current_scene=scene
			scene.settings.menu_reduced_motion=true;scene.settings.left_handed=dims.x==640
			scene._apply_settings();scene.touch.refresh()
			await _ticks(30)
			var stage:CoralStage=scene.stage
			var hero:DiegoPlayer=scene.player
			var ext:Dictionary=stage.get_meta(&"campaign_expansion_v4")
			var old_goal:Vector2=ext.old_goal
			var camera:Camera2D=scene._camera
			scene.set_process(false);camera.position_smoothing_enabled=false
			camera.limit_bottom=10000000;camera.limit_top=-10000000;camera.limit_left=-10000000;camera.limit_right=10000000
			camera.zoom=Vector2.ONE*(.74 if dims.x==640 else 1.0)
			hero.respawn(old_goal-Vector2(265,0))
			await _ticks(5)
			count+=await _capture(folder,"%d-2-%d-terminal"%[dims.x,phase],scene,camera,old_goal-Vector2(90,170))
			var new_goal:Vector2=ext.goal
			hero.respawn(new_goal-Vector2(265,0))
			await _ticks(5)
			count+=await _capture(folder,"%d-2-%d-final"%[dims.x,phase],scene,camera,new_goal-Vector2(90,170))
			var decks:=get_nodes_in_group(&"coral_expansion_weighted").filter(func(n):return stage.is_ancestor_of(n))
			if not decks.is_empty():
				var deck:Node2D=decks[0]
				hero.respawn(deck.global_position-Vector2(0,15))
				await _ticks(30)
				count+=await _capture(folder,"%d-2-%d-carga"%[dims.x,phase],scene,camera,deck.global_position+Vector2(95,-175))
			var wet:Dictionary=ext.chapters[2 if phase!=3 else 1]
			var water:CoralWater=stage.water_at((float(wet.start)+float(wet.end))*.5)
			var target:=Vector2.INF
			if is_instance_valid(water):
				for item:Dictionary in wet.waypoints:
					var at:Vector2=item.at
					if item.action!=&"swim" or at.y<water.surface_y()+250:continue
					if phase==2 and not water.wrecks.is_empty() and absf(at.x-water.wrecks[0].position.x)>220:continue
					var room:Dictionary=water.get_meta(&"coral_expansion_relief",{})
					if stage._relief_item_clear(room,at-Vector2(0,48),54):target=at;break
			if target.is_finite():
				hero.respawn(target)
				hero.controls.set_virtual_swim_direction(Vector2(1,0))
				await _ticks(12)
				hero.controls.clear_virtual()
				count+=await _capture(folder,"%d-2-%d-galeria"%[dims.x,phase],scene,camera,hero.global_position+Vector2(120,-105))
			await CLEAN.retire_scene(self,scene)
			await _ticks(4)
	await CLEAN.flush(self)
	print("CORAL V4 CAPTURAS ",count,"/24")
	quit(0 if count==24 else 1)
func _capture(folder:String,name:String,scene:Node2D,camera:Camera2D,at:Vector2)->int:
	camera.position=at;camera.force_update_scroll()
	scene.backdrop.camera_x=camera.get_screen_center_position().x
	scene.backdrop.camera_y=camera.get_screen_center_position().y
	await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	var ok:=image!=null and image.save_webp(folder.path_join(name+".webp"),true,.9)==OK
	print("CAP ",name," ",ok," llamadas=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," nodos=",Performance.get_monitor(Performance.OBJECT_NODE_COUNT)," texturas=",Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))
	return int(ok)
