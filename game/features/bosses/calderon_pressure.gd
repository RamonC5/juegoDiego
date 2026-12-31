extends "res://game/features/bosses/campaign_boss_late.gd"
## Salto, ondas saltables y enfriamiento; la jaula de Tuti tiene su propio descenso.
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
	actor.modulate = Color.WHITE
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


# La brasa recorre el suelo y es siempre saltable; enfriarse no depende
# de accionar una sucesión de válvulas. El puente es una alternativa física.
var _ember_y := 325.0
var _launch_tilt := 0.0
var _heat_pair := false
var _repeated := false
var _wave_age := 0.0
# Solo la segunda onda del grado tres cambia de orilla. Un fallo reinicia
# una vuelta sencilla; el puente es un atajo, nunca un peaje para atacar.
var _bank_transfer := false
var _departure_bank := Vector2.ZERO

func _phase_start() -> void:
	_bank_transfer = false
	_repeated = false
	_heat_pair = adventure_tier >= 2 and phase > 1 and phase % 2 == 0 and assistance() < 1.30
	_bank_warning()
	# En la tercera aventura reconoce también la sombra de caída de las
	# ruinas. La roca se apaga antes del SIGUIENTE aviso: no se solapan.
	if adventure_tier==3 and phase>=3 and phase%2==1 and assistance()<1.30:
		task="ember"
		attack="pillars"
		focal_x=clampf(hero.position.x,45.0,1235.0)
		_ember_y=325.0

func _retry_shot() -> void:
	_bank_transfer = false
	_repeated = false
	_heat_pair = false
	_bank_warning()

func _bank_warning() -> void:
	task = "wave"
	attack = "wave"
	secondary = _repeated
	struck = false
	closed = clampi(phase-1,0,3)
	_launch = actor.global_position
	# Solo las dos grandes orillas tienen espacio para el cuerpo entero;
	# nunca apuntar dentro de una grieta ni superponerlo con la jaula.
	var x := hero.position.x
	_bank_transfer = _repeated and adventure_tier >= 3 and assistance() < 1.30
	if _bank_transfer:
		_departure_bank = _landing
		# Aterriza hacia el estribo INTERIOR de la otra ribera: nunca en
		# la cornisa de rescate, la estación de munición ni el torno de Tuti.
		_landing = Vector2(704.0 if _departure_bank.x < 495.0 else 240.0, 600.0)
	else:
		_landing = Vector2(clampf(x+64.0,105.0,237.0) if x < 495.0 else clampf(x+64.0,737.0,1010.0),600.0)
	focal_x = _landing.x
	_wave_age = 0.0
	traveling_x = focal_x
	_launch_tilt = actor.rotation
	hint = "Salta la brasa baja. Cuando se enfríe, salta sobre su corona."
	_enter(State.WARNING)

func warning_seconds() -> float:
	var normal := super.warning_seconds()
	if _bank_transfer and task == "wave":
		# El viaje sigue visible, no salta ni emite ondas en el aire. Hay
		# tiempo para decidir en qué orilla esperar o cruzar los estribos.
		return maxf(normal, _departure_bank.distance_to(_landing) / 310.0 + 0.44)
	return normal


