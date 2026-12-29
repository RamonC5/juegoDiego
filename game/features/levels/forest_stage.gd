class_name ForestStage
extends Node2D
## Construye el nivel desde sus datos y emite hechos; boot gestiona UI y progreso.

const BIG_FAUNA := preload("res://game/features/enemies/fauna/big_encounter_plan.gd")

signal hint_requested(text: String)
signal counts_changed(leaves: int, crystals: int)
signal keys_changed(collected: int, required: int)
signal checkpoint_reached
signal biome_respawned(at: Vector2)
signal level_completed(level_id: String, result: Dictionary)

var DEFINITION: ForestLevelDefinition = preload("res://game/data/worlds/world_01/level_01.tres")
const PROPS: Texture2D = preload("res://game/assets/textures/environments/bosque_esmeralda/forest_props_v001.png")

const FOREST_HINTS: Dictionary = {
	350: "Consigue tres llaves de ramas para abrir la salida. Salta encima de Terrón para eliminarlo; tocarlo de lado hace daño.",
	950: "Toca para coger el barril. Otro toque lo lanza en la dirección que miras.",
	1490: "Las hojas dibujan el salto sobre el hueco. Puedes caminar o correr.",
	2240: "Las tres llaves están repartidas por las tres rutas del bosque. Los cristales son opcionales. Más adelante practicarás con una piña.",
	2460: "EL PUENTE DE RAÍCES · Toca para coger la piña. Mira a la diana y toca otra vez para lanzar.",
	3330: "Repite el lanzamiento a la segunda diana para abrir el puente hacia las rutas del bosque.",
	4380: "Combina saltos y pisotones. Los enemigos te perseguirán al verte, también desde las plataformas.",
	5350: "La vasija del bosque se puede recoger y lanzar. Se rompe al impactar y vuelve a su puesto.",
	5450: "TRONCOS VIAJEROS · Salta sobre el tronco y suelta el arrastre: te llevará. Si caes, vuelve a probar desde el suelo.",
	7150: "RAÍCES · DOS MARCAS: activa DIANA 1 en la repisa y DIANA 2 en el suelo. Cada una tiene su piña. Al abrir el paso podrás regresar.",
	25000: "LIANAS: salta para agarrarte a un nudo móvil. Balancea con el arrastre y vuelve a saltar hacia la siguiente.",
	6250: "El segundo tronco sube y baja. Espera abajo, sube y salta a la repisa alta. Más adelante combinarás este viaje con dianas.",
}

var sand_texture: Texture2D
var ferry_decks: bool = false
var player: DiegoPlayer
var forest_ride_mount: ForestRideMount
var collection_progress: CollectionProgress
var fragments: Array[ForestFragment] = []
var firefly: ForestFirefly
var leaves: int = 0
var crystals: int = 0
var total_leaves: int = 0
var total_crystals: int = 0
var defeated_enemies: int = 0
var checkpoint_active: bool = false
var checkpoint_beacons: Array[Sprite2D] = []
var checkpoint_sensors: Array[Area2D] = []

var active_checkpoint_index: int = -1
var completed: bool = false
var seconds: float = 0.0
var enemies: Array[ForestEnemy] = []
var collectibles: Array[ForestCollectible] = []
var level_keys: Array[LevelKey] = []
var collected_keys: Array[int] = []
var exit_door: KeyExitDoor
var bridges: Array[RootBridge] = []
var throw_targets: Array[ForestThrowTarget] = []
var pine_stations: Array[ThrowableObject] = []
var _mechanism_ammo: Dictionary = {}
var object_stations: Array[ThrowableObject] = []
var activated_mechanisms: Array[StringName] = []
## Copia consolidada del tramo anterior: no depende de que el collider siga abierto.
var _checkpoint_mechanisms: Array[StringName] = []
var moving_platforms: Array[ForestMovingPlatform] = []
var root_gates: Array[ForestRootGate] = []
var vine_crossings: Array[ForestVineCrossing] = []
var spring_pads: Array[ForestSpringPad] = []
var secret_grove: ForestSecretGrove
var secret_totem: ForestSecretTotem
var canopy_secret: ForestCanopySecret
var _activity_seconds: float = 0.0
var _platform_hints_shown: Array[StringName] = []
var respawn_position: Vector2 = DEFINITION.spawn
var _hints_passed: Dictionary = {}
var _route_hints: Dictionary = {}
## Derrotas posteriores al farol por índice de origen; las instancias pueden haberse liberado.
var _defeated_since_checkpoint: Array[int] = []
var _throw_hint_target: ForestThrowTarget
var _throw_hint_seconds: float = 0.0
var _miss_hints_shown: Array[StringName] = []


var route_pacing: RoutePacing
var original_definition: ForestLevelDefinition
var _authored_campaign := false
var _checkpoints_for_attempt: Array[Vector2] = []


func apply_route_pacing() -> void:
	var campaign_encounters := EnemyEncounters.is_authored_adventure(DEFINITION)
	_authored_campaign = campaign_encounters
	route_pacing = RoutePacing.for_level(DEFINITION.level_id)
	if not route_pacing.bands.is_empty():
		original_definition = DEFINITION
		DEFINITION = route_pacing.compact(original_definition)
	if campaign_encounters:
		DEFINITION = EnemyEncounters.populate(DEFINITION, route_pacing)
		DEFINITION = BiomeFauna.populate(DEFINITION, route_pacing)
		# La última raíz sigue siendo un reto de sus mismas dos dianas.
		# En 1-2/1-3 terminaba a solo 30 px de la meta: dejar claro
		# independiente delante del nuevo cierre sin mover llaves ni dianas.
		if DEFINITION.level_id in ["world_01_level_02", "world_01_level_03"]:
			var separated := DEFINITION.duplicate() as ForestLevelDefinition
			var gates: Array[ForestRootGateDefinition] = []
			for gate in DEFINITION.root_gates:
				if gate.gate_id in [&"copas_porton_15", &"raices_porton_15"]:
					var moved := gate.duplicate() as ForestRootGateDefinition
					moved.position.x = DEFINITION.goal.x - 350.0
					gates.append(moved)
				else:
					gates.append(gate)
			separated.root_gates = gates
			DEFINITION = separated
	if OS.has_feature("android") and original_definition != null:
		print("SUPER_DIEGO_PACE_READY level=%s goal=%d" % [DEFINITION.level_id, int(DEFINITION.goal.x)])


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	respawn_position = DEFINITION.spawn
	# La ruta ya está compactada: las posiciones de estos avisos no se
	# recalculan en cada paso físico.
	_route_hints = DEFINITION.route_hints if not DEFINITION.route_hints.is_empty() else (
		route_pacing.map_hints(FOREST_HINTS) if original_definition != null else FOREST_HINTS)
	if _authored_campaign and DEFINITION.checkpoints.size() == 3:
		# Los claros siguen protegiendo la orilla y el terreno aunque no
		# guarden. Si el último queda al borde de la meta (Volcán), el
		# central hace de segundo guardado para dejar un tramo final real.
		var last := DEFINITION.checkpoints[2]
		var second := last if inverse_lerp(DEFINITION.spawn.x, DEFINITION.goal.x, last.x) <= 0.84 else DEFINITION.checkpoints[1]
		_checkpoints_for_attempt.assign([DEFINITION.checkpoints[0], second])
	for section in DEFINITION.ground_sections:
		_add_ground_with_tunnel(section)
	for section in DEFINITION.raised_platforms:
		_add_platform(section, false)
	for section in DEFINITION.recovery_platforms:
		_add_platform(section, true)
	for x in [-40.0, DEFINITION.width + 40.0]:
		_add_platform(Rect2(x - 40, -600, 80, 2000), true, false)
	_build_scenery()
	preload("res://game/features/levels/route_choices.gd").install(self)
	if not _authored_campaign:
		_build_collectibles()
	_build_keys()
	_build_markers()
	_build_bridges()
	_build_root_gates()
	_build_moving_platforms()
	_build_vine_crossings()
	for at in DEFINITION.spring_positions:
		var spring := ForestSpringPad.new()
		spring.position = at
		add_child(spring)
		spring_pads.append(spring)
	_build_secret()
	_install_route_dynamics()
	if _authored_campaign:
		load("res://game/features/levels/biomes/campaign_rhythm.gd").install(self)
		_build_campaign_collectibles()
	_build_collection_rewards()
	for spec in DEFINITION.object_spawns:
		var object := ThrowableObject.new()
		object.definition = ThrowableCatalog.DEFINITIONS[int(spec.z)]
		object.position = Vector2(spec.x, spec.y)
		object.respawn_delay = 4.0
		object.recovery_bounds = Rect2(-100, -400, DEFINITION.width + 200, 1500)
		add_child(object)
		object_stations.append(object)


