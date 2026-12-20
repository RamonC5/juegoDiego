extends SceneTree
## Variantes grandes en las escenas reales. El mismo enemigo existente
## conserva su índice; una mirada amplia no sustituye un obstáculo físico.
const LARGE := preload("res://game/features/enemies/fauna/big_encounter_plan.gd")
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, words: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", words])


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var scratch := "user://guardian-fauna-%d" % OS.get_process_id()
	for world in range(1,9):
		var id := "world_%02d" % world
		var phase: int = LARGE.PICKS[world - 1][0]
		var records := ForestAdventureCatalog.levels_for(id)
		for index in range(3):
			var entry: Dictionary = records[index]
			var game: Node2D = (load(entry.scene) as PackedScene).instantiate()
			game.collection_progress = CollectionProgress.new(scratch)
			root.add_child(game)
			await _step(3)
			var stage: ForestStage = game.stage
			var idx: int = stage.get_meta(&"big_fauna_index", -1)
			var giants := stage.enemies.filter(func(e): return e is BiomeEnemy and e._big_tactic != &"")
			_check(giants.size() == int(index + 1 == phase) and stage.level_keys.size() == 3 and
				stage.checkpoint_positions().size() == 2, entry.id + ": encuentro único y tres llaves/dos faroles")
			if index + 1 == phase and idx >= 0 and giants.size() == 1:
				var big := stage.enemies[idx] as BiomeEnemy
				var stock := BiomeFauna.profile(big.kind)
				_check(big == giants[0] and big.kind == LARGE.PICKS[world - 1][1]
					and big._height >= float(stock.height) * 1.65 and big._stomp.half_width > float(stock.half_width)
					and (big.get_child(0) as CollisionShape2D).shape.size.y >= 88.0,
					id + ": arte, cuerpo y pisotón amplían la misma instancia")
				_check(big.sanctuaries.all(func(p: Vector2): return absf(big._home.x - p.x) >= 350.0),
					id + ": no amenaza el arranque ni los faroles")
				if world == 2:
					_check(is_instance_valid(big.get("water")) and absf(big._home.x - stage.ocean_passages.filter(
						func(p): return p.habitat == &"wreck")[0].point.x) < 510.0,
						"Pinzamarea grande comparte agua y queda tras el ancla del pecio")
				if world == 8:
					var field: Node2D = stage.get("volcano_lava")
					_check(big.design.attack == "charge" and field.pools.all(func(p): return not p.vented or \
						absf(big._home.x - float(p.vent)) >= 370.0), "Carbonujo rueda fuera de los surtidores")
				if world in [1,2,8]:
					await _read_and_evade(game, stage, big, world)
			await CLEAN.flush(self)
			game.queue_free()
			await _step(3)
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await CLEAN.flush(self)
	print("FAUNA DE GRAN FORMATO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _read_and_evade(game: Node2D, stage: ForestStage, big: BiomeEnemy, world: int) -> void:
	var hero: DiegoPlayer = game.player
	for enemy in stage.enemies:
		if enemy != big:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
	var center := big.position + Vector2(-125.0, -72.0 if world == 2 else 0.0)
	hero.respawn(center)
	hero.health = 3
	var seen := false
	for i in 145:
		await _step(1)
		if big.action == BiomeEnemy.Action.TELL:
			seen = true
			break
	_check(seen and big.duration >= 0.99 and big._turn < 0.0, "Gigante %d: ve a Diego, avisa un segundo y fija el lado" % world)
	if not seen:
		return
	var launch_direction := big._turn
	var tip := big._locked_lateral_tip
	var armor_checked := false
	var proof_path := OS.get_environment("SUPER_DIEGO_TACTICAL_CAPTURE")
	if not proof_path.is_empty() and DisplayServer.get_name() != "headless":
		if is_instance_valid(game._reward_toast):
			game._reward_toast.hide()
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png(proof_path.path_join("8-mundos-tactico-%02d.png" % world)) == OK,
			"Captura del aviso del gigante en partida")
	for i in 120:
		if big.remaining < 0.25 or big.action == BiomeEnemy.Action.STRIKE:
			if world == 2:
				hero.controls.set_virtual_swim_direction(Vector2(0, -1))
			elif i % 16 == 0:
				hero.controls.request_tap_jump()
			hero.controls.set_virtual_axis(-1.0 if world != 2 else 0.0)
		await _step(1)
		if world == 8 and big.action == BiomeEnemy.Action.STRIKE and not armor_checked:
			var shot := ThrowableObject.new()
			stage.add_child(shot)
			shot.set_physics_process(false)
			shot.state = ThrowableObject.State.THROWN
			shot.velocity = Vector2(260.0, 0)
			big.receive_thrown_hit(shot)
			_check(big.active, "La coraza de Carbonujo protege solo mientras rueda")
			armor_checked = true
			shot.queue_free()
		if big.action == BiomeEnemy.Action.RECOVER:
			break
	_check(big.action == BiomeEnemy.Action.RECOVER and big._turn == launch_direction and hero.health == 3,
		"Gigante %d: escape real; el ataque no gira ni aumenta daño" % world)
	if world == 8:
		var shot := ThrowableObject.new()
		stage.add_child(shot)
		shot.set_physics_process(false)
		shot.state = ThrowableObject.State.THROWN
		shot.velocity = Vector2(260.0, 0)
		big.receive_thrown_hit(shot)
		_check(armor_checked and not big.active, "Al salir del caparazón, basta un solo lanzamiento")
		shot.queue_free()
	if world == 2:
		_check(big._locked_lateral_tip.is_equal_approx(tip) and hero.controls.swimming,
			"La pinza mantiene su trayectoria y Diego encuentra espacio arriba sin salir del agua")
