extends SceneTree
## Recorrido continuo de cada fase, con teclas virtuales en la fuente real y
## fauna aislada, sin colocar a Diego en cada vuelo ni tocar sus colisiones.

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
	var scratch := "user://sky-route-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", true)
	var args := OS.get_cmdline_user_args()
	var numbers := [1, 2, 3] if args.is_empty() else [args[0].to_int()]
	for n: int in numbers:
		var id := "world_07_level_%02d" % n
		var path := ForestAdventureCatalog.scene_for(id, progress, true)
		game = (load(path) as PackedScene).instantiate()
		game.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(game)
		current_scene = game
		game.progress = progress
		stage = game.stage
		hero = game.player
		flight = stage.get_node("SkyFlightCourse")
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		hero.controls.full_jump = true
		hero.controls.automatic_run = n != 2
		hero.health = 2
		hero.invulnerability = 0.0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await _step(6)
		_check(stage.level_keys.size() == 3 and not stage.exit_door.is_open
			and stage.checkpoint_positions().size() == 2, "%s: tres llaves, dos faroles" % id)
		var objectives: Array[Dictionary] = []
		var span_air := 0.0
		for index in flight.crossings.size():
			var gap: Vector2 = flight.crossings[index]
			span_air += gap.y - gap.x
			objectives.append({"x": gap.x, "type": "cruce", "slot": index})
		for k in stage.level_keys:
			objectives.append({"x": k.position.x, "type": "llave", "slot": k.slot})
		for cp in stage.checkpoint_positions():
			objectives.append({"x": cp.x, "type": "farol"})
		objectives.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.x) < float(b.x))
		_check(span_air / (stage.DEFINITION.goal.x - stage.DEFINITION.spawn.x) > 0.71,
			id + ": la mayoría del trayecto horizontal no tiene suelo")
		var visits := 0
		var stops := 0
		var solved := true
		for task in objectives:
			match task.type:
				"cruce":
					var index: int = task.slot
					if not _check(await _fly(index), "%s: travesía real %d" % [id, index + 1]):
						solved = false
						break
					visits += 1
				"llave":
					if not _check(await _key(task.slot), "%s: llave %d en su isla" % [id, task.slot + 1]):
						solved = false
						break
				"farol":
					if not _check(await _walk(float(task.x) + 32.0) and stage.active_checkpoint_index == stops
							and hero.health == 2, "%s: farol %d alcanzado sin curación" % [id, stops + 1]):
						solved = false
						break
					stops += 1
		if solved:
			await _walk(stage.DEFINITION.goal.x - 20)
			_check(stage.completed and LevelProgress.new(scratch).is_completed(id)
				and not (stage as CampaignStage).campaign_secret.solved and hero.health == 2,
				id + ": meta y victoria guardadas sin resolver el secreto aprobado")
		print("%s · %d/%d vuelos · %.1f %% de tramo aéreo · %.1f s simulados" %
			[id, visits, flight.crossings.size(), 100.0 * span_air / stage.DEFINITION.goal.x, stage.seconds])
		await AUDIO.flush(self)
		game.queue_free()
		paused = false
		await _step(4)
	for ending in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + ending)
	print("ISLAS DEL CIELO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _walk(at: float) -> bool:
	for i in 1500:
		if stage.completed:
			return true
		if hero.dead:
			break
		_guide(at)
		await _step(1)
		if absf(hero.position.x - at) < 9 and (hero.is_on_floor() or stage.completed):
			hero.controls.set_virtual_axis(0)
			return true
	hero.controls.set_virtual_axis(0)
	print("No se alcanzó %.1f desde %s; suelo=%s muerto=%s" % [at, hero.position, hero.is_on_floor(), hero.dead])
	return false


func _guide(at: float) -> void:
	var ahead := at - (hero.position.x + hero.velocity.x * 0.14)
	hero.controls.set_virtual_axis(clampf(ahead / 32.0, -1.0, 1.0))


func _hold(wanted: bool) -> void:
	if not wanted:
		hero.controls.set_virtual_action(&"jump", false)
	else:
		# La reapertura en el aire no finge un segundo salto. Emula el
		# canal sostenido independiente que usa el mando táctil clásico.
		hero.controls.touch_jump_held = true
		return
	hero.controls.touch_jump_held = false


func _fly(index: int) -> bool:
	var gap: Vector2 = flight.crossings[index]
	if not await _walk(gap.x - 57.0):
		return false
	var original_x := hero.position.x
	var landed_x := gap.y + 92.0
	var sustained := 0
	var at_rock := -1
	var blockers: Array = flight.obstructions[index]
	var steering_end := minf(landed_x, stage.DEFINITION.goal.x - 290.0)
	var relay = flight.relays.get(index)
	var boarded_sail := false
	var dropped_leeward := false
	var carried := 0
	hero.controls.request_tap_jump()
	_hold(true)
	for tick in 1850:
		if hero.dead:
			break
		var aim := steering_end
		var keep := hero.position.x < gap.y - 20.0
		var position := hero.position
		for slot in blockers.size():
			var obstacle: Rect2 = blockers[slot]
			if position.x < obstacle.position.x - 290.0 or position.x > obstacle.end.x + 38:
				continue
			at_rock = slot
			if obstacle.position.y < 340.0:
				if position.x < obstacle.position.x + 15.0 and position.y < obstacle.end.y + 108.0:
					aim = obstacle.position.x - 66.0
					keep = false
				elif position.x <= obstacle.end.x + 23.0:
					# Reabrir al entrar en la garganta frena la caída sin
					# dejarnos subir contra el techo.
					keep = true
			else:
				if position.x < obstacle.position.x - 23.0 and position.y > obstacle.position.y - 11.0:
					aim = obstacle.position.x - 86.0
				keep = true
			break
		if flight.fronts.has(index):
			var front: Rect2 = flight.fronts[index]
			dropped_leeward = dropped_leeward or (not keep and front.grow(110.0).has_point(position))
		if is_instance_valid(relay):
			if relay.carries(hero):
				boarded_sail = true
				carried += 1
				hero.controls.set_virtual_axis(0.0)
				if carried < 12:
					_hold(false)
					await _step(1)
					continue
				if hero.is_on_floor():
					hero.controls.request_tap_jump()
			elif not boarded_sail:
				var deck: Vector2 = relay.position
				aim = deck.x
				keep = absf(position.x - deck.x) > 160.0
				if not keep and position.y > deck.y + 15.0 and hero.jumps_used < 2:
					hero.controls.request_tap_jump()
		_hold(keep)
		_guide(aim)
		await _step(1)
		if flight.opened and not hero.is_on_floor():
			sustained += 1
		if hero.is_on_floor() and hero.position.x >= gap.y + 22.0:
			_hold(false)
			hero.controls.set_virtual_axis(0)
			var exercise: bool = (not is_instance_valid(relay) or (boarded_sail and relay.linked and carried >= 12)) 				and (not flight.fronts.has(index) or dropped_leeward)
			return exercise and sustained >= (102 if is_instance_valid(relay) else 115) and hero.position.x - original_x >= gap.y - gap.x
	_hold(false)
	print("Vuelo detenido en %s para %s, contacto=%s y bloque=%d, apoyo=%s" %
		[hero.position, gap, hero.is_on_wall(), at_rock, hero.is_on_floor()])
	return false


func _key(slot: int) -> bool:
	var at := stage.level_keys[slot].position
	if slot in stage.collected_keys:
		return true
	var supports: Array[Rect2] = []
	for tile in stage.DEFINITION.raised_platforms:
		if tile.position.x >= at.x - 156.5 and tile.end.x <= at.x + 63.0 and tile.position.y >= at.y + 47.0:
			supports.append(tile)
	supports.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.y > b.position.y)
	if supports.is_empty() or not await _walk(supports[0].get_center().x):
		return false
	for tile in supports:
		if slot in stage.collected_keys:
			return true
		if hero.position.y <= tile.position.y + 2.0:
			continue
		var obtained := false
		hero.controls.request_tap_jump()
		for i in 95:
			_guide(tile.get_center().x)
			await _step(1)
			if slot in stage.collected_keys:
				return true
			if i > 5 and hero.is_on_floor():
				obtained = hero.position.y - tile.position.y < 3.0
				break
		if not obtained:
			print("Escalera llave %d: %s vs %s" % [slot, hero.position, tile])
			return false
	return slot in stage.collected_keys


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _check(ok: bool, label: String) -> bool:
	checks += 1
	failures += int(not ok)
	if not ok:
		push_error(label)
	return ok
