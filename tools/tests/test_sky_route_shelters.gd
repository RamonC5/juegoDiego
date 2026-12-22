extends SceneTree
## Ensayos focalizados sobre las escenas reales (colocar al inicio del tramo
## solamente, después pilotar con la entrada clásica y las colisiones).
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var game: Node2D
var stage: ForestStage
var hero: DiegoPlayer
var flight: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://sky-shelters-%d" % Time.get_ticks_usec()
	for phase in range(1, 4):
		var id := "world_07_level_%02d" % phase
		game = load(ForestAdventureCatalog.scene_for(id, LevelProgress.new(scratch), true)).instantiate()
		game.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(game)
		current_scene = game
		stage = game.stage
		hero = game.player
		flight = stage.flight
		hero.controls.full_jump = true
		hero.controls.automatic_run = true
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await _step(6)
		if phase == 1:
			await _precision()
		else:
			var intended := 3 if phase == 2 else 5
			_check(flight.rescue_sails.size() == intended, "%s: %d velas reales de rescate" % [id, intended])
			for index: int in flight.rescue_sails:
				await _rescue(index, phase)
		await AUDIO.flush(self)
		game.queue_free()
		paused = false
		await _step(4)
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	print("PUERTOS DEL CIELO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _precision() -> void:
	var gap: Vector2 = flight.crossings[0]
	var shelf: Rect2 = flight.precision_shelves[0]
	var dock := Rect2()
	for bank in stage.DEFINITION.ground_sections:
		if absf(bank.position.x - gap.y) < 0.1:
			dock = bank
	_check(dock.size.x >= 320.0 and shelf.position.y <= dock.position.y - 300.0,
		"7-1: isla ancha y balcón opcional a una altura no alcanzable caminando")
	var prize: Node2D
	for item in stage.collectibles:
		if shelf.position.x + 12.0 < item.position.x and item.position.x < shelf.end.x - 12.0 				and item.position.y < shelf.position.y and item.position.y > shelf.position.y - 76.0:
			prize = item
			break
	_check(is_instance_valid(prize), "7-1: se reutiliza un premio existente dentro del balcón")
	if not is_instance_valid(prize):
		return
	var prize_id: String = prize.persistent_id
	var target_x := prize.position.x
	hero.respawn(Vector2(gap.x - 57.0, flight.crossing_arrivals[0].x))
	await _step(8)
	hero.controls.request_tap_jump()
	_hold(true)
	var inlet_x := gap.y - 151.0
	var reached_column := false
	for tick in 740:
		_guide(inlet_x)
		_hold(true)
		await _step(1)
		if hero.dead:
			break
		if absf(hero.position.x - inlet_x) < 32.0 and hero.position.y < shelf.position.y - 55.0:
			reached_column = true
			break
	_check(reached_column and flight.opened, "7-1: pilotaje desde el primer borde y ascenso en manga estrecha (%s)" % hero.position)
	if not reached_column:
		hero.controls.clear_virtual()
		return
	for tick in 240:
		_guide(target_x)
		_hold(hero.position.x < shelf.position.x + 24.0)
		await _step(1)
		if hero.dead or (hero.is_on_floor() and absf(hero.position.y - shelf.position.y) < 3.0):
			break
	_check(not hero.dead and hero.is_on_floor() and absf(hero.position.y - shelf.position.y) < 3.0,
		"7-1: salida lateral y aterrizaje real sin salto ciego (%s)" % hero.position)
	_hold(false)
	_guide(target_x)
	await _step(24)
	_check(game.collection_progress.has_item(prize_id), "7-1: el balcón concede el ID histórico al tocarlo")
	hero.controls.clear_virtual()


func _rescue(index: int, phase: int) -> void:
	var shelf: Rect2 = flight.rescue_sails[index]
	var x := shelf.get_center().x
	# El inicio focalizado está en caída, debajo de la cubierta móvil de
	# 7-2 o debajo de la roca de tormenta de 7-3. Nada nos mueve después.
	hero.respawn(Vector2(x, shelf.position.y - 75.0))
	hero.controls.clear_virtual()
	await _step(65)
	var label := "7-%d refugio %d" % [phase, index]
	_check(not hero.dead and hero.is_on_floor() and absf(hero.position.y - shelf.position.y) < 2.5
		and not flight.opened, "%s: aterrizaje físico tras caída y viento plegado (%s)" % [label, hero.position])
	if hero.dead or not hero.is_on_floor():
		return
	var recovery_x := x
	if phase == 3:
		var gap: Vector2 = flight.crossings[index]
		recovery_x = lerpf(gap.x, gap.y, 0.46) + flight.front_direction(index) * 245.0
	hero.controls.request_tap_jump()
	_hold(true)
	var soared := false
	for tick in 240:
		_guide(recovery_x)
		_hold(true)
		await _step(1)
		if hero.dead:
			break
		if flight.opened and flight.lift > 0.30 and hero.position.y < shelf.position.y - 130.0:
			soared = true
			break
	_check(soared, "%s: nuevo despegue hacia corriente navegable (%s)" % [label, hero.position])
	hero.controls.clear_virtual()


func _guide(x: float) -> void:
	var error := x - (hero.position.x + hero.velocity.x * 0.14)
	hero.controls.set_virtual_axis(clampf(error / 32.0, -1.0, 1.0))


func _hold(wanted: bool) -> void:
	if not wanted:
		hero.controls.set_virtual_action(&"jump", false)
	hero.controls.touch_jump_held = wanted


func _step(count: int) -> void:
	for _index in count:
		await physics_frame


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
