extends SceneTree
## Roster y geometría física de las 24 aventuras por el selector normal.
## Las victorias de la prueba desbloquean las escenas, no simulan una partida completa.

const LEGACY := ["terron", "moflete", "goteron", "noctilo", "vainete", "plumin", "remiendo", "pinzote", "chispero", "briznon"]
const FAUNA_PATH := "res://game/features/enemies/fauna/biome_fauna.gd"
const AUDIO_CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const INTRO_MINIMUM := 0.20

var _checks: int
var _failures: int
var _scenes: int
var _new_sites: int
var _all_kinds: Dictionary
var _textures: Dictionary
var _art_fingerprints: Dictionary
var _fauna: Script


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> bool:
	_checks += 1
	if not condition:
		_failures += 1
		push_error(message)
	return condition


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	_fauna = load(FAUNA_PATH) if ResourceLoader.exists(FAUNA_PATH, "Script") else null
	if not _check(_fauna != null, "Falta el catálogo ejecutable de fauna por bioma"):
		_finish()
		return
	if not _check(_fauna.get_script_method_list().any(func(method: Dictionary): return str(method.name) == "active_roster"),
			"Falta el reparto progresivo por aventura"):
		_finish()
		return
	var scratch := "user://biome-fauna-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch + ".json")
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	for world in range(1, 9):
		var world_id := "world_%02d" % world
		var roster: Array[Dictionary] = _fauna.roster(world)
		_check(roster.size() == 5, world_id + ": exactamente cinco especies en el catálogo")
		var expected := _verify_roster(world_id, roster)
		var seen := {}
		var previous := {}
		for level in range(1, 4):
			var id := "%s_level_%02d" % [world_id, level]
			var destination := ForestAdventureCatalog.scene_for(id, progress)
			if not _check(ResourceLoader.exists(destination, "PackedScene"), id + ": escena por el selector normal"):
				continue
			var main := (load(destination) as PackedScene).instantiate()
			main.collection_progress = CollectionProgress.new(scratch + ".collection")
			root.add_child(main)
			current_scene = main
			await physics_frame
			var stage: ForestStage = main.stage
			if _check(is_instance_valid(stage) and stage.DEFINITION.level_id == id, id + ": composición real cargada"):
				_scenes += 1
				var baseline := _verify_route(stage, main.level_definition)
				var allowed := _phase_roster(world, level, expected, id)
				var newcomer := _verify_nesting(allowed, previous, id, level)
				if id == "world_08_level_03":
					await _drain_volcanic_patrol(stage)
				elif id == "world_06_level_02":
					await _expose_swamp_patrol(stage)
				var counts := _verify_enemies(stage, baseline, expected, seen)
				_verify_progression(stage, counts, allowed, previous, newcomer)
				_verify_authored_sites(stage, baseline, allowed, newcomer)
				previous = counts
				await _verify_enemy_recreation(stage, newcomer)
				await _verify_lanterns(stage)
			main.queue_free()
			await process_frame
			progress.record_completion(id, {})
		_check(seen.size() == 5 and expected.keys().all(func(kind: String): return seen.has(kind)),
			world_id + ": la unión de las tres aventuras muestra sus cinco especies")
		progress.record_completion(world_id + "_boss", {})
	_check(_scenes == 24, "Se han instanciado las 24 aventuras")
	_check(_all_kinds.size() == 40 and _textures.size() == 40, "40 IDs y 40 recursos de arte sin reutilizar")
	_check(_new_sites > 0, "Hay ubicaciones específicas verificadas, no solo nombres nuevos")
	for suffix in [".json", ".json.bak", ".collection", ".collection.bak"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await AUDIO_CLEANUP.flush(self)
	_finish()


func _verify_roster(world_id: String, roster: Array[Dictionary]) -> Dictionary:
	var expected := {}
	var attacks := {}
	var movements := {}
	var habitats := {}
	for entry in roster:
		var kind := str(entry.get("id", ""))
		var context := "%s/%s" % [world_id, kind]
		_check(not kind.is_empty() and not LEGACY.has(kind) and not _all_kinds.has(kind), context + ": ID nuevo y exclusivo")
		_all_kinds[kind] = world_id
		expected[kind] = entry
		_check(_fauna.profile(kind) == entry, context + ": la búsqueda por ID devuelve esta misma especie")
		var attack := str(entry.get("attack", ""))
		var habitat := str(entry.get("habitat", ""))
		var movement := str(entry.get("movement", ""))
		_check(not attack.is_empty() and not movement.is_empty(), context + ": ataque y movimiento definidos")
		_check(habitat in ["ground", "air", "perch", "water"] and (habitat != "water" or world_id in ["world_02", "world_06"]), context + ": hábitat aplicable")
		_check(float(entry.get("windup", 0.0)) >= 0.28, context + ": tiempo de aviso antes del ataque")
		attacks[attack] = true
		movements[movement] = true
		habitats[habitat] = true
		var art: Variant = entry.get("texture")
		var path := art.resource_path as String if art is Texture2D else str(art)
		if _check(path.begins_with("res://game/assets/") and ResourceLoader.exists(path, "Texture2D"), context + ": arte importado y empaquetable"):
			var texture := ResourceLoader.load(path, "Texture2D") as Texture2D
			_check(texture != null and texture.get_width() > 0 and texture.get_height() > 0
				and not _textures.has(path), context + ": raster propio cargable")
			_textures[path] = kind
			var image := texture.get_image() if texture != null else null
			if _check(image != null and not image.is_empty() and image.get_used_rect().has_area(),
					context + ": el raster contiene píxeles visibles"):
				var hash := HashingContext.new()
				hash.start(HashingContext.HASH_SHA256)
				hash.update(image.get_data())
				var fingerprint := hash.finish().hex_encode()
				_check(not _art_fingerprints.has(fingerprint), context + ": no copia los píxeles de otra especie")
				_art_fingerprints[fingerprint] = kind
	_check(attacks.size() == 5 and movements.size() == 5,
		world_id + ": cinco ataques y cinco movimientos distintos, no variantes de color")
	_check(habitats.has("ground") and (habitats.has("air") or habitats.has("perch") or habitats.has("water")),
		world_id + ": encuentros terrestres y especiales")
	return expected


func _verify_route(stage: ForestStage, authored: ForestLevelDefinition) -> ForestLevelDefinition:
	var spec := stage.DEFINITION
	var id := spec.level_id
	var compact := RoutePacing.for_level(id).compact(authored)
	_check(stage.original_definition == authored and spec.width == compact.width and spec.spawn == compact.spawn
		and spec.goal == compact.goal and stage.exit_door.position == compact.goal and not stage.exit_door.is_open,
		id + ": mantiene el inicio, el recorte de ruta y la salida cerrada")
	var expected_keys := compact.key_positions.duplicate()
	if _has_ocean(stage):
		for idx in expected_keys.size():
			expected_keys[idx] = stage.call("ocean_point", expected_keys[idx])
	elif spec.world_id == "world_01":
		var routes: Array = stage.get_meta(&"canopy_key_routes", [])
		for idx in mini(expected_keys.size(), routes.size()):
			var branch: Vector2 = routes[idx][-1]
			expected_keys[idx].y = branch.y - 52.0
	elif spec.world_id == "world_03":
		expected_keys = preload("res://game/features/levels/biomes/solar_pyramid.gd").key_positions(spec.level_number)
	_check(spec.key_positions == expected_keys and spec.key_definition == compact.key_definition
		and stage.level_keys.size() == 3 and stage.authored_rest_positions() == compact.checkpoints
		and stage.checkpoint_positions().size() == 2,
		id + ": tres llaves del itinerario y dos faroles originales")
	for idx in stage.level_keys.size():
		var key := stage.level_keys[idx]
		_check(key.slot == idx and key.definition == compact.key_definition and key.position == expected_keys[idx]
			and not key.taken, "%s: la llave %d mantiene su índice, arte y posición prevista" % [id, idx + 1])
	_check(spec.secret_grove == compact.secret_grove and spec.canopy_secret == compact.canopy_secret
		and spec.fragment_ids == compact.fragment_ids and spec.fragment_positions == compact.fragment_positions
		and spec.crystal_positions == compact.crystal_positions,
		id + ": secretos y colección opcionales intactos")
	if stage is CampaignStage:
		var path := "res://game/data/worlds/%s/secret_%02d.json" % [spec.world_id, spec.level_number]
		var secret := (stage as CampaignStage).campaign_secret
		var design: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		_check(design is Dictionary and secret != null and not secret.solved
			and secret.position.x == stage.route_pacing.project(float(design.x))
			and secret.mode == str(design.mode), id + ": desvío de campaña conserva posición y reto")
	return EnemyEncounters.populate(compact, stage.route_pacing)


func _verify_enemies(stage: ForestStage, baseline: ForestLevelDefinition, expected: Dictionary, seen: Dictionary) -> Dictionary:
	var spec := stage.DEFINITION
	var id := spec.level_id
	# Consultar los nodos ya compuestos: tipar Coral aquí precarga recursos
	# cruzados del jugador y la definición antes de la escena en Godot 4.7.2.
	var has_ocean := _has_ocean(stage)
	_check(stage.enemies.size() == spec.enemy_spawns.size() and spec.enemy_spawns.size() == spec.enemy_kinds.size(),
		id + ": cada plaza tiene una instancia, origen y especie")
	_check(spec.enemy_spawns.size() >= baseline.enemy_spawns.size(), id + ": sin reducir el número de encuentros")
	if spec.world_id == "world_06":
		# Contrastar con el compositor independiente de las plazas antiguas.
		# El cazador de bajamar ocupa un índice, no infla ni reemplaza especies.
		var authored := BiomeFauna.populate(baseline, stage.route_pacing)
		var moved: Dictionary = stage.get_meta(&"swamp_fauna_relocated", {})
		_check(spec.enemy_kinds == authored.enemy_kinds and spec.enemy_spawns.size() == authored.enemy_spawns.size(),
			id + ": mismos índices, especies y censo antes/después de abrir el cauce")
		for idx in mini(spec.enemy_spawns.size(), authored.enemy_spawns.size()):
			if moved.has(idx):
				_check(moved[idx] == authored.enemy_spawns[idx] and spec.enemy_spawns[idx] != authored.enemy_spawns[idx],
					"%s #%d: el cambio se atribuye a su plaza histórica; se verifica luego el suelo físico" % [id, idx])
			else:
				# JourneyEncounters ya acercaba un guardián al cruce hasta 125px
				# antes de esta revisión. Exigir su desplazamiento exacto por
				# índice y avance; la geometría se verifica abajo como sitio nuevo.
				var expected_point := authored.enemy_spawns[idx]
				var role: Dictionary = stage.get_meta(&"journey_encounters", {}).get(idx, {})
				var old_crossing: bool = role.get("role", &"") == &"cruce" and absf(expected_point.y - 600.0) < 0.1
				var valid := spec.enemy_spawns[idx] == expected_point
				if old_crossing and not valid:
					var offset := snappedf(move_toward(expected_point.x, float(role.near_x) + 267.0, 125.0) - expected_point.x, 5.0)
					valid = absf(offset) >= 30.0 and absf(offset) <= 125.0 \
						and spec.enemy_spawns[idx] == expected_point + Vector4(offset, 0, offset, offset)
				_check(valid, "%s #%d: plaza intacta o ajuste histórico exacto del cruce" % [id, idx])
	var level_kinds := {}
	for idx in mini(stage.enemies.size(), spec.enemy_spawns.size()):
		var enemy := stage.enemies[idx]
		var point := spec.enemy_spawns[idx]
		var context := "%s #%d" % [id, idx]
		if not _check(is_instance_valid(enemy), context + ": malvado real presente"):
			continue
		context += " " + enemy.kind
		if not _check(expected.has(enemy.kind) and not LEGACY.has(enemy.kind), context + ": pertenece exclusivamente a este mundo"):
			continue
		seen[enemy.kind] = true
		level_kinds[enemy.kind] = int(level_kinds.get(enemy.kind, 0)) + 1
		_check(enemy.spawn_index == idx and enemy.has_visible_art(), context + ": índice estable y sprite visible")
		var entry: Dictionary = expected[enemy.kind]
		var sprite := enemy._visual.texture as AtlasTexture
		var art: Variant = entry.texture
		var art_path := art.resource_path as String if art is Texture2D else str(art)
		if id == "world_03_level_02" and idx == int(stage.get_meta(&"ruins_scarab_index", -1)):
			# Única variante aprobada por la spec: la plaza animal histórica
			# conserva su especie/índice, usa el raster original de escarabajo
			# y no se añade otro tipo al reparto. Verificar el origen de la
			# plaza anterior independientemente del nuevo controlador.
			var authored := BiomeFauna.populate(baseline, stage.route_pacing)
			var moved: Dictionary = stage.get_meta(&"ruins_fauna_relocated", {})
			_check(idx == 5 and enemy.kind == "dunizco" and authored.enemy_kinds[idx] == "dunizco"
				and moved.size() == 1 and moved.get(idx) == authored.enemy_spawns[idx]
				and spec.enemy_kinds == authored.enemy_kinds and spec.enemy_spawns.size() == authored.enemy_spawns.size()
				and point == Vector4(27615.0, 555.0, 27515.0, 27715.0),
				context + ": única plaza histórica que patrulla la galería exterior")
			art_path = "res://game/assets/textures/characters/briznon/idle_v002.webp"
		_check(sprite != null and sprite.atlas != null and sprite.atlas.resource_path == art_path,
			context + ": renderiza su raster, no otro de respaldo")
		var active_design: Variant = enemy.get("design")
		var habitat := str(active_design.get("habitat", entry.habitat)) if active_design is Dictionary else str(entry.habitat)
		_check(enemy.is_flyer() == (habitat != "ground"), context + ": el movimiento jugable coincide con el hábitat activo")
		if has_ocean and enemy.kind == "rayaleta":
			var volume := enemy.get("water") as Node2D
			_check(habitat == "water" and is_instance_valid(volume) and volume.sealed,
				context + ": la variante de raya del arrecife es completamente submarina")
		# Reconocer la geometría anterior sin fiarnos de un índice desplazado;
		# un cambio de hábitat se comprueba aunque el origen sea el mismo.
		var old_index := baseline.enemy_spawns.find(point)
		var same_habitat := old_index >= 0 and (baseline.enemy_kinds[old_index] in EnemyPursuitProfiles.FLYERS) == enemy.is_flyer()
		if same_habitat:
			continue
		_new_sites += 1
		_verify_new_site(stage, enemy, point, habitat, context)
	return level_kinds


func _phase_roster(world: int, level: int, world_roster: Dictionary, label: String) -> Dictionary:
	var by_id := {}
	var active: Array[Dictionary] = _fauna.active_roster(world, level)
	for entry in active:
		var kind := str(entry.get("id", ""))
		_check(world_roster.has(kind) and not by_id.has(kind), label + ": ficha activa de la especie correcta " + kind)
		by_id[kind] = entry
	_check(active.size() == level + 2 and by_id.size() == level + 2,
		label + ": el catálogo activa exactamente %d especies" % (level + 2))
	return by_id


func _verify_nesting(allowed: Dictionary, previous: Dictionary, label: String, level: int) -> String:
	if level == 1:
		return ""
	var late := allowed.keys().filter(func(kind: String): return not previous.has(kind))
	_check(previous.size() == level + 1 and previous.keys().all(func(kind: String): return allowed.has(kind)) and late.size() == 1,
		label + ": añade una sola especie y conserva todas las ya jugadas")
	return str(late[0]) if late.size() == 1 else ""


func _verify_progression(stage: ForestStage, counts: Dictionary, allowed: Dictionary, previous: Dictionary, newcomer: String) -> void:
	var spec := stage.DEFINITION
	var label := spec.level_id
	_check(counts.size() == spec.level_number + 2 and counts.keys().all(func(kind: String): return allowed.has(kind))
		and allowed.keys().all(func(kind: String): return counts.has(kind)),
		label + ": la escena real contiene solo y todas las especies de su aventura")
	if spec.level_number == 1 or newcomer.is_empty():
		print("CURVA %s: %s" % [label, counts])
		return
	var introductions := 0
	var earliest := INF
	var center := INF
	var limit := lerpf(spec.spawn.x, spec.goal.x, INTRO_MINIMUM)
	for enemy in stage.enemies:
		if not is_instance_valid(enemy) or enemy.kind != newcomer:
			continue
		var point := spec.enemy_spawns[enemy.spawn_index]
		var design: Variant = enemy.get("design")
		var reach := _influence_reach(design) if design is Dictionary else 0.0
		# Restar el alcance de aviso y acercamiento desde el borde izquierdo:
		# medir solo el centro permitiría detectarlo antes del 20%.
		var starts := minf(point.x, minf(point.z, enemy.patrol.x)) - reach
		earliest = minf(earliest, starts)
		center = minf(center, point.x)
		introductions += 1
		_check(starts + 1.0 >= limit,
			"%s: %s #%d no alcanza el primer 20%% (umbral %.0f, influencia %.0f)" % [label, newcomer, enemy.spawn_index, limit, starts])
	_check(introductions > 0 and introductions == int(counts.get(newcomer, 0)), label + ": toda aparición nueva se verifica físicamente")
	for kind: String in previous:
		var older := int(counts.get(kind, 0))
		_check(older > 0 and introductions > older,
			"%s: %s es más frecuente que %s, que permanece (%d frente a %d)" % [label, newcomer, kind, introductions, older])
	var has_old_before := false
	var has_old_after := false
	for enemy in stage.enemies:
		if not is_instance_valid(enemy) or not previous.has(enemy.kind):
			continue
		var x := spec.enemy_spawns[enemy.spawn_index].x
		has_old_before = has_old_before or x < center
		has_old_after = has_old_after or x > center
	_check(has_old_before and has_old_after, label + ": las especies conocidas reaparecen antes y después de la presentación")
	var percentage := 100.0 * (earliest - spec.spawn.x) / maxf(1.0, spec.goal.x - spec.spawn.x)
	print("CURVA %s: %s; %s desde %.1f%%" % [label, counts, newcomer, percentage])


func _drain_volcanic_patrol(stage: ForestStage) -> void:
	# The obsidionte patrols a real deck that only becomes solid once the
	# chamber drains. Exercise the player's valve and keep the floor rays.
	var bridges: Array = stage.get_meta(&"obsidian_tilting_bridges", [])
	if not _check(bridges.size() == 2, "8-3: dos puentes para la ruta de la patrulla"):
		return
	var route: Node2D = bridges[0].get_meta(&"volcan_route")
	var crossing: Node2D = route.get("crossing")
	var deck: AnimatableBody2D = bridges[0].get("deck_body")
	_check(deck.collision_layer == 0, "8-3: la patrulla no tiene puente sólido antes del drenaje")
	var hero := stage.player
	var start := hero.position
	hero.respawn(crossing.call("valve_position", 1))
	for tick in 6:
		await physics_frame
	hero.controls.set_virtual_action(&"crouch", true)
	for tick in 100:
		await physics_frame
		if crossing.call("settled") and deck.collision_layer == 1:
			break
	hero.controls.clear_virtual()
	hero.respawn(start)
	# Give the physics server a frame to see the new collision layer.
	await physics_frame
	_check(int(crossing.get("mode")) == 1 and crossing.call("settled") and deck.collision_layer == 1,
		"8-3: la válvula abre el puente físico antes de validar todo el recorrido de la patrulla")


func _expose_swamp_patrol(stage: ForestStage) -> void:
	# El suelo de esta emboscada existe durante la bajamar, no durante
	# la pleamar. Validar las dos condiciones con el mando normal, sin
	# tocar la capa de colisión, el reloj o el parámetro del agua.
	var tide := stage.get_node_or_null("MuelleBajamar") as Node2D
	var idx := int(stage.get_meta(&"swamp_mud_ambush_index", -1))
	if not _check(tide != null and idx >= 0 and idx < stage.enemies.size(),
			"6-2: existe una plaza original de fango"):
		return
	var enemy := stage.enemies[idx]
	var place := Vector2(stage.DEFINITION.enemy_spawns[idx].x, stage.DEFINITION.enemy_spawns[idx].y)
	_check(str(enemy.kind) == "lodolapo" and not enemy.get_collision_layer_value(3)
		and enemy.position.y > place.y + 35.0 and not _has_floor(stage, place),
		"6-2: en pleamar el cuerpo está bajo el apoyo todavía no sólido")
	var hero := stage.player
	var start := hero.position
	hero.respawn(tide.position - Vector2(86.0, 0.0))
	for tick in 8:
		await physics_frame
	hero.controls.set_virtual_action(&"crouch", true)
	for tick in 150:
		await physics_frame
		if bool(tide.get("low_tide")) and float(tide.get("water_level")) >= 120.0:
			break
	hero.controls.clear_virtual()
	# La capa se actualiza al terminar el paso físico.
	await physics_frame
	_check(bool(tide.get("low_tide")) and _has_floor(stage, place),
		"6-2: el mando descubre el lecho antes de comprobar centro y extremos")
	hero.respawn(start)
	await physics_frame


func _influence_reach(design: Dictionary) -> float:
	# BiomeEnemy deja que estos cazadores detecten a Diego y se orienten
	# 115 px antes que los demás. La medida es un límite prudente, sin
	# suponer que un muro o una diferencia de cota bloqueen el aviso.
	var approach := 115.0 if design.get("attack") in ["charge", "leap", "dive", "claw"] \
		and design.get("movement") != "anchor" else 0.0
	return float(design.get("reach", 0.0)) + approach


func _verify_new_site(stage: ForestStage, enemy: ForestEnemy, point: Vector4, habitat: String, context: String) -> void:
	_check(point.z < point.x and point.x < point.w and point.z > stage.DEFINITION.spawn.x
		and point.w < stage.DEFINITION.goal.x, context + ": patrulla nueva válida, no pisa la entrada o la meta")
	for lantern in stage.checkpoint_positions():
		_check(not _intersects_buffer(point, lantern + Vector2(30, 0), 142.0, 118.0),
			context + ": patrulla nueva fuera del farol y de la reaparición de %s" % lantern)
	for key in stage.level_keys:
		_check(not _intersects_buffer(point, key.position + Vector2(0, 28), 108.0, 110.0),
			context + ": patrulla nueva no está directamente sobre llave %d" % (key.slot + 1))
	_check(not _inside_secret(stage, point), context + ": patrulla nueva no ocupa el interior del secreto")
	if habitat == "water":
		var valid_water := false
		var margin := enemy.ground_edge_margin()
		var design: Dictionary = _fauna.profile(enemy.kind)
		var body_depth := float(design.height) - 4.0
		if stage.DEFINITION.world_id == "world_02":
			for channel: Node2D in stage.get("dive_waters"):
				if channel.covers_x(point.z - margin) and channel.covers_x(point.w + margin) \
					and point.y - body_depth > channel.surface_y() and point.y + 32.0 < channel.floor_y():
					valid_water = true
					break
		elif stage.DEFINITION.world_id == "world_06":
			for child in stage.get_children():
				if child is RootSwamp and point.z - margin > child.near_bank.x \
						and point.w + margin < child.far_bank.x and point.y - body_depth > child.position.y + RootSwamp.MUD_LINE:
					valid_water = true
					break
		_check(valid_water, context + ": todo el pez y su patrulla caben en un canal o una balsa con fango real")
	elif habitat == "ground":
		# Chequeo sobre los colliders reales: detecta un recorte, una trampilla o
		# una repisa decorativa que no sostendrían un malvado recién colocado.
		var supported := true
		var left := maxf(point.z, enemy.patrol.x)
		var right := minf(point.w, enemy.patrol.y)
		for x in [left, point.x, (left + right) * 0.5, right]:
			supported = supported and _has_floor(stage, Vector2(x, point.y))
		_check(supported, context + ": centro y extremos de la patrulla nueva tienen suelo físico")
	elif habitat in ["air", "perch"]:
		var clear := true
		for x in [point.z, point.x, point.w]:
			var query := PhysicsPointQueryParameters2D.new()
			query.position = stage.to_global(Vector2(x, point.y - 28.0))
			query.collision_mask = 1
			clear = clear and stage.get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()
		_check(clear, context + ": el vuelo nuevo no nace ni patrulla enterrado")


func _verify_authored_sites(stage: ForestStage, baseline: ForestLevelDefinition, allowed: Dictionary, newcomer: String) -> void:
	var spec := stage.DEFINITION
	var world := int(spec.world_id.get_slice("_", 1))
	var pair := (world - 1) / 2 * 2 + 1
	var path := "res://game/features/enemies/fauna/fauna_%02d_%02d.gd" % [pair, pair + 1]
	if not _check(ResourceLoader.exists(path, "Script"), spec.level_id + ": ficha de ubicaciones de la pareja de mundos"):
		return
	var source: Script = load(path)
	var expected_slots := baseline.enemy_spawns.size()
	for slot: Dictionary in source.placements(world, spec.level_number):
		var x := float(slot.x)
		var half := float(slot.half)
		var pace := stage.route_pacing
		var expected := Vector4(pace.project(x), float(slot.y), pace.project(x - half), pace.project(x + half))
		var matches := 0
		var slot_index := -1
		for idx in spec.enemy_spawns.size():
			if spec.enemy_spawns[idx].is_equal_approx(expected) and spec.enemy_kinds[idx] == str(slot.id):
				matches += 1
				slot_index = idx
		var kind := str(slot.id)
		var blocked_intro := kind == newcomer and allowed.has(kind) and expected.z - _influence_reach(allowed[kind]) \
			< lerpf(spec.spawn.x, spec.goal.x, INTRO_MINIMUM)
		if not allowed.has(kind) or blocked_intro:
			_check(matches == 0, "%s: %s en %.0f no puede saltarse la introducción" % [spec.level_id, kind, x])
		else:
			_check(not pace.omits(x) and not pace.omits(x - half) and not pace.omits(x + half) and matches == 1,
				"%s: %s en %.0f se proyecta una sola vez, no cae en un empalme" % [spec.level_id, kind, x])
			if bool(slot.get("replace_nearby_ground", false)):
				var historical := 2 if spec.level_number == 1 else 3
				var replaces := slot_index >= 0 and slot_index < baseline.enemy_spawns.size() - historical
				if replaces:
					var old_point := baseline.enemy_spawns[slot_index]
					replaces = old_point.y > 548.0 and absf(old_point.x - expected.x) < 1800.0
				_check(replaces and _has_floor(stage, Vector2(expected.x, expected.y)),
					"%s: %s en %.0f usa su rama física y sustituye una patrulla cercana" % [spec.level_id, kind, x])
			else:
				expected_slots += 1
	if not _has_ocean(stage):
		_check(spec.enemy_spawns.size() == expected_slots,
			spec.level_id + ": sin aumentar la población al convertir patrullas en vuelos o ramas")


func _has_ocean(stage: ForestStage) -> bool:
	return stage.DEFINITION.world_id == "world_02" and not stage.get("ocean_paths").is_empty()


func _inside_secret(stage: ForestStage, point: Vector4) -> bool:
	if stage is CampaignStage:
		var secret := (stage as CampaignStage).campaign_secret
		if secret != null:
			var inside_x := point.w > secret.position.x + 140.0 and point.z < secret.position.x + CampaignSecret.WIDTH - 120.0
			return inside_x and (point.y > 660.0 if secret.lower else point.y < 437.0)
	if stage.DEFINITION.secret_grove.x >= 0.0:
		var entrance := stage.DEFINITION.secret_grove
		if stage.DEFINITION.world_id == "world_02":
			var geometry: Dictionary = stage.get_script().get_script_constant_map()
			var width: float = [geometry.GROTTO_WIDTH, geometry.PIER_WIDTH, geometry.TIDE_CAVE_WIDTH][stage.DEFINITION.level_number - 1]
			if point.y > entrance.y + 35.0 and point.w > entrance.x and point.z < entrance.x + width:
				return true
		elif point.y > entrance.y + 35.0 and point.w > entrance.x + ForestSecretGrove.CAVE_LEFT \
				and point.z < entrance.x + ForestSecretGrove.CAVE_RIGHT:
			return true
	var canopy := stage.DEFINITION.canopy_secret
	return canopy.x >= 0.0 and point.y < canopy.y - 220.0 \
		and point.w > canopy.x and point.z < canopy.x + ForestCanopySecret.ROUTE_END


func _intersects_buffer(point: Vector4, at: Vector2, width: float, half_height: float) -> bool:
	return absf(point.y - at.y) < half_height and point.w > at.x - width and point.z < at.x + width


func _has_floor(stage: ForestStage, local: Vector2) -> bool:
	var at := stage.to_global(local)
	var ray := PhysicsRayQueryParameters2D.create(at + Vector2(0.0, -6.0), at + Vector2(0.0, 7.0), 1)
	return not stage.get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func _verify_enemy_recreation(stage: ForestStage, tested_kind: String) -> void:
	var old: ForestEnemy
	for enemy in stage.enemies:
		if is_instance_valid(enemy) and (tested_kind.is_empty() or enemy.kind == tested_kind):
			old = enemy
			break
	if not _check(is_instance_valid(old), stage.DEFINITION.level_id + ": muestra de la especie para reaparición"):
		return
	var kind := old.kind
	var spawn := old.spawn_index
	var instance_id := old.get_instance_id()
	old.defeat(false)
	stage.respawn_player()
	await physics_frame
	var restored := stage.enemies[spawn]
	_check(is_instance_valid(restored) and restored.get_instance_id() != instance_id
		and restored.active and restored.kind == kind and restored.spawn_index == spawn
		and restored.has_visible_art() and stage.defeated_enemies == 0,
		stage.DEFINITION.level_id + ": reintento repone una sola especie con índice y arte correctos")


func _verify_lanterns(stage: ForestStage) -> void:
	var player := stage.player
	for idx in stage.checkpoint_positions().size():
		var lantern := stage.checkpoint_positions()[idx]
		var respawn := lantern + Vector2(55, 0)
		var health_before := player.health
		player.respawn(respawn)
		player.invulnerability = 0.0
		player.controls.clear_virtual()
		for frame in 36:
			await physics_frame
		_check(stage.active_checkpoint_index == idx and stage.respawn_position.is_equal_approx(respawn)
			and player.position.distance_to(respawn) < 12.0 and player.is_on_floor()
			and player.health == health_before and not player.dead,
			"%s: farol %d alcanzable y seguro con los malvados activos" % [stage.DEFINITION.level_id, idx + 1])


func _finish() -> void:
	print("FAUNA: %d comprobaciones, %d fallos, %d aventuras y %d ubicaciones nuevas" % [_checks, _failures, _scenes, _new_sites])
	quit(0 if _failures == 0 else 1)
