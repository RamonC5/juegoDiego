extends SceneTree
## Contrato de integración: se abre el destino del selector, no un banco aislado.

var count := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	count += 1
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://identity-biomes-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", true)
	var terrain_cells := {}
	for world in range(1, 9):
		var world_id := "world_%02d" % world
		for number in range(1, 4):
			var id := "%s_level_%02d" % [world_id, number]
			var path := ForestAdventureCatalog.scene_for(id, progress, true)
			_check(not path.is_empty() and ResourceLoader.exists(path), id + ": destino real seleccionable")
			if path.is_empty():
				continue
			var main: Node2D = (load(path) as PackedScene).instantiate()
			main.collection_progress = CollectionProgress.new(scratch + ".collection")
			var source: ForestLevelDefinition = main.level_definition
			var compact := RoutePacing.for_level(id).compact(source)
			root.add_child(main)
			current_scene = main
			for i in 4:
				await physics_frame
			var stage: ForestStage = main.stage
			var hero: DiegoPlayer = main.player
			_check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2
				and not stage.exit_door.is_open, id + ": tres llaves, dos faroles, puerta cerrada de inicio")
			_check(stage.DEFINITION.goal.is_equal_approx(compact.goal) and is_equal_approx(stage.DEFINITION.width, compact.width),
				id + ": no se añadieron pasillos al recorrido corto")
			_check(not hero.dead and hero.is_on_floor(), id + ": entrada sobre apoyo seguro")
			if world == 1:
				_check(not stage.has_meta("campaign_biome") and not stage.vine_crossings.is_empty(),
					id + ": bosque conserva su recorrido de lianas")
			elif world == 2:
				var coral := stage as CoralStage
				var view: Vector2 = stage.get_meta("biome_water_view", Vector2.INF)
				var ocean := coral.water_at(view.x)
				_check(stage.has_meta("biome_view") and is_instance_valid(ocean) and ocean.sealed
					and view.y > ocean.surface_y() and view.y < ocean.floor_y(),
					id + ": la vista pertenece al arrecife jugable y no a un canal de ensayo")
				# V9: no confundir ancho en X con tiempo activo de nado.
				# El recorrido vivo de Coral mide el reparto temporal 60/40.
				_check(coral.ocean_paths.size() >= 2 and not coral.ocean_passages.is_empty()
					and coral.submerged_route_share() > 0.0 and coral.submerged_route_share() < 0.60,
					id + ": al menos dos sectores acuáticos y terreno seco entre ellos")
				var protected := coral.water_at(compact.spawn.x) == null and coral.water_at(compact.goal.x) == null
				for farol in stage.checkpoint_positions():
					protected = protected and coral.water_at(farol.x + 55.0) == null
				_check(protected, id + ": playas de entrada/salida y reaparición de los faroles siguen secas")
			else:
				_check(stage.get_meta("campaign_biome", "") == world_id and stage.has_meta("biome_view"),
					id + ": se instaló el mecanismo específico del mundo")
				var tile: ForestPlatform
				for node in stage.get_children():
					if node is ForestPlatform and node.visible and node.is_ground:
						tile = node
						break
				_check(is_instance_valid(tile) and tile.biome_terrain != null and tile.biome_cell.has_area(),
					id + ": terreno original sobre la misma colisión")
				if tile != null:
					terrain_cells[tile.biome_cell] = true
			main.queue_free()
			await process_frame
	_check(terrain_cells.size() == 6, "Ruinas a Volcán usan seis materiales de suelo distintos")
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("IDENTIDAD DE LOS BIOMAS: %d comprobaciones, %d fallos" % [count, failures])
	quit(0 if failures == 0 else 1)
