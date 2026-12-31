class_name ForestBossStage
extends ForestStage
## Claro posterior a las tres aventuras: reintento local, sin farol adicional.

const FAMILY_NUDOR := preload("res://game/features/bosses/nudor_infantil.gd")
var boss: FAMILY_NUDOR
var spring_branch: ForestSpringBranch
var middle_branch: ForestSpringBranch
var rescue_vines: Array[ForestSwingingVine] = []
# Mundo, no coordenadas de pantalla. El controlador compartido sólo cobra
# debajo de las horquetas; nunca limita el movimiento horizontal.
var v3_lips := Vector2(24, 1312)
var v3_rescue_position := Vector2(655, 598)
const LEDGE_DEPTH := 684.0
const LEDGE_WIDTH := 96.0
const BLUFF := preload("res://game/features/bosses/nudor_bluff.gd")
const FORK := preload("res://game/features/bosses/nudor_fork.gd")
var exit_bough := Sprite2D.new()
const BOUGH_CLOSED := 1.07
const BOUGH_OPEN := -0.22
const LIFT_BRANCH := preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/canopy_limb_v003.webp")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	respawn_position = DEFINITION.spawn
	# Macizo finito: la cara lateral termina en el labio, no en una pared
	# transparente de dos kilómetros. El relieve anterior de las aventuras
	# sigue intacto: estos tres sólidos son exclusivos del claro del guardián.
	var bluff := BLUFF.new()
	bluff.name = "CorteDeRocaYRaices"
	bluff.position = Vector2(v3_lips.x, 600)
	bluff.width = v3_lips.y - v3_lips.x
	add_child(bluff)
	for side: int in [-1, 1]:
		var fork := FORK.new()
		fork.name = "HorquetaIzquierda" if side < 0 else "HorquetaDerecha"
		fork.side = side
		fork.width = LEDGE_WIDTH
		fork.position = Vector2(v3_lips.x - 80 if side < 0 else v3_lips.y + 80, LEDGE_DEPTH)
		add_child(fork)
		rescue_vines.append(fork.vine)
	# El mismo raster ambiental del recorrido, sin portones ni llaves de otro intento.
	for x in [90.0, 310.0, 790.0, 1200.0]:
		_prop(1, Vector2(x, 610), 120, -4)
	var right_tree := _prop(0, Vector2(1180, 600), 570, -5)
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
	# La propia rama del roble derecho cierra el sendero del fondo, detrás
	# del plano jugable. Al liberar al guardián gira alrededor del tronco;
	# nunca aparenta ser una plataforma horizontal en la arena.
	exit_bough.name = "RamaDelSendero"
	exit_bough.texture = LIFT_BRANCH
	exit_bough.centered = false
	exit_bough.offset = Vector2(-14, -118)
	exit_bough.position = Vector2(1186, 426)
	exit_bough.scale = Vector2.ONE * 0.33
	exit_bough.rotation = BOUGH_CLOSED
	exit_bough.z_index = -3
	add_child(exit_bough)
	# Mismo impulso que en el Bosque: permite pasar sobre el barrido.
	# El balanceo de la liana continúa siendo opcional.
	_prop(0, Vector2(165, 600), 295, -5)
	var branch := ForestSpringBranch.new()
	branch.name = "NudorSweepBranch"
	branch.stage = self
	branch.illustrated_limb = true
	branch.position = Vector2(193.0, 504.0)
	add_child(branch)
	spring_branch = branch
	# La segunda horquilla da la vuelta al atajo por encima y permite que
	# la raíz vuelva por debajo. Existe antes de la invocación, nunca aparece
	# ya debajo de Diego. El contrafuerte sigue enterrado al flexionar.
	var support := Sprite2D.new()
	support.texture = FORK.BRACE
	support.name = "ContrafuerteDelDosel"
	support.centered = false
	support.position = Vector2(733, 489)
	support.scale = Vector2.ONE * 0.365
	support.z_index = -2
	add_child(support)
	middle_branch = ForestSpringBranch.new()
	middle_branch.name = "DesvioSobreLaRaiz"
	middle_branch.stage = self
	middle_branch.position = Vector2(795, 506)
	middle_branch.anchor_side = 1.0
	middle_branch.illustrated_limb = true
	add_child(middle_branch)
	_build_boss_supplies(Vector2(310, 574), Vector2(760, 574), 1.6, Rect2(70, -200, 1130, 1050))
	boss = FAMILY_NUDOR.new()
	boss.position = Vector2(1010, 600)
	boss.arena_left = 90.0
	boss.arena_right = 1240.0
	add_child(boss)
	boss.bind_trees(anchor_tree, right_tree)
	boss.defeated.connect(_on_boss_defeated)
	_build_collection_rewards()


func start(hero: DiegoPlayer) -> void:
	player = hero
	player.position = respawn_position
	player.fall_limit_y = 980.0
	for rope in rescue_vines:
		if not player.swinging_vines.has(rope): player.swinging_vines.append(rope)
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
		if boss.state == NudorBoss.State.RELEASE:
			var lift := smoothstep(0.06, 1.3, boss.state_seconds)
			exit_bough.rotation = lerpf(BOUGH_CLOSED, BOUGH_OPEN, 1.0 if boss.reduced_motion else lift)


func respawn_player() -> void:
	player.respawn(respawn_position)
	player.controls.block_current_physical()
	player.invulnerability = 1.5
	_reset_boss_supplies()
	for rope in rescue_vines: rope.reset_cycle()
	if is_instance_valid(spring_branch):
		spring_branch.reset_motion()
	if is_instance_valid(middle_branch):
		middle_branch.reset_motion()
	exit_bough.rotation = BOUGH_CLOSED
	boss.reset_encounter()
	boss.begin_encounter()


func _on_boss_defeated() -> void:
	if completed:
		return
	completed = true
	exit_bough.rotation = BOUGH_OPEN
	player.celebrate()
	level_completed.emit(DEFINITION.level_id, {"seconds": seconds, "boss": "nudor"})
