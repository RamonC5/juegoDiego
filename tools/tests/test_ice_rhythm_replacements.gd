extends "res://tools/tests/test_forest_route.gd"
## Selección, contacto auténtico, alternativas y rearme de las tres sustituciones.
## Las posiciones de preparación aíslan cada trecho; el recorrido completo es otra suite.

const RHYTHM_INPUTS := preload("res://tools/tests/ice_route_inputs.gd")
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var _book := "user://ice-rhythm-%s" % Time.get_ticks_usec()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	for number in range(1, 4):
		var id := "world_04_level_%02d" % number
		var selector: ForestAdventureMenu = load("res://game/boot/campaign/world_04/menu.tscn").instantiate()
		selector.progress = LevelProgress.new(_book + ".json")
		root.add_child(selector)
		current_scene = selector
		await step(5)
		if not check(not selector.level_buttons[number - 1].disabled, id + ": una partida nueva puede elegir la fase"):
			break
		selector.level_buttons[number - 1].pressed.emit()
		await step(10)
		main = current_scene
		if not check(is_instance_valid(main) and main.get("stage") != null
				and main.stage.DEFINITION.level_id == id, id + ": el menú muestra su escena real"):
			break
		stage = main.stage
		hero = main.player
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		var run := stage.get_node("IcePeaksRuns") as IcePeaksRuns
		check(run != null and stage.checkpoint_positions().size() == 2 and stage.authored_rest_positions().size() == 3
			and stage.level_keys.size() == 3 and run.snow_bays.size() == 4 and stage.campaign_secret != null,
			id + ": cuatro nieves, dos faroles, tres llaves, tres claros y secreto intactos")
		if number == 1:
			await _crest(run)
			await _touch_crest(run)
		elif number == 2:
			await _shelter(run)
			await _touch_shelter(run)
			await _shelter_framing(run)
		else:
			await _relay(run)
		current_scene = null
		main.queue_free()
		paused = false
		await step(6)
	await CLEANUP.flush(self)
	print("RITMO DE HIELO: %d comprobaciones, %d fallos." % [checks, failures])
	quit(int(failures > 0))


func _crest(run: IcePeaksRuns) -> void:
	var crest := run.choice_crest
	if not check(crest != null and stage.moving_platforms.all(func(lift: ForestMovingPlatform):
			return not is_equal_approx(lift.definition.start_position.x, crest.REPLACES)),
			"4-1: la subida reemplaza el ascensor de ida, no se superpone a él"):
		return
	var historical := {
		"12550/551": Vector2(13410, 450), "15710/551": Vector2(16019, 457),
		"16346/401": Vector2(16149, 457), "16476/401": Vector2(16346, 401),
		"16660/551": Vector2(23590, 450)
	}
	var old_pieces := {}
	for item in stage.collectibles:
		var id: String = item.persistent_id.trim_prefix(stage.DEFINITION.level_id + "/leaf/")
		if historical.has(id) and item.position.is_equal_approx(historical[id]):
			old_pieces[id] = item
	check(old_pieces.size() == historical.size(),
		"4-1: la repisa da holgura al copo x13410/y450 sin redistribuir los otros cuatro IDs")
	var launch := [Vector2.ZERO]
	crest.launched.connect(func(impulse: Vector2): launch[0] = impulse)
	var key := stage.level_keys[1]
	var before := hero.health
	hero.respawn(crest.position - Vector2(158.0, 0.0), before)
	await step(8)
	var gained := await RHYTHM_INPUTS.climb_crest(self, run)
	check(gained and launch[0].x > 500.0 and absf(hero.position.y - crest.CREST.y) <= 6.0,
		"4-1: la pendiente y un salto normal llevan a la meseta sin ascensor (impulso %s)" % [launch[0]])
	check(not stage.exit_door.is_open and key.position.distance_to(Vector2(14045.0, 314.0)) < 1.0,
		"4-1: el impulso no abre la puerta ni desplaza la segunda llave")
	hero.respawn(crest.position + Vector2(22.0, 0.0), before)
	hero.controls.full_jump = true
	hero.controls.automatic_run = false
	await step(8)
	var stable_contacts := 0
	for i in crest.STONE.size():
		var rock: Rect2 = crest.STONE[i]
		var at := crest.to_global(Vector2(rock.get_center().x, rock.position.y))
		if await RHYTHM_INPUTS.guided_jump(self, at, rock.size.x * 0.41):
			stable_contacts += int(crest.rough_at(hero.global_position) and not run.sliding)
		else:
			break
	check(stable_contacts == 3, "4-1: las tres repisas mates ofrecen ascenso por saltos normales y agarre (%d/3)" % stable_contacts)
	if stable_contacts == 3:
		var landed := await RHYTHM_INPUTS.guided_jump(self, crest.CREST + Vector2(97.0, 0.0), 55.0)
		check(landed and await _cross_x(key.position.x + 25.0, 175)
			and stage.collected_keys.has(1) and not stage.exit_door.is_open and hero.health == before,
			"4-1: el itinerario de piedra alcanza la misma llave sin daño ni atajo")
	else:
		check(false, "4-1: el itinerario de piedra debía alcanzar la llave")
	var crest_item := old_pieces.get("12550/551") as ForestCollectible
	check(crest_item != null and crest_item.taken and stage.collection_progress.has_item(crest_item.persistent_id),
		"4-1: el recorrido recoge físicamente el copo original sin crear otro identificador")


