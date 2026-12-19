extends "res://tools/tests/test_coral_level_02.gd"
## Recorre las tres aventuras con entrada física real, sin interferencia enemiga.

const ROUTES := [
	["practice", "ledges", "stairs_key", "hops", "shelf", "lift", "hops", "lift_key", "ledge_patrol", "relay", "ledges", "stairs", "hops", "stairs_key", "lift", "ledge_patrol"],
	["shelf", "practice", "relay", "lift_key", "hops", "ledge_patrol", "relay", "stairs_key", "hops", "relay", "diagonal", "ledges", "relay", "diagonal_key", "hops", "shelf"],
	["ledge_patrol", "diagonal", "hops", "double_key", "ledges", "relay", "double", "diagonal_key", "hops", "relay", "double", "ledge_patrol", "relay", "double_key", "diagonal", "stairs"],
]


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var levels := [1, 2, 3] if args.is_empty() else [args[0].to_int()]
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	for number: int in levels:
		if number < 1 or number > 3 or not await run_route(number):
			_finish_routes()
			return
	_finish_routes()


func run_route(number: int) -> bool:
	var path := "user://sky-%d-%d-%d.json" % [number, OS.get_process_id(), Time.get_ticks_usec()]
	var scene: PackedScene = load("res://game/boot/campaign/world_07/level_%02d.tscn" % number)
	var expected := "world_07_level_%02d" % number
	main = scene.instantiate()
	main.collection_progress = CollectionProgress.new(path + ".collection")
	root.add_child(main)
	current_scene = main
	main.progress = LevelProgress.new(path)
	stage = main.stage
	hero = main.player
	var definition := stage.DEFINITION
	await step(10)
	check(definition.level_id == expected and stage.level_keys.size() == 3 and not stage.exit_door.is_open,
		"7-%d carga y las tres llaves son obligatorias" % number)
	check(stage.checkpoint_positions().size() == 2 and definition.crystal_positions.size() == 3,
		"7-%d: dos faroles y cristales independientes de la puerta" % number)
	hero.health = 2
	hero.invulnerability = 0.0
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0

	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false

	var mover: int = 0
	var keys_seen: int = 0
	var winds_seen: int = 0
	for index in definition.region_starts.size():
		var x: float = definition.region_starts[index].x
		var authored: float = main.level_definition.region_starts[index].x
		# La versión compacta elimina un reto repetido, junto con sus aerolitas.
		if stage.route_pacing.omits(authored + 1040.0):
			continue
		var kind: String = ROUTES[number - 1][index]
		if index in [4, 8, 12]:
			if not check(await _move_to(x + 195) and stage.active_checkpoint_index == {4: 0, 8: 0, 12: 1}[index]
				and hero.health == 2, "7-%d: farol %d alcanzado sin curación" % [number, index / 4]):
				return false
		if kind == "practice":
			if not check(await _ride_wind(stage.moving_platforms[mover]), "7-%d: corriente de ensayo" % number):
				return false
			winds_seen += 1
			mover += 1
		elif kind == "hops":
			if not check(await _hop_banks(x), "7-%d: cruzar las rocas visibles, tramo %d" % [number, index + 1]):
				return false
		elif kind == "relay":
			if not check(await _cross_ferry(stage.moving_platforms[mover])
				and await _cross_ferry(stage.moving_platforms[mover + 1]), "7-%d: dos aerolitas, tramo %d" % [number, index + 1]):
				return false
			mover += 2
		elif kind.begins_with("stairs") and kind.ends_with("_key"):
			var top: float = definition.key_positions[keys_seen].y + 47.0
			if not check(await _rise_stairs(x, top), "7-%d: ascenso por terrazas, tramo %d" % [number, index + 1]):
				return false
		elif kind.begins_with("lift") or kind.begins_with("diagonal") or kind.begins_with("double"):
			if not check(await _ride_wind(stage.moving_platforms[mover])
					and await _move_to(x + 1705) and await _move_to(x + 2560),
					"7-%d: corriente y balcón, tramo %d" % [number, index + 1]):
				return false
			winds_seen += 1
			mover += 2
		if kind.ends_with("_key"):
			keys_seen += 1
			if not check(stage.collected_keys.has(keys_seen - 1) and stage.collected_keys.size() == keys_seen
					and stage.exit_door.is_open == (keys_seen == 3),
				"7-%d: llave %d y estado de salida" % [number, keys_seen]):
				return false
	check(mover == definition.moving_platforms.size(), "7-%d: todos los grupos de plataformas contados" % number)
	check(winds_seen == [4, 4, 7][number - 1], "7-%d: todas las corrientes de la ruta recorridas" % number)
	var secret := (stage as CampaignStage).campaign_secret
	if not check(await _move_to(definition.goal.x - 20) and stage.completed and LevelProgress.new(path).is_completed(expected)
			and not secret.solved and hero.health == 2,
		"7-%d: se abre la puerta y se guarda la victoria" % number):
		return false
	print("CIELO 7-%d: %.1f segundos simulados, sin combate ni reposiciones." % [number, stage.seconds])
	main.queue_free()
	paused = false
	await step(5)
	for file in [path, path + ".bak", path + ".collection", path + ".collection.bak"]:
		DirAccess.remove_absolute(file)
	return true


func _hop_banks(x: float) -> bool:
	var first := _find_ledge(x + 1040)
	var second := _find_ledge(x + 1440)
	var third := _find_ledge(x + 1840)
	return await _move_to(x + 830) and await jump_to(x + 1100, first.position.y) \
		and await _move_to(x + 1220) and await jump_to(x + 1490, second.position.y) \
		and await _move_to(x + 1610) and await jump_to(x + 1900, third.position.y) \
		and await _move_to(x + 2035) and await jump_to(x + 2310, 600)


func _rise_stairs(x: float, top: float) -> bool:
	var first := _find_ledge(x + 900)
	var second := _find_ledge(x + 1220)
	return await _move_to(x + 835) and await jump_to(x + 977, first.position.y) \
		and await _move_to(x + 1080) and await jump_to(x + 1285, second.position.y) \
		and await _move_to(x + 1410) and await jump_to(x + 1610, top) \
		and await _move_to(x + 1720) and await _move_to(x + 2550)


func _ride_wind(former_lift: ForestMovingPlatform) -> bool:
	if not former_lift.has_meta(&"sky_wind"):
		return false
	var wind := former_lift.get_meta(&"sky_wind") as SkyIslands
	if wind == null or not await _move_to(wind.reaches.position.x - 78.0):
		return false
	var released := false
	var lifted := false
	for tick in 235:
		if hero.dead:
			break
		hero.controls.set_virtual_axis(0 if released else 1)
		await step(1)
		lifted = lifted or (wind.engaged and hero.position.y < 555.0 and hero.velocity.y < -100.0)
		if hero.position.x > wind.landing.position.x + 82.0 and hero.position.y <= wind.landing.position.y + 4.0:
			released = true
		if released and hero.is_on_floor():
			hero.controls.clear_virtual()
			return lifted and absf(hero.position.y - wind.landing.position.y) <= 4.0
	hero.controls.clear_virtual()
	return false


func _find_ledge(x: float) -> Rect2:
	for rect in stage.DEFINITION.raised_platforms:
		if is_equal_approx(rect.position.x, x):
			return rect
	return Rect2()


func _finish_routes() -> void:
	if is_instance_valid(main):
		main.queue_free()
	paused = false
	await step(3)
	print("ISLAS DEL CIELO: %d comprobaciones, %d fallos" % [checks, failures])
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	quit(0 if failures == 0 else 1)
