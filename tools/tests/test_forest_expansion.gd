extends SceneTree
## Bosque real: percepción, límites, dos marcas, recuperación y datos completos.

var main: Node2D
var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func step(count: int) -> void:
	for frame in count:
		await physics_frame
		await process_frame


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("%s %s" % ["OK" if ok else "FALLO", message])


func _run() -> void:
	main = load("res://game/boot/main.tscn").instantiate()
	main.collection_progress = CollectionProgress.new("user://collection-test_forest_expansion-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()])
	root.add_child(main)
	await step(8)
	var stage: ForestStage = main.stage
	var hero: DiegoPlayer = main.player
	check(stage.DEFINITION.width < 44600.0 and stage.DEFINITION.region_names.size() == 10, "10 tramos en el bosque condensado")
	check(stage.checkpoint_positions() == [stage.route_pacing.point(Vector2(12390, 600)), stage.route_pacing.point(Vector2(36390, 600))], "exactamente dos puntos de guardado sobre suelo firme")
	check(stage.enemies.size() <= 45 and stage.enemies.size() == stage.DEFINITION.enemy_kinds.size()
		and stage.DEFINITION.enemy_kinds.has("bananeco") and stage.DEFINITION.enemy_kinds.has("lenguin")
		and not stage.DEFINITION.enemy_kinds.has("terron"), "fauna exclusiva sin saturar el bosque condensado")
	check(stage.root_gates.size() == 9 and stage.bridges.size() == 4 and stage.moving_platforms.size() == 5 and stage.vine_crossings.size() == 1, "retos combinados de marcas, puentes y troncos")
	check(stage.level_keys.size() == 3 and stage.level_keys[0].position.x > stage.route_pacing.project(19800) and stage.level_keys[1].position.x > stage.route_pacing.project(31800) and stage.level_keys[2].position.x > stage.route_pacing.project(43800), "tres llaves repartidas por las tres rutas")
	var platform_count: int = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		if enemy.platform_guard:
			platform_count += 1
	var expected_guards := 0
	for index in stage.DEFINITION.enemy_spawns.size():
		var spec: Vector4 = stage.DEFINITION.enemy_spawns[index]
		if stage.enemies[index].is_flyer():
			continue
		for platform in stage.DEFINITION.raised_platforms:
			if absf(spec.y - platform.position.y) < 2.0 and spec.x >= platform.position.x and spec.x <= platform.end.x:
				expected_guards += 1
				break
	check(platform_count == expected_guards and platform_count >= 13, "los guardianes conservados reconocen los límites de sus repisas")
	# Percepción y aviso de una criatura terrestre real, sin interferencia.
	hero.set_physics_process(false)
	var first: BiomeEnemy = stage.enemies[0] as BiomeEnemy
	var reach := minf(110.0, float(first.design.reach) * 0.67)
	first.reset_awareness()
	hero.respawn(first.position - Vector2(reach, 0))
	hero.invulnerability = 99
	first.set_physics_process(true)
	await step(36)
	check(first.action == BiomeEnemy.Action.TELL and first.remaining > 0.0, "%s anticipa su ataque" % first.kind)
	var before: Vector2 = first.position
	var time_left := first.remaining
	main._toggle_pause()
	await step(30)
	check(first.position == before and first.remaining == time_left, "la pausa congela el aviso y el desplazamiento")
	main._resume()
	await step(80)
	check(first.strike_count > 0, "terminar el aviso activa el ataque específico")
	first.set_physics_process(false)
	first.reset_awareness()
	# La línea de visión usa la colisión del terreno.
	var wall := StaticBody2D.new()
	wall.position = first.position + Vector2(-reach * 0.50, -120)
	wall.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(26, 240)
	shape.shape = rectangle
	wall.add_child(shape)
	stage.add_child(wall)
	hero.respawn(first.position - Vector2(reach, 0))
	first.set_physics_process(true)
	await step(10)
	check(not first.can_see_player() and first.action == BiomeEnemy.Action.ROAM, "la visión no atraviesa paredes")
	wall.queue_free()
	await step(36)
	check(first.action == BiomeEnemy.Action.TELL or first.action == BiomeEnemy.Action.STRIKE, "retirar la pared permite detectar de nuevo")
	first.set_physics_process(false)
	first.reset_awareness()
	# Las patrullas tranquilas conservan los apoyos originales del nivel real.
	for index in [3, 4]:
		var guard: ForestEnemy = stage.enemies[index]
		guard.set_physics_process(true)
		hero.dead = true
		hero.position = guard.position
		await step(180)
		check(guard.position.x >= guard.movement_bounds.x - 0.1 and guard.position.x <= guard.movement_bounds.y + 0.1 and absf(guard.position.y - guard._home.y) < 2, "%s patrulla sin caerse al estar tranquilo" % guard.kind)
		hero.dead = false
		guard.set_physics_process(false)
		guard.reset_awareness()
		check(guard.position == guard._home and not guard._has_pursued, "el farol restablece el origen y la patrulla de %s" % guard.kind)
	# Suelo: frenar ante el vacío, incluso con el objetivo visible al otro lado.
	var edge: ForestEnemy = stage.enemies[0]
	edge.reset_awareness()
	hero.respawn(Vector2(1800, 600))
	edge.set_physics_process(true)
	await step(300)
	check(edge.position.x <= edge.movement_bounds.y + 0.1 and absf(edge.position.y - 600.0) < 2, "el perseguidor del suelo frena antes del hueco")
	edge.set_physics_process(false)
	# El paso cerrado bloquea también una carrera con salto; no se elude por arriba.
	hero.set_physics_process(true)
	hero.respawn(stage.root_gates[0].position - Vector2(150, 0))
	hero.invulnerability = 99
	await step(3)
	hero.controls.automatic_run = true
	hero.controls.full_jump = true
	hero.controls.set_virtual_axis(1)
	hero.controls.set_virtual_action(&"jump", true)
	await step(100)
	hero.controls.clear_virtual()
	check(hero.position.x < stage.root_gates[0].position.x - 20, "las raíces cerradas bloquean una carrera y salto completo")
	hero.set_physics_process(false)
	# El ensayo conserva dos marcas; el portón repetido 03 se abre con una.
	for index in stage.root_gates.size():
		var gate: ForestRootGate = stage.root_gates[index]
		var stations: Array[RootBridgeDefinition] = gate.definition.stations
		if gate.has_meta(&"forest_rhythm_passage"):
			check(gate.is_open and gate.activated.is_empty() and stations.all(func(s: RootBridgeDefinition):
				return not stage._mechanism_ammo.has(s.mechanism_id)), "el paso sin dianas conserva los ID de autoría, no reinstala marcas")
			continue
		var required := 1 if gate.definition.gate_id == &"raices_03" else 2
		check(stations.size() == required and stations.all(func(s: RootBridgeDefinition): return s.pine_position.x < gate.position.x), "paso %d tiene sus puestos antes de las raíces" % index)
		for count in stations.size():
			var station := stations[count]
			stage._on_mechanism_activated(station.mechanism_id)
			await step(1)
			var last := count + 1 == required
			check(gate.is_open == last and not gate._shape.disabled,
				"paso %d acepta sus marcas sin atravesar la madera que aún ocupa el paso" % index)
			stage._on_mechanism_activated(station.mechanism_id)
			check(gate.activated.size() == count + 1, "paso %d no duplica marcas" % index)
			if last:
				await step(32)
				check(gate._shape.disabled and is_equal_approx(gate._lift_progress, 1.0)
					and gate._roots.position.y < -1200.0, "paso %d termina el retiro físico breve" % index)
	# Activar el farol conserva progreso y salud; no es una fuente de curación.
	hero.set_physics_process(true)
	hero.respawn(stage.checkpoint_positions()[0])
	hero.health = 1
	stage._on_checkpoint(hero, 0)
	check(hero.health == 1 and hero.maximum_health == 3, "un punto nuevo conserva las vidas actuales y su máximo")
	stage._on_checkpoint(hero, 0)
	check(hero.health == 1, "repetir el mismo punto tampoco cura")
	stage.level_keys[0]._on_body_entered(hero)
	stage.respawn_player()
	await step(4)
	await step(3)
	check(stage.collected_keys == [0] and stage.root_gates.slice(0, 2).all(func(g: ForestRootGate): return g.is_open and g._shape.disabled), "el reintento conserva la llave y los dos portones anteriores al primer punto")
	var rebuilt := stage.root_gates.slice(2).all(func(g: ForestRootGate) -> bool:
		if not g.activated.is_empty():
			return false
		return g.is_open if g.has_meta(&"forest_rhythm_passage") else (not g.is_open and not g._shape.disabled))
	check(rebuilt, "los portones posteriores vuelven a exigir sus marcas; el paso natural sigue abierto")
	check(stage.activated_mechanisms.size() == 4 and stage.bridges[0].state == RootBridge.State.CLOSED, "las marcas anteriores se conservan sin abrir puentes que no se resolvieron")
	check(stage.enemies.filter(func(e: ForestEnemy): return is_instance_valid(e) and e.active and e.spawn_index >= 17).all(func(e: ForestEnemy): return (not e is BiomeEnemy or (e as BiomeEnemy).action == BiomeEnemy.Action.ROAM)), "reaparecer borra el estado de alerta de las patrullas posteriores")
	stage._on_goal(hero)
	check(not stage.completed, "una llave mantiene bloqueada la salida ampliada")
	var active_leaves: int = 0
	for leaf in stage.collectibles:
		if leaf.visible and not leaf.crystal:
			active_leaves += 1
	check(active_leaves > 0 and active_leaves < stage.total_leaves and stage.total_leaves <= 100,
		"aunque hay menos objetos, solo se animan y detectan los de la zona cercana")
	for leaf in stage.collectibles:
		if leaf.visible and not leaf.taken:
			leaf._on_body_entered(hero)
			check(leaf.taken and not leaf.is_processing(), "una hoja recogida deja de consumir animación")
			break
	hero.set_physics_process(false)
	hero.gain_bonus_heart()
	for checkpoint in [1]:
		hero.health = 2
		stage._on_checkpoint(hero, checkpoint)
		check(hero.health == 2 and hero.maximum_health == 4, "el punto %d tampoco cura con el corazón secreto desbloqueado" % checkpoint)
	hero.health = 1
	stage._on_checkpoint(hero, 0)
	stage._on_checkpoint(hero, 2)
	check(hero.health == 1 and stage.active_checkpoint_index == 1, "volver atrás o pasar un índice inexistente conserva vidas y el último punto")
	main.queue_free()
	paused = false
	await step(3)
	print("RESULTADO AMPLIACIÓN: %d comprobaciones, %d fallos" % [checks, failures])
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	quit(0 if failures == 0 else 1)