func _load_ride_mount_appearance() -> void:
	# Los niveles restantes y las arenas no cargan las texturas ni las voces.
	var feed: Node2D = load("res://game/features/mount/ride_feeding.gd").new()
	feed.name = "AlimentacionMontura"
	feed.crouch_drop = 34.0
	forest_ride_mount.add_child(feed)
	var art: Node2D = load("res://game/features/companions/forest_mount_visual.gd").new()
	art.name = "ExploradorDelBosque"
	art.mount = forest_ride_mount
	art.feeding = feed
	art.candidate = player
	forest_ride_mount.attach_visual(art)
	forest_ride_mount.mouth_offset = Vector2(34.0, -108.0)
	var voice: Node2D = load("res://game/features/companions/forest_mount_voice.gd").new()
	voice.name = "VozDeDiegoMontado"
	forest_ride_mount.add_child(voice)
	forest_ride_mount.voice_cue.connect(voice.say)
	forest_ride_mount.dismounted.connect(func(_rider: DiegoPlayer): voice.clear())
	forest_ride_mount.try_eat = func(hero: DiegoPlayer, mouth: Vector2, facing: float) -> bool:
		var bit: bool = feed.try_eat(hero, mouth, facing)
		if bit:
			art.bite()
		return bit
	forest_ride_mount.tick_food = feed.tick
	forest_ride_mount.cancel_food = feed.cancel
	forest_ride_mount.reset_food = feed.reset
	feed.swallowed.connect(art.swallow)


## Llamado solo desde arenas. Los dos puestos históricos mantienen su posición.
func _build_boss_supplies(left: Vector2, right: Vector2, delay: float, bounds: Rect2) -> void:
	delay = minf(delay, 1.7)
	var basic: ThrowableDefinition = ThrowableCatalog.DEFINITIONS[2]
	for at in [left, right]:
		pine_stations.append(_add_boss_ammo(basic, at, delay, bounds))
	# Dos opciones seguidas de tiro cerca del punto débil, incluso sin hojas.
	object_stations.append(_add_boss_ammo(basic, Vector2(854, right.y), delay, bounds))
	# Sobre suelo abierto, fuera de las rocas y separados para poder elegir al recoger.
	var reward_x: Array[float] = [113.0, 452.0, 537.0]
	for number in range(1, BossArsenal.THRESHOLDS.size() + 1):
		if not BossArsenal.unlocked(collection_progress, DEFINITION.world_id, number):
			continue
		var reward := BossArsenal.definition_for(DEFINITION.world_id, number)
		object_stations.append(_add_boss_ammo(reward, Vector2(reward_x[number - 1], right.y), delay, bounds))


func _add_boss_ammo(definition: ThrowableDefinition, at: Vector2, delay: float, bounds: Rect2) -> ThrowableObject:
	var object := ThrowableObject.new()
	object.definition = definition
	object.position = at
	object.respawn_delay = delay
	object.recovery_bounds = bounds
	add_child(object)
	return object


func _reset_boss_supplies() -> void:
	for object in pine_stations + object_stations:
		object.reset_to_spawn()


func start(hero: DiegoPlayer) -> void:
	player = hero
	player.fall_limit_y = 980.0
	player.position = DEFINITION.spawn
	if is_instance_valid(exit_door) and exit_door.campaign_rules:
		exit_door.attach_player(hero)
		hero.exit_gate = exit_door
	if _authored_campaign and DEFINITION.level_id == "world_01_level_02":
		forest_ride_mount = ForestRideMount.new()
		forest_ride_mount.name = "ForestRideMount"
		forest_ride_mount.position = ForestRideMount.START
		add_child(forest_ride_mount)
		forest_ride_mount.attach_candidate(hero)
		forest_ride_mount.hint_requested.connect(func(text: String): hint_requested.emit(text))
		biome_respawned.connect(forest_ride_mount.reset_for_respawn)
		_load_ride_mount_appearance()
	if is_instance_valid(firefly):
		firefly.hero = hero
		firefly._refresh()
		player.jumped.connect(func():
			if player.jumps_used == 2:
				firefly.celebrate()
		)
	if is_instance_valid(secret_grove):
		secret_grove.hero = hero
	if is_instance_valid(secret_totem):
		secret_totem.hero = hero
	if is_instance_valid(canopy_secret):
		canopy_secret.attach_player(hero)
	player.object_released.connect(_on_object_released)
	if DEFINITION.world_id == "world_02" and DEFINITION.level_number <= 3:
		load("res://game/features/enemies/fauna/coral_fauna_layout.gd").prepare(self)
	if _authored_campaign:
		if DEFINITION.world_id == "world_06" and DEFINITION.level_number in [1, 2, 3]:
			load("res://game/features/enemies/fauna/swamp_fauna_plan.gd").prepare(self)
		load("res://game/features/enemies/fauna/journey_encounters.gd").prepare(self)
		if DEFINITION.world_id == "world_03" and DEFINITION.level_number in [1, 2, 3]:
			load("res://game/features/enemies/fauna/ruins_fauna_plan.gd").prepare(self)
		if DEFINITION.world_id == "world_05" and DEFINITION.level_number in [1, 2, 3]:
			load("res://game/features/enemies/fauna/crystal_fauna_plan.gd").prepare(self)
		BIG_FAUNA.prepare(self)
		load("res://game/features/levels/independent_route_fauna.gd").prepare(self)
	for crossing in vine_crossings:
		crossing.attach_player(hero)
	for index in DEFINITION.enemy_spawns.size():
		enemies.append(_spawn_enemy(index))
	_update_activity()
	if OS.has_feature("android") and OS.is_debug_build():
		var visible_art: int = 0
		for enemy in enemies:
			if enemy.has_visible_art():
				visible_art += 1
		print("SALTO_FOREST_READY level=%s enemies=%d art=%d" % [DEFINITION.level_id, enemies.size(), visible_art])
		if DEFINITION.world_id == "world_01" and DEFINITION.level_number <= 3:
			var heights: Array[int] = []
			for enemy in enemies:
				var value := roundi(enemy._height)
				if not heights.has(value):
					heights.append(value)
			heights.sort()
			if not heights.is_empty():
				print("SUPER_DIEGO_FOREST_BODIES level=%s distinct=%d min=%d max=%d" % [
					DEFINITION.level_id, heights.size(), heights.front(), heights.back()])


