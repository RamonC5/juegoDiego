extends SceneTree
## Las tres fases de los ocho mundos: instancias normales, contacto y orden,
## aviso sin daño, revelado, reintento y palpación clásica en Bosque 1-2.

const AUDIO_CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const PLAN := preload("res://game/features/enemies/fauna/fauna_entrance_plan.gd")
var checks: int
var failures: int
var reveals: Dictionary


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> bool:
	checks += 1
	failures += int(not ok)
	if not ok:
		print("FALLO: ", label)
	return ok


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://fauna-entrances-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", true)
	for world in range(1, 9):
		for phase in range(1, 4):
			var id := "world_%02d_level_%02d" % [world, phase]
			var path := ForestAdventureCatalog.scene_for(id, progress, true)
			var main: Node2D = (load(path) as PackedScene).instantiate()
			main.collection_progress = CollectionProgress.new(scratch + ".collection")
			root.add_child(main)
			current_scene = main
			await _step(3)
			var stage: ForestStage = main.stage
			var assignments: Dictionary = stage.get_meta(&"fauna_entrances", {})
			var roster: Dictionary = {}
			for actor in stage.enemies:
				roster[actor.kind] = 1 + int(roster.get(actor.kind, 0))
			var native: Array[Dictionary] = BiomeFauna.active_roster(world, phase)
			_check(assignments.size() >= 2 and roster.size() == phase + 2, id + ": variantes con reparto 3/4/5")
			var selected: BiomeEnemy
			var intro_count := 0
			for i in assignments:
				var actor := stage.enemies[i] as BiomeEnemy
				var spec := stage.DEFINITION.enemy_spawns[i]
				_check(actor.entrance_cue == PLAN.BIOMES[world - 1] and actor.entrance_progress == 0.0
					and not actor.entrance_ready and not actor.get_collision_layer_value(3)
					and not actor._stomp.enabled and actor.has_visible_art()
					and actor.mount_target_point() == Vector2.INF and not actor.can_see_player(),
					id + ": arte existente y ciego, sin cuerpo ni pisotón antes del aviso")
				_check(PLAN._safe_site(stage, spec, bool(assignments[i].first)), id + ": señal fuera de inicio, faroles, llaves y secreto")
				if bool(assignments[i].first):
					intro_count += 1
					selected = actor
			if phase == 1 and not assignments.is_empty():
				selected = stage.enemies[assignments.keys().front()] as BiomeEnemy
			if phase > 1:
				var recent := str(native.back().id)
				var leading_count := int(roster.get(recent, 0))
				var older_counts := roster.values().filter(func(count: int): return count >= leading_count)
				_check(intro_count == 1 and is_instance_valid(selected) and selected.kind == recent
					and older_counts.size() == 1, id + ": una sola primera presentación y especie nueva más frecuente")
				if is_instance_valid(selected):
					var span := stage.DEFINITION.goal.x - stage.DEFINITION.spawn.x
					_check(selected._home.x - BiomeEnemy.ENTRANCE_LEAD >= stage.DEFINITION.spawn.x + 0.20 * span,
						id + ": ni la señal de entrada de la especie nueva invade el primer quinto")
					var first_x := INF
					for i in stage.DEFINITION.enemy_spawns.size():
						if stage.DEFINITION.enemy_kinds[i] == recent:
							first_x = minf(first_x, stage.DEFINITION.enemy_spawns[i].x)
					_check(selected._home.x == first_x,
						"%s: el primer ejemplar lleva el aviso (%.0f/%.0f)" % [id, selected._home.x, first_x])
			if is_instance_valid(selected):
				if world == 1 and phase == 2:
					await _through_touch(main, selected)
				await _reveal(stage, selected, id)
				reveals[world] = true
			main.queue_free()
			await _step(3)
			progress.record_completion(id, {})
		progress.record_completion("world_%02d_boss" % world, {})
	_check(reveals.size() == 8, "se ejecutó una aparición real en todos los mundos")
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await AUDIO_CLEANUP.flush(self)
	print("ENTRADAS DE FAUNA: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _through_touch(main: Node2D, actor: BiomeEnemy) -> void:
	var hero: DiegoPlayer = main.player
	main.settings.classic_touch = true
	main.settings.legacy_touch_zones = true
	main.settings.left_handed = false
	main.touch.refresh()
	for enemy in main.stage.enemies:
		if enemy != actor:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._stomp.collision_layer = 0
			enemy._contact.monitoring = false
	hero.respawn(Vector2(actor._home.x - BiomeEnemy.ENTRANCE_LEAD - 37.0, actor._home.y))
	await _step(5)
	var at := Vector2(main.touch.size.x * 0.73, main.touch.size.y * 0.65)
	var down := InputEventScreenTouch.new()
	down.index = 3
	down.position = at
	down.pressed = true
	root.push_input(down, true)
	var drag := InputEventScreenDrag.new()
	drag.index = down.index
	drag.position = at + Vector2(float(main.touch._travel) * 1.4, 0)
	root.push_input(drag, true)
	await _step(28)
	down.position = drag.position
	down.pressed = false
	root.push_input(down, true)
	_check(hero.position.x > actor._home.x - BiomeEnemy.ENTRANCE_LEAD
		and actor.entrance_progress > 0.0 and actor.entrance_progress < 1.0,
		"Bosque 1-2: el gesto clásico de verdad se acerca y lee el aviso")
	main.stage.respawn_player()


func _reveal(stage: ForestStage, actor: BiomeEnemy, id: String) -> void:
	var hero := stage.player
	for enemy in stage.enemies:
		if enemy != actor:
			enemy.set_physics_process(false)
	hero.set_physics_process(false)
	hero.invulnerability = 0.0
	hero.position = actor.position - Vector2(BiomeEnemy.ENTRANCE_LEAD + 65, 0.0)
	var water := actor.get("water") as Node2D
	if water != null:
		hero.swim_water = water
	await _step(5)
	_check(actor.entrance_progress == 0.0 and not actor.entrance_ready, id + ": espera a que se llegue")
	var health := hero.health
	for stop in stage.authored_rest_positions():
		if stop.distance_to(actor.position) < BiomeEnemy.ENTRANCE_LEAD:
			hero.position = stop
			await _step(65)
			_check(health == hero.health and actor.entrance_progress == 0.0,
				id + ": el farol cercano no activa la entrada ni recibe daño")
	hero.position = actor.position
	await _step(18)
	var shot := ThrowableObject.new()
	shot.definition = ThrowableCatalog.DEFINITIONS[2]
	shot.position = hero.position - Vector2(70, 76)
	stage.add_child(shot)
	shot.state = ThrowableObject.State.THROWN
	shot.velocity = Vector2(330, 0)
	_check(shot.can_cause_thrown_damage(), id + ": proyectil real armado para comprobar refugio")
	actor.receive_thrown_hit(shot)
	_check(actor.active, id + ": un lanzamiento no derrota a un cuerpo aún oculto")
	shot.queue_free()
	_check(actor.entrance_progress > 0.15 and actor.entrance_progress < 0.80
		and not actor.entrance_ready and not actor.get_collision_layer_value(3)
		and not actor._stomp.enabled and not actor.defeat_by_mount(hero.position)
		and actor.action == BiomeEnemy.Action.ROAM and hero.health == health,
		id + ": la señal cuenta antes del cuerpo, sin daño ni ataque invisible")
	await _step(45)
	_check(actor.entrance_progress == 1.0 and not actor.entrance_ready and hero.health == health,
		id + ": no se vuelve sólido dentro de Diego al acabar el aviso")
	hero.position = actor.position - Vector2(220, 0.0)
	await _step(4)
	_check(actor.entrance_ready and actor.get_collision_layer_value(3) and actor._stomp.enabled
		and actor.mount_target_point().is_finite(), id + ": reaparece con sus sensores y ataques normales")
	stage.respawn_player()
	await _step(5)
	if actor._home.x > hero.position.x:
		_check(actor.entrance_progress == 0.0 and not actor.entrance_ready and actor.active
			and actor.action == BiomeEnemy.Action.ROAM, id + ": reintento del tramo rearma una entrada, no otro cuerpo")
	else:
		_check(actor.entrance_ready and actor.active, id + ": no rearma la llegada consolidada tras el farol")
