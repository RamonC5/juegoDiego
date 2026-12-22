extends "res://tools/tests/test_swamp_navigation.gd"
## Contrato físico de la marea y la compuerta del Pantano. Las reapariciones
## solo preparan un caso independiente; ni la balsa ni Diego se recolocan
## mientras gobiernan, esperan o cambian de canal. Aísla el combate.

var scratch := "user://pantano-dinamica-%d" % OS.get_process_id()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	await _open(2)
	await _live_tide()
	await _close()
	await _open(3)
	await _loaded_gate()
	await _close()
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("MAREA Y RAUDAL: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _open(number: int) -> void:
	main = (load("res://game/boot/campaign/world_06/level_%02d.tscn" % number) as PackedScene).instantiate()
	main.collection_progress = CollectionProgress.new(scratch + str(number))
	root.add_child(main)
	current_scene = main
	stage = main.stage
	hero = main.player
	main.settings.classic_touch = true
	main.settings.legacy_touch_zones = true
	main.settings.left_handed = false
	main.settings.show_touch = true
	main.touch.refresh()
	hero.controls.automatic_run = true
	hero.controls.full_jump = true
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	await step(8)


func _close() -> void:
	hero.controls.clear_virtual()
	main.process_mode = Node.PROCESS_MODE_DISABLED
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	current_scene = null
	main.queue_free()
	await step(5)


func _trim_real(raft: ForestMovingPlatform, relative: float) -> void:
	var error := raft.global_position.x + relative - hero.global_position.x - hero.velocity.x * 0.08
	hero.controls.set_virtual_axis(clampf(error / 36.0, -0.84, 0.84) if absf(error) > 3.2 else 0.0)


func _until(predicate: Callable, seconds: float, guide: Callable = Callable()) -> bool:
	var start := stage.seconds
	for n in 1800:
		if predicate.call():
			return true
		if hero.dead or stage.seconds - start > seconds:
			break
		if guide.is_valid():
			guide.call()
		await step(1)
	return predicate.call()


func _board_real(raft: ForestMovingPlatform) -> bool:
	hero.controls.clear_virtual()
	hero.controls.request_tap_jump()
	var boarded := await _until(func(): return raft.carries(hero), 2.0, func(): _trim_real(raft, 0.0))
	hero.controls.set_virtual_axis(0.0)
	return boarded


func _center(raft: ForestMovingPlatform, seconds: float = 2.0) -> bool:
	var settled := await _until(func(): return raft.carries(hero) and absf(raft.global_position.x - hero.global_position.x) < 14.0 and absf(hero.velocity.x) < 22.0,
		seconds, func(): _trim_real(raft, 0.0))
	hero.controls.set_virtual_axis(0.0)
	return settled


func _jump_real(land: Vector2, double_jump: bool = false) -> bool:
	hero.controls.clear_virtual()
	hero.controls.request_tap_jump()
	var now := stage.seconds
	var second_sent := false
	for n in 180:
		var elapsed := stage.seconds - now
		var error := land.x - hero.position.x - hero.velocity.x * 0.08
		hero.controls.set_virtual_axis(clampf(error / 40.0, -0.92, 0.92) if absf(error) > 5.0 else 0.0)
		if double_jump and not second_sent and elapsed > 0.32 and not hero.is_on_floor():
			second_sent = true
			hero.controls.request_tap_jump()
		await step(1)
		if hero.is_on_floor() and absf(hero.position.y - land.y) < 5.0 and absf(hero.position.x - land.x) < 31.0:
			hero.controls.clear_virtual()
			return true
		if hero.dead or elapsed > 2.8:
			break
	hero.controls.clear_virtual()
	return false


func _wait_dock(tide: TIDE, at: float) -> bool:
	# Una llamada con peso en tierra firme, sin escribir travel ni mover
	# la balsa por el test. Si está encallada puede esperar la pleamar.
	var start: Vector2 = tide.raft.global_position
	var passed := await _until(func(): return absf(tide.travel - at) < 0.001 and absf(tide.speed) < 5.0 and tide.water_level < 69.0, 20.0)
	return passed and tide.raft.global_position.distance_to(start) > 40.0 and not tide.raft.carries(hero)


func _live_tide() -> void:
	var tide := stage.get_node_or_null("MuelleBajamar") as TIDE
	if not check(is_instance_valid(tide) and is_instance_valid(tide.raft) and tide.raft.support.one_way_collision,
		"6-2: muelle real con balsa sólida propia y raíces emergentes"):
		return
	var health := hero.health
	stage.respawn_position = tide.position + Vector2(-32.0, 0.0)
	stage.respawn_player()
	await step(8)
	check(not tide.low_tide and tide.water_level == TIDE.WATER_HIGH and not tide.can_ambush,
		"6-2: comienza en pleamar y el barro no activa fauna")
	if not check(await _board_real(tide.raft), "6-2: salto normal a la cubierta de marea, sin pisar por proximidad"):
		return
	if not check(await _until(func(): return tide.travel > 0.27, 4.5, func(): _trim_real(tide.raft, 65.0)),
		"6-2: la proa gobierna el movimiento horizontal"):
		return
	check(absf(tide.raft.rotation) > 0.022 and tide.raft.carries(hero),
		"6-2: el mismo cuerpo se inclina bajo el peso sin perder apoyo")
	if not check(await _center(tide.raft), "6-2: centrar el peso prepara el desembarco"):
		return
	check(await _until(func(): return tide.tide_warning or tide.low_tide, 8.0),
		"6-2: la marea anuncia su cambio por sí sola, sin pulsar la raíz")
	print("MAREA aviso: t=%.3fs, nivel local=%.1f, recorrido=%.3f" % [stage.seconds, tide.water_level, tide.travel])
	var before := tide.water_level
	var before_travel := tide.travel
	var before_time := tide.tide_elapsed
	paused = true
	await step(30)
	check(is_equal_approx(tide.water_level, before) and is_equal_approx(tide.travel, before_travel)
		and is_equal_approx(tide.tide_elapsed, before_time), "6-2: pausa congela nivel, balsa y reloj de marea")
	paused = false
	main.settings.menu_reduced_motion = true
	main._apply_settings()
	hero.controls.full_jump = true
	var decorative_clock := tide._water_clock
	if not check(await _until(func(): return tide.low_tide and tide.water_level > 116.0, 8.0),
		"6-2: baja automáticamente con Diego sobre la cubierta física"):
		return
	check(tide._water_clock == decorative_clock and tide.visual_reduced_motion and tide.water_level > before,
		"6-2: movimiento reducido congela solo ondas ornamentales, no el cambio físico de marea")
	main.settings.menu_reduced_motion = false
	main._apply_settings()
	hero.controls.full_jump = true
	check(tide._ramps_active and tide._raft_ramps.size() == 2 and tide._raft_ramps.all(func(ramp): return not ramp.disabled and ramp.get_parent() == tide.raft),
		"6-2: encallar despliega cuñas físicas de 8 px en el mismo cuerpo, sin muro invisible al andar")
	print("MAREA baja: t=%.3fs, nivel local=%.1f, cubierta local=%.1f" % [stage.seconds, tide.water_level, tide.raft.position.y])
	var mud_body := tide._mud_bodies[0]
	var boat_x := tide.raft.global_position.x
	hero.controls.set_virtual_axis(1.0 if boat_x < tide.position.x + tide.width * 0.50 else -1.0)
	if not check(await _until(func(): return rides_floor(mud_body) and not tide.raft.carries(hero), 3.8),
		"6-2: deja la balsa encallada y pisa las raíces reales de bajamar"):
		hero.controls.clear_virtual()
		return
	hero.controls.clear_virtual()
	var stranded := tide.travel
	check(await _until(func(): return tide.rise_held, 13.0),
		"6-2: al llegar la pleamar el agua respeta a quien está sobre el vado")
	await step(25)
	check(mud_body.collision_layer == 1 and hero.is_on_floor() and rides_floor(mud_body)
		and tide.water_level >= TIDE.LOW[0].position.y + 31.0 and hero.health == health,
		"6-2: no se retira ni sumerge el apoyo ocupado, ni se resta una vida")
	check(absf(tide.travel - stranded) < 0.003 and absf(tide.speed) < 0.1,
		"6-2: ningún cabo arrastra la balsa encallada antes de flotar")
	# Un salto deliberadamente insuficiente no libera la marea a mitad de
	# vuelo: el vado físicamente ocupado tiene que conservar su apoyo.
	hero.controls.clear_virtual()
	hero.controls.full_jump = false
	hero.controls.request_tap_jump(false)
	var hopped := false
	var preserved := true
	for n in 110:
		await step(1)
		hopped = hopped or not hero.is_on_floor()
		preserved = preserved and tide.rise_held and mud_body.collision_layer == 1 and tide.water_level >= TIDE.LOW[0].position.y + 31.0
		if hopped and hero.is_on_floor():
			break
	hero.controls.full_jump = true
	check(hopped and preserved and rides_floor(mud_body) and hero.health == health,
		"6-2: salto insuficiente vuelve a la misma raíz, sin perder reserva de pleamar")
	var nearest: Rect2 = TIDE.HIGH[0]
	for rect: Rect2 in TIDE.HIGH:
		if absf(tide.position.x + rect.get_center().x - hero.position.x) < absf(tide.position.x + nearest.get_center().x - hero.position.x):
			nearest = rect
	if not check(await _jump_real(tide.position + Vector2(nearest.get_center().x, nearest.position.y), true),
		"6-2: el mismo doble salto asciende a una raíz superior y libera el vado"):
		return
	check(await _until(func(): return tide.water_level == TIDE.WATER_HIGH and (tide.travel < 0.001 or tide.travel > 0.999), 8.0),
		"6-2: la crecida devuelve la balsa vacía a un amarre físicamente alcanzable")
	check(mud_body.collision_layer == 0 and not tide.rise_held and hero.health == health,
		"6-2: el barro deja de ser un apoyo solo con Diego a salvo")
	var docked := 0.0 if tide.travel < 0.5 else 1.0
	# Prepara los dos casos de vuelta desde un farol posterior. La posición
	# de la balsa NO se modifica entre estas recuperaciones.
	var other := 1.0 - docked
	hero.respawn(tide.position + Vector2(-32.0 if other < 0.5 else tide.width + 32.0, 0.0))
	await step(7)
	check(await _wait_dock(tide, other), "6-2: recuperar la balsa ausente desde la primera orilla de prueba")
	hero.respawn(tide.position + Vector2(-32.0 if docked < 0.5 else tide.width + 32.0, 0.0))
	await step(7)
	check(await _wait_dock(tide, docked), "6-2: recuperar la misma balsa desde la orilla contraria")
	check(await _board_real(tide.raft) and hero.health == health, "6-2: el amarre devuelto permite embarcar sin daño")
	stage.respawn_position = tide.position + Vector2(-42.0, 0.0)
	stage.respawn_player()
	await step(5)
	check(tide.water_level == TIDE.WATER_HIGH and tide.travel == 0.0 and not tide.rise_held and not tide.low_tide,
		"6-2: reaparición anterior restablece ambos mecanismos, sin nueva regla de guardado")
	# Segunda alternativa: quedarse en el tronco toda la bajamar, sin
	# cruzar los apoyos. El contacto no debe migrar al barro por empate
	# entre dos pisos situados exactamente en la misma cota.
	if not check(await _board_real(tide.raft) and await _until(func(): return tide.travel > 0.26, 4.5, func(): _trim_real(tide.raft, 65.0))
		and await _center(tide.raft), "6-2: ensaya un ciclo entero permaneciendo a bordo"):
		return
	for cycle in 2:
		var carried_all := [true]
		var drained := await _until(func(): return tide.low_tide and tide.water_level == TIDE.WATER_LOW, 10.0,
			func(): carried_all[0] = carried_all[0] and tide.raft.carries(hero) and not tide.rise_held)
		check(drained and carried_all[0] and tide.raft.carries(hero) and not rides_floor(mud_body),
			"6-2: ciclo %d encalla sin cambiar el apoyo del pasajero al barro" % (cycle + 1))
		var resumed := await _until(func(): return not tide.low_tide and tide.water_level == TIDE.WATER_HIGH, 14.0,
			func(): carried_all[0] = carried_all[0] and tide.raft.carries(hero) and not tide.rise_held)
		check(resumed and carried_all[0] and tide.raft.carries(hero) and hero.health == health,
			"6-2: ciclo %d de pleamar hace reflotar al pasajero sin atascar nivel ni soporte" % (cycle + 1))
	# Tercer descenso: comprobar el borde biselado durante otra crecida.
	# La cuña no puede desaparecer bajo los pies de quien está a punto
	# de salir del tronco; después vuelve a su estado de navegación.
	if not check(await _until(func(): return tide.low_tide and tide.water_level == TIDE.WATER_LOW, 10.0)
		and await _until(func(): return tide.raft.carries(hero) and hero.position.x - tide.raft.global_position.x > TIDE.RAFT_WIDTH * 0.5 + 5.0, 3.0,
			func(): _trim_real(tide.raft, TIDE.RAFT_WIDTH * 0.5 + 17.0)),
		"6-2: durante otra bajamar puede caminar hasta una cuña física de salida"):
		return
	hero.controls.set_virtual_axis(0.0)
	check(await _until(func(): return not tide.low_tide and tide.water_level < 69.0, 14.0)
		and tide.raft.carries(hero) and tide._ramps_active and hero.health == health,
		"6-2: al reflotar no retira una cuña que aún sostiene al pasajero")
	check(await _center(tide.raft, 3.8) and await _until(func(): return not tide._ramps_active and tide._raft_ramps.all(func(ramp): return ramp.disabled), 2.0),
		"6-2: al volver al centro se recogen las cuñas sin plataformas invisibles en pleamar")
	check(await _until(func(): return tide.travel == 1.0 and tide.raft.carries(hero), 5.0, func(): _trim_real(tide.raft, 65.0)),
		"6-2: el pasajero gobierna de nuevo la balsa reflotada hacia la orilla")
	hero.controls.clear_virtual()


func _gate_by_center(crossing: RootSwamp, value: bool) -> bool:
	if not await _center(crossing.raft):
		return false
	hero.controls.set_virtual_action(&"crouch", true)
	var reached := await _until(func(): return crossing.diverted == value, 2.5, func(): _trim_real(crossing.raft, 0.0))
	hero.controls.set_virtual_axis(0.0)
	return reached


func _loaded_gate() -> void:
	var crossing: RootSwamp = stage.get_meta(&"swamp_diverging_channel", null)
	if not check(is_instance_valid(crossing) and is_instance_valid(crossing.branch_body) and is_instance_valid(crossing.resting_root),
		"6-3: bifurcación y descanso tienen geometría física propia"):
		return
	var health := hero.health
	var left := crossing.near_bank + Vector2(-34.0, -15.0)
	var right := crossing.far_bank + Vector2(49.0, -15.0)
	stage.respawn_position = left
	stage.respawn_player()
	await step(7)
	if not check(await _board_real(crossing.raft), "6-3: embarca sin abrir compuerta desde tierra"):
		return
	if not check(await _until(func(): return crossing.travel > 0.15, 5.0, func(): _trim_real(crossing.raft, 49.0))
		and await _center(crossing.raft), "6-3: parte por el remanso y se detiene antes de la bifurcación"):
		return
	check(not crossing._inside_branch_envelope() and not crossing.diverted,
		"6-3: prepara contrapeso a mitad de trayecto, no en la orilla")
	hero.controls.set_virtual_action(&"crouch", true)
	check(await _until(func(): return crossing.gate_pressure > 0.24, 1.2, func(): _trim_real(crossing.raft, 0.0))
		and not crossing.diverted, "6-3: el peso aplica presión durante un intervalo real (no sensor instantáneo)")
	main.settings.menu_reduced_motion = true
	main._apply_settings()
	hero.controls.full_jump = true
	var surface_clock := crossing._surface_clock
	var previous_lane := crossing.channel_lane_offset
	check(await _until(func(): return crossing.active_diverted, 2.0, func(): _trim_real(crossing.raft, 0.0)),
		"6-3: el contrapeso cambia el cauce mientras sostiene la cubierta")
	await step(12)
	check(crossing._surface_clock == surface_clock and crossing.channel_lane_offset > previous_lane,
		"6-3: movimiento reducido no anima la espuma por reloj pero conserva el desvío de cota")
	main.settings.menu_reduced_motion = false
	main._apply_settings()
	hero.controls.full_jump = true
	var lane := crossing.channel_lane_offset
	var gate := crossing.diverted
	var pressure := crossing.gate_pressure
	paused = true
	await step(24)
	check(crossing.channel_lane_offset == lane and crossing.diverted == gate and crossing.gate_pressure == pressure,
		"6-3: pausa congela compuerta, contrapeso y transición de agua")
	paused = false
	hero.controls.set_virtual_action(&"crouch", false)
	# Aproximación de pie: la balsa frena antes del techo; no basta con
	# incrementar travel. Usamos el mismo soporte y no quitamos colisiones.
	var stopped := await _until(func(): return crossing.depth > 80.0 and crossing.raft.carries(hero) and absf(crossing.speed) < 9.0 and crossing.travel > 0.23,
		6.5, func(): _trim_real(crossing.raft, 82.0))
	check(stopped and not hero.crouching and hero.position.x - crossing.position.x < crossing.low_branch.position.x,
		"6-3: el raudal frena antes de incrustar a Diego de pie")
	hero.controls.set_virtual_action(&"crouch", true)
	# Llegar al tramo bajo con poco peso de mando permite frenar dentro,
	# en lugar de cruzar toda la rama antes de alcanzar su centro.
	var reached := await _until(func(): return crossing.travel > 0.43,
		7.5, func(): _trim_real(crossing.raft, 46.0))
	if not check(reached and crossing.raft.carries(hero) and await _center(crossing.raft, 3.0),
		"6-3: alcanza la caja del raudal agachado y se asienta sobre el contrapeso"):
		return
	hero.controls.set_virtual_action(&"crouch", false)
	await step(84)
	check(hero.crouching and not hero.can_stand() and crossing._inside_branch_envelope(),
		"6-3: soltar agacharse bajo raíz real no estira la cápsula dentro del techo")
	check(crossing.diverted and crossing.gate_pressure < 0.01 and not crossing.gate_pending,
		"6-3: la postura forzada no acciona sola el contrapeso; necesita la orden habitual")
	var before_release := crossing.travel
	check(await _until(func(): return crossing.travel > before_release + 0.014, 2.8, func(): _trim_real(crossing.raft, 43.0))
		and crossing.raft.carries(hero) and hero.crouching and not hero.controls.held(&"crouch") and not hero.can_stand()
		and crossing.diverted and not crossing.gate_pending,
		"6-3: soltando DOWN bajo el techo todavía gobierna el raudal, sin accionar otra orden")
	hero.controls.set_virtual_axis(0.0)
	if not check(await _gate_by_center(crossing, false), "6-3: puede ordenar el cambio de compuerta bajo la rama, con peso físico"):
		return
	check(crossing.active_diverted and crossing.gate_pending and crossing.channel_lane_offset > 66.0,
		"6-3: el cambio queda pendiente sin estrangular al pasajero ni subir bajo techo")
	var was_pending := crossing.gate_pending
	var switched_safely := false
	var clearance_min := INF
	var clearance_max := -INF
	for n in 760:
		_trim_real(crossing.raft, 81.0)
		await step(1)
		var feet_x := hero.position.x - crossing.position.x
		if crossing.raft.carries(hero) and feet_x > crossing.low_branch.position.x + 23.0 and feet_x < crossing.low_branch.end.x - 23.0:
			var clearance := hero.position.y - crossing.position.y - crossing.low_branch.end.y
			clearance_min = minf(clearance_min, clearance)
			clearance_max = maxf(clearance_max, clearance)
		if not crossing.active_diverted:
			switched_safely = switched_safely or (not crossing._inside_branch_envelope() and was_pending)
		if crossing.travel == 1.0 or hero.dead:
			break
	hero.controls.clear_virtual()
	check(switched_safely and not crossing.gate_pending and crossing.travel == 1.0 and crossing.raft.carries(hero) and hero.health == health,
		"6-3: aplica la orden solo al salir del techo y llega al amarre sin daño")
	check(clearance_min > hero.tuning.crouch_height + 2.0 and clearance_max < hero._standing_shape.height - 2.0,
		"6-3: hueco físico bajo la raíz %.1f–%.1f px, deja agacharse pero no ponerse de pie" % [clearance_min, clearance_max])
	await step(6)
	check(not hero.crouching and hero.can_stand(), "6-3: recupera su postura en el desembarco")
	if not check(await _jump_real(right), "6-3: desembarca físicamente en la derecha"):
		return
	# Vuelta por el raudal desde el otro lado, con una nueva acción de peso.
	if not check(await _board_real(crossing.raft) and await _gate_by_center(crossing, true),
		"6-3: gira el mismo contrapeso al volver desde el amarre derecho"):
		return
	var underneath := false
	clearance_min = INF
	clearance_max = -INF
	for n in 850:
		_trim_real(crossing.raft, -80.0)
		await step(1)
		if crossing.raft.carries(hero) and hero.crouching and not hero.can_stand() and crossing._inside_branch_envelope():
			underneath = true
			var relative_feet := hero.position.x - crossing.position.x
			if relative_feet > crossing.low_branch.position.x + 23.0 and relative_feet < crossing.low_branch.end.x - 23.0:
				var clearance := hero.position.y - crossing.position.y - crossing.low_branch.end.y
				clearance_min = minf(clearance_min, clearance)
				clearance_max = maxf(clearance_max, clearance)
		if crossing.travel == 0.0 or hero.dead:
			break
	hero.controls.clear_virtual()
	check(underneath and crossing.travel == 0.0 and crossing.raft.carries(hero) and hero.health == health,
		"6-3: el raudal bajo permite el regreso real en sentido contrario")
	check(clearance_min > hero.tuning.crouch_height + 2.0 and clearance_max < hero._standing_shape.height - 2.0,
		"6-3: hueco durante el regreso %.1f–%.1f px (misma cápsula, misma rama)" % [clearance_min, clearance_max])
	if not check(await _jump_real(left), "6-3: puede salir a la orilla izquierda tras la maniobra"):
		return
	# Ensayo del remanso izquierdo a derecho, con techo sólido por debajo.
	stage.respawn_position = left
	stage.respawn_player()
	await step(6)
	check(not crossing.diverted and not crossing.gate_pending and crossing.channel_lane_offset == -54.0,
		"6-3: farol anterior rearma compuerta, cauce y presión")
	if not check(await _board_real(crossing.raft), "6-3: reintento embarca en el mismo sitio"):
		return
	var above := false
	for n in 850:
		_trim_real(crossing.raft, 49.0)
		await step(1)
		if crossing.raft.carries(hero) and not hero.crouching and crossing._inside_branch_envelope() and hero.position.y < crossing.position.y + crossing.low_branch.position.y - 8.0:
			above = true
		if crossing.travel == 1.0 or hero.dead:
			break
	hero.controls.clear_virtual()
	check(above and crossing.travel == 1.0 and crossing.raft.carries(hero) and hero.health == health,
		"6-3: la segunda vía pasa por encima de esa rama y alcanza la misma orilla")
	check(await _jump_real(right), "6-3: la ruta alternativa también desembarca físicamente en la derecha")
