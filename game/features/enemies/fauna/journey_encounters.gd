extends RefCounted
## Plan de lectura de la ruta principal. Coge dos cuerpos que ya existen: uno
## para aprender sin presión y otro cerca de la dinámica propia de la fase.
## No añade especies, instancias, puertas, premios ni reglas de guardado.

const LESSON := &"practica"
const CROSSING := &"cruce"
const PLANS := {
	"world_01": ["lenguin", "bananeco", "ramas"],
	"world_02": ["pinzamarea", "brincamar", "corriente"],
	"world_03": ["arcilon", "tablizo", "espejos"],
	"world_04": ["patifilo", "copalud", "derrape"],
	"world_05": ["geodin", "pulsarra", "eco"],
	"world_06": ["lodolapo", "nenuflig", "balance"],
	"world_07": ["nubalto", "cometin", "viento"],
	"world_08": ["carbonujo", "forjillo", "presion"],
}


# Vincular al cruce un ataque que haga tomar una decisión distinta según
# fase. Las especies nuevas siguen entrando donde ya estaban autorizadas:
# se eligen plazas físicas existentes, no se crean reemplazos.
const CROSSING_FOCUS := {
	"world_01": ["bananeco", "avellanin", "trompiz"],
	"world_03": ["tablizo", "pilastron", "arcilon"],
	"world_04": ["copalud", "patifilo", "copalud"],
	"world_05": ["geodin", "prismaleta", "resonajo"],
	"world_06": ["nenuflig", "raizanco", "cascarisco"],
	"world_07": ["cometin", "giravela", "trompaviento"],
	"world_08": ["obsidionte", "forjillo", "cenizal"],
}


static func prepare(stage: ForestStage) -> void:
	if stage.DEFINITION.world_id == "world_07":
		load("res://game/features/enemies/fauna/sky_fauna_plan.gd").prepare(stage)
	_prepare_lessons(stage)
	load("res://game/features/enemies/fauna/fauna_entrance_plan.gd").prepare(stage)
	if stage.DEFINITION.world_id == "world_07":
		load("res://game/features/enemies/fauna/sky_fauna_plan.gd").decorate(stage)


