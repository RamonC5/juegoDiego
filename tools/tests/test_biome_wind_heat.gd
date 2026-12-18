extends "res://tools/tests/test_forest_route.gd"
## Recorre los nuevos obstáculos sobre la geometría real de las seis aventuras.
## Resitúa al principio de cada tramo y aísla enemigos; no simula una partida completa.


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://wind-heat-%s" % Time.get_ticks_usec()
	for world in [7, 8]:
		for level in range(1, 4):
			var id := "world_%02d_level_%02d" % [world, level]
			var route := "res://game/boot/campaign/world_%02d/level_%02d.tscn" % [world, level]
			main = (load(route) as PackedScene).instantiate()
			main.collection_progress = CollectionProgress.new(scratch)
			root.add_child(main)
			current_scene = main
			stage = main.stage
			hero = main.player
			hero.controls.automatic_run = true
			hero.controls.full_jump = true
			hero.collision_mask = 1
			hero.foot_sensor.collision_mask = 0
			for enemy in stage.enemies:
				enemy.set_physics_process(false)
				enemy.collision_layer = 0
				enemy._contact.monitoring = false
			await step(6)
			check(stage.DEFINITION.level_id == id and stage.level_keys.size() == 3 and not stage.exit_door.is_open,
				id + ": tres llaves originales, salida cerrada")
			check(stage.checkpoint_positions().size() == 3 and is_instance_valid((stage as CampaignStage).campaign_secret),
				id + ": tres faroles y secreto intactos")
			if world == 7:
				await _check_wind(id)
			else:
				await _check_heat(id)
			main.queue_free()
			await process_frame
	DirAccess.remove_absolute(scratch)
	DirAccess.remove_absolute(scratch + ".bak")
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("VIENTO Y CALOR: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _check_wind(id: String) -> void:
	var count := 0
	var key_lifts := 0
	for mover in stage.moving_platforms:
		if not mover.has_meta(&"sky_wind"):
			continue
		var wind: SkyIslands = mover.get_meta(&"sky_wind")
		count += 1
		check(not mover.visible and mover.collision_layer == 0, id + ": el viento sustituye el ascensor")
		hero.respawn(Vector2(wind.reaches.position.x - 78.0, 600.0))
		await step(8)
		var let_go := false
		var reached := false
		var lifted := false
		for i in 235:
			hero.controls.set_virtual_axis(0 if let_go else 1)
			await step(1)
			lifted = lifted or (wind.engaged and hero.position.y < 555.0 and hero.velocity.y < -100.0)
			if hero.position.x > wind.landing.position.x + 82.0 and hero.position.y <= wind.landing.position.y + 4.0:
				let_go = true
			if let_go and hero.is_on_floor():
				reached = absf(hero.position.y - wind.landing.position.y) <= 4.0
				break
		hero.controls.clear_virtual()
		check(lifted and reached and not hero.dead, id + ": sube con la corriente y entra al balcón sin saltos")
		if not reached:
			continue
		for at in stage.DEFINITION.key_positions:
			if at.x <= wind.landing.position.x or at.x >= wind.landing.end.x \
					or absf(at.y - wind.landing.position.y + 50.0) > 4.0:
				continue
			var before := stage.collected_keys.size()
			check(await walk_to(at.x, 215) and stage.collected_keys.size() == before + 1,
				id + ": el ascenso conduce a una llave real")
			key_lifts += 1
		if count == 1:
			var before := wind.elapsed
			paused = true
			await step(12)
			check(is_equal_approx(wind.elapsed, before), id + ": viento detenido durante pausa")
			paused = false
	check(count >= 3 and key_lifts >= 1, id + ": corrientes recurrentes y al menos una necesaria para las llaves")


func _check_heat(id: String) -> void:
	var count := 0
	for mover in stage.moving_platforms:
		if not mover.has_meta(&"heat_crossing"):
			continue
		var crossing: ObsidianVolcano = mover.get_meta(&"heat_crossing")
		count += 1
		check(not mover.visible and mover.collision_layer == 0 and crossing.surfaces.size() == 5,
			id + ": el cruce usa rocas térmicas y refugios, no una losa móvil")
		crossing.seconds = 0.0
		hero.respawn(Vector2(crossing.left_bank - 45, 600))
		hero.invulnerability = 0.0
		await step(8)
		var full_health := hero.health
		var crossed := true
		for i in crossing.surfaces.size():
			var deck: Rect2 = crossing.surfaces[i]
			if crossing.warm_slots.has(i):
				# Esperar en la anterior fría hasta que acabe el ciclo; cruzar
				# al principio de la ventana siguiente permite ambos saltos.
				for tick in 650:
					var slot := crossing.warm_slots.find(i)
					var phase := fposmod(crossing.seconds + crossing.clocks[slot],
						crossing.cold_seconds + crossing.WARNING_SECONDS + crossing.hot_seconds)
					if phase < crossing.cold_seconds - 2.2:
						break
					await step(1)
			if not await jump_to(deck.get_center().x, deck.position.y):
				crossed = false
				break
		if crossed:
			crossed = await jump_to(crossing.right_bank + 70, 600)
		check(crossed and hero.health == full_health and not hero.dead,
			id + ": cruza con saltos reales esperando en refugios, sin daño")
		if count == 1:
			await _heat_states(id, crossing)
	check(count >= 3, id + ": el ciclo de basalto reaparece en el recorrido")


func _heat_states(id: String, crossing: ObsidianVolcano) -> void:
	var slot := crossing.warm_slots[0]
	var plate: Rect2 = crossing.surfaces[slot]
	hero.respawn(Vector2(plate.get_center().x, plate.position.y))
	hero.invulnerability = 0.0
	var full_health := hero.health
	crossing.seconds = crossing.cold_seconds + 0.1
	await step(6)
	check(crossing.temperature(slot) == crossing.WARNING and hero.health == full_health,
		id + ": el vapor avisa sin infligir daño")
	var clock := crossing.seconds
	paused = true
	await step(12)
	check(crossing.seconds == clock, id + ": la pausa congela la fase térmica")
	paused = false
	crossing.seconds = crossing.cold_seconds + crossing.WARNING_SECONDS + 0.2
	await step(8)
	check(hero.health == full_health - 1 and not hero.dead, id + ": solo el basalto caliente daña")
	stage.respawn_player()
	check(crossing.temperature(slot) == crossing.COLD and not hero.dead,
		id + ": el cruce posterior rearma el primer intervalo frío al reaparecer")
