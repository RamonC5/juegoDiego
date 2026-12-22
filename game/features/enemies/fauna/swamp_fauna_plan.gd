extends RefCounted
## El Pantano conserva el inventario compuesto, pero valida sus apoyos después
## de abrir el canal nuevo. Una plaza terrestre existente se usa en bajamar:
## el cuerpo emerge de debajo del fango solo cuando éste es transitable.

const MUD_INDEX_META := &"swamp_mud_ambush_index"
const RELOCATED_META := &"swamp_fauna_relocated"
const MEDIUM_META := &"swamp_fauna_medium"


static func prepare(stage: ForestStage) -> void:
	if stage.DEFINITION.world_id != "world_06" or stage.DEFINITION.level_number not in [1, 2, 3]:
		return
	var route := stage.DEFINITION
	var points: Array[Vector4] = route.enemy_spawns.duplicate()
	var moved := {}
	var mud_index := -1
	var tide := stage.get_node_or_null("MuelleBajamar") as Node2D
	# Un Lodolapo de tierra ya existente, no otro cuerpo encima del paso.
	# Queda debajo del lecho en pleamar y sale solo en el carril inferior.
	if route.level_number == 2 and tide != null:
		var anchor: float = tide.position.x + float(tide.get("width")) * 0.5
		var y: float = float(tide.call("mud_surface")) if tide.has_method("mud_surface") else tide.position.y + 48.0
		var distance := INF
		# Las plazas adicionales históricas y la primera práctica permanecen.
		var old_count := stage.route_pacing.compact(stage.original_definition).enemy_spawns.size()
		for i in range(1, old_count):
			if route.enemy_kinds[i] != "lodolapo" or absf(points[i].x - anchor) < 280.0:
				continue
			var score := absf(points[i].x - anchor)
			if score < distance:
				mud_index = i
				distance = score
		if mud_index >= 0:
			moved[mud_index] = points[mud_index]
			points[mud_index] = Vector4(anchor, y, anchor - 58.0, anchor + 58.0)
			stage.set_meta(MUD_INDEX_META, mud_index)
		else:
			push_error("Pantano: falta un Lodolapo existente para el vado de bajamar.")

	# La garganta de 6-1 sustituye una parte de un banco sólido. No dejar
	# un terrestre al fondo ni una patrulla que marche al embarcadero.
	for i in points.size():
		if i == mud_index or BiomeFauna.profile(route.enemy_kinds[i]).habitat != "ground":
			continue
		var at := points[i]
		if stage.DEFINITION.ground_sections.any(func(bank: Rect2): return absf(at.y - bank.position.y) < 1.0 \
				and at.x >= bank.position.x and at.x <= bank.end.x):
			continue
		# No intervenir sobre repisas históricas que siguen teniendo apoyo.
		if stage.DEFINITION.raised_platforms.any(func(bank: Rect2): return absf(at.y - bank.position.y) < 1.0 \
				and at.x >= bank.position.x and at.x <= bank.end.x):
			continue
		var pick := _ground_recovery_site(stage, points, i, at)
		if pick == Vector4.ZERO:
			push_error("Pantano: la plaza %d ha perdido su apoyo y no tiene alternativa segura." % i)
			continue
		moved[i] = at
		points[i] = pick
	if not moved.is_empty():
		var updated := route.duplicate() as ForestLevelDefinition
		updated.enemy_spawns = points
		stage.DEFINITION = updated
	stage.set_meta(RELOCATED_META, moved)

	# Un cuerpo mediano por etapa externa, no inflar toda la especie.
	# En 6-2 se mantiene el Raizanco de gran formato ya existente.
	if route.level_number in [1, 3]:
		var species := "lodolapo" if route.level_number == 1 else "cascarisco"
		var target := lerpf(route.spawn.x, route.goal.x, 0.40 if route.level_number == 1 else 0.64)
		var candidate := -1
		var score := 2100.0
		for i in range(1, points.size()):
			if route.enemy_kinds[i] != species:
				continue
			var at := points[i]
			if not _ordinary_safe_ground(stage, Vector4(at.x, at.y, at.x - 100, at.x + 100), points, i, false):
				continue
			var distance := absf(target - at.x)
			if distance < score:
				candidate = i
				score = distance
		if candidate >= 0:
			stage.set_meta(MEDIUM_META, candidate)


static func _ordinary_safe_ground(stage: ForestStage, at: Vector4, points: Array[Vector4], index: int, strong := true) -> bool:
	if not stage.DEFINITION.ground_sections.any(func(bank: Rect2): return absf(at.y - bank.position.y) < 1.0 \
			and at.z > bank.position.x + 70.0 and at.w < bank.end.x - 70.0):
		return false
	if at.z < stage.DEFINITION.spawn.x + 730.0 or at.w > stage.DEFINITION.goal.x - 420.0:
		return false
	for clear in stage.authored_rest_positions():
		if absf(at.x - clear.x) < 380.0:
			return false
	for key in stage.DEFINITION.key_positions:
		if absf(at.x - key.x) < (330.0 if strong else 270.0):
			return false
	var secret := (stage as CampaignStage).campaign_secret
	if is_instance_valid(secret) and at.w > secret.position.x - 180.0 and at.z < secret.position.x + CampaignSecret.WIDTH + 180.0:
		return false
	for child in stage.get_children():
		if child is RootSwamp:
			if absf(at.x - child.near_bank.x) < 260.0 or absf(at.x - child.far_bank.x) < 260.0:
				return false
	for i in points.size():
		if i != index and absf(points[i].x - at.x) < 250.0 and absf(points[i].y - at.y) < 130.0:
			return false
	return true


static func _ground_recovery_site(stage: ForestStage, points: Array[Vector4], index: int, before: Vector4) -> Vector4:
	var score := INF
	var selected := Vector4.ZERO
	for bank in stage.DEFINITION.ground_sections:
		var lo := bank.position.x + 180.0
		var hi := bank.end.x - 180.0
		if hi < lo:
			continue
		var count := maxi(1, ceili((hi - lo) / 40.0) + 1)
		for step in count:
			var x := lerpf(lo, hi, 0.5 if count == 1 else float(step) / (count - 1))
			if absf(x - before.x) >= score:
				continue
			var at := Vector4(x, bank.position.y, x - 76.0, x + 76.0)
			if _ordinary_safe_ground(stage, at, points, index):
				score = absf(x - before.x)
				selected = at
	return selected


static func profile(stage: ForestStage, index: int, design: Dictionary) -> Dictionary:
	if index == int(stage.get_meta(MUD_INDEX_META, -1)):
		return design.merged({"swamp_mud_hunter": true, "movement": "anchor", "reach": 116.0,
			"windup": 1.05, "recovery": 2.45,
			"warning": "Burbujas en el barro, sale la cabeza; después hincha la papada.",
			"counter": "Espera a que salga, salta su lengua o asciende a una raíz."}, true)
	if index == int(stage.get_meta(MEDIUM_META, -1)):
		var air := bool(design.get("habitat") != "ground")
		if not air:
			return design.merged({"swamp_size_rank": &"mediano", "height": 65.0,
				"half_width": 40.0 if str(design.id) == "lodolapo" else 35.0,
				"windup": maxf(1.0, float(design.windup)), "recovery": maxf(2.1, float(design.recovery)),
				"reach": float(design.reach) + 20.0, "speed": float(design.speed) * 0.88}, true)
	return design
