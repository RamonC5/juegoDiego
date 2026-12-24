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
	# La revisión del recorrido conserva las plazas #8 y #14 de 3-1,
	# pero cambia la cota de sus repisas. Sólo reajustar cuando el nuevo
	# apoyo esté realmente presente en la definición compuesta.
	if layout.level_number == 1:
		_fit_revision_supports(stage)
		layout = stage.DEFINITION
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


static func _fit_revision_supports(stage: ForestStage) -> void:
	var layout := stage.DEFINITION
	var points: Array[Vector4] = layout.enemy_spawns.duplicate()
	var moved := {}
	for item in [[8, 17860.0, 450.0], [14, 33945.0, 520.0]]:
		var index: int = item[0]
		var at := points[index]
		if layout.enemy_kinds[index] != "dunizco" or not is_equal_approx(at.x, float(item[1])):
			continue
		var margin := float(BiomeFauna.profile("dunizco").half_width) + 10.0
		for deck in layout.raised_platforms:
			if not is_equal_approx(deck.position.y, float(item[2])) or at.x < deck.position.x + margin or at.x > deck.end.x - margin:
				continue
			var moved_at := Vector4(at.x, deck.position.y, maxf(at.z, deck.position.x + margin), minf(at.w, deck.end.x - margin))
			if moved_at.z < moved_at.x and moved_at.w > moved_at.x and moved_at != at:
				moved[index] = at
				points[index] = moved_at
			break
	if not moved.is_empty():
		var updated := layout.duplicate() as ForestLevelDefinition
		updated.enemy_spawns = points
		stage.DEFINITION = updated
		stage.set_meta(MOVED, moved)


static func profile(stage: ForestStage, index: int, design: Dictionary) -> Dictionary:
	var phase := stage.DEFINITION.level_number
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
			"warning": "Aletea hacia Diego y retrae las alas antes de lanzarse.",
			"counter": "Salta su vuelo rasante, retrocede o espera en la entrada a la cámara.",
			"color": Color("e6c88c")
		}, true)
	var result := design
	if index == int(stage.get_meta(MEDIUM, -1)):
		var h := 58.0 if str(design.id) == "dunizco" else 72.0
		result = design.merged({"ruins_size_rank": &"mediano", "height": h,
			"half_width": float(design.half_width) * h / float(design.height),
			"windup": maxf(1.0, float(design.windup)), "recovery": maxf(2.15, float(design.recovery)),
			"speed": float(design.speed) * 0.88, "reach": float(design.reach) + 10.0}, true)
	# Enseñar el soplo raso antes de los arcos de polvo. La primera
	# vasija se afianza donde está: no invade a la segunda práctica.
	if str(result.id) == "arcilon":
		var low := (phase == 1 and index in [1,3]) or (phase == 2 and index == 14) or (phase == 3 and index == 15)
		if low:
			return result.merged({"ruins_tactic": &"sand_skim", "reach": 132.0,
				"movement": "anchor" if phase == 1 and index == 1 else result.movement,
				"windup": maxf(1.12, float(result.windup)), "recovery": maxf(2.05, float(result.recovery)),
				"warning": "Baja el pico y emite un soplo bajo de polvo.",
				"counter": "Salta por encima del soplo bajo o espera a que se disipe."}, true)
		return result.merged({"ruins_tactic": &"sand_loft", "windup": maxf(0.98, float(result.windup)),
			"warning": "Alza el pico, toma aire y suelta el polvo.",
			"counter": "Lee el gesto del pico; espera o cambia de lado cuando suelta el polvo."}, true)
	# Después del gran Pilastrón de alta presencia, un único ejemplar
	# de tamaño intermedio lanza una onda frontal, no otro golpe doble
	# a ambos lados. Conserva el cuerpo y el pisotón de la misma plaza.
	if str(result.id) == "pilastron" and phase == 2 and index == 11:
		return result.merged({"ruins_tactic": &"front_wave", "ruins_size_rank": &"mediano",
			"height": 82.0, "half_width": 30.0, "reach": 148.0,
			"speed": 37.0, "windup": 1.26, "recovery": 2.60,
			"warning": "Afirma los pies y alza los puños: pasa una onda por delante.",
			"counter": "Salta una vez sobre el frente; detrás de la onda vuelve el paso seguro."}, true)
	# El zorro terrestre, distinto del escarabajo, anuncia su arco
	# físico completo y vuelve al mismo apoyo. Mantiene alcance, cuerpo
	# y plazas ordinarias, incluso las dos repisas de altura nueva.
	if str(result.id) == "dunizco":
		return result.merged({"ruins_tactic": &"fixed_leap", "windup": maxf(0.98,float(result.windup)),
			"warning": "Orienta la cabeza hacia Diego y flexiona las patas antes de despegar.",
			"counter": "Retrocede, salta por encima o espera su recuperación."},true)
	# La columna histórica (incluida la gigante de 116) conserva su
	# golpe bilateral, pero el aviso dibuja ambos apoyos verdaderos.
	if str(result.id) == "pilastron":
		return result.merged({"ruins_tactic": &"ground_pulse",
			"warning": "Afirma los pies: dos ondas de polvo se extienden a ras del suelo.",
			"counter": "Salta el ancho de las dos ondas; puedes pasar al terminar."},true)
	# Los dos Tablizos que miran los cruces alternativos esperan a que
	# haya un apoyo real de aterrizaje. No herir al pasajero sobre la losa
	# móvil sin escape, ni castigarlo nada más tocar tierra.
	var fork_slot: Dictionary = stage.get_meta(&"campaign_fork_fauna_slots_v2",{}).get(index,{})
	var fork_id := String(fork_slot.get("id",""))
	var ferry_guard := fork_id in ["acueducto_roto/galerias_expedicion","puerta_rampas/galerias_expedicion"]
	if str(result.id) == "tablizo" and ((phase == 2 and index == 4) or (phase == 3 and index == 12) or ferry_guard):
		var guarded := result.merged({"ruins_tactic": &"landing_guard", "windup": maxf(1.15, float(result.windup)),
			"recovery": maxf(2.40, float(result.recovery))}, true)
		if fork_id == "puerta_rampas/galerias_expedicion":
			# Guardia del desembarco final; el primer estrecho y la
			# pequeña bancada de los dos ferries quedan recuperables.
			# Persigue en su propio vano, no emigra al estribo anterior.
			var region: Rect2 = fork_slot.regions[0]
			guarded["ruins_ferry_landing_domain"] = Vector2(region.end.x-340.0,region.end.x-32.0)
		return guarded
	if str(result.id) == "solrueda":
		var returning := phase == 3 and index == int(stage.get_meta(MEDIUM, -1))
		return result.merged({"ruins_tactic": &"return_roll" if returning else &"fixed_roll",
			"windup": maxf(1.15, float(result.windup)), "recovery": maxf(2.25, float(result.recovery)),
			"warning": "Se orienta hacia Diego e inclina el núcleo antes de tomar impulso.",
			"counter": "Salta sobre el disco. El mediano frena y toma nuevo impulso antes de regresar."
				if returning else "Salta sobre el disco o pasa durante el descanso."}, true)
	return result
