extends SceneTree
## Captura de alcance antes y después en escenas reales, conserva todos
## los elementos de misión incluso si cambia la geometría de Cristal.
## Referencia capturada en 3a6d527d8252974ddca93929a2e1a76c778f3629 con Godot 4.7.2.
const REFERENCE := "res://tools/tests/fixtures/crystal_revision_scope.json"
const BASE := "3a6d527d8252974ddca93929a2e1a76c778f3629"
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _p(point: Vector2) -> Array:
	return [roundi(point.x * 100.0), roundi(point.y * 100.0)]

func _rect(rect: Rect2) -> Array:
	return [_p(rect.position), _p(rect.size)]

func _digest(value: Variant) -> String:
	return JSON.stringify(value).sha256_text()

func _check(ok: bool, label: String) -> bool:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])
	return ok

func _shape_data(shape: Shape2D) -> Array:
	if shape is RectangleShape2D:
		return ["rectangle", _p(shape.size)]
	if shape is CircleShape2D:
		return ["circle", roundi(shape.radius * 100.0)]
	if shape is CapsuleShape2D:
		return ["capsule", roundi(shape.radius * 100.0), roundi(shape.height * 100.0)]
	if shape is ConvexPolygonShape2D:
		return ["convex", Array(shape.points).map(func(point): return _p(point))]
	if shape is ConcavePolygonShape2D:
		return ["concave", Array(shape.segments).map(func(point): return _p(point))]
	if shape is SegmentShape2D:
		return ["segment", _p(shape.a), _p(shape.b)]
	if shape is WorldBoundaryShape2D:
		return ["boundary", _p(shape.normal), roundi(shape.distance * 100.0)]
	if shape is SeparationRayShape2D:
		return ["ray", roundi(shape.length * 100.0), shape.slide_on_slope]
	return [shape.get_class(), shape.resource_path]


func _transform_data(node: Node2D) -> Array:
	var xform := node.global_transform
	return [_p(xform.origin), _p(xform.x), _p(xform.y)]


func _static_geometry(stage: ForestStage) -> String:
	# Incluye los muros, puertas y superficies de mecanismos específicos,
	# no únicamente el recurso ForestPlatform. Los cuerpos dinámicos
	# (enemigos, Diego, mecanismos cinemáticos) tienen su contrato propio.
	var geometry: Array = []
	for body in stage.find_children("*", "StaticBody2D", true, false):
		var shapes: Array = []
		for collider in body.get_children():
			if collider is CollisionShape2D and collider.shape != null:
				shapes.append([_shape_data(collider.shape), _transform_data(collider),
					collider.disabled, collider.one_way_collision, collider.one_way_collision_margin])
			elif collider is CollisionPolygon2D:
				shapes.append(["polygon", Array(collider.polygon).map(func(point): return _p(point)),
					_transform_data(collider), collider.disabled, collider.build_mode,
					collider.one_way_collision, collider.one_way_collision_margin])
		shapes.sort_custom(func(a, b): return JSON.stringify(a) < JSON.stringify(b))
		geometry.append([body.get_script().resource_path if body.get_script() != null else "",
			body.collision_layer, body.collision_mask, _transform_data(body), shapes])
	geometry.sort_custom(func(a, b): return JSON.stringify(a) < JSON.stringify(b))
	return _digest(geometry)


