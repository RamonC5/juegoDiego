class_name ForestBossStage
extends ForestStage
## Claro posterior a las tres aventuras: reintento local, sin farol adicional.

var boss: NudorBoss
var spring_branch: ForestSpringBranch
const LIFT_BRANCH := preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/canopy_limb_v003.webp")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	respawn_position = DEFINITION.spawn
	for section in DEFINITION.ground_sections:
		_add_platform(section, true)
	for x in [-40.0, DEFINITION.width + 40.0]:
		_add_platform(Rect2(x - 40, -600, 80, 2000), true, false)
	# El mismo raster ambiental del recorrido, sin portones ni llaves de otro intento.
	for x in [90.0, 310.0, 790.0, 1200.0]:
		_prop(1, Vector2(x, 610), 120, -4)
	_prop(0, Vector2(1180, 600), 570, -5)
	# La liana tiene una rama visible unida al tronco central desde que
	# arranca la escena. El apoyo está en el plano del dosel, no es pisable.
	var anchor_tree := _prop(0, Vector2(437, 600), 542, -7)
	anchor_tree.modulate = Color(0.78, 0.88, 0.78)
	var anchor_branch := Sprite2D.new()
	anchor_branch.name = "NudorVineAnchor"
	anchor_branch.texture = LIFT_BRANCH
	anchor_branch.position = Vector2(500, 140)
	anchor_branch.scale = Vector2.ONE * 0.38
	anchor_branch.z_index = -6
	add_child(anchor_branch)
	# Mismo impulso que en el Bosque: permite pasar sobre el barrido.
	# La raíz vertical de Nudor sigue obligando a salir de una posición fija.
	_prop(0, Vector2(165, 600), 295, -5)
	var branch := ForestSpringBranch.new()
	branch.name = "NudorSweepBranch"
	branch.stage = self
	branch.position = Vector2(193.0, 504.0)
	add_child(branch)
	spring_branch = branch
	_build_boss_supplies(Vector2(310, 574), Vector2(760, 574), 1.6, Rect2(70, -200, 1130, 1050))
	boss = NudorBoss.new()
	boss.position = Vector2(1010, 600)
	boss.arena_left = 90.0
	boss.arena_right = 1240.0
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
	_reset_boss_supplies()
	if is_instance_valid(spring_branch):
		spring_branch.reset_motion()
	boss.reset_encounter()
	boss.begin_encounter()
	hint_requested.emit("Nudor vuelve a empezar. Conservas las hojas y el equipo. Los objetos vuelven a su sitio.")


func _on_boss_defeated() -> void:
	if completed:
		return
	completed = true
	player.celebrate()
	level_completed.emit(DEFINITION.level_id, {"seconds": seconds, "boss": "nudor"})
