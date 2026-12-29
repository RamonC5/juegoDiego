extends "res://game/features/bosses/campaign_boss_late.gd"
## Las tapas permanecen frías hasta que se reinicia el intento.
const TUTI := preload("res://game/features/story/tuti_actor.gd")
const FORGE_ARENA := preload("res://game/features/bosses/calderon_arena.gd")
const HOIST := preload("res://game/features/bosses/calderon_tuti_hoist.gd")
const VENTS := [400.0, 536.0, 710.0]
const VALVE_X := 665.0
const LEVER_X := 877.0
var closed := 0
var tuti: TUTI
var hoist: HOIST
var _shield_load := 0.0
var _last_grounded_x := 0.0
var _plate_was_grounded := false
var _corridor_previous := Vector2.INF
var _lava_recovering := false
var _arena: CampaignStage
var shielded := false
var ducked := false
var jumped := false
var entered := false
var _previous_x := 0.0


func prepare_arena(arena: CampaignStage) -> void:
	# El mismo contrato de apoyo de los guardianes tardíos, pero la
	# forja controla sus propios estribos, lava y cabrestante.
	_arena = arena
	process_physics_priority = -5
	elements = FORGE_ARENA.new()
	elements.boss = self
	elements.kind = _art_id
	arena.add_child(elements)
	hoist = HOIST.new()
	hoist.position.x = 1140.0
	arena.add_child(hoist)
	# La recompensa de x=452 cae ahora en un cauce; conservar las
	# estaciones y sus IDs, pero anclarla a la isla de la primera tapa.
	for item in arena.pine_stations + arena.object_stations:
		if absf(item.position.x - 452.0) < 1.0:
			item._spawn_position = Vector2(405,573)
			item.reset_to_spawn()
		item.recovery_bounds = Rect2(40,-200,1200,FORGE_ARENA.LAVA_Y+200.0)
	tuti = TUTI.new()
	tuti.position = Vector2(1140, 326)
	tuti.scale = Vector2.ONE * 0.84
	arena.add_child(tuti)
	tuti.show_pose(TUTI.Pose.WORRIED, false)


func _reset_arena() -> void:
	super._reset_arena()
	closed = 0
	shielded = false
	ducked = false
	jumped = false
	entered = false
	_shield_load = 0.0
	_last_grounded_x = 0.0
	_plate_was_grounded = false
	_corridor_previous = Vector2.INF
	_lava_recovering = false
	if is_instance_valid(hoist):
		hoist.set_position_of_cage(HOIST.START_Y,0.0)
	if is_instance_valid(tuti):
		tuti.position = Vector2(1140, 326)
		tuti.show_pose(TUTI.Pose.WORRIED, false)


func _phase_start() -> void:
	match phase:
		1: _notice("wave", "Salta la brasa baja al pasar bajo tus pies")
		2: _notice("steam", "Agáchate en la orilla derecha durante el vapor")
		3: _notice("pillars", "Espera junto a la primera tapa hasta que cese el vapor")


func _step(delta: float) -> void:
	if state != State.DEFEATED and not _lava_recovering and elements.lava_contact(hero.position):
		_lava_recovering = true
		_recover_lava.call_deferred()
		return
	super._step(delta)
	if state == State.DEFEATED:
		var t := smoothstep(0.12,1.30,elapsed)
		var deck_y := lerpf(HOIST.START_Y,HOIST.FLOOR_Y,t)
		var aperture := smoothstep(1.30,1.53,elapsed)
		hoist.set_position_of_cage(deck_y,aperture)
		tuti.position.y = deck_y
		if aperture >= 0.99:
			if tuti.walk_to(1115.0,98.0,delta,reduced_motion):
				tuti.show_pose(TUTI.Pose.CHEER,false)
		else:
			tuti.show_pose(TUTI.Pose.RELIEF if t >= 0.95 else TUTI.Pose.WORRIED,false)


func skip_sequence() -> void:
	if state == State.DEFEATED:
		# Saltar voluntariamente el desenlace equivale a acabar el
		# descenso y abrir la jaula; la victoria se emite una sola vez.
		hoist.set_position_of_cage(HOIST.FLOOR_Y,1.0)
		tuti.position = Vector2(1115,HOIST.FLOOR_Y)
		tuti.show_pose(TUTI.Pose.CHEER,false)
	super.skip_sequence()