func _step(delta: float) -> void:
	if not is_instance_valid(elements) or not is_instance_valid(tuti):
		return
	elements.tick(delta)
	if state != State.DEFEATED and not _lava_recovering and elements.lava_contact(hero.position):
		_lava_recovering = true
		_recover_lava.call_deferred()
		return
	if state==State.WARNING and task=="ember":
		if elapsed>=warning_seconds(): _enter(State.ATTACK)
		return
	if state==State.ATTACK and task=="ember":
		var duration:=0.88*assistance()
		_ember_y=lerpf(325.0,580.0,pow(clampf(elapsed/duration,0,1),2))
		if elapsed<duration+0.12: _damage()
		if elapsed>=duration+0.48: _bank_warning()
		return
	if state == State.WARNING:
		var t := smoothstep(0.0,warning_seconds(),elapsed)
		actor.rotation = lerpf(_launch_tilt,0.0,smoothstep(0.0,0.6,t))
		actor.modulate = Color("c2dfe8").lerp(Color.WHITE,smoothstep(0.0,0.6,t)) if absf(_launch_tilt)>0.5 else Color.WHITE
		actor.global_position = _launch.lerp(_landing,t) + Vector2.UP*sin(PI*t)*(206.0 if _bank_transfer else 110.0 if _repeated else 159.0)
		if elapsed >= warning_seconds():
			actor.global_position = _landing
			_enter(State.ATTACK)
	elif state == State.ATTACK:
		_wave_age = maxf(0.0,elapsed-0.25)
		var radius := _wave_age*236.0/assistance()
		traveling_x = _landing.x - radius
		_damage()
		# La corona erguida queda a 145 px, más alta que el salto simple.
		# Al agotarse el caldero se vuelca sobre una pata, dentro de la
		# orilla. La corona y su sensor giran juntos hasta altura infantil.
		if not _heat_pair or _repeated:
			var cooling := smoothstep(1.62*assistance(),2.34*assistance(),_wave_age)
			actor.rotation = (-0.85 if _landing.x<500.0 else 0.85)*cooling
			actor.modulate = Color.WHITE.lerp(Color("c2dfe8"),cooling)
		if _wave_age > 2.45*assistance():
			if _heat_pair and not _repeated:
				_repeated = true
				_bank_warning()
			else:
				task = "cool"
				_open_at(_landing)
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
	# Los tres cauces y los dos taludes exteriores comparten cobro de salud,
	# limpieza de invocaciones y del objeto huérfano. El punto de retorno
	# del cauce interior sigue siendo la última isla FÍSICAMENTE pisada.
	var resolver := _arena.get_node_or_null("GuardianEdgesV3")
	if is_instance_valid(resolver) and resolver.has_method("resolve_terrain_loss"):
		resolver.call("resolve_terrain_loss", elements.safe_bank())
		return
	# Escena de ensayo heredada sin coordinador. La arena distribuida
	# nunca carga las dos variantes de resolución a la vez.
	var remaining := hero.health - 1
	if remaining <= 0:
		hero._die()
		return
	var recovery: Vector2 = elements.safe_bank()
	hero.respawn(recovery,remaining)
	hero.controls.block_current_physical()
	hero.invulnerability = 1.5
	_arena.biome_respawned.emit(recovery)
	_miss()
	if state in [State.ATTACK,State.WARNING]:
		_retry_shot()

func v3_near_inner_drop(at: Vector2) -> bool:
	# La presión lateral de una onda no cobra dos corazones al entrar en
	# el mismo canal. No considerar como borde todo el suelo del volcán.
	# Incluye el salto sobre el tablero y la escoria que puede alcanzarlo;
	# un golpe en el aire también puede terminar en ese mismo cauce.
	if at.y < 245.0 or at.y > FORGE_ARENA.LAVA_Y + 20.0:
		return false
	for pit: Vector2 in FORGE_ARENA.PITS:
		if at.x >= pit.x - 78.0 and at.x <= pit.y + 78.0:
			return true
	return false


func attack_boxes() -> Array[Rect2]:
	var regions: Array[Rect2] = []
	if task=="ember" and state in [State.WARNING,State.ATTACK]:
		if state==State.WARNING:
			regions.append(Rect2(focal_x-28,554.0,56.0,46.0))
		elif elapsed<=0.88*assistance()+0.12:
			regions.append(Rect2(focal_x-17,_ember_y-17.0,34.0,34.0))
		return regions
	if state == State.WARNING:
		regions.append(Rect2(_landing-Vector2(52.0,92.0),Vector2(104.0,92.0)))
	elif state == State.ATTACK and elapsed >= 0.25:
		var radius := (elapsed-0.25)*236.0/assistance()
		for side in [-1.0,1.0]:
			var x: float = _landing.x+side*radius
			if x >= 86.0 and x <= 1194.0:
				regions.append(Rect2(x-23.0,563.0,46.0,37.0))
	return regions

func _draw() -> void:
	if state == State.WARNING:
		FX.child_footprints(self,attack_boxes(),clampf(elapsed/warning_seconds(),0.0,1.0))
		if task=="ember":
			FX.child_ember(self,Vector2(focal_x,_ember_y),true)
	elif state==State.ATTACK and task=="ember":
		FX.child_ember(self,Vector2(focal_x,_ember_y),elapsed<0.88*assistance()+0.12)
	elif state == State.ATTACK:
		FX.active(self,attack_boxes())
		if elapsed <= 0.50:
			FX.child_landing(self,_landing,"calderon",elapsed)
	elif state == State.OPEN:
		FX.child_open(self,actor,_art_id,elapsed,phase == 1 or assistance()>1.0)
