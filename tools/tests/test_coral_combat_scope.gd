extends SceneTree
## Inventario fijo de las tres aventuras de Costa y sus encuentros especiales.
## Captura de referencia del main exacto anterior al combate. No modificar
## la escena, ni regenerar el inventario a partir de la candidata.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const REFERENCE := "res://tools/tests/fixtures/coral_combat_scope.json"
const BASE := "de3f192d4bd47492a5de3c0c0ff7e0ef36873b89"
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _p(point: Vector2) -> Array:
	return [roundi(point.x*100.0),roundi(point.y*100.0)]


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _capture(stage: CoralStage) -> Dictionary:
	var hunters := []
	for hunter in stage.hunters:
		hunters.append([hunter.kind,_p(hunter.home),_p(hunter.limits),
			_p(hunter.reef) if hunter.reef.is_finite() else [],
			stage.dive_waters.find(hunter.water)])
	var water := []
	for volume in stage.dive_waters:
		var wrecks := []
		for wreck in volume.wrecks:
			wrecks.append([_p(wreck.position),_p(wreck.wheel_world()),wreck.direction,
				wreck.controllable,wreck.cargo_rigged,wreck.pulsed,wreck.boarded])
		water.append([_p(volume.position),roundi(volume.width*100),roundi(volume.depth*100),
			volume.sealed,volume.allow_items,volume.has_key,_p(volume.shore_banks),
			volume.surface_current,volume.deep_current,volume.flow_bands.map(func(b):return [b.x,b.y,b.z,b.w]),
			volume.vents.map(func(v):return [v.x,v.y,v.z,v.w]),wrecks])
	return {"hunters":hunters,"shelters":stage.shelters.map(func(p):return _p(p)),
		"water":water,"passages":stage.ocean_passages.map(func(p):return [_p(p.point),p.habitat,p.deep]),
		"keys":stage.level_keys.map(func(k):return [k.slot,_p(k.position)]),
		"faroles":stage.checkpoint_positions().map(func(p):return _p(p)),
		"enemy_slots":stage.enemies.map(func(e):return [e.kind,e.spawn_index,_p(e._home),_p(e.patrol),roundi(e._height*100),roundi(e._half_width*100)]),
		"objects":stage.object_stations.map(func(o):return [_p(o.position),o.aquatic])}


func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var capture := OS.get_environment("CORAL_COMBAT_SCOPE_CAPTURE")
	var expected := {}
	if capture.is_empty():
		expected = JSON.parse_string(FileAccess.get_file_as_string(REFERENCE))
		if expected.get("base") != BASE:
			push_error("Referencia de Coral inválida")
			quit(2)
			return
	var result := {"base":BASE,"levels":{}}
	var scratch := "user://coral-combat-scope-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch)
	for phase in [1,2,3]:
		var id := "world_02_level_%02d" % phase
		var scene := load(ForestAdventureCatalog.scene_for(id,progress)) as PackedScene
		var game := scene.instantiate()
		game.collection_progress = CollectionProgress.new(scratch+".inventory")
		root.add_child(game)
		current_scene = game
		await physics_frame
		await physics_frame
		var stage := game.stage as CoralStage
		var snapshot := _capture(stage)
		var normalized = JSON.parse_string(JSON.stringify(snapshot))
		result.levels[id] = normalized
		if capture.is_empty():
			_check(expected.levels.get(id,{}) == normalized,id+" igualdad exacta de posiciones, volúmenes, depredadores, refugios y pecios")
			_check(bool(game.player.get("coral_combat_enabled")) and game.player.get("swim_combat_resolver").is_valid(),
				id+" opt-in de impulso presente")
		print(id," censo ",stage.enemies.size()," cazadores ",stage.hunters.size()," aguas ",stage.dive_waters.size())
		await CLEANUP.retire_scene(self,game)
	if not capture.is_empty():
		var file:=FileAccess.open(capture,FileAccess.WRITE)
		file.store_string(JSON.stringify(result,"\t")+"\n")
	else:
		var arena: Node = load("res://game/boot/coral_boss.tscn").instantiate()
		root.add_child(arena)
		current_scene = arena
		await physics_frame
		_check(not bool(arena.player.get("coral_combat_enabled")) and not arena.player.get("swim_combat_resolver").is_valid(),
			"Corazán conserva objetos, sin impulso ofensivo")
		await CLEANUP.retire_scene(self,arena)
	await CLEANUP.flush(self)
	print("ALCANCE COMBATE CORAL: ",checks," comprobaciones, ",failures," fallos")
	quit(int(failures>0))
