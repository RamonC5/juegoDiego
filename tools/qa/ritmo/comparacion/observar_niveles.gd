extends SceneTree
## Inventario de escenas de aventura instanciadas a través del catálogo real.
## Sin simular una partida ni clasificar un objeto presente como obligatorio.

const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var _out: FileAccess
var _count := 0
var _errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var path := args[0] if not args.is_empty() else "user://ritmo-escenas.jsonl"
	_out = FileAccess.open(path, FileAccess.WRITE)
	if _out == null:
		push_error("Inventario: no se pudo abrir %s" % path)
		quit(2)
		return
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var book := CollectionProgress.new("user://inventario-ritmo-%d" % OS.get_process_id())
	var worlds := range(1, 9) if "--all" in args else [1, 4, 8]
	for world: int in worlds:
		for level: Dictionary in ForestAdventureCatalog.levels_for("world_%02d" % world):
			var id := str(level.get("id", ""))
			if not id.contains("_level_"):
				continue
			var pack := load(level.scene) as PackedScene
			if pack == null:
				push_error("No se abrió %s." % id)
				_errors += 1
				continue
			var scene := pack.instantiate() as Node2D
			scene.collection_progress = book
			root.add_child(scene)
			current_scene = scene
			await physics_frame
			await physics_frame
			var stage := scene.stage as ForestStage
			if not is_instance_valid(stage):
				push_error("No se inicializó %s." % id)
				_errors += 1
			else:
				_out.store_line(JSON.stringify(_stage_map(stage)))
				_out.flush()
				_count += 1
				print("ESCENA ", id)
			scene.queue_free()
			await process_frame
			await process_frame
	await CLEANUP.flush(self)
	_out.close()
	print("INVENTARIO RITMO: %d escenas, %d fallos." % [_count, _errors])
	quit(int(_errors > 0))


func _stage_map(stage: ForestStage) -> Dictionary:
	var d := stage.DEFINITION
	var gates := []
	for gate in stage.root_gates:
		if not is_instance_valid(gate):
			continue
		var stations := []
		for station: RootBridgeDefinition in gate.definition.stations:
			stations.append(_station(station))
		gates.append({"id": str(gate.definition.gate_id), "pos": _xy(gate.position),
			"stations": stations, "open_at_start": gate.is_open, "collision_layer": gate.collision_layer,
			"ritmo": gate.get("passage") if gate.has_meta(&"forest_rhythm_passage") else null})
	var bridges := []
	for bridge in stage.bridges:
		if is_instance_valid(bridge):
			bridges.append(_station(bridge.definition))
	var vines := []
	for vine in stage.vine_crossings:
		if is_instance_valid(vine):
			vines.append(_xy(vine.position))
	var foes := []
	var fauna_groups := {}
	var entrances: Dictionary = stage.get_meta(&"fauna_entrances", {})
	var anchors: Dictionary = stage.get_meta(&"journey_encounters", {})
	for i in d.enemy_spawns.size():
		var point := d.enemy_spawns[i]
		var species := str(d.enemy_kinds[i]) if i < d.enemy_kinds.size() else "?"
		var authored_entrance: Dictionary = entrances.get(i, {})
		var foe := stage.enemies[i] if i < stage.enemies.size() else null
		var design: Dictionary = foe.get("design") if is_instance_valid(foe) and "design" in foe else {}
		var row := {"i": i, "species":species, "pos": [point.x, point.y], "patrol":[point.z, point.w],
			"attack":str(design.get("attack", "")), "first":bool(authored_entrance.get("first", false)),
			"tactical":str(design.get("tactical_size", "")), "counter":str(design.get("counter", "")),
			"height": design.get("height", null), "width": design.get("half_width", null),
			"journey": anchors.has(i)}
		if is_instance_valid(foe):
			row["actor_pos"] = _xy(foe.position)
			row["body_annotation"] = [foe.get("_half_width"), foe.get("_height"), foe.get("_stomp_height")]
			row["body_colliders"] = _rectangles(foe)
			var stomp: Node = foe.get("_stomp")
			var contact: Node = foe.get("_contact")
			row["stomp"] = _rectangles(stomp) if is_instance_valid(stomp) else []
			row["contact"] = _rectangles(contact) if is_instance_valid(contact) else []
		foes.append(row)
		fauna_groups[species] = int(fauna_groups.get(species, 0)) + 1
	var get_secret := func(secret: Node2D) -> Variant:
		return _xy(secret.position) if is_instance_valid(secret) else null
	var optional := {"common":stage.total_leaves, "crystals":stage.total_crystals,
		"fragments":stage.fragments.size(), "fragment_ids":d.fragment_ids,
		"grove":get_secret.call(stage.secret_grove), "grove_data":_xy(d.secret_grove),
		"totem":get_secret.call(stage.secret_totem), "canopy":get_secret.call(stage.canopy_secret)}
	if "campaign_secret" in stage:
		optional.campaign_secret = get_secret.call(stage.get("campaign_secret"))
	var ids: Array[String] = []
	for item: ForestCollectible in stage.collectibles + stage.fragments:
		if is_instance_valid(item):
			ids.append(item.persistent_id)
	ids.sort()
	optional["persistent_ids"] = ids
	var keys := []
	for key in stage.level_keys:
		if is_instance_valid(key):
			keys.append({"slot":key.slot, "pos":_xy(key.position), "theme":str(key.definition.theme_id)})
	var movers := []
	for mover in stage.moving_platforms:
		if not is_instance_valid(mover):
			continue
		var mover_data := mover.definition
		movers.append({"id":str(mover_data.platform_id), "start":_xy(mover_data.start_position),
			"finish":_xy(mover_data.end_position), "length":mover_data.width, "time":mover_data.travel_seconds})
	var result := {"level":d.level_id, "title":d.subtitle, "spawn":_xy(d.spawn), "goal":_xy(d.goal),
		"authored_clearings":_coords(stage.authored_rest_positions()), "active_lamps":_coords(stage.checkpoint_positions()),
		"keys":keys, "keys_data":_coords(d.key_positions), "regions":_coords(d.region_starts), "region_names":d.region_names,
		"gates":gates, "bridges":bridges, "vines":vines, "foes":foes, "species":fauna_groups,
		"moving_platforms":movers, "meta_keys":Array(stage.get_meta_list()),
		"big_batch_index":stage.get_meta(&"big_fauna_index", -1),
		"bridge_enemy_index":stage.get_meta(&"volcan_bridge_enemy_index", -1),
		"optional":optional, "world_specific":_world_state(stage)}
	return result


