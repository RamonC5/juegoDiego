class_name CoralBossStage
extends CoralStage
## El arrecife frena las cargas: permite esquivar desde la superficie,
## bajar a por la perla o usar objetos renovables de los muelles.

const SURFACE_Y := 410.0
const FLOOR_Y := 638.0
const SHOT_LANE_Y := 392.0
const BOSS_DOCK := Vector2(1045, 414)
const DECKS: Array[Rect2] = [Rect2(34, 392, 305, 42), Rect2(418, 365, 199, 46),
	Rect2(716, 392, 198, 42), Rect2(1096, 340, 153, 41)]
const BREAKWATERS: Array[Rect2] = [Rect2(306, 529, 55, 109), Rect2(1106, 529, 57, 109)]
const VALVES: Array[Vector2] = [Vector2(379, 554), Vector2(665, 554)]
const CHILD_CRAB := preload("res://game/features/bosses/corazan_infantil.gd")
const POOL := preload("res://game/features/bosses/corazan_pool.gd")
const AMMO := preload("res://game/features/bosses/corazan_ammo.gd")
const PUMP := preload("res://game/features/bosses/corazan_pump_art.gd")
const ROCK := preload("res://game/assets/textures/environments/costa_de_coral/penasco_v002.webp")
const PILLAR := preload("res://game/assets/textures/environments/costa_de_coral/columna_v002.webp")

var boss: CHILD_CRAB
var pool: POOL
var pump_art: Array[PUMP] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	respawn_position = DEFINITION.spawn
	for section in DEFINITION.ground_sections:
		_add_platform(section, true)
	for x in [-40.0, DEFINITION.width + 40.0]:
		_add_platform(Rect2(x - 40, -600, 80, 2000), true, false)
	pool = POOL.new()
	pool.position = Vector2(0.0, SURFACE_Y)
	pool.width = DEFINITION.width
	pool.depth = FLOOR_Y - SURFACE_Y
	pool.sealed = false
	pool.painted_ocean = true
	pool.allow_items = true
	for deck in DECKS:
		pool.surface_landings.append(Vector3(deck.position.x, deck.end.x, deck.position.y))
	add_child(pool)
	dive_waters.append(pool)
	_build_submerged_scenery()
	_build_emerged_decks()
	_build_boss_supplies(Vector2(191, SHOT_LANE_Y - 22.0), Vector2(768, SHOT_LANE_Y - 22.0),
		1.65, Rect2(30, 94, 1220, FLOOR_Y - 94.0))
	# Los objetos de premio conservan x e ID. Los dos de la meseta central
	# tienen su anclaje real 19 px más alto que el puesto básico derecho.
	for object in object_stations:
		if object.position.x >= 418.0 and object.position.x <= 617.0:
			object.position.y = DECKS[1].position.y - 22.0
			object._spawn_position = object.global_position
	boss = CHILD_CRAB.new()
	boss.position = BOSS_DOCK
	boss.surface_y = SURFACE_Y
	boss.minimum_lane_y = SURFACE_Y + 65.0
	boss.maximum_lane_y = FLOOR_Y - 118.0
	boss.breakwaters.assign(BREAKWATERS)
	boss.valve_positions.assign(VALVES)
	boss.firing_deck = DECKS[2]
	add_child(boss)
	boss.state_changed.connect(_refresh_hydraulics)
	boss.health_changed.connect(func(_remaining: int, _maximum: int): _refresh_hydraulics(boss.state))
	boss.defeated.connect(_on_boss_defeated)
	_build_collection_rewards()


func _build_emerged_decks() -> void:
	for i in DECKS.size():
		var deck := DECKS[i]
		# La auténtica roca pintada hace de superficie visible. El collider
		# de una cara permite emerger desde abajo con la brazada voluntaria.
		_add_platform(deck, false, false)
		var plank := Sprite2D.new()
		plank.name = "CornisaEmergida%d" % i
		plank.texture = ROCK
		plank.centered = false
		plank.scale = Vector2.ONE * (deck.size.x / ROCK.get_width())
		# El primer estrato opaco del atlas está 36 píxeles bajo el
		# extremo del recorte. Alinear su apoyo pintado con la colisión.
		plank.position = deck.position - Vector2(0, 36.0 * plank.scale.y)
		plank.z_index = -1
		plank.modulate = [Color("f7debd"), Color("d7d1bb"), Color("f6e5cb"), Color("c9d1c5")][i]
		add_child(plank)
		# Pie de piedra de proporción original, adherido al labio y enterrado
		# en el fondo. Las columnas quedan en segundo plano, por detrás del
		# corredor de agua (no dibujan un obstáculo sólido ficticio).
		var height := FLOOR_Y - deck.position.y - deck.size.y + 12.0
		var columns := 2 if i == 0 else 1
		for j in columns:
			var anchor := deck.position.x + deck.size.x * (0.28 + j * 0.45 if columns == 2 else 0.5)
			var support := Sprite2D.new()
			support.name = "CimientoDelFaro%d_%d" % [i, j]
			support.texture = PILLAR
			support.centered = false
			support.scale = Vector2.ONE * height / PILLAR.get_height()
			support.position = Vector2(anchor - support.scale.x * PILLAR.get_width() * 0.5, FLOOR_Y - height)
			support.modulate = Color(0.39, 0.65, 0.69, 0.82)
			support.z_index = -5
			add_child(support)


