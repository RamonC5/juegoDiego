extends "res://tools/tests/test_swamp_dynamic_physics.gd"
## Errores de entrada deliberados. Mantiene colisiones y aísla fauna
## ajena a la geometría. Solo se prepara el punto de partida de los casos
## independientes o contacto con primera llave/farol; la recuperación
## se hace con los mandos y el menú reales, sin invulnerabilidad.

func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	await _open(1)
	await _fall_and_retry()
	await _close()
	await _open(2)
	await _late_vade()
	await _close()
	await _open(3)
	await _reverse_under_roof()
	await _close()
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("ESTRÉS DE ENTRADA HUMANA: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _key(k: Key, value: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = k
	event.keycode = k
	event.pressed = value
	Input.parse_input_event(event)

func _pause_seconds(seconds: float) -> void:
	var start := stage.seconds
	while stage.seconds - start < seconds and not hero.dead:
		await step(1)

func _fall_and_retry() -> void:
	var key_dock := stage.get_meta(&"swamp_key_dock") as RootSwamp
	# Contacto físico de preparación con primera llave y primer farol.
	hero.respawn(stage.DEFINITION.key_positions[0] + Vector2(0, 30))
	await step(6)
	if not check(stage.collected_keys.has(0), "6-1: la llave anterior se recoge por contacto real"):
		return
	var checkpoint := stage.checkpoint_positions()[0]
	hero.respawn(checkpoint)
	await step(6)
	if not check(stage.active_checkpoint_index == 0 and stage.respawn_position == checkpoint + Vector2(55, 0), "6-1: farol anterior activo por contacto, no marcador inyectado"):
		return
	hero.respawn(key_dock.near_bank + Vector2(-30, -15))
	await step(6)
	if not check(await _board_real(key_dock.raft), "6-1: embarque físico antes de salto prematuro"):
		return
	if not check(await _until(func(): return key_dock.travel > 0.30 and key_dock.raft.carries(hero), 5.0, func(): _trim_real(key_dock.raft, 66.0)),
		"6-1: gana la parte inicial del cruce"):
		return
	# Un niño cambia de idea y salta de vuelta demasiado pronto. La
	# intervención apunta solo a la orilla, no se escribe pose o plataforma.
	var left := key_dock.near_bank + Vector2(-40, -15)
	var health := hero.health
	var started := stage.seconds
	var reached_bank := await _jump_real(left, true)
	await step(12)
	if not check((reached_bank or rides_floor(key_dock.rescue_roots[0])) and hero.health == health,
		"6-1: salto prematuro con doble impulso alcanza orilla O raíz real de socorro sin daño"):
		return
	if not reached_bank and not check(await _jump_real(left, true), "6-1: desde raíz inferior un salto real permite volver a la orilla"):
		return
	check(await _until(func(): return key_dock.travel < 0.002 and absf(key_dock.speed) < 3.0, 8.0),
		"6-1: al abandonar en marcha, esperar en la orilla trae el tronco de verdad")
	if not check(await _board_real(key_dock.raft) and await _until(func(): return key_dock.travel >= 1.0 and key_dock.raft.carries(hero), 7.5, func(): _trim_real(key_dock.raft, 80.0)),
		"6-1: tras perder su primer viaje, vuelve a atracar a la derecha"):
		return
	var landing := key_dock.position + Vector2(key_dock.landing_root_rect.position.x + 28.0, key_dock.landing_root_rect.position.y)
	if not check(await _jump_real(landing) and rides_floor(key_dock.landing_root), "6-1: la raíz de la llave sigue siendo alcanzable tras recuperar la balsa"):
		return
	if not check(await _real_key2(), "6-1: recoge la segunda llave después de reembarcar, sin posición inyectada"):
		return
	print("Recuperación y llave 6-1: %.2fs, salud %d→%d, invulnerabilidad %.2f" % [stage.seconds-started, health, hero.health, hero.invulnerability])
	var preserved: Array[String] = []
	for item in stage.collectibles:
		if item.taken and main.collection_progress.has_item(item.persistent_id):
			preserved.append(str(item.persistent_id))
	if not check(not preserved.is_empty() and hero.invulnerability == 0.0, "6-1: recoge premios por contacto sin protección artificial"):
		return
	# Un segundo caso aislado: caída provocada desde la otra travesía real.
	# No recolocar al morir ni reconstruir llaves/guardados artificialmente.
	var long: RootSwamp
	for child in stage.get_children():
		if child is RootSwamp and str(child.name).contains("_long_"):
			long = child
			break
	hero.respawn(long.near_bank + Vector2(-30, -15))
	await step(6)
	if not check(await _board_real(long.raft) and await _until(func(): return long.travel > 0.47 and long.raft.carries(hero), 9.0, func(): _trim_real(long.raft, 85.0)),
		"6-1: llega al centro del canal profundo sobre la balsa real"):
		return
	hero.controls.clear_virtual()
	# Solo se mantiene una tecla, sin el servo de posición de las demás
	# pruebas; al alejarse del soporte se suelta en el aire.
	_key(KEY_D, true)
	var left_deck := await _until(func(): return not long.raft.carries(hero) and not hero.is_on_floor(), 3.0)
	_key(KEY_D, false)
	check(left_deck, "6-1: caminar hasta salir de la cubierta produce una caída física")
	await _until(func(): return hero.dead, 3.0)
	await step(80)
	if not check(hero.dead and main._menu.visible and paused and main._resume_button.text == "Volver al farol", "6-1: caída real presenta el menú normal de reintento"):
		paused = false
		return
	var control: Vector2 = main._resume_button.get_global_rect().get_center()
	tap(21, control)
	await step(10)
	check(not hero.dead and not paused and not main._menu.visible and hero.position.distance_to(checkpoint + Vector2(55, 0)) < 5.0,
		"6-1: pulsar Volver al farol recupera control en el guardado real")
	check(stage.collected_keys == [0, 1] and stage.level_keys[0].taken and stage.level_keys[1].taken and not stage.level_keys[2].taken and not stage.exit_door.is_open,
		"6-1: una caída no borra las dos llaves ni marca la tercera llave o puerta")
	check(key_dock.travel == 0.0 and long.travel == 0.0 and hero.health > 0,
		"6-1: las dos balsas de la sección no consolidada reaparecen accesibles")
	var reloaded := CollectionProgress.new(main.collection_progress.path)
	check(preserved.all(func(id: String): return reloaded.has_item(id)), "6-1: los %d premios recogidos conservan sus IDs y existen al recargar el perfil" % preserved.size())

func _walk_x(x: float) -> bool:
	var reached := await _until(func(): return absf(hero.position.x - x) < 8 and absf(hero.velocity.x) < 35.0, 4.0,
		func(): hero.controls.set_virtual_axis(clampf((x-hero.position.x-hero.velocity.x*0.08)/35.0, -0.88, 0.88)))
	hero.controls.clear_virtual()
	return reached

func _real_key2() -> bool:
	var at: Vector2 = stage.level_keys[1].position
	var top := Rect2()
	for deck: Rect2 in stage.DEFINITION.raised_platforms:
		if absf(deck.position.y - at.y - 49.0) < 2.0 and deck.has_point(at + Vector2(0, 50.0)):
			top = deck
			break
	if not top.has_area():
		return false
	var first_x := top.position.x - 639.0
	var middle_x := top.position.x - 325.0
	if not await _jump_real(Vector2(first_x + 75.0, 508.0)):
		return false
	if not await _walk_x(first_x + 247.0) or not await _jump_real(Vector2(middle_x + 65.0, 418.0)):
		return false
	if not await _walk_x(middle_x + 255.0) or not await _jump_real(Vector2(top.position.x + 100.0, top.position.y)):
		return false
	if not await _walk_x(at.x):
		return false
	await step(6)
	return stage.collected_keys.has(1)

func _late_vade() -> void:
	var tide := stage.get_node_or_null("MuelleBajamar") as TIDE
	stage.respawn_position = tide.position + Vector2(-40, 0)
	stage.respawn_player()
	await step(7)
	var health := hero.health
	# Dejar pasar la bajada entera y entrar solo al aviso final. Sin saltar,
	# solo una tecla direccional a través de la raíz expuesta.
	if not check(await _until(func(): return tide.low_tide and tide.tide_warning, 30.0),
		"6-2: espera hasta el ÚLTIMO aviso de bajamar sin accionar la orilla"):
		return
	var start := stage.seconds
	var occupied := false
	var held := false
	_key(KEY_D, true)
	while stage.seconds - start < 4.5 and not hero.dead and hero.position.x < tide.position.x + tide.width - 45:
		await step(1)
		occupied = occupied or rides_floor(tide._mud_bodies[0])
		held = held or tide.rise_held
	_key(KEY_D, false)
	await step(4)
	print("Vadeo tardío t=%.2f water=%.1f x=%.1f y=%.1f held=%s occupied=%s" % [stage.seconds-start, tide.water_level, hero.position.x - tide.position.x, hero.position.y, held, occupied])
	check(occupied and held and hero.health == health and not hero.dead, "6-2: entrar tarde permite terminar de vadear sin suelo retirado ni daño")
	if hero.dead:
		return
	var bank := tide.position + Vector2(tide.width + 46, 0)
	check(await _jump_real(bank, true), "6-2: salida de bajamar tardía sigue siendo un salto real")
	check(await _until(func(): return tide.travel > 0.998 and tide.water_level < 69.0 and absf(tide.speed) < 4.0, 20.0),
		"6-2: la crecida y llamada recuperan la balsa en la orilla real de salida")
	check(await _board_real(tide.raft) and hero.health == health,
		"6-2: puede embarcar de nuevo después de perder una ventana completa")

func _reverse_under_roof() -> void:
	var crossing := stage.get_meta(&"swamp_diverging_channel") as RootSwamp
	stage.respawn_position = crossing.near_bank + Vector2(-32, -15)
	stage.respawn_player()
	await step(6)
	if not check(await _board_real(crossing.raft) and await _gate_by_center(crossing, true), "6-3: abre raudal por presión real"):
		return
	if not check(await _until(func(): return crossing.travel > 0.44 and crossing.raft.carries(hero), 8.5, func(): _trim_real(crossing.raft, 55.0)) and await _center(crossing.raft, 3.0),
		"6-3: frena hacia el centro bajo rama, cápsula forzada"):
		return
	hero.controls.clear_virtual()
	var before := crossing.diverted
	var health := hero.health
	await _pause_seconds(1.35)
	check(hero.crouching and not hero.can_stand() and crossing.diverted == before and not crossing.gate_pending,
		"6-3: quedarse quieto tras soltar ABAJO no acciona compuerta solo por postura")
	# En vez de continuar, el pasajero cambia de idea bajo la rama. Primero
	# pulsa salto sin éxito (techo físico), luego marcha hacia atrás.
	_key(KEY_SPACE, true)
	await step(5)
	_key(KEY_SPACE, false)
	check(hero.is_on_floor() and crossing.raft.carries(hero) and hero.health == health,
		"6-3: tentativa de salto bajo techo no atraviesa la raíz ni desengancha")
	# Orden explícita bajo techo y vuelta a la misma orilla, en vez de
	# la salida habitual a la derecha. Sigue pendiente hasta salir por la izquierda.
	hero.controls.set_virtual_action(&"crouch", true)
	if not check(await _until(func(): return not crossing.diverted and crossing.gate_pending, 2.5, func(): _trim_real(crossing.raft, 0.0)),
		"6-3: reordena la compuerta intencionalmente con el contrapeso central"):
		return
	var cleared := false
	for i in 900:
		_trim_real(crossing.raft, -80.0)
		await step(1)
		if not crossing.active_diverted and not crossing._inside_branch_envelope():
			cleared = true
		if crossing.travel == 0.0 or hero.dead:
			break
	hero.controls.clear_virtual()
	check(cleared and not crossing.gate_pending and crossing.travel == 0.0 and crossing.raft.carries(hero) and hero.health == health,
		"6-3: al invertir bajo techo, orden diferida aplica al salir por izquierda sin atrapamiento")
	check(await _jump_real(crossing.near_bank + Vector2(-42, -15)),
		"6-3: puede desembarcar por la misma orilla después de maniobra fallida")
