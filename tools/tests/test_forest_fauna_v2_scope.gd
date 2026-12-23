extends "res://tools/tests/test_crystal_revision_scope.gd"
## Contrato estricto de aislamiento de la nueva fauna. Se reutilizan las
## capturas de geometría/mandos/IDs ya probadas, pero se fijan al main exacto
## tras Coral. Solo los parámetros de combate forestal pueden diferir.
const FOREST_REFERENCE := "res://tools/tests/fixtures/forest_fauna_v2_scope.json"
const FOREST_BASE := "74d5c7bd60ec57345044012be9d9acd6fbb8deb7"


func _combat_profiles(stage: ForestStage) -> String:
	var profiles: Array = []
	for actor in stage.enemies:
		var enemy := actor as BiomeEnemy
		if enemy == null:
			profiles.append([actor.kind, actor.get_script().resource_path])
			continue
		var record := {}
		for key in enemy.design:
			var value: Variant = enemy.design[key]
			if value is Resource:
				record[str(key)] = value.resource_path
			else:
				record[str(key)] = value
		profiles.append([enemy.spawn_index, enemy.kind, enemy.get_script().resource_path,
			record, _p(enemy.movement_bounds), str(enemy._big_tactic), str(enemy.encounter_role)])
	return _digest(profiles)


func _snapshot(stage: ForestStage) -> Dictionary:
	var snap := super._snapshot(stage)
	snap["combat_profiles_digest"] = _combat_profiles(stage)
	if stage.DEFINITION.world_id == "world_01":
		var manifest := {}
		for item in stage.collectibles + stage.fragments:
			manifest[item.persistent_id] = "fragment" if item is ForestFragment else ("crystal" if item.crystal else "leaf")
		snap["manifest"] = manifest
	return snap


