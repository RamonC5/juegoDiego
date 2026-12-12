class_name CoralBossStage
extends CoralStage
## La arena es un encuentro propio; reiniciar no consume llaves ni completa otra vez 2-3.

var boss: CorazanBoss


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	respawn_position = DEFINITION.spawn
	for section in DEFINITION.ground_sections:
		_add_platform(section, true)
	for x in [-40.0, DEFINITION.width + 40.0]:
		_add_platform(Rect2(x - 40, -600, 80, 2000), true, false)
	for rock in [Rect2(267, 530, 140, 70), Rect2(581, 530, 140, 70)]:
		_add_platform(rock, false)
	for at in [Vector2(191, 573), Vector2(768, 573)]:
		var object := ThrowableObject.new()
		object.definition = ThrowableCatalog.DEFINITIONS[2]
		object.position = at
		object.respawn_delay = 2.8
		object.recovery_bounds = Rect2(55, -200, 1165, 1050)
		add_child(object)
		pine_stations.append(object)
	boss = CorazanBoss.new()
	boss.position = Vector2(986, 600)
	add_child(boss)
	boss.defeated.connect(_on_boss_defeated)
	_build_collection_rewards()


func start(hero: DiegoPlayer) -> void:
	player = hero
	player.position = respawn_position
	player.fall_limit_y = 980.0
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
	for object in pine_stations:
		object.reset_to_spawn()
	boss.reset_encounter()
	boss.begin_encounter()
	hint_requested.emit("Puedes repetir el combate. Los dos objetos vuelven a su sitio.")


func _on_boss_defeated() -> void:
	if completed:
		return
	completed = true
	player.celebrate()
	level_completed.emit(DEFINITION.level_id, {"seconds": seconds, "boss": "corazan"})
