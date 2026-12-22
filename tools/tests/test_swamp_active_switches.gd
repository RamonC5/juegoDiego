extends SceneTree
## Salir y volver por el mapa real durante una maniobra (no solo al inicio).
## Evita que una marea, un reloj, un cuerpo animable o una señal sobrevivan
## al cierre de la fase. Focaliza el inicio del ensayo en su orilla; las
## maniobras posteriores se hacen por el input público, no por cambiar flags.

const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var base_map_count := -1
var phase_node_counts := {}
var peak_orphans := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> bool:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])
	return ok


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _open_phase(number: int) -> Node2D:
	var menu = current_scene
	if not _check(is_instance_valid(menu) and menu.get("page") == &"map" and is_instance_valid(menu.get("world_map")), "mapa real antes de 6-%d" % number):
		return null
	var button: Button = menu.world_map.world_buttons[5]
	if not _check(not button.disabled and button.visible, "Pantano disponible en mapa normal"):
		return null
	button.pressed.emit()
	for step in 90:
		await process_frame
		if current_scene is ForestAdventureMenu:
			break
	if not _check(current_scene is ForestAdventureMenu and current_scene.world_id == "world_06", "selector real de Pantano"):
		return null
	var selector := current_scene as ForestAdventureMenu
	var phase := selector.level_buttons[number - 1]
	if not _check(not phase.disabled, "tarjeta disponible 6-%d" % number):
		return null
	phase.pressed.emit()
	for i in 120:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.get("stage") is ForestStage:
			break
	if not _check(is_instance_valid(current_scene) and current_scene.get("stage") is ForestStage, "carga aventura desde tarjeta"):
		return null
	await _ticks(8)
	return current_scene as Node2D


func _active_raft(game: Node2D, crossing: RootSwamp, label: String, gate: bool) -> bool:
	var stage: ForestStage = game.stage
	var hero: DiegoPlayer = game.player
	stage.respawn_position = crossing.near_bank + Vector2(-32,-15)
	stage.respawn_player()
	hero.controls.full_jump = true
	hero.invulnerability = 10.0
	await _ticks(8)
	var raft := crossing.raft
	hero.controls.request_tap_jump()
	for i in 125:
		var error := raft.position.x - hero.position.x - hero.velocity.x * 0.1
		hero.controls.set_virtual_axis(clampf(error / 51.0, -0.78, 0.78) if absf(error)>5 else 0.0)
		await _ticks(1)
		if raft.carries(hero):
			break
	hero.controls.clear_virtual()
	if not _check(raft.carries(hero),label + ": aborda la balsa física"):
		return false
	if gate:
		# Carga central y agachado; el propio contacto genera la orden.
		for i in 35:
			var error := raft.position.x - hero.position.x - hero.velocity.x * 0.1
			hero.controls.set_virtual_axis(clampf(error / 51.0,-0.65,0.65) if absf(error)>4 else 0.0)
			await _ticks(1)
		hero.controls.clear_virtual()
		hero.controls.set_virtual_action(&"crouch",true)
		for i in 100:
			await _ticks(1)
			if crossing.diverted:
				break
		_check(crossing.diverted and raft.carries(hero),label + ": contrapeso cargado por el pasajero")
		hero.controls.clear_virtual()
	for i in 160:
		var error := raft.position.x + raft.definition.width * 0.27 - hero.position.x - hero.velocity.x * 0.1
		hero.controls.set_virtual_axis(clampf(error/51.0,-0.78,0.78) if absf(error)>5 else 0.0)
		await _ticks(1)
		if crossing.travel > 0.26 and crossing.speed > 50.0:
			break
	hero.controls.clear_virtual()
	return _check(crossing.travel > 0.14 and crossing.speed > 30.0 and raft.carries(hero) and not hero.dead,
		label + ": transporte activo antes de salir")