func _spawn_enemy(index: int) -> ForestEnemy:
	var spec: Vector4 = DEFINITION.enemy_spawns[index]
	var kind: String = DEFINITION.enemy_kinds[index]
	var design := BiomeFauna.profile(kind)
	var enemy: ForestEnemy
	if design.is_empty():
		enemy = ForestEnemy.new()
	else:
		var is_coral := DEFINITION.world_id == "world_02" and DEFINITION.level_number <= 3
		var native: BiomeEnemy
		if _authored_campaign and DEFINITION.world_id == "world_07" and DEFINITION.level_number in [1, 2, 3]:
			native = load("res://game/features/enemies/fauna/sky_enemy.gd").new()
			native.design = load("res://game/features/enemies/fauna/sky_fauna_plan.gd").profile(self, index,
				BIG_FAUNA.profile(self, index, design))
		elif _authored_campaign and DEFINITION.world_id == "world_05" and DEFINITION.level_number in [1, 2, 3]:
			native = load("res://game/features/enemies/fauna/crystal_enemy.gd").new()
			native.design = load("res://game/features/enemies/fauna/crystal_fauna_plan.gd").profile(self, index,
				BIG_FAUNA.profile(self, index, design))
		elif _authored_campaign and DEFINITION.world_id == "world_06" and DEFINITION.level_number in [1, 2, 3]:
			native = load("res://game/features/enemies/fauna/swamp_enemy.gd").new()
			native.design = load("res://game/features/enemies/fauna/swamp_fauna_plan.gd").profile(self, index,
				BIG_FAUNA.profile(self, index, design))
		elif _authored_campaign and DEFINITION.world_id == "world_04" and DEFINITION.level_number in [1, 2, 3]:
			native = load("res://game/features/enemies/fauna/ice_enemy.gd").new()
			native.design = BIG_FAUNA.profile(self, index, design)
		elif _authored_campaign and DEFINITION.world_id == "world_08" and DEFINITION.level_number in [1, 2, 3]:
			native = load("res://game/features/enemies/fauna/volcan_enemy.gd").new()
			native.design = BIG_FAUNA.profile(self, index, design)
		elif _authored_campaign and DEFINITION.world_id == "world_03" and DEFINITION.level_number in [1, 2, 3]:
			native = load("res://game/features/enemies/fauna/ruins_enemy.gd").new()
			native.design = load("res://game/features/enemies/fauna/ruins_fauna_plan.gd").profile(self, index,
				BIG_FAUNA.profile(self, index, design))
		else:
			native = load("res://game/features/enemies/fauna/coral_enemy.gd").new() if is_coral else BiomeEnemy.new()
			native.design = BIG_FAUNA.profile(self, index, design)
		enemy = native
	enemy.spawn_index = index
	enemy.position = Vector2(spec.x, spec.y)
	enemy.patrol = Vector2(spec.z, spec.w)
	enemy.kind = DEFINITION.enemy_kinds[index]
	enemy.player = player
	enemy.pursuit_bounds = Vector2(60.0, DEFINITION.width - 60.0)
	var safe_clearings := authored_rest_positions() if _authored_campaign else checkpoint_positions()
	enemy.sanctuaries = safe_clearings.duplicate()
	enemy.sanctuaries.push_front(DEFINITION.spawn)
	var expansion: Dictionary = get_meta(&"campaign_expansion_v4",{})
	for at: Vector2 in expansion.get("checkpoint_positions",[]) + expansion.get("rest",[]):
		if not enemy.sanctuaries.has(at):
			enemy.sanctuaries.append(at)
	if not enemy.is_flyer():
		_set_enemy_support(enemy, spec)
		var explicit: Rect2 = get_meta(&"campaign_expansion_enemy_supports",{}).get(index,Rect2())
		if explicit.has_area():
			var margin:=enemy.ground_edge_margin()
			var bounds:=Vector2(explicit.position.x+margin,explicit.end.x-margin)
			if bounds.x<=bounds.y:
				enemy.movement_bounds=bounds
				enemy.patrol=Vector2(clampf(spec.z,bounds.x,bounds.y),clampf(spec.w,bounds.x,bounds.y))
				enemy.platform_guard=true
				enemy.pursuit_bounds=bounds
	if _authored_campaign and absf(spec.y - DEFINITION.goal.y) <= 120.0 and spec.x > DEFINITION.goal.x - 1800.0:
		var concrete_design: Dictionary = (enemy as BiomeEnemy).design if enemy is BiomeEnemy else design
		_reserve_gate_approach(enemy, spec, concrete_design)
	if has_meta(&"campaign_fork_fauna_slots_v2"):
		load("res://game/features/levels/independent_route_fauna.gd").configure(self, enemy, index)
	enemy.defeated.connect(_on_enemy_defeated)
	add_child(enemy)
	return enemy


## Limitar territorio real de las últimas patrullas, no la salud del
## jugador. La última aproximación queda fuera del alcance de sus ataques,
## incluso de la avellana que rueda: mantiene la posición de aparición, el
## resto del combate y la ruta para volver a buscar una llave.
func _reserve_gate_approach(enemy: ForestEnemy, spec: Vector4, design: Dictionary) -> void:
	var range_px := maxf(105.0, float(design.get("reach", 100.0)))
	if str(design.get("attack", "")) == "nut":
		range_px = maxf(range_px, 195.0 * 1.6 + 25.0)
	elif str(design.get("attack", "")) == "banana":
		range_px = maxf(range_px, 265.0 * 1.55 + 25.0)
	elif str(design.get("attack", "")) in ["gust", "volley", "shards", "puff"]:
		range_px = maxf(range_px, 250.0)
	# Zona de terminal: el borde exterior (x_meta-200) más margen físico.
	var limit := maxf(spec.x, DEFINITION.goal.x - 200.0 - range_px - 50.0)
	var potential_right := maxf(enemy.patrol.y,
		minf(enemy.pursuit_bounds.y, spec.x + ForestEnemy.CHASE_LEASH))
	if potential_right <= limit:
		return
	enemy.patrol.y = maxf(enemy.patrol.x, minf(enemy.patrol.y, limit))
	enemy.pursuit_bounds.y = minf(enemy.pursuit_bounds.y, limit)
	enemy.movement_bounds.y = minf(enemy.movement_bounds.y, limit)


