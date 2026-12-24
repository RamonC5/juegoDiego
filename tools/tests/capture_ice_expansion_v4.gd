extends SceneTree
func _initialize():
	call_deferred("_capture")
func _capture():
	var compact:bool="--compact" in OS.get_cmdline_user_args()
	var output:=OS.get_environment("ICE_CAPTURE_OUT")
	if output.is_empty():output="user://capturas-hielo-v4"
	DirAccess.make_dir_recursive_absolute(output)
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	var labels=[["balance","sled","boost"],["icicle","plug"],["fragile","avalanche"]]
	for p in [1,2,3]:
		var m=load("res://game/boot/campaign/world_04/level_%02d.tscn" % p).instantiate()
		var collection:=CollectionProgress.new("user://ice-v4-visual-%d-%d" % [OS.get_process_id(),p])
		collection.collected["world_01_level_01/leaf/310/551"]={"level":"world_01_level_01","kind":"leaf"}
		m.collection_progress=collection
		root.add_child(m)
		current_scene=m
		var stage=m.stage
		var h=m.player
		var course:Node=stage.get_node("CordilleraAmpliadaV4")
		h.respawn(Vector2(course.origin-40,600))
		for i in 310:
			await physics_frame
			await process_frame
		for kind in labels[p-1]:
			var e:Dictionary=course.events.filter(func(x):return x.kind==kind)[0]
			var at:=Vector2.ZERO
			if e.has("left"):
				at=e.left-Vector2(150,0)
			else:
				var b:Rect2=e.center
				at=Vector2(b.position.x-70,b.position.y-20)
			h.respawn(at)
			for i in 45:
				await physics_frame
				await process_frame
			await RenderingServer.frame_post_draw
			var im=root.get_texture().get_image()
			var suffix: String="compact" if compact else "normal"
			var result = im.save_png(output.path_join("ice-v4-%d-%s-%s.png" % [p,kind,suffix]))
			print("captura ",p," ",kind," ",suffix," ",result)
		await preload("res://tools/tests/audio_cleanup.gd").retire_scene(self,m)
	quit()
