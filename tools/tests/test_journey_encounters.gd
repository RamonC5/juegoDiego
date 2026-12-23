extends SceneTree
## Los retos utilizan la fauna, escenas, física y recogibles reales.
const PLAN := preload("res://game/features/enemies/fauna/journey_encounters.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	if not ok:
		print("FALLO: ", label)


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://journey-encounters-%d" % OS.get_process_id()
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
			var assigned: Dictionary = stage.get_meta(&"journey_encounters", {})
			var roles: Dictionary = {}
			_check(assigned.size() == 2, id + ": una práctica y un desafío en cuerpos existentes")
			for i in assigned:
				var enemy := stage.enemies[i] as BiomeEnemy
				var role: StringName = assigned[i].role
				roles[role] = enemy
				_check(enemy != null and enemy.encounter_role == role and enemy.active,
					id + ": el rol activa el comportamiento de la instancia real")
			_check(roles.size() == 2 and roles.has(PLAN.LESSON) and roles.has(PLAN.CROSSING)
				and roles[PLAN.LESSON].kind != roles[PLAN.CROSSING].kind,
				id + ": dos especies y dos decisiones")
			if roles.has(PLAN.LESSON):
				var teacher: BiomeEnemy = roles[PLAN.LESSON]
				_check(teacher._home.x < lerpf(stage.DEFINITION.spawn.x, stage.DEFINITION.goal.x, 0.20)
					and teacher._home.x > stage.DEFINITION.spawn.x + 260.0
					and is_equal_approx(teacher._home.y, 600.0), id + ": primera oportunidad en suelo, antes de la quinta parte")
			var guards_ok := true
			for enemy: BiomeEnemy in roles.values():
				for at in stage.authored_rest_positions():
					guards_ok = guards_ok and absf(enemy._home.x - at.x) >= 300.0
			_check(guards_ok and stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2
				and stage.collectibles.size() + stage.fragments.size() == [74, 80, 86][phase - 1],
				id + ": no invade descansos ni toca llaves o colección")
			if world == 1 and phase == 1 and roles.has(PLAN.LESSON):
				await _tongue(main, roles[PLAN.LESSON], roles.get(PLAN.CROSSING))
			if world == 2 and roles.has(PLAN.CROSSING):
				var leaper: BiomeEnemy = roles[PLAN.CROSSING]
				var water := leaper.get("water") as CoralWater
				_check(leaper.kind == "brincamar" and water != null and not water.sealed,
					id + ": el pez elegido enseña su salto en la balsa abierta, no dentro de una pared")
			main.queue_free()
			await _step(3)
	for name in [scratch, scratch + ".collection"]:
		for suffix in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(name + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("ENCUENTROS DEL RESCATE: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _tongue(main: Node2D, teacher: BiomeEnemy, monkey: BiomeEnemy) -> void:
	var hero: DiegoPlayer = main.player
	_check(teacher.kind == "lenguin" and is_instance_valid(monkey) and monkey.kind == "bananeco"
		and monkey._home.y < teacher._home.y - 100,
		"Bosque 1-1: lengua a ras de suelo y plátano desde la rama")
	for other in main.stage.enemies:
		if other != teacher:
			other.set_physics_process(false)
			other._contact.monitoring = false
			other._stomp.collision_layer = 0
			other.collision_layer = 0
	hero.respawn(teacher._home - Vector2(93.0, 0.0))
	hero.invulnerability = 0.0
	for tick in 75:
		await _step(1)
		if teacher.action == BiomeEnemy.Action.TELL:
			break
	# La nueva preparación puede ajustar un ángulo bajo según Diego. El
	# aviso final se fija con margen de reacción, no en el primer cuadro.
	while teacher.action == BiomeEnemy.Action.TELL and teacher.forest_ai and not teacher.forest_plan_locked:
		await _step(1)
	var line := teacher._locked_lateral_tip
	var root := Vector2(teacher.forest_attack_plan.get("origin", teacher._locked_lateral_origin))
	var angle := atan2(absf(line.y - root.y), absf(line.x - root.x))
	_check(teacher.action == (BiomeEnemy.Action.STRIKE if teacher.forest_ai else BiomeEnemy.Action.TELL) and (teacher.forest_preparation_seconds if teacher.forest_ai else teacher.duration) >= 0.90 - 1.0 / Engine.physics_ticks_per_second
		and line.x < root.x and angle <= PI / 12.0 + 0.001
		and (not teacher.forest_ai or (teacher.forest_plan_locked and teacher.forest_lock_seconds == 0.0 and teacher.forest_preparation_seconds >= 0.42 - 0.0001)),
		"Lengüín: compromete el carril bajo (máximo 15°) con tiempo de reaccionar: %s %.3f %.3f" % [teacher.action, angle, teacher.forest_preparation_seconds])
	_check(not monkey._local_turn_available(),
		"Bosque 1-1: la patrulla de rama cede el turno a la lengua, no atacan las dos a la vez")
	var health := hero.health
	# Esperar el compromiso y saltar por encima de esa línea fija.
	while teacher.action == BiomeEnemy.Action.TELL and teacher.remaining > 0.17:
		await _step(1)
	hero.controls.set_virtual_action(&"jump", true)
	await _step(20)
	hero.controls.clear_virtual()
	_check(teacher._locked_lateral_tip.is_equal_approx(line) and hero.health == health
		and hero.position.y < teacher._home.y - 45, "Lengüín: saltar de verdad evita el golpe sin que este siga a Diego")
	while teacher.action == BiomeEnemy.Action.STRIKE:
		await _step(1)
	_check(teacher.action == BiomeEnemy.Action.RECOVER and teacher.remaining >= 1.65,
		"Lengüín: apertura para continuar o pisar")
	# Se coloca a Diego en caída, y el contacto del pie del juego hace
	# el resto. No se llama directamente al método stomp ni al daño.
	hero.respawn(teacher.position - Vector2(0, 157))
	await _step(30)
	_check(not teacher.active and hero.health == health and not hero.dead,
		"Lengüín: el pie de Diego lo derrota físicamente durante la apertura")
	# La animación de derrota libera el cuerpo, pero la fase guarda
	# su hueco para poder regenerarlo si Diego pierde una vida.
	var defeated_index := teacher.spawn_index
	await _step(70)
	_check(not is_instance_valid(main.stage.enemies[defeated_index]),
		"Bosque 1-1: el enemigo derrotado ya no existe, su hueco sigue indexado")
	_check(monkey._local_turn_available(),
		"Bosque 1-1: la patrulla continúa tras liberarse el enemigo derrotado")