func _world_state(stage: ForestStage) -> Dictionary:
	var result := {}
	var forest: Node2D = stage.get_node_or_null("ForestSpringRoute")
	if is_instance_valid(forest):
		var springs := []
		for b: ForestSpringBranch in forest.get("branches"):
			if is_instance_valid(b):
				springs.append({"pos":_xy(b.rest_position), "teaches_recovery":b.teaches_recovery})
		result["spring_branches"] = springs
		for tag: StringName in [&"forest_canopy_crossing", &"ramon_high_fruit", &"forest_canopy_upper_deck", &"return_canopy_vine"]:
			var x: Node2D = stage.get_meta(tag) if stage.has_meta(tag) else null
			if is_instance_valid(x):
				result[str(tag)] = _xy(x.position)
	var ice := stage.get_node_or_null("IcePeaksRuns") as IcePeaksRuns
	if is_instance_valid(ice):
		result["descents"] = []
		for x in ice.descents:
			result.descents.append({"pos":_xy(x.position), "physics_paths":x.paths.size(),
				"jump_gaps":_coords(x.jump_gaps)})
		result["snow_bays"] = []
		for bay in ice.snow_bays:
			result.snow_bays.append([bay.position.x, bay.end.x, bay.position.y])
		result["alcoves"] = []
		for x in ice.alcoves:
			result.alcoves.append({"pos":_xy(x.position), "variant":x.variant, "keep_ramp":x.keep_ramp})
		result["cornices"] = []
		for x in ice.cornices:
			result.cornices.append({"pos":_xy(x.position), "hi_x":x.high.position.x,
				"slabs":x.slabs.size(), "shuttle":is_instance_valid(x.shuttle)})
		for key: String in ["choice_crest", "shelter_crossing"]:
			var alternate: Node2D = ice.get(key) if key in ice else null
			if is_instance_valid(alternate):
				result[key] = _xy(alternate.position)
	if stage.DEFINITION.world_id == "world_08":
		result["pressure_crossings"] = []
		for x: ObsidianVolcano in stage.get_meta(&"obsidian_pressure_crossings", []):
			var route: Node2D = x if x.has_method("valve_position") else null
			if not is_instance_valid(route):
				route = x.get_node_or_null("CamaraDeValvulas")
			if not is_instance_valid(route):
				for child in x.get_children():
					if child.has_method("valve_position"):
						route = child
						break
			var options := _coords(route.get("_valves")) if is_instance_valid(route) else []
			result.pressure_crossings.append({"left":x.left_bank, "right":x.right_bank,
				"route": str(route.name) if is_instance_valid(route) else "", "options":options,
				"finale":bool(route.get("finale")) if is_instance_valid(route) else false,
				"rhythm":int(route.get("rhythm_profile")) if is_instance_valid(route) and "rhythm_profile" in route else 0})
		result["tilting_bridges"] = []
		for x: Node2D in stage.get_meta(&"obsidian_tilting_bridges", []):
			result.tilting_bridges.append({"pos":_xy(x.position), "span":x.get("span"),
				"breakable":x.get("breakable")})
	return result


func _station(station: RootBridgeDefinition) -> Dictionary:
	return {"id":str(station.mechanism_id), "diana":_xy(station.target_position),
		"pine":_xy(station.pine_position), "bridge_begin":_xy(station.bridge_rect.position),
		"bridge_end":_xy(station.bridge_rect.end)}


func _rectangles(body: Node) -> Array:
	var result := []
	for child: Node in body.get_children():
		var collider := child as CollisionShape2D
		if collider == null or collider.shape == null:
			continue
		var rectangle := collider.shape as RectangleShape2D
		if rectangle != null:
			result.append({"pos":_xy(collider.global_position), "size":_xy(rectangle.size), "disabled":collider.disabled})
	return result


func _coords(points: Variant) -> Array:
	var items := []
	for x: Vector2 in points:
		items.append(_xy(x))
	return items


func _xy(v: Vector2) -> Array:
	return [v.x, v.y]