func _shelter(run: IcePeaksRuns) -> void:
	var site := run.shelter_crossing
	if not check(site != null and site.state == site.State.HUNG and site._bridge.collision_layer == 0,
			"4-2: el puente bajo está plegado de verdad en el segundo barranco"):
		return
	var start := Vector2(site.LEFT - 112.0, 600.0)
	var life := hero.health
	hero.respawn(start, life)
	hero.controls.automatic_run = true
	hero.controls.full_jump = true
	await step(8)
	var jump := false
	hero.controls.set_virtual_axis(1.0)
	for i in 235:
		if not jump and hero.is_on_floor() and hero.position.x > site.LEFT + 248.0 and hero.position.x < site.LEFT + 293.0:
			hero.controls.request_tap_jump()
			jump = true
		if hero.position.x > site.LEFT + 854.0 and hero.is_on_floor():
			break
		await step(1)
	hero.controls.clear_virtual()
	check(jump and hero.position.x > site.LEFT + 854.0 and hero.health == life and site.state == site.State.HUNG,
		"4-2: un salto rápido cruza por arriba sin desplegar la pasarela")
	hero.respawn(start, life)
	hero.controls.automatic_run = false
	await step(8)
	hero.controls.set_virtual_axis(0.73)
	var waiting := false
	for i in 280:
		await step(1)
		if site.rough_at(hero.global_position) and hero.is_on_floor() and hero.position.x < site.LEFT + site.RESTS[0].end.x:
			waiting = true
			hero.controls.clear_virtual()
			break
		if hero.dead:
			break
	check(waiting and site.state < site.State.FALLING and hero.health == life and not run.snow_at(hero.position),
		"4-2: bajar sin saltar lleva a piedra cubierta, sin nieve artificial ni daño")
	if not waiting:
		hero.controls.clear_virtual()
		return
	await step(7)
	var cue := site.elapsed
	paused = true
	await step(18)
	check(site.state == site.State.LOOSENING and is_equal_approx(site.elapsed, cue) and site._bridge.collision_layer == 0,
		"4-2: la apertura se anuncia con la colisión desactivada y congela su aviso en pausa")
	paused = false
	await step(94)
	check(site.state == site.State.SEATED and site._bridge.collision_layer == 1
		and hero.is_on_floor() and hero.health == life and absf(hero.velocity.x) < 6.0,
		"4-2: la pasarela cuaja al esperar desde fuera de su recorrido y el nicho permite frenar")
	var bridge_contact := false
	hero.controls.set_virtual_axis(1.0)
	for i in 300:
		await step(1)
		bridge_contact = bridge_contact or rides_floor(site._bridge)
		if hero.position.x > site.LEFT + 854.0 and hero.is_on_floor():
			break
	hero.controls.clear_virtual()
	check(bridge_contact and hero.position.x > site.LEFT + 854.0 and hero.health == life,
		"4-2: la pieza posada sostiene a Diego y comunica por abajo con la misma orilla")
	stage.respawn_position = stage.checkpoint_positions()[0]
	stage.respawn_player()
	await step(5)
	check(site.state == site.State.HUNG and site._bridge.collision_layer == 0,
		"4-2: reintentar desde el farol anterior repone la pieza suspendida")


func _set_classic(mirror: bool) -> Vector2:
	main.settings.classic_touch = true
	main.settings.legacy_touch_zones = false
	main.settings.show_touch = true
	main.settings.left_handed = mirror
	main.settings.automatic_run = true
	main.settings.full_jump = false
	main._apply_settings()
	main.touch.refresh()
	return Vector2(873 if mirror else 365, 475)