func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	var scratch := "user://forest-fauna-v2-scope-%d" % OS.get_process_id()
	var collection := CollectionProgress.new(scratch + ".inventory")
	var progress := LevelProgress.new(scratch + ".progress")
	var snapshots := {}
	var reference: Dictionary = {}
	var export_file := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-reference="):
			export_file = arg.trim_prefix("--capture-reference=")
	if export_file.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOREST_REFERENCE))
		if not parsed is Dictionary or parsed.size() != 32:
			push_error("Inventario de main incompleto")
			quit(2)
			return
		reference = parsed
	_check(ProjectSettings.get_setting("application/config/version") == "0.45.0", "Versión 0.45.0 sin cambios")
	for world in range(1,9):
		for phase in range(1,4):
			var id := "world_%02d_level_%02d" % [world,phase]
			var path := ForestAdventureCatalog.scene_for(id,progress)
			if not _check(ResourceLoader.exists(path) and not progress.is_completed(id), id + " disponible sin victoria"):
				continue
			var game: Node2D = (load(path) as PackedScene).instantiate()
			game.collection_progress = collection
			root.add_child(game)
			current_scene = game
			await physics_frame
			await physics_frame
			var stage: ForestStage = game.stage
			var snap := _snapshot(stage)
			snapshots[id] = snap
			_check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2 and stage.authored_rest_positions().size() == 3 and not stage.exit_door.is_open,
				id + " llaves, faroles, claros y meta intactos")
			_check(snap.optional_count == [74,80,86][phase-1] and snap.optional_distinct and snap.species_count == phase + 2,
				id + " opcionales y progresión 3/4/5 intactos")
			if export_file.is_empty():
				if not _check(reference.has(id), id + " referencia del main exacto"):
					await _release(game)
					continue
				# JSON normaliza int/float igual en captura y comparación; no se
				# excluye ningún campo de geometría, patrón de plaza o tamaño.
				var current: Dictionary = JSON.parse_string(JSON.stringify(snap))
				var previous: Dictionary = reference[id]
				for key in previous:
					if world == 1 and key == "combat_profiles_digest":
						continue
					_check(current.has(key) and current[key] == previous[key], "%s conserva %s" % [id, key])
				_check(current.size() == previous.size(), id + " campos de alcance completos")
				if world != 1:
					_check(not stage.enemies.any(func(e): return e is BiomeEnemy and bool(e.design.get("forest_combat_v2", false))),
						id + " no adopta el perfil inteligente del Bosque")
			await _release(game)
	for world in range(1,9):
		var id := "world_%02d_boss" % world
		var path := ForestAdventureCatalog.scene_for(id,progress)
		if not _check(ResourceLoader.exists(path) and not progress.is_completed(id), id + " arena disponible sin victoria"):
			continue
		var game: Node2D = (load(path) as PackedScene).instantiate()
		game.collection_progress = collection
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
	_check(snapshots.size() == 32, "24 aventuras y 8 jefes abiertos realmente")
	if not export_file.is_empty():
		var file := FileAccess.open(export_file, FileAccess.WRITE)
		if file == null:
			push_error("No se pudo guardar referencia")
			quit(2)
			return
		file.store_string(JSON.stringify(snapshots, "\t") + "\n")
		file.close()
	else:
		await _check_forest_old_save(reference, scratch)
	for suffix in [".inventory", ".inventory.bak", ".inventory.tmp", ".progress", ".progress.new", ".progress.tmp", ".legacy", ".legacy.bak", ".legacy.tmp", ".legacy_progress", ".legacy_progress.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await CLEANUP.flush(self)
	print("ALCANCE FAUNA BOSQUE V2: %d comprobaciones, %d fallos · base %s" % [checks,failures,FOREST_BASE])
	quit(int(failures > 0))


func _check_forest_old_save(reference: Dictionary, scratch: String) -> void:
	var legacy_collection := {}
	var legacy_records := {}
	for phase in range(1,4):
		var id := "world_01_level_%02d" % phase
		if not _check(reference.has(id) and not reference[id].manifest.is_empty(), id + " inventario anterior para guardado"):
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
		"Guardado anterior escrito con el esquema publicado")
	for phase in range(1,4):
		var id := "world_01_level_%02d" % phase
		var profile := CollectionProgress.new(legacy_path)
		var progress := LevelProgress.new(progress_path)
		var record: Dictionary = progress.levels.get(id, {})
		var path := ForestAdventureCatalog.scene_for(id, progress)
		_check(progress.is_completed(id) and record.get("secret_discovered", false) and record.get("unlocked", false)
			and int(record.get("completions", -1)) == 2 and int(record.get("best_leaves", -1)) == 37
			and int(record.get("best_crystals", -1)) == 3 and int(record.get("best_keys", -1)) == 3
			and is_equal_approx(float(record.get("best_seconds", -1)), 126.5) and not path.is_empty(),
			id + " conserva marcas, completaciones y secreto v1")
		_check(profile.collected == legacy_collection and profile.equipped == "ladybug_legend" and not profile.helper_enabled,
			id + " conserva colección y equipo")
		var game: Node2D = (load(path) as PackedScene).instantiate()
		game.collection_progress = profile
		root.add_child(game)
		current_scene = game
		await physics_frame
		await physics_frame
		var stage: ForestStage = game.stage
		_check(stage.collectibles.size() + stage.fragments.size() == reference[id].manifest.size()
			and (stage.collectibles + stage.fragments).all(func(item): return profile.has_item(item.persistent_id) and item.taken and not item.visible),
			id + " los premios ya recogidos no reaparecen")
		var kind_counts := {"leaf": 0, "crystal": 0, "fragment": 0}
		for kind: String in reference[id].manifest.values():
			kind_counts[kind] += 1
		var counts_ok := true
		for kind: String in kind_counts:
			counts_ok = counts_ok and int(kind_counts[kind]) == profile.count_in_manifest(kind,id)
		_check(counts_ok and stage.collected_keys.is_empty() and not stage.exit_door.is_open,
			id + " manifiesto igual y nuevo intento sin llaves")
		await _release(game)


func _release(game: Node2D) -> void:
	await CLEANUP.retire_scene(self, game)
	await physics_frame
	await physics_frame
