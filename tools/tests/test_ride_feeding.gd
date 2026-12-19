extends SceneTree
## Entrada por selector normal. Dentro de la aventura se aíslan posiciones de
## fauna ya registrada para repetir distancias y muros sin azar de patrulla.

const Feeding := preload("res://game/features/mount/ride_feeding.gd")
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
const DT := 1.0 / 60.0
const START := Vector2(430.0, 600.0)

var _main: Node2D
var _hero: DiegoPlayer
var _stage: ForestStage
var _feed: Feeding
var _states: Array[Vector2i] = []
var _hints: Array[String] = []
var _checks: int = 0
var _failed: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var path := "user://ride-feeding-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var progress := LevelProgress.new(path)
	progress.record_completion("world_01_level_01", {"keys": 3})
	var menu := ForestAdventureMenu.new()
	menu.progress = progress
	root.add_child(menu)
	current_scene = menu
	await _frames(3)
	_check(not menu.level_buttons[1].disabled and menu.level_buttons[1].has_focus(), "1-2 aparece en el selector público")
	var event := InputEventAction.new()
	event.action = &"ui_accept"
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(1)
	event = InputEventAction.new()
	event.action = &"ui_accept"
	event.pressed = false
	Input.parse_input_event(event)
	await _frames(10)
	if not current_scene is Node2D or current_scene.scene_file_path != "res://game/boot/forest_level_02.tscn":
		_check(false, "Aceptar cambia al Bosque 1-2 real")
		await _finish(path)
		return
	_main = current_scene as Node2D
	_stage = _main.stage
	_hero = _main.player
	_check(_stage.DEFINITION.level_id == Feeding.LEVEL and _stage.enemies.size() >= 5 and _stage.level_keys.size() == 3, "Aventura real, fauna registrada y las tres llaves")
	_hero.set_physics_process(false)
	_stage.set_physics_process(false)
	_stage.hint_requested.connect(func(text: String): _hints.append(text))
	var manifest := _stage.collectibles.size() + _stage.fragments.size()
	var count_enemies := _stage.enemies.size()
	var old_collect := _stage.leaves
	var collider := _hero.body_collision.shape
	var old_position := _hero.body_collision.position
	var old_layer := _hero.collision_layer
	var old_mask := _hero.collision_mask
	for enemy in _stage.enemies:
		enemy.set_physics_process(false)
		enemy.position.x += 3000.0
	_hero.position = START
	_feed = Feeding.new()
	_stage.add_child(_feed)
	_feed.swallowed.connect(func(count: int, tier: int): _states.append(Vector2i(count, tier)))
	_stage.biome_respawned.connect(func(_at: Vector2): _feed.reset())
	await _frames(2)

	var selected: ForestEnemy = _stage.enemies[0]
	var nearby: ForestEnemy = _stage.enemies[1]
	var out_of_reach: ForestEnemy = _stage.enemies[2]
	var across := _mouth()
	_place(selected, across + Vector2(110, 31))
	_place(nearby, across + Vector2(145, 18))
	_place(out_of_reach, across + Vector2(200, 15))
	var wall := _terrain(across + Vector2(55, 10), Vector2(16, 136))
	await _frames(2)
	_check(_feed.try_eat(_hero, across, 1.0), "Una pulsación fuera de cobertura dispara la animación")
	await _tick(7)
	_check(_feed._tip.x <= wall.global_position.x - 8.0 and selected.active and nearby.active and _states.is_empty(), "La cinta se dibuja recortada y no derrota tras una pared")
	_check(not _feed.try_eat(_hero, across, 1.0), "No se puede repetir durante el mismo gesto")
	wall.queue_free()
	await _tick(25)

	wall = _terrain(across + Vector2(-30, 0), Vector2(16, 144))
	await _frames(2)
	_check(_feed.try_eat(_hero, across, 1.0), "La boca de un sprite que sobresale no elude la pulsación")
	await _tick(12)
	_check(_feed._elapsed < 0 and selected.active and _states.is_empty(), "La pared entre Diego y la boca cancela el alcance")
	wall.queue_free()
	await _tick(20)

	var ledge := _terrain(across + Vector2(70, 18), Vector2(200, 8))
	await _frames(2)
	await _attempt()
	_check(selected.active and nearby.active and _states.is_empty(), "Un suelo interpuesto bloquea una presa de menor altura")
	ledge.queue_free()
	await _frames(2)

	await _attempt()
	_check(_states == [Vector2i(1, 0)] and _stage.defeated_enemies == 1 and not is_instance_valid(selected), "Captura solo el más cercano y lo anota una vez en la etapa")
	_check(nearby.active and out_of_reach.active and _hints.all(func(s: String): return not s.begins_with("¡Buen pisotón!")), "No derrota al enemigo detrás ni muestra un pisotón inexistente")
	_place(nearby, _mouth(-1.0) + Vector2(-100.0, 28.0))
	await _attempt(-1.0)
	_check(_states.back() == Vector2i(2, 1) and _feed.belly_scale > 1.0 and _feed.belly_scale <= 1.12, "Misma mecánica a la izquierda; barriga intermedia a la segunda presa")

	var ammo := _stage.object_stations[0] as ThrowableObject
	var ammo_position := ammo.global_position
	ammo.global_position = across + Vector2(85.0, 15.0)
	await _attempt()
	_check(out_of_reach.active and is_instance_valid(ammo) and not ammo.is_queued_for_deletion() and _feed.eaten_count == 2, "No captura fuera de alcance ni objetos arrojadizos en rango")
	ammo.global_position = ammo_position

	# Un blanco que ya no está en la línea al llegar la cinta no se consume.
	_place(out_of_reach, across + Vector2(95.0, 32.0))
	_check(_feed.try_eat(_hero, across, 1.0), "Inicia extensión contra una presa móvil")
	await _tick(2)
	_place(out_of_reach, across + Vector2(200.0, 20.0))
	await _tick(30)
	_check(out_of_reach.active and _feed.eaten_count == 2, "Se revalida el objetivo al llegar al extremo")

	_place(out_of_reach, across + Vector2(107.0, 31.0))
	_feed.try_eat(_hero, across, 1.0)
	await _tick(2)
	_feed.cancel()
	await _tick(30)
	_check(out_of_reach.active and _feed.eaten_count == 2, "Desmontar antes de tragar cancela, sin perder el recuento anterior")
	await _attempt()
	var fourth: ForestEnemy = _stage.enemies[3]
	_place(fourth, across + Vector2(114.0, 30.0))
	await _attempt()
	_check(_feed.eaten_count == 4 and _feed.belly_tier == 1, "La tercera y la cuarta presa conservan el hito de talla media")

	var cp := _stage.checkpoint_positions()[0]
	_stage._on_checkpoint(_hero, 0)
	_check(_stage.checkpoint_active and _stage.defeated_enemies == 4, "Activar un farol no reanima a los enemigos de antes del claro")
	var next: ForestEnemy
	for enemy in _stage.enemies:
		if is_instance_valid(enemy) and _stage.DEFINITION.enemy_spawns[enemy.spawn_index].x > cp.x + 450.0:
			next = enemy
			break
	if next == null:
		_check(false, "El recurso cuenta con fauna posterior al farol")
		await _finish(path)
		return
	var index := next.spawn_index
	_place(next, across + Vector2(100.0, 34.0))
	await _attempt()
	await _tick(90)
	_check(_states.back() == Vector2i(5, 2) and is_equal_approx(_feed.belly_scale, 1.25), "Quinta presa: tamaño visual máximo")
	_check(_hero.body_collision.shape == collider and _hero.body_collision.position == old_position and _hero.collision_layer == old_layer and _hero.collision_mask == old_mask, "Comer nunca modifica la colisión del jinete")
	_check(_stage.level_keys.size() == 3 and _stage.collected_keys.is_empty() and not _stage.exit_door.is_open and _stage.collectibles.size() + _stage.fragments.size() == manifest and _stage.leaves == old_collect, "El recuento de fauna no afecta a llaves, colección ni salida")
	_stage.respawn_player()
	await _frames(2)
	_check(_hero.position.is_equal_approx(cp + Vector2(55, 0)) and _feed.eaten_count == 0 and _feed.belly_tier == 0 and _feed.belly_scale == 1.0, "La reaparición real reinicia la barriga temporal")
	var returned := _stage.enemies[index]
	_check(is_instance_valid(returned) and returned.active and not returned.defeated_by_mount and _stage.enemies.size() == count_enemies and _stage.defeated_enemies == 4, "Reaparece una sola instancia posterior y se conservan las derrotas anteriores")
	returned.set_physics_process(false)
	_hero.position = START
	_place(returned, _mouth() + Vector2(95.0, 32.0))
	await _attempt()
	_check(_feed.eaten_count == 1 and _stage.defeated_enemies == 5, "Se puede derrotar a la nueva instancia una vez")

	await CLEAN.flush(self)
	_main.queue_free()
	await _frames(2)
	await _other_level("res://game/boot/main.tscn", "Bosque 1-1 queda fuera")
	await _other_level("res://game/boot/forest_boss.tscn", "La arena de Nudor y el jefe quedan fuera")
	await _finish(path)


