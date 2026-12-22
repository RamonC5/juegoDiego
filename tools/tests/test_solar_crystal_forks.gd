extends "res://tools/tests/test_forest_route.gd"
## Selector, física y recogida de los desvíos: se omite solo el combate para
## encontrar los puntos de decisión sin que una patrulla mueva al jugador.

const SOLAR := preload("res://game/features/levels/biomes/solar_counterweights.gd")
const ECHO := preload("res://game/features/levels/biomes/crystal_echo_fork.gd")
const PICKUPS := preload("res://game/features/levels/campaign_pickup_routes.gd")
var _label := ""
var _progress_path := "user://solar-crystal-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]


func step(count: int) -> void:
	# Los tiempos de retención y salto corresponden a ticks de física,
	# no a la frecuencia de dibujo. Mantener el mismo gesto a 30 y 60.
	for frame in count:
		await physics_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var progress := LevelProgress.new(_progress_path + ".progress")
	for world in range(1, 6):
		for level in [1, 2, 3]:
			progress.record_completion("world_%02d_level_%02d" % [world, level], {})
		progress.record_completion("world_%02d_boss" % world, {})
	for world in [3, 5]:
		for number in [1, 2, 3]:
			_label = "%d-%d" % [world, number]
			var id := "world_%02d_level_%02d" % [world, number]
			var path := ForestAdventureCatalog.scene_for(id, progress)
			main = (load(path) as PackedScene).instantiate()
			main.collection_progress = CollectionProgress.new(_progress_path)
			root.add_child(main)
			current_scene = main
			stage = main.stage
			hero = main.player
			main.settings.classic_touch = true
			main.settings.legacy_touch_zones = true
			main.settings.show_touch = true
			main.settings.left_handed = false
			main.settings.full_jump = true
			main.touch.refresh()
			hero.controls.automatic_run = true
			hero.controls.full_jump = true
			hero.collision_mask = 1
			hero.foot_sensor.collision_mask = 0
			for enemy in stage.enemies:
				enemy.set_physics_process(false)
				enemy.collision_layer = 0
				enemy._contact.monitoring = false
			await step(5)
			check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2 and not stage.exit_door.is_open,
				_label + " tres llaves, dos guardados y meta intactos")
			check(stage.collectibles.size() + stage.fragments.size() == PICKUPS.CAMPAIGN_TOTAL[number - 1],
				_label + " sin nuevas piezas ni cambios al objetivo de recogida")
			var prize_map: Dictionary = stage.get_meta("route_feature_pickups", {})
			var prizes: Array[ForestCollectible] = []
			var new_solar_prizes: Array[ForestCollectible] = []
			var route_prizes: Array[ForestCollectible] = []
			var route_labels: Array = stage.get_meta(&"ruins_route_variation", []).map(func(site: Dictionary): return str(site.reward_label))
			for item in stage.collectibles:
				if not prize_map.has(item.position):
					continue
				# Ruinas reserva también premios de las cámaras principales.
				# El contrato antiguo es alcanzar las dos piezas del BALCÓN,
				# no contar todas las piezas señalizadas de la aventura.
				if world == 3 and str(prize_map[item.position]) in route_labels:
					route_prizes.append(item)
				elif world == 3 and str(prize_map[item.position]) not in ["escalones", "junto al espejo"]:
					new_solar_prizes.append(item)
				else:
					prizes.append(item)
			check(prizes.size() == 2 and prizes.all(func(item: ForestCollectible): return not item.taken and item.has_meta("route_pickup")),
				_label + " dos piezas históricas ya presupuestadas en el balcón")
			if world == 3:
				check(new_solar_prizes.size() == 2 and new_solar_prizes.all(func(item: ForestCollectible): return not item.taken and item.has_meta("route_pickup")),
					_label + " dos piezas reubicadas del mismo roster señalan las cámaras nuevas")
				check(route_prizes.size() == 2 and route_prizes.all(func(item: ForestCollectible): return not item.taken and item.has_meta("route_pickup")),
					_label + " dos piezas del mismo roster señalizan las nuevas decisiones espaciales")
			if world == 3:
				var station := stage.get_node_or_null("SolarCounterweights") as SOLAR
				if check(station != null, _label + " sustituye el desvío sin sustituir sus heliostatos"):
					await _solar(station, prizes)
			else:
				var echo := stage.get_node_or_null("CrystalEchoFork") as ECHO
				if check(echo != null and stage.has_node("CrystalResonance"), _label + " cámara de geoda original y nuevo desvío por compás"):
					await _crystal(echo, prizes)
			main.queue_free()
			paused = false
			await step(4)
	for path in [_progress_path, _progress_path + ".progress"]:
		for suffix in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(path + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("ESPEJOS Y ECOS: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 4
	event.position = at
	event.pressed = down
	root.push_input(event, true)


func _soles_on(deck: AnimatableBody2D) -> bool:
	if not hero.is_on_floor():
		return false
	for i in hero.get_slide_collision_count():
		if hero.get_slide_collision(i).get_collider() == deck:
			return true
	return false


func _double_jump(x: float, y: float) -> bool:
	hero.controls.set_virtual_action(&"jump", false)
	await step(2)
	hero.controls.set_virtual_action(&"jump", true)
	for frame in 112:
		if frame == 13:
			hero.controls.set_virtual_action(&"jump", false)
		elif frame == 18:
			hero.controls.set_virtual_action(&"jump", true)
		var offset := x - hero.position.x
		var steer := clampf(offset / 25.0, -1.0, 1.0)
		hero.controls.set_virtual_axis(steer)
		await step(1)
		if frame > 20 and hero.is_on_floor():
			var found := absf(hero.position.y - y) < 3.0
			hero.controls.clear_virtual()
			await step(3)
			return found
	hero.controls.clear_virtual()
	return false


func _solar(station: SOLAR, prizes: Array[ForestCollectible]) -> void:
	var baseline_left := station.left.position.y
	var baseline_right := station.right.position.y
	var ax := station.position.x
	hero.respawn(Vector2(ax + station.PEDAL.x, 600.0))
	await step(8)
	check(not station.high_route and station.lift == 0.0, _label + " no gira por pasar andando")
	_touch(Vector2(335, 330), true)
	await step(2)
	_touch(Vector2(335, 330), false)
	await step(60)
	check(station.high_route, _label + " el salto táctil activa el espejo al aterrizar")
	await step(84)
	check(absf(station.left.position.y - station.left_top.y) < 1.0
		and station.left.position.y < baseline_left - 120 and station.right.position.y > baseline_right + 50,
		_label + " el torno sube una losa física y baja la otra")
	hero.respawn(Vector2(ax + 67.0, 600.0))
	await step(8)
	var lesson := await jump_to(ax + 71.0, 528.0)
	check(lesson, _label + " la primera repisa permite mirar sin peligro")
	var boarding := lesson and await _double_jump(ax + station.left_top.x + 23.0, station.left_top.y)
	check(boarding and _soles_on(station.left), _label + " sube a la losa alzada con el mismo doble salto")
	var high := boarding and await _double_jump(ax + station.balcony.position.x + 33.0, station.balcony.position.y)
	check(high, _label + " salto físico de la losa al balcón")
	if high:
		await walk_to(ax + station.balcony.end.x - 18.0, 100)
		check(prizes.size() == 2 and prizes.all(func(item: ForestCollectible): return item.taken),
			_label + " ambos soles se recogen al recorrer el balcón")
	stage.respawn_player()
	await step(15)
	check(not station.high_route and is_zero_approx(station.lift) and absf(station.left.position.y - baseline_left) < 1.0,
		_label + " reaparecer antes del desvío rearma el espejo")


func _crystal(echo: ECHO, prizes: Array[ForestCollectible]) -> void:
	var ax := echo.position.x
	hero.respawn(Vector2(ax + 74.0, 600.0))
	await step(9)
	var lesson := await jump_to(ax + 81.0, 523.0)
	check(lesson, _label + " la repisa permite aprender el pulso sin caer")
	var initial := echo.cycle
	paused = true
	await step(45)
	paused = false
	check(is_equal_approx(echo.cycle, initial), _label + " el compás y las cubiertas no avanzan bajo pausa")
	if not lesson:
		return
	# El mismo salto normal desde la repisa. La primera geoda queda al
	# alcance abierto durante el compás; nunca exige presionar otro botón.
	for frame in 260:
		if echo.cycle < 0.90:
			break
		await step(1)
	hero.controls.request_tap_jump()
	for frame in 66:
		var offset := echo.first.global_position.x - 7.0 - hero.global_position.x
		hero.controls.set_virtual_axis(clampf(offset / 25.0, -1.0, 1.0))
		await step(1)
		if _soles_on(echo.first):
			break
	hero.controls.clear_virtual()
	var on_first := _soles_on(echo.first)
	check(on_first, _label + " aborda la geoda en movimiento")
	if not on_first:
		return
	for frame in 220:
		if echo.alignment > 0.999:
			break
		await step(1)
	await step(2)
	check(absf(echo.first.position.y - echo.second.position.y) < 1.0 and absf(echo.second.position.x - echo.first.position.x - 140.0) < 1.0,
		_label + " el pulso alinea los dos suelos, no solo el dibujo")
	for frame in 76:
		hero.controls.set_virtual_axis(1.0)
		await step(1)
		if _soles_on(echo.second) and hero.global_position.x > echo.second.global_position.x + 23.0:
			break
	hero.controls.clear_virtual()
	var on_second := _soles_on(echo.second)
	check(on_second, _label + " cruza la unión sin un salto adicional")
	if not on_second:
		return
	for frame in 160:
		if echo.cycle < 0.78:
			break
		await step(1)
	check(_soles_on(echo.second), _label + " la geoda sostiene al pasajero mientras vuelve a subir")
	var high := await _double_jump(ax + echo.high_bank.position.x + 34.0, echo.high_bank.position.y)
	check(high, _label + " salta a la veta alta desde la geoda")
	if high:
		await walk_to(ax + echo.high_bank.end.x - 18.0, 100)
		check(prizes.size() == 2 and prizes.all(func(item: ForestCollectible): return item.taken),
			_label + " recoge esquirlas físicas sin alterar las placas")
