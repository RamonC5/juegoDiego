extends "res://tools/tests/test_forest_route.gd"
## Escenas reales 5-1…5-3 y 6-1…6-3; solo se aísla el combate.
## Se sitúa a Diego al comienzo de cada encuentro, pero no se le teletransporta para resolverlo.

const SWAMP_STEER := preload("res://tools/tests/swamp_steer.gd")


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
			check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2
				and stage.campaign_secret != null and not stage.exit_door.is_open,
				id + ": se mantienen tres llaves, dos faroles y su zona secreta")
			if world == 5:
				await _check_resonance(id, number)
			else:
				await _check_rafts(id)
			await preload("res://tools/tests/audio_cleanup.gd").retire_scene(self, main)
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
	check(await _stand_on_note(room, initial_note), id + ": alcanza físicamente la primera placa a su altura")
	check(room.progress == 1 and not room.open, id + ": primera nota deja visible el avance")
	paused = true
	await step(30)
	check(room.progress == 1 and not room.open, id + ": pausar no completa ni rearma notas")
	paused = false
	if number == 1:
		# La primera es triángulo. Bajar a tierra fuera de la nota y repetirla no abre.
		await walk_to(anchor.x - 563.0, 180)
		check(await _stand_on_note(room, initial_note), id + ": repite la figura con un contacto nuevo")
		check(room.progress == 1 and not room.open, id + ": error vuelve de forma segura al prefijo válido")
	else:
		var wrong := 3 - initial_note - room.sequence[1]
		check(await _stand_on_note(room, wrong), id + ": llega a la losa incorrecta físicamente")
		check(room.progress == 0 and not room.open,
			id + ": nota incorrecta no deja abierta la geoda")
	check(room.replay_count > 0 and room.pulse_count <= 1, id + ": error repite pista sin acumular ondas")
	stage.respawn_position = anchor + Vector2(-575.0, 0.0)
	stage.respawn_player()
	await step(6)
	check(room.progress == 0 and not room.open, id + ": reintento anterior rearma físicamente la geoda")
	for note in room.sequence:
		if not check(await _stand_on_note(room, note), id + ": nota %d alcanzada a cota real" % note):
			return
	check(room.open and room.progress == number + 1, id + ": orden real de %d notas abre la geoda" % (number + 1))
	await walk_to(anchor.x, 170)
	await step(12)
	check(room.key.taken and stage.collected_keys == [1] and not stage.exit_door.is_open,
		id + ": el contacto real recoge solo la llave original sin saltarse las otras")
	stage.respawn_player()
	await step(8)
	check(room.key.taken and room.open and stage.collected_keys == [1], id + ": el reintento no duplica ni quita la llave")


func _stand_on_note(room: CrystalCaves, note: int) -> bool:
	var target := room.to_global(room.pad_point(note))
	if target.y >= 590.0:
		if not await _settle_crystal_x(target, 240):
			return false
	else:
		# Si estamos muy lejos, acercarnos al espacio neutro entre dos
		# placas, no activar una nota intermedia por el camino.
		if absf(hero.position.x - target.x) > 176.0:
			var side := signf(hero.position.x - target.x)
			if not await _settle_crystal_x(Vector2(target.x + side * 72.0, room.position.y), 240):
				return false
		var landed := false
		for attempt in 3:
			if hero.is_on_floor() and absf(hero.position.y - target.y) < 4.0 and absf(hero.position.x - target.x) < 24.0:
				landed = true
				break
			hero.controls.clear_virtual()
			hero.controls.request_tap_jump()
			for tick in 95:
				var error := target.x - hero.position.x - hero.velocity.x * 0.11
				hero.controls.set_virtual_axis(clampf(error / 35.0, -0.86, 0.86))
				await step(1)
				if tick > 12 and hero.is_on_floor() and absf(hero.position.y - target.y) < 4.0 and absf(hero.position.x - target.x) < 24.0:
					landed = true
					break
			if landed:
				break
		if not landed or not await _settle_crystal_x(target, 80):
			return false
	hero.controls.clear_virtual()
	await step(34)
	return hero.is_on_floor() and hero.position.distance_to(target) < 18.0


