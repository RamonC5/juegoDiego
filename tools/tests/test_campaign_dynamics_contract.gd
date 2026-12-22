extends SceneTree
## Executes the real adventure catalogue. The reference was captured from
## Super Diego 0.34.0 before the mechanics changed, not from authoring coordinates.

const REFERENCE := "res://tools/tests/fixtures/campaign_dynamics_contract.json"
const EXPORT_FLAG := "--export-campaign-contract"
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		print("FALLO ", message)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://campaign-dynamics-%d" % OS.get_process_id()
	var profile := CollectionProgress.new(scratch)
	var snapshots := {}
	var reference: Dictionary = {}
	var export := OS.get_cmdline_user_args().has(EXPORT_FLAG)
	if not export:
		reference = JSON.parse_string(FileAccess.get_file_as_string(REFERENCE))
	for world in range(1, 9):
		var levels := ForestAdventureCatalog.levels_for("world_%02d" % world)
		for index in range(3):
			var entry: Dictionary = levels[index]
			var main: Node2D = (load(entry.scene) as PackedScene).instantiate()
			main.collection_progress = profile
			root.add_child(main)
			var stage: ForestStage = main.stage
			await physics_frame
			await physics_frame
			var snapshot := _snapshot(stage)
			if export:
				snapshots[entry.id] = snapshot
			else:
				var previous: Dictionary = reference[entry.id]
				_check(snapshot.span == previous.span, "%s conserva la longitud y la meta" % entry.id)
				var same_keys: bool = snapshot.keys == previous.keys
				if world == 1:
					same_keys = stage.has_meta(&"canopy_key_routes") and stage.level_keys.size() == 3
					for i in stage.level_keys.size():
						var known: Vector2 = str_to_var("Vector2" + previous.keys[i])
						var key: LevelKey = stage.level_keys[i]
						same_keys = same_keys and key.slot == i and is_equal_approx(key.position.x, known.x) and key.position.y < 240.0
				elif world == 3:
					var rooms: Array = stage.get_meta(&"pyramid_chambers", [])
					var mirrors: Array = stage.get_meta(&"pyramid_mirrors", [])
					var sand: Array = stage.get_meta(&"pyramid_sand_rooms", [])
					var optical: Array = stage.get_meta(&"pyramid_optical_rooms", [])
					var lock_rooms := rooms.filter(func(room: Node2D): return bool(room.get("holds_key")))
					same_keys = lock_rooms.size() == 3 and stage.level_keys.size() == 3
					var previous_key_x := 0.0
					for i in stage.level_keys.size():
						if not same_keys or i >= lock_rooms.size():
							break
						var key: LevelKey = stage.level_keys[i]
						var room: Node2D = lock_rooms[i]
						same_keys = key.slot == i and key.position.x > previous_key_x and key.position.x > room.position.x \
							and key.position.x < room.position.x + 940.0 and key.position.y < 400.0
						previous_key_x = key.position.x
					_check(rooms.size() == [4, 3, 3][index] and mirrors.size() == [4, 0, 0][index]
						and sand.size() == [0, 2, 2][index] and optical.size() == [0,1,1][index],
						"%s cambia la mecánica en vez de repetir cámaras de espejos" % entry.id)
					# La cámara óptica reemplaza una sala ya existente y porta una
					# de las llaves, nunca añade una cuarta o un atajo.
					if index > 0:
						var expected: StringName = &"ruins_sand_decision" if index == 1 else &"ruins_weight_ascent"
						_check(optical.size() == 1 and optical[0] == stage.get_meta(expected, null)
							and optical[0] in lock_rooms and bool(optical[0].get("holds_key")) and optical[0] not in sand
							and optical[0] not in mirrors, "%s conserva tres puertas de llave con dinámica óptica propia" % entry.id)
				_check(same_keys and snapshot.keys.size() == 3 and not stage.exit_door.is_open,
					"%s conserva las tres llaves y no abre la puerta antes de tiempo" % entry.id)
				_check(snapshot.checkpoints == previous.checkpoints and snapshot.checkpoints.size() == 2,
					"%s conserva sus dos faroles interiores" % entry.id)
				_check(snapshot.common_digest == previous.common_digest and snapshot.special == previous.special,
					"%s conserva todos los IDs de colección activos de 0.34.0" % entry.id)
				_check(snapshot.common_count + snapshot.special.size() == [74, 80, 86][index],
					"%s conserva el límite de colección" % entry.id)
				var optional_sites: Dictionary = stage.get_meta(&"route_feature_pickups", {})
				_check(not optional_sites.is_empty(), "%s instala su nueva ruta en la escena real" % entry.id)
				if not optional_sites.is_empty():
					var realized := 0
					for item: ForestCollectible in stage.collectibles:
						for position: Vector2 in optional_sites:
							if item.position.is_equal_approx(position):
								realized += 1
								break
					_check(realized > 0, "%s conserva un premio de verdad en el reto nuevo" % entry.id)
			main.queue_free()
			await process_frame
			await physics_frame
	if export:
		var file := FileAccess.open(ProjectSettings.globalize_path(REFERENCE), FileAccess.WRITE)
		file.store_string(JSON.stringify(snapshots, "\t") + "\n")
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("CONTRATO DE DINÁMICAS: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _snapshot(stage: ForestStage) -> Dictionary:
	var common: Array[String] = []
	var special: Array[String] = []
	for item in stage.collectibles + stage.fragments:
		# La coordenada histórica se mantiene independiente de la posición física.
		var id: String = item.persistent_id
		if item.has_meta(&"route_pickup"):
			common.append(id.get_slice("/", 2) + "/" + id.get_slice("/", 3))
		else:
			special.append(id)
	common.sort()
	special.sort()
	var keys: Array[String] = []
	for key in stage.level_keys:
		keys.append(str(key.position))
	var checkpoints: Array[String] = []
	for at in stage.checkpoint_positions():
		checkpoints.append(str(at))
	return {
		"span": [str(stage.DEFINITION.spawn), str(stage.DEFINITION.goal)],
		"keys": keys, "checkpoints": checkpoints,
		"common_count": common.size(), "common_digest": JSON.stringify(common).sha256_text(),
		"special": special,
	}
