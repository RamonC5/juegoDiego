extends "res://tools/tests/test_forest_route.gd"
## V10 · La onda necesita contrajuego real. Las sondas de inmunidad/posición
## están separadas de las evasiones jugables; no cuentan como victorias.

const SCENE := preload("res://game/boot/coral_boss.tscn")
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const DRIVER := preload("res://tools/tests/corazan_fixture_driver.gd")
var arena: CoralBossStage
var boss: CorazanBoss
var rate := 60.0
var probe := 0
var capture_dir := ""


func ticks(seconds: float) -> int:
	return maxi(1, roundi(seconds * rate))


func _run() -> void:
	var requested := OS.get_environment("CORAZAN_RATE")
	if not requested.is_empty():
		Engine.physics_ticks_per_second = int(requested)
	rate = float(Engine.physics_ticks_per_second)
	var compact := OS.has_environment("CORAZAN_COMPACT")
	root.size = Vector2i(640, 360) if compact else Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	capture_dir = OS.get_environment("CORAZAN_WAVE_CAPTURE_DIR")
	if not capture_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(capture_dir)
	await _idle(false)
	await _idle(true)
	await _idle_high_deck()
	await _idle_swimmer()
	await _dive_counter()
	await _reef_shelter()
	await _phase2_from_right()
	await _retry_latched()
	print("CORAZÁN CONTRAOLA · %d Hz compacto=%s: %d comprobaciones, %d fallos" % [int(rate), compact, checks, failures])
	quit(0 if failures == 0 else 1)


func _spawn() -> void:
	probe += 1
	main = SCENE.instantiate()
	var profile := "user://wave-counter-%d-%d" % [OS.get_process_id(), probe]
	main.collection_progress = CollectionProgress.new(profile + ".collection")
	root.add_child(main)
	current_scene = main
	main.progress = LevelProgress.new(profile + ".progress")
	stage = main.stage
	hero = main.player
	arena = stage
	boss = arena.boss
	hero.controls.full_jump = true
	await step(6)


func _unload() -> void:
	await CLEANUP.flush(self)
	main.queue_free()
	await step(3)


func _await_failure(seconds: float) -> bool:
	for i in ticks(seconds):
		if boss._wave_failures > 0:
			return true
		if hero.dead or boss.state == CorazanBoss.State.VALVE:
			break
		await step(1)
	return false


func _idle(immune: bool) -> void:
	await _spawn()
	if immune:
		hero.invulnerability = 99
	check(await _await_failure(14.0), "Esperar sin actuar ante la cresta repite la ola (inmune=%s)" % immune)
	check(boss.state == CorazanBoss.State.BELL_WARNING and not boss.valve_latched
		and not arena.pump_art[0].active and arena.pool.flow_bands.is_empty(),
		"La bomba sigue cerrada; no se repite la pinza")
	check((hero.health == hero.maximum_health if immune else hero.health < hero.maximum_health),
		"La colisión bloquea la maniobra aunque no descuente un corazón")
	await _unload()


func _idle_high_deck() -> void:
	await _spawn()
	# Sonda de cobertura: una cornisa más alta que la franja. Sin un
	# salto voluntario o un cambio de profundidad no demuestra el reto.
	hero.respawn(Vector2(1182, 340))
	await step(6)
	check(await _await_failure(14.0) and hero.health == hero.maximum_health,
		"Esperar fuera de la franja vertical tampoco habilita el mecanismo")
	check(boss.state == CorazanBoss.State.BELL_WARNING and not arena.pump_art[0].active,
		"Repetición sin daño ni pinza permite intentar ahora un salto")
	await _unload()