func _touch_point(index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	root.push_input(event, true)


func _touch_move(index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	root.push_input(event, true)


func _touch_crest(run: IcePeaksRuns) -> void:
	var crest := run.choice_crest
	if crest == null:
		return
	var origin := _set_classic(false)
	var right := origin + Vector2(110.0, 0)
	var life := hero.health
	hero.respawn(crest.position - Vector2(164.0, 0), life)
	await step(8)
	var before := [false]
	crest.launched.connect(func(_value: Vector2): before[0] = true)
	_touch_point(7, origin, true)
	_touch_move(7, right)
	var jumped := false
	var reached := false
	for i in 200:
		var local := crest.to_local(hero.global_position)
		if not jumped and hero.is_on_floor() and local.x >= 229.0 and local.x <= 267.0:
			var jump: Vector2 = main.touch.control_rect(&"jump").get_center()
			_touch_point(8, jump, true)
			_touch_point(8, jump, false)
			jumped = true
		if jumped and hero.is_on_floor() and hero.position.x > crest.CREST.x and absf(hero.position.y - crest.CREST.y) <= 5.0:
			reached = true
			break
		await step(1)
	_touch_point(7, right, false)
	check(reached and bool(before[0]) and is_zero_approx(hero.controls.horizontal()) and not hero.controls.consume(&"grab_throw"),
		"4-1: un toque clásico en Salto con el otro pulgar activa el peralte, sin Acción ni necesidad de sostenerlo")


func _touch_shelter(run: IcePeaksRuns) -> void:
	var site := run.shelter_crossing
	if site == null:
		return
	var origin := _set_classic(true)
	var right := origin + Vector2(110.0, 0)
	var life := hero.health
	hero.respawn(site.global_position - Vector2(113.0, 0), life)
	await step(8)
	_touch_point(7, origin, true)
	_touch_move(7, right)
	var grounded := false
	for i in 225:
		await step(1)
		if hero.is_on_floor() and site.rough_at(hero.global_position) and hero.position.x < site.LEFT + site.RESTS[0].end.x:
			grounded = true
			break
	_touch_point(7, right, false)
	await step(91)
	check(grounded and hero.is_on_floor() and site.state == site.State.SEATED and hero.health == life
			and absf(hero.velocity.x) < 6.0 and is_zero_approx(hero.controls.horizontal())
			and not hero.controls.consume(&"grab_throw"),
		"4-2: a carrera automática y con manos invertidas, soltar el arrastre en el nicho frena sin disparar Acción")


func _shelter_framing(run: IcePeaksRuns) -> void:
	var site := run.shelter_crossing
	if site == null:
		return
	var before := root.size
	var previous_scale := root.content_scale_size
	var previous_reduced: bool = main.settings.menu_reduced_motion
	var previous_mirror: bool = main.settings.left_handed
	var y := site.position.y + site.RESTS[0].position.y
	var pocket := Vector2(site.LEFT + 395.0, y)
	var landing := Vector2(site.LEFT + 635.0, y)
	var point := Vector2(site.LEFT + 255.0, 600.0)
	var from := Vector2(site.LEFT - 239.0, 600.0)
	var gone := Vector2(site.LEFT + 740.0, 600.0)
	check(run.camera_preview_x(from, 960.0) < 1.0 and run.camera_preview_x(point, 960.0) >= 92.0
		and is_inf(run.camera_preview_x(gone, 960.0)) and is_inf(run.camera_preview_x(point, 1280.0)),
		"4-2: el vistazo entra/sale gradualmente y queda desactivado sin lienzo compacto")
	stage.respawn_position = stage.checkpoint_positions()[0]
	stage.respawn_player()
	await step(5)
	for layout in [0, 1, 2, 3]:
		var logical: Vector2i = [Vector2i(1280, 720), Vector2i(960, 540), Vector2i(960, 540), Vector2i(640, 360)][layout]
		root.size = logical
		root.content_scale_size = logical
		main.settings.menu_reduced_motion = layout >= 2
		_set_classic(layout >= 2)
		hero.respawn(point)
		await step(33)
		var a := root.get_canvas_transform() * pocket
		var b := root.get_canvas_transform() * landing
		var pos: Vector2 = root.get_camera_2d().position
		var expected := hero.position.y - 240.0
		if layout == 3:
			var diego_screen := root.get_canvas_transform() * (hero.global_position - Vector2(0, 42.0))
			check(_visible_around_hud(a) and _visible_around_hud(diego_screen)
				and absf(pos.x - hero.position.x) <= 64.01 and is_equal_approx(root.get_camera_2d().zoom.x, 1.0),
				"4-2: a 640 × 360 lógico se prioriza el apoyo inicial y Diego no se mete en los botones (Diego %v; apoyo %v)" %
					[diego_screen.round(), a.round()])
			continue
		check(_visible_around_hud(a) and _visible_around_hud(b) and is_equal_approx(root.get_camera_2d().zoom.x, 1.0)
			and (absf(pos.y - expected) < 1.0 if layout == 0 else pos.y > expected + 47.0),
			"4-2: antes de bajar se ven nicho y salida fuera de HUD en %v (nicho %v; salida %v; reducido %s)" %
				[logical, a.round(), b.round(), str(main.settings.menu_reduced_motion)])
		if layout != 1:
			continue
		var saw_descent := false
		var cover_in_view := false
		hero.controls.set_virtual_axis(1.0)
		for j in 122:
			await step(1)
			if not hero.is_on_floor() and hero.position.y > 635.0 and hero.position.y < y - 11.0:
				saw_descent = true
				cover_in_view = _visible_around_hud(root.get_canvas_transform() * pocket) and 					_visible_around_hud(root.get_canvas_transform() * landing)
				break
		hero.controls.clear_virtual()
		check(saw_descent and cover_in_view, "4-2: en una bajada real al nicho compacto se siguen viendo el apoyo y la salida")
	root.size = before
	root.content_scale_size = previous_scale
	main.settings.menu_reduced_motion = previous_reduced
	main.settings.left_handed = previous_mirror
	main._apply_settings()


func _visible_around_hud(view_at: Vector2) -> bool:
	return root.get_visible_rect().grow(-8.0).has_point(view_at) and 		not main.touch.control_rect(&"action").grow(7.0).has_point(view_at) and 		not main.touch.control_rect(&"jump").grow(7.0).has_point(view_at)


func _relay(run: IcePeaksRuns) -> void:
	var edge := run.cornices[1]
	if not check(edge.relay and run.cornices[0].shuttle != null and not run.cornices[0].relay,
			"4-3: la segunda arista es relevo; la primera conserva cesta y muelle"):
		return
	var life := hero.health
	var entry := edge.relay_access[0]
	var a := edge._slab_rects[1]
	var b := edge._slab_rects[3]
	var middle_gap := edge._slab_rects[3].position.x - edge._slab_rects[2].end.x
	check(middle_gap >= 68.0 and absf(a.position.y - b.position.y) >= 30.0,
		"4-3: la muesca y las dos cotas pertenecen a los apoyos físicos")
	hero.respawn(edge.to_global(Vector2(entry.position.x - 19.0, 0.0)), life)
	hero.controls.automatic_run = false
	hero.controls.full_jump = true
	await step(19)
	check(hero.is_on_floor() and await RHYTHM_INPUTS.approach_high_relay(self, run),
		"4-3: el primer peldaño firme es alcanzable desde la ladera sin reposicionar al subir")
	hero.controls.automatic_run = false
	var west := edge.to_global(Vector2(a.get_center().x, a.position.y))
	var east := edge.to_global(Vector2(b.get_center().x, b.position.y))
	var first := await RHYTHM_INPUTS.guided_jump(self, west, 33.0)
	await step(4)
	check(first and edge.slab_warning(0) > 0.0 and is_zero_approx(edge.slab_warning(3)),
		"4-3: cargar la primera cornisa no gasta el tiempo de la segunda")
	if first:
		var second := await RHYTHM_INPUTS.guided_jump(self, east, 36.0)
		await step(5)
		check(second and edge.slab_warning(3) > 0.0 and hero.health == life,
			"4-3: un segundo salto humano salva la muesca y activa por contacto la otra cornisa")
	else:
		check(false, "4-3: se esperaba alcanzar físicamente la otra cornisa")
	stage.respawn_position = stage.checkpoint_positions()[0]
	stage.respawn_player()
	await step(5)
	check(edge.state == edge.State.FIRM and edge._relay_start[0] < 0 and edge._relay_start[1] < 0
		and edge.slabs.all(func(slab: AnimatableBody2D): return slab.collision_layer == 1 and slab.position.is_zero_approx()),
		"4-3: ambos relojes y las seis colisiones se reconstruyen en el farol")
	var near := edge._slab_rects[1]
	hero.respawn(edge.to_global(Vector2(near.get_center().x, near.position.y - 2.0)), life)
	await step(156)
	check(hero.is_on_floor() and hero.position.y > edge.position.y + 75.0 and edge.supports(hero.global_position)
		and hero.health == life, "4-3: un fallo en la cornisa cae al rescate sin castigo")


func _cross_x(x: float, limit: int) -> bool:
	hero.controls.set_virtual_axis(1.0)
	for i in limit:
		await step(1)
		if hero.position.x >= x or hero.dead:
			break
	hero.controls.clear_virtual()
	return hero.position.x >= x and not hero.dead
