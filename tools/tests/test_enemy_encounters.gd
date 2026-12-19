extends SceneTree
## Protege la geometría de los encuentros publicados y el compositor histórico.
## La exclusividad de la fauna que usa esas plazas se cubre en test_biome_fauna.
## No cronometra partidas completas ni presupone que una combinación sea fácil en móvil.

var checks: int
var failures: int
var kinds_seen: Dictionary
var total_added: int


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://enemy-roster-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", true)
	for world in range(1, 9):
		var world_id := "world_%02d" % world
		for number in range(1, 4):
			var id := "%s_level_%02d" % [world_id, number]
			var route := ForestAdventureCatalog.scene_for(id, progress, true)
			_check(not route.is_empty() and ResourceLoader.exists(route), id + ": entra desde el selector")
			if route.is_empty():
				continue
			var main: Node2D = (load(route) as PackedScene).instantiate()
			main.collection_progress = CollectionProgress.new(scratch + ".collection")
			var source: ForestLevelDefinition = main.level_definition
			var base := RoutePacing.for_level(id).compact(source)
			root.add_child(main)
			current_scene = main
			await physics_frame
			var stage: ForestStage = main.stage
			var spec := stage.DEFINITION
			# Acceder al corredor ya cargado evita precargar la clase de Costa.
			var in_ocean: bool = world == 2 and not stage.get("ocean_paths").is_empty()
			var legacy := EnemyEncounters.populate(base, stage.route_pacing)
			var added := legacy.enemy_kinds.size() - base.enemy_kinds.size()
			total_added += added
			_check(added == (2 if number == 1 else 3), id + ": dos o tres malvados nuevos, sin reescribir los anteriores")
			_check(source == stage.original_definition and base.width == spec.width and spec.goal == base.goal,
				id + ": mantiene el recorrido corto")
			var expected_keys := base.key_positions.duplicate()
			if in_ocean:
				for i in expected_keys.size():
					expected_keys[i] = (stage as CoralStage).ocean_point(expected_keys[i])
			elif world == 1:
				var paths: Array = stage.get_meta(&"canopy_key_routes", [])
				for i in mini(paths.size(), expected_keys.size()):
					var crown: Vector2 = paths[i][-1]
					expected_keys[i].y = crown.y - 52.0
			elif world == 3:
				expected_keys = preload("res://game/features/levels/biomes/solar_pyramid.gd").key_positions(number)
			_check(spec.key_positions == expected_keys and spec.checkpoints == base.checkpoints
				and spec.secret_grove == base.secret_grove and spec.canopy_secret == base.canopy_secret,
				id + ": llaves, faroles y secretos intactos")
			_check(legacy.enemy_spawns.slice(0, base.enemy_spawns.size()) == base.enemy_spawns
				and legacy.enemy_kinds.slice(0, base.enemy_kinds.size()) == base.enemy_kinds,
				id + ": los recursos históricos conservan posiciones, tipos e índices")
			_check(stage.enemies.size() == spec.enemy_spawns.size(), id + ": todos los malvados cargados")
			if in_ocean:
				# Las antiguas repisas aéreas se reubican en el arrecife. Comprueba
				# las nuevas instancias sin exigirles ocupar un origen antiguo.
				var live_ocean_kinds := {}
				var stable := true
				for idx in stage.enemies.size():
					var native := stage.enemies[idx]
					stable = stable and is_instance_valid(native) and native.is_in_group("biome_fauna") \
						and native.spawn_index == idx and native.has_visible_art()
					if native != null:
						var water := native.get("water") as Node2D
						if water != null and water.sealed:
							live_ocean_kinds[native.kind] = true
				_check(stable and live_ocean_kinds.size() == number + 2,
					id + ": plazas recompuestas y %d especies marinas de esta aventura visibles" % (number + 2))
			var added_kinds := {}
			for idx in range(base.enemy_spawns.size(), legacy.enemy_spawns.size()):
				var historical_kind: String = legacy.enemy_kinds[idx]
				var at: Vector4 = legacy.enemy_spawns[idx]
				added_kinds[historical_kind] = true
				kinds_seen[historical_kind] = true
				var valid_origin := at.z < at.x and at.x < at.w
				if in_ocean:
					_check(valid_origin, "%s: la plaza histórica conserva sus límites en x=%.0f" % [id, at.x])
				else:
					var current: Variant = stage.enemies[idx] if idx < stage.enemies.size() else null
					var placed := spec.enemy_spawns[idx] == at
					if world == 7 and is_instance_valid(current) and BiomeFauna.profile(current.kind).get("habitat") == "ground":
						var new_at := spec.enemy_spawns[idx]
						placed = false
						for bank in spec.ground_sections:
							if new_at.x >= bank.position.x and new_at.x <= bank.end.x and is_equal_approx(new_at.y, bank.position.y):
								placed = new_at.z <= new_at.x and new_at.x <= new_at.w
								break
					_check(is_instance_valid(current) and current.spawn_index == idx and current.has_visible_art()
						and placed and valid_origin, "%s: patrulla local visible en la ruta prevista (x histórica=%.0f)" % [id, at.x])
				var footprint := Rect2(at.z - 55, 574, at.w - at.z + 110, 26)
				var grounded := false
				for bank in legacy.ground_sections:
					if absf(bank.position.y - 600.0) < 1 and bank.position.x < footprint.position.x and bank.end.x > footprint.end.x:
						grounded = true
						break
				var safe := grounded and at.x - legacy.spawn.x > 750.0 and legacy.goal.x - at.x > 750.0
				for pos in legacy.checkpoints:
					safe = safe and absf(pos.x - at.x) >= 800.0
				for pos in legacy.key_positions:
					safe = safe and absf(pos.x - at.x) >= 400.0
				_check(safe, id + ": arena seca y lejos de faroles/llaves " + historical_kind)
			_check(added_kinds.size() == added, id + ": el compositor histórico no repite tipos entre sus plazas adicionales")
			main.queue_free()
			await process_frame
	_check(kinds_seen.size() == 6 and total_added == 64, "El compositor previo conserva seis tipos y 64 plazas adicionales")
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("REPARTO: %d comprobaciones, %d fallos, %d malvados añadidos" % [checks, failures, total_added])
	quit(0 if failures == 0 else 1)
