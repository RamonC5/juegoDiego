extends SceneTree
const CLEANUP=preload("res://tools/tests/audio_cleanup.gd")
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	var rate:=60
	for arg:String in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):rate=int(arg.trim_prefix("--ticks="))
	Engine.physics_ticks_per_second=rate
	var scene:Node2D=(load("res://game/boot/coral_level_03.tscn") as PackedScene).instantiate()
	scene.collection_progress=CollectionProgress.new("user://v9-wreck-corner.collection")
	root.add_child(scene)
	current_scene=scene
	for tick in 5:
		await physics_frame
		await process_frame
	var stage:CoralStage=scene.stage
	var hero:DiegoPlayer=scene.player
	for enemy in stage.enemies:
		enemy.active=false
		enemy.collision_layer=0
		enemy.set_physics_process(false)
		enemy._contact.monitoring=false
	for hunter in stage.hunters:
		hunter.defeated=true
	var query:=PhysicsShapeQueryParameters2D.new()
	var shape:=CapsuleShape2D.new()
	query.shape=shape
	query.collision_mask=1
	query.exclude=[hero.get_rid()]
	var count:=0
	var fails:=0
	var results:Array=[]
	for start_x:float in [46535.0,46555.0,46575.0,46590.0,46600.0]:
		for start_y:float in [1060.0,1080.0,1100.0,1120.0,1150.0]:
			hero.respawn(Vector2(start_x,start_y),3)
			for i in 3:
				await physics_frame
				await process_frame
			var body:=hero.body_collision.shape as CapsuleShape2D
			shape.radius=maxf(1,body.radius-2)
			shape.height=maxf(shape.radius*2,body.height-4)
			query.transform=hero.body_collision.global_transform
			if not stage.get_world_2d().direct_space_state.intersect_shape(query,1).is_empty():
				continue
			var hits:=0
			var initial:=hero.global_position
			var contact:=false
			hero.controls.set_virtual_swim_direction(Vector2(1,-1).normalized())
			for i in 2*rate:
				await physics_frame
				await process_frame
				query.transform=hero.body_collision.global_transform
				for hit in stage.get_world_2d().direct_space_state.intersect_shape(query,1):
					if hit.collider.name==&"Deck":
						hits+=1
				for j in hero.get_slide_collision_count():
					if hero.get_slide_collision(j).get_collider().name==&"Deck":contact=true
			hero.controls.clear_virtual()
			count+=1
			fails+=hits
			results.append([initial,hero.global_position,hits,contact])
			if hits>0:print("PINCH ",initial," -> ",hero.global_position," solid samples=",hits," contact=",contact)
	for row:Array in results:
		print("CASE ",row)
	print("V9 WRECK CORNER ",rate," Hz valid starts=",count," solid samples=",fails)
	await CLEANUP.retire_scene(self,scene)
	await CLEANUP.flush(self)
	quit(int(fails>0))
