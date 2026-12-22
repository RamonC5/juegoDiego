extends "res://tools/tests/test_ruins_optical_stress.gd"
## Comprobación focal de tolerancia: contactos reales desplazados del centro,
## gestos cortos y soltados antes de completar. No escribe estado óptico.
## 3-2 conserva fauna/máscaras activas. 3-3 aísla combate solo para medir
## deliberadamente saltos fallidos y anchuras de apoyo, sin invulnerabilidad.


func _run() -> void:
	root.size = Vector2i(1200, 540)
	root.content_scale_size = root.size
	_profile = "user://ruinas-imperfect-touch-" + str(OS.get_process_id())
	for phase in [2,3]:
		await _open(phase)
		if phase == 2:
			await _imperfect_sand()
		else:
			await _imperfect_weight()
		await _close()
	for n in [2,3]:
		for suffix in ["", ".tmp", ".bak"]:
			DirAccess.remove_absolute(_profile + "-%d.collection" % n + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("RUINAS · TOLERANCIA TÁCTIL: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func step(count: int) -> void:
	for i in count:
		await physics_frame


func _open(phase: int) -> void:
	var id := "world_03_level_%02d" % phase
	var path := ForestAdventureCatalog.scene_for(id, LevelProgress.new(_profile + ".progress"))
	main = (load(path) as PackedScene).instantiate()
	main.collection_progress = CollectionProgress.new(_profile + "-%d.collection" % phase)
	root.add_child(main)
	current_scene = main
	stage = main.stage
	hero = stage.player
	_mirror = phase == 2
	_keyboard = false
	main.settings.classic_touch = true
	main.settings.legacy_touch_zones = false
	main.settings.left_handed = _mirror
	main.settings.show_touch = true
	main.settings.automatic_run = true
	main.settings.full_jump = false
	main.settings.gesture_scale = 1.0
	main._apply_settings()
	main.touch.refresh()
	_touch_origin = Vector2(882.0 if _mirror else 282.0, 325.0)
	if phase == 3:
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
	await step(6)
	check(hero.invulnerability == 0.0 and hero.health == 3 and not hero.controls.full_jump,
		id + ": ajustes predeterminados de salto variable, sin escudo artificial")


func _drag_once(offset: Vector2, secs: float) -> void:
	main.touch.release_all()
	var start := _touch_origin
	_last_touch = start
	_touch(MOVE_TOUCH, start, true)
	_drag(start + offset)
	await _wait(secs)
	_touch(MOVE_TOUCH, start + offset, false)
	await _wait(0.10)


func _walk_small(goal: float, tolerance := 12.0, secs := 8.0) -> bool:
	# Bucle por impulsos voluntariamente gruesos: en cada contacto el
	# jugador arrastra solo 24px, no usa realimentación continua a subpíxel.
	var start_time := stage.seconds
	for attempt in 30:
		var distance := goal - hero.position.x
		if absf(distance) <= tolerance:
			return not hero.dead
		if hero.dead or stage.seconds - start_time > secs:
			break
		await _drag_once(Vector2(signf(distance) * 24.0, 3.0),
			clampf(absf(distance) / 160.0, 0.09, 0.70))
	return absf(hero.position.x - goal) <= tolerance and not hero.dead


func _jump_off_center(offset: Vector2, hold: float) -> float:
	var p: Vector2 = main.touch.control_rect(&"jump").get_center() + offset
	var floor := hero.position.y
	var min_y := floor
	_touch(JUMP_TOUCH, p, true)
	var start_time := stage.seconds
	while stage.seconds - start_time < hold:
		await step(1)
		min_y = minf(min_y, hero.position.y)
	_touch(JUMP_TOUCH, p, false)
	for tick in 150:
		await step(1)
		min_y = minf(min_y, hero.position.y)
		if hero.is_on_floor():
			break
	return floor - min_y


func _turn_short(hold: float) -> void:
	await _drag_once(Vector2(9.0, 25.0), hold)


func _imperfect_sand() -> void:
	var room := stage.get_meta(&"ruins_sand_decision") as Node2D
	var actor := stage.enemies[int(stage.get_meta(&"ruins_scarab_index"))] as BiomeEnemy
	var pts: Array = room.call("control_points")
	var niche: Vector2 = room.to_global(pts[0])
	var start := room.position.x - 250.0
	hero.respawn(Vector2(start, 600),3)
	await step(8)
	for i in 200:
		await step(1)
		if actor.action == BiomeEnemy.Action.TELL:
			break
	if not check(actor.action == BiomeEnemy.Action.TELL and hero.health == 3 and hero.collision_mask == 5,
		"3-2: aviso con toda fauna activa y contacto normal"):
		return
	# Arrastre corto de 24 px, con 3 px de deriva. No se toca estado del
	# escarabajo ni se activa invulnerabilidad para esquivarlo.
	var before := hero.position.x
	await _drag_once(Vector2(24, 3), 0.90)
	print("TOLERANCIA avance corto: %.1f px en 0.90s, vida %d" % [hero.position.x-before,hero.health])
	check(hero.position.x > before + 85.0 and hero.health == 3,
		"3-2: arrastre corto basta para avanzar hacia el refugio tras aviso")
	if not check(await _walk_small(niche.x - 22.0, 11.0) and hero.health == 3,
		"3-2: alcanza base del nicho por arrastres cortos, pie descentrado"):
		return
	var short_peak := await _jump_off_center(Vector2(-22,18), 0.035)
	print("TOLERANCIA primer tap de salto: pico %.1f, pie %.1f, vida %d" % [short_peak,hero.position.y,hero.health])
	check(hero.is_on_floor() and hero.health == 3, "3-2: tap corto termina en apoyo seguro")
	if absf(hero.position.y - niche.y) > 5.0:
		var long_peak := await _jump_off_center(Vector2(22,-18), 0.36)
		print("TOLERANCIA salto sostenido: pico %.1f, pie %.1f, vida %d" % [long_peak,hero.position.y,hero.health])
	if not check(hero.is_on_floor() and absf(hero.position.y - niche.y) < 5.5 and hero.health == 3,
		"3-2: pulsación descentrada alcanza el nicho real"):
		return
	var offset := hero.position.x - niche.x
	print("TOLERANCIA nicho, centro físico: %.1fpx" % offset)
	if not check(absf(offset) >= 12.0 and absf(offset) <= 33.0,
		"3-2: pie no centrado sobre el mando"):
		return
	var original := int(room.get("selected_route"))
	await _turn_short(0.13)
	check(int(room.get("selected_route")) == original,
		"3-2: soltar demasiado pronto no gira el reflector ni deja pulso pendiente")
	# Observar la arena asentada y elegir deliberadamente el reflector
	# cubierto. El niño no necesita discriminar un intervalo subsegundo.
	# Esperar a ver el derrame que cubre el reflector izquierdo y después
	# su final físico. Así no se elige al límite de una caída siguiente.
	if not check(await _until(func(): return bool(room.get("falling")) and int(room.get("next_spill")) == 0, 14.0)
			and await _until(func(): return not bool(room.get("falling")) and bool(room.call("is_blocked",0)) and not bool(room.call("is_blocked",1)), 4.0),
			"3-2: observa que la arena deja de caer, desde el nicho seguro"):
		return
	await _turn_short(0.38)
	var selected := int(room.get("selected_route"))
	if not check(selected != original, "3-2: gesto abajo 25px con deriva 9px y hold .38 gira desde pie descentrado"):
		return
	await _wait(0.50)
	print("TOLERANCIA elección errónea: seleccion=", selected, ", arena=", room.get("sand_cover"), ", receptor=", room.get("receiver_lit"), ", puerta=", room.get("passage"))
	check(selected == 0 and not bool(room.get("receiver_lit")) and int(room.get("passage")) == 0,
		"3-2: la elección deliberadamente equivocada no abre")
	await _turn_short(0.38)
	check(int(room.get("selected_route")) == 1, "3-2: otro gesto corto rectifica hacia el reflector alternativo")
	# Si el siguiente derrame acaba de empezar, el receptor se recupera
	# al despejarse el reflector. No exigir acertar una ventana estrecha.
	var retry_start := stage.seconds
	var opened := await _until(func(): return int(room.get("passage")) == 1 and (room.get("_upper") as CollisionShape2D).disabled, 13.0)
	print("TOLERANCIA arena: rectificación a apertura %.2fs, seleccionado %d, cobertura %s" %
		[stage.seconds-retry_start, int(room.get("selected_route")), str(room.get("sand_cover"))])
	check(opened and hero.is_on_floor() and hero.health == 3,
		"3-2: error/cambio de reflector admite rectificación sin abandonar apoyo ni perder vida")
	print("TOLERANCIA 3-2 transcurrido %.2fs, vida %d" % [stage.seconds,hero.health])


func _settle_near_control(room: Node2D, control: int, offset: float) -> bool:
	var pts: Array = room.call("control_points")
	var at: Vector2 = room.to_global(pts[control])
	var ok := await _walk_small(at.x + offset, 9.0, 12.0)
	print("TOLERANCIA pedal %d error %.1fpx" % [control,hero.position.x-at.x])
	return ok and hero.is_on_floor() and absf(hero.position.y-at.y)<5.5 and absf(hero.position.x-at.x)<=33.0


func _imperfect_weight() -> void:
	var room := stage.get_meta(&"ruins_weight_ascent") as Node2D
	var pts: Array = room.call("control_points")
	hero.respawn(room.position + Vector2(70,600),3)
	await step(8)
	var offset := -22.0
	if not check(await _settle_near_control(room,0,offset), "3-3: pedal 0 se alcanza con pie descentrado"):
		return
	var original := int(room.call("orientation",0))
	await _turn_short(0.12)
	check(int(room.call("orientation",0)) == original, "3-3: soltar antes de 0.26 no gira")
	await _turn_short(0.40)
	if not check(int(room.call("orientation",0)) == int(room.call("required_orientation",0)),
		"3-3: gesto corto suficiente al pedal 0"):
		return
	if not check(await _settle_near_control(room,1,24.0), "3-3: pedal 1 se alcanza sin centrado exacto"):
		return
	await _turn_short(0.40)
	check(int(room.call("orientation",1)) != int(room.call("required_orientation",1)), "3-3: primera elección superior errónea aún no fija")
	await _turn_short(0.40)
	if not check(int(room.call("orientation",1)) == int(room.call("required_orientation",1)), "3-3: rectifica con segundo contacto"):
		return
	if not check(await _settle_near_control(room,2,-24.0), "3-3: peso con pie descentrado"):
		return
	var weight_pos := hero.position.x
	var at := _touch_origin
	_last_touch = at
	_touch(MOVE_TOUCH, at, true)
	_drag(at + Vector2(9,25))
	await _wait(0.78)
	var partial := float(room.get("lift_fraction"))
	_touch(MOVE_TOUCH, at + Vector2(9,25), false)
	await _wait(0.90)
	check(partial > 0.25 and partial < 0.80 and float(room.get("lift_fraction")) < 0.02 and not bool(room.get("locked")),
		"3-3: peso suelto pronto baja la lente y permite repetir")
	print("TOLERANCIA peso: parcial %.2f tras .78s; liberado %.2f" % [partial,float(room.get("lift_fraction"))])
	_last_touch = at
	_touch(MOVE_TOUCH, at, true)
	_drag(at + Vector2(-9,25))
	var locked := await _until(func(): return bool(room.get("locked")),3.20)
	_touch(MOVE_TOUCH, at + Vector2(-9,25), false)
	await _wait(0.60)
	if not check(locked and int(room.get("passage")) == 1 and (room.get("_upper") as CollisionShape2D).disabled 		and absf(hero.position.x-weight_pos) < 2.0 and hero.health == 3,
		"3-3: presión completa igualmente descentrada enclava ambos haces"):
		return
	# Salto espacial equivocado: el pie se encuentra a la izquierda de
	# la primera losa física, no debajo. Un toque descentrado y sin
	# arrastre no la alcanza: hay suelo seguro y puede volver a intentar.
	var first := room.to_global(Vector2(170,548))
	if not check(await _walk_small(first.x - 95.0,12.0), "3-3: se acerca a los apoyos con arrastres cortos"):
		return
	var short_peak := await _jump_off_center(Vector2(22,18),0.035)
	print("TOLERANCIA 3-3 salto espacial errado pico %.1f pie %.1f" % [short_peak,hero.position.y])
	if not check(hero.health == 3 and hero.is_on_floor() and absf(hero.position.y-600.0)<6.0,
		"3-3: salto sin desplazar a la izquierda de la losa falla y vuelve al suelo sin daño"):
		return
	if not check(await _walk_small(first.x + 22.0,11.0), "3-3: corrige posición con arrastres cortos"):
		return
	await _jump_off_center(Vector2(-22,-18),0.36)
	if not check(hero.is_on_floor() and absf(hero.position.y-first.y)<6.0, "3-3: salto sostenido corrige y alcanza primera losa"):
		return
	# Hacia la losa elevada se usa doble salto normal por dos pulsaciones,
	# con toques descentrados y tolerancia de aterrizaje ±40px.
	var lift := room.get("_lift") as AnimatableBody2D
	if not check(await _jump_real(lift.global_position,true) and rides_floor(lift), "3-3: ascenso desde el apoyo alcanzado llega a la lente física"):
		return
	check(await _walk_small(room.position.x+615.0,20.0) and hero.is_on_floor() and hero.health == 3 and stage.collected_keys.has(2),
		"3-3: salida y última llave accesibles tras corregir, nunca cerradas al soltar")
	print("TOLERANCIA 3-3 transcurrido %.2fs, vida %d" % [stage.seconds,hero.health])


func _jump(value: bool) -> void:
	# Reutiliza el driver para doble salto, desplazando toque ±18px
	# en ambos contactos. No fuerza el botón ni el estado de salto.
	_touch(JUMP_TOUCH, main.touch.control_rect(&"jump").get_center() + Vector2(18,-18), value)
