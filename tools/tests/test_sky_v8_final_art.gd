extends "res://tools/tests/test_sky_nimbon_v8.gd"
## Real W7 stages, each rank, actual pursuit, physical drop and rebound.
## Authoring fixture: existing throwable placed on the actual bank, not a
## new campaign spawn. All hits go through Diego's input, marker and sweep.
var capture_dir := OS.get_environment("SUPER_DIEGO_NIMBON_CAPTURE")

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="): ticks = int(arg.trim_prefix("--ticks="))
		if arg == "--compact": compact = true
		if arg == "--mirror": mirrored = true
	Engine.physics_ticks_per_second = ticks
	root.size = Vector2i(640, 360) if compact else Vector2i(1280, 720)
	root.content_scale_size = root.size
	for phase in [1, 2, 3]:
		var room := await _new_scene(phase)
		var foe: BiomeEnemy = room.stage.enemies.filter(func(e): return e.is_nimbon())[0]
		var hero: DiegoPlayer = room.player
		await _start_at_bank(room, foe, -1.0)
		hero.controls.automatic_run = false
		var saved := {}
		var distinct := {}
		var capsule: Shape2D = (foe.get_child(0) as CollisionShape2D).shape
		for i in ticks * 9:
			await _step(1)
			var pose: int = foe.get("_nimbon_art_pose")
			var mesh: MeshInstance2D = foe._visual.get("_mesh")
			var path := mesh.texture.resource_path
			if not saved.has(pose) and foe.entrance_ready and foe._nimbon_body_visible():
				saved[pose] = true
				distinct[path] = true
				_check(path.ends_with("nimbon_pose_%d_v001.webp" % pose), "7-%d lámina propia %d" % [phase,pose])
				if not capture_dir.is_empty():
					await RenderingServer.frame_post_draw
					_check(root.get_texture().get_image().save_png(capture_dir.path_join("7-%d-pose-%d.png" % [phase,pose])) == OK, "captura real")
			if foe.action == RECOVER and foe._nimbon_vulnerable_age >= 0.20:
				break
		_check(saved.has(1) and saved.has(2) and saved.has(3) and saved.has(4), "7-%d: cuatro estados físicamente reales" % phase)
		_check(distinct.size() >= 4 and capsule == (foe.get_child(0) as CollisionShape2D).shape, "cambio de textura no cambia collider")
		# Fixture adjacent to the target, away from the contact and on the
		# original landing bank. Input triggers the real grab/throw markers.
		var side := -1.0 if phase != 2 else 1.0
		hero.respawn(Vector2(foe.position.x + side * 140.0, foe._nimbon_landing_y), 3)
		hero.controls.automatic_run = false
		var obj := (load("res://game/features/objects/throwable_object.tscn") as PackedScene).instantiate() as ThrowableObject
		obj.position = hero.position + Vector2(-side * 22.0,-20)
		room.stage.add_child(obj)
		var hits := [0]
		obj.hit_target.connect(func(target):
			if target == foe: hits[0] += 1)
		hero.controls.set_virtual_axis(-side * 0.2)
		await _step(3)
		hero.controls.set_virtual_axis(0)
		hero.controls.set_virtual_action(&"grab_throw", true)
		await _step(1)
		hero.controls.set_virtual_action(&"grab_throw", false)
		await _step(ceili(0.39*ticks))
		_check(hero.held_object == obj, "7-%d recoge objeto por Acción" % phase)
		hero.controls.set_virtual_action(&"grab_throw", true)
		await _step(1)
		hero.controls.set_virtual_action(&"grab_throw", false)
		await _step(ceili(0.62*ticks))
		_check(obj.launch_serial == 1 and hits[0] == 1 and not foe.active, "7-%d: lanzamiento auténtico derrota mediante barrido" % phase)
		print("ARROJADO 7-",phase, " serial=",obj.launch_serial," hits=",hits[0]," activo=",foe.active," pos=",foe.position," obj=",obj.position)
		await _close_scene(room)
	await AUDIO.flush(self)
	print("ARTE CIELO FINAL: %d comprobaciones, %d fallos" % [checks,failures])
	quit(int(failures != 0))
