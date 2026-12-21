extends "res://tools/tests/test_tactical_fauna.gd"
## Usa la sonda de encuentro original en 1-3, en la escena de campaña real.
## Conserva el terreno/arte de ruta. Aísla solo la otra fauna en sus pasos
## de combate, conforme al contrato de test_tactical_fauna.


func _run() -> void:
	var compact := OS.get_environment("RITMO_RESOLUCION") == "960x540"
	root.size = Vector2i(960, 540) if compact else Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://ritmo-trompiz-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch + ".progress")
	var path := ForestAdventureCatalog.scene_for("world_01_level_03", progress)
	if not ResourceLoader.exists(path, "PackedScene"):
		push_error("No se abrió Bosque 1-3 desde el selector.")
		quit(2)
		return
	var game := (load(path) as PackedScene).instantiate() as Node2D
	game.collection_progress = CollectionProgress.new(scratch + ".collection")
	root.add_child(game)
	current_scene = game
	game.settings.show_touch = true
	game._apply_settings()
	game.touch.refresh()
	await _step(6)
	var stage := game.stage as ForestStage
	var heroes: Array = stage.enemies.filter(func(e):
		return e is BiomeEnemy and e.kind == "trompiz" and e._big_tactic != &"")
	_check(heroes.size() == 1, "un solo Trompiz grande en la fase real")
	if heroes.size() == 1:
		var big := heroes[0] as BiomeEnemy
		_check(is_equal_approx(big._home.x, 32695.0), "Trompiz del cruce integrado, no la colocación previa")
		var tangents := []
		for target in stage.throw_targets:
			if is_instance_valid(target) and target.active and absf(target.position.x - big._home.x) <= 740.0:
				tangents.append({"id":str(target.definition.mechanism_id), "x":target.position.x, "y":target.position.y})
		var proof := OS.get_environment("SUPER_DIEGO_TACTICAL_CAPTURE")
		if not proof.is_empty():
			var file := FileAccess.open(proof.path_join("dianas-cercanas.json"), FileAccess.WRITE)
			if file != null:
				file.store_line(JSON.stringify({"name":"Trompiz integrado", "at":[big._home.x,big._home.y],
					"radio_x":740,"dianas_activas":tangents}, "  "))
				file.close()
		print("TROMPIZ RITMO: dianas activas dentro de +/-740 px de la planta del encuentro: ", JSON.stringify(tangents))
		await _read_and_evade(game, stage, big, 1)
		await _canopy_upper_passage(game, big)
	await CLEAN.flush(self)
	game.queue_free()
	await process_frame
	print("TROMPIZ INTEGRADO: %d comprobaciones, %d fallos." % [checks, failures])
	quit(int(failures > 0))
