extends SceneTree
## Captura cada arena al tamaño de móvil: dos avisos encadenados y apertura.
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
		game.player.invulnerability = 9999
		var boss: Node2D = game.stage.boss
		if not await _frame_at(boss, true, id + "-aviso-1"):
			await _finish(game, false)
			return
		if not await _wait_until(boss, true, false) or not await _wait_linked_warning(boss) \
			or not await _frame_at(boss, true, id + "-aviso-2"):
			await _finish(game, false)
			return
		if boss is CorazanBoss:
			if not await preload("res://tools/tests/corazan_fixture_driver.gd").open_from_fixture(self, game.stage, game.player):
				await _finish(game, false)
				return
		if not await _frame_at(boss, false, id + "-apertura"):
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


func _is_frame_state(boss: Node2D, warning: bool) -> bool:
	var state: int = boss.state
	if boss is NudorBoss:
		return state in [NudorBoss.State.SLAM_WARNING, NudorBoss.State.SWEEP_WARNING] if warning else state == NudorBoss.State.OPEN
	if boss is CorazanBoss:
		return state in [CorazanBoss.State.CLAW_WARNING, CorazanBoss.State.BELL_WARNING] if warning else state == CorazanBoss.State.OPEN
	return state == CampaignBoss.State.WARNING if warning else state == CampaignBoss.State.OPEN


func _wait_linked_warning(boss: Node2D) -> bool:
	for frame in 720:
		if _is_frame_state(boss, true):
			return true
		if _is_frame_state(boss, false):
			break
		await physics_frame
	push_error("La primera apertura ocurrió sin un segundo aviso en la secuencia")
	return false


func _wait_until(boss: Node2D, warning: bool, wanted: bool) -> bool:
	for frame in 720:
		if _is_frame_state(boss, warning) == wanted:
			return true
		await physics_frame
	push_error("El jefe no alcanzó el estado esperado para la captura")
	return false


func _frame_at(boss: Node2D, warning: bool, name_: String) -> bool:
	if not await _wait_until(boss, warning, true):
		return false
	for frame in 14:
		await physics_frame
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
