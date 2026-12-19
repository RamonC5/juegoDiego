extends "res://tools/tests/test_swamp_volcanic_machines.gd"
## Entradas táctiles clásicas en las tres escenas reales. El tronco navega,
## cambia de vía y permite volver sin recolocar a Diego durante la travesía.

func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://swamp-navigation-%d" % Time.get_ticks_usec()
	for number in [1, 2, 3]:
		main = (load("res://game/boot/campaign/world_06/level_%02d.tscn" % number) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch)
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = main.player
		main.settings.classic_touch = true
		main.settings.left_handed = false
		main.settings.show_touch = true
		main.settings.gesture_scale = 1.0
		main.touch.refresh()
		hero.controls.full_jump = number != 1
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await step(6)
		var channels: Array[RootSwamp] = []
		var longs: Array[RootSwamp] = []
		for child in stage.get_children():
			if child is RootSwamp:
				var id := String(child.raft.definition.platform_id)
				if id.contains("_channel_"):
					channels.append(child)
				elif id.contains("_long_"):
					longs.append(child)
		if check(channels.size() == 1 and longs.size() == (3 if number == 3 else 1),
				"6-%d: los islotes y barrancos de la ruta acogen %d tramos nuevos de navegación" % [number, channels.size() + longs.size()]):
			await _exercise(channels[0], number)
			await _exercise(longs[0], number)
		await preload("res://tools/tests/audio_cleanup.gd").flush(self)
		main.queue_free()
		await step(4)
	print("NAVEGACIÓN PANTANO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _exercise(crossing: RootSwamp, number: int) -> void:
	var prefix := "6-%d: " % number
	var bank := crossing.near_bank + Vector2(-32.0, -15.0)
	var other := crossing.far_bank + Vector2(40.0, -15.0)
	stage.respawn_position = bank
	stage.respawn_player()
	await step(8)
	var ray := PhysicsRayQueryParameters2D.create(stage.to_global(Vector2(crossing.near_bank.x + 370.0, 545.0)),
		stage.to_global(Vector2(crossing.near_bank.x + 370.0, 680.0)), 1)
	check(stage.get_world_2d().direct_space_state.intersect_ray(ray).is_empty(),
		prefix + "los viejos islotes no ofrecen un suelo de avance paralelo")
	if not check(await _board_touch(crossing.raft), prefix + "sube desde terreno firme con toque de salto"):
		return
	await _shift(crossing.raft, 0.0, 28)
	axis(0.0)
	await step(36)
	var stop := crossing.travel
	await step(35)
	check(absf(crossing.travel - stop) < 0.004 and crossing.raft.carries(hero),
		prefix + "el centro detiene el tronco; esperar no lo mueve")
	var calm := false
	for i in 300:
		_trim(crossing.raft, 49.0)
		await step(1)
		if crossing.fork == 1 and crossing.travel > 0.31:
			calm = true
			break
	check(calm, prefix + "un poco de peso toma el remanso")
	var reverse_at := crossing.travel
	await _shift(crossing.raft, -56.0, 38)
	for i in 95:
		_trim(crossing.raft, -56.0)
		await step(1)
		if crossing.travel + 0.16 < reverse_at:
			break
	check(crossing.travel + 0.16 < reverse_at and crossing.raft.carries(hero), prefix + "la punta opuesta invierte el trayecto sin desmontar")
	var low := false
	var second := false
	for i in 470:
		_trim(crossing.raft, 88.0)
		await step(1)
		if crossing.fork == 2 and crossing.travel < 0.50:
			low = true
		if crossing.fork == 2 and crossing.travel > 0.60:
			second = true
		if crossing.travel == 1.0 or hero.dead:
			break
	axis(0.0)
	check(low and (crossing.fork_count < 2 or second), prefix + "el peso alto toma la vía rápida en la curva o curvas")
	if not check(crossing.travel == 1.0 and crossing.raft.carries(hero), prefix + "alcanza el amarre opuesto sobre el mismo tronco"):
		return
	check(await _jump_ashore(other), prefix + "salta a tierra firme con el mismo gesto")
	stage.respawn_position = bank
	stage.respawn_player()
	await step(9)
	check(crossing.travel == 0.0 and crossing.fork == 0 and is_zero_approx(crossing.speed),
		prefix + "el guardado anterior rearma solo la travesía")


func _trim(raft: ForestMovingPlatform, relative: float) -> void:
	var target := raft.position.x + relative
	var error := target - hero.position.x - hero.velocity.x * 0.10
	axis(clampf(error / 51.0, -0.78, 0.78) if absf(error) > 5.0 else 0.0)


func _shift(raft: ForestMovingPlatform, relative: float, frames: int) -> void:
	for i in frames:
		_trim(raft, relative)
		await step(1)


func _board_touch(raft: ForestMovingPlatform) -> bool:
	tap(8, JUMP)
	for i in 110:
		_trim(raft, 0.0)
		await step(1)
		if raft.carries(hero):
			axis(0.0)
			return true
	axis(0.0)
	return false


func _jump_ashore(land: Vector2) -> bool:
	tap(8, JUMP)
	for i in 112:
		var offset := land.x - hero.position.x - hero.velocity.x * 0.08
		axis(clampf(offset / 45.0, -0.9, 0.9) if absf(offset) > 5.0 else 0.0)
		await step(1)
		if hero.is_on_floor() and absf(hero.position.y - land.y) < 4.0 and absf(hero.position.x - land.x) < 32.0:
			axis(0.0)
			return true
	axis(0.0)
	return false
