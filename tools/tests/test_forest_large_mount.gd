extends "res://tools/tests/test_forest_ride_mount.gd"
## Ramón puede tragar una variante de fauna ampliada, por ambos lados y con
## Acción real. Se prepara el punto de encuentro sin recorrer 21 km de mapa.
## No se desactiva la física/aviso del Avellanín bajo prueba.

var baseline := false

func _step(count: int) -> void:
	for i in count:
		await physics_frame

func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	baseline = OS.get_cmdline_user_args().has("--base")
	for mirrored in [false,true]:
		await _case(mirrored)
	await CLEANUP.flush(self)
	print("RAMÓN Y FAUNA GRANDE: %d comprobaciones, %d fallos." % [checks,failures])
	quit(int(failures != 0))

func _case(mirrored: bool) -> void:
	var prefix: String = "espejo" if mirrored else "normal"
	var progress := LevelProgress.new(scratch + ".progress")
	var path := ForestAdventureCatalog.scene_for("world_01_level_02",progress)
	main = (load(path) as PackedScene).instantiate()
	main.collection_progress = CollectionProgress.new(scratch + ".collection")
	root.add_child(main)
	current_scene = main
	stage = main.stage
	hero = main.player
	pad = main.touch
	mount = stage.forest_ride_mount
	main.settings.show_touch = true
	main.settings.classic_touch = true
	main.settings.left_handed = mirrored
	main._apply_settings()
	pad.refresh()
	var selected: BiomeEnemy
	for e in stage.enemies:
		if e.kind == "avellanin" and absf(e._home.x - 21100.0) < 3.0:
			selected = e as BiomeEnemy
			continue
		# Otros enemigos fuera de este encuentro no deben interceptarlo.
		e.active = false
		e.collision_layer = 0
		e._contact.monitoring = false
		e.set_physics_process(false)
	var ready := _check(is_instance_valid(selected) and is_instance_valid(mount), prefix + ": existe la plaza concreta y Ramón")
	if ready:
		var original_body := hero.body_collision.shape
		var idx := selected.spawn_index
		var original_height := selected._height
		_check(original_height == (54.0 if baseline else 76.0), prefix + ": rango previsto en el cuerpo real")
		hero.global_position = mount.global_position - Vector2(26.0,0.0)
		hero.velocity = Vector2.ZERO
		await _step(6)
		await _classic_action_once(mirrored,7)
		var is_riding := _check(mount.rider == hero, prefix + ": Acción monta de verdad")
		if is_riding:
			# Tocar el primer farol antes del encuentro, sin alterar su estado
			# ni recargar la vida. El campo no se asigna a mano.
			hero.global_position = stage.checkpoint_positions()[0]
			hero.velocity = Vector2.ZERO
			await _step(12)
			_check(stage.active_checkpoint_index == 0 and mount.rider == hero, prefix + ": farol real y montura conservada")
			var prev_count := stage.defeated_enemies
			var prev_keys := stage.collected_keys.duplicate()
			var prev_health := hero.health
			var side := -1.0 if mirrored else 1.0
			hero.global_position = selected._home - Vector2(164.0*side,0.0)
			hero.velocity = Vector2.ZERO
			hero.facing = side
			hero.controls.clear_virtual()
			for i in 145:
				await physics_frame
				if selected.entrance_ready and selected.action == BiomeEnemy.Action.TELL:
					break
			var threatened := _check(selected.entrance_ready and selected.action == BiomeEnemy.Action.TELL
				and hero.health == prev_health and not hero.dead and mount.rider == hero, prefix + ": espera aviso real sin daño")
			if threatened:
				var feeder: Node2D = mount.get_node("AlimentacionMontura")
				var belly_before: int = feeder.eaten_count
				# Avellanín puede patrullar hacia la otra orilla antes de anunciar:
				# acercarse con el control normal, sin aumentar la lengua ni recolocar la presa.
				for tick in 32:
					if absf(selected.position.x - hero.position.x) <= 144.0:
						break
					hero.controls.set_virtual_axis(side)
					await physics_frame
				hero.controls.clear_virtual()
				_check(absf(selected.position.x - hero.position.x) <= 156.0 and hero.health == prev_health,
					prefix + ": entra en alcance de lengua mediante desplazamiento físico")
				print("AIM ",prefix," hero=",hero.position," enemy=",selected.position," mouth=",mount.mouth_global_position()," target=",selected.mount_target_point()," facing=",mount.facing," left=",selected.remaining)
				await _classic_action_once(mirrored,42)
				_check((not is_instance_valid(selected) or not selected.active) and
					feeder.eaten_count == belly_before + 1 and stage.defeated_enemies == prev_count + 1,
					prefix + ": lengua captura la variante una sola vez; barriga y derrota cuentan una presa (%d/%d hp=%d rider=%s)" % [feeder.eaten_count,stage.defeated_enemies,hero.health,mount.rider == hero])
				await _step(18)
				_check(feeder.eaten_count == belly_before + 1 and hero.body_collision.shape == original_body
					and hero.health == prev_health and mount.rider == hero and prev_keys == stage.collected_keys,
					prefix + ": conserva tamaño físico de Diego, vida, llaves y montura")
				stage.respawn_player()
				await _step(6)
				var reappeared: ForestEnemy = stage.enemies[idx]
				_check(is_instance_valid(reappeared) and reappeared.active and reappeared._height == original_height
					and feeder.eaten_count == 0 and stage.active_checkpoint_index == 0,
					prefix + ": reaparición restaura variante y reinicia barriga temporal")
	main.process_mode = Node.PROCESS_MODE_DISABLED
	await CLEANUP.flush(self)
	current_scene = null
	main.queue_free()
	await process_frame
	await _step(2)

func _classic_action_once(mirrored: bool, frames: int) -> void:
	var action := Vector2(335 if mirrored else 935,420)
	_touch(1,action,true)
	_touch(1,action,false)
	await _step(frames)
