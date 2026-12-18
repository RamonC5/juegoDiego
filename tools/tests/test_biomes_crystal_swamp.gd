extends "res://tools/tests/test_forest_route.gd"
## Escenas reales 5-1…5-3 y 6-1…6-3; solo se aísla el combate.
## Se sitúa a Diego al comienzo de cada encuentro, pero no se le teletransporta para resolverlo.


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://biomas-cp-%d" % Time.get_ticks_usec()
	for world in [5, 6]:
		for number in range(1, 4):
			var id := "%d-%d" % [world, number]
			var path := "res://game/boot/campaign/world_%02d/level_%02d.tscn" % [world, number]
			main = (load(path) as PackedScene).instantiate()
			main.collection_progress = CollectionProgress.new(scratch + ".collection")
			root.add_child(main)
			current_scene = main
			stage = main.stage
			hero = main.player
			hero.invulnerability = 100000.0
			hero.collision_mask = 1
			hero.foot_sensor.collision_mask = 0
			for enemy in stage.enemies:
				enemy.set_physics_process(false)
				enemy.collision_layer = 0
				enemy._stomp.collision_layer = 0
				enemy._contact.monitoring = false
			hero.controls.automatic_run = true
			hero.controls.full_jump = true
			await step(6)
			check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 3
				and stage.campaign_secret != null and not stage.exit_door.is_open,
				id + ": se mantienen tres llaves, tres faroles y su zona secreta")
			if world == 5:
				await _check_resonance(id, number)
			else:
				await _check_rafts(id)
			main.queue_free()
			paused = false
			await step(4)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("CRISTAL Y PANTANO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _check_resonance(id: String, number: int) -> void:
	var room := stage.get_node_or_null("CrystalResonance") as CrystalCaves
	if not check(room != null, id + ": geoda en la aventura real"):
		return
	var anchor := room.position
	hero.respawn(anchor + Vector2(-575.0, 0.0))
	await step(5)
	hero.controls.set_virtual_axis(1.0)
	await step(130)
	hero.controls.clear_virtual()
	check(hero.position.x < anchor.x - 83.0 and not room.open and not room.key.taken,
		id + ": pasar corriendo no abre nada; el cascarón físico protege la segunda llave")
	var initial_note := room.sequence[0]
	await _stand_on_note(room, initial_note)
	check(room.progress == 1 and not room.open, id + ": primera nota deja visible el avance")
	paused = true
	await step(30)
	check(room.progress == 1 and not room.open, id + ": pausar no completa ni rearma notas")
	paused = false
	if number == 1:
		# La primera es triángulo. Bajar a tierra fuera de la nota y repetirla no abre.
		await walk_to(anchor.x - 563.0, 180)
		await _stand_on_note(room, initial_note)
		check(room.progress == 1 and not room.open, id + ": error vuelve de forma segura al prefijo válido")
	else:
		var wrong := 3 - initial_note - room.sequence[1]
		await _stand_on_note(room, wrong)
		check(room.progress == 0 and not room.open,
			id + ": nota incorrecta no deja abierta la geoda")
	stage.respawn_position = anchor + Vector2(-575.0, 0.0)
	stage.respawn_player()
	await step(6)
	check(room.progress == 0 and not room.open, id + ": reintento anterior rearma físicamente la geoda")
	for note in room.sequence:
		await _stand_on_note(room, note)
	check(room.open and room.progress == number + 1, id + ": orden real de %d notas abre la geoda" % (number + 1))
	await walk_to(anchor.x, 170)
	await step(12)
	check(room.key.taken and stage.collected_keys == [1] and not stage.exit_door.is_open,
		id + ": el contacto real recoge solo la llave original sin saltarse las otras")
	stage.respawn_player()
	await step(8)
	check(room.key.taken and room.open and stage.collected_keys == [1], id + ": el reintento no duplica ni quita la llave")


func _stand_on_note(room: CrystalCaves, note: int) -> void:
	await walk_to(room.position.x + CrystalCaves.PAD_X[note], 210)
	await step(34)


func _check_rafts(id: String) -> void:
	var crossings: Array[RootSwamp] = []
	for child in stage.get_children():
		if child is RootSwamp:
			crossings.append(child)
	if not check(not crossings.is_empty(), id + ": balsa bajo carga en el paso principal real"):
		return
	for crossing in crossings:
		await _ride_checkpointed(id, crossing)


func _ride_checkpointed(id: String, crossing: RootSwamp) -> void:
	var left := crossing.near_bank + Vector2(-39.0, -15.0)
	var right := crossing.far_bank + Vector2(54.0, -15.0)
	stage.respawn_position = left
	stage.respawn_player()
	await step(105)
	check(absf(crossing.raft.position.x - crossing.raft.definition.start_position.x) < 3.0
		and crossing.depth < 0.5 and crossing.heading == 0.0,
		id + ": descargada no parte por temporizador")
	if not check(await _board(crossing.raft), id + ": salto real desde tierra firme a la balsa"):
		return
	await step(32)
	check(crossing.depth > 7.0 and crossing.raft.carries(hero)
		and crossing.heading == 1.0 and crossing.travel > 0.0,
		id + ": el peso hunde y libera la balsa, el suelo de abajo no finge el transporte")
	var previous := crossing.travel
	paused = true
	await step(27)
	check(is_equal_approx(previous, crossing.travel), id + ": la pausa congela la travesía")
	paused = false
	for i in 470:
		if crossing.travel == 1.0:
			break
		await step(1)
	check(crossing.travel == 1.0 and crossing.raft.carries(hero), id + ": lleva a Diego hasta la orilla opuesta")
	var centered_depth := crossing.depth
	hero.controls.set_virtual_axis(1.0)
	for frame in 22:
		if hero.position.x - crossing.raft.position.x >= 65.0:
			break
		await step(1)
	hero.controls.clear_virtual()
	await step(14)
	check(crossing.travel == 1.0 and crossing.raft.carries(hero) and crossing.depth > centered_depth + 4.0,
		id + ": al acercarse a un extremo la carga hunde más la cubierta")
	if not check(await jump_to(right.x, 600.0), id + ": desembarco por salto real sobre tierra seca"):
		return
	await step(20)
	check(crossing.travel == 1.0 and crossing.depth < 0.5, id + ": sin carga vuelve a flotar y espera")
	var replay := await _board(crossing.raft)
	check(replay, id + ": puede regresar abordando desde la derecha")
	if replay:
		for i in 475:
			if crossing.travel == 0.0:
				break
			await step(1)
		check(crossing.travel == 0.0 and crossing.raft.carries(hero)
			and await jump_to(left.x, 600.0), id + ": devuelve físicamente a la orilla anterior")
	# Se simula el reintento en un farol posterior: llamar la balsa, no saltar al vacío.
	stage.respawn_position = left
	stage.respawn_player()
	await step(5)
	hero.respawn(right)
	for i in 470:
		if crossing.travel == 1.0:
			break
		await step(1)
	check(crossing.travel == 1.0 and not crossing.raft.carries(hero) and not hero.dead,
		id + ": si vuelves de un farol posterior, la balsa viene vacía hasta tu orilla")


func _board(ferry: ForestMovingPlatform) -> bool:
	hero.controls.request_tap_jump()
	for frame in 112:
		if ferry.carries(hero):
			hero.controls.clear_virtual()
			return true
		if hero.dead:
			break
		var distance := ferry.position.x - hero.position.x
		hero.controls.set_virtual_axis(signf(distance) if absf(distance) > 10.0 else 0.0)
		await step(1)
	hero.controls.clear_virtual()
	return false
