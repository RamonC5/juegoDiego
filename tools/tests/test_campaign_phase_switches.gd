extends SceneTree
## Ruta de menús/carga para detectar recursos vivos después de cambiar de fase.
## Las suites locales de los mundos comprueban por separado cada encuentro en uso.

const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(640, 360)
	root.content_scale_size = Vector2i(1280, 720)
	var save := "user://phase-switches-%s.json" % Time.get_ticks_usec()
	var completion := LevelProgress.new(save)
	var collection := CollectionProgress.new(save + ".collection")
	var profiles: Array[Dictionary] = []
	for world in range(1, 9):
		var id := "world_%02d" % world
		for entry: Dictionary in ForestAdventureCatalog.levels_for(id).slice(0, 3):
			profiles.append(entry)
			completion.record_completion(entry.id, {"seconds": 300.0})
		completion.record_completion(id + "_boss", {"seconds": 120.0})
	await _ticks(3)
	var idle_nodes := get_node_count()
	var loaded_sizes := {}
	var peak_nodes := 0
	var peak_orphans := 0
	# Recorrer en ambos órdenes: cada reentrada lee el mismo perfil anterior.
	for pass_number in 2:
		var persisted := LevelProgress.new(save)
		for index in profiles.size():
			var entry: Dictionary = profiles[index if pass_number == 0 else profiles.size() - index - 1]
			var route := (load(entry.scene) as PackedScene).instantiate()
			route.collection_progress = collection
			root.add_child(route)
			current_scene = route
			route.progress = persisted
			var stage: ForestStage = route.stage
			var hero: DiegoPlayer = route.player
			await _ticks(8)
			_check(stage.DEFINITION.level_id == entry.id and persisted.is_completed(entry.id)
				and stage.checkpoint_positions().size() == 2 and stage.level_keys.size() == 3,
				entry.id + ": vuelve a abrir con la partida anterior")
			var position_before := hero.position
			paused = true
			hero.controls.set_virtual_axis(1)
			await _ticks(9)
			_check(hero.position == position_before and stage.collected_keys.is_empty(),
				entry.id + ": la pausa congela la fase, incluidas las llaves")
			paused = false
			hero.controls.clear_virtual()
			var loaded := get_node_count()
			if pass_number == 0:
				loaded_sizes[entry.id] = loaded
			else:
				_check(loaded_sizes[entry.id] == loaded, entry.id + ": la reentrada no acumula nodos")
			peak_nodes = maxi(peak_nodes, loaded)
			current_scene = null
			route.queue_free()
			await _ticks(4)
			var live := get_node_count()
			peak_orphans = maxi(peak_orphans, int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
			_check(live == idle_nodes, entry.id + ": no deja nodos activos al volver")
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(save + suffix)
	await CLEANUP.flush(self)
	_check(peak_orphans == 0, "ningún nodo queda separado de su fase")
	print("CAMBIO DE FASE: %d comprobaciones, %d fallos, pico %d nodos, %d nodos huérfanos observados" %
		[checks, failures, peak_nodes, peak_orphans])
	quit(0 if failures == 0 else 1)


func _ticks(count: int) -> void:
	for frame in count:
		await physics_frame
		await process_frame


func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	if not ok:
		print("FALLO " + label)
