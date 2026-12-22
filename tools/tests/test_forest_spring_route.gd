extends SceneTree
## Escenas reales del selector y dos dedos, sin habilitar la vista previa.
## Los reposicionamientos preparan cada tramo; saltos y agarres son físicos.

var main: Node2D
var hero: DiegoPlayer
var stage: ForestStage
var route: Node2D
var move_at: Vector2
var tap_at: Vector2
var dragging := false
var held_direction := 0.0
var checks := 0
var failures := 0


func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	_run.call_deferred()


func _assert(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _step(count: int = 1) -> void:
	# Los impulsos y el giro aéreo se miden por tick de física. Esperar
	# además el render duplicaba los ticks a 30 FPS frente a 60 FPS.
	for i in count:
		await physics_frame


func _touch(index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	root.push_input(event, true)


func _tap() -> void:
	_touch(1, tap_at, true)
	_touch(1, tap_at, false)


# Los reajustes levantan el dedo y vuelven a tomar el eje, como un nuevo
# arrastre horizontal. No inyectar estado virtual ni falsos puntos de contacto.
func _direction(axis: float) -> void:
	var direction := signf(axis) if absf(axis) >= 0.09 else 0.0
	if direction == held_direction:
		return
	if dragging:
		_touch(0, move_at + Vector2(30, 0), false)
		dragging = false
	held_direction = direction
	if direction == 0.0:
		return
	_touch(0, move_at, true)
	dragging = true
	var event := InputEventScreenDrag.new()
	event.index = 0
	event.position = move_at + Vector2(direction * float(main.touch._travel), 0)
	root.push_input(event, true)


func _neutral_at(at: Vector2) -> void:
	_direction(0)
	hero.respawn(at)
	hero.invulnerability = 10.0
	await _step(6)


func _board(branch: ForestSpringBranch) -> bool:
	await _neutral_at(Vector2(branch.rest_position.x, 600.0))
	_tap()
	for i in 55:
		await _step()
		if branch.carries(hero):
			return true
	return false


func _run() -> void:
	var scratch := "user://forest-spring-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var progress := LevelProgress.new(scratch)
	for i in range(1, 4):
		var id := "world_01_level_%02d" % i
		var path := ForestAdventureCatalog.scene_for(id, progress)
		_assert(ResourceLoader.exists(path, "PackedScene"), id + ": desde el selector")
		if not ResourceLoader.exists(path, "PackedScene"):
			break
		main = (load(path) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = main.player
		route = stage.get_node("ForestSpringRoute")
		main.settings.classic_touch = true
		main.settings.legacy_touch_zones = true
		main.settings.left_handed = i == 2
		main.touch.refresh()
		await _step(8)
		var area: Vector2 = main.touch.size
		move_at = Vector2(area.x * (0.25 if i == 2 else 0.75), area.y * 0.66)
		tap_at = Vector2(area.x * (0.80 if i == 2 else 0.20), area.y * 0.66)
		hero.controls.automatic_run = true
		hero.controls.full_jump = true
		for enemy in stage.enemies:
			if i != 2 or enemy.kind != "bananeco":
				enemy.set_physics_process(false)
				enemy.collision_layer = 0
				enemy._stomp.collision_layer = 0
				enemy._contact.monitoring = false
		_assert(stage.checkpoint_positions().size() == 2 and stage.level_keys.size() == 3, id + ": dos guardados y tres llaves")
		_assert(stage.collectibles.size() + stage.fragments.size() == [74, 80, 86][i - 1], id + ": mismo presupuesto de colección")
		var labels: Dictionary = stage.get_meta("route_feature_pickups")
		var prizes: Array[ForestCollectible] = []
		for item in stage.collectibles:
			if labels.has(item.position):
				prizes.append(item)
		_assert(prizes.size() == labels.size(), id + ": recoloca los premios previstos sin sumar objetos")
		var first: ForestSpringBranch = route.branches[0]
		_assert(await _board(first), id + ": un toque desde el suelo sube, sin rebote automático")
		if i == 1:
			await _lesson(first)
			await _return_chain()
		elif i == 2:
			await _vine_fork(first)
		else:
			await _double_branch(first)
		_direction(0.0)
		progress.record_completion(id, {})
		main.queue_free()
		await _step(2)
	for suffix in ["", ".bak", ".collection", ".collection.bak"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("RAMAS DEL BOSQUE: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _lesson(first: ForestSpringBranch) -> void:
	await _step(12)
	_assert(first.carries(hero) and first.position.y > first.rest_position.y + 4.0,
		"1-1: la rama se flexiona bajo el peso, sin expulsar a Diego (%s, %s)" % [str(hero.position), str(first.position)])
	var state: Vector2 = first.position
	paused = true
	await _step(14)
	_assert(first.position == state, "1-1: pausa congela la flexión")
	paused = false
	_tap()
	await _step(2)
	_assert(hero.velocity.y < -1000.0 and hero.jumps_used == 1, "1-1: el toque sincronizado gana altura (%s)" % hero.velocity)
	for i in 70:
		await _step()
		if stage.collectibles.any(func(item: ForestCollectible): return item.get_meta("route_pickup", "") == "rama elástica" and not item.visible):
			break
	_assert(stage.collectibles.any(func(item: ForestCollectible): return item.get_meta("route_pickup", "") == "rama elástica" and not item.visible),
		"1-1: recoge hoja opcional al ganar altura con la rama")
	stage.respawn_player()
	await _step(3)
	_assert(first.position.is_equal_approx(first.rest_position) and first._release <= 0.001 and first._load_time <= 0.001,
		"1-1: reaparición libera la carga de la rama")


func _return_chain() -> void:
	var second: ForestSpringBranch = route.branches[1]
	var third: ForestSpringBranch = route.branches[2]
	var vine := stage.get_meta(&"return_canopy_vine", null) as ForestSwingingVine
	_assert(vine != null and vine in hero.swinging_vines, "1-1: la liana alta pertenece al recorrido real")
	if vine == null:
		return
	_assert(await _board(second), "1-1: inicia el tramo en la rama inferior")
	if not second.carries(hero):
		return
	await _step(9)
	_direction(1.0)
	_tap()
	for i in 114:
		if hero.position.x > third.rest_position.x - 26.0:
			_direction(0)
		await _step()
		if third.carries(hero):
			break
	_assert(third.carries(hero), "1-1: encadena las dos ramas físicas (%s)" % hero.position)
	if not third.carries(hero):
		return
	await _step(10)
	_direction(1.0)
	_tap()
	for i in 83:
		await _step()
		if hero.attached_vine == vine:
			break
		if hero.position.x > vine.position.x - 24.0:
			_direction(0.0)
	_assert(hero.attached_vine == vine, "1-1: el segundo impulso alcanza la liana alta (%s; nudo %s)" % [hero.position, vine.grip_global_position()])
	if hero.attached_vine != vine:
		return
	_direction(1.0)
	await _step(14)
	_tap()
	await _step(1)
	_assert(hero.attached_vine == null, "1-1: un toque libera el agarre tras tomar impulso")
	for i in 125:
		if hero.position.x > vine.position.x + 180.0:
			_direction(0.0)
		await _step()
		if hero.is_on_floor():
			break
	_assert(hero.is_on_floor() and absf(hero.position.y - 292.0) < 4.0,
		"1-1: suelta la liana y aterriza en la copa alta (%s)" % hero.position)


func _vine_fork(first: ForestSpringBranch) -> void:
	var vine: ForestSwingingVine = route.pocket_vine
	var monkey: BiomeEnemy
	for e in stage.enemies:
		if e.kind == "bananeco" and absf(e.position.x - first.position.x) < 850:
			monkey = e
			break
	_assert(monkey != null and monkey.design.habitat == "perch" and absf(monkey.position.y - 430.0) < 30.0 and vine in hero.swinging_vines, "1-2: liana auténtica y Bananeco en su percha")
	await _step(11)
	_direction(1)
	_tap()
	var peak := INF
	for i in 115:
		peak = minf(peak, hero.position.y)
		if hero.attached_vine == vine:
			break
		if hero.position.x > vine.position.x - 35.0:
			_direction(0)
		await _step()
	_assert(hero.attached_vine == vine, "1-2: agarre aéreo con el impulso del toque (%s, y mínima %.0f, nudo %s)" % [str(hero.position), peak, str(vine.grip_global_position())])
	if hero.attached_vine != vine:
		return
	_direction(1)
	_tap()
	var reached_crown := false
	var seen_attack := false
	var crown_prize := false
	for i in 153:
		if monkey != null:
			seen_attack = seen_attack or not monkey._attacks.is_empty()
		if hero.position.x >= first.rest_position.x + 422:
			_direction(0.0)
		await _step()
		reached_crown = reached_crown or (hero.is_on_floor() and absf(hero.position.y - 319.0) < 4.0)
		crown_prize = crown_prize or stage.collectibles.any(func(item: ForestCollectible):
			return item.get_meta("route_pickup", "") == "copa tras la liana" and not item.visible)
		if reached_crown and seen_attack and crown_prize:
			break
	_assert(reached_crown and hero.attached_vine == null, "1-2: soltar con el mismo toque lleva a la copa (%s)" % hero.position)
	_assert(crown_prize, "1-2: la copa tras la liana entrega una hoja al llegar")
	_assert(seen_attack, "1-2: el Bananeco anuncia y lanza desde el árbol durante el recorrido")


func _double_branch(first: ForestSpringBranch) -> void:
	var second: ForestSpringBranch = route.branches[1]
	await _step(11)
	_direction(1)
	_tap()
	for i in 110:
		if hero.position.x > second.rest_position.x - 40.0:
			_direction(0)
		await _step()
		if second.carries(hero):
			break
	_assert(second.carries(hero), "1-3: encadena las dos ramas sin trasladar a Diego (%s)" % hero.position)
	if not second.carries(hero):
		return
	await _step(11)
	_direction(1)
	_tap()
	var reached := false
	for i in 110:
		if hero.position.x >= second.rest_position.x + 250.0:
			_direction(0)
		await _step()
		if hero.is_on_floor() and absf(hero.position.y - 193.0) < 4.0:
			reached = true
			break
	_assert(reached, "1-3: la segunda rama eleva hasta la copa de y=193 (%s)" % hero.position)