func _other_level(path: String, description: String) -> void:
	var scene: Node2D = (load(path) as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	var feeder := Feeding.new()
	scene.add_child(feeder)
	await _frames(2)
	_check(not feeder.try_eat(scene.player, scene.player.global_position + Vector2(63, -73), 1.0), description)
	await CLEAN.flush(self)
	scene.queue_free()
	await _frames(2)


func _place(enemy: ForestEnemy, point: Vector2) -> void:
	enemy.global_position += point - enemy.mount_target_point()


func _terrain(at: Vector2, size: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = at
	body.collision_layer = 1
	body.collision_mask = 0
	var collider := CollisionShape2D.new()
	var form := RectangleShape2D.new()
	form.size = size
	collider.shape = form
	body.add_child(collider)
	_stage.add_child(body)
	return body


func _mouth(direction: float = 1.0) -> Vector2:
	return _hero.global_position + Vector2(63.0 * direction, -73.0)


func _attempt(direction: float = 1.0) -> void:
	_check(_feed.try_eat(_hero, _mouth(direction), direction), "La ventana de repetición vuelve a abrirse")
	await _tick(32, direction)


func _tick(count: int, direction: float = 1.0) -> void:
	for i in count:
		await physics_frame
		_feed.tick(DT, _mouth(direction))
		await process_frame


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failed += 1
		print("FALLO: ", label)


func _finish(path: String) -> void:
	await CLEAN.flush(self)
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	print("MONTURA · ALIMENTACIÓN: %d comprobaciones, %d fallos" % [_checks, _failed])
	quit(int(_failed > 0))
