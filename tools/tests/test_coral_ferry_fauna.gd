extends SceneTree
## Brincamar debe anunciarse y salir del agua al pasar Diego en una balsa real.
## La prueba coloca a Diego en la balsa para aislar el encuentro, no altera la ruta.

const AUDIO_CLEANUP := preload("res://tools/tests/audio_cleanup.gd")

var checks: int
var failures: int


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> bool:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)
	return condition


func _step(frames: int) -> void:
	for frame in frames:
		await physics_frame
		await process_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://test-fish-ferry-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	for suffix in ["level_01", "level_02", "level_03", "boss"]:
		progress.record_completion("world_01_" + suffix, {})
	for level in range(1, 4):
		var id := "world_02_level_%02d" % level
		var path := ForestAdventureCatalog.scene_for(id, progress)
		if _check(ResourceLoader.exists(path, "PackedScene"), id + ": abierta desde el catálogo real"):
			var game := (load(path) as PackedScene).instantiate()
			game.collection_progress = CollectionProgress.new(scratch + ".collection")
			root.add_child(game)
			current_scene = game
			await _step(2)
			await _verify_ferry_encounter(id, game.stage as CoralStage, game.player as DiegoPlayer)
			game.queue_free()
			await process_frame
		progress.record_completion(id, {})
	for extension in ["", ".bak", ".tmp", ".collection", ".collection.bak"]:
		if FileAccess.file_exists(scratch + extension):
			DirAccess.remove_absolute(scratch + extension)
	await AUDIO_CLEANUP.flush(self)
	print("PEZ Y BALSA: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _verify_ferry_encounter(id: String, stage: CoralStage, hero: DiegoPlayer) -> void:
	var fish: BiomeEnemy
	for enemy in stage.enemies:
		if enemy.kind == "brincamar":
			fish = enemy as BiomeEnemy
			break
	if not _check(is_instance_valid(fish), id + ": Brincamar presente en el canal"):
		return
	var ferry: ForestMovingPlatform
	for platform in stage.moving_platforms:
		var start := platform.definition.start_position
		var end := platform.definition.end_position
		if platform.is_ferry and absf(start.y - CoralWater.SURFACE) < 10.0 and is_equal_approx(start.y, end.y) \
				and fish._home.x > minf(start.x, end.x) and fish._home.x < maxf(start.x, end.x):
			ferry = platform
			break
	if not _check(is_instance_valid(ferry), id + ": balsa física sobre la patrulla del pez"):
		return
	# Breve precarga de física, para no evaluar la transformada anterior del cuerpo.
	ferry.elapsed = ferry.definition.stop_seconds + ferry.definition.travel_seconds * 0.1
	await _step(8)
	var before := ferry.position.x
	hero.respawn(ferry.position + Vector2(0, -2))
	var carried := false
	var max_carried_displacement := 0.0
	var warned := false
	var warned_on_deck := false
	var strikes := 0
	var apex := fish.position.y
	for frame in 220:
		await _step(1)
		carried = carried or ferry.carries(hero)
		if ferry.carries(hero):
			max_carried_displacement = maxf(max_carried_displacement,absf(ferry.position.x-before))
		if not is_instance_valid(fish):
			continue
		if fish.action == BiomeEnemy.Action.TELL:
			warned = true
			warned_on_deck = warned_on_deck or ferry.carries(hero)
		strikes = maxi(strikes, fish.strike_count)
		apex = minf(apex, fish.position.y)
	# A render fijo 30 el ciclo puede volver a la X inicial después
	# de 220 cuadros. Medir el máximo real mientras lo lleva evita
	# confundir el retorno de la balsa con ausencia de movimiento.
	_check(carried and max_carried_displacement > 40.0,id + ": Diego viaja en una balsa que se mueve")
	_check(warned and warned_on_deck, id + ": aviso mientras Diego está a bordo, sin pisotón a través de la cubierta")
	_check(strikes > 0 and apex < ferry.position.y - 16.0, id + ": el pez sale del agua y rebasa la cubierta")
