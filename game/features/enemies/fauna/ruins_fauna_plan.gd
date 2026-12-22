extends RefCounted
## Conserva el inventario compuesto; la galería exterior de la cámara óptica
## usa una plaza animal existente, con variante de escarabajo y corredor propio.

const SCARAB := &"ruins_scarab_index"
const MOVED := &"ruins_fauna_relocated"
const MEDIUM := &"ruins_fauna_medium"
const GALLERY_ROOM_X := 28005.0
const GALLERY_HOME := Vector4(27615.0, 555.0, 27515.0, 27715.0)
const GALLERY_LIMITS := Vector2(27420.0, 27840.0)
const GALLERY_REFUGE_X := GALLERY_ROOM_X - 105.0


static func prepare(stage: ForestStage) -> void:
	var layout := stage.DEFINITION
	if layout.world_id != "world_03" or layout.level_number not in [1, 2, 3]:
		return
	var sites: Array[Vector4] = layout.enemy_spawns
	if layout.level_number == 2:
		var gallery := stage.get_node_or_null("SolarPyramid/LluviaDeArena02") as Node2D
		# La cámara debe ser la óptica central real y no un laboratorio.
		if gallery == null or not is_equal_approx(gallery.position.x, GALLERY_ROOM_X):
			push_error("Ruinas: no se encuentra la galería óptica central.")
			return
		var candidate := -1
		var best := INF
		var reserved: Dictionary = stage.get_meta(&"journey_encounters", {})
		var entrances: Dictionary = stage.get_meta(&"fauna_entrances", {})
		var historical_count := stage.route_pacing.compact(stage.original_definition).enemy_spawns.size()
		for i in mini(historical_count, sites.size()):
			if layout.enemy_kinds[i] != "dunizco" or reserved.has(i) or entrances.has(i):
				continue
			var distance := absf(sites[i].x - GALLERY_HOME.x)
			if distance < best:
				best = distance
				candidate = i
		var clear := layout.ground_sections.any(func(bank: Rect2):
			return is_equal_approx(bank.position.y, 600.0) and bank.position.x + 55.0 < GALLERY_LIMITS.x 				and GALLERY_LIMITS.y < bank.end.x - 55.0)
		clear = clear and stage.authored_rest_positions().all(func(at: Vector2):
			return at.x < GALLERY_LIMITS.x - 300.0 or at.x > GALLERY_LIMITS.y + 300.0)
		for key in layout.key_positions:
			clear = clear and (key.x < GALLERY_LIMITS.x - 240.0 or key.x > GALLERY_LIMITS.y + 240.0)
		for i in sites.size():
			if i != candidate and sites[i].x > GALLERY_LIMITS.x - 270.0 and sites[i].x < GALLERY_LIMITS.y + 270.0:
				clear = false
		if candidate < 0 or not clear:
			push_error("Ruinas: la patrulla del escarabajo no cuenta con una plaza física segura.")
			return
		var updated := layout.duplicate() as ForestLevelDefinition
		var relocated: Array[Vector4] = sites.duplicate()
		relocated[candidate] = GALLERY_HOME
		updated.enemy_spawns = relocated
		stage.DEFINITION = updated
		stage.set_meta(SCARAB, candidate)
		stage.set_meta(MOVED, {candidate: sites[candidate]})
		return
	# Un animal mediano fuera de salas de llave, no agrandar todas las
	# especies. El Pilastrón de gran formato de 3-2 sigue siendo el original.
	var species := "dunizco" if layout.level_number == 1 else "solrueda"
	var target := 29325.0 if layout.level_number == 1 else 37130.0
	var medium := -1
	var distance := 1500.0
	var roles: Dictionary = stage.get_meta(&"journey_encounters", {})
	for i in sites.size():
		if layout.enemy_kinds[i] != species or roles.has(i):
			continue
		var at := sites[i]
		var fit := layout.ground_sections.any(func(bank: Rect2):
			return is_equal_approx(bank.position.y, at.y) and at.z > bank.position.x + 70 and at.w < bank.end.x - 70)
		fit = fit and stage.authored_rest_positions().all(func(clear: Vector2):
			return absf(at.x - clear.x) >= 500.0)
		fit = fit and layout.key_positions.all(func(key: Vector2): return absf(at.x - key.x) >= 600.0)
		if fit and absf(at.x - target) < distance:
			distance = absf(at.x - target)
			medium = i
	if medium >= 0:
		stage.set_meta(MEDIUM, medium)


static func profile(stage: ForestStage, index: int, design: Dictionary) -> Dictionary:
	if index == int(stage.get_meta(SCARAB, -1)):
		# Briznón era un escarabajo del prototipo, no una especie activa
		# del compositor 3/4/5. Reutiliza su raster, dos alas y pose
		# original, sin alterar el ID de esta plaza de Dunizco.
		return design.merged({
			"ruins_variant": &"scarab", "name": "Escarabajo de la galería",
			"texture": preload("res://game/assets/textures/characters/briznon/idle_v002.webp"),
			"habitat": "air", "movement": "glide", "attack": "dive",
			"windup": 1.25, "recovery": 2.65, "reach": 188.0, "speed": 82.0,
			"height": 56.0, "half_width": 31.0, "faces_left": false,
			"warning": "Frena en el aire y señala un descenso corto antes de lanzarse.",
			"counter": "Salta su vuelo rasante, retrocede o espera en la entrada a la cámara.",
			"color": Color("e6c88c")
		}, true)
	if index == int(stage.get_meta(MEDIUM, -1)):
		var h := 58.0 if str(design.id) == "dunizco" else 72.0
		return design.merged({"ruins_size_rank": &"mediano", "height": h,
			"half_width": float(design.half_width) * h / float(design.height),
			"windup": maxf(1.0, float(design.windup)), "recovery": maxf(2.15, float(design.recovery)),
			"speed": float(design.speed) * 0.88, "reach": float(design.reach) + 10.0}, true)
	return design
