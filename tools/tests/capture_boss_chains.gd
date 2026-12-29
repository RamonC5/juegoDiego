extends SceneTree
## Captura cada arena al tamaño de móvil: entrada, inicio del aviso y anticipación.
## Los objetos se desbloquean con una colección sintética, nunca con el perfil local.

var _path := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(960, 540)
	root.content_scale_size = Vector2i(1280, 720)
	_path = ProjectSettings.globalize_path("res://art/boss-chains")
	DirAccess.make_dir_recursive_absolute(_path)
	var fake_save := "user://boss-captures-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(fake_save)
	for world in range(1, 9):
		var id := "world_%02d" % world
		var collection := CollectionProgress.new(fake_save + ".collection")
		for level in range(1, 4):
			var stage_id := "%s_level_%02d" % [id, level]
			progress.record_completion(stage_id, {"keys": 3, "seconds": 1})
			for leaf in [12, 24, 36][level - 1]:
				collection.collected["%s/leaf/%d" % [stage_id, leaf]] = {
					"level": stage_id, "kind": "leaf"}
		var path := ForestAdventureCatalog.scene_for(id + "_boss", progress, true)
		if path.is_empty():
			push_error("No hay arena seleccionable para la captura de " + id)
			quit(1)
			return
		var game: Node2D = (load(path) as PackedScene).instantiate()
		game.collection_progress = collection
		root.add_child(game)
		current_scene = game
		game.settings.show_touch = true
		game.settings.classic_touch = false
		game.touch.refresh()
		var boss: Node2D = game.stage.boss
		for i in 32:
			await physics_frame
		if not await _frame_at(id + "-entrada"):
			await _finish(game, false)
			return
		var reached := false
		for i in 300:
			if _is_warning(boss):
				reached = true
				break
			await physics_frame
		if not reached or not await _frame_at(id + "-aviso"):
			push_error("No hay aviso en " + id)
			await _finish(game, false)
			return
		var duration: float = boss.warning_seconds() if boss is CampaignBoss else boss._warning_time()
		for i in roundi((duration - 0.12) * Engine.physics_ticks_per_second):
			await physics_frame
		if not _is_warning(boss) or not await _frame_at(id + "-anticipacion"):
			push_error("El aviso terminó antes del margen en " + id)
			await _finish(game, false)
			return
		game.queue_free()
		await process_frame
		progress.record_completion(id + "_boss", {"seconds": 1})
	DirAccess.remove_absolute(fake_save)
	DirAccess.remove_absolute(fake_save + ".bak")
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("CAPTURAS JEFES: 24 fotogramas de las ocho arenas")
	quit()


func _is_warning(boss: Node2D) -> bool:
	if boss is NudorBoss:
		return boss.state in [NudorBoss.State.SLAM_WARNING, NudorBoss.State.SWEEP_WARNING]
	if boss is CorazanBoss:
		return boss.state in [CorazanBoss.State.CLAW_WARNING, CorazanBoss.State.BELL_WARNING]
	return boss.state == CampaignBoss.State.WARNING


func _frame_at(name_: String) -> bool:
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if frame == null or frame.save_png(_path.path_join(name_ + ".png")) != OK:
		push_error("No se pudo guardar " + name_)
		return false
	return true


func _finish(game: Node2D, ok: bool) -> void:
	game.queue_free()
	await process_frame
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	quit(0 if ok else 1)
