extends SceneTree
## Carga cada aventura real. Accionamos a Diego de verdad; no se llama a
## receive_stomp/jumped para fingir uso. Los rivales se aíslan en la prueba
## de geometría, excepto en el ensayo de pisotón de Bosque 1-1.

var _checks := 0
var _fails := 0
var _game: Node2D
var _stage: ForestStage
var _hero: DiegoPlayer


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://main-rhythm-%s" % OS.get_process_id()
	var profile := CollectionProgress.new(scratch)
	for w in range(1, 9):
		for entry: Dictionary in ForestAdventureCatalog.levels_for("world_%02d" % w).slice(0, 3):
			_game = (load(entry.scene) as PackedScene).instantiate()
			_game.collection_progress = profile
			root.add_child(_game)
			_stage = _game.stage
			_hero = _game.player
			_hero.controls.automatic_run = true
			_hero.controls.full_jump = true
			var sites: Array = _stage.get_meta(&"main_rhythm_sites", [])
			_check(not sites.is_empty(), entry.id + ": ritmo en aventura real")
			_check(_stage.level_keys.size() == 3 and _stage.checkpoint_positions().size() == 2,
				entry.id + ": sin llave ni guardado añadidos")
			_check(_stage.collectibles.size() + _stage.fragments.size() == [74, 80, 86][_stage.DEFINITION.level_number - 1],
				entry.id + ": sin premio añadido ni retirado")
			for enemy in _stage.enemies:
				enemy.set_physics_process(false)
				enemy._contact.monitoring = false
			_hero.collision_mask = 1
			if not sites.is_empty():
				match w:
					1, 3, 4, 5: await _normal_landing(sites[0], entry.id, w)
					2: await _cross_current(sites[0], entry.id)
					6: await _board(sites[0], entry.id)
					7: await _rise(sites[0], entry.id)
					8: await _cross_pressure(sites[0], entry.id)
			_game.queue_free()
			await _ticks(3)
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("RITMO PRINCIPAL: %d comprobaciones, %d fallos" % [_checks, _fails])
	quit(0 if _fails == 0 else 1)


func _normal_landing(deck: Node2D, id: String, world: int) -> void:
	var start := deck.position + Vector2(-72.0, 600.0 - deck.position.y)
	_hero.respawn(start)
	_hero.invulnerability = 10.0
	await _ticks(4)
	_hero.controls.request_tap_jump()
	var landed := false
	for i in 115:
		var distance := deck.position.x + 38.0 - _hero.position.x
		_hero.controls.set_virtual_axis(clampf((distance - 0.22 * _hero.velocity.x) / 55.0, -0.75, 0.75))
		await _ticks(1)
		if _supports(deck):
			landed = true
			break
	_hero.controls.clear_virtual()
	_check(landed and _hero.jumps_used < 2 and not _hero.dead,
		id + ": Diego usa el apoyo con un solo salto")
	if world == 4:
		await _ticks(2)
		var ice := _stage.get_node("IcePeaksRuns") as IcePeaksRuns
		_check(ice.snow_bays.size() == 4 and ice._region_at(_hero.position) and not _hero.crouching,
			id + ": el apoyo conserva el deslizamiento erguido y cuatro zonas de nieve")
	elif world == 5:
		var y := deck.position.y
		var carried := false
		for i in 30:
			await _ticks(1)
			if absf(deck.position.y - y) > 5.0 and _supports(deck):
				carried = true
		_check(carried, id + ": la cornisa acompaña la oscilación real")
	elif id == "world_01_level_01":
		await _stomp_chain()


func _stomp_chain() -> void:
	# La muestra usa al Lengüín ya presente en el terreno a x≈1010,
	# no una diana añadida que se haga pasar por enemigo.
	var lizard: ForestEnemy
	for enemy in _stage.enemies:
		if absf(enemy.position.x - 1010.0) < 70.0 and absf(enemy.position.y - 600.0) < 10.0:
			lizard = enemy
			break
	if not _check(is_instance_valid(lizard), "Bosque 1-1: enemigo original junto a la rama"):
		return
	_hero.invulnerability = 10.0
	# Seguir desde el peldaño anterior; no recolocar a Diego entre el salto
	# de entrada, la plataforma original, la caída, la rama y la cuerda.
	_hero.controls.request_tap_jump()
	var on_ledge := false
	for i in 110:
		var remaining := 806.0 - _hero.position.x
		_hero.controls.set_virtual_axis(clampf((remaining - 0.19 * _hero.velocity.x) / 53.0, -0.8, 1.0))
		await _ticks(1)
		if _hero.is_on_floor() and absf(_hero.position.y - 515.0) < 4.0:
			on_ledge = true
			break
	if not _check(on_ledge, "Bosque 1-1: del peldaño a la repisa, sin trasladar a Diego"):
		return
	var bounce := false
	for i in 95:
		var dx := lizard.position.x - _hero.position.x
		_hero.controls.set_virtual_axis(clampf((dx - 0.11 * _hero.velocity.x) / 33.0, -0.55, 1.0))
		await _ticks(1)
		if not lizard.active and _hero.velocity.y < -200.0:
			bounce = true
			break
	_hero.controls.clear_virtual()
	_check(bounce, "Bosque 1-1: salto, pisotón y rebote sobre fauna real")
	if not bounce:
		return
	var branch := _stage.get_node("LandingAfterStomp") as ForestSpringBranch
	var reached := false
	for i in 58:
		var next_x := branch.position.x - 8.0 - _hero.position.x
		_hero.controls.set_virtual_axis(clampf((next_x - 0.21 * _hero.velocity.x) / 42.0, -0.75, 1.0))
		await _ticks(1)
		if _supports(branch):
			reached = true
			break
	_hero.controls.clear_virtual()
	_check(reached, "Bosque 1-1: el rebote alcanza la rama sin segundo salto")
	if not reached:
		return
	var old_route := _stage.get_node("ForestSpringRoute")
	var vine: ForestSwingingVine = old_route.get("pocket_vine")
	_hero.controls.request_tap_jump()
	var grappled := false
	for i in 76:
		var dx := vine.position.x - _hero.position.x
		_hero.controls.set_virtual_axis(clampf((dx - 0.11 * _hero.velocity.x) / 33.0, -0.85, 1.0))
		await _ticks(1)
		if _hero.attached_vine == vine:
			grappled = true
			break
	_hero.controls.clear_virtual()
	_check(grappled, "Bosque 1-1: de la rama a la liana bonus sin segundo salto")


