extends SceneTree
const CLEANUP=preload("res://tools/tests/audio_cleanup.gd")
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	var fails:=0
	var count:=0
	for number:int in [1,2,3]:
		var scene:Node2D=(load("res://game/boot/coral_level_%02d.tscn"%number) as PackedScene).instantiate()
		scene.collection_progress=CollectionProgress.new("user://v9-clear-probe-%d.collection"%number)
		root.add_child(scene)
		current_scene=scene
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
		for clear:Vector2 in stage.DEFINITION.checkpoints:
			var at:=clear+Vector2(55,0)
			var floor_ok:=true
			for dx:float in [-65.0,-32.0,0.0,32.0,65.0]:
				var query:=PhysicsRayQueryParameters2D.create(at+Vector2(dx,-40),at+Vector2(dx,60),1,[hero.get_rid()])
				var hit:=stage.get_world_2d().direct_space_state.intersect_ray(query)
				floor_ok=floor_ok and not hit.is_empty() and absf(hit.position.y-600.0)<0.2
			hero.respawn(at,3)
			for i in 6:
				await physics_frame
				await process_frame
			var moved:=hero.global_position.distance_to(at)
			var ok:=floor_ok and moved<4.0 and hero.is_on_floor()
			count+=1
			fails+=int(not ok)
			print("CLEAR ",number," ",clear," ray=",floor_ok," respawn delta=",moved," floor=",hero.is_on_floor()," ",ok)
		await CLEANUP.retire_scene(self,scene)
	await CLEANUP.flush(self)
	print("V9 author clear ",count," checks ",fails," failures")
	quit(int(fails>0))
