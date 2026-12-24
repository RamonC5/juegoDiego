extends SceneTree
## Captura de escenarios V4 realmente instanciados en el motor Compatibility.
const AUDIO:=preload("res://tools/tests/audio_cleanup.gd")
func _initialize()->void:
	_run.call_deferred()
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var folder:="/tmp/forest-v4-caps" if args.is_empty() else args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	var failures:=0
	var only_phase:=0
	for a in args:
		if a.begins_with("--phase="):only_phase=int(a.trim_prefix("--phase="))
	for size in [Vector2i(1280,720),Vector2i(640,360)]:
		root.size=size
		root.content_scale_size=size
		for phase in [1,2,3]:
			if only_phase!=0 and phase!=only_phase:continue
			var path:=ForestAdventureCatalog.scene_for("world_01_level_%02d"%phase,LevelProgress.new("user://forest-v4-cap"))
			var game:Node2D=(load(path) as PackedScene).instantiate()
			game.collection_progress=CollectionProgress.new("user://forest-v4-cap.c")
			root.add_child(game);current_scene=game
			var stage:ForestStage=game.stage
			var hero:DiegoPlayer=game.player
			game.settings.show_touch=true
			game.settings.left_handed=size.x==640
			game.settings.menu_reduced_motion=size.x==640
			game._apply_settings()
			var data:Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
			if data.is_empty():
				failures+=1;break
			var wanted:String=["pulso","guia","presion"][phase-1]
			var body:Node2D
			for c:Dictionary in data.chapters:
				for gap:Dictionary in c.tests:
					for mover:Node2D in gap.movers:
						if mover.mode==wanted:body=mover;break
					if is_instance_valid(body):break
				if is_instance_valid(body):break
			if not is_instance_valid(body):failures+=1;break
			# Única colocación diagnóstica, dejar caer por física.
			body.reset_motion()
			hero.respawn(body.position-Vector2(0,8))
			for i in 55:
				await physics_frame
				await process_frame
			# Ocultar únicamente recordatorios del inicio que no corresponden a
			# este punto diagnóstico, sin editar ninguna interfaz del juego.
			var trail:=stage.get_node_or_null("TutiStoryTrail")
			if trail:
				trail.set_physics_process(false)
				trail.get("_banner").hide()
			game.get("_reward_toast").hide()
			game.set("_toast_seconds",0.0)
			await RenderingServer.frame_post_draw
			var out:=folder.path_join("bosque-v4-1-%d-%s-%dx%d.webp"%[phase,wanted,size.x,size.y])
			var err:=root.get_texture().get_image().save_webp(out,true,.88)
			failures+=int(err!=OK)
			print(out," ",err," pies=",hero.position," carga=",body.carries(hero))
			await AUDIO.flush(self)
			game.queue_free()
			await process_frame;await physics_frame
	await AUDIO.flush(self)
	quit(int(failures!=0))
