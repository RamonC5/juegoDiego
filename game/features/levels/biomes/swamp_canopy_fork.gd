extends Node2D
## Alternativa de manglar sobre un cauce navegable existente. Solo seis
## cauces ordinarios de W6: ningún techo/compuerta ni amarre de misión.
const ART := preload("res://game/features/levels/biomes/swamp_water_art.gd")
const TRACKS := [
	[&"pantano_1_drift_3", &"pantano_1_channel_12"],
	[&"pantano_2_drift_0", &"pantano_2_drift_9"],
	[&"pantano_3_channel_2", &"pantano_3_drift_5"],
]
# Cada cauce alterna ascenso, caída y recuperación, no una rampa idéntica.
# Los techos interiores quedan por encima del ápice de embarque sencillo.
const HEIGHTS := [
	[[430.0, 392.0, 404.0, 438.0], [443.0, 405.0, 371.0, 418.0]],
	[[414.0, 447.0, 392.0, 432.0], [428.0, 371.0, 412.0, 445.0]],
	[[428.0, 362.0, 396.0, 440.0], [414.0, 376.0, 345.0, 424.0]],
]
const WIDTHS := [
	[160.0, 152.0, 164.0, 155.0],
	[145.0, 168.0, 141.0, 152.0],
	[150.0, 135.0, 160.0, 146.0],
]

var crossing: RootSwamp
var fork_index: int
var phase: int
var rects: Array[Rect2] = [] # locales; borde = altura de los pies
var bodies: Array[StaticBody2D] = []
var plan: Dictionary


static func install(stage: ForestStage) -> void:
	if not stage._authored_campaign or stage.DEFINITION.world_id != "world_06":
		return
	var n := stage.DEFINITION.level_number
	if n < 1 or n > 3:
		return
	var forks: Array[Dictionary] = []
	for index in TRACKS[n-1].size():
		var id: StringName = TRACKS[n-1][index]
		for child in stage.get_children():
			var channel := child as RootSwamp
			if channel == null or channel.has_sluice or channel.raft.definition.platform_id != id:
				continue
			var fork := new()
			fork.name = "CopaNavegable%d" % (index + 1)
			fork.phase = n
			fork.fork_index = index
			fork.crossing = channel
			fork.position = Vector2(channel.near_bank.x, 0.0)
			stage.add_child(fork)
			forks.append(fork.plan)
			break
	if forks.size() != 2:
		push_error("Pantano: una bifurcación perdió su cauce físico de autoría")
	stage.set_meta(&"campaign_forks_v1", forks)


func _ready() -> void:
	z_index = -3 # raíces al fondo del plano jugable; actores y tronco delante.
	var span := crossing.far_bank.x - crossing.near_bank.x
	# Trepa desde la propia ribera, no se interpone en el salto de amarre.
	rects.append(Rect2(-196.0, 500.0, 130.0, 28.0))
	var heights: Array = HEIGHTS[phase-1][fork_index]
	for i in 4:
		var width: float = WIDTHS[phase-1][i]
		if fork_index == 1:
			width += [6.0, -8.0, 8.0, -4.0][i]
		var center := span * (0.13 + 0.245 * i)
		rects.append(Rect2(center - width * 0.5, float(heights[i]), width, 29.0))
	rects.append(Rect2(span + 66.0, 500.0, 130.0, 28.0))
	var points: Array[Vector2] = []
	var decks: Array[Rect2] = []
	for i in rects.size():
		var rect := rects[i]
		var foot := Vector2(rect.get_center().x, rect.position.y)
		var body := StaticBody2D.new()
		body.name = "RaizDeCopa%d" % (i + 1)
		body.position = rect.get_center()
		body.collision_layer = 1
		body.collision_mask = 0
		var fixture := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		fixture.shape = shape
		fixture.one_way_collision = true
		fixture.one_way_collision_margin = 8.0
		body.add_child(fixture)
		add_child(body)
		bodies.append(body)
		points.append(position + foot)
		decks.append(Rect2(position + rect.position, rect.size))
	var start := position + Vector2(-226.0, 600.0)
	var merge := position + Vector2(span + 226.0, 600.0)
	var raft := crossing.raft
	var high: Vector2 = points[3] - Vector2(0, 52.0)
	var low := position + Vector2(span * 0.54, 554.0)
	plan = {"id": "pantano_%d_copa_%d" % [phase, fork_index+1], "start": start, "merge": merge,
		"span": Vector2(position.x, position.x + span), "decks": decks, "bodies": bodies, "crossing": crossing,
		"paths": {"raíces altas": [start] + points + [merge],
			"balsa": [start, raft.definition.start_position, raft.definition.end_position, merge]},
		"rewards": [high, low]}
	queue_redraw()


func _draw() -> void:
	# Reutiliza el material auténtico de madera/musgo de Pantano. Las
	# raíces laterales nacen en la orilla y las del cauce se hunden en
	# el agua; la parte de contacto coincide exactamente con los cuerpos.
	for i in rects.size():
		var rect := rects[i]
		var water := 617.0 if i > 0 and i < rects.size() - 1 else 600.0
		ART.root_arch(self, rect, water, posmod(i+phase+fork_index, 2))


static func reward_routes(stage: ForestStage) -> void:
	var forks: Array = stage.get_meta(&"campaign_forks_v1", [])
	for fork: Dictionary in forks:
		var spots: Array = fork.rewards
		for i in spots.size():
			var at: Vector2 = spots[i]
			# Roster persistente: reubicar una hoja ordinaria cercana, nunca
			# generar otra ni quitar el premio explícito de un mecanismo.
			if stage.collectibles.any(func(item: ForestCollectible) -> bool: return item.position.distance_squared_to(at) < 70.0 * 70.0):
				continue
			var chosen: ForestCollectible
			var distance := INF
			for item in stage.collectibles:
				if item.crystal or str(item.get_meta(&"route_pickup", "")) not in ["salto", ""]:
					continue
				if item.position.x < stage.DEFINITION.spawn.x + 780.0 or item.position.x > stage.DEFINITION.goal.x - 350.0:
					continue
				if forks.any(func(f: Dictionary) -> bool: return f.start.x < item.position.x and item.position.x < f.merge.x):
					continue
				var dx := absf(item.position.x - at.x)
				if dx < distance:
					distance = dx
					chosen = item
			if is_instance_valid(chosen):
				chosen.position = at
				chosen.set_meta(&"route_pickup", "copa del mangle" if i == 0 else "cauce del tronco")