func _snapshot(stage: ForestStage) -> Dictionary:
	var d := stage.DEFINITION
	var optional: Array = []
	var optional_ids: Array = []
	var manifest := {}
	for item in stage.collectibles + stage.fragments:
		optional.append([item.persistent_id, _p(item.position)])
		optional_ids.append(item.persistent_id)
		manifest[item.persistent_id] = "fragment" if item is ForestFragment else ("crystal" if item.crystal else "leaf")
	optional.sort_custom(func(a, b): return a[0] < b[0])
	optional_ids.sort()
	var keys := stage.level_keys.map(func(k): return [k.slot, _p(k.position)])
	var key_identity := stage.level_keys.map(func(k): return [k.slot, str(k.definition.theme_id), k.definition.resource_path])
	var lights := stage.checkpoint_positions().map(func(p): return _p(p))
	var rests := stage.authored_rest_positions().map(func(p): return _p(p))
	var targets := stage.throw_targets.map(func(t): return [str(t.definition.mechanism_id), _p(t.position), t.active])
	var bridges := stage.bridges.map(func(b): return [str(b.definition.mechanism_id), _rect(b.definition.bridge_rect), b.state])
	var gates := stage.root_gates.map(func(g):
		return [str(g.definition.gate_id), _p(g.position), g.definition.stations.map(func(s): return str(s.mechanism_id)), g.is_open])
	var fauna := stage.enemies.map(func(e): return [e.spawn_index, e.kind, _p(e._home), _p(e.patrol)])
	var slots := stage.enemies.map(func(e): return [e.spawn_index, e.kind])
	var species := {}
	for slot in slots:
		species[slot[1]] = true
	var bodies := stage.enemies.map(func(e): return [e.kind, e._height, e._half_width, e._stomp.half_width, e._stomp_height])
	var totems: Array = []
	for node in stage.find_children("*", "", true, false):
		if node is ForestSecretTotem:
			totems.append(_p(node.global_position))
	var secret_info: Array = []
	if stage is CampaignStage and is_instance_valid(stage.campaign_secret):
		var secret: CampaignSecret = stage.campaign_secret
		secret_info = [secret.mode, secret.lower, _p(secret.position), _p(secret.prize_position), _p(secret._totem.global_position),
			secret._rewards.map(func(r): return [r.persistent_id, _p(r.global_position)])]
	var mount: Array = []
	var platforms: Array = []
	for tile in stage.find_children("*", "", true, false):
		if tile is ForestPlatform and (tile.collision_layer & 1) != 0:
			var collider := tile.get_child(0) as CollisionShape2D
			if collider != null and collider.shape is RectangleShape2D:
				platforms.append([_p(tile.global_position), _p(collider.position),
					_p((collider.shape as RectangleShape2D).size), collider.disabled, collider.one_way_collision, collider.one_way_collision_margin])
	platforms.sort_custom(func(a, b): return JSON.stringify(a) < JSON.stringify(b))
	var travels := stage.moving_platforms.map(func(m):
		var def: MovingPlatformDefinition = m.definition
		return [str(def.platform_id), _p(def.start_position), _p(def.end_position), def.width, def.travel_seconds, def.stop_seconds])
	var stations := (stage.pine_stations + stage.object_stations).map(func(a): return [str(a.definition.object_id), _p(a.position)])
	var cables := d.vine_crossings.map(func(p): return _p(p))
	var springs := d.spring_positions.map(func(p): return _p(p))
	if is_instance_valid(stage.forest_ride_mount):
		mount = _p(stage.forest_ride_mount.position)
	return {
		"optional_count": optional.size(),
		"tuning_digest": _digest(_tuning(stage.player)),
		"optional_ids": _digest(optional_ids),
		# Las llaves pueden reubicarse a un apoyo resonante real sin cambiar su
		# identidad/slot. Aparte de eso, no se reescriben los hitos ya aprobados.
		"mission_digest": _digest([_p(d.spawn), _p(d.goal), d.width, key_identity, lights, rests, totems, secret_info, _p(d.secret_grove), _p(d.canopy_secret)]),
		"keys_digest": _digest(keys),
		"manifest": manifest if d.world_id == "world_05" else {},
		"static_platforms_digest": _digest(platforms),
		"static_geometry_digest": _static_geometry(stage),
		"stage_script": stage.get_script().resource_path,
		"scene_script": stage.get_parent().get_script().resource_path,
		"unique_slots": _digest(slots),
		"species_count": species.size(),
		"optional_distinct": optional_ids.size() == optional_ids.duplicate().filter(func(id): return optional_ids.count(id) == 1).size(),
		"optional_digest": _digest(optional),
		"route_digest": _digest([_p(d.spawn), _p(d.goal), d.width, keys, lights, rests,
			d.ground_sections.map(func(r): return _rect(r)),
			d.raised_platforms.map(func(r): return _rect(r)), d.recovery_platforms.map(func(r): return _rect(r)),
			targets, bridges, gates, travels, stations, cables, springs, d.route_hints, totems, mount, _p(d.secret_grove), _p(d.canopy_secret)]),
		"fauna_count": fauna.size(),
		"fauna_digest": _digest(fauna),
		"bodies_digest": _digest(bodies)
	}

