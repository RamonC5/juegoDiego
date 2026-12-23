extends SceneTree
const CLEANUP=preload("res://tools/tests/audio_cleanup.gd")
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var fail:=0
	var samples:=0
	var pools:=0
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	for number:int in [1,2,3]:
		var scene:Node2D=(load("res://game/boot/coral_level_%02d.tscn"%number) as PackedScene).instantiate()
		scene.collection_progress=CollectionProgress.new("user://v9-pool-probe-%d.collection"%number)
		root.add_child(scene)
		current_scene=scene
		await physics_frame
		await process_frame
		var stage:CoralStage=scene.stage
		var hero:DiegoPlayer=scene.player
		var query:=PhysicsShapeQueryParameters2D.new()
		query.shape=hero.body_collision.shape
		query.collision_mask=1
		query.exclude=[hero.get_rid()]
		var offset:=hero.body_collision.global_position-hero.global_position
		for span:Vector2 in stage._surface_pools:
			pools+=1
			var width:=span.y-span.x
			var midpoint:float=(span.x+span.y)*.5
			var half:=clampf(width*.19,64.0,106.0)
			var cols:=Vector2i.ZERO
			for side:int in [-1,1]:
				var valid:=0
				var left:=span.x if side<0 else midpoint+half
				var right:=midpoint-half if side<0 else span.y
				for x:int in range(ceili(left+14.0),floori(right-13.0),3):
					var clear:=true
					for y:int in range(750,950,25):
						query.transform=Transform2D(0.0,Vector2(x,y)+offset)
						clear=clear and stage.get_world_2d().direct_space_state.intersect_shape(query,1).is_empty()
						samples+=1
					if clear:
						valid+=1
				if side<0:cols.x=valid
				else:cols.y=valid
			var ok:=cols.x>=3 and cols.y>=3
			fail+=int(not ok)
			print("POOL ",number," ",span," side columns=",cols," ",ok)
		await CLEANUP.retire_scene(self,scene)
	await CLEANUP.flush(self)
	print("V9 pool rescue columns ",pools," pools, ",samples," real capsule probes, ",fail," failures")
	quit(int(fail>0))
