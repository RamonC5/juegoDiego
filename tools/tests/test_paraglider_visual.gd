extends SceneTree
## Verifica el rig que se muestra en el catálogo, no una copia del piloto.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
const FOIL := preload("res://game/features/levels/biomes/paraglider_art.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			Engine.physics_ticks_per_second = int(arg.trim_prefix("--ticks="))
	_run.call_deferred()


func _run() -> void:
	var compact := OS.get_environment("SUPER_DIEGO_FLIGHT_COMPACT") == "1"
	root.size = Vector2i(640, 360) if compact else Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	ProjectSettings.set_setting("super_diego/preview_routes", true)
	var path := "user://paraglider-visual-%s" % Time.get_ticks_usec()
	var progress := LevelProgress.new(path)
	for phase in range(1, 5):
		var id := "world_07_level_%02d" % phase if phase < 4 else "world_07_boss"
		var scene := ForestAdventureCatalog.scene_for(id, progress, true)
		var main := (load(scene) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(path + ".collection")
		root.add_child(main)
		current_scene = main
		var stage: ForestStage = main.stage
		var hero: DiegoPlayer = main.player
		hero.controls.full_jump = true
		hero.controls.automatic_run = true
		hero.reduced_actor_motion = OS.get_environment("SUPER_DIEGO_FLIGHT_REDUCED") == "1"
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await _step(3)
		var course: Node = stage.get_node("SkyFlightCourse" if phase < 4 else "AlisolFlightCourse")
		var gap: Vector2 = course.crossings[0]
		var direction := -1.0 if phase == 2 else 1.0
		var site := Vector2(gap.x - 55.0 if direction > 0 else gap.y + 55.0, 600.0)
		if phase == 4:
			site = Vector2(312.0, 529.0)
		hero.respawn(site)
		hero.sprite.material = PlayerWardrobe.material_for("forest_explorer")
		var capsule := hero.body_collision.transform
		var foot := hero.foot_sensor.transform
		await _step(7)
		if phase == 4:
			stage.boss._notice("wave", "Corriente")
		hero.controls.set_virtual_axis(direction)
		hero.controls.touch_jump_held = true
		hero.controls.request_tap_jump()
		await _step(roundi(31.0 * Engine.physics_ticks_per_second / 60.0))
		var modern := phase < 4
		var rig: Node2D = hero.flight_rig if modern else hero.swim_rig
		_check(course.opened and hero.paraglider_pose_active and hero.paraglider_realistic == modern
			and is_instance_valid(rig) and rig.visible and not hero.sprite.visible,
			id, "al desplegar aparece su malla articulada, arena aislada")
		if modern:
			if not is_instance_valid(rig):
				continue
			var head: Vector2 = rig.to_global(Vector2(0, -113)) - rig.to_global(Vector2(0, -46))
			_check(head.x * direction < -12.0 and head.y < -48.0, id, "piloto sentado y reclinado, no cuerpo de nadador")
			for side in 2:
				var knee: Vector2 = rig.to_global(rig.knee_positions[side]) - rig.to_global(rig.hip_positions[side])
				_check(knee.x * direction > 9.0, id, "rodilla adelantada y cadera articulada")
			_check(not hero.swim_rig.visible and hero.swim_rig.transform == Transform2D.IDENTITY,
				id, "no reutiliza el estado de nado")
			var anchor_a := hero.paraglider_load_anchor(0)
			var anchor_b := hero.paraglider_load_anchor(1)
			var grip_a := hero.paraglider_grip(0)
			var grip_b := hero.paraglider_grip(1)
			_check(anchor_a.distance_to(anchor_b) > 10.0 and anchor_a.distance_to(grip_a) > 12.0
				and anchor_b.distance_to(grip_b) > 12.0, id, "carga distinta de ambas manos")
			var clock: float = hero._paraglider_cycle if not hero.reduced_actor_motion else 0.0
			var foil := FOIL.supported_foil(hero.paraglider_bank, clock, hero.paraglider_deploy, anchor_a, anchor_b)
			var paths := FOIL.rigged_paths(foil, anchor_a, anchor_b, grip_a, grip_b)
			var error := 0.0
			for socket: Vector2 in [anchor_a, anchor_b]:
				error = maxf(error, minf(socket.distance_to(paths[0].load), socket.distance_to(paths[1].load)))
			for grip: Vector2 in [grip_a, grip_b]:
				error = maxf(error, minf(grip.distance_to(paths[0].grip), grip.distance_to(paths[1].grip)))
			_check(error <= 0.01 and is_equal_approx(hero.paraglider_deploy, 1.0), id,
				"anclajes y frenos coinciden %.3fpx, despliegue completo" % error)
			_check(hero.paraglider_visual_top().distance_to(foil.top) < 0.01, id, "cámara toma la altura de la geometría dibujada")
		else:
			var head: Vector2 = rig.to_global(Vector2(0, -113)) - rig.to_global(Vector2(0, -59))
			_check(head.x * direction > 45.0 and absf(head.y) < 19.0 and not is_instance_valid(hero.flight_rig),
				id, "Alisol conserva exactamente pose anterior")
		_check(hero.body_collision.transform == capsule and hero.foot_sensor.transform == foot
			and is_zero_approx(hero.rotation), id, "cápsula y sensor nunca giran")
		_check(rig.material is ShaderMaterial and rig.material.shader == hero.sprite.material.shader
			and int(rig.material.get_shader_parameter("outfit")) == 3,
			id, "la malla reutiliza el material del vestuario")
		_check(hero.paraglider_grip(0).distance_to(hero.paraglider_grip(1)) > 4.0,
			id, "cada freno termina en su propia mano")
		var screenshot_dir := OS.get_environment("SUPER_DIEGO_PARAGLIDER_CAPTURE")
		if not screenshot_dir.is_empty():
			await RenderingServer.frame_post_draw
			_check(root.get_texture().get_image().save_png(screenshot_dir.path_join(id + ".png")) == OK, id, "captura del vuelo en juego")
		if modern:
			var old_direction: float = hero._paraglider_direction
			hero.controls.set_virtual_axis(-direction)
			await _step(1)
			_check(hero._paraglider_direction == old_direction, id, "giro no espeja al pulsar antes de frenar")
			for tick in roundi(1.30 * Engine.physics_ticks_per_second):
				await _step(1)
				if hero.velocity.x * direction < -56.0 or not hero.paraglider_pose_active:
					break
			_check(hero.velocity.x * direction < -55.0 and hero._paraglider_direction == -old_direction,
				id, "espejo acompaña inversión efectiva (%0.1fpx/s)" % hero.velocity.x)
		var grip := hero.paraglider_grip(0)
		var socket := hero.paraglider_load_anchor(0)
		var canopy_top := hero.paraglider_visual_top()
		paused = true
		await _step(7)
		_check(grip.is_equal_approx(hero.paraglider_grip(0)) and hero.paraglider_pose_active
			and socket.is_equal_approx(hero.paraglider_load_anchor(0))
			and canopy_top.is_equal_approx(hero.paraglider_visual_top()),
			id, "la pausa conserva pose y suspentes")
		paused = false
		hero.controls.touch_jump_held = false
		await _step(2)
		_check(not course.opened and not hero.paraglider_pose_active and not hero.swim_rig.visible
			and hero.sprite.visible and hero.swim_rig.transform == Transform2D.IDENTITY
			and (not modern or not hero.flight_rig.visible),
			id, "al plegar vuelve de inmediato la animación normal")
		hero.respawn(site)
		_check(not hero.paraglider_pose_active and hero.sprite.visible, id, "reaparece sin arnés dibujado")
		if phase < 4:
			progress.record_completion(id, {})
		await AUDIO.flush(self)
		main.queue_free()
		await _step(3)
	for suffix in ["", ".bak", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(path + suffix)
	print("PARAPENTE VISUAL: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _step(frames: int) -> void:
	for frame in frames:
		await physics_frame
		await process_frame


func _check(ok: bool, id: String, description: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s: %s" % ["OK" if ok else "FALLO", id, description])