func _idle_swimmer() -> void:
	await _spawn()
	# Sonda de desplazamiento involuntario: soltar el mando deja que
	# el agua desplace al nadador por flotabilidad. No es una brazada.
	hero.respawn(Vector2(393, 574))
	hero.invulnerability = 99
	for i in ticks(8.0):
		if boss.state == CorazanBoss.State.BELL_WARNING:
			break
		_steer_to(Vector2(393, 574))
		await step(1)
	hero.controls.set_virtual_swim_direction(Vector2.ZERO)
	check(boss.state == CorazanBoss.State.BELL_WARNING and not boss._surface_attack,
		"Sonda de flotabilidad empieza en el carril submarino")
	check(await _await_failure(7.0) and not boss.valve_latched and not arena.pump_art[0].active,
		"La deriva sin mando no reemplaza el cambio voluntario de profundidad")
	await _unload()


func _steer_to(at: Vector2) -> void:
	var diff := at - hero.position
	hero.controls.set_virtual_swim_direction((diff / 27.0 + Vector2(0, 0.1)).limit_length())


func _dive_counter() -> void:
	await _spawn()
	# Desde la aparición real: caminar por el hueco, entrar nadando,
	# esquivar la pinza en profundidad y preparar la altura de partida
	# para la onda. Nunca recolocamos ni damos invulnerabilidad.
	for i in ticks(4.0):
		hero.controls.set_virtual_axis(clampf((394.0 - hero.position.x) / 22.0, -1.0, 1.0))
		if hero.swim_water == arena.pool:
			break
		await step(1)
	hero.controls.set_virtual_axis(0.0)
	check(hero.swim_water == arena.pool, "Entra desde la roca por el hueco real")
	for i in ticks(8.0):
		if boss.state == CorazanBoss.State.BELL_WARNING:
			break
		var goal := Vector2(393, 544)
		if boss.state == CorazanBoss.State.CLAW_WARNING or 				(boss.state == CorazanBoss.State.CLAW and boss.elapsed < boss._charge_time()):
			goal.y = 624
		_steer_to(goal)
		await step(1)
	print("Inicio onda submarina: estado=", boss.state, " centro=", hero.position + Vector2(0,-60), " carril=", boss.lane_y, " vida=", hero.health)
	check(boss.state == CorazanBoss.State.BELL_WARNING and not boss._surface_attack,
		"Campana fija una onda de profundidad")
	await _capture("01-profundidad-aviso")
	var hp := hero.health
	var failed := boss._wave_failures
	# La cota baja es alcanzable desde la franja inicial; acelerar
	# hacia el fondo en el canal sin necesidad de esconderse tras roca.
	for i in ticks(5.0):
		if boss.state == CorazanBoss.State.VALVE or boss._wave_failures != failed or hero.dead:
			break
		_steer_to(Vector2(393, 632))
		await step(1)
	hero.controls.set_virtual_swim_direction(Vector2.ZERO)
	print("Fin onda submarina: estado=", boss.state, " pies=", hero.position, " carril=", boss.lane_y, " cruce=", boss._wave_crossed,
		" esquiva=", boss._wave_countered, " contacto=", boss._wave_contact, " vida=", hero.health)
	check(boss.state == CorazanBoss.State.VALVE and boss._wave_countered and not boss._wave_contact
		and hero.swim_water == arena.pool and hero.health == hp,
		"Buceo real fuera de la cresta, sin inmunidad: la bomba se activa")
	check(not boss.valve_latched and arena.pump_art[0].active, "Todavía requiere Acción sobre la bomba")
	await _capture("02-profundidad-rueda")
	await _unload()


