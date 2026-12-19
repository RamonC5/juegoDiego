extends "res://tools/tests/test_forest_route.gd"
## Las arenas reales: el control y la geometría, no un daño inyectado.

var guardian: CampaignBoss
var scratch := "user://guardian-challenges-%d" % Time.get_ticks_usec()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var level_progress := LevelProgress.new(scratch)
	level_progress.record_completion("world_04_boss", {})
	for w in range(5, 9):
		var id := "world_%02d" % w
		for n in range(1, 4):
			level_progress.record_completion("%s_level_%02d" % [id, n], {})
		var path := ForestAdventureCatalog.scene_for(id + "_boss", level_progress)
		if not check(not path.is_empty(), id + ": arena real desde el catálogo"):
			_finish()
			return
		main = (load(path) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		main.progress = level_progress
		stage = main.stage
		hero = main.player
		guardian = stage.boss
		check(stage.checkpoint_positions().is_empty() and stage.pine_stations.size() == 2,
			id + ": reintento local y munición básica")
		check(is_instance_valid(guardian.get("elements")), id + ": mecanismo instalado")
		if is_instance_valid(guardian.get("elements")):
			match w:
				5: await _echo()
				6: await _trunk()
				7: await _gust()
				8: await _pressure()
			await _legitimate_shot(id)
		level_progress.record_completion(id + "_boss", {})
		main.queue_free()
		paused = false
		await step(4)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	_finish()


func _echo() -> void:
	stage.respawn_player()
	hero.respawn(Vector2(511, 600))
	hero.invulnerability = 0.0
	guardian._warn("pillars")
	var first: Rect2 = guardian.attack_boxes()[0]
	var hp := hero.health
	check(first.has_point(Vector2(218, 530)) and not first.has_point(Vector2(511, 530)),
		"Amatista: un primer cristal anunciado, no tres columnas simultáneas")
	await step(25)
	var before := guardian.elapsed
	paused = true
	await step(8)
	check(is_equal_approx(guardian.elapsed, before) and hero.health == hp, "Amatista: pausa y aviso inocuo")
	paused = false
	# El segundo pulso cubrirá el suelo donde estaba Diego. Sale caminando
	# durante el primer aviso y atraviesa el duelo por el espacio intermedio.
	hero.controls.set_virtual_axis(1)
	await step(28)
	hero.controls.set_virtual_axis(0)
	await step(180)
	check(hero.health == hp and hero.position.x > 595.0 and hero.position.x < 735.0,
		"Amatista: sigue la señal y evita los pulsos con movimiento real")

	stage.respawn_player()
	hero.respawn(Vector2(218, 600))
	hero.invulnerability = 0.0
	guardian._warn("pillars")
	hp = hero.health
	await step(130)
	check(hero.health == hp - 1, "Amatista: no moverse en la columna anunciada sí causa daño")


func _trunk() -> void:
	stage.respawn_player()
	hero.respawn(Vector2(520, 600))
	hero.invulnerability = 0.0
	await step(5)
	var hp := hero.health
	var _old_angular := float(guardian.elements.tilt)
	guardian._warn("wave")
	hero.controls.request_tap_jump()
	await step(95)
	var deck: Node2D = guardian.elements.lever
	check(hero.is_on_floor() and hero.global_position.y <= 512.0 and deck.rotation > 0.085,
		"Manglón: salto real a un tronco y el peso inclina su extremo")
	check(guardian.elements.loaded_charge >= 0.32, "Manglón: mantener el peso carga el contrapeso")
	await step(175)
	check(hero.health == hp, "Manglón: la ola pasa por debajo del apoyo de raíces")
	check(guardian.state == CampaignBoss.State.OPEN and guardian._opening_time() > 5.2,
		"Manglón: el contrapeso amplía la apertura sin convertirse en requisito")
	stage.respawn_player()
	await step(10)
	check(is_zero_approx(guardian.elements.loaded_charge) and is_zero_approx(guardian.elements.lever.rotation),
		"Manglón: el reintento restablece el tronco y la carga (%.2f, %.2f)" % [guardian.elements.loaded_charge, guardian.elements.lever.rotation])


func _gust() -> void:
	stage.respawn_player()
	hero.respawn(Vector2(344, 460))
	var baseline := hero.position.y
	await step(13)
	baseline = hero.position.y - baseline
	hero.respawn(Vector2(344, 460))
	guardian._warn("wave")
	var launch := hero.position.y
	await step(13)
	check(guardian.elements.air_lift and baseline > 31.0 and hero.position.y - launch < 11.0,
		"Alisol: una corriente en el aviso sostiene realmente a Diego; fuera del aviso cae")
	hero.respawn(Vector2(240, 600))
	hero.invulnerability = 0.0
	var hp := hero.health
	await step(245)
	check(hero.health == hp and hero.is_on_floor(), "Alisol: la roca de barlovento permite refugiarse sin salto obligado")


func _pressure() -> void:
	stage.respawn_player()
	hero.respawn(Vector2(465, 600))
	hero.invulnerability = 0.0
	await step(4)
	guardian.health = 6
	guardian.cycle = 1
	guardian._warn("wave")
	var hp := hero.health
	var line: Rect2 = guardian.attack_boxes()[0]
	check(guardian.overhead_steam and line.end.y < 540.0, "Calderón: franja alta claramente anunciada")
	hero.controls.set_virtual_action(&"crouch", true)
	await step(185)
	check(hero.crouching and hero.health == hp, "Calderón: agachado en suelo firme queda debajo del vapor")
	hero.controls.set_virtual_action(&"crouch", false)

	stage.respawn_player()
	hero.respawn(Vector2(465, 600))
	hero.invulnerability = 0.0
	guardian.health = 6
	guardian.cycle = 1
	guardian._warn("wave")
	hp = hero.health
	await step(185)
	check(hero.health == hp - 1, "Calderón: el mismo vapor sí alcanza al Diego erguido")

	stage.respawn_player()
	hero.respawn(Vector2(685, 600))
	hero.invulnerability = 0.0
	guardian.health = 3
	guardian._warn("pillars")
	check(guardian.attack_boxes().size() == 3, "Calderón: tres respiraderos marcados en fase final")
	hp = hero.health
	await step(185)
	check(hero.health == hp, "Calderón: el refugio entre respiraderos no causa daño")


	stage.respawn_player()
	hero.respawn(Vector2(685, 600))
	hero.invulnerability = 0.0
	guardian.health = 3
	guardian._warn("pillars")
	var opening := guardian._opening_time()
	hero.controls.set_virtual_action(&"crouch", true)
	await step(26)
	hero.controls.clear_virtual()
	var regions := guardian.attack_boxes()
	check(guardian.get("redirected_outlet") == 1 and regions.size() == 2
			and not regions.any(func(area: Rect2) -> bool: return area.has_point(Vector2(875.0, 530.0))),
		"Calderón: agacharse en la válvula corta solo el respiradero conectado")
	check(guardian._opening_time() > opening + 0.60 and guardian.health == 3,
		"Calderón: desviar el vapor da margen para lanzar, pero no daña")
	stage.respawn_player()
	check(guardian.get("redirected_outlet") == -1, "Calderón: reintentar restablece las válvulas")


func _legitimate_shot(id: String) -> void:
	stage.respawn_player()
	hero.respawn(Vector2(768, 600))
	hero.invulnerability = 99
	await step(8)
	hero.controls.set_virtual_axis(1)
	await step(1)
	hero.controls.set_virtual_axis(0)
	hero.controls.set_virtual_action(&"grab_throw", true)
	await step(1)
	hero.controls.set_virtual_action(&"grab_throw", false)
	await step(26)
	var item := hero.held_object
	if not check(is_instance_valid(item), id + ": recoge una piña renovable sin colección"):
		return
	for _i in 850:
		if guardian.state == CampaignBoss.State.OPEN:
			break
		await step(1)
	if not check(guardian.state == CampaignBoss.State.OPEN, id + ": apertura auténtica tras la cadena"):
		return
	var before := guardian.health
	var serial := item.launch_serial
	hero.controls.set_virtual_action(&"grab_throw", true)
	await step(1)
	hero.controls.set_virtual_action(&"grab_throw", false)
	await step(64)
	check(guardian.health == before - 1 and item.launch_serial == serial + 1,
		id + ": la piña real golpea el punto débil")
	guardian._enter(CampaignBoss.State.DEFEATED)
	check(guardian.attack_boxes().is_empty(), id + ": después de vencer no quedan zonas de daño")
	hero._die()
	stage.respawn_player()
	await step(8)
	check(not hero.dead and guardian.health == guardian.maximum_health and guardian.state == CampaignBoss.State.INTRO,
		id + ": reintento limpia encuentros y devuelve salud al jefe")


func _finish() -> void:
	for kind in ["", ".collection"]:
		for suffix in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(scratch + kind + suffix)
	print("EXÁMENES DE GUARDIÁN: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)
