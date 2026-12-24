extends SceneTree
## Auditoría de las nuevas bifurcaciones. Base a888b5c, Godot 4.7.2.
## V2: misión, colección y arenas idénticas; plazas históricas preservadas,
## nuevos ejemplares declarados por territorio (incluido Cielo).
const REFERENCE := "res://tools/tests/fixtures/campaign_forks_base.json"
# Main 6263896c, antes de Cielo V8. Sin alterar referencia histórica.
const V8_REFERENCE := "res://tools/tests/fixtures/sky_v8_scope_base.json"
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

func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])

func _snapshot(stage: ForestStage) -> Dictionary:
	var d := stage.DEFINITION
	var optional: Array = []
	var optional_ids: Array = []
	for item in stage.collectibles + stage.fragments:
		optional.append([item.persistent_id, _p(item.position)])
		optional_ids.append(item.persistent_id)
	optional.sort_custom(func(a, b): return a[0] < b[0])
	optional_ids.sort()
	var keys := stage.level_keys.map(func(k): return [k.slot, _p(k.position)])
	var ext:Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
	var historical_lights:Array=ext.get("old_checkpoints",stage.checkpoint_positions())
	var historical_goal:Vector2=ext.get("old_goal",d.goal)
	var historical_width:float=float(ext.get("old_width",d.width))
	var lights := historical_lights.map(func(p): return _p(p))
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
	if is_instance_valid(stage.forest_ride_mount):
		mount = _p(stage.forest_ride_mount.position)
	return {
		"optional_count": optional.size(),
		"optional_ids": _digest(optional_ids),
		"mission_digest": _digest([_p(d.spawn), _p(historical_goal), historical_width, keys, lights, rests, totems, secret_info, _p(d.secret_grove), _p(d.canopy_secret)]),
		"unique_slots": _digest(slots),
		"species_count": species.size(),
		"optional_distinct": optional_ids.size() == optional_ids.duplicate().filter(func(id): return optional_ids.count(id) == 1).size(),
		"optional_digest": _digest(optional),
		"route_digest": _digest([_p(d.spawn), _p(d.goal), d.width, keys, lights, rests,
			d.ground_sections.map(func(r): return _rect(r)),
			d.raised_platforms.map(func(r): return _rect(r)),
			targets, bridges, gates, totems, mount, _p(d.secret_grove), _p(d.canopy_secret)]),
		"fauna_count": fauna.size(),
		"fauna_digest": _digest(fauna),
		"bodies_digest": _digest(bodies)
	}

func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var scratch := "user://campaign-forks-%d" % OS.get_process_id()
	var profile := CollectionProgress.new(scratch)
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
	for world in range(1,9):
		for phase in range(1,4):
			var id := "world_%02d_level_%02d" % [world,phase]
			var path := ForestAdventureCatalog.scene_for(id,progress)
			_check(not path.is_empty() and not progress.is_completed(id),id+" accesible desde perfil nuevo sin victoria")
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
			_check(snap.optional_count == [74,80,86][phase-1], id + " cuenta opcionales vigente")
			_check(snap.optional_distinct and snap.species_count == phase + 2,id + " IDs únicos y progresión de especies")
			if export_file.is_empty():
				if not reference.has(id):
					_check(false,id + " falta la referencia")
				else:
					var was: Dictionary = reference[id]
					_check(snap.optional_ids == was.optional_ids and snap.optional_count == was.optional_count,
						id + " preserva todos los IDs de colección")
					_check(snap.mission_digest == was.mission_digest,
						id + " preserva misión, llaves, faroles, claros, tótems y desvíos")
					var original_count := int(was.fauna_count)
					var historical := stage.enemies.slice(0, original_count)
					_check(stage.enemies.size() >= original_count and _digest(historical.map(func(e): return [e.spawn_index,e.kind])) == was.unique_slots,
						id + " conserva índices y familias históricas")
					_check(_digest(historical.map(func(e): return [e.kind,e._height,e._half_width,e._stomp.half_width,e._stomp_height])) == was.bodies_digest,
						id + " conserva cuerpos históricos")
					var route_slots: Dictionary = stage.get_meta(&"campaign_fork_fauna_slots_v2",{})
					_check(stage.enemies.slice(original_count,int(stage.get_meta(&"campaign_expansion_v4",{}).get("old_enemy_count",stage.enemies.size()))).all(func(e): return route_slots.has(e.spawn_index) and e.fork_route_id!=&""),
						id + " sólo añade fauna declarada en rutas nuevas")
					var forks: Array = stage.get_meta(&"campaign_fork_routes_v2",[])
					_check(not forks.is_empty(),id+" presenta una expedición principal V2")
					for fork:Dictionary in forks:
						var label := id + " " + str(fork.id)
						_check(fork.start is Vector2 and fork.merge is Vector2 and fork.merge.x-fork.start.x>=1800.0 and fork.routes.size()==2,
							label+" entrada y convergencia sustanciales")
						var regions: Array[Array] = []
						for route:Dictionary in fork.routes:
							var domain:Array=route.get("regions",[route.get("territory",Rect2())])
							regions.append(domain)
							var key:=StringName("%s/%s"%[fork.id,route.id])
							var enemies:=stage.enemies.filter(func(e):return e.fork_route_id==key)
							_check(route.waypoints.size()>=2 and not domain.is_empty() and enemies.size()>=1,label+" "+str(route.id)+" recorrido y fauna local")
							_check(enemies.all(func(e):return e.fork_target_allowed(stage.to_global(e._home))),label+" "+str(route.id)+" origen de encuentros dentro de su hábitat")
						if regions.size()==2:
							var clear:=true
							for a:Rect2 in regions[0]:
								for b:Rect2 in regions[1]:
									clear=clear and not a.intersects(b)
							_check(clear,label+" hábitats centrales independientes")

			await CLEANUP.flush(self)
			current_scene = null
			game.queue_free()
			await process_frame
			await physics_frame
	for world in range(1,9):
		var id := "world_%02d_boss" % world
		var path := ForestAdventureCatalog.scene_for(id,progress)
		_check(not path.is_empty() and not progress.is_completed(id),id + " desbloqueado sin victoria")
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
			"start": _p(stage.player.position), "hero_tuning": [stage.player.tuning.gravity],
			"no_farols": stage.checkpoint_positions().is_empty(), "no_stomp": not boss.has_method("receive_stomp")}
		snapshots[id] = snap
		_check(snap.no_farols and snap.no_stomp and supplies.size() == 3, id + " contrato arena y objetos lanzables")
		if export_file.is_empty():
			_check(reference.has(id) and JSON.parse_string(JSON.stringify(snap)) == reference.get(id, {}),
				id + " conserva script, suministros, vida y terreno de la arena")
		await CLEANUP.flush(self)
		current_scene = null
		game.queue_free()
		await process_frame
		await physics_frame
	if not export_file.is_empty():
		var file := FileAccess.open(export_file, FileAccess.WRITE)
		if file == null:
			push_error("No se pudo guardar referencia")
			quit(2)
			return
		file.store_string(JSON.stringify(snapshots, "\t") + "\n")
		file.close()
	_check(snapshots.size() == 32, "24 aventuras y 8 jefes abiertos realmente")
	for suffix in ["", ".bak", ".tmp", ".progress", ".progress.new"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await CLEANUP.flush(self)
	print("ALCANCE CAMPAÑA: %d comprobaciones, %d fallos." % [checks,failures])
	quit(int(failures > 0))
