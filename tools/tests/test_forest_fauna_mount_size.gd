extends "res://tools/tests/test_forest_ride_mount.gd"
## Compatibilidad del ejemplar grande de 1-2 con Ramón y los dos mandos.
## La preparación coloca jugador/montura antes de la plaza real del rival;
## cuerpo, boca, lengua, sensor y entrada por toque son los del juego.

func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	for mirrored in [false, true]:
		await _mounted_example(mirrored)
	await CLEANUP.flush(self)
	for suffix in ["", ".bak", ".tmp", ".c", ".c.bak", ".c.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	print("RAMÓN Y FAUNA GRANDE: %d comprobaciones; %d fallos." % [checks,failures])
	quit(int(failures > 0))


func _mounted_example(mirrored: bool) -> void:
	var id := "world_01_level_02"
	main = (load(ForestAdventureCatalog.scene_for(id, LevelProgress.new(scratch))) as PackedScene).instantiate()
	main.collection_progress = CollectionProgress.new(scratch + ".c")
	root.add_child(main)
	current_scene = main
	await _step(6)
	hero = main.player
	stage = main.stage
	mount = stage.forest_ride_mount
	pad = main.touch
	main.settings.show_touch = true
	main.settings.classic_touch = true
	main.settings.left_handed = mirrored
	main._apply_settings()
	pad.refresh()
	var target: BiomeEnemy
	for e in stage.enemies:
		e.set_physics_process(false)
		if e is BiomeEnemy and e.kind == "avellanin" and e._home.x == 21100.0:
			target = e
		else:
			e.collision_layer = 0
			e._contact.monitoring = false
			e._stomp.collision_layer = 0
	var label := "1-2 " + ("espejo" if mirrored else "normal")
	if not _check(is_instance_valid(target) and target._height == 76.0, label + ": el ejemplar grande real"):
		current_scene = null
		main.queue_free()
		await _step(3)
		return
	var index := target.spawn_index
	hero.respawn(Vector2(20930,600))
	mount.global_position = hero.global_position + Vector2(24,0)
	await _step(5)
	var feeder: Node2D = mount.get_node_or_null("AlimentacionMontura")
	var capsule := hero.body_collision.shape
	await _tap(&"action")
	_check(mount.rider == hero, label + ": monta mediante la pulsación normal")
	_check(mount.mouth_global_position().distance_to(target.mount_target_point()) > 120.0,
		label + ": la boca no empieza superpuesta al blanco")
	await _tap(&"action")
	await _step(45)
	_check(feeder.eaten_count == 1 and stage.defeated_enemies == 1 and hero.health == 3
		and mount.rider == hero and (not is_instance_valid(target) or not target.active),
		label + ": lengua sobre el cuerpo mayor, derrota una única vez")
	_check(feeder.belly_scale > 1.04 and hero.body_collision.shape == capsule,
		label + ": crecimiento visual sin cambiar la física del protagonista")
	await _tap(&"action")
	await _step(45)
	_check(feeder.eaten_count == 1 and stage.defeated_enemies == 1,
		label + ": no repite el cómputo al recoger la lengua")
	stage.respawn_player()
	await _step(6)
	var restored: BiomeEnemy = stage.enemies[index]
	_check(feeder.eaten_count == 0 and restored.active and restored._height == 76.0
		and restored.kind == "avellanin" and restored.spawn_index == index,
		label + ": reintento repone exactamente esta plaza")
	await CLEANUP.flush(self)
	current_scene = null
	main.queue_free()
	await _step(4)
