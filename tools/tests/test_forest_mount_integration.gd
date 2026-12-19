extends "res://tools/tests/test_forest_ride_mount.gd"
## Entrada real y montaje por toque; no instala ni reemplaza funciones del juego.
func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var progress := LevelProgress.new(scratch)
	progress.record_completion("world_01_level_01", {})
	var menu: ForestAdventureMenu = (load("res://game/boot/forest_adventures.tscn") as PackedScene).instantiate()
	menu.progress = progress
	root.add_child(menu)
	current_scene = menu
	await _step(3)
	_menu_touch(menu.level_buttons[1], true)
	await _step(1)
	_menu_touch(menu.level_buttons[1], false)
	await _step(11)
	if not current_scene is Node2D or current_scene.scene_file_path != "res://game/boot/forest_level_02.tscn":
		_check(false, "La pulsación táctil abre la aventura real")
		quit(1)
		return
	_check(true, "La pulsación táctil abre la aventura real")
	main = current_scene
	stage = main.stage
	hero = main.player
	pad = main.touch
	mount = stage.forest_ride_mount
	var feeder: Node2D = mount.get_node_or_null("AlimentacionMontura")
	var art: Node2D = mount.visual.get_node_or_null("ExploradorDelBosque")
	var voice: Node2D = mount.get_node_or_null("VozDeDiegoMontado")
	_check(is_instance_valid(feeder) and is_instance_valid(art) and is_instance_valid(voice),
		"La escena real instala alimentación, arte y voces")
	if not is_instance_valid(feeder) or not is_instance_valid(art) or not is_instance_valid(voice):
		quit(1)
		return
	main.settings.show_touch = true
	main.settings.classic_touch = false
	main.settings.left_handed = false
	main._apply_settings()
	pad.refresh()
	_button(0, &"right", true)
	await _step(27)
	_button(0, &"right", false)
	await _step(10)
	await _tap(&"action")
	_check(mount.rider == hero, "El botón Acción monta sin atajo de la prueba")
	_check(not hero.sprite.visible and art._seated.visible, "Diego adopta una postura sentada en lugar de quedar de pie")
	var voice_lines: Array[String] = []
	mount.voice_cue.connect(func(_cue: StringName): voice_lines.append(voice._caption.text))

	var target := stage.enemies[0]
	# Llevar una patrulla registrada al alcance del primer claro, sin alterar
	# la cápsula de Diego, la fauna guardada ni el código de los mandos.
	target.set_physics_process(false)
	var mouth := mount.mouth_global_position()
	target.global_position += mouth + Vector2(125.0, 75.0) - target.mount_target_point()
	var x_before := hero.position.x
	_button(1, &"action", true)
	await _step(2)
	_check(feeder._elapsed >= 0.0 and target.active, "El toque real extiende primero la cinta")
	main._open_menu("Pausa y controles", false)
	var elapsed: float = feeder._elapsed
	await _step(15)
	_check(is_equal_approx(feeder._elapsed, elapsed) and target.active, "La pausa detiene un ataque en curso")
	main._resume()
	await _step(32)
	_button(1, &"action", false)
	await _step(4)
	_check(feeder.eaten_count == 1 and stage.defeated_enemies == 1 and not is_instance_valid(target), "El mismo toque produce deglución y derrota una sola vez")
	_check(is_equal_approx(hero.position.x, x_before) and hero.health == 3 and mount.rider == hero, "Sin salto, daño ni desmontaje adicional")
	_check(feeder.belly_scale > 1.04 and feeder.belly_tier == 0, "La barriga empieza a crecer desde el primer malvado")
	_check(voice._voice.stream == null and voice_lines.is_empty(), "Comer estando quieto no activa las voces de marcha")
	_button(2, &"down", true)
	await _tap(&"action")
	_button(2, &"down", false)
	await _step(3)
	_check(mount.rider == null and feeder.eaten_count == 1, "Abajo + Acción desmonta sin perder la barriga")
	_check(hero.sprite.visible and not art._seated.visible and not voice._voice.playing,
		"Al bajar se recupera la postura de Diego y su voz se limpia")
	stage.respawn_player()
	await _step(3)
	_check(feeder.eaten_count == 0 and feeder.belly_tier == 0 and stage.enemies[0].active, "Reaparece el enemigo y reinicia el estado temporal")
	await CLEANUP.flush(self)
	main.queue_free()
	await _step(4)
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	print("MONTA Y ALIMENTA POR TOQUE: %d comprobaciones, %d fallos" % [checks, failures])
	quit(int(failures > 0))


func _menu_touch(button: Button, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.position = button.get_global_rect().get_center()
	ev.pressed = down
	Input.parse_input_event(ev)
