extends "res://tools/tests/test_forest_route.gd"
## Prueba física de las diez especies, sin convertir un caso sintético en partida humana.

var arena: Node2D


func _run() -> void:
	arena = Node2D.new()
	root.add_child(arena)
	var floor := _rectangle(Vector2(650, 625), Vector2(1300, 50))
	var barrier := _rectangle(Vector2(575, 446), Vector2(26, 305))
	hero = load("res://game/features/player/diego.tscn").instantiate()
	arena.add_child(hero)
	hero.set_physics_process(false)
	for kind: String in EnemyPursuitProfiles.MOTION:
		var flying: bool = kind in EnemyPursuitProfiles.FLYERS
		var height: float = 435.0 if flying else 600.0
		hero.respawn(Vector2(725, 600))
		hero.invulnerability = 99
		barrier.collision_layer = 1
		var enemy := _enemy(kind, Vector2(420, height))
		await step(15)
		check(enemy.behaviour == ForestEnemy.Behaviour.PATROL and not enemy.can_see_player(),
			kind + ": la pared oculta a Diego en la patrulla")
		barrier.collision_layer = 0
		await step(6)
		var before: Vector2 = enemy.position
		check(enemy.can_see_player() and enemy.behaviour == ForestEnemy.Behaviour.NOTICE and enemy._notice_seconds > 0.15,
			kind + ": al quitar la pared, detecta y avisa")
		await step(71)
		check(enemy.behaviour == ForestEnemy.Behaviour.CHASE and enemy.position.x > before.x + 33.0,
			kind + ": persigue hacia el último lugar visible y abandona el puesto")
		var remembered: float = enemy._last_seen_x
		barrier.position.x = 670
		barrier.collision_layer = 1
		hero.position.x = 865
		await step(12)
		check(not enemy.can_see_player() and is_equal_approx(remembered, enemy._last_seen_x),
			kind + ": no actualiza la posición a través de una pared")
		await step(100)
		check(enemy.behaviour in [ForestEnemy.Behaviour.RETURN, ForestEnemy.Behaviour.PATROL],
			kind + ": pierde el rastro y deja de perseguir")
		if flying:
			check(enemy.position.y <= height + ForestEnemy.FLIGHT_MAX_DIVE + 0.1
				and enemy.position.x <= enemy.patrol.y + ForestEnemy.FLIGHT_EXCURSION + 0.1,
				kind + ": no baja a suelo ni sale del corredor aéreo")
		enemy.reset_awareness()
		check(enemy.behaviour == ForestEnemy.Behaviour.PATROL and enemy.velocity.is_zero_approx()
			and (not flying or is_zero_approx(enemy.flight_seconds)),
			kind + ": reaparición restaura conocimiento, velocidad y reloj")
		enemy.queue_free()
		barrier.position.x = 575
		await step(2)
	barrier.queue_free()
	await step(2)
	var guard := _enemy("plumin", Vector2(420, 600))
	guard.sanctuaries = [Vector2(165, 600)]
	hero.respawn(Vector2(285, 600))
	await step(145)
	check(guard.position.x >= 165 + ForestEnemy.SANCTUARY_RADIUS + guard._half_width - 3.0,
		"El perseguidor no invade el radio del farol por el suelo")
	hero.respawn(Vector2(220, 600))
	await step(4)
	check(not guard.can_see_player() and guard.behaviour == ForestEnemy.Behaviour.RETURN and hero.health == 3,
		"Diego a salvo junto al farol no es un objetivo")
	guard.queue_free()
	floor.queue_free()
	arena.queue_free()
	await process_frame
	print("PERSECUCIÓN: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _enemy(kind: String, at: Vector2) -> ForestEnemy:
	var enemy := ForestEnemy.new()
	enemy.kind = kind
	enemy.position = at
	enemy.patrol = Vector2(at.x - 45, at.x + 60)
	enemy.player = hero
	arena.add_child(enemy)
	return enemy


func _rectangle(at: Vector2, dimensions: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = at
	body.collision_layer = 1
	body.collision_mask = 0
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = dimensions
	collider.shape = shape
	body.add_child(collider)
	arena.add_child(body)
	return body
