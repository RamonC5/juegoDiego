extends SceneTree
## Las cubiertas visuales protegen al actor sin cambiar el mapa de entradas.
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	if not ok:
		push_error(label)


func _touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 4
	event.position = at
	event.pressed = down
	root.push_input(event, true)


func _run() -> void:
	for dims: Vector2i in [Vector2i(1280,720), Vector2i(640,360), Vector2i(1440,648), Vector2i(1024,768)]:
		root.size = dims
		root.content_scale_size = dims
		for mirror in [false,true]:
			var scene: Node2D = (load("res://game/boot/campaign/world_04/boss.tscn") as PackedScene).instantiate()
			root.add_child(scene)
			await process_frame
			scene.stage.boss.set_physics_process(false)
			var pad: HeroTouchControls = scene.touch
			scene.settings.classic_touch = false
			scene.settings.show_touch = true
			scene.settings.left_handed = mirror
			scene.settings.gesture_scale = 1.0
			pad.refresh()
			var keys: Array[StringName] = [&"left", &"right", &"up", &"down", &"jump", &"action", &"pad"]
			var rects := {}
			for key in keys:
				rects[key] = pad.control_rect(key)
			var boss_box: Rect2 = rects[&"right"].grow(1)
			var areas: Array[Rect2] = [boss_box]
			pad.set_guardian_focus(areas,0.2,true)
			_check(pad.guardian_fill(&"right") <= 0.18, "%s mirror=%s right fill" % [dims,mirror])
			_check(pad.guardian_fill(&"action") > 0.99, "no cambia Acción lejana")
			for key in keys:
				_check(pad.control_rect(key) == rects[key], "el blanco %s no cambia" % key)
			_touch(pad.control_rect(&"right").get_center(), true)
			_check(scene.player.controls.horizontal() > 0.9, "cruceta visible y operativa incluso atenuada")
			_touch(pad.control_rect(&"right").get_center(), false)
			_check(is_zero_approx(scene.player.controls.horizontal()), "liberación idéntica")
			var action_area: Array[Rect2] = [rects[&"action"]]
			pad.set_guardian_focus(action_area,0.2,true)
			_touch(pad.control_rect(&"action").get_center(), true)
			_check(scene.player.controls.consume(&"grab_throw"), "Acción atenuada genera orden real")
			_check(not scene.player.controls.consume(&"jump"), "Acción no salta")
			_touch(pad.control_rect(&"action").get_center(), false)
			var empty: Array[Rect2] = []
			pad.set_guardian_focus(empty,0.2,false)
			_check(pad.guardian_fill(&"action") > 0.999, "regresa el relleno al apartarse")
			# Revisar proyección real: el descriptor se mantiene aun si el atlas se articula.
			var actor: Node2D = scene.stage.boss.actor
			actor.position.x = -740
			scene._camera.force_update_scroll()
			var transform: Transform2D = pad.get_global_transform_with_canvas().affine_inverse() * actor.get_global_transform_with_canvas()
			var local_bounds: Rect2 = actor.call("visual_bounds_local")
			var bound: Rect2 = (transform * local_bounds).grow(6)
			var wanted := false
			for key in keys:
				if key != &"pad" and bound.intersection(pad.control_rect(key)).get_area() > pad.control_rect(key).get_area() * 0.05:
					wanted = true
			preload("res://game/features/bosses/guardian_touch_readability.gd").present(pad,scene.stage.boss,scene.player,0.2,true)
			var found := false
			for key in keys:
				if key != &"pad" and pad.guardian_fill(key) < 0.97:
					found = true
			_check(not wanted or found, "actor proyectado protege los controles solapados")
			var capture := OS.get_environment("GUARDIAN_TOUCH_CAPTURE")
			if not capture.is_empty():
				DirAccess.make_dir_recursive_absolute(capture)
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				img.save_png(capture.path_join("readability-%dx%d-%s.png" % [dims.x,dims.y,mirror]))

			scene.queue_free()
			await process_frame
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("LECTURA TÁCTIL GUARDIANES: %d comprobaciones, %d fallos" % [checks,failures])
	quit(1 if failures else 0)
