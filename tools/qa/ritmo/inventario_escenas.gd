extends SceneTree
## Audit harness: catalogue → 24 real scenes → positions of mechanisms, keys and faroles.
## Does not claim traversability; requires the route traces alongside the JSONL.
const BITS := ["root_gate", "root_bridge", "throw_target", "vine_crossing", "spring_pad",
	"forest_spring_", "forest_canopy_crossing", "forest_ramon_canopy", "forest_tension_branch",
	"coral_water", "coral_reef", "coral_wreck", "coral_predator", "coral_ferry", "coral_current",
	"sun_gate", "solar_", "ice_descent", "ice_banked", "ice_cracking", "ice_icicle",
	"crystal_", "swamp_balance", "swamp_tide", "swamp_bridge", "sky_wind", "sky_flight",
	"sky_sail", "obsidian_valve_crossing", "obsidian_volcano", "volcan_bridge_route",
	"pressure_piston", "volcan_foundry_piston", "volcan_tilting_bridge", "rhythm_echo"]
const PROPS := ["left_bank", "right_bank", "gap", "jump_gaps", "high", "shuttle_docks", "width",
	"position", "phase", "variant", "keep_ramp", "practice", "finale", "kind", "direction", "is_door",
	"near_bank", "far_bank", "reaches", "target_x", "lane", "length", "mode", "region",
	"span", "travel", "deck_home", "breakable", "pivot", "enemy_index", "_valves", "_steam_stops",
	"start_x", "has_sluice", "refuge_kind", "sequence", "rooms", "crossings", "relays", "fronts", "soaring_lanes", "crossing_ordinals",
	"switch_points", "gallery", "ledges", "steering", "fixed_decks", "rescue_decks", "piston_dock", "bridge_route"]
const MARKS := ["forest_recovery_lesson_crown", "forest_canopy_crossing", "forest_canopy_upper_deck", "wind_canopy_shortcuts",
	"ramon_canopy_choice", "return_canopy_vine", "main_rhythm_sites", "route_choice_bounds", "route_feature_preview",
	"obsidian_act_finale", "obsidian_pressure_crossings", "obsidian_tilting_bridges", "mangrove_refuge",
	"big_fauna_index", "big_fauna_plan", "forest_rhythm_passages", "journey_encounters", "pyramid_chambers", "route_choice_swim_lanes", "biome_view"]
var output: FileAccess
var errors := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var dest: String = args[0] if not args.is_empty() else "user://inventario.jsonl"
	output = FileAccess.open(dest, FileAccess.WRITE)
	if output == null:
		quit(2)
		return
	root.size = Vector2i(1280,720)
	root.content_scale_size = Vector2i(1280,720)
	var data := LevelProgress.new("user://audit-ritmo-levels.json")
	var book := CollectionProgress.new("user://audit-ritmo-collection.json")
	for world in range(1,9):
		for phase in range(1,4):
			var id := "world_%02d_level_%02d" % [world,phase]
			var scene := ForestAdventureCatalog.scene_for(id,data)
			if scene.is_empty() or not ResourceLoader.exists(scene,"PackedScene"):
				push_error(id + " not offered")
				errors += 1
				continue
			var main := (load(scene) as PackedScene).instantiate()
			main.collection_progress = book
			root.add_child(main)
			current_scene = main
			for tick in range(4):
				await physics_frame
			var stage := main.stage as ForestStage
			if stage == null:
				push_error(id + " no adventure stage")
				errors += 1
				main.queue_free()
				await process_frame
				continue
			var d := stage.DEFINITION
			var nodes: Array[Dictionary] = []
			_collect(stage, nodes)
			var marks := {}
			for name_any in MARKS:
				if stage.has_meta(name_any):
					marks[name_any] = _clean(stage.get_meta(name_any))
			var gates := []
			for gate in stage.root_gates:
				var spec: Array = []
				for s in gate.definition.stations:
					spec.append({"pine":_clean(s.pine_position),"id":str(s.mechanism_id),"target":_clean(s.target_position),"bridge":_clean(s.bridge_rect)})
				gates.append({"at":_clean(gate.position),"id":str(gate.definition.gate_id),"stations":spec,
					"natural":gate.has_meta(&"forest_rhythm_passage"),"open_on_load":gate.is_open})
			var fauna := []
			for e in stage.enemies:
				var record := {"at":_clean(e.position),"node":str(e.name),"scale":_clean(e.scale),"ids":[]}
				for k in [&"family",&"species_id",&"definition",&"movement_bounds",&"active",&"platform_guard",&"_big_tactic",&"tactical_size"]:
					if k in e:
						record[str(k)] = _clean(e.get(k))
				fauna.append(record)
			var areas := []
			if stage is CoralStage:
				for water in stage.ocean_paths:
					areas.append({"node":str(water.name),"at":_clean(water.position),"width":water.width,"outlets":_clean(water.outlets),"vents":_clean(water.vents),"sealed":water.sealed})
			var record := {"id":id,"path":scene,"begin":_clean(d.spawn),"end":_clean(d.goal),"width":d.width,
				"keys":_clean(stage.level_keys),"lights":_clean(stage.checkpoint_positions()),"rests":_clean(stage.authored_rest_positions()),
				"ground":_clean(d.ground_sections),"raised":_clean(d.raised_platforms),"regions":_clean(d.region_starts),
				"gates":gates,"bridges":_clean(stage.bridges),"dianas":_clean(stage.throw_targets),"ravines":_clean(stage.vine_crossings),
				"movers":_movers(stage.moving_platforms),"fauna":fauna,"fauna_kinds":_clean(d.enemy_kinds),"water":areas,"nodes":nodes,"marks":marks}
			var ice := stage.get_node_or_null("IcePeaksRuns")
			if ice != null:
				record["snow"] = _clean(ice.get("snow_bays"))
				record["ice_course"] = {"bank": _clean(ice.get("bank")), "descents": _clean(ice.get("descents")),
					"alcoves": _clean(ice.get("alcoves")), "cornices": _clean(ice.get("cornices"))}
			if "crossings" in stage:
				record["crossings"] = _clean(stage.get("crossings"))
				record["soaring_lanes"] = _clean(stage.get("soaring_lanes"))
				var flight = stage.get("flight")
				if is_instance_valid(flight):
					record["sky_choices"] = {"relays": _clean(flight.get("relays")),"fronts": _clean(flight.get("fronts"))}
			output.store_line(JSON.stringify(record))
			print(id, " · ", nodes.size(), " inspectable mechanisms / ", stage.checkpoint_positions().size(), " faroles")
			main.queue_free()
			await process_frame
			await physics_frame
	output.close()
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("inventory errors ",errors)
	quit(int(errors>0))