func _set_enemy_support(enemy: ForestEnemy, spec: Vector4) -> void:
	var margin := enemy.ground_edge_margin()
	for rect in DEFINITION.raised_platforms:
		if absf(spec.y - rect.position.y) < 2.0 and spec.x >= rect.position.x and spec.x <= rect.end.x:
			enemy.platform_guard = true
			enemy.movement_bounds = Vector2(rect.position.x + margin, rect.end.x - margin)
			enemy.patrol = Vector2(maxf(spec.z, enemy.movement_bounds.x), minf(spec.w, enemy.movement_bounds.y))
			return
	for rect in DEFINITION.ground_sections:
		if absf(spec.y - rect.position.y) < 2.0 and spec.x >= rect.position.x and spec.x <= rect.end.x:
			enemy.movement_bounds = Vector2(maxf(rect.position.x + margin, spec.x - 950.0), minf(rect.end.x - margin, spec.x + 950.0))
			return


func _native_node(script_name: String) -> Node:
	if script_name.is_empty():
		return null
	var script: GDScript = load("res://game/features/levels/biomes/" + script_name + ".gd")
	return script.new() if script != null and script.can_instantiate() else null


func _new_transport(visual_only: bool = false) -> ForestMovingPlatform:
	var world := DEFINITION.world_id
	if DEFINITION.level_number not in [1, 2, 3]:
		return ForestMovingPlatform.new()
	var name := ""
	if world in ["world_02", "world_03", "world_05", "world_06"]:
		name = "working_transport"
	elif world in ["world_04", "world_07", "world_08"]:
		name = "highland_transport"
	if not name.is_empty():
		var transport := _native_node(name) as ForestMovingPlatform
		if transport != null:
			transport.set("stage", self)
			if visual_only and transport.get("visual_only") != null:
				transport.set("visual_only", true)
			return transport
	return ForestMovingPlatform.new()


func _build_root_gates() -> void:
	for definition in DEFINITION.root_gates:
		var script_name: String = {"world_03": "sun_gate", "world_05": "crystal_gate"}.get(DEFINITION.world_id, "")
		var natural_passage := (
			_authored_campaign and DEFINITION.world_id == "world_01"
			and definition.gate_id in [&"raices_04", &"raices_06",
				&"copas_porton_01", &"copas_porton_07", &"copas_porton_11",
				&"raices_porton_02", &"raices_porton_07", &"raices_porton_12"]
		)
		if natural_passage:
			script_name = "forest_rhythm_passage"
		var gate := _native_node(script_name) as ForestRootGate
		if gate == null:
			gate = ForestRootGate.new()
		gate.definition = definition
		# La última raíz puede cruzar la puerta. Se ve ante el tablero y detrás de las tres ranuras.
		if DEFINITION.world_id == "world_01" and absf(definition.position.x - DEFINITION.goal.x) < 160.0:
			gate.z_index = -2
		add_child(gate)
		root_gates.append(gate)
		# La definición y los identificadores siguen en su tramo de autoría.
		# Una bifurcación física no crea dianas ni puestos de piña invisibles.
		if natural_passage and gate.has_meta(&"forest_rhythm_passage"):
			continue
		for station in definition.stations:
			_build_mechanism_station(station, false)


func _build_bridges() -> void:
	for definition in DEFINITION.bridges:
		var script_name: String = {"world_05": "crystal_bridge", "world_06": "swamp_bridge"}.get(DEFINITION.world_id, "")
		var bridge := _native_node(script_name) as RootBridge
		if bridge == null:
			bridge = RootBridge.new()
		bridge.definition = definition
		bridge.opened.connect(_on_bridge_opened)
		add_child(bridge)
		bridges.append(bridge)
		_build_mechanism_station(definition, true)


func _build_mechanism_station(definition: RootBridgeDefinition, show_connection: bool) -> void:
	var script_name: String = {"world_03": "sun_gate_station", "world_05": "crystal_gate_station",
		"world_06": "swamp_bridge_station"}.get(DEFINITION.world_id, "")
	var target := _native_node(script_name) as ForestThrowTarget
	if target == null:
		target = ForestThrowTarget.new()
	else:
		target.set("stage", self)
	target.definition = definition
	target.show_connection = show_connection
	target.activated.connect(_on_mechanism_activated)
	add_child(target)
	throw_targets.append(target)
	if not script_name.is_empty():
		# Los puzles del resto de mundos conservan el ID, no la diana ni la piña.
		return
	var pine := ThrowableObject.new()
	pine.definition = ThrowableCatalog.DEFINITIONS[2]
	pine.position = definition.pine_position
	pine.respawn_delay = 4.0
	pine.recovery_bounds = definition.recovery_bounds
	add_child(pine)
	pine_stations.append(pine)
	_mechanism_ammo[definition.mechanism_id] = pine


func _build_moving_platforms() -> void:
	for definition in DEFINITION.moving_platforms:
		# En los troncos flotantes del Pantano ya se leen el canal, el
		# amarre y la estela del desplazamiento. No dibujar una vía rígida
		# que parezca otro apoyo horizontal bajo el jugador.
		var swamp_ferry := _authored_campaign and DEFINITION.world_id == "world_06" \
			and DEFINITION.level_number in [1, 2, 3] and String(definition.platform_id).begins_with("pantano_") \
			and is_equal_approx(definition.start_position.y, definition.end_position.y)
		if not swamp_ferry:
			var route := Line2D.new()
			route.points = PackedVector2Array([definition.start_position + Vector2(0, 38), definition.end_position + Vector2(0, 38)])
			route.width = 3.0
			route.default_color = Color("d1c39b")
			route.z_index = -3
			add_child(route)
		var platform := _new_transport()
		platform.definition = definition
		platform.is_ferry = ferry_decks
		add_child(platform)
		moving_platforms.append(platform)


func _build_vine_crossings() -> void:
	for origin in DEFINITION.vine_crossings:
		var crossing := ForestVineCrossing.new()
		crossing.position = origin
		crossing.fell.connect(_on_vine_fall.bind(crossing))
		add_child(crossing)
		vine_crossings.append(crossing)