func _cross_current(water: CoralWater, id: String) -> void:
	var inlet: Vector2 = water.get_meta(&"main_rhythm_inlet")
	_hero.respawn(inlet - Vector2(63.0, 0.0))
	await _ticks(6)
	var seen := false
	for i in 160:
		_hero.controls.set_virtual_swim_direction(Vector2(0.92, clampf((inlet.y - _hero.position.y) / 62.0, -0.44, 0.44)))
		await _ticks(1)
		if _hero.position.x >= inlet.x + 122.0 and _hero.swim_water == water:
			seen = true
			break
	_hero.controls.clear_virtual()
	_check(seen and water.play_surface_y(inlet.x) == 618.0 and not _hero.dead,
		id + ": nado real con la corriente sin alterar la superficie")


func _board(crossing: RootSwamp, id: String) -> void:
	var raft := crossing.raft
	var from := crossing.near_bank.x - 25.0
	_hero.respawn(Vector2(from, 600.0))
	_hero.invulnerability = 12.0
	await _ticks(5)
	_hero.controls.request_tap_jump()
	var boarded := false
	for i in 90:
		_hero.controls.set_virtual_axis(clampf((raft.position.x - _hero.position.x) / 55.0, -1.0, 1.0))
		await _ticks(1)
		if raft.carries(_hero):
			boarded = true
			break
	_hero.controls.clear_virtual()
	var crossed := false
	if boarded:
		crossed = await preload("res://tools/tests/swamp_steer.gd").ride(self, _hero, crossing, 1.0)
	_check(boarded and crossed and not _hero.dead,
		id + ": embarque con un salto y navegación real al desplazar el peso")


func _rise(course: Node2D, id: String) -> void:
	var gap: Vector2 = course.crossings[0]
	_hero.respawn(Vector2(gap.x - 58.0, 600.0))
	_hero.invulnerability = 10.0
	await _ticks(7)
	_hero.controls.request_tap_jump()
	_hero.controls.touch_jump_held = true
	var lifted := false
	for i in 235:
		_hero.controls.set_virtual_axis(1.0)
		await _ticks(1)
		lifted = lifted or (course.opened and course.lift > 0.6 and _hero.velocity.y < -100.0)
		if _hero.position.x >= gap.x + 820.0:
			break
	_hero.controls.clear_virtual()
	_check(lifted and not _hero.dead and _hero.position.x >= gap.x + 820.0 and _hero.jumps_used <= 1,
		id + ": el viento sostiene un vuelo dirigido más allá de un doble salto")


func _cross_pressure(heat: ObsidianVolcano, id: String) -> void:
	var valve: Vector2 = heat.call("valve_position", 1)
	_hero.respawn(valve)
	_hero.invulnerability = 10.0
	await _ticks(6)
	_hero.controls.set_virtual_action(&"crouch", true)
	await _ticks(59)
	_hero.controls.clear_virtual()
	_check(int(heat.get("mode")) == 1 and bool(heat.call("settled")),
		id + ": Diego enfría y despliega la calzada accionando el mecanismo él mismo")
	var deck := heat.surfaces[0]
	for i in 55:
		var reach := heat.left_bank - 20.0 - _hero.position.x
		_hero.controls.set_virtual_axis(clampf(reach / 38.0, 0.0, 1.0))
		await _ticks(1)
		if reach < 10.0:
			break
	_hero.controls.request_tap_jump()
	var landed := false
	for i in 97:
		var dx := deck.get_center().x - _hero.position.x
		_hero.controls.set_virtual_axis(clampf((dx - 0.12 * _hero.velocity.x) / 42.0, -0.75, 1.0))
		await _ticks(1)
		if _hero.is_on_floor() and absf(_hero.position.y - deck.position.y) < 4.0 \
				and absf(_hero.position.x - deck.get_center().x) < 53.0:
			landed = true
			break
	_hero.controls.clear_virtual()
	_check(landed and not _hero.dead, id + ": el circuito construye un apoyo que recibe un salto real")


func _supports(deck: Node2D) -> bool:
	if not _hero.is_on_floor():
		return false
	for i in _hero.get_slide_collision_count():
		if _hero.get_slide_collision(i).get_collider() == deck:
			return true
	return false


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame


func _check(ok: bool, label: String) -> bool:
	_checks += 1
	_fails += int(not ok)
	print("%s %s · %s" % ["OK" if ok else "FALLO", label, _hero.position])
	return ok
