class_name CoralBossStage
extends CoralStage
## Explanada seca del faro. Esta escena no instancia CoralWater. Las tres
## aventuras costeras siguen usando su propio generador de playas y fauna.

const FLOOR_Y := 600.0
const BOSS_DOCK := Vector2(792, FLOOR_Y)
const BREAKWATERS: Array[Rect2] = [Rect2(286,527,48,73),Rect2(1040,527,48,73)]
const TERRACES: Array[Rect2] = [Rect2(144,554,78,46),Rect2(1158,554,66,46)]
# Boca de la madriguera → terraza → rampa física que desciende hacia el
# corredor. Cáscaro sigue el apoyo inclinado, no se arrastra por una pared.
const RAMPS := [[Vector2(222,554),Vector2(280,600)],[Vector2(1098,600),Vector2(1158,554)]]
const LANDINGS: Array[Rect2] = [Rect2(-124,696,92,42),Rect2(1312,696,92,42)]
const CHILD_CRAB := preload("res://game/features/bosses/corazan_infantil.gd")
const AMMO := preload("res://game/features/bosses/corazan_ammo.gd")
const SHORE := preload("res://game/features/bosses/corazan_shore_art.gd")

var v3_lips := Vector2(0,1280)
var v3_rescue_position := Vector2(640,597)
var boss: CHILD_CRAB
var shore: SHORE
# Lectura compatible para inspectores de campaña, nunca hay agua jugable aquí.
var pool: CoralWater = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	respawn_position = DEFINITION.spawn
	for section in DEFINITION.ground_sections:
		_add_platform(section,true,false)
	for terrace in TERRACES:
		_add_platform(terrace,true,false)
	for ends in RAMPS:
		var ramp:=StaticBody2D.new()
		ramp.name="RampaDeMadriguera" if ends[0].x<640 else "RampaDeConchas"
		ramp.collision_layer=1
		ramp.collision_mask=0
		var face:=CollisionPolygon2D.new()
		face.polygon=PackedVector2Array([ends[0],ends[1],Vector2(ends[1].x,FLOOR_Y+5),Vector2(ends[0].x,FLOOR_Y+5)])
		ramp.add_child(face)
		add_child(ramp)
	for low in LANDINGS:
		_add_platform(low,true,false)
	for i in BREAKWATERS.size():
		_add_platform(BREAKWATERS[i],true,false)
		var pin := get_child(-1) as ForestPlatform
		pin.name = "NorayPoniente" if i == 0 else "NorayLevante"
		pin.set_meta(&"coral_bollard", i)
	shore = SHORE.new()
	shore.name = "BajamarDelFaro"
	shore.z_index = -4
	add_child(shore)
	_build_boss_supplies(Vector2(392,FLOOR_Y-22),Vector2(726,FLOOR_Y-22),1.6,Rect2(-138,105,1558,670))
	boss = CHILD_CRAB.new()
	boss.position = BOSS_DOCK
	boss.breakwaters.assign(BREAKWATERS)
	add_child(boss)
	shore.boss = boss
	boss.state_changed.connect(func(_next: CorazanBoss.State): shore.queue_redraw())
	boss.defeated.connect(_on_boss_defeated)
	_build_collection_rewards()

func _add_boss_ammo(definition: ThrowableDefinition, at: Vector2, delay: float, bounds: Rect2) -> ThrowableObject:
	var object := AMMO.new()
	object.definition = definition
	object.position = at
	object.respawn_delay = delay
	object.recovery_bounds = bounds
	object.aquatic = false
	add_child(object)
	return object

func start(hero: DiegoPlayer) -> void:
	player = hero
	player.position = respawn_position
	player.fall_limit_y = 980.0
	player.swim_waters.clear()
	player.coral_combat_enabled = false
	player.swim_combat_resolver = Callable()
	boss.hero = player
	boss.begin_encounter()
	if is_instance_valid(firefly):
		firefly.hero = player
		firefly._refresh()

func checkpoint_positions() -> Array[Vector2]:
	return []

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or player.dead or completed: return
	seconds += delta
	for object in pine_stations + object_stations:
		if object.state == ThrowableObject.State.FREE and object._return_time < 0.0:
			if object.position.y > FLOOR_Y+26.0 or absf(object.position.x-object._spawn_position.x)> 28.0:
				object._return_time = object.respawn_delay

func respawn_player() -> void:
	player.respawn(respawn_position)
	player.controls.block_current_physical()
	player.invulnerability = 1.5
	_reset_boss_supplies()
	boss.reset_encounter()
	boss.begin_encounter()

func _on_boss_defeated() -> void:
	if completed: return
	completed = true
	player.celebrate()
	level_completed.emit(DEFINITION.level_id,{"seconds":seconds,"boss":"corazan"})
