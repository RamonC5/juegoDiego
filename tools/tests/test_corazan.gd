extends "res://tools/tests/test_forest_route.gd"
## Selector público, encuentro sumergido real, daño de carril y seis impactos físicos.

const SCENE := preload("res://game/boot/coral_boss.tscn")
const MENU := preload("res://game/boot/coral_adventures.tscn")
const ID := "world_02_boss"
const MOVE_POINT := Vector2(333, 364)
const ACTION_POINT := Vector2(1096, 452)
var boss: CorazanBoss
var arena: CoralBossStage
var wins: int = 0


func wait_state(wanted: CorazanBoss.State, limit: int = 1150) -> bool:
	for frame in limit:
		if boss.state == wanted:
			return true
		await step(1)
	return false


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var path := "user://corazan-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var progress := LevelProgress.new(path)
	check(not ForestAdventureCatalog.scene_for(ID, progress).is_empty(), "Corazán disponible con perfil nuevo")
	progress.record_completion("world_02_level_03", {})
	check(not progress.is_completed(ID) and not progress.is_completed("world_02_level_01"),
		"El acceso a Corazán no registra victorias")
	progress.record_completion("world_02_level_01", {})
	progress.record_completion("world_02_level_02", {})
	check(ForestAdventureCatalog.next_after("world_02_level_03", progress) == SCENE.resource_path, "Continuar desde la tercera fase lleva a Corazán")
	var menu: ForestAdventureMenu = MENU.instantiate()
	menu.progress = progress
	root.add_child(menu)
	current_scene = menu
	await step(5)
	check(menu.level_buttons.size() == 4 and menu.level_buttons[3].has_focus(), "Corazán disponible y enfocado en el selector")
	menu.level_buttons[3].pressed.emit()
	await step(8)
	main = current_scene
	if not check(main != null and main.stage is CoralBossStage, "El selector entra a la arena real"):
		quit(1)
		return
	main.queue_free()
	await step(3)
	main = SCENE.instantiate()
	main.collection_progress = CollectionProgress.new(path + ".collection")
	root.add_child(main)
	current_scene = main
	main.progress = progress
	stage = main.stage
	arena = stage
	hero = main.player
	boss = arena.boss
	boss.defeated.connect(func(): wins += 1)
	main.settings.left_handed = false
	main.settings.gesture_scale = 1.0
	main.settings.classic_touch = true
	main.settings.show_touch = true
	main.touch.refresh()
	await step(8)
	check(hero.swim_water == arena.pool and hero.controls.swimming and arena.pool.sealed
		and arena.pool.floor_y() == arena.DEFINITION.ground_sections[0].position.y, "Diego empieza nadando, con fondo físico en cámara cerrada")
	check(boss.visual.claw_texture != null and boss.visual._closed.texture != null and boss.visual._opening.texture != null, "Atlas raster de ambas poses cargado")
	check(arena.checkpoint_positions().is_empty() and arena.level_keys.is_empty(), "Reintento propio sin farol adicional")
	check(arena.pine_stations.size() == 2 and arena.object_stations.size() == 1 and not main._keys_card.visible,
		"Tres puestos básicos renovables sin hojas y HUD de jefe")
	check(not boss.has_method("receive_stomp") and boss.maximum_health == 6, "Seis impactos y sin daño por pisotón")
	root.size = Vector2i(960, 540)
	root.content_scale_size = root.size
	await step(5)
	check(main._boss_bar.get_global_rect().end.x <= root.size.x and main._boss_bar.size.x >= 240, "HUD visible en tamaño móvil")
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var t: float = boss.elapsed
	paused = true
	await step(32)
	check(is_equal_approx(t, boss.elapsed), "Pausa congela avisos y ataque")
	paused = false

	hero.respawn(Vector2(640, 495))
	if not check(await wait_state(CorazanBoss.State.CLAW_WARNING), "Primera amenaza: embestida de pinza"):
		_finish()
		return
	var hp: int = hero.health
	var marked := boss.warning_bounds()
	var at := hero.position
	_touch(7, MOVE_POINT, true)
	_drag(7, MOVE_POINT + Vector2(0, -70))
	await step(43)
	_touch(7, MOVE_POINT + Vector2(0, -70), false)
	check(hero.position.y < at.y - 100 and boss.warning_bounds() == marked and hero.health == hp
		and hero.swim_water == arena.pool,
		"Nada hacia arriba con el pulgar; el carril no cambia ni hiere al avisar")
	check(await wait_state(CorazanBoss.State.CLAW) and boss.attack_bounds().has_area(),
		"La pinza sí cruza por la franja marcada")
	check(await wait_state(CorazanBoss.State.BELL_WARNING) and boss.cycle == 0 and hero.health == hp,
		"Esquivar por arriba precede al segundo aviso, sin daño ni apertura prematura")
	var wave_marked := boss.warning_bounds()
	var dive_start := hero.position
	_touch(7, MOVE_POINT, true)
	_drag(7, MOVE_POINT + Vector2(0, 72))
	await step(48)
	_touch(7, MOVE_POINT + Vector2(0, 72), false)
	check(hero.position.y > dive_start.y + 105 and boss.warning_bounds() == wave_marked and hero.health == hp,
		"Nada por debajo del carril de campana sin que se mueva")
	check(await wait_state(CorazanBoss.State.WAVE) and boss.bell_beats == 2, "Dos avisos visibles antes del frente de presión")
	check(await wait_state(CorazanBoss.State.OPEN) and hero.health == hp,
		"Se puede esquivar por debajo y aparece la perla sumergida")

	arena.respawn_player()
	hero.respawn(Vector2(645, 496))
	check(await wait_state(CorazanBoss.State.CLAW_WARNING), "La embestida sigue disponible al reintentar")
	check(await wait_state(CorazanBoss.State.BELL_WARNING) and hero.health == hp - 1, "No salir del carril de pinza cuesta un corazón")
	hero.respawn(Vector2(645, boss.lane_y + 60.0))
	check(await wait_state(CorazanBoss.State.OPEN) and hero.health == hp - 1, "No abandonar el carril de onda cuesta un corazón")

	for state in [CorazanBoss.State.CLAW_WARNING, CorazanBoss.State.CLAW, CorazanBoss.State.BELL_WARNING, CorazanBoss.State.WAVE, CorazanBoss.State.OPEN]:
		hero.invulnerability = 99
		if not check(await wait_state(state), "Alcanza fase %d para comprobar reintento" % state):
			_finish()
			return
		hero._die()
		main._resume()
		await step(3)
		check(not hero.dead and hero.swim_water == arena.pool and boss.health == boss.maximum_health
			and boss.state == CorazanBoss.State.INTRO and not boss.attack_bounds().has_area(),
			"Reintentar limpia la amenaza %d y vuelve a la cámara sumergida" % state)

	for item in arena.pine_stations + arena.object_stations:
		item.position.x = -400.0
	await step(8)
	check(arena.pine_stations[0].position.x > 0 and arena.pine_stations[1].position.x > 0
		and arena.object_stations[0].position.x > 0, "Los tres objetos perdidos regresan a sus puestos sumergidos")


	# El mismo proyectil que funciona en la perla no atraviesa el caparazón.
	arena.respawn_player()
	var rejected := arena.pine_stations[1]
	var armor_contacts: Array[Node] = []
	rejected.hit_target.connect(func(target: Node): armor_contacts.append(target), CONNECT_ONE_SHOT)
	hero.respawn(_station_feet(rejected))
	await step(8)
	await _tap_action(26)
	await _aim_right()
	await _tap_action(45)
	check(armor_contacts.has(boss) and boss.health == boss.maximum_health,
		"Un tiro sumergido real golpea el caparazón cerrado sin quitar resistencia")

	# Dejar preparado un primer tiro y usar los eventos táctiles de producción.
	arena.respawn_player()
	hero.respawn(_station_feet(arena.object_stations[0]))
	hero.invulnerability = 99
	await step(8)
	await _tap_action(26)
	if not check(hero.held_object == arena.object_stations[0], "Un toque corto de movimiento recoge una piña bajo el agua"):
		_finish()
		return
	if not check(await wait_state(CorazanBoss.State.OPEN), "La cadena deja abierta la perla"):
		_finish()
		return
	var first_cycle: int = boss.cycle
	await _aim_right()
	await _tap_action(22)
	for i in 12:
		if boss.health < boss.maximum_health:
			break
		await step(1)
	if not check(boss.health == boss.maximum_health - 1 and boss.state == CorazanBoss.State.OPEN,
		"El tiro táctil real a la perla no cierra la apertura larga"):
		_finish()
		return
	if not check(await _swim_to(_station_feet(arena.pine_stations[1])), "Nada al segundo puesto durante la abertura"):
		_finish()
		return
	await _tap_action(26)
	check(hero.held_object == arena.pine_stations[1], "Recoge una segunda piña sin salir del agua")
	if hero.held_object != arena.pine_stations[1]:
		print("Recogida secundaria: ", hero.held_object, " primero ", arena.object_stations[0].position, " siguiente ", arena.pine_stations[1].position)
	await _aim_right()
	await _tap_action(45)
	check(boss.health == boss.maximum_health - 2 and boss.cycle == first_cycle,
		"Dos lanzamientos táctiles distintos impactan en la misma abertura física")

	# Verificar todos los impactos y el cambio de fase con el arsenal base.
	for hit in range(2, boss.maximum_health):
		arena.pine_stations[1].reset_to_spawn()
		hero.respawn(_station_feet(arena.pine_stations[1]))
		hero.invulnerability = 99
		await step(8)
		await _tap_action(26)
		if not check(hero.held_object == arena.pine_stations[1], "Recogida sumergida para impacto %d" % (hit + 1)):
			_finish()
			return
		if not check(await wait_state(CorazanBoss.State.OPEN), "Abre el punto débil tras la cadena %d" % (hit + 1)):
			_finish()
			return
		await _aim_right()
		await _tap_action(45)
		if not check(boss.health == boss.maximum_health - hit - 1, "Impacto físico sumergido %d" % (hit + 1)):
			print("Objeto ", arena.pine_stations[1].global_position, " Diego ", hero.global_position, " Perla ", boss.pearl_position())
			_finish()
			return
		if hit == 2:
			check(boss.combat_phase() == 2 and boss.state != CorazanBoss.State.OPEN, "Al llegar a media resistencia cambia a la segunda fase")
	check(wins == 1 and arena.completed and progress.is_completed(ID), "Victoria única guardada sin repetir 2-3")
	await step(112)
	var ruins_available := not WorldCatalog.scene_for("world_03", progress).is_empty()
	check(wins == 1 and main._next_level_button.visible == ruins_available,
		"Victoria ofrece Ruinas solo si existe su selector")
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	_finish()


func _station_feet(item: ThrowableObject) -> Vector2:
	return item.position + Vector2(0, 58.0)


func _aim_right() -> void:
	_touch(7, MOVE_POINT, true)
	_drag(7, MOVE_POINT + Vector2(62, 0))
	await step(8)
	_touch(7, MOVE_POINT + Vector2(62, 0), false)
	await step(4)


func _swim_to(target: Vector2) -> bool:
	for i in 180:
		var delta := target - hero.global_position
		if delta.length() < 12.0:
			hero.controls.set_virtual_swim_direction(Vector2.ZERO)
			await step(4)
			return hero.swim_water == arena.pool
		hero.controls.set_virtual_swim_direction((delta / 40.0).limit_length())
		await step(1)
	hero.controls.set_virtual_swim_direction(Vector2.ZERO)
	return false


func _tap_action(frames: int) -> void:
	_touch(11, ACTION_POINT, true)
	_touch(11, ACTION_POINT, false)
	await step(frames)


func _touch(index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	root.push_input(event, true)


func _drag(index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	root.push_input(event, true)
