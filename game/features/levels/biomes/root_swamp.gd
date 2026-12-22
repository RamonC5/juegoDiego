class_name RootSwamp
extends Node2D
## Tronco navegable: los pies gobiernan la dirección, la velocidad y la vía.
## Conserva el cuerpo animable y los dos embarcaderos de la travesía original.

const WATER_ART := preload("res://game/features/levels/biomes/swamp_water_art.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const TRANSPORT := preload("res://game/features/levels/biomes/working_transport.gd")
const TIDE := preload("res://game/features/levels/biomes/swamp_tide_crossing.gd")

const DOCK_PULL: float = 156.0
const BANK_WAIT: float = 0.62
const MUD_LINE: float = 27.0
const DEADBAND: float = 0.17
const BALLAST_SECONDS := 0.72
const BRANCH_BRAKE := 140.0

var stage: ForestStage
var raft: ForestMovingPlatform
var near_bank: Vector2
var far_bank: Vector2
var depth: float = 0.0
var rocking: float = 0.0
var travel: float = 0.0
var heading: float = 0.0
var speed: float = 0.0
var fork: int = 0 # 0 sin decidir; 1 remanso alto; 2 canal bajo y rápido.
var fork_count := 1
var crossing_speed_scale := 1.0
# Leído por CampaignRhythm en versiones anteriores. El salto, no un reloj,
# embarca a Diego; la escala permanece para compatibilidad con el compositor.
var load_delay_scale := 1.0
var _hold: float = 0.0
var _recall: float = -1.0
var _noticed: bool = false
var _signalled_departure: bool = false
var _braid: Node2D
var has_sluice := false
var diverted := false
var _sluice_vines: Array[ForestSwingingVine] = []
var _grip_latch: ForestSwingingVine
var _sluice_hint := false
var _installed_vines := false
var refuge_kind := 0 # 1: remanso central; 2: desembarco del raudal.
var refuge_rect := Rect2()
var refuge: StaticBody2D
var _root_announced := false
var _launch_charge := 0.0
var _was_carrying := false
var _departure_speed := 0.0
var _aimed_for_refuge := false
# Contrapeso del raudal: orden y vía aplicada se separan. Una orden hecha
# bajo la rama se conserva hasta que el tronco entero salga del techo.
var active_diverted := false
var gate_pressure := 0.0
var gate_pending := false
var _ballast_latch := false
var _branch_hint := false
var low_branch := Rect2()
var branch_body: StaticBody2D
var landing_root_rect := Rect2()
var landing_root: StaticBody2D
var resting_root_rect := Rect2()
var resting_root: StaticBody2D
var _surface_clock := 0.0
var _water_redraw := 0.0
var _trim_angle := 0.0
# Perfil visual del cauce medido entre amarres. Sigue la cota elegida
# por la física y el casco, sin ejercer ninguna fuerza ni crear apoyos.
var _display_amplitudes := PackedFloat32Array([0.0, 0.0])
var _display_diverted := 0.0
var _water_profile := PackedVector2Array()
var _visual_load := 0.0
var _profile_pose := Vector3(INF, INF, INF)
var _profile_lane := INF
var _drawn_depth := INF
var _drawn_lane := INF
var channel_lane_offset := -54.0
var rescue_roots: Array[StaticBody2D] = []
var rescue_rects: Array[Rect2] = []
var exit_root_rect := Rect2()
var exit_root: StaticBody2D


static func install(target: ForestStage) -> void:
	if target.DEFINITION.world_id != "world_06" or target.DEFINITION.level_number not in [1, 2, 3]:
		return
	for moving in target.moving_platforms:
		if String(moving.definition.platform_id).begins_with("pantano_") \
				and is_equal_approx(moving.definition.start_position.y, moving.definition.end_position.y):
			_add_crossing(target, moving)

	# Tres escalones antiguos de un islote ofrecían otro típico salto de
	# plataformas. Conservamos las posiciones de autoría para preservar los
	# IDs históricos de colección, pero el encuentro real ahora se navega.
	var spans := target.DEFINITION.ground_sections
	for index in range(spans.size() - 1):
		var left := spans[index].end.x
		var right := spans[index + 1].position.x
		if not is_equal_approx(right - left, 740.0):
			continue
		var islets: Array[ForestPlatform] = []
		for child in target.get_children():
			var tile := child as ForestPlatform
			if tile != null and not tile.is_ground and tile.position.x > left and tile.position.x + tile.dimensions.x < right \
					and tile.position.y in [623.0, 560.0, 612.0]:
				islets.append(tile)
		if islets.size() != 3:
			continue
		for tile in islets:
			tile.collision_layer = 0
			tile.hide()
		if target._authored_campaign and target.DEFINITION.level_number == 2:
			var tide := TIDE.new()
			tide.stage = target
			tide.position = Vector2(left, 600.0)
			tide.width = right - left
			target.add_child(tide)
		else:
			_add_channel(target, left, right, "channel_%d" % index)

	# Conserva el corto ensayo seco (6-1) y una única travesía de cuerda
	# (6-2). Los demás barrancos largos pasan a ser cauces de maniobra.
	var kept_vine := false
	for vine: ForestVineCrossing in target.vine_crossings.duplicate():
		var left := vine.position.x + ForestVineCrossing.RAVINE_LEFT
		var right := vine.position.x + ForestVineCrossing.RAVINE_RIGHT
		var real_gap := false
		for index in range(spans.size() - 1):
			if is_equal_approx(spans[index].end.x, left) and is_equal_approx(spans[index + 1].position.x, right):
				real_gap = true
				break
		if not real_gap:
			continue
		if target.DEFINITION.level_number == 2 and not kept_vine:
			kept_vine = true
			continue
		target.vine_crossings.erase(vine)
		target.remove_child(vine)
		vine.queue_free()
		_add_channel(target, left, right, "long_%d" % roundi(left))
		# La indicación de la liana se emitía al entrar al tramo, mucho
		# antes de que el tronco pudiese contarlo de nuevo al jugador.
		var old_hint_x: float = left - ForestVineCrossing.RAVINE_LEFT + 340.0
		target._route_hints[old_hint_x] = "Cauce largo: una punta te da rumbo y el centro frena. Encuentra tu vía al pasar cada mangle."


static func _add_channel(target: ForestStage, left: float, right: float, id: String) -> void:
	var track := MovingPlatformDefinition.new()
	track.platform_id = StringName("pantano_%d_%s" % [target.DEFINITION.level_number, id])
	track.display_name = "Canal entre mangles"
	track.start_position = Vector2(left + DOCK_PULL, 615.0)
	track.end_position = Vector2(right - DOCK_PULL, 615.0)
	track.width = 240.0
	track.travel_seconds = 3.15
	var log := TRANSPORT.new() as ForestMovingPlatform
	log.set("stage", target)
	log.definition = track
	log.is_ferry = true
	log.position = track.start_position
	target.add_child(log)
	target.moving_platforms.append(log)
	_add_crossing(target, log)

static func _add_crossing(target: ForestStage, moving: ForestMovingPlatform) -> void:
	var crossing := RootSwamp.new()
	crossing.name = "BuoyantRoot_%s" % moving.definition.platform_id
	crossing.stage = target
	crossing.raft = moving
	crossing.near_bank = moving.definition.start_position - Vector2(DOCK_PULL, 0.0)
	crossing.far_bank = moving.definition.end_position + Vector2(DOCK_PULL, 0.0)
	crossing.position = crossing.near_bank
	crossing.fork_count = 2 if target.DEFINITION.level_number == 3 or crossing.far_bank.x - crossing.near_bank.x > 1000.0 else 1
	crossing.has_sluice = target._authored_campaign and target.DEFINITION.level_number == 3 \
		and String(moving.definition.platform_id).contains("_long_")
	# Solo un tramo destacado por etapa: no convertir la raíz en otro trámite.
	if target._authored_campaign and not target.has_meta(&"mangrove_refuge"):
		if target.DEFINITION.level_number == 1 or crossing.has_sluice:
			crossing.refuge_kind = 1 if target.DEFINITION.level_number == 1 else 2
			target.set_meta(&"mangrove_refuge", crossing)
	target.add_child(crossing)
	target._platform_hints_shown.append(moving.definition.platform_id)
	if not target.has_meta("biome_view"):
		target.set_meta("biome_view", crossing.near_bank + Vector2(-72.0, -15.0))
	target.biome_respawned.connect(crossing._on_respawn)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = -12
	z_index = -5
	raft.set_physics_process(false)
	var braid := Node2D.new()
	braid.z_index = 1
	raft.add_child(braid)
	braid.draw.connect(_draw_braid.bind(braid))
	_braid = braid
	if has_sluice:
		for side in [0, 1]:
			var vine := ForestSwingingVine.new()
			vine.position = Vector2(-92.0 if side == 0 else far_bank.x - near_bank.x + 92.0, -241.0)
			vine.length = 143.0
			vine.swing_amplitude = 0.095
			vine.deliberate_grip = true
			vine.z_index = 3
			add_child(vine)
			_sluice_vines.append(vine)
	if refuge_kind > 0:
		_install_refuge()
	if refuge_kind == 2 and has_sluice:
		_install_diverging_channel()
	if String(raft.definition.platform_id).contains("key_dock"):
		_install_landing_root()
	_update_water_profile(0.0, 0.0)
	queue_redraw()


func _install_refuge() -> void:
	var span := far_bank.x - near_bank.x
	# Siempre existe un acceso lateral y el tronco puede pasar por debajo.
	# El amarre derecho queda despejado para abordar por su centro; la
	# raíz de desembarco prematuro termina 25 px antes del eje del tronco.
	refuge_rect = Rect2(span * 0.50 - 76.0, -89.0, 152.0, 26.0) if refuge_kind == 1 		else Rect2(span - 348.0, -96.0, 167.0, 28.0)
	refuge = StaticBody2D.new()
	refuge.name = &"RaizDelRemanso" if refuge_kind == 1 else &"RaizDelRaudal"
	refuge.position = refuge_rect.get_center()
	refuge.collision_layer = 1
	refuge.collision_mask = 0
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = refuge_rect.size
	collider.shape = shape
	collider.one_way_collision = true
	collider.one_way_collision_margin = 8.0
	refuge.add_child(collider)
	add_child(refuge)


func _add_root_body(rect: Rect2, label: StringName, one_way: bool) -> StaticBody2D:
	var support := StaticBody2D.new()
	support.name = label
	support.position = rect.get_center()
	support.collision_layer = 1
	support.collision_mask = 0
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collider.shape = shape
	collider.one_way_collision = one_way
	collider.one_way_collision_margin = 8.0 if one_way else 0.0
	support.add_child(collider)
	add_child(support)
	return support


func _install_landing_root() -> void:
	var span := far_bank.x - near_bank.x
	# Raíz de amarre sólida delante de la escalera de la segunda llave.
	# Su borde superior es y562: no es una marca ficticia ni otra llave.
	landing_root_rect = Rect2(span - 42.0, -53.0, 160.0, 27.0)
	landing_root = _add_root_body(landing_root_rect, &"RaizDeAmarre", true)
	# Una caída corta cerca de cada margen tiene un apoyo inferior, sin
	# volver una pasarela todo el canal. Se recupera la balsa desde allí
	# con doble salto normal; el fango profundo conserva el farol común.
	rescue_rects = [Rect2(18, 87, 136, 27), Rect2(span - 154.0, 87, 136, 27)]
	for side in rescue_rects.size():
		rescue_roots.append(_add_root_body(rescue_rects[side], StringName("RaizBajaDeSocorro%d" % side), true))
	stage.set_meta(&"swamp_key_dock", self)


func _install_diverging_channel() -> void:
	var span := far_bank.x - near_bank.x
	# Mismo cauce horizontal, dos recorridos con cotas físicas distintas.
	# La raíz es sólida por debajo y por arriba; el remanso la sobrevuela,
	# bajo ella el raudal exige una cápsula agachada de 58 px.
	low_branch = Rect2(span * 0.5 - 108.0, -4.0, 216.0, 19.0)
	branch_body = _add_root_body(low_branch, &"RamaBajaSolida", false)
	resting_root_rect = Rect2(span * 0.29 - 72.0, -106.0, 144.0, 24.0)
	resting_root = _add_root_body(resting_root_rect, &"RaizAntesDelRaudal", true)
	# Una raíz más baja recibe el salto corto desde el mirador y termina
	# antes de la hierba de la orilla. Deja libre el eje del amarre para
	# abordar desde allí sin que la raíz alta intercepte siempre el salto.
	exit_root_rect = Rect2(span - 108.0, -39.0, 120.0, 25.0)
	exit_root = _add_root_body(exit_root_rect, &"RaizDeDesembarco", true)
	stage.set_meta(&"swamp_diverging_channel", self)


func _on_resting_root(hero: DiegoPlayer) -> bool:
	if not is_instance_valid(resting_root) or not hero.is_on_floor():
		return false
	for i in hero.get_slide_collision_count():
		if hero.get_slide_collision(i).get_collider() == resting_root:
			return true
	return false


func _inside_branch_envelope() -> bool:
	if not low_branch.has_area():
		return false
	var x := raft.position.x - position.x
	var half := raft.definition.width * 0.5 + 32.0
	return x + half > low_branch.position.x and x - half < low_branch.end.x


func _update_counterweight(hero: DiegoPlayer, loaded: bool, delta: float) -> void:
	if not has_sluice:
		return
	# La propia cubierta es el plato del contrapeso: cuenta el contacto
	# real de pie y no un área de proximidad. La posición central con el
	# mando de agacharse sostiene el peso sin iniciar otra orden de viaje.
	var center := absf(hero.position.x - raft.position.x) < 33.0
	var loading := is_instance_valid(branch_body) and loaded and center and hero.crouching \
		and hero.controls.held(&"crouch") and absf(hero.velocity.x) < 60.0
	var before := gate_pressure
	gate_pressure = move_toward(gate_pressure, 1.0 if loading else 0.0, delta / (BALLAST_SECONDS if loading else 0.36))
	if gate_pressure >= 1.0 and not _ballast_latch:
		_ballast_latch = true
		_request_gate(not diverted)
	if not loading and gate_pressure < 0.1:
		_ballast_latch = false
	# No trasladar un tronco ni bajar una rama debajo de un pasajero.
	if active_diverted != diverted and not _inside_branch_envelope():
		active_diverted = diverted
		gate_pending = false
		queue_redraw()
	elif active_diverted != diverted:
		gate_pending = true
	elif gate_pending:
		gate_pending = false
	if not is_equal_approx(before, gate_pressure):
		_braid.queue_redraw()


func _request_gate(open: bool) -> void:
	diverted = open
	gate_pending = active_diverted != diverted and _inside_branch_envelope()
	if gate_pending:
		stage.hint_requested.emit("La compuerta queda preparada. El cambio de cauce espera a que salgas de debajo de la rama.")
	elif is_instance_valid(branch_body):
		stage.hint_requested.emit("Compuerta abierta: pasa agachado por el raudal." if diverted else "Compuerta cerrada: el tronco sigue por el remanso alto, con raíces donde descansar.")
	else:
		stage.hint_requested.emit("El desagüe lleva el tronco por el cauce inferior rápido." if diverted else "El desagüe se cerró. El tronco vuelve al cauce del remanso.")
	queue_redraw()


func _safe_branch_speed(hero: DiegoPlayer, loaded: bool, desired: float) -> float:
	if not is_instance_valid(branch_body) or not active_diverted or not loaded or hero.crouching or absf(desired) < 0.1:
		return desired
	var feet_x := hero.position.x - position.x
	var distance := low_branch.position.x - feet_x if desired > 0.0 else feet_x - low_branch.end.x
	if distance >= 0.0 and distance < BRANCH_BRAKE:
		if not _branch_hint:
			_branch_hint = true
			stage.hint_requested.emit("Rama baja delante. El tronco frena al acercarse: agáchate y mantén el peso en la punta para cruzarla.")
		# Frenado progresivo antes del obstáculo; la forma sólida permanece
		# y es can_stand() del jugador la que decide cuándo puede levantarse.
		desired = signf(desired) * minf(absf(desired), maxf(0.0, (distance - 60.0) * 3.2))
	elif distance < 0.0 and feet_x >= low_branch.position.x - 20.0 and feet_x <= low_branch.end.x + 20.0:
		desired = 0.0
	return desired


func _branch_lane(at: float) -> float:
	# Cota prácticamente constante durante todo el techo, con transiciones
	# amplias fuera de él. Distinguible por geometría, sin desplazamiento instantáneo.
	var fraction := smoothstep(0.05, 0.31, at) * (1.0 - smoothstep(0.69, 0.95, at))
	return fraction * channel_lane_offset


func _standing_on_refuge(hero: DiegoPlayer) -> bool:
	return is_instance_valid(refuge) and hero.is_on_floor() and absf(hero.position.y - position.y - refuge_rect.position.y) < 6.0 		and Rect2(refuge_rect.position - Vector2(6, 8), refuge_rect.size + Vector2(12, 8)).has_point(hero.position - position)


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		return
	if has_sluice and not _installed_vines:
		_installed_vines = true
		hero.swinging_vines.append_array(_sluice_vines)
	if is_zero_approx(speed) and absf(hero.position.x - (near_bank.x + far_bank.x) * 0.5) > 1600.0:
		return
	if has_sluice:
		_update_sluice(hero)
	if not _noticed and hero.position.x > near_bank.x - 250.0 and hero.position.x < far_bank.x + 250.0:
		_noticed = true
		stage.hint_requested.emit("Salta al tronco: camina a proa para acelerar; vuelve al centro para parar o carga la popa para volver.")
	var loaded := raft.carries(hero)
	_update_counterweight(hero, loaded, delta)
	var lean := clampf((hero.position.x - raft.position.x) / (raft.definition.width * 0.5), -1.0, 1.0) if loaded else 0.0
	if refuge_kind > 0:
		_read_launch(hero, loaded, delta)
	if refuge_kind > 0 and not _root_announced and hero.position.x > near_bank.x - 145.0 and hero.position.x < far_bank.x + 145.0:
		_root_announced = true
		stage.hint_requested.emit("REMANSO · Salta a la raíz si quieres mirar el cauce. Agáchate encima para acercar el tronco." if refuge_kind == 1 			else "RAUDAL · Carga la punta, toma la vía rápida y salta hacia la raíz antes del giro. Puedes seguir hasta el amarre si no saltas.")
	var old_depth := depth
	var old_rocking := rocking
	var old_speed := speed
	rocking = move_toward(rocking, lean, delta * 4.5)
	var desired := 0.0
	var travel_pixels := raft.definition.start_position.distance_to(raft.definition.end_position)
	if loaded:
		_hold = 0.0
		_recall = -1.0
		var weight := smoothstep(DEADBAND, 0.77, absf(rocking))
		# La parte útil empieza cerca del centro: no hay que andar al borde.
		if absf(rocking) > DEADBAND:
			desired = signf(rocking) * lerpf(103.0, 265.0, weight)
			if not _signalled_departure:
				_signalled_departure = true
				stage.hint_requested.emit("En la zona de raíces, carga mucho la punta para bajar al canal rápido, o poco para seguir el remanso.")
		_update_fork(rocking)
		if active_diverted and travel > 0.12 and travel < 0.88:
			fork = 2
			desired *= 1.33
		elif fork == 2:
			desired *= 1.24
		elif fork == 1:
			desired *= 0.87
	else:
		# Si Diego salta y vuelve a la cubierta no pierde lo ganado. Desde una
		# orilla firme puede atraer el tronco vacío en cualquiera de los sentidos.
		var called := _called_dock(hero)
		if called >= 0.0:
			_hold += delta
			if _hold >= BANK_WAIT:
				_recall = called
		else:
			_hold = 0.0
		if _recall >= 0.0:
			var distance := (_recall - travel) * travel_pixels
			desired = signf(distance) * minf(345.0, maxf(120.0, absf(distance) * 5.0))
			if absf(distance) < 6.0:
				travel = _recall
				_recall = -1.0
				desired = 0.0
				speed = 0.0
	if is_instance_valid(branch_body):
		var requested_lane := 78.0 if active_diverted else -54.0
		channel_lane_offset = move_toward(channel_lane_offset, requested_lane, delta * 124.0)
		# Si cambias la compuerta justo antes del techo, el barco espera a que
		# la cota se asiente en lugar de empujar los pies dentro de la raíz.
		var center := raft.position.x - position.x
		var front_distance := low_branch.position.x - center - raft.definition.width * 0.5 if desired > 0 else center - raft.definition.width * 0.5 - low_branch.end.x
		if absf(channel_lane_offset - requested_lane) > 10.0 and front_distance > -4.0 and front_distance < 96.0:
			desired = 0.0
	desired = _safe_branch_speed(hero, loaded, desired)
	var braking := absf(desired * crossing_speed_scale) < absf(speed) or desired * speed < 0.0
	# Aceleración limitada y arrastre: no hay avance con un reloj. La popa
	# se opone al movimiento antes de invertirlo. Frenar no disipa el salto.
	speed = move_toward(speed, desired * crossing_speed_scale, delta * (1380.0 if braking else 640.0))
	travel = clampf(travel + speed * delta / travel_pixels, 0.0, 1.0)
	if (travel <= 0.0 and speed < 0.0) or (travel >= 1.0 and speed > 0.0):
		speed = 0.0
	heading = signf(speed)
	var immersion := 11.0 + absf(rocking) * 24.0 if loaded else 0.0
	var lane_y := _lane_depth(travel, fork) if fork > 0 else 0.0
	if is_instance_valid(branch_body):
		lane_y = _branch_lane(travel)
	elif active_diverted:
		var fraction := clampf(inverse_lerp(0.06, 0.94, travel), 0.0, 1.0)
		lane_y = 68.0 * sin(fraction * PI)
	depth = move_toward(depth, immersion + lane_y, delta * 142.0)
	# El cuerpo físico y el dibujo comparten inclinación. Ángulos suaves
	# evitan arrastrar la cápsula por gravedad al soltar el mando.
	var pitch_limit := 0.055 if is_instance_valid(branch_body) else (0.08 if refuge_kind == 1 or is_instance_valid(landing_root) else 0.045)
	_trim_angle = move_toward(_trim_angle, rocking * pitch_limit, delta * 0.52)
	# Una sola transformación para el AnimatableBody2D; escribir posición y
	# giro en dos llamadas pierde el primer desplazamiento al sincronizar.
	var pose := raft.definition.start_position.lerp(raft.definition.end_position, travel) + Vector2(0, depth)
	raft.transform = Transform2D(_trim_angle, pose)
	_update_water_profile(immersion, delta)
	var host := stage.get_parent()
	var reduced: bool = hero.reduced_actor_motion or (is_instance_valid(host) and "settings" in host and is_instance_valid(host.settings) and host.settings.menu_reduced_motion)
	if not reduced:
		_surface_clock += delta
	_water_redraw -= delta
	# Retén el decorado a 10 Hz; si cambia la cota real lo suficiente
	# actualiza antes para que la superficie no atraviese la cubierta.
	if _water_redraw <= 0.0 or absf(depth - _drawn_depth) > 4.0 or absf(channel_lane_offset - _drawn_lane) > 4.0:
		_water_redraw = 0.10
		_drawn_depth = depth
		_drawn_lane = channel_lane_offset
		queue_redraw()
		if absf(speed) > 4.0:
			_braid.queue_redraw()
	if not is_equal_approx(old_depth, depth) or not is_equal_approx(old_rocking, rocking) or not is_equal_approx(old_speed, speed):
		_braid.queue_redraw()


func _read_launch(hero: DiegoPlayer, loaded: bool, delta: float) -> void:
	if _aimed_for_refuge and hero.is_on_floor():
		_aimed_for_refuge = false
		if _standing_on_refuge(hero):
			# Misma clave que el cruce original: el atajo acredita el tronco,
			# pero no vale dos veces si vuelves luego al amarre.
			var mastery := stage.get_node_or_null("Dominio")
			if mastery != null:
				mastery.call("mark_segment", StringName(name))
	if loaded:
		_aimed_for_refuge = false
		_launch_charge = move_toward(_launch_charge, 1.0 if fork == 2 and absf(speed) >= 222.0 else 0.0, delta * 4.5)
		_departure_speed = speed
	elif _was_carrying and hero.velocity.y < -80.0:
		var close_enough := absf(hero.position.x - position.x - refuge_rect.get_center().x) < 280.0
		_aimed_for_refuge = close_enough and (refuge_kind == 1 or _launch_charge > 0.55)
		if refuge_kind == 2 and _launch_charge > 0.55:
			# La velocidad heredada se limita a este salto; corregir rumbo
			# tiene prioridad. Nada compra un turbo en tierra ni sobre otro tronco.
			var direction := signf(_departure_speed)
			var heading_input := hero.controls.horizontal()
			if direction * heading_input > 0.32:
				var push := minf(105.0, absf(_departure_speed) * _launch_charge * 0.31)
				hero.velocity.x += direction * push
		_launch_charge = 0.0
	else:
		_launch_charge = 0.0
	_was_carrying = loaded


func _update_sluice(hero: DiegoPlayer) -> void:
	var near_shore := absf(hero.position.x - near_bank.x + 92.0) < 215.0 \
		or absf(hero.position.x - far_bank.x - 92.0) < 215.0
	if near_shore and not _sluice_hint:
		_sluice_hint = true
		stage.hint_requested.emit("COMPUERTA · Agáchate quieto sobre el contrapeso central del tronco; también puedes tirar de la liana desde las orillas." if is_instance_valid(branch_body)
			else "Liana del desagüe: salta y mantén arriba junto al nudo para desviar el agua. Vuelve a saltar para soltarla.")
	var grip := hero.attached_vine
	if not _sluice_vines.has(grip):
		_grip_latch = null
		return
	if _grip_latch == grip:
		return
	_grip_latch = grip
	_request_gate(not diverted)


func _called_dock(hero: DiegoPlayer) -> float:
	if (_standing_on_refuge(hero) or _on_resting_root(hero)) and hero.controls.held(&"crouch"):
		var rect := resting_root_rect if _on_resting_root(hero) else refuge_rect
		var center := rect.get_center().x - DOCK_PULL
		var goal := clampf(center / raft.definition.start_position.distance_to(raft.definition.end_position), 0.0, 1.0)
		return goal if absf(travel - goal) > 0.028 else -1.0
	if hero.is_on_floor():
		for i in hero.get_slide_collision_count():
			var collider := hero.get_slide_collision(i).get_collider()
			var shelf := rescue_roots.find(collider)
			if shelf >= 0:
				return float(shelf) if absf(travel - float(shelf)) > 0.02 else -1.0
	if not hero.is_on_floor() or absf(hero.position.y - 600.0) > 18.0:
		return -1.0
	if hero.position.x <= near_bank.x + 8.0 and hero.position.x >= near_bank.x - 190.0 and travel > 0.045:
		return 0.0
	if hero.position.x >= far_bank.x - 8.0 and hero.position.x <= far_bank.x + 190.0 and travel < 0.955:
		return 1.0
	return -1.0


func _fork_window() -> Vector2:
	if fork_count == 1:
		return Vector2(0.23, 0.77)
	return Vector2(0.18, 0.46) if travel < 0.50 else Vector2(0.54, 0.82)


func _update_fork(lean: float) -> void:
	var sector := _fork_window()
	if travel <= sector.x or travel >= sector.y:
		fork = 0
	else:
		var progress := inverse_lerp(sector.x, sector.y, travel)
		var approaching := progress < 0.46 if speed >= 0.0 else progress > 0.54
		# Antes de entrar hasta el centro de las raíces todavía se puede
		# corregir. En el giro, la vía queda fija hasta remontar la curva.
		if fork == 0 or approaching:
			if absf(lean) >= 0.54:
				fork = 2
			elif absf(lean) <= 0.47 or fork == 0:
				fork = 1


func _lane_depth(at: float, branch: int) -> float:
	var sector := _fork_window()
	var fraction := clampf(inverse_lerp(sector.x, sector.y, at), 0.0, 1.0)
	var height := sin(fraction * PI)
	return height * (31.0 if branch == 2 else -28.0)


func _update_water_profile(immersion: float, delta: float) -> void:
	var previous_load := _visual_load
	_visual_load = immersion
	var previous_amplitudes := Vector2(_display_amplitudes[0], _display_amplitudes[1])
	var previous_diverted := _display_diverted
	var span := far_bank.x - near_bank.x - 2.0 * DOCK_PULL
	# El remanso de cada curva conserva su silueta al pasar a la siguiente.
	var chosen := 0 if fork_count == 1 or travel < 0.50 else 1
	var target_amplitude := (-28.0 if fork == 1 else 31.0) if fork > 0 else 0.0
	if fork > 0:
		_display_amplitudes[chosen] = move_toward(_display_amplitudes[chosen], target_amplitude, delta * 150.0)
	_display_diverted = move_toward(_display_diverted, 1.0 if active_diverted else 0.0, delta * 3.5)
	var profile_pose := Vector3(travel, depth, _trim_angle)
	if profile_pose == _profile_pose and _profile_lane == channel_lane_offset and previous_load == immersion \
			and previous_amplitudes == Vector2(_display_amplitudes[0], _display_amplitudes[1]) and previous_diverted == _display_diverted and not _water_profile.is_empty():
		return
	_profile_pose = profile_pose
	_profile_lane = channel_lane_offset
	var half_width := raft.definition.width * 0.5
	# El casco debe cortar el agua a todas las cargas, incluyendo la
	# inclinación real: el canto más bajo nunca se hunde entero, ni vuela.
	var hull_line := clampf(MUD_LINE - immersion, maxf(14.0, absf(_trim_angle) * half_width + 8.0), MUD_LINE)
	var hull_surface := depth + hull_line
	# Muestras uniformes con extremos exactos, interpola el propio helper.
	var samples := PackedVector2Array()
	for i in 49:
		var t := float(i) / 48.0
		var lane := 0.0
		if is_instance_valid(branch_body):
			lane = _branch_lane(t)
		else:
			for curve in fork_count:
				var window := Vector2(0.23, 0.77) if fork_count == 1 else (Vector2(0.18, 0.46) if curve == 0 else Vector2(0.54, 0.82))
				if t > window.x and t < window.y:
					lane = sin(inverse_lerp(window.x, window.y, t) * PI) * _display_amplitudes[curve]
			if has_sluice:
				lane = lerpf(lane, 68.0 * sin(clampf(inverse_lerp(0.06, 0.94, t), 0.0, 1.0) * PI), _display_diverted)
		var hull_blend := 1.0 - smoothstep(half_width * 0.9, half_width + 120.0, absf(t - travel) * span)
		samples.append(Vector2(t, lerpf(MUD_LINE + lane, hull_surface, hull_blend)))
	_water_profile = samples


func _surface_y_at(local_x: float) -> float:
	return WATER_ART.profile_surface(local_x, far_bank.x - near_bank.x, DOCK_PULL, _water_profile)


func water_surface_at(stage_x: float) -> float:
	return position.y + _surface_y_at(stage_x - position.x)


func _on_respawn(at: Vector2) -> void:
	if at.x > far_bank.x:
		# Conserva la última posición si el cruce quedó atrás. Desde
		# cualquiera de las orillas se puede recuperar si hubo que volver.
		return
	if has_sluice:
		diverted = false
		active_diverted = false
		channel_lane_offset = -54.0
		gate_pending = false
		gate_pressure = 0.0
		_ballast_latch = false
		_branch_hint = false
		_grip_latch = null
		for vine in _sluice_vines:
			vine.reset_cycle()
		queue_redraw()
	travel = 0.0
	depth = 0.0
	rocking = 0.0
	heading = 0.0
	speed = 0.0
	fork = 0
	_hold = 0.0
	_recall = -1.0
	_was_carrying = false
	_aimed_for_refuge = false
	_launch_charge = 0.0
	_departure_speed = 0.0
	_root_announced = false
	_trim_angle = 0.0
	_display_amplitudes.fill(0.0)
	_display_diverted = 0.0
	_water_profile.clear()
	_update_water_profile(0.0, 0.0)
	queue_redraw()
	raft.reset_cycle()
	raft.transform = Transform2D(0.0, raft.definition.start_position)
	raft.reset_physics_interpolation()
	_braid.queue_redraw()


func _draw_braid(overlay: Node2D) -> void:
	var width: float = raft.definition.width
	# Las cinchas se dibujan en el transporte, no duplicarlas en la estela.
	for side in [-1.0, 1.0]:
		var station := Vector2(width * 0.33 * side, 4)
		var loaded := smoothstep(0.15, 0.66, rocking * side)
		overlay.draw_arc(station, 10.0, PI * 0.12, PI * 0.88, 14,
			Color("9a865c").lerp(Color("fff3c1"), loaded), lerpf(2.0, 4.5, loaded), true)
	if is_instance_valid(branch_body):
		var counter := Vector2(0.0, 19.0 + gate_pressure * 6.0)
		ART.prop(overlay, ART.ROPE_KNOT, counter + Vector2(0, -12.0), 24)
		overlay.draw_arc(counter, 15, PI * 0.18, PI * 0.82, 16, Color("d5c293"), 4, true)
		overlay.draw_line(counter - Vector2(19, 12), counter - Vector2(19, 12) + Vector2(0, 16 * gate_pressure), Color("edca8e"), 3.0, true)
	if refuge_kind == 2 and _launch_charge > 0.05:
		var front := Vector2(signf(speed) * width * 0.38, 6)
		for i in 3:
			var fade := _launch_charge * (0.7 - float(i) * 0.16)
			overlay.draw_arc(front + Vector2(-signf(speed) * (9.0 + i * 7.0), 0.0),
				12.0 + i * 3.0, PI * 0.13, PI * 0.87, 12, Color(0.82, 0.96, 0.64, fade), 2.4, true)
	if absf(speed) > 9.0:
		var local_x := raft.position.x - position.x
		var surface_y := _surface_y_at(local_x)
		overlay.draw_set_transform(Vector2.ZERO, -raft.rotation)
		WATER_ART.wake(overlay, Vector2(0.0, position.y + surface_y - raft.position.y), width, speed, _visual_load, _surface_clock)
		overlay.draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	var length := far_bank.x - near_bank.x
	WATER_ART.water_profile(self, length, DOCK_PULL, _water_profile, _surface_clock, speed)
	for x in [0.0, length]:
		if stage._authored_campaign:
			WATER_ART.bank_growth(self, Vector2(x, _surface_y_at(x)), 1.0 if is_zero_approx(x) else -1.0, stage.DEFINITION.level_number)
		else:
			for i in 3:
				var stalk := Vector2(x + (i - 1) * 13, _surface_y_at(x) + 9)
				draw_line(stalk, stalk + Vector2((i - 1) * 8, -39.0 + i * 6), Color("9bba79"), 3.0, true)
	if has_sluice:
		_draw_sluice(length)
	for side: int in [-1, 1]:
		var bank_foot := Vector2(-14.0 if side < 0 else length + 14.0, -15.0)
		var hook := to_local(raft.to_global(Vector2(side * raft.definition.width * 0.5, 9.0)))
		var tied := travel < 0.012 if side < 0 else travel > 0.988
		var dock_x := DOCK_PULL if side < 0 else length - DOCK_PULL
		tied = tied and absf(raft.position.x - position.x - dock_x) < 22.0
		WATER_ART.mooring(self, bank_foot, -float(side), hook, tied and absf(speed) < 15.0)
	if refuge_kind > 0:
		var water_at := _surface_y_at(refuge_rect.get_center().x)
		WATER_ART.root_arch(self, refuge_rect, water_at, 0)
	if landing_root_rect.has_area():
		WATER_ART.root_arch(self, landing_root_rect, _surface_y_at(landing_root_rect.get_center().x), 1)
	for rect in rescue_rects:
		WATER_ART.root(self, rect, 2)
	if resting_root_rect.has_area():
		WATER_ART.root_arch(self, resting_root_rect, _surface_y_at(resting_root_rect.get_center().x), 0)
	if exit_root_rect.has_area():
		WATER_ART.root_arch(self, exit_root_rect, _surface_y_at(exit_root_rect.get_center().x), 1)
	if low_branch.has_area():
		WATER_ART.low_branch(self, low_branch)
		var span := far_bank.x - near_bank.x
		WATER_ART.sluice(self, Vector2(span * 0.5, -103.0), Vector2(span * 0.5, lerpf(-12.0, 22.0, gate_pressure)),
			inverse_lerp(-54.0, 78.0, channel_lane_offset), gate_pressure)
	# En el raudal de dos cotas las raíces nuevas ya son mecanismos reales.
	# No superponer los falsos islotes decorativos del prototipo anterior.
	if is_instance_valid(branch_body):
		return
	for i in fork_count:
		var x := lerpf(DOCK_PULL, length - DOCK_PULL, 0.50 if fork_count == 1 else 0.32 + i * 0.36)
		for side in ([] if stage._authored_campaign else [-1.0, 1.0]):
			# Solo el laboratorio antiguo conserva el marcador esquemático.
			# La campaña pinta espuma bajo el agua, no madera sin colisión.
			var foot := Vector2(x + side * 72.0, MUD_LINE + 22.0)
			var elbow := Vector2(x + side * 31.0, MUD_LINE + 3.0 - 4.0 * side)
			var knee := Vector2(x + side * 19.0, MUD_LINE - 22.0 + side * 5.0)
			var root_patch := PackedVector2Array([foot + Vector2(side * 9.0, 1), elbow + Vector2(side * 4.0, -8),
				knee + Vector2(-side * 3.0, -4), knee + Vector2(-side * 18.0, 2),
				elbow + Vector2(-side * 16.0, 10.0), foot + Vector2(-side * 8.0, 8.0)])
			ART.facet(self, root_patch, Rect2(x - 86, MUD_LINE - 28, 172, 61), ART.MANGROVE,
				Color("9a915f"), Color("34483a"))
			draw_polyline(PackedVector2Array([knee, elbow, foot]), Color("a3ac6985"), 2.0, true)
		for strand in 4:
			var y := _surface_y_at(x) + 23.0 + strand * 12.0
			var shift := 8.0 * cos(float(strand) * 2.11 + float(i))
			var first := Vector2(x - 69 + shift, y - 2)
			var middle := Vector2(x - 32 + shift * 0.6, y + 3)
			var end := Vector2(x + 2 + shift, y + 6)
			draw_polyline(PackedVector2Array([first, middle, end]), Color("9bb9a24b"), 1.6, true)
			draw_line(Vector2(x + 29.0, y + 9), Vector2(x + 58.0 + shift * 0.4, y + 4), Color("9bb9a24b"), 1.25, true)


func _draw_sluice(length: float) -> void:
	var color := Color("a8d7bf") if active_diverted else Color("789a83")
	var flow := PackedVector2Array()
	for i in 19:
		var ratio := float(i) / 18.0
		var x := 50.0 + ratio * (length - 100.0)
		var surface := _surface_y_at(x)
		flow.append(Vector2(x, surface + 16.0))
	# Solo espuma en trazos cortos, separados y tenues, sin barra que
	# confunda el perfil del agua con un riel transitable.
	for i in range(1, flow.size() - 1, 2):
		var curl := flow[i] + Vector2(0, sin(float(i) * 1.55) * 8.0)
		var end := curl.lerp(flow[i + 1], 0.52)
		draw_line(curl, end, Color(color, 0.64 if active_diverted else 0.35), 2.25 if active_diverted else 1.2, true)
		if active_diverted:
			draw_line(curl + Vector2(-9.0, 6.0), curl + Vector2(11.0, 7.0), Color("bbd9b677"), 1.5, true)
	for side in [0, 1]:
		var x := -92.0 if side == 0 else length + 92.0
		var anchor := Vector2(x, -241.0)
		WATER_ART.anchor_vine(self, anchor, -1.0 if side == 0 else 1.0)
		var pulley := Vector2(x, -71.0)
		draw_arc(pulley, 16, -PI * 0.9, PI * 0.89, 15, color, 5.2, true)
		draw_line(pulley + Vector2(0, 16), Vector2(x, MUD_LINE + 18.0), Color("ac9c6e"), 6, true)
		draw_rect(Rect2(x - 14, MUD_LINE + (17.0 if diverted else -4.0), 28.0, 14.0), color)
