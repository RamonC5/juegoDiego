extends SceneTree
const GATE_DRIVER := preload("res://tools/tests/exit_gate_driver.gd")
## Selector y escenas reales. Los fixtures aíslan el perfil y prueban
## arranque, controles de salto, reloj físico, guardado y reintentos.
const REPLAY := preload("res://game/features/replay/replay_challenge.gd")
const PROFILE := preload("res://game/features/replay/replay_progress.gd")
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const FIRST := "world_01_level_01"
const DEFAULT_PROGRESS := "user://progress.json"
var totals := 0
var failures := 0
var backup := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(640, 360)
	root.content_scale_size = Vector2i(1280, 720)
	for path: String in [DEFAULT_PROGRESS, PROFILE.PATH]:
		if FileAccess.file_exists(path):
			backup[path] = FileAccess.get_file_as_bytes(path)
			DirAccess.remove_absolute(path)
	var profile := LevelProgress.new()
	var preflight := PROFILE.new()
	_check(not PROFILE.is_adventure("world_07_boss") and not PROFILE.is_adventure("world_00_level_01")
		and PROFILE.is_adventure("world_08_level_03"), "Solo aventuras reales")
	_check(preflight.record("world_07_boss", true, 21) == ERR_INVALID_PARAMETER
		and preflight.record(FIRST, true, PROFILE.RECORD_LIMIT + 1) == ERR_INVALID_PARAMETER,
		"El perfil de retos rechaza IDs/tiempos inválidos")
	var menu := (load("res://game/boot/forest_adventures.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	current_scene = menu
	_check(menu.find_child("Contrarreloj1", true, false) == null, "Fase no superada: el selector no ofrece reloj")
	menu._request_trial(FIRST)
	await _ticks(2)
	_check(current_scene == menu and not root.has_meta(REPLAY.TRIAL_META), "Acceso directo tampoco salta el bloqueo")
	await _close(menu)

	# Catalogar las 24 escenas y su fuente de medallas sin simuladores de pantalla.
	for world in range(1, 9):
		var id := "world_%02d" % world
		for entry: Dictionary in ForestAdventureCatalog.levels_for(id).slice(0, 3):
			var scene := (load(entry.scene) as PackedScene).instantiate()
			root.add_child(scene)
			current_scene = scene
			await _ticks(2)
			var challenge: REPLAY = scene.stage.get_node_or_null("Dominio")
			_check(is_instance_valid(challenge) and not challenge.trial and not challenge._description.text.is_empty()
				and (world == 2 or challenge._sources.size() >= 1), "%s: desafío físico registrado" % entry.id)
			if entry.id == FIRST:
				await _real_forest_jump(scene, challenge)
			await _close(scene)

	_check(profile.record_completion(FIRST, {"seconds": 219.0}) == OK, "Victoria normal de referencia")
	menu = (load("res://game/boot/forest_adventures.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	current_scene = menu
	await _ticks(2)
	var time_button := menu.find_child("Contrarreloj1", true, false) as Button
	_check(time_button != null and not time_button.disabled
		and menu.find_child("Contrarreloj2", true, false) == null, "Solo fase ya superada recibe botón de reloj")
	if time_button == null:
		await _close(menu)
		await _finish()
		return
	time_button.pressed.emit()
	await _ticks(5)
	var route := current_scene
	var trial: REPLAY = route.stage.get_node_or_null("Dominio")
	_check(trial.trial and trial.elapsed > 0.0 and route._hud_title.text.begins_with("Reloj"),
		"Selector abre la escena real en modo contrarreloj")
	var watch := trial.elapsed
	paused = true
	await _ticks(16)
	_check(is_equal_approx(trial.elapsed, watch), "La pausa congela la marca")
	trial.mark_segment(&"pausa")
	_check(trial.marks.is_empty(), "Pausa no concede dominio")
	paused = false
	route.stage._on_checkpoint(route.player, 0)
	await _ticks(12)
	_check(trial.elapsed > watch and not trial.invalid_trial, "El farol no reinicia ni cancela un reloj válido")
	route.player.health = 1
	route.player.invulnerability = 0.0
	route.player.take_damage(route.player.position + Vector2.UP)
	_check(trial.invalid_trial, "Muerte invalida la marca inmediatamente")
	trial._armed[&"incompleto"] = true
	route.stage.respawn_player()
	_check(trial.invalid_trial and trial._armed.is_empty(), "Volver al farol no recupera marca ni tramos sin completar")

	var progress_before := FileAccess.get_file_as_string(DEFAULT_PROGRESS)
	_check(await GATE_DRIVER.collect_fixture_keys(self,route.stage,route.player) and await GATE_DRIVER.fixture_at_approach(self,route.stage,route.player) and await GATE_DRIVER.finish(self,route.stage,route.player), "Final real: inserción individual y cruce del portón")
	_check(PROFILE.new().best_cs(FIRST) == 0 and FileAccess.get_file_as_string(DEFAULT_PROGRESS) == progress_before,
		"Llegar tras morir no modifica el récord ni el perfil normal")
	_check("Sin marca" in route._completion_text(), "El resultado explica por qué no hay récord")
	route._restart()
	await _ticks(6)
	route = current_scene
	trial = route.stage.get_node_or_null("Dominio")
	_check(trial.trial and not trial.invalid_trial and trial.marks.is_empty(), "Volver a empezar reinicia el reto seleccionado")
	# Fixture de los hooks que llaman las maniobras nuevas: mismo ID y
	# postura repetida no acumulan marcas; otro tramo sí.
	trial.mark_segment(&"primero")
	trial.mark_segment(&"primero")
	trial.mark_segment(&"mismo_sitio")
	_check(trial.marks.size() == 1, "Reentrada o dos avisos del mismo lugar no dan dos medallas")
	route.player.position.x += 400.0
	trial.mark_segment(&"segundo")
	_check(await GATE_DRIVER.collect_fixture_keys(self,route.stage,route.player) and await GATE_DRIVER.fixture_at_approach(self,route.stage,route.player) and await GATE_DRIVER.finish(self,route.stage,route.player), "Final real: inserción individual y cruce del portón")
	var persisted := PROFILE.new()
	var best: int = persisted.best_cs(FIRST)
	_check(best > 0 and persisted.medal(FIRST) and "Medalla ganada" in route._completion_text(), "Medalla y tiempo limpio persisten al terminar")
	_check(FileAccess.get_file_as_string(DEFAULT_PROGRESS) == progress_before, "El contrarreloj no sobrescribe viajes normales")
	persisted.record(FIRST, false, best + 35)
	_check(PROFILE.new().best_cs(FIRST) == best and PROFILE.new().medal(FIRST), "Otro intento más lento no borra el récord ni la medalla")
	await _close(route)

	menu = (load("res://game/boot/forest_adventures.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	current_scene = menu
	await _ticks(2)
	time_button = menu.find_child("Contrarreloj1", true, false)
	_check(PROFILE.format_time(best) in time_button.accessibility_description
		and "Medalla de dominio" in menu.level_buttons[0].accessibility_description,
		"El mapa de aventuras muestra la marca y la medalla al regresar")
	await _close(menu)
	await _finish()


func _real_forest_jump(route: Node, challenge: REPLAY) -> void:
	if challenge._sources.is_empty():
		_check(false, "Sin ramas elásticas para comprobar el salto")
		return
	var branch: Node2D = challenge._sources[0]
	var hero: DiegoPlayer = route.player
	for enemy in route.stage.enemies:
		enemy.collision_layer = 0
		enemy._stomp.collision_layer = 0
		enemy._contact.monitoring = false
	hero.respawn(branch.rest_position + Vector2(0, -22))
	for frame in 22:
		await _ticks(1)
		if branch._load_time >= branch.BEST_START:
			break
	var jump: Vector2 = route.touch.control_rect(&"jump").get_center()
	var event := InputEventScreenTouch.new()
	event.index = 4
	event.position = jump
	event.pressed = true
	root.push_input(event, true)
	await _ticks(3)
	event = InputEventScreenTouch.new()
	event.index = 4
	event.position = jump
	event.pressed = false
	root.push_input(event, true)
	_check(challenge.marks.has(branch.name), "Rebote real cronometrado con gesto clásico gana un sello")


func _finish() -> void:
	for path: String in [DEFAULT_PROGRESS, PROFILE.PATH]:
		for suffix: String in ["", ".tmp"]:
			DirAccess.remove_absolute(path + suffix)
		if backup.has(path):
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_buffer(backup[path])
			file.close()
	await CLEANUP.flush(self)
	print("REJUEGO DE CAMPAÑA: %d comprobaciones, %d fallos" % [totals, failures])
	quit(0 if failures == 0 else 1)


func _close(node: Node) -> void:
	paused = false
	current_scene = null
	node.queue_free()
	await _ticks(4)


func _ticks(count: int) -> void:
	for frame in count:
		await physics_frame
		await process_frame


func _check(value: bool, label: String) -> void:
	totals += 1
	if not value:
		failures += 1
		print("FALLO " + label)
