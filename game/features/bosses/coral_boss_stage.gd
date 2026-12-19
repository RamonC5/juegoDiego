class_name CoralBossStage
extends CoralStage
## El combate transcurre en la cámara cerrada bajo el faro.

const SURFACE_Y := 205.0
const FLOOR_Y := 638.0
const SHOT_LANE_Y := 454.0
const BOSS_DOCK := Vector2(1000, 575)
const BREAKWATERS: Array[Rect2] = [Rect2(471, 529, 64, 109), Rect2(1106, 529, 57, 109)]

var boss: CorazanBoss
var pool: CoralWater


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	respawn_position = DEFINITION.spawn
	for section in DEFINITION.ground_sections:
		_add_platform(section, true)
	for x in [-40.0, DEFINITION.width + 40.0]:
		_add_platform(Rect2(x - 40, -600, 80, 2000), true, false)
	pool = CoralWater.new()
	pool.position = Vector2(0.0, SURFACE_Y)
	pool.width = DEFINITION.width
	pool.depth = FLOOR_Y - SURFACE_Y
	pool.sealed = true
	pool.allow_items = true
	add_child(pool)
	dive_waters.append(pool)
	_build_submerged_scenery()
	_build_boss_supplies(Vector2(191, SHOT_LANE_Y + 18.0), Vector2(768, SHOT_LANE_Y),
		2.8, Rect2(55, SURFACE_Y, 1165, FLOOR_Y - SURFACE_Y))
	boss = CorazanBoss.new()
	boss.position = BOSS_DOCK
	boss.minimum_lane_y = SURFACE_Y + 108.0
	boss.maximum_lane_y = FLOOR_Y - 104.0
	boss.breakwaters.assign(BREAKWATERS)
	add_child(boss)
	boss.defeated.connect(_on_boss_defeated)
	_build_collection_rewards()


func _build_submerged_scenery() -> void:
	# La línea de disparos está arriba. Las dos rocas frenan solo las
	# ondas profundas: el paso principal y los puestos de objetos siguen libres.
	var reef := REEF.new()
	reef.rocks.assign(BREAKWATERS)
	reef.adventure = 2
	reef.passage = Vector2(594, 405)
	add_child(reef)
	for rock in BREAKWATERS:
		_add_platform(rock, true, false)
	for at in [Vector2(103, 625), Vector2(326, 630), Vector2(558, 638), Vector2(1182, 635)]:
		var shell := Sprite2D.new()
		shell.texture = SHELL_TOTEM
		shell.position = at
		shell.offset.y = -SHELL_TOTEM.get_height() * 0.5
		shell.scale = Vector2.ONE * (0.32 if at.x < 560.0 else 0.46)
		shell.modulate = Color(0.48, 0.76, 0.76, 0.68)
		shell.z_index = -4
		add_child(shell)


func _add_boss_ammo(definition: ThrowableDefinition, at: Vector2, delay: float, bounds: Rect2) -> ThrowableObject:
	var object := ThrowableObject.new()
	object.definition = definition
	object.position = at
	object.respawn_delay = delay
	object.recovery_bounds = bounds
	object.aquatic = true
	add_child(object)
	return object


func start(hero: DiegoPlayer) -> void:
	player = hero
	player.position = respawn_position
	player.fall_limit_y = 980.0
	player.swim_waters.assign(dive_waters)
	pool.watcher = player
	boss.hero = hero
	boss.begin_encounter()
	if is_instance_valid(firefly):
		firefly.hero = hero
		firefly._refresh()


func checkpoint_positions() -> Array[Vector2]:
	return []


func _physics_process(delta: float) -> void:
	if is_instance_valid(player) and not player.dead and not completed:
		seconds += delta


func respawn_player() -> void:
	player.respawn(respawn_position)
	player.controls.block_current_physical()
	player.invulnerability = 1.5
	_reset_boss_supplies()
	boss.reset_encounter()
	boss.begin_encounter()
	hint_requested.emit("Vuelves a la cámara sumergida. La munición vuelve a sus puestos.")


func _on_boss_defeated() -> void:
	if completed:
		return
	completed = true
	player.celebrate()
	level_completed.emit(DEFINITION.level_id, {"seconds": seconds, "boss": "corazan"})