static func _prepare_lessons(stage: ForestStage) -> void:
	var definition := stage.DEFINITION
	var plan: Array = PLANS.get(definition.world_id, [])
	if plan.is_empty() or definition.level_number not in [1, 2, 3]:
		return
	var sites := definition.enemy_spawns
	if sites.size() < 2:
		return
	var span := definition.goal.x - definition.spawn.x
	var feature: Vector2 = stage.get_meta(&"route_feature_preview",
		Vector2(definition.spawn.x + span * 0.32, 600.0))
	var candidate := _closest(definition, definition.spawn.x + 660.0,
		str(plan[0]), 1400.0, -1, true, true)
	if candidate == -1:
		candidate = _closest(definition, definition.spawn.x + span * 0.12, "", 2000, -1, true, true)
	var focus: Array = CROSSING_FOCUS.get(definition.world_id, [])
	var target_kind: String = str(plan[1]) if focus.is_empty() else str(focus[definition.level_number - 1])
	var crossing := _closest(definition, feature.x, target_kind, 3500.0 if definition.world_id == "world_01" else 1540.0, candidate, false, false)
	if crossing == -1:
		crossing = _closest(definition, feature.x, "", 2400, candidate, false, false)
	var reserved_swim_x := feature.x
	if definition.world_id == "world_02":
		# La primera experiencia es la balsa real, no un pez detrás del
		# pecio. El suelo y los sitios de nado no se tocan al componerla.
		var zone = stage.get("dive_waters")
		var best := INF
		for i in sites.size():
			if i == candidate or definition.enemy_kinds[i] != "brincamar":
				continue
			var point := sites[i]
			for volume in zone:
				if not volume.sealed and volume.covers_x(point.x) and point.y - 20 > volume.surface_y() and point.x < best:
					best = point.x
					crossing = i
		if crossing >= 0:
			reserved_swim_x = sites[crossing].x
	var roles := {}
	if candidate >= 0:
		roles[candidate] = {"role": LESSON, "feature": StringName(plan[2]), "near_x": sites[candidate].x}
	if crossing >= 0:
		roles[crossing] = {"role": CROSSING, "feature": StringName(plan[2]), "near_x": reserved_swim_x}
	stage.set_meta(&"journey_encounters", roles)

	# Recolocar un guardián de suelo hacia el tramo de juego que enseña,
	# no sacar un ave de su vuelo ni mover las plazas expresas o históricas.
	if definition.world_id in ["world_01", "world_02", "world_07"] or crossing < 0:
		return
	var site := sites[crossing]
	var id := definition.enemy_kinds[crossing]
	if absf(site.x - feature.x) > 1760.0 or absf(site.y - 600.0) > 0.1 \
			or str(BiomeFauna.profile(id).get("habitat")) != "ground" or _authored_slot(stage, crossing, site):
		return
	var aim := move_toward(site.x, feature.x + 267.0, 125.0)
	var offset := snappedf(aim - site.x, 5.0)
	if absf(offset) < 30.0:
		return
	var moved := site + Vector4(offset, 0, offset, offset)
	var protected := definition.checkpoints + definition.key_positions
	var good := definition.ground_sections.any(func(ground: Rect2):
		return absf(ground.position.y - moved.y) < 0.1 and ground.position.x + 41 < moved.z and moved.w < ground.end.x - 41)
	good = good and not protected.any(func(p: Vector2): return p.x > moved.z - 230.0 and p.x < moved.w + 230.0)
	if definition.secret_grove.x > 0.0 and moved.w > definition.secret_grove.x - 180.0 \
			and moved.z < definition.secret_grove.x + 1800.0:
		good = false
	for i in sites.size():
		if i != crossing and absf(sites[i].y - moved.y) < 60.0 and absf(sites[i].x - moved.x) < 220.0:
			good = false
	if definition.level_number > 1:
		var active := BiomeFauna.active_roster(int(definition.world_id.get_slice("_", 1)), definition.level_number)
		if id == str(active.back().id) and moved.z < BiomeFauna.newcomer_gate(definition, active.back()):
			good = false
	if good:
		var updated := definition.duplicate() as ForestLevelDefinition
		var placements: Array[Vector4] = sites.duplicate()
		placements[crossing] = moved
		updated.enemy_spawns = placements
		stage.DEFINITION = updated


static func _authored_slot(stage: ForestStage, index: int, site: Vector4) -> bool:
	var original := stage.original_definition
	var pace := stage.route_pacing
	if original == null or pace == null:
		return true
	var compact := pace.compact(original)
	# Índices restantes incluyen las visitas añadidas por EnemyEncounters.
	if index >= compact.enemy_spawns.size():
		return true
	var world := int(stage.DEFINITION.world_id.get_slice("_", 1))
	var source: Script = BiomeFauna._source(world)
	for authored in source.placements(world, stage.DEFINITION.level_number):
		if is_equal_approx(site.x, pace.project(float(authored.x))) and is_equal_approx(site.y, float(authored.y)):
			return true
	return false


static func _closest(definition: ForestLevelDefinition, target: float, preferred: String, kind_bonus: float,
		exclude: int, dry: bool, early: bool) -> int:
	var chosen := -1
	var closest := INF
	var patrols := definition.enemy_spawns
	var kinds := definition.enemy_kinds
	var excluded_kind := kinds[exclude] if exclude >= 0 else ""
	for i in patrols.size():
		var at := patrols[i]
		var kind := kinds[i]
		if i == exclude or (exclude >= 0 and kind == excluded_kind):
			continue
		if at.x < definition.spawn.x + 265.0 or at.x > definition.goal.x - 360.0:
			continue
		if dry and at.y != 600.0:
			continue
		if early and at.x > lerpf(definition.spawn.x, definition.goal.x, 0.20):
			continue
		if definition.checkpoints.any(func(p: Vector2): return absf(at.x - p.x) < 310.0):
			continue
		var distance := absf(at.x - target)
		if kind == preferred and distance < 3900.0:
			distance -= kind_bonus
		if distance < closest:
			chosen = i
			closest = distance
	return chosen