func _build_secret() -> void:
	if DEFINITION.canopy_secret.x >= 0.0:
		canopy_secret = ForestCanopySecret.new()
		canopy_secret.position = DEFINITION.canopy_secret
		canopy_secret.bonus_collected.connect(_on_secret_life_collected)
		canopy_secret.hint_requested.connect(func(text: String): hint_requested.emit(text))
		add_child(canopy_secret)
		for at in ForestCanopySecret.leaf_positions():
			_add_collectible(DEFINITION.canopy_secret + at)
	if DEFINITION.secret_grove.x < 0.0:
		return
	secret_grove = ForestSecretGrove.new()
	secret_grove.position = DEFINITION.secret_grove
	secret_grove.bonus_collected.connect(_on_secret_life_collected)
	add_child(secret_grove)
	# Tótem a la izquierda, sobre suelo firme. Es decorativo, sin colisiones.
	secret_totem = ForestSecretTotem.new()
	secret_totem.world_id = DEFINITION.world_id
	secret_totem.position = DEFINITION.secret_grove + Vector2(-180, 0)
	add_child(secret_totem)
	# Hojarasca sobre la trampilla y un rastro inferior hacia el extremo oeste.
	for x in [-83.0, 0.0, 83.0]:
		var bush: Sprite2D = _prop(1, DEFINITION.secret_grove + Vector2(x, 5), 89.0, 3)
		bush.modulate = Color(0.69, 0.88, 0.63, 0.90)
	for index in 17:
		var local_x: float = ForestSecretGrove.CAVE_LEFT + 75.0 + index * 105.0
		var bush: Sprite2D = _prop(1, DEFINITION.secret_grove + Vector2(local_x, 486), 58.0 + (index % 3) * 9.0, -1)
		bush.modulate = Color(0.70, 0.86, 0.72, 0.90)
	for index in 9:
		_add_collectible(DEFINITION.secret_grove + Vector2(-1170.0 + index * 145.0, 426.0))


func _on_secret_life_collected() -> void:
	if is_instance_valid(player) and player.gain_bonus_heart():
		hint_requested.emit("¡Brote de vida! Ahora tienes cuatro corazones de energía durante este intento.")


func _on_vine_fall(crossing: ForestVineCrossing) -> void:
	if player.dead or completed:
		return
	# La caída cuesta energía; si es mortal, boot realiza la reaparición habitual.
	player.release_vine_on_failure()
	player.take_damage(crossing.global_position + Vector2(1940, 650))
	crossing.reset_vines()
	if not player.dead:
		player.global_position = crossing.global_position + Vector2(1590, 600)
		player.velocity = Vector2.ZERO
		player.reset_physics_interpolation()
		hint_requested.emit("Salta hasta una liana móvil, balancéate y vuelve a saltar para alcanzar la siguiente.")


func _on_mechanism_activated(mechanism_id: StringName, explanation := "") -> void:
	if completed or activated_mechanisms.has(mechanism_id):
		return
	for bridge in bridges:
		if bridge.definition.mechanism_id == mechanism_id:
			activated_mechanisms.append(mechanism_id)
			bridge.activate()
			_remember_checkpoint_activation(mechanism_id, bridge.definition.bridge_rect.end.x)
			_throw_hint_target = null
			_throw_hint_seconds = 0.0
			var line: String = {
				"world_05": "La resonancia ha formado un puente de cristal.",
				"world_06": "El contrapeso ha soltado la pasarela de raíces.",
			}.get(DEFINITION.world_id, "¡Diana activada! Las raíces están abriendo el paso.")
			hint_requested.emit(line if explanation.is_empty() else explanation)
			return

	for gate in root_gates:
		for station in gate.definition.stations:
			if station.mechanism_id == mechanism_id:
				activated_mechanisms.append(mechanism_id)
				gate.activate_station(mechanism_id)
				_remember_checkpoint_activation(mechanism_id, gate.definition.position.x + 38.0)
				_throw_hint_target = null
				_throw_hint_seconds = 0.0
				var pending: String = {
					"world_03": "Un espejo ya está alineado. Pisa también el otro pedal.",
					"world_05": "Un resonador ya suena. Completa el otro para abrir el paso.",
				}.get(DEFINITION.world_id, "¡Primera diana activada! Busca la otra marca de este tramo.")
				var unlocked := "¡Paso abierto! Puedes cruzar y volver cuando quieras."
				if DEFINITION.world_id == "world_01" and gate._forest_finish:
					unlocked = "¡Los amarres ceden! Cruza cuando las raíces dejen hueco."
					pending = "Un amarre se ha soltado. Busca la otra diana."
				hint_requested.emit(unlocked if gate.is_open else pending)
				return


func _on_bridge_opened(mechanism_id: StringName) -> void:
	if mechanism_id == &"puente_diana_ensayo":
		hint_requested.emit("¡Puente abierto! Cruza la pasarela. La siguiente diana funciona igual.")
	elif DEFINITION.world_id == "world_01":
		hint_requested.emit("¡Puente abierto! Cruza la pasarela y continúa explorando el bosque.")
	else:
		hint_requested.emit("¡Paso firme! Ya puedes cruzar la pasarela.")


func _on_object_released() -> void:
	if _mechanism_ammo.is_empty():
		return
	for target in throw_targets:
		if target.active and not _miss_hints_shown.has(target.definition.mechanism_id) \
			and absf(player.position.x - target.position.x) < 430.0:
			_throw_hint_target = target
			_throw_hint_seconds = 1.2
			return


func _add_ground_with_tunnel(rect: Rect2) -> void:
	# Vaciar la tierra: una cueva dibujada encima del bloque dejaba a Diego atrapado.
	var origin: Vector2 = DEFINITION.secret_grove
	var left: float = origin.x + ForestSecretGrove.CAVE_LEFT
	var right: float = origin.x + ForestSecretGrove.CAVE_RIGHT
	if origin.x < 0.0 or not is_equal_approx(rect.position.y, origin.y) \
			or rect.end.x <= left or rect.position.x >= right:
		_add_platform(rect, true)
		return
	if rect.position.x < left:
		_add_platform(Rect2(rect.position, Vector2(left - rect.position.x, rect.size.y)), true)
	var roof_left: float = maxf(left, rect.position.x)
	var roof_right: float = minf(right, rect.end.x)
	# La cubierta permite salir desde abajo en el ascensor sin aplastamiento.
	_add_platform(Rect2(roof_left, origin.y, roof_right - roof_left, 64.0), false)
	if rect.end.x > right:
		_add_platform(Rect2(right, origin.y, rect.end.x - right, rect.size.y), true)


func _add_platform(rect: Rect2, ground: bool, visible_art: bool = true) -> void:
	var platform := ForestPlatform.new()
	platform.position = rect.position
	platform.dimensions = rect.size
	platform.is_ground = ground
	platform.sand_texture = sand_texture
	platform.visible = visible_art
	platform.z_index = -1
	add_child(platform)