func _recover_lava() -> void:
	_lava_recovering = false
	if not is_instance_valid(hero) or hero.dead or hero.celebrating or state == State.DEFEATED:
		return
	# A diferencia de un roce, sumergirse en lava siempre cuesta el
	# corazón, incluso durante invulnerabilidad de un golpe anterior.
	# Sin embargo, no reinicia el mecanismo hasta perder la última vida.
	var remaining := hero.health - 1
	if remaining <= 0:
		hero._die()
		return
	var recovery: Vector2 = elements.safe_bank()
	hero.respawn(recovery,remaining)
	hero.controls.block_current_physical()
	hero.invulnerability = 1.5
	_arena.biome_respawned.emit(recovery)
	# El objetivo parcial permanece resuelto. Si estaba cargando una
	# maniobra, retoma solamente esa maniobra pendiente.
	_miss()
	match task:
		"wave": _notice("wave","Salta la brasa desde el banco de roca")
		"shield": _shield_load = 0.0
		"steam":
			ducked = false
			_notice("steam","Vuelve a la orilla derecha y espera agachado")
		"corridor":
			jumped = false
			entered = false
			_corridor_previous = Vector2.INF
		"pillars", "cool":
			_notice("pillars","Espera a que cese el vapor; las tapas cerradas se conservan")
		_: pass
	if task in ["pillars","cool"]:
		_last_grounded_x = recovery.x
		_plate_was_grounded = false



func _forge(delta: float) -> void:
	var p := hero.position
	match task:
		"shield":
			var loaded: bool = elements.is_on_trunk() and p.x < 407 and elements.tilt < -0.115
			_shield_load = move_toward(_shield_load,0.36 if loaded else 0.0,delta if loaded else delta*2.0)
			if _shield_load >= 0.36:
				shielded = true
				_success()
				_work("reflect", "¡El escudo devuelve la descarga!")
		"reflect":
			if elapsed > 0.9:
				_solve()
		"steam":
			_damage()
			if p.x > 704 and hero.is_on_floor() and hero.crouching and not struck:
				ducked = true
			if elapsed >= 0.85:
				if not ducked or struck:
					ducked = false
					_miss()
					_notice("steam", "Espera agachado en la orilla derecha")
				else:
					_success()
					_corridor_previous=hero.position
					_work("corridor", "Salta desde la orilla derecha a la válvula roja")
		"corridor":
			if p.x > 707 and hero.velocity.y < -100:
				jumped = true
			if jumped and p.x <= 700.0 and hero.velocity.y > 0.0:
				# Comprobar el cruce barrido de la boca, no un único
				# fotograma. A 30 Hz el pie puede pasar de x701/y560
				# a x694/y579 aunque haya cruzado a la altura correcta.
				var at_y := p.y
				if _corridor_previous.is_finite() and _corridor_previous.x>700.0 and p.x<_corridor_previous.x:
					at_y=lerpf(_corridor_previous.y,p.y,inverse_lerp(_corridor_previous.x,p.x,700.0))
				if at_y<574.0:
					entered=true
			_corridor_previous=p
			if entered and hero.is_on_floor() and p.y > 593 and absf(p.x - VALVE_X) < 38:
				_success()
				_work("return", "Cruza por debajo del puente hacia la izquierda")
			elif jumped and hero.is_on_floor():
				jumped = false
				entered = false
				_miss()
				hint = "Desde la derecha, aterriza junto al borde del puente"
		"return":
			if p.x < 538 and absf(p.y-600.0)<4.0 and hero.is_on_floor():
				_solve()
		"pillars":
			_damage()
			if elapsed > 0.95:
				if struck:
					_miss()
					_notice("pillars","Sal del respiradero antes de cruzar la tapa")
				else:
					_last_grounded_x = hero.position.x
					_plate_was_grounded = hero.is_on_floor()
					_previous_x = hero.position.x
					_work("cool", "Cruza la tapa fría · faltan %d" % (3 - closed))
		"cool":
			var x: float = VENTS[closed]
			var foot_on_rock := hero.is_on_floor() and absf(p.y-600.0) < 4.0
			var crossed := absf(_last_grounded_x-x)>=34.0 or (not _plate_was_grounded and absf(p.x-_last_grounded_x)>25.0)
			if foot_on_rock and absf(p.x-x)<34.0 and crossed:
				closed += 1
				_success()
				if closed == 3:
					_work("lever", "Ve a la palanca azul y pulsa Acción")
				else:
					_notice("pillars", "Aléjate del vapor · faltan %d tapas" % (3 - closed))
			elif elapsed > 7.0 * assistance():
				_miss()
				_notice("pillars", "Cruza la tapa tras el vapor")
			if foot_on_rock:
				_last_grounded_x = p.x
			_plate_was_grounded = foot_on_rock
			_previous_x = p.x
		"lever":
			if hero.is_on_floor() and absf(p.x - LEVER_X) < 65 and hero.controls.consume(&"grab_throw"):
				hero._drop_object()
				_solve()


func attack_boxes() -> Array[Rect2]:
	var regions := super.attack_boxes()
	if state not in [State.WARNING, State.ATTACK]:
		return regions
	if task == "steam":
		regions.append(Rect2(69, 511, 1018, 24))
	elif task == "pillars" and closed < 3:
		regions.append(Rect2(float(VENTS[closed]) - 47, 433, 94, 167))
	return regions