func _build_submerged_scenery() -> void:
	var reef := REEF.new()
	reef.rocks.assign(BREAKWATERS)
	reef.adventure = 2
	reef.passage = Vector2(594, 496)
	add_child(reef)
	for rock in BREAKWATERS:
		_add_platform(rock, true, false)
	for at in [Vector2(103, 625), Vector2(228, 630), Vector2(581, 638), Vector2(1182, 635)]:
		var shell := Sprite2D.new()
		shell.texture = SHELL_TOTEM
		shell.position = at
		shell.offset.y = -SHELL_TOTEM.get_height() * 0.5
		shell.scale = Vector2.ONE * (0.32 if at.x < 560.0 else 0.46)
		shell.modulate = Color(0.48, 0.76, 0.76, 0.68)
		shell.z_index = -4
		add_child(shell)
	for i in VALVES.size():
		var pump := PUMP.new()
		pump.name = "BombaDelFaro%d" % (i + 1)
		pump.position = VALVES[i]
		pump.number = i + 1
		pump.final_floor = FLOOR_Y
		pump.water_surface = SURFACE_Y
		add_child(pump)
		pump_art.append(pump)


func _refresh_hydraulics(_state: CorazanBoss.State) -> void:
	pool.flow_bands.clear()
	# Las bombas siguen conectadas al faro, pero son una consecuencia
	# física de la victoria, nunca un interruptor oculto obligatorio.
	var freed := boss.maximum_health - boss.health
	for i in pump_art.size():
		var loose := freed >= ceili(float(boss.maximum_health) * float(i+1) / pump_art.size())
		pump_art[i].configure(false, loose)
	if boss.state == CorazanBoss.State.SUCTION:
		# El tren nace en la campana y acaba antes de la roca: no clava
		# a Diego contra el relieve ni le quita control vertical.
		pool.flow_bands.append(Vector4(440, 1040, boss._heading*66.0, -7.0))
	elif boss.state == CorazanBoss.State.RELEASE:
		pool.flow_bands.append(Vector4(120, 1105, 65, -38))


func _add_boss_ammo(definition: ThrowableDefinition, at: Vector2, delay: float, bounds: Rect2) -> ThrowableObject:
	var object := AMMO.new()
	object.definition = definition
	object.position = at
	object.respawn_delay = delay
	object.recovery_bounds = bounds
	# El pedestal es seco; se puede transportar el premio para lanzarlo nadando.
	object.aquatic = false
	add_child(object)
	return object


func start(hero: DiegoPlayer) -> void:
	player = hero
	player.position = respawn_position
	player.fall_limit_y = 980.0
	player.swim_waters.assign(dive_waters)
	pool.watcher = player
	hero.coral_combat_enabled = true
	hero.swim_combat_resolver = boss.receive_swim_stroke
	boss.hero = hero
	boss.pool = pool
	boss.begin_encounter()
	if is_instance_valid(firefly):
		firefly.hero = hero
		firefly._refresh()


func checkpoint_positions() -> Array[Vector2]:
	return []


func _physics_process(delta: float) -> void:
	if is_instance_valid(player) and not player.dead and not completed:
		seconds += delta
		for pump in pump_art:
			pump.reduced_motion = player.reduced_actor_motion
		# Si una pieza libre cayó al mar al rodar, vuelve al pedestal.
		# Nunca se recoloca un objeto sostenido o un proyectil en vuelo.
		for object in pine_stations + object_stations:
			if object.state == ThrowableObject.State.FREE and object._return_time < 0.0:
				if object.position.y > SURFACE_Y + 30.0 or absf(object.position.x - object._spawn_position.x) > 16.0:
					object._return_time = object.respawn_delay


func respawn_player() -> void:
	player.respawn(respawn_position)
	player.controls.block_current_physical()
	player.invulnerability = 1.5
	_reset_boss_supplies()
	boss.reset_encounter()
	boss.begin_encounter()


func _on_boss_defeated() -> void:
	if completed:
		return
	completed = true
	player.celebrate()
	level_completed.emit(DEFINITION.level_id, {"seconds": seconds, "boss": "corazan"})