func _movers(source: Array[ForestMovingPlatform]) -> Array:
	var records := []
	for m in source:
		var d := m.definition
		records.append({"start":_clean(d.start_position),"end":_clean(d.end_position),
			"id":str(d.platform_id),"live":m.collision_layer != 0,"meta":_clean(m.get_meta_list())})
	return records

func _collect(obj: Node, result: Array[Dictionary]) -> void:
	for node in obj.get_children():
		var s: Script = node.get_script()
		if node is Node2D and s != null:
			var tag: String = s.resource_path.get_file().get_basename()
			var biome := s.resource_path.contains("/levels/biomes/")
			var listed := false
			for bit: String in BITS:
				if tag == bit or (bit.ends_with("_") and tag.begins_with(bit)):
					listed = true
					break
			if biome or listed:
				var row := {"node":str(node.name),"type":tag,"at":_clean(node.position),"global":_clean(node.global_position),"parent":str(obj.name)}
				for prop: String in PROPS:
					if prop in node and prop != "position":
						row[prop] = _clean(node.get(prop))
				result.append(row)
		_collect(node, result)

func _clean(v: Variant, depth := 0) -> Variant:
	if depth > 3:
		return null
	if v is Vector2 or v is Vector2i:
		return [v.x,v.y]
	if v is Vector3 or v is Vector3i:
		return [v.x,v.y,v.z]
	if v is Vector4 or v is Vector4i:
		return [v.x,v.y,v.z,v.w]
	if v is Rect2 or v is Rect2i:
		return [v.position.x,v.position.y,v.size.x,v.size.y]
	if v is Node2D:
		var tag: String = v.get_script().resource_path.get_file().get_basename() if v.get_script() != null else v.get_class()
		return {"at":[v.global_position.x,v.global_position.y],"node":str(v.name),"type":tag}
	if v is Resource:
		return v.resource_path
	if v is Dictionary:
		var d := {}
		for k: Variant in v:
			d[str(k)] = _clean(v[k], depth+1)
		return d
	if v is Array or v is PackedVector2Array or v is PackedVector3Array or v is PackedVector4Array \
			or v is PackedFloat64Array or v is PackedFloat32Array or v is PackedInt32Array or v is PackedStringArray:
		var list := []
		for item: Variant in v:
			list.append(_clean(item, depth+1))
		return list
	return str(v) if v is StringName or v is Object else v