func _reef_shelter() -> void:
	await _spawn()
	# Ruta física por el mismo hueco de la cornisa: pasar por encima
	# de la roca, bajar por su lado izquierdo y mantener el remanso.
	for i in ticks(4.0):
		if hero.swim_water == arena.pool:
			break
		hero.controls.set_virtual_axis(clampf((394.0 - hero.position.x) / 22.0, -1.0, 1.0))
		await step(1)
	hero.controls.set_virtual_axis(0.0)
	check(hero.swim_water == arena.pool, "Entra desde seco de camino al refugio")
	for i in ticks(8.0):
		if boss.state == CorazanBoss.State.BELL_WARNING:
			break
		_steer_to(Vector2(248, 490 if hero.position.x > 269 else 587))
		await step(1)
	check(boss.state == CorazanBoss.State.BELL_WARNING and not boss._surface_attack,
		"El remanso se alcanza por el corredor, no por una recolocación")
	var hp := hero.health
	var failed := boss._wave_failures
	var captured := false
	var crossed_center := false
	for i in ticks(5.0):
		if boss.state == CorazanBoss.State.VALVE or boss._wave_failures != failed or hero.dead:
			break
		_steer_to(Vector2(248, 587))
		if boss.state == CorazanBoss.State.WAVE and boss.wave_x < 680.0 and boss.wave_x > 600.0 and not crossed_center:
			crossed_center = true
			await _capture("03a-onda-en-canal")
		if boss.state == CorazanBoss.State.WAVE and boss.wave_x < 300.0 and boss.wave_x > 225.0 and not captured:
			captured = true
			await _capture("03-rompiente-onda")
		await step(1)
	hero.controls.set_virtual_swim_direction(Vector2.ZERO)
	print("Remanso: estado=", boss.state, " pies=", hero.position, " carril=", boss.lane_y,
		" protección=", boss.is_in_breakwater_lee(hero.position+Vector2(0,-60)), " vida=", hero.health)
	check(boss.state == CorazanBoss.State.VALVE and boss._wave_countered and not boss._wave_contact
		and hero.swim_water == arena.pool and hero.health == hp, "La roca protege realmente la onda sin inmunidad artificial")
	await _unload()


func _phase2_from_right() -> void:
	await _spawn()
	# Sonda de dirección, no avance de campaña. La fase 2 también
	# puede empezar por la izquierda: el frente nace a la derecha.
	boss.phase = 2
	hero.invulnerability = 99
	check(await DRIVER.evade_wave_on_deck(self, arena, hero) and boss._wave_from_right
		and boss._wave_countered and not boss._wave_contact, "Fase 2 desde izquierda: frente contrario, salto real")
	await _unload()


func _capture(label: String) -> void:
	if capture_dir.is_empty():
		return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if frame == null or frame.save_png(capture_dir.path_join(label + ".png")) != OK:
		failures += 1
		push_error("No se pudo capturar " + label)


func _retry_latched() -> void:
	await _spawn()
	if not check(await DRIVER.open_from_fixture(self, arena, hero), "La rueda gira mediante Acción y aterrizaje real"):
		await _unload()
		return
	var before := boss.elapsed
	paused = true
	await step(ticks(0.3))
	check(boss.elapsed == before and boss.valve_latched, "Pausa conserva abertura")
	paused = false
	# La sonda de tiro a propósito no arroja y deja pasar la cresta
	# invulnerable; no puede sustituir la maniobra, ni pierde la bomba.
	check(await _await_failure(17.0) and boss.valve_latched and arena.pump_art[0].latched
		and boss.state == CorazanBoss.State.BELL_WARNING, "Fallar el turno y la nueva ola conserva la rueda")
	var failed := boss._wave_failures
	var tapped := false
	for i in ticks(10.0):
		if boss.state == CorazanBoss.State.OPEN or hero.dead:
			break
		if boss.state == CorazanBoss.State.WAVE and hero.is_on_floor() and not tapped:
			var until := (absf(boss.wave_x - hero.position.x) - 48.0) / boss.wave_speed()
			if until >= -0.02 and until <= 0.23:
				hero.controls.request_tap_jump()
				tapped = true
		await step(1)
	check(tapped and boss.state == CorazanBoss.State.OPEN and boss.valve_latched
		and failed > 0 and boss._wave_failures == 0, "Saltar la ola de reintento reabre sin repetir la bomba")
	await _unload()