func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var scratch := "user://crystal-revision-%d" % OS.get_process_id()
	var profile := CollectionProgress.new(scratch + ".inventory")
	var progress := LevelProgress.new(scratch + ".progress")
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	var reference: Dictionary = {}
	var export_file := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-reference="):
			export_file = arg.trim_prefix("--capture-reference=")
	if export_file.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(REFERENCE))
		if not parsed is Dictionary:
			push_error("Referencia de alcance inválida")
			quit(2)
			return
		reference = parsed
	var snapshots := {}
	_check(ProjectSettings.get_setting("application/config/version") == "0.45.0", "Versión 0.45.0 sin cambios")
	_check(export_file.is_empty() == not reference.is_empty(), "Referencia no vacía o captura explícita")
	if export_file.is_empty():
		_check(reference.size() == 32, "La referencia contiene exactamente 32 escenas de " + BASE)
	for world in range(1,9):
		for phase in range(1,4):
			var id := "world_%02d_level_%02d" % [world,phase]
			var path := ForestAdventureCatalog.scene_for(id,progress)
			_check(not path.is_empty() and not progress.is_completed(id),id+" accesible desde perfil nuevo sin victoria")
			if not _check(ResourceLoader.exists(path), id + " escena presente"):
				continue
			var game: Node2D = (load(path) as PackedScene).instantiate()
			game.collection_progress = profile
			root.add_child(game)
			current_scene = game
			await physics_frame
			await physics_frame
			var stage: ForestStage = game.stage
			var snap := _snapshot(stage)
			snapshots[id] = snap
			_check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2 and
				stage.authored_rest_positions().size() == 3 and not stage.exit_door.is_open, id + " conserva llaves, faroles y salida")
			_check(stage.level_keys.map(func(k): return k.slot) == [0,1,2] and
				stage.level_keys.all(func(k): return k.definition == stage.DEFINITION.key_definition and not k.taken),
				id + " tres llaves distintas por identidad y sin recogida automática")
			_check(stage.collected_keys.is_empty(), id + " empieza un intento nuevo sin llaves")
			_check(stage.level_keys.all(func(k): return k.position.x > stage.DEFINITION.spawn.x and k.position.x < stage.DEFINITION.goal.x),
				id + " las llaves permanecen entre inicio y meta")
			if world == 5:
				_check(stage.campaign_secret != null and not stage.campaign_secret.solved and not stage.campaign_secret._rewards.is_empty(),
					id + " el desvío de campaña conserva su entrada y premio opcional")
			_check(snap.optional_count == [74,80,86][phase-1] and snap.optional_count <= 100, id + " cuenta opcionales vigente")
			_check(snap.optional_distinct and snap.species_count == phase + 2,id + " IDs únicos y progresión de especies")
			if export_file.is_empty():
				if not reference.has(id):
					_check(false,id + " falta la referencia")
				else:
					var was: Dictionary = reference[id]
					_check(snap.optional_ids == was.optional_ids and snap.optional_count == was.optional_count,
						id + " preserva todos los IDs de colección")
					if world == 5:
						_check(snap.manifest == was.manifest, id + " conserva tipo de todos los objetos históricos")
						_check(snap.tuning_digest == was.tuning_digest, id + " conserva los mandos y la física de Diego")
					_check(snap.mission_digest == was.mission_digest,
						id + " preserva identidad de llaves, inicio/meta, faroles, claros, tótems y desvíos aprobados")
					_check(snap.unique_slots == was.unique_slots and snap.fauna_count == was.fauna_count,
						id + " preserva todas las plazas y especies")
					if world != 5:
						_check(snap.optional_digest == was.optional_digest,
							id + " preserva posición de premios fuera de Cristal")
						_check(snap.keys_digest == was.keys_digest and snap.route_digest == was.route_digest
							and snap.static_platforms_digest == was.static_platforms_digest and snap.static_geometry_digest == was.static_geometry_digest,
							id + " preserva geometría, dianas, portones y puentes fuera de Cristal")
						_check(snap.fauna_digest == was.fauna_digest and snap.bodies_digest == was.bodies_digest and snap.tuning_digest == was.tuning_digest,
							id + " preserva patrullas y cuerpos fuera de Cristal")
						_check(snap.stage_script == was.stage_script and snap.scene_script == was.scene_script,
							id + " preserva escena y controlador de mundo ajeno")
			await _release(game)
	for world in range(1,9):
		var id := "world_%02d_boss" % world
		var path := ForestAdventureCatalog.scene_for(id,progress)
		_check(not path.is_empty() and not progress.is_completed(id),id + " desbloqueado sin victoria")
		if not _check(ResourceLoader.exists(path), id + " escena presente"):
			continue
		var game: Node2D = (load(path) as PackedScene).instantiate()
		game.collection_progress = profile
		root.add_child(game)
		current_scene = game
		await physics_frame
		await physics_frame
		var stage: ForestStage = game.stage
		var boss: Node = stage.boss
		var supplies: Array = []
		for item in stage.pine_stations + stage.object_stations:
			supplies.append([item.definition.object_id, _p(item.position)])
		var snap := {"boss_script": boss.get_script().resource_path, "supplies": supplies,
			"ground": stage.DEFINITION.ground_sections.map(func(r): return _rect(r)),
			"hp": boss.get("maximum_health") if "maximum_health" in boss else boss.get("health"),
			"start": _p(stage.player.position), "hero_tuning": _tuning(stage.player),
			"scene_script": game.get_script().resource_path,
			"static_geometry_digest": _static_geometry(stage),
			"collision": [stage.player.collision_layer, stage.player.collision_mask],
			"no_farols": stage.checkpoint_positions().is_empty(), "no_stomp": not boss.has_method("receive_stomp")}
		snapshots[id] = snap
		_check(snap.no_farols and snap.no_stomp and supplies.size() == 3, id + " contrato arena y objetos lanzables")
		if export_file.is_empty():
			_check(reference.has(id) and JSON.parse_string(JSON.stringify(snap)) == reference.get(id, {}),
				id + " conserva script, suministros, vida y terreno de la arena")
		await _release(game)
	if not export_file.is_empty():
		var file := FileAccess.open(export_file, FileAccess.WRITE)
		if file == null:
			push_error("No se pudo guardar referencia")
			quit(2)
			return
		file.store_string(JSON.stringify(snapshots, "\t") + "\n")
		file.close()
	_check(snapshots.size() == 32, "24 aventuras y 8 jefes abiertos realmente")
	if export_file.is_empty():
		await _check_old_save(reference, scratch)
	for suffix in ["", ".bak", ".tmp", ".inventory", ".inventory.bak", ".inventory.tmp", ".progress", ".progress.new", ".progress.tmp", ".legacy", ".legacy.bak", ".legacy.tmp", ".legacy_progress", ".legacy_progress.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await CLEANUP.flush(self)
	print("ALCANCE CRISTAL: %d comprobaciones, %d fallos." % [checks,failures])
	quit(int(failures > 0))

func _tuning(player: DiegoPlayer) -> Array:
	var result: Array = []
	for item in player.tuning.get_property_list():
		if (item.usage & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0:
			result.append([item.name, player.tuning.get(item.name)])
	return result


func _stop_positional_audio(node: Node) -> void:
	if node is AudioStreamPlayer2D:
		(node as AudioStreamPlayer2D).stop()
	elif node is AudioStreamPlayer3D:
		(node as AudioStreamPlayer3D).stop()
	for child in node.get_children():
		_stop_positional_audio(child)


func _release(game: Node2D) -> void:
	# La pausa y el drenaje de audio preceden a destruir cada escena completa.
	# Una excepción de cierre nativa es un fallo real de CI, no se suprime.
	game.process_mode = Node.PROCESS_MODE_DISABLED
	_stop_positional_audio(game)
	await CLEANUP.flush(self)
	current_scene = null
	game.queue_free()
	await process_frame
	await physics_frame
	await physics_frame


func _write_json(path: String, data: Dictionary) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	return ok


func _check_old_save(reference: Dictionary, scratch: String) -> void:
	# Construir deliberadamente el esquema v1 con los IDs del juego anterior.
	# La carga desde disco y el marcado de los objetos se hacen por el juego,
	# no fingiendo capturas de sensores ni completando por código la aventura.
	var legacy_collection := {}
	var legacy_records := {}
	for phase in range(1,4):
		var id := "world_05_level_%02d" % phase
		if not _check(reference.has(id) and not reference[id].manifest.is_empty(), id + " inventario histórico para guardado"):
			return
		for item_id: String in reference[id].manifest:
			legacy_collection[item_id] = {"level": id, "kind": reference[id].manifest[item_id]}
		legacy_records[id] = {"completed": true, "unlocked": true, "completions": 2,
			"best_leaves": 37, "best_crystals": 3, "best_keys": 3, "best_seconds": 126.5, "secret_discovered": true}
	var legacy_path := scratch + ".legacy"
	var progress_path := scratch + ".legacy_progress"
	_check(_write_json(legacy_path, {"schema_version": 1, "collected": legacy_collection,
		"equipped": "ladybug_legend", "helper_enabled": false, "golden_forest": false})
		and _write_json(progress_path, {"schema_version": 1, "levels": legacy_records}),
		"Guardado antiguo escrito con el esquema publicado")
	for phase in range(1,4):
		var id := "world_05_level_%02d" % phase
		var profile := CollectionProgress.new(legacy_path)
		var progress := LevelProgress.new(progress_path)
		var path := ForestAdventureCatalog.scene_for(id, progress)
		var record: Dictionary = progress.levels.get(id, {})
		_check(progress.is_completed(id) and record.get("secret_discovered", false) and record.get("unlocked", false)
			and int(record.get("completions", -1)) == 2 and int(record.get("best_leaves", -1)) == 37
			and int(record.get("best_crystals", -1)) == 3 and int(record.get("best_keys", -1)) == 3
			and is_equal_approx(float(record.get("best_seconds", -1)), 126.5) and not path.is_empty(),
			id + " mantiene las mejores marcas y secreto del guardado v1")
		_check(profile.collected == legacy_collection and profile.equipped == "ladybug_legend" and not profile.helper_enabled,
			id + " conserva colección, equipo y ajuste del compañero")
		var game: Node2D = (load(path) as PackedScene).instantiate()
		game.collection_progress = profile
		root.add_child(game)
		current_scene = game
		await physics_frame
		await physics_frame
		var stage: ForestStage = game.stage
		_check(stage.collectibles.size() + stage.fragments.size() == reference[id].manifest.size()
			and (stage.collectibles + stage.fragments).all(func(item):
				return profile.has_item(item.persistent_id) and item.taken and not item.visible),
			id + " no reaparecen premios históricos, aunque cambiasen de posición")
		var kind_counts := {"leaf": 0, "crystal": 0, "fragment": 0}
		for kind: String in reference[id].manifest.values():
			kind_counts[kind] += 1
		var counts_ok := true
		for kind: String in kind_counts:
			counts_ok = counts_ok and int(kind_counts[kind]) == profile.count_in_manifest(kind,id)
		_check(counts_ok, id + " todos los IDs antiguos siguen en el manifiesto activo")
		_check(stage.collected_keys.is_empty() and not stage.exit_door.is_open,
			id + " la victoria antigua permite rejugar; no entrega llaves del intento")
		await _release(game)
	var progress := LevelProgress.new(progress_path)
	_check(not ForestAdventureCatalog.scene_for("world_05_boss", progress).is_empty() and
		not progress.is_completed("world_05_boss"), "Amatista accesible sin falsificar victoria")
