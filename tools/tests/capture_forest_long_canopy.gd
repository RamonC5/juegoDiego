extends SceneTree
## Capturas diagnósticas de las dos rutas, escenas originales y tamaños reales.
const AUDIO:=preload("res://tools/tests/audio_cleanup.gd")
var folder:="/tmp/forest-long-caps"
var failures:=0
var only_phase:=0
func _initialize()->void:
	_run.call_deferred()
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():folder=args[0]
	for arg in args:
		if arg.begins_with("--phase="):only_phase=int(arg.trim_prefix("--phase="))
	DirAccess.make_dir_recursive_absolute(folder)
	for size in [Vector2i(1280,720),Vector2i(640,360)]:
		root.size=size;root.content_scale_size=size
		for phase in [1,2,3]:
			if only_phase!=0 and only_phase!=phase:continue
			var id:="world_01_level_%02d"%phase
			var scene:=ForestAdventureCatalog.scene_for(id,LevelProgress.new("user://forest-long-cap-%d"%OS.get_process_id()))
			var game:Node2D=(load(scene) as PackedScene).instantiate()
			game.collection_progress=CollectionProgress.new("user://forest-long-cap-%d.c"%Time.get_ticks_usec())
			root.add_child(game);current_scene=game
			game.settings.show_touch=true
			game.settings.left_handed=size.x==640
			game.settings.menu_reduced_motion=size.x==640
			game._apply_settings()
			var stage:ForestStage=game.stage
			var hero:DiegoPlayer=game.player
			for foe:ForestEnemy in stage.enemies:
				foe.set_physics_process(false);foe.collision_layer=0;foe._stomp.collision_layer=0
				foe._contact.set_deferred("monitoring",false)
			var trail:=stage.get_node_or_null("TutiStoryTrail")
			if trail:
				trail.set_physics_process(false);trail.get("_banner").hide()
			game.get("_reward_toast").hide();game.set("_toast_seconds",0.0)
			var fork:Dictionary=stage.get_meta(&"campaign_fork_routes_v2")[0]
			var points:Array=fork.routes[0].waypoints
			var at:Vector2=points[points.size()/2]
			# Misma x: comparar el interior de las dos aventuras, no la entrada.
			var ground:=Vector2(at.x,600)
			for route in ["suelo","dosel"]:
				hero.respawn((ground if route=="suelo" else at)-Vector2(0,3))
				for i in 16:
					await physics_frame; await process_frame
				await RenderingServer.frame_post_draw
				var path:=folder.path_join("%dx%d-1-%d-%s.webp"%[size.x,size.y,phase,route])
				var err:=root.get_texture().get_image().save_webp(path,false,0.87)
				failures+=int(err!=OK)
				print(path," ",err)
			await AUDIO.flush(self)
			game.queue_free(); await process_frame; await physics_frame
	await AUDIO.flush(self);quit(int(failures!=0))
