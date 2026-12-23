extends SceneTree
## Lámina editorial de mecanismos en las escenas reales (GL). Diego se
## coloca al inicio de cada prueba focal y se deja aterrizar; la cámara
## editorial no es una simulación de la campaña ni una métrica de FPS.
const CLEAN:=preload("res://tools/tests/audio_cleanup.gd")
var folder: String
var captures:=0

func _initialize()->void:
	call_deferred("_run")

func _ticks(n: int)->void:
	for i in n:
		await physics_frame
		await process_frame

func _shot(scene: Node2D,at: Vector2,slug: String)->void:
	var camera: Camera2D=scene._camera
	scene.set_process(false)
	camera.position_smoothing_enabled=false
	camera.limit_top=-1000000
	camera.limit_bottom=1000000
	camera.zoom=Vector2.ONE
	camera.position=at
	camera.force_update_scroll()
	scene.backdrop.camera_x=camera.get_screen_center_position().x
	scene.backdrop.camera_y=camera.get_screen_center_position().y
	await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	if image!=null and image.save_png(folder.path_join(slug+".png"))==OK:
		captures+=1
		print("CAPTURE ",slug," camera ",camera.get_screen_center_position()," hero ",scene.player.global_position)
	scene.set_process(true)

func _run()->void:
	if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().is_empty():
		quit(2)
		return
	folder=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	AudioServer.set_bus_mute(0,true)
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	var selection:Array=[1,2,3]
	if OS.get_cmdline_user_args().size()>1:
		var requested:=int(OS.get_cmdline_user_args()[1])
		if requested in [1,2,3]:
			selection=[requested]
	for number in selection:
		var scene: Node2D=(load("res://game/boot/coral_level_%02d.tscn" % number) as PackedScene).instantiate()
		scene.collection_progress=CollectionProgress.new("user://v9-capture-%d-%d.collection" % [number,Time.get_ticks_usec()])
		root.add_child(scene)
		current_scene=scene
		await _ticks(5)
		var stage: CoralStage=scene.stage
		var hero: DiegoPlayer=scene.player
		# La imagen editorial aísla los mecanismos y el jugador, sin
		# reubicar enemigos para aparentar una escena no existente.
		for foe in stage.enemies:
			foe.active=false
			foe.set_physics_process(false)
			foe.collision_layer=0
			foe._contact.monitoring=false
			foe._stomp.collision_layer=0
		for predator in stage.hunters:
			predator.defeated=true
		var mechanics: Array=stage.get_meta(&"coral_v9_surface_mechanisms",[])
		if number==1:
			var wave=mechanics.filter(func(m):return m.kind==&"wash")[0]
			wave.reset_route(Vector2.ZERO)
			hero.respawn(wave.global_position-Vector2(7,28))
			await _ticks(26)
			wave.clock=1.65-wave.phase_offset
			await _ticks(3)
			await _shot(scene,Vector2(wave.global_position.x,wave.medium.surface_y()-21.0),"2-1-rompiente")
		elif number==2:
			var boats:Array=get_nodes_in_group(&"coral_v9_transport").filter(func(t):return t.floats)
			var boat=boats[0]
			boat.reset_cycle()
			boat.elapsed=boat.definition.stop_seconds+boat.definition.travel_seconds*0.42
			await _ticks(3)
			hero.respawn(boat.position+Vector2(54,-32))
			await _ticks(27)
			await _shot(scene,Vector2(boat.global_position.x,boat.global_position.y-90),"2-2-barca")
			var lifts:Array=get_nodes_in_group(&"coral_v9_transport").filter(func(t):
				return not t.floats and not t.visual_only and absf(t.definition.start_position.x-t.definition.end_position.x)<10.0 and absf(t.definition.start_position.y-t.definition.end_position.y)>100.0)
			var lift=lifts[0]
			lift.elapsed=lift.definition.stop_seconds+lift.definition.travel_seconds*0.45
			await _ticks(3)
			hero.respawn(lift.position-Vector2(0,30))
			await _ticks(24)
			await _shot(scene,Vector2(lift.global_position.x,lift.global_position.y-75),"2-2-polipasto")
		else:
			var spout=mechanics.filter(func(m):return m.kind==&"spout")[0]
			var low=mechanics.filter(func(m):return m.kind==&"landing")[0]
			hero.respawn(low.global_position-Vector2(0,26))
			await _ticks(24)
			spout.clock=1.1
			await _ticks(3)
			await _shot(scene,Vector2(spout.global_position.x+140.0,spout.medium.surface_y()+22.0),"2-3-cascada")
		await CLEAN.retire_scene(self,scene)
	await CLEAN.flush(self)
	var expected:=selection.size()+(1 if 2 in selection else 0)
	print("CAPTURAS MECANISMOS V9 ",captures,"/",expected)
	quit(0 if captures==expected else 1)
