extends "res://tools/tests/test_swamp_fauna.gd"
## Render aislado del salto en Compatibility, sin alterar fauna ni pausar.
## Sólo coloca a Diego sobre la cubierta antes de que la gravedad haga contacto.


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://swamp-fauna-surface-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	main = (load(ForestAdventureCatalog.scene_for("world_06_level_03", progress)) as PackedScene).instantiate()
	main.collection_progress = CollectionProgress.new(scratch + ".collection")
	root.add_child(main)
	current_scene = main
	stage = main.stage
	hero = stage.player
	await _step(6)
	var actor := stage.enemies[24] as BiomeEnemy
	var channel := actor.get("_water_channel") as RootSwamp
	var raft := channel.raft
	hero.respawn(raft.global_position - Vector2(0, 30.0), 3)
	hero.invulnerability = 0.0
	for tick in 65:
		await _step(1)
		if raft.carries(hero):
			break
	if _check(raft.carries(hero) and await _approach_surface(actor, channel),
			"6-3: contacto, desplazamiento por peso y aviso real con toda la fauna activa"):
		_check(hero.health == 3 and actor.duration >= 1.25, "aviso antes del daño")
		var peak: Vector2 = actor.get("_surface_peak")
		await _capture("turbiona-salto-aviso")
		var captured := false
		for tick in 230:
			_trim(raft, 0.0)
			await _step(1)
			if not captured and actor.action == BiomeEnemy.Action.STRIKE and 1.0 - actor.remaining / actor.duration >= 0.48:
				captured = true
				_check(actor.global_position.y < actor.call("_water_surface_y") - 25.0 and hero.health == 3,
						"pez realmente sobre el agua, Diego conserva sus tres vidas")
				await _capture("turbiona-salto-real")
			if actor.action == BiomeEnemy.Action.RECOVER:
				break
		hero.controls.clear_virtual()
		_check(captured and hero.health == 3 and raft.carries(hero) and absf(channel.speed) < 8.0 and hero.position.x < peak.x - 125.0,
				"frenada en cubierta física, recorrido esquivable")
		var crossed: bool = await STEER.ride(self, hero, channel, 1.0, false)
		_check(crossed and hero.health == 3, "otro amarre alcanzado con toda la fauna activa")
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	current_scene = null
	main.queue_free()
	await _step(4)
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	print("CAPTURA SALTO PANTANO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)