func _prop(index: int, at: Vector2, height: float, depth: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = PROPS
	var size: Vector2 = PROPS.get_size()
	var left: float = 0.0 if index % 2 == 0 else 0.55
	var top: float = 0.0 if index < 2 else 0.515
	var width: float = 0.55 if index % 2 == 0 else 0.45
	var region := Rect2(size * Vector2(left, top), size * Vector2(width, 0.485 if index >= 2 else 0.515))
	atlas.region = region
	sprite.texture = atlas
	sprite.centered = false
	sprite.offset = Vector2(-region.size.x / 2.0, -region.size.y)
	sprite.scale = Vector2.ONE * height / region.size.y
	sprite.position = at
	sprite.z_index = depth
	var material := ShaderMaterial.new()
	material.shader = preload("res://game/features/player/sprite_alpha.gdshader")
	sprite.material = material
	add_child(sprite)
	return sprite


func _build_scenery() -> void:
	for x in range(80, int(DEFINITION.width), 1350):
		var tree: Sprite2D = _prop(0, Vector2(x, 610), 495.0, -8)
		tree.modulate = Color(0.65, 0.8, 0.7, 0.9)
	for section in DEFINITION.ground_sections:
		for x in [section.position.x + 55.0, section.end.x - 75.0]:
			# El matorral del último claro vive detrás del umbral: conserva
			# vegetación y suelo pero no tapa mano, ranura ni pies de Diego.
			var depth := -2 if _authored_campaign and absf(x - DEFINITION.goal.x) < 220.0 else 2
			_prop(1, Vector2(x, 611), 92.0, depth)
	# El portón nuevo ocupa este lugar. No solapar el antiguo arco
	# decorativo, conservado solamente en entrenamiento/escenas antiguas.
	if not _authored_campaign:
		_prop(2, DEFINITION.goal + Vector2(0, 7), 255.0, -2)


func _add_collectible(at: Vector2, crystal: bool = false, legacy: Vector2 = Vector2.INF) -> void:
	var collectible := ForestCollectible.new()
	collectible.position = at
	collectible.crystal = crystal
	if not crystal and BiomeCollectionArt.world_index(DEFINITION.world_id) > 0:
		collectible.route_icon = BiomeCollectionArt.icon_for(DEFINITION.world_id)
		collectible.route_glow = BiomeCollectionArt.glow_for(DEFINITION.world_id)
	var old_at := at if legacy == Vector2.INF else legacy
	if legacy == Vector2.INF and original_definition != null:
		old_at.x = snappedf(route_pacing.original_x(at.x), 0.0001)
	collectible.persistent_id = "%s/%s/%d/%d" % [DEFINITION.level_id, "crystal" if crystal else "leaf", int(old_at.x), int(old_at.y)]
	collectible.request_collection = _request_collection
	collectible.z_index = 1
	collectible.collected.connect(_on_collected)
	add_child(collectible)
	if collection_progress != null and collection_progress.has_item(collectible.persistent_id):
		collectible.mark_taken()
		if crystal:
			crystals += 1
		else:
			leaves += 1
	collectibles.append(collectible)
	if crystal:
		total_crystals += 1
	else:
		total_leaves += 1


func _build_collection_rewards() -> void:
	var manifest: Dictionary = {}
	for collectible in collectibles:
		manifest[collectible.persistent_id] = "crystal" if collectible.crystal else "leaf"
	assert(DEFINITION.fragment_positions.size() == DEFINITION.fragment_ids.size())
	for index in DEFINITION.fragment_ids.size():
		var fragment := ForestFragment.new()
		fragment.position = DEFINITION.fragment_positions[index]
		fragment.persistent_id = DEFINITION.level_id + "/fragment/" + DEFINITION.fragment_ids[index]
		fragment.request_collection = _request_collection
		fragment.collected.connect(_on_fragment_collected)
		add_child(fragment)
		fragments.append(fragment)
		manifest[fragment.persistent_id] = "fragment"
		if collection_progress != null and collection_progress.has_item(fragment.persistent_id):
			fragment.mark_taken()
	if collection_progress != null:
		collection_progress.register_level(DEFINITION.level_id, manifest)
	if DEFINITION.firefly_nest.x >= 0.0:
		# La planta reutiliza el atlas del escenario y no añade una barrera.
		_prop(1, DEFINITION.firefly_nest + Vector2(0, 35), 80, 2)
		firefly = ForestFirefly.new()
		firefly.position = DEFINITION.firefly_nest
		firefly.progress = collection_progress
		firefly.collectibles = collectibles
		firefly.secret_position = DEFINITION.secret_grove
		if is_instance_valid(canopy_secret):
			firefly.secret_position = DEFINITION.canopy_secret
			firefly.secret_above = true
		add_child(firefly)


func _request_collection(item: ForestCollectible) -> bool:
	if completed:
		return false
	if collection_progress == null:
		return true
	var kind: String = "fragment" if item is ForestFragment else ("crystal" if item.crystal else "leaf")
	return collection_progress.collect_item(DEFINITION.level_id, item.persistent_id, kind)


func _on_fragment_collected(item: ForestCollectible) -> void:
	if is_instance_valid(player):
		player.reward_glints(item.global_position, Color("ffda83"), true)
	hint_requested.emit("Fragmento de luz recogido. Reúne los tres para despertar a Luci; consulta tu colección en pausa.")


## Los biomas preparan sus apoyos antes de distribuir premios, sin tocar las salas secretas.
func _install_route_dynamics() -> void:
	pass


func _build_campaign_collectibles() -> void:
	var secret_items := collectibles.duplicate()
	collectibles.clear()
	var source := DEFINITION if original_definition == null else original_definition
	for at in source.crystal_positions:
		_route_collectible(at, true)
	var crystals_on_route := collectibles.duplicate()
	collectibles.clear()
	var reserved := secret_items.size() + crystals_on_route.size() + DEFINITION.fragment_positions.size()
	preload("res://game/features/levels/campaign_pickup_routes.gd").build(self, reserved)
	collectibles.append_array(crystals_on_route)
	collectibles.append_array(secret_items)


func _route_collectible(legacy: Vector2, crystal: bool = false) -> void:
	if original_definition == null:
		_add_collectible(legacy, crystal, legacy)
	elif not route_pacing.omits(legacy.x):
		_add_collectible(route_pacing.point(legacy), crystal, legacy)


func _build_collectibles() -> void:
	var source := DEFINITION if original_definition == null else original_definition
	for section in source.ground_sections:
		var x: float = section.position.x + 310.0
		while x < section.end.x - 140.0:
			# La meta detiene a Diego: la última hoja debe recogerse antes de su sensor.
			_route_collectible(Vector2(minf(x, source.goal.x - 130.0), 551))
			if x >= source.goal.x - 130.0:
				break
			x += 190.0
	for section in source.raised_platforms:
		for offset in [65.0, 130.0, 195.0]:
			if offset < section.size.x - 20.0:
				_route_collectible(section.position + Vector2(offset, -45))
	for at in source.crystal_positions:
		_route_collectible(at, true)
	for index in source.ground_sections.size() - 1:
		var edge: float = source.ground_sections[index].end.x
		for offset in [0.0, 60.0, 120.0]:
			_route_collectible(Vector2(edge + offset, 490 if offset == 60 else 525))


func _build_keys() -> void:
	assert(DEFINITION.key_positions.size() == KeyExitDoor.REQUIRED_KEYS, "El nivel necesita tres posiciones de llave")
	for index in DEFINITION.key_positions.size():
		var key := LevelKey.new()
		key.slot = index
		key.definition = DEFINITION.key_definition
		key.position = DEFINITION.key_positions[index]
		key.z_index = 2
		key.collected.connect(_on_key_collected)
		add_child(key)
		level_keys.append(key)


func _on_key_collected(key: LevelKey) -> void:
	if completed or not level_keys.has(key) or not key.taken or collected_keys.has(key.slot):
		return
	collected_keys.append(key.slot)
	if is_instance_valid(firefly):
		firefly.celebrate()
	exit_door.set_keys(collected_keys)
	keys_changed.emit(collected_keys.size(), KeyExitDoor.REQUIRED_KEYS)
	if exit_door.campaign_rules:
		if collected_keys.size() == KeyExitDoor.REQUIRED_KEYS:
			hint_requested.emit("¡Tres llaves recogidas! Introdúcelas en el cierre con Acción.")
		else:
			hint_requested.emit("%s %d recogida · %d / 3. Busca las demás o introdúcelas en el cierre." % [DEFINITION.key_definition.display_name, key.slot + 1, collected_keys.size()])
	elif exit_door.is_open:
		hint_requested.emit("¡Tres llaves! La salida está abierta. Entra para completar el nivel.")
	else:
		hint_requested.emit("%s %d recogida · %d / 3. Busca las otras llaves para abrir la puerta." % [DEFINITION.key_definition.display_name, key.slot + 1, collected_keys.size()])


func _marker(at: Vector2, size: Vector2, callback: Callable) -> Area2D:
	var area := Area2D.new()
	area.position = at
	area.collision_layer = 0
	area.collision_mask = 2
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = size
	shape.shape = rectangle
	area.add_child(shape)
	area.body_entered.connect(callback)
	add_child(area)
	return area


func _build_markers() -> void:
	const BEACON := preload("res://game/features/levels/mechanisms/checkpoint_beacon.gd")
	var positions: Array[Vector2] = checkpoint_positions()
	for index in positions.size():
		var at: Vector2 = positions[index]
		var beacon := BEACON.new()
		beacon.world_id = DEFINITION.world_id
		beacon.slot = index
		beacon.position = at
		add_child(beacon)
		checkpoint_beacons.append(beacon)
		checkpoint_sensors.append(_marker(at + Vector2(0, -80), Vector2(115, 190), _on_checkpoint.bind(index)))
	exit_door = KeyExitDoor.new()
	exit_door.key_definition = DEFINITION.key_definition
	exit_door.set_biome(DEFINITION.world_id, DEFINITION.level_id if _authored_campaign else "")
	exit_door.position = DEFINITION.goal
	exit_door.z_index = -1 if _authored_campaign or DEFINITION.world_id == "world_01" else -3
	exit_door.entry_requested.connect(_on_goal)
	if exit_door.campaign_rules:
		exit_door.hint_requested.connect(func(text: String): hint_requested.emit(text))
		exit_door.state_changed.connect(func(_state: int):
			keys_changed.emit(collected_keys.size(), KeyExitDoor.REQUIRED_KEYS))
	add_child(exit_door)


func _on_collected(collectible: ForestCollectible) -> void:
	if is_instance_valid(player):
		var tint := Color("69ffcf") if collectible.crystal else collectible.route_glow
		player.reward_glints(collectible.global_position, tint, collectible.crystal)
	if collectible.crystal:
		crystals += 1
		hint_requested.emit("Cristal %d / 3. ¡Sigue explorando!" % crystals)
	else:
		leaves += 1
	counts_changed.emit(leaves, crystals)


func _on_enemy_defeated(enemy: ForestEnemy, by_throw: bool) -> void:
	if _defeated_since_checkpoint.has(enemy.spawn_index):
		return
	if not _is_before_respawn(DEFINITION.enemy_spawns[enemy.spawn_index].x):
		_defeated_since_checkpoint.append(enemy.spawn_index)
	defeated_enemies += 1
	if not enemy.defeated_by_mount:
		hint_requested.emit("¡Buen lanzamiento!" if by_throw else "¡Buen pisotón! Mantén el salto para llegar más alto.")


func checkpoint_positions() -> Array[Vector2]:
	if not _checkpoints_for_attempt.is_empty():
		return _checkpoints_for_attempt
	return authored_rest_positions()


## Se conservan los claros físicos incluso si ya no sirven de reaparición.
func authored_rest_positions() -> Array[Vector2]:
	if not DEFINITION.checkpoints.is_empty():
		return DEFINITION.checkpoints
	return [DEFINITION.checkpoint]


func _on_checkpoint(body: Node2D, index: int = 0) -> void:
	if body != player or player.dead or index < 0 or index >= checkpoint_positions().size() or index <= active_checkpoint_index:
		return
	checkpoint_active = true
	active_checkpoint_index = index
	for beacon in checkpoint_beacons:
		beacon.show_activation(beacon.slot == index)
	respawn_position = checkpoint_positions()[index] + Vector2(55, 0)
	_capture_checkpoint_mechanisms()
	# Consolidar solo el terreno que queda atrás, incluso si se atacó desde lejos.
	var pending: Array[int] = []
	for spawn_index in _defeated_since_checkpoint:
		if not _is_before_respawn(DEFINITION.enemy_spawns[spawn_index].x):
			pending.append(spawn_index)
	_defeated_since_checkpoint = pending
	checkpoint_reached.emit()
	hint_requested.emit("Punto de guardado activado. Si caes, volverás aquí con el progreso anterior. Tus vidas no se recargan al pasar.")


func _on_goal(body: Node2D) -> void:
	if body != player or player.dead or completed:
		return
	if is_instance_valid(exit_door) and exit_door.campaign_rules and not exit_door.crossed_by(player):
		return
	if collected_keys.size() != KeyExitDoor.REQUIRED_KEYS:
		hint_requested.emit("Puerta cerrada · Llaves %d / 3. Te faltan %d para abrirla. Puedes volver a buscarlas." % [collected_keys.size(), KeyExitDoor.REQUIRED_KEYS - collected_keys.size()])
		return
	completed = true
	player.celebrate()
	level_completed.emit(DEFINITION.level_id, {
		"leaves": leaves, "crystals": crystals, "seconds": seconds,
		"enemies": defeated_enemies, "total_leaves": total_leaves,
		"keys": collected_keys.size(),
		"course_revision": 4 if has_meta(&"campaign_expansion_v4") else 0,
		"secret_life": _secret_life_taken(),
		"secret_discovered": secret_discovered(),
	})


func secret_discovered() -> bool:
	return _secret_life_taken()


func _secret_life_taken() -> bool:
	return (is_instance_valid(secret_grove) and secret_grove.reward_taken) or (is_instance_valid(canopy_secret) and canopy_secret.reward_taken)


func _is_before_respawn(end_x: float) -> bool:
	# Sin farol no hay tramo consolidado. La posición de muerte no decide el reinicio.
	return checkpoint_active and end_x < respawn_position.x


func _remember_checkpoint_activation(mechanism_id: StringName, end_x: float) -> void:
	if _is_before_respawn(end_x) and not _checkpoint_mechanisms.has(mechanism_id):
		_checkpoint_mechanisms.append(mechanism_id)


func _capture_checkpoint_mechanisms() -> void:
	_checkpoint_mechanisms.clear()
	for bridge in bridges:
		if activated_mechanisms.has(bridge.definition.mechanism_id):
			_remember_checkpoint_activation(bridge.definition.mechanism_id, bridge.definition.bridge_rect.end.x)
	for gate in root_gates:
		for station in gate.definition.stations:
			if activated_mechanisms.has(station.mechanism_id):
				_remember_checkpoint_activation(station.mechanism_id, gate.definition.position.x + 38.0)


func remaining_health_on_respawn() -> int:
	return -1


func respawn_player() -> void:
	# Reaplicar el estado consolidado, incluido el collider: omitir un reset no restaura
	# un portón que se haya quedado bloqueado con las dianas resueltas al otro lado.
	var reset_mechanisms: Array[StringName] = []
	for bridge in bridges:
		if _checkpoint_mechanisms.has(bridge.definition.mechanism_id):
			bridge.restore_open()
		else:
			bridge.reset_closed()
			reset_mechanisms.append(bridge.definition.mechanism_id)
	for gate in root_gates:
		if _is_before_respawn(gate.definition.position.x + 38.0):
			gate.restore_state(_checkpoint_mechanisms)
		else:
			gate.reset_closed()
		for station in gate.definition.stations:
			if not _checkpoint_mechanisms.has(station.mechanism_id):
				reset_mechanisms.append(station.mechanism_id)
	activated_mechanisms.assign(_checkpoint_mechanisms)
	_throw_hint_target = null
	_throw_hint_seconds = 0.0
	for index in throw_targets.size():
		if _checkpoint_mechanisms.has(throw_targets[index].definition.mechanism_id):
			throw_targets[index].restore_activated()
		else:
			throw_targets[index].reset_to_intact()
	player.release_vine_on_failure()
	if is_instance_valid(canopy_secret) and not _is_before_respawn(canopy_secret.position.x + ForestCanopySecret.ROUTE_END):
		canopy_secret.vine.reset_cycle()
	for crossing in vine_crossings:
		if not _is_before_respawn(crossing.position.x + ForestVineCrossing.RAVINE_RIGHT):
			crossing.reset_vines()
	for spring in spring_pads:
		if not _is_before_respawn(spring.position.x):
			spring.reset_target()
	player.respawn(respawn_position, remaining_health_on_respawn())
	if is_instance_valid(exit_door) and exit_door.campaign_rules:
		exit_door.restore_attempt(collected_keys)
		keys_changed.emit(collected_keys.size(), KeyExitDoor.REQUIRED_KEYS)
	if is_instance_valid(firefly) and firefly.awake:
		firefly.position = player.position + Vector2(-75, -135)
	for platform in moving_platforms:
		var end_x: float = maxf(platform.definition.start_position.x, platform.definition.end_position.x) + platform.definition.width / 2.0
		if not _is_before_respawn(end_x):
			platform.reset_cycle()
	if is_instance_valid(secret_grove) and not _is_before_respawn(secret_grove.position.x + ForestSecretGrove.CAVE_RIGHT):
		secret_grove.lift.reset_cycle()
	# La reaparición suelta primero cualquier objeto. Cada puesto conserva su instancia.
	for id in reset_mechanisms:
		var ammo: ThrowableObject = _mechanism_ammo.get(id)
		if is_instance_valid(ammo):
			ammo.reset_to_spawn()
	for index in object_stations.size():
		if not _is_before_respawn(DEFINITION.object_spawns[index].x):
			object_stations[index].reset_to_spawn()
	for index in _defeated_since_checkpoint:
		# Eliminar también una animación de derrota aún pendiente, sin duplicar cuerpos.
		if is_instance_valid(enemies[index]):
			remove_child(enemies[index])
			enemies[index].queue_free()
		enemies[index] = _spawn_enemy(index)
	defeated_enemies -= _defeated_since_checkpoint.size()
	_defeated_since_checkpoint.clear()
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.active and not _is_before_respawn(DEFINITION.enemy_spawns[enemy.spawn_index].x):
			enemy.reset_awareness()
	_update_activity()
	player.invulnerability = 1.5
	player.controls.block_current_physical()
	biome_respawned.emit(respawn_position)
	hint_requested.emit("¡Otra oportunidad! Conservas lo resuelto antes del farol. El tramo siguiente está listo para repetir. Mantienes las llaves, los coleccionables y los cristales.")


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or player.dead or completed:
		return
	seconds += delta
	# Un pozo seguro solo existe bajo la trampilla: no cambia las caídas de otros barrancos.
	player.fall_limit_y = 1280.0 if is_instance_valid(secret_grove) and secret_grove.contains_underworld(player.global_position) else 980.0
	_activity_seconds -= delta
	if _activity_seconds <= 0.0:
		_activity_seconds = 0.25
		_update_activity()
	for platform in moving_platforms:
		if not _platform_hints_shown.has(platform.definition.platform_id) and platform.carries(player):
			_platform_hints_shown.append(platform.definition.platform_id)
			hint_requested.emit(_moving_platform_hint(platform))
	if _throw_hint_seconds > 0.0:
		_throw_hint_seconds = maxf(0.0, _throw_hint_seconds - delta)
		if is_zero_approx(_throw_hint_seconds) and is_instance_valid(_throw_hint_target) and _throw_hint_target.active:
			_miss_hints_shown.append(_throw_hint_target.definition.mechanism_id)
			hint_requested.emit("Acércate a la piña, mira hacia la diana y vuelve a lanzar. Las piñas regresan a su puesto.")
			_throw_hint_target = null
	for x in _route_hints:
		if player.position.x >= float(x) and not _hints_passed.has(x):
			_hints_passed[x] = true
			hint_requested.emit(_route_hints[x])




func _moving_platform_hint(platform: ForestMovingPlatform) -> String:
	if platform.has_method("transport_hint"):
		return str(platform.call("transport_hint"))
	if platform.is_ferry:
		return "Suelta el arrastre mientras cruzas el canal. Salta al alcanzar el otro muelle."
	return "¡El tronco te lleva! Suelta el arrastre para viajar. Salta cuando llegues a la repisa." if platform.definition.tutorial else "Deja que el tronco suba. Salta desde su borde hacia la repisa de la copa."


func _update_activity() -> void:
	if not is_instance_valid(player):
		return
	if is_instance_valid(secret_grove):
		secret_grove.set_process(absf(secret_grove.position.x - player.position.x) < 1650.0)
	for collectible in collectibles:
		if collectible.taken:
			continue
		var nearby: bool = absf(collectible.position.x - player.position.x) < 1900.0
		if collectible.visible != nearby:
			collectible.visible = nearby
			collectible.set_process(nearby)
			collectible.set_deferred("monitoring", nearby)

