extends SceneTree
## Cámara de diagnóstico: centro a igual fracción de la pendiente real en
## ambas revisiones, sin sustituir el renderer ni simular victoria.
const AUDIO=preload("res://tools/tests/audio_cleanup.gd")
func _initialize(): _run.call_deferred()
func _tick(n):
	for _i in n:
		await physics_frame
		await process_frame
func _run():
	var out=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	for compact in [false,true]:
		root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
		root.content_scale_size=root.size
		for phase in [2,3]:
			var game=(load("res://game/boot/campaign/world_07/level_%02d.tscn"%phase) as PackedScene).instantiate()
			game.collection_progress=CollectionProgress.new("user://w7-ramp-v3-%d"%OS.get_process_id())
			root.add_child(game)
			current_scene=game
			game.settings.menu_reduced_motion=compact
			game.settings.show_touch=true
			game._apply_settings()
			game.touch.refresh()
			var secret=game.stage.campaign_secret
			var h=game.player
			h.set_physics_process(false)
			var start=Vector2(1011,144) if phase==3 else Vector2(985,932)
			var end=Vector2(1380,600)
			var loc=start.lerp(end,0.65)
			h.respawn(secret.to_global(loc))
			await _tick(12)
			await RenderingServer.frame_post_draw
			var p=out.path_join("7-%d-rampa-%d.webp"%[phase,root.size.x]);var ok=root.get_texture().get_image().save_webp(p,false,0.91)
			print("CAPTURA ",p," ",ok)
			await AUDIO.retire_scene(self,game)
			await _tick(2)
	await AUDIO.flush(self)
	quit()