func _settle_crystal_x(target: Vector2, limit: int) -> bool:
	for tick in limit:
		var dx := target.x - hero.position.x
		if hero.is_on_floor() and absf(hero.position.y - target.y) < 4.0 and absf(dx) < 7.0 and absf(hero.velocity.x) < 14.0:
			hero.controls.clear_virtual()
			return true
		var error := dx - hero.velocity.x * 0.12
		hero.controls.set_virtual_axis(clampf(error / 34.0, -0.90, 0.90))
		await step(1)
	hero.controls.clear_virtual()
	return false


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
	# Embarcar no basta para mover el tronco: coloca a Diego físicamente en
	# el centro y luego carga una punta para dirigir el viaje por el remanso.
	for i in 50:
		var center := crossing.raft.position.x - hero.position.x
		hero.controls.set_virtual_axis(clampf((center - hero.velocity.x * 0.10) / 34.0, -0.55, 0.55))
		await step(1)
	hero.controls.clear_virtual()
	await step(28)
	check(crossing.depth > 7.0 and crossing.raft.carries(hero)
		and is_zero_approx(crossing.heading),
		id + ": el tronco baja bajo el peso, pero en el centro no inicia un viaje con reloj")
	hero.controls.set_virtual_axis(1.0)
	await step(11)
	hero.controls.clear_virtual()
	await step(8)
	check(crossing.heading == 1.0 and crossing.travel > 0.0,
		id + ": caminar hacia la punta derecha impulsa realmente la balsa")
	var previous := crossing.travel
	paused = true
	await step(27)
	check(is_equal_approx(previous, crossing.travel), id + ": la pausa congela la travesía")
	paused = false
	check(await SWAMP_STEER.ride(self, hero, crossing, 1.0), id + ": lleva a Diego hasta la orilla opuesta")
	check(crossing.depth > 13.0 and absf(crossing.rocking) > 0.2,
		id + ": al acercarse a un extremo la carga hunde más la cubierta")
	# El amarre nuevo de 6-1 tiene una raíz física antes de tierra seca.
	# No vale tocar otro apoyo a cualquier altura: aterrizar justo sobre
	# esa raíz, probar su collider y volver a embarcar desde allí.
	if is_instance_valid(crossing.landing_root):
		var dock := crossing.landing_root_rect
		var target := crossing.position + dock.position + Vector2(26.0, 0.0)
		var landed := await _land_dock(target, crossing.landing_root)
		var supported := false
		for i in hero.get_slide_collision_count():
			supported = supported or hero.get_slide_collision(i).get_collider() == crossing.landing_root
		if not check(landed and supported, id + ": desembarco por salto real sobre raíz de amarre física"):
			return
	else:
		if not check(await jump_to(right.x, 600.0), id + ": desembarco por salto real sobre tierra seca"):
			return
	await step(20)
	check(crossing.travel == 1.0 and crossing.depth < 0.5, id + ": sin carga vuelve a flotar y espera")
	var replay := await _board(crossing.raft)
	check(replay, id + ": puede regresar abordando desde la derecha")
	if replay:
		check(await SWAMP_STEER.ride(self, hero, crossing, -1.0, true)
			and await jump_to(left.x, 600.0), id + ": devuelve físicamente a la orilla anterior por el canal rápido")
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


func _land_dock(target: Vector2, support: StaticBody2D) -> bool:
	# La raíz de amarre queda justo antes de una repisa elevada. Frenar
	# físicamente el salto evita pasarse por encima de esa repisa.
	hero.controls.clear_virtual()
	await step(2)
	hero.controls.request_tap_jump()
	var was_air := false
	for tick in 145:
		var brake := hero.velocity.x * absf(hero.velocity.x) / 4100.0
		hero.controls.set_virtual_axis(clampf((target.x - hero.position.x - brake) / 27.0,-0.9,0.9))
		await step(1)
		was_air = was_air or not hero.is_on_floor()
		if was_air and hero.is_on_floor() and tick>5:
			break
	hero.controls.clear_virtual()
	if not hero.is_on_floor() or absf(hero.position.y-target.y)>4.0:
		return false
	for i in hero.get_slide_collision_count():
		if hero.get_slide_collision(i).get_collider()==support:
			return true
	return false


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
