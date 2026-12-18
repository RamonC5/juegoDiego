extends "res://tools/tests/test_forest_route.gd"
## Recorre andenes y entradas físicamente; coloca fixtures cerca de mecanismos para probarlos por separado.

var secret: CampaignSecret


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://all-secrets-%s" % Time.get_ticks_usec()
	for world in range(3, 9):
		for level in range(1, 4):
			var id := "world_%02d_level_%02d" % [world, level]
			var path := "res://game/boot/campaign/world_%02d/level_%02d.tscn" % [world, level]
			main = (load(path) as PackedScene).instantiate()
			main.collection_progress = CollectionProgress.new(scratch + ".collection")
			root.add_child(main)
			current_scene = main
			stage = main.stage
			hero = main.player
			hero.collision_mask = 1
			hero.invulnerability = 99999
			hero.foot_sensor.collision_mask = 0
			for enemy in stage.enemies:
				enemy.set_physics_process(false)
				enemy.collision_layer = 0
				enemy._contact.monitoring = false
			secret = stage.get("campaign_secret")
			if not check(secret != null and not secret.solved and not secret._rewards.is_empty(),
					"%s tiene desvío, tótem y premio aún no obtenido" % id):
				_finish()
				return
			check(stage.level_keys.size() == 3 and not stage.exit_door.is_open, "%s sigue exigiendo solo sus propias llaves" % id)
			if secret.lower:
				hero.respawn(secret.position + Vector2(-32, 600))
				await step(6)
				check(await _short_walk(secret.position.x + 185) and absf(hero.position.y - 600) < 4 and not secret.solved,
					"%s atraviesa la losa sin entrar" % id)
				hero.respawn(secret.position + Vector2(70, 600))
				await step(8)
				hero.controls.set_virtual_action(&"crouch", true)
				await step(55)
				check(hero.position.y > 690.0 and not hero.dead, "%s desciende al agacharse" % id)
				hero.controls.clear_virtual()
			else:
				check(secret.movers.size() >= 1 and secret.movers[0].definition.start_position.y > 560.0,
						"%s acceso elevado desde el camino" % id)
			var reward: ForestCollectible = secret._rewards.back()
			if secret.mode != "crawl":
				check(not secret.solved and not reward.request_collection.call(reward),
					"%s premio bloqueado antes del reto" % id)
			check(await _satisfy_mechanic(), "%s activa su mecánica de desvío" % id)
			if secret.mode == "crystal_echo":
				var origin_x := secret.position.x
				check(await _short_walk(origin_x + 744.0)
					and await jump_to(origin_x + 958.0, secret.base_y - 100.0)
					and secret._bridge.visible and secret._bridge.collision_layer == 1,
					"%s salta y se apoya en el puente original desplegado por las placas" % id)
				# El salto comprueba la altura del apoyo, no que se aterrice
				# justo bajo el premio. Termina el cruce andando sobre el puente.
				check(await _short_walk(secret.prize_position.x)
					and absf(hero.position.y - (secret.base_y - 100.0)) < 4.0,
					"%s alcanza el cristal caminando sobre el puente" % id)
			else:
				hero.respawn(secret.prize_position + Vector2(0, 34))
			await step(31)
			check(reward.taken and main.collection_progress.has_item(reward.persistent_id),
				"%s guarda su premio por ID" % id)
			if not secret.lower and secret.mode == "double_lift":
				await _check_elevated_return(id)
			elif secret.mode == "crystal_echo":
				check(await _short_walk(secret.position.x + CampaignSecret.WIDTH + 33.0)
					and absf(hero.position.y - 600.0) < 4.0 and not hero.dead,
					"%s alcanza el sendero por las repisas de retorno sin recolocarse" % id)
			secret.reset_attempt()
			check(reward.taken and not secret.solved, "%s reintento no duplica el premio" % id)
			if secret.mode == "crystal_echo":
				check(secret.echo_progress == 0 and not secret._bridge.visible and secret._bridge.collision_layer == 0,
					"%s rearma las placas y retira el apoyo, sin cambiar el premio guardado" % id)
			main.queue_free()
			await step(3)
	DirAccess.remove_absolute(scratch + ".collection")
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("SECRETOS: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _short_walk(x: float) -> bool:
	for frame in 180:
		if absf(hero.position.x - x) < 8:
			hero.controls.clear_virtual()
			await step(8)
			return true
		hero.controls.set_virtual_axis(signf(x - hero.position.x))
		await step(1)
	return false


func _check_elevated_return(id: String) -> void:
	# Desde la repisa del premio, sigue el retorno original hasta la tierra.
	# Contabiliza contacto con la pendiente: saltársela cayendo no vale.
	var far_side := secret.position.x + CampaignSecret.WIDTH + 105.0
	var near_side := secret.position.x + 940.0
	var touched_slope := false
	hero.controls.set_virtual_axis(1.0)
	for tick in 220:
		await step(1)
		for i in hero.get_slide_collision_count():
			var normal := hero.get_slide_collision(i).get_normal()
			if normal.x > 0.5 and normal.y < -0.5 and hero.position.y < 545.0:
				touched_slope = true
		if hero.position.x >= far_side and hero.is_on_floor():
			break
	hero.controls.clear_virtual()
	check(touched_slope and hero.position.x >= far_side and absf(hero.position.y - 600.0) < 4.0,
		"%s baja desde la repisa usando la superficie de la rampa" % id)
	check(await _short_walk(near_side) and absf(hero.position.y - 600.0) < 4.0,
		"%s pasa por debajo de la rampa hacia la izquierda" % id)
	check(await _short_walk(far_side) and absf(hero.position.y - 600.0) < 4.0,
		"%s pasa por debajo de la rampa hacia la derecha" % id)


func _satisfy_mechanic() -> bool:
	hero.controls.clear_virtual()
	match secret.mode:
		"crawl":
			hero.respawn(secret.position + Vector2(499, secret.base_y))
			await step(3)
		"pots", "target":
			var stone: ThrowableObject = secret.objects[0]
			for figure in secret.targets:
				stone.reset_to_spawn()
				stone.pick_up(hero.hand)
				stone.release(1.0, Vector2.ZERO)
				figure.receive_thrown_hit(stone)
				await step(2)
		"crystal_echo":
			var origin_x := secret.position.x
			hero.respawn(secret.position + Vector2(467.0, secret.base_y))
			await step(5)
			check(secret.objects.is_empty() and secret.targets.is_empty()
				and not secret._bridge.visible and secret._bridge.collision_layer == 0,
				"5-2 Geoda hendida sin diana ni munición; mismo puente oculto")
			var left := origin_x + float(CampaignSecret.ECHO_X[0])
			var right := origin_x + float(CampaignSecret.ECHO_X[1])
			check(await _short_walk(left) and secret.echo_progress == 0 and not secret.solved,
				"5-2 una pisada fuera de orden no abre el puente")
			check(await _short_walk(right) and secret.echo_progress == 1 and not secret.solved,
				"5-2 el rombo inicia el eco; no abre por sí solo")
			paused = true
			await step(16)
			check(secret.echo_progress == 1 and not secret.solved, "5-2 la pausa conserva el primer eco")
			paused = false
			if not await _short_walk(left):
				return false
		"plates":
			for i in secret.plates.size():
				var plate: Vector2 = secret.plates[i]
				hero.respawn(secret.position + plate)
				await step(4)
				var rock := secret.objects[i]
				rock.pick_up(hero.hand)
				hero.held_object = rock
				hero.controls.set_virtual_action(&"grab_throw", true)
				await step(2)
				hero.controls.set_virtual_action(&"grab_throw", false)
				await step(2)
		"vine", "vine_pair":
			for vine in secret.vines:
				hero.respawn(vine.grip_global_position() - DiegoPlayer.VINE_HAND_OFFSET)
				hero._try_grab_swinging_vine()
				await step(3)
		_:
			for i in range(0 if secret.lower else 1, secret.movers.size()):
				var deck: ForestMovingPlatform = secret.movers[i]
				deck.reset_cycle()
				await step(3)
				hero.respawn(deck.global_position - Vector2(0, 8))
				await step(14)
	return secret.solved
