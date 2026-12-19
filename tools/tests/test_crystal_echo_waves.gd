extends "res://tools/tests/test_world_05_routes.gd"
## Recorre la onda física de todos los fosos de las aventuras reales 5-1…5-3.

const ECHO := preload("res://game/features/levels/biomes/crystal_bridge.gd")


func _run() -> void:
	save_path = "user://crystal-echo-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	for number in range(1, 4):
		main = load("res://game/boot/campaign/world_05/level_%02d.tscn" % number).instantiate()
		main.collection_progress = CollectionProgress.new(save_path)
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = main.player
		hero.invulnerability = 100000.0
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await step(6)
		check(stage.bridges.size() == [1, 2, 4][number - 1], "5-%d instala las ondas en cada foso de placas" % number)
		for bridge in stage.bridges:
			var echo := bridge as ECHO
			if check(echo != null and not echo.decks.is_empty(), "5-%d los apoyos visibles tienen colisión individual" % number):
				await _check_wave(echo, number)
		await preload("res://tools/tests/audio_cleanup.gd").flush(self)
		main.queue_free()
		paused = false
		await step(6)
	for extension in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(save_path + extension)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("ONDAS DE CRISTAL: %d comprobaciones, %d fallos." % [checks, failures])
	quit(0 if failures == 0 else 1)


func _check_wave(echo: ECHO, number: int) -> void:
	var label := "5-%d %s" % [number, echo.definition.mechanism_id]
	var left := echo.position.x
	var right := echo.definition.bridge_rect.end.x
	hero.respawn(Vector2(left - 85.0, 600.0))
	await step(12)
	check(echo.state == RootBridge.State.CLOSED and echo.wave_age < 0 and not _has_support(echo),
		label + ": la orilla sola no desbloquea el puente")
	hero.respawn(Vector2(echo.definition.pine_position.x - 75.0, 600.0))
	await step(6)
	check(await play_station(echo.definition), label + ": el orden grabado activa el mecanismo real")
	await step(40)
	check(echo.state == RootBridge.State.OPEN and not _has_support(echo),
		label + ": resolver las losas no crea un puente permanente")
	check(await move_along(left - 74.0) and echo.wave_direction == 1 and not echo.decks[0].disabled and echo.decks[-1].disabled,
		label + ": la onda sale primero de la orilla que se pisa")
	paused = true
	var before := echo.wave_age
	await step(32)
	check(is_equal_approx(before, echo.wave_age), label + ": la pausa congela la ventana")
	paused = false
	check(await move_along(right + 176.0) and absf(hero.position.y - 600.0) < 3.0,
		label + ": cruza toda la cresta sin caer ni saltarse las losas")
	await step(280)
	check(echo.wave_age < 0.0 and not _has_support(echo), label + ": toda la pasarela expira y vuelve a ser un foso")
	check(await move_along(right + 72.0) and echo.wave_direction == -1 and not echo.decks[-1].disabled and echo.decks[0].disabled,
		label + ": vuelve a salir en sentido inverso sin repetir la partitura")
	check(await move_along(left - 160.0) and absf(hero.position.y - 600.0) < 3.0,
		label + ": permite volver a una llave pendiente")
	echo.restore_open()
	await step(4)
	check(echo.state == RootBridge.State.OPEN and echo.wave_age < 0.0 and not _has_support(echo),
		label + ": el guardado solo restaura el desbloqueo, no una ola antigua")
	echo.reset_closed()
	await step(4)
	check(echo.state == RootBridge.State.CLOSED and not _has_support(echo), label + ": el rearme deja el foso cerrado")


func _has_support(echo: ECHO) -> bool:
	for collider in echo.decks:
		if not collider.disabled:
			return true
	return false
