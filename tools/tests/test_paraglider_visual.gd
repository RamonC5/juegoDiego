extends SceneTree
## Verifica el rig que se muestra en el catálogo, no una copia del piloto.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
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
			stage.boss._warn("wave")
		hero.controls.set_virtual_axis(direction)
		hero.controls.touch_jump_held = true
		hero.controls.request_tap_jump()
		await _step(31)
		_check(course.opened and hero.paraglider_pose_active and hero.swim_rig.visible and not hero.sprite.visible,
			id, "al desplegar aparece la malla articulada")
		var head: Vector2 = hero.swim_rig.to_global(Vector2(0, -113)) - hero.swim_rig.to_global(Vector2(0, -59))
		_check(head.x * direction > 45.0 and absf(head.y) < 19.0, id, "torso horizontal con cabeza hacia el avance")
		_check(hero.body_collision.transform == capsule and hero.foot_sensor.transform == foot
			and is_zero_approx(hero.rotation), id, "cápsula y sensor nunca giran")
		_check(hero.swim_rig.material is ShaderMaterial
			and hero.swim_rig.material.shader == hero.sprite.material.shader
			and int(hero.swim_rig.material.get_shader_parameter("outfit")) == 3,
			id, "el rig reutiliza el material del vestuario")
		_check(hero.paraglider_grip(0).distance_to(hero.paraglider_grip(1)) > 4.0,
			id, "cada suspente termina en su propia mano")
		var screenshot_dir := OS.get_environment("SUPER_DIEGO_PARAGLIDER_CAPTURE")
		if not screenshot_dir.is_empty():
			await RenderingServer.frame_post_draw
			_check(root.get_texture().get_image().save_png(screenshot_dir.path_join(id + ".png")) == OK, id, "captura del vuelo en juego")
		var grip := hero.paraglider_grip(0)
		paused = true
		await _step(7)
		_check(grip.is_equal_approx(hero.paraglider_grip(0)) and hero.paraglider_pose_active,
			id, "la pausa conserva pose y suspentes")
		paused = false
		hero.controls.touch_jump_held = false
		await _step(2)
		_check(not course.opened and not hero.paraglider_pose_active and not hero.swim_rig.visible
			and hero.sprite.visible and hero.swim_rig.transform == Transform2D.IDENTITY,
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
