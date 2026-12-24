extends "res://tools/tests/test_world_04.gd"
## Recorrido normal, checkpoints y persistencia sin mover a Diego a la meta.

var _retried: Dictionary = {}
var _paused_during_crossing := false
var _fastest := 0.0


func _ice_run(index: int) -> bool:
	_retried.clear()
	_paused_during_crossing = false
	_fastest = 0.0
	physics_frame.connect(_sample_speed)
	var complete := await super._ice_run(index)
	physics_frame.disconnect(_sample_speed)
	if not complete:
		return false
	var id := stage.DEFINITION.level_id
	var run := stage.get_node("IcePeaksRuns") as IcePeaksRuns
	var data := LevelProgress.new(main.progress.path)
	var stats: Dictionary = data.levels.get(id, {})
	check(stage.authored_rest_positions().size() == 3 and run.snow_bays.size() == 4,
		"%s conserva tres claros y cuatro bancos de nieve" % id)
	check(_retried.has(0) and _retried.has(1), "%s se recupera desde ambos faroles reales" % id)
	check(_paused_during_crossing, "%s pausa sin avanzar la física en plena carrera" % id)
	check(stage.completed and stage.collected_keys.size() == 3 and stage.exit_door.is_open,
		"%s cruza su meta al reunir tres piezas distintas" % id)
	check(data.is_completed(id) and int(stats.get("best_keys", 0)) == 3
		and is_equal_approx(float(stats.get("best_seconds", -1.0)), float(stage.seconds)),
		"%s guarda llaves y duración, verificadas al recargar" % id)
	check(ResourceLoader.exists(ForestAdventureCatalog.scene_for("world_04_boss", data), "PackedScene")
		and not data.is_completed("world_04_boss"), "%s deja accesible a Ventisquín sin simular victoria" % id)
	print("ACEPTACIÓN HIELO %s: %.2f s simulados, %.1f px/s pico en pista, %d llaves y %d faroles reintentados; combate aislado." %
		[id, stage.seconds, _fastest, stage.collected_keys.size(), _retried.size()])
	return true


func _move_to(x: float, limit: int = 1800) -> bool:
	var reached := await super._move_to(x, limit)
	var slot := stage.active_checkpoint_index
	if not reached or slot < 0 or stage.completed or _retried.has(slot):
		return reached
	await _extension_checkpoint(slot)
	return await super._move_to(x, limit)


func _extension_checkpoint(slot:int)->void:
	if slot<0 or _retried.has(slot):return
	_retried[slot] = true
	var keys := stage.collected_keys.duplicate()
	var target := stage.respawn_position
	var life_before := hero.health
	check(life_before == 2, "Farol %d: atravesarlo no cura" % (slot + 1))
	# Se inyecta la derrota, no el checkpoint: el menú normal hace el
	# reintento y el resto del recorrido continúa con controles virtuales.
	hero._die()
	main._resume()
	await step(6)
	check(not hero.dead and stage.active_checkpoint_index == slot and
		hero.position.distance_to(target) < 12.0 and stage.collected_keys == keys,
		"Farol %d: reintento normal en su suelo, conservando las llaves" % (slot + 1))
	hero.health = 2
	hero.invulnerability = 99999
	await step(1)


func _cross_descent(left: float) -> bool:
	var crossed := await super._cross_descent(left)
	if crossed and not _paused_during_crossing and absf(hero.velocity.x) > 20.0:
		hero.controls.clear_virtual()
		var before := hero.position
		var clock: float = stage.seconds
		paused = true
		await step(12)
		_paused_during_crossing = hero.position.is_equal_approx(before) and is_equal_approx(stage.seconds, clock)
		paused = false
	return crossed


func _sample_speed() -> void:
	if is_instance_valid(hero) and hero.ice_rink_active:
		_fastest = maxf(_fastest, absf(hero.velocity.x))
