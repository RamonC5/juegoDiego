class_name CampaignBossStage
extends CampaignStage
## Arena autónoma: sin tres llaves artificiales ni un cuarto farol.

var boss: CampaignBoss


func _ready() -> void:
	super._ready()
	for x in [265.0, 581.0]:
		_add_platform(Rect2(x, 530, 140, 70), false)
	for at in [Vector2(190, 573), Vector2(768, 573)]:
		var object := ThrowableObject.new()
		object.definition = ThrowableCatalog.DEFINITIONS[2]
		object.position = at
		object.respawn_delay = 2.8
		object.recovery_bounds = Rect2(40, -200, 1200, 1050)
		add_child(object)
		pine_stations.append(object)
	boss = CampaignBoss.new()
	boss.config.assign(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/worlds/%s/boss.json" % DEFINITION.world_id)))
	boss.position = Vector2(986, 600)
	add_child(boss)
	boss.defeated.connect(_on_guardian_defeated)
	boss.warning_started.connect(func(text: String): hint_requested.emit(text))
	if is_instance_valid(exit_door):
		exit_door.queue_free()



func _build_keys() -> void:
	pass


func _build_markers() -> void:
	pass


func start(hero: DiegoPlayer) -> void:
	super.start(hero)
	boss.hero = hero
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
	for object in pine_stations:
		object.reset_to_spawn()
	boss.reset_encounter()
	boss.begin_encounter()


func _on_guardian_defeated() -> void:
	if completed:
		return
	completed = true
	player.celebrate()
	level_completed.emit(DEFINITION.level_id, {"seconds": seconds, "boss": DEFINITION.level_id})
