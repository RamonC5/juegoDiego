extends SceneTree
## Contrato de esta revisión: inventario de las 24 escenas reales, desde el
## main fusionado 888e87b; comprueba el contenido material y los IDs históricos.
## El tamaño de las criaturas forestales es la única excepción de fauna a la
## igualdad. No se convierte esta prueba de inventario en una prueba de ruta.

const REFERENCE := "res://tools/tests/fixtures/forest_revision_scope.json"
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
	for item in stage.collectibles + stage.fragments:
		optional.append([item.persistent_id, _p(item.position)])
	optional.sort_custom(func(a, b): return a[0] < b[0])
	var keys := stage.level_keys.map(func(k): return [k.slot, _p(k.position)])
	var lights := stage.checkpoint_positions().map(func(p): return _p(p))
	var rests := stage.authored_rest_positions().map(func(p): return _p(p))
	var targets := stage.throw_targets.map(func(t): return [str(t.definition.mechanism_id), _p(t.position), t.active])
	var bridges := stage.bridges.map(func(b): return [str(b.definition.mechanism_id), _rect(b.definition.bridge_rect), b.state])
	var gates := stage.root_gates.map(func(g):
		return [str(g.definition.gate_id), _p(g.position), g.definition.stations.map(func(s): return str(s.mechanism_id)), g.is_open])
	var fauna := stage.enemies.map(func(e): return [e.spawn_index, e.kind, _p(e._home), _p(e.patrol)])
	var bodies := stage.enemies.map(func(e): return [e.kind, e._height, e._half_width, e._stomp.half_width, e._stomp_height])
	var totems: Array = []
	for node in stage.find_children("*", "", true, false):
		if node is ForestSecretTotem:
			totems.append(_p(node.global_position))
	var mount: Array = []
	if is_instance_valid(stage.forest_ride_mount):
		mount = _p(stage.forest_ride_mount.position)
	return {
		"optional_count": optional.size(),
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
	var scratch := "user://forest-revision-%d" % OS.get_process_id()
	var profile := CollectionProgress.new(scratch)
	var progress := LevelProgress.new(scratch + ".progress")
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
			if export_file.is_empty():
				if not reference.has(id):
					_check(false,id + " falta la referencia")
				else:
					var was: Dictionary = reference[id]
					_check(snap.optional_digest == was.optional_digest, id + " preserva posición e ID de todos los premios")
					_check(snap.route_digest == was.route_digest, id + " preserva geometría, dianas, portones, puentes, llaves, faroles y tótems")
					_check(snap.fauna_digest == was.fauna_digest and snap.fauna_count == was.fauna_count,
						id + " preserva plazas, especies y patrullas")
					if world != 1:
						_check(snap.bodies_digest == was.bodies_digest, id + " conserva cuerpos fuera del Bosque")
						_check(not (stage.bridges + stage.root_gates + stage.throw_targets).any(func(mechanism):
							return "_forest_finish" in mechanism and bool(mechanism.get("_forest_finish"))),
							id + " no adopta el acabado exclusivo de Bosque")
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
	_check(snapshots.size() == 24, "24 aventuras abiertas realmente")
	for suffix in ["", ".bak", ".tmp", ".progress", ".progress.new"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await CLEANUP.flush(self)
	print("ALCANCE BOSQUE: %d comprobaciones, %d fallos." % [checks,failures])
	quit(int(failures > 0))
