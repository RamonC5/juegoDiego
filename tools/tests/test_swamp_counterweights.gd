extends SceneTree
## Verifica los contrapesos que conserva la campaña compacta desde el selector.

const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const STATION_SCRIPT := "res://game/features/levels/biomes/swamp_bridge_station.gd"
const BRIDGE_SCRIPT := "res://game/features/levels/biomes/swamp_bridge.gd"

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var path := "user://swamp-counterweights-%d.json" % Time.get_ticks_usec()
	var progress := LevelProgress.new(path)
	for world in range(1, 6):
		for part in ["level_01", "level_02", "level_03", "boss"]:
			progress.record_completion("world_%02d_%s" % [world, part], {})
	for number in range(1, 4):
		var id := "world_06_level_%02d" % number
		var selector: Control = load("res://game/boot/campaign/world_06/menu.tscn").instantiate()
		selector.progress = progress
		root.add_child(selector)
		current_scene = selector
		await _step(3)
		_check(not selector.level_buttons[number - 1].disabled, id + ": disponible en el selector")
		selector.level_buttons[number - 1].pressed.emit()
		await _step(8)
		var game := current_scene as Node2D
		if not _check(game != null and game.stage.DEFINITION.level_id == id, id + ": carga la aventura auténtica"):
			break
		var stage: Node2D = game.stage
		var hero: Node2D = game.player
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		var expected := number - 1
		var authored: ForestLevelDefinition = load("res://game/data/worlds/world_06/level_%02d.tres" % number)
		_check(authored.bridges.size() == (1 if number == 1 else 2)
			and stage.bridges.size() == expected and stage.throw_targets.size() == expected
			and stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2,
			id + ": conserva el recorte de ritmo, sus puentes, llaves y faroles")
		for index in stage.bridges.size():
			var bridge: RootBridge = stage.bridges[index]
			var station: Node2D = stage.throw_targets[index]
			var label := "%s %s" % [id, bridge.definition.mechanism_id]
			if not _check(station.get_script().resource_path == STATION_SCRIPT and station.collision_layer == 0
					and bridge.get_script().resource_path == BRIDGE_SCRIPT, label + ": sin diana; torno y pasarela propios"):
				continue
			await _try_bridge(hero, station, bridge, label)
		await CLEANUP.flush(self)
		game.queue_free()
		paused = false
		await _step(4)
		progress.record_completion(id, {})
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	print("CONTRAPESOS DEL MANGLAR: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _try_bridge(hero: Node2D, station: Node2D, bridge: RootBridge, label: String) -> void:
	var start := station.position - Vector2(102.0, 0)
	hero.respawn(start)
	await _step(8)
	var object := ThrowableObject.new()
	object.definition = ThrowableCatalog.DEFINITIONS[2]
	object.position = hero.position
	station.add_child(object)
	object.pick_up(hero.hand)
	object.release(1.0, Vector2.ZERO)
	_check(object.can_cause_thrown_damage(), label + ": ensayo con lanzamiento válido")
	station.receive_thrown_hit(object)
	object.queue_free()
	_check(station.active and bridge.state == RootBridge.State.CLOSED, label + ": el lanzamiento no acciona el torno")
	if not _check(await _walk_to(hero, station.position.x), label + ": llega al flotador por la orilla"):
		return
	await _step(14)
	_check(station.pressure > 0.1 and station.pressure < 1.0 and bridge.state == RootBridge.State.CLOSED,
		label + ": poco peso no despliega la pasarela")
	_check(await _walk_to(hero, start.x), label + ": puede retirarse y volver")
	await _step(23)
	_check(is_zero_approx(station.pressure) and bridge.state == RootBridge.State.CLOSED,
		label + ": al quitar el peso regresa la boya")
	_check(await _walk_to(hero, station.position.x), label + ": reintenta sin recursos")
	await _step(95)
	_check(not station.active and bridge.state == RootBridge.State.OPEN and not bridge._shape.disabled,
		label + ": el peso abre y fija la colisión")
	_check(await _walk_to(hero, bridge.definition.bridge_rect.end.x + 65.0) and hero.is_on_floor(),
		label + ": cruza físicamente hasta la otra orilla")


func _walk_to(hero: Node2D, destination: float) -> bool:
	for frame in 340:
		var offset: float = destination - hero.position.x
		if absf(offset) < 9.0:
			hero.controls.clear_virtual()
			await _step(2)
			return not hero.dead
		if hero.dead:
			break
		hero.controls.set_virtual_axis(signf(offset))
		await _step(1)
	hero.controls.clear_virtual()
	return false


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _check(ok: bool, label: String) -> bool:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])
	return ok
