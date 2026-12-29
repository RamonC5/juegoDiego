class_name CampaignBossStage
extends CampaignStage
## Arena autónoma: sin tres llaves artificiales ni un cuarto farol.

var boss: CampaignBoss


func _ready() -> void:
	super._ready()
	_build_boss_supplies(Vector2(190, 573), Vector2(768, 573), 2.8, Rect2(40, -200, 1200, 1050))
	boss = _make_guardian()
	boss.config.assign(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/worlds/%s/boss.json" % DEFINITION.world_id)))
	boss.position = Vector2(986, 600)
	add_child(boss)
	if boss.has_method("prepare_arena"):
		boss.prepare_arena(self)
	boss.defeated.connect(_on_guardian_defeated)
	boss.warning_started.connect(func(text: String): hint_requested.emit(text))
	if is_instance_valid(exit_door):
		exit_door.queue_free()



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
