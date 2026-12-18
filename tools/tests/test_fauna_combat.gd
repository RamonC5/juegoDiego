extends SceneTree
## Contrato de combate: cada ficha real usa su aviso y ejecuta su ataque.
## Un banco aislado prueba golpes/esquivas sin modificar las aventuras.
const DIEGO := preload("res://game/features/player/diego.tscn")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("%s %s" % ["OK" if ok else "FALLO", message])


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _floor(at: Vector2, dimensions: Vector2) -> StaticBody2D:
	var ground := StaticBody2D.new()
	ground.collision_layer = 1
	ground.position = at
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = dimensions
	shape.shape = box
	ground.add_child(shape)
	return ground


func _actor(data: Dictionary, hero: DiegoPlayer, stage: Node2D) -> BiomeEnemy:
	var enemy := BiomeEnemy.new()
	enemy.design = data
	enemy.kind = data.id
	enemy.spawn_index = 0
	var y := 610.0
	match str(data.habitat):
		"air": y = 470.0
		"perch": y = 430.0
		"water": y = 685.0
	enemy.position = Vector2(560, y)
	enemy.patrol = Vector2(470, 650)
	enemy.movement_bounds = Vector2(360, 800)
	enemy.player = hero
	stage.add_child(enemy)
	return enemy


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var stage := Node2D.new()
	root.add_child(stage)
	stage.add_child(_floor(Vector2(650, 645), Vector2(1300, 70)))
	var hero := DIEGO.instantiate() as DiegoPlayer
	hero.position = Vector2(1200, 610)
	stage.add_child(hero)
	hero.set_physics_process(false)
	var types: Array[Dictionary] = []
	for world in range(1, 9):
		types.append_array(BiomeFauna.roster(world))
	_check(types.size() == 40, "40 fichas reales en el banco de ataque")
	for data: Dictionary in types:
		var aquatic: bool = data.habitat == "water"
		var floor: StaticBody2D = stage.get_child(0)
		floor.position.y = 835.0 if aquatic else 645.0
		var enemy := _actor(data, hero, stage)
		var dy := 20.0 if data.habitat in ["perch", "air"] else 0.0
		if data.attack == "banana":
			dy = 120.0
		elif data.attack == "breach":
			dy = -62.0
		hero.respawn(enemy.position + Vector2(minf(float(data.reach) * 0.54, 112.0), dy))
		hero.invulnerability = 0
		hero.health = 3
		await _step(27)
		var first: BiomeEnemy.Action = enemy.action
		await _step(8)
		_check(first == BiomeEnemy.Action.TELL and enemy.action == BiomeEnemy.Action.TELL and hero.health == 3,
			"%s: aviso visible e inocuo al detectar a Diego" % data.name)
		if enemy.action == BiomeEnemy.Action.TELL:
			var delta: Vector2 = enemy.aimed_at
			var before: float = enemy.remaining
			paused = true
			await _step(5)
			_check(is_equal_approx(before, enemy.remaining), "%s: la pausa congela el aviso" % data.name)
			paused = false
			hero.position.x += 8
			await _step(5)
			_check(enemy.aimed_at == delta, "%s: no sigue al jugador durante el aviso" % data.name)
		for f in 110:
			if enemy.strike_count > 0 and enemy.action == BiomeEnemy.Action.RECOVER:
				break
			await _step(1)
		_check(enemy.strike_count == 1 and enemy.action == BiomeEnemy.Action.RECOVER,
			"%s: ejecuta %s y deja una apertura" % [data.name, data.attack])
		enemy.reset_awareness()
		_check(enemy.action == BiomeEnemy.Action.ROAM and enemy._attacks.is_empty() and enemy._trace.is_empty(),
			"%s: reaparición limpia proyectiles y memoria" % data.name)
		enemy.queue_free()
		await _step(1)
	await _checks_examples(stage, hero, types)
	stage.queue_free()
	await _step(2)
	print("ATAQUES DE FAUNA: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _checks_examples(stage: Node2D, hero: DiegoPlayer, data: Array[Dictionary]) -> void:
	for attack in ["tongue", "banana", "breach"]:
		var configurations := data.filter(func(entry: Dictionary) -> bool: return entry.attack == attack)
		if not configurations.is_empty():
			configurations.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				return str(a.id) == "lenguin" and str(b.id) != "lenguin")
		if configurations.is_empty():
			_check(false, "Existe un perfil para %s" % attack)
			continue
		var floor: StaticBody2D = stage.get_child(0)
		floor.position.y = 835.0 if attack == "breach" else 645.0
		var enemy := _actor(configurations[0], hero, stage)
		var target := enemy.position + Vector2(82.0, 0)
		if attack == "banana":
			target = Vector2(enemy.position.x + 98, 610)
		elif attack == "breach":
			target.y = 606
		hero.respawn(target)
		hero.health = 3
		hero.invulnerability = 0.0
		await _step(132)
		_check(hero.health == 2, "%s: el ataque físico quita exactamente un corazón" % attack)
		enemy.reset_awareness()
		hero.respawn(target)
		hero.health = 3
		hero.invulnerability = 0.0
		for i in 55:
			if enemy.action == BiomeEnemy.Action.TELL:
				break
			await _step(1)
		var warned := enemy.action == BiomeEnemy.Action.TELL
		hero.position += Vector2(145, -135) if attack == "breach" else Vector2(0, -135)
		await _step(132)
		_check(warned and hero.health == 3, "%s: reaccionar al aviso permite esquivar" % attack)
		enemy.queue_free()
		await _step(2)
