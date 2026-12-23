extends "res://tools/tests/test_forest_fauna_v2_scope.gd"
## Diagnóstico reproducible: captura la revisión exacta de W2 contra el
## historial normalizado. Nunca escribe fixtures. Ejecutar en base y candidato.
func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	_portones_delta = JSON.parse_string(FileAccess.get_file_as_string(PORTONES_DELTA)).adventures
	_reactive_text = JSON.parse_string(FileAccess.get_file_as_string(REACTIVE_TEXT_DELTA))
	_rest_fauna_delta = JSON.parse_string(FileAccess.get_file_as_string(REST_FAUNA_DELTA))
	_coral_combat_delta = JSON.parse_string(FileAccess.get_file_as_string(CORAL_COMBAT_DELTA))
	_coral_relief_delta = JSON.parse_string(FileAccess.get_file_as_string(CORAL_RELIEF_DELTA)).levels
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].begins_with("/tmp/"):
		push_error("Indicar un archivo temporal /tmp/…; nunca se reemplazan fixtures")
		quit(2)
		return
	var result: Dictionary = {}
	var scratch := "user://coral-v9-probe-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch)
	var collection := CollectionProgress.new(scratch+".inventory")
	# Mismo orden y ciclos físicos que la suite global.
	for level in [1,2,3]:
		var prior: Node2D = (load(ForestAdventureCatalog.scene_for("world_01_level_%02d"%level,progress)) as PackedScene).instantiate()
		prior.collection_progress = collection
		root.add_child(prior)
		current_scene = prior
		await physics_frame
		await physics_frame
		await _release(prior)
	for phase in [1,2,3]:
		var id := "world_02_level_%02d" % phase
		var game: Node2D = (load(ForestAdventureCatalog.scene_for(id,progress)) as PackedScene).instantiate()
		game.collection_progress = collection
		root.add_child(game)
		current_scene = game
		await physics_frame
		await physics_frame
		var stage: CoralStage = game.stage
		var texts: Dictionary = {}
		for enemy in stage.enemies:
			texts[str(enemy.spawn_index)] = {"kind":enemy.kind,"warning":enemy.design.get("warning"),"counter":enemy.design.get("counter")}
		var rows := _gate_territory(stage)
		var manifest := {}
		for item in stage.collectibles+stage.fragments:
			manifest[item.persistent_id] = "fragment" if item is ForestFragment else ("crystal" if item.crystal else "leaf")
		var gate := stage.exit_door
		var key_identity := stage.level_keys.map(func(k): return [k.slot, str(k.definition.theme_id), k.definition.resource_path])
		result[id] = {"snapshot":_snapshot(stage), "territory":_digest(rows), "rows":rows, "text":texts,
			"gate":[_rect(gate.passage_rect_world()),gate.physical_frame_rects().map(func(r): return _rect(r)),gate.physical_leaf_rects().map(func(r): return _rect(r))],
			"manifest":manifest, "identity":{"spawn":_p(stage.DEFINITION.spawn),"goal":_p(stage.DEFINITION.goal),"width":stage.DEFINITION.width,
				"secret":_p(stage.DEFINITION.secret_grove),"key_identity":key_identity,
				"secret_totem":_p(stage.secret_totem.global_position) if is_instance_valid(stage.secret_totem) else [],
				"rest":stage.authored_rest_positions().map(func(p):return _p(p)),
				"lights":stage.checkpoint_positions().map(func(p):return _p(p)),
				"stations":stage.object_stations.map(func(o):return str(o.definition.object_id))}}
		await _release(game)
	var arena_id := "world_02_boss"
	var arena: Node2D = (load(ForestAdventureCatalog.scene_for(arena_id,progress)) as PackedScene).instantiate()
	arena.collection_progress = collection
	root.add_child(arena)
	current_scene = arena
	await physics_frame
	await physics_frame
	var stage: ForestStage = arena.stage
	var boss: Node = stage.boss
	var supplies: Array = []
	for item in stage.pine_stations+stage.object_stations:
		supplies.append([item.definition.object_id,_p(item.position)])
	result[arena_id] = {"boss_script":boss.get_script().resource_path,"supplies":supplies,
		"ground":stage.DEFINITION.ground_sections.map(func(r):return _rect(r)),
		"hp":boss.get("maximum_health") if "maximum_health" in boss else boss.get("health"),
		"start":_p(stage.player.position),"hero_tuning":_tuning(stage.player),
		"scene_script":arena.get_script().resource_path,"static_geometry_digest":_static_geometry(stage),
		"collision":[stage.player.collision_layer,stage.player.collision_mask],
		"no_farols":stage.checkpoint_positions().is_empty(),"no_stomp":not boss.has_method("receive_stomp")}
	await _release(arena)
	await CLEANUP.flush(self)
	var f := FileAccess.open(args[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(result,"  ")+"\n")
	f.close()
	print("COSTA V9 GLOBAL CAPTURE ",result.keys())
	quit()
