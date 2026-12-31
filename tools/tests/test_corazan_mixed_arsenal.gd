extends "res://tools/tests/test_boss_arsenal.gd"
## Los tres premios históricos son alternativas reales a golpear la perla con la brazada.

func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var id := "world_02"
	var profile := LevelProgress.new(scratch + ".progress")
	var collection := CollectionProgress.new(scratch + ".collection")
	for phase in range(1, 4):
		var stage_id := BossArsenal.stage_id(id, phase)
		profile.record_completion(stage_id, {})
		for n in BossArsenal.THRESHOLDS[phase - 1]:
			collection.collected["%s/leaf/%d" % [stage_id,n]] = {"level": stage_id, "kind": "leaf"}
	var scene := load(ForestAdventureCatalog.scene_for(id + "_boss", profile)) as PackedScene
	main = scene.instantiate()
	main.collection_progress = collection
	root.add_child(main)
	main.progress = profile
	stage = main.stage
	hero = main.player
	await step(6)
	check(stage.object_stations.size() == 4 and stage.pine_stations.size() == 2, "Tres recompensas y tres básicos renovables")
	for index in range(1,4):
		var item := stage.object_stations[index]
		check(item.definition == BossArsenal.definition_for(id,index), "Premio original de fase %d" % index)
		hero.respawn(_ammo_feet(item))
		hero.invulnerability = 99.0
		await step(6)
		await _pulse_throw(26)
		check(hero.held_object == item, "Se recoge premio %d sobre tierra firme" % index)
		check(await _hit_mixed_reward(stage.boss, item), "Transporte desde la cornisa y tiro submarino efectivo con premio %d" % index)
		stage.respawn_player()
		await step(4)
	for item in stage.pine_stations + stage.object_stations:
		item.position.x = -400.0
	await step(12)
	var recovered := true
	for item in stage.pine_stations + stage.object_stations:
		recovered = recovered and item.state == ThrowableObject.State.FREE and item.position.x > 90.0
	check(recovered, "Todas las municiones extraviadas vuelven al puesto")
	hero.respawn(_ammo_feet(stage.object_stations[3]))
	await step(6)
	await _pulse_throw(26)
	check(hero.held_object == stage.object_stations[3], "Objeto de premio en mano")
	hero._die()
	stage.respawn_player()
	check(hero.held_object == null and stage.object_stations[3].state == ThrowableObject.State.FREE
		and stage.object_stations[3].position.x == 537.0, "Restaurar objeto sostenido sin perder desbloqueo")
	for phase in range(1,4):
		check(BossArsenal.unlocked(collection,id,phase), "Conservar recompensa %d tras derrota" % phase)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	main.queue_free()
	await step(3)
	for kind in [".progress", ".collection"]:
		for suffix in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(scratch + kind + suffix)
	print("ARSENAL CORAZÁN INFANTIL V2: %d comprobaciones, %d fallos" % [checks,failures])
	quit(0 if failures == 0 else 1)