func _active_tide(game: Node2D, tide: Node2D, label: String) -> bool:
	var stage: ForestStage = game.stage
	var hero: DiegoPlayer = game.player
	stage.respawn_position = tide.position + Vector2(-86.0,0.0)
	stage.respawn_player()
	hero.invulnerability = 10.0
	await _ticks(7)
	hero.controls.set_virtual_action(&"crouch",true)
	await _ticks(9)
	hero.controls.clear_virtual()
	return _check(tide.low_tide and tide.water_level > tide.WATER_HIGH and tide.water_level < tide.WATER_LOW,
		label + ": marea físicamente en transición al salir")


func _exercise(number: int, index: int) -> bool:
	var label := "vuelta %d, 6-%d" % [index,number]
	var game := await _open_phase(number)
	if game == null: return false
	var stage: ForestStage = game.stage
	var hero: DiegoPlayer = game.player
	var expected := "world_06_level_%02d" % number
	_check(stage.DEFINITION.level_id == expected and stage.collected_keys.is_empty() and not stage.exit_door.is_open,
		label + ": intento nuevo no regala vidas ni llaves de otro")
	var count := get_node_count()
	if phase_node_counts.has(number):
		_check(phase_node_counts[number] == count,label + ": mismo número de nodos vivos")
	else:
		phase_node_counts[number] = count
	var mechanism: Node2D = stage.get_meta(&"swamp_key_dock" if number==1 else (&"swamp_tide_route" if number==2 else &"swamp_course_gate"), null)
	if not _check(is_instance_valid(mechanism),label + ": estación jugable real"):
		return false
	var old_mechanism: WeakRef = weakref(mechanism)
	var old_stage: WeakRef = weakref(stage)
	var old_game: WeakRef = weakref(game)
	var old_raft: WeakRef = weakref(mechanism.get("raft"))
	# Aislar el transporte de la interrupción enemiga sin apagar las escenas
	# ni sus mecanismos. La fauna tiene su propia prueba con daño real.
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	if number==2:
		await _active_tide(game,mechanism,label)
	else:
		await _active_raft(game,mechanism as RootSwamp,label,number==3)
	game._toggle_pause()
	await _ticks(6)
	var phase_before: float = float(mechanism.get("water_level" if number==2 else "travel"))
	await _ticks(12)
	_check(paused and is_equal_approx(phase_before,float(mechanism.get("water_level" if number==2 else "travel"))),
		label + ": la pausa conserva reloj y cuerpo durante navegación")
	var map_button: Button
	for node in game.find_children("*","Button",true,false):
		if node.text=="Mapa de mundos" and node.is_visible_in_tree():
			map_button=node
			break
	if not _check(is_instance_valid(map_button),label + ": botón Mapa en pausa"):
		return false
	# Drenado de audio antes del cambio repetitivo en Windows nativo; no
	# modifica el estado de navegación ni oculta un fallo del proceso.
	await CLEANUP.flush(self)
	map_button.pressed.emit()
	await _ticks(9)
	peak_orphans = maxi(peak_orphans,int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
	_check(old_game.get_ref()==null and old_stage.get_ref()==null and old_mechanism.get_ref()==null and old_raft.get_ref()==null,
		label + ": instancia, señal y cuerpo viejo liberados al abrir mapa")
	_check(not paused and is_instance_valid(current_scene) and current_scene.get("page")==&"map",label + ": regreso al mapa normal")
	var now := get_node_count()
	_check(now == base_map_count,label + ": mapa conserva %d nodos, no %d" % [base_map_count,now])
	return true


func _run() -> void:
	root.size = Vector2i(1050,590)
	root.content_scale_size = root.size
	var entrance = load("res://game/boot/entrance.tscn").instantiate()
	entrance.initial_page = &"map"
	root.add_child(entrance)
	current_scene=entrance
	await _ticks(12)
	base_map_count=get_node_count()
	var order := [1,2,3,3,2,1,1,2,3]
	for index in order.size():
		if not await _exercise(order[index],index+1):
			break
	_check(peak_orphans==0,"ningún nodo huérfano al abandonar fase activa (%d)"%peak_orphans)
	await CLEANUP.flush(self)
	print("PANTANO CAMBIOS ACTIVOS: %d comprobaciones, %d fallos"%[checks,failures])
	quit(int(failures>0))
