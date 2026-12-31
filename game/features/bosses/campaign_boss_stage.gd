class_name CampaignBossStage
extends CampaignStage
## Arena autónoma: sin tres llaves artificiales ni un cuarto farol.

var boss: CampaignBoss
var v3_lips := Vector2(24,1256)
var v3_rescue_position := Vector2(640,598)
const OUTER_LEDGE := preload("res://game/features/bosses/guardian_outer_ledge.gd")
const OUTER_ISLAND := preload("res://game/features/levels/biomes/sky_cloud_bank.gd")
const V3_RESCUES := {
	"world_03": Vector2(735,598), "world_04": Vector2(750,598),
	"world_05": Vector2(520,598), "world_06": Vector2(775,598),
	"world_07": Vector2(775,598), "world_08": Vector2(715,598)
}


func _ready() -> void:
	super._ready()
	v3_rescue_position = V3_RESCUES.get(DEFINITION.world_id, Vector2(640,598))
	_build_boss_supplies(Vector2(190, 573), Vector2(768, 573), 2.8, Rect2(40, -200, 1200, 1050))
	boss = _make_guardian()
	boss.config.assign(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/worlds/%s/boss.json" % DEFINITION.world_id)))
	boss.position = Vector2(986, 600)
	add_child(boss)
	if boss.has_method("prepare_arena"):
		boss.prepare_arena(self)
	# La roca inferior es un soporte real, no un muro invisible.
	_add_outer_ledge(-104,-1.0)
	_add_outer_ledge(1280,1.0)
	boss.defeated.connect(_on_guardian_defeated)
	boss.warning_started.connect(func(text: String): hint_requested.emit(text))
	if is_instance_valid(exit_door):
		exit_door.queue_free()



func _add_outer_ledge(x: float, side: float) -> void:
	var world := int(DEFINITION.world_id.right(2))
	var shelf: ForestPlatform
	if world == 7:
		var island := OUTER_ISLAND.new()
		island.chapter = 1 if side < 0 else 2
		island.dimensions = Vector2(104,68)
		shelf = island
	else:
		var ledge := OUTER_LEDGE.new()
		ledge.biome = world
		ledge.side = side
		ledge.dimensions = Vector2(104,34)
		shelf = ledge
	shelf.name = "RepisaExteriorIzquierda" if side < 0 else "RepisaExteriorDerecha"
	shelf.position = Vector2(x,684)
	shelf.is_ground = false
	shelf.z_index = -1
	add_child(shelf)


func _add_platform(rect: Rect2, ground: bool, visible_art: bool = true) -> void:
	# Los muros genéricos de campaña no pertenecen a los ocho jefes.
	if ground and rect.size.y >= 1200 and not visible_art:
		return
	if ground and is_equal_approx(rect.position.y,600.0):
		var left := maxf(v3_lips.x, rect.position.x)
		var right := minf(v3_lips.y, rect.end.x)
		if right <= left:
			return
		rect = Rect2(left,rect.position.y,right-left,rect.size.y)
	super._add_platform(rect,ground,visible_art)


func _make_guardian() -> CampaignBoss:
	if DEFINITION.world_id in ["world_03", "world_04", "world_05"]:
		return load("res://game/features/bosses/campaign_boss_early.gd").new()
	if DEFINITION.world_id == "world_08":
		return load("res://game/features/bosses/calderon_pressure.gd").new()
	if DEFINITION.world_id in ["world_06", "world_07"]:
		return load("res://game/features/bosses/campaign_boss_late.gd").new()
	return CampaignBoss.new()


func _build_collectibles() -> void:
	# La geometría de arena deja de ser un rectángulo. No recalcular
	# recompensas por cada borde de suelo: eso inventaría IDs y bultos
	# flotantes en los cauces. Los cinco IDs de #489 siguen siendo válidos.
	const LEGACY_X := [310.0, 500.0, 690.0, 880.0, 1070.0]
	const SAFE := {
		"world_03": [Vector2(310,551), Vector2(500,575), Vector2(690,551), Vector2(880,551), Vector2(1070,551)],
		"world_04": [Vector2(310,551), Vector2(500,591), Vector2(715,551), Vector2(880,551), Vector2(1070,551)],
		"world_05": [Vector2(310,551), Vector2(500,551), Vector2(690,551), Vector2(880,551), Vector2(1070,551)],
		"world_06": [Vector2(290,551), Vector2(500,596), Vector2(690,551), Vector2(880,551), Vector2(1070,551)],
		"world_07": [Vector2(320,481), Vector2(500,551), Vector2(620,429), Vector2(880,551), Vector2(1070,551)],
		"world_08": [Vector2(245,551), Vector2(395,551), Vector2(535,551), Vector2(840,551), Vector2(1070,551)],
	}
	if not SAFE.has(DEFINITION.world_id):
		super._build_collectibles()
		return
	for i in LEGACY_X.size():
		_add_collectible(SAFE[DEFINITION.world_id][i], false, Vector2(LEGACY_X[i],551))


func _build_keys() -> void:
	pass


func _build_markers() -> void:
	pass


func start(hero: DiegoPlayer) -> void:
	super.start(hero)
	boss.hero = hero
	if boss.has_method("prepare_hero"):
		boss.prepare_hero(hero)
	boss.begin_encounter()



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
	if boss.has_method("prepare_hero"):
		boss.prepare_hero(player)
	boss.begin_encounter()


func _on_guardian_defeated() -> void:
	if completed:
		return
	completed = true
	player.celebrate()
	level_completed.emit(DEFINITION.level_id, {"seconds": seconds, "boss": DEFINITION.level_id})


func v3_summon_hazard_active() -> bool:
	if not is_instance_valid(player) or not is_instance_valid(boss):
		return true
	# El director no convoca durante un rescate interior de Cielo/Volcán.
	if DEFINITION.world_id == "world_07":
		return bool(boss.get("_sky_rescue")) or player.position.y > 613.0
	if DEFINITION.world_id == "world_08":
		return bool(boss.get("_lava_recovering")) or player.position.y > 613.0
	return false
