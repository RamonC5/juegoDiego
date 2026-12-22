extends "res://tools/tests/test_ruins_fauna.gd"
## Evasión del escarabajo de la galería con controles táctiles reales.
## El mismo encuentro se prueba con mano derecha/izquierda y toque normal.


func _run() -> void:
	root.size = Vector2i(1200, 540) if OS.has_environment("SUPER_DIEGO_RUINS_FAUNA_COMPACT") else Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://ruins-touch-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	for mirror in [false, true]:
		main = (load(ForestAdventureCatalog.scene_for("world_03_level_02", progress)) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = stage.player
		main.settings.classic_touch = true
		main.settings.legacy_touch_zones = false
		main.settings.show_touch = true
		main.settings.left_handed = mirror
		main.settings.menu_reduced_motion = mirror
		main._apply_settings()
		main.touch.refresh()
		await _step(6)
		var actor := stage.enemies[int(stage.get_meta(PLAN.SCARAB, -1))] as BiomeEnemy
		await _start_at(actor, 27755.0)
		if _check(await _wait_warning(actor), "escarabajo avisa con mandos %s" % ("espejo/reducido" if mirror else "normales")):
			# Retirada al nicho con un arrastre real, no eje virtual.
			var point := _movement_point(mirror)
			var drag := point + Vector2(main.touch._travel * 1.5, 0)
			_touch_event(2, point, true)
			_drag_event(2, drag)
			await _step(9)
			_check(hero.controls.horizontal() > 0.6 and main.touch._is_classic_movement_side(point),
				"arrastre solicita avance sin pulsar Acción")
			for tick in 155:
				await _step(1)
				if hero.position.x > PLAN.GALLERY_ROOM_X + 40.0:
					break
			_touch_event(2, drag, false)
			await _step(70)
			_check(hero.health == 3 and hero.position.x > PLAN.GALLERY_ROOM_X and hero.is_on_floor(),
				"retirada táctil al nicho con tres vidas")
		main.touch.release_all()
		await _start_at(actor, 27525.0)
		if _check(await _wait_warning(actor), "segundo aviso, salto táctil"):
			while actor.action == BiomeEnemy.Action.TELL and actor.remaining > 0.21:
				await _step(1)
			var point := _movement_point(mirror)
			var drag := point + Vector2(main.touch._travel * 1.5,0)
			var jump_point: Vector2 = main.touch.control_rect(&"jump").get_center()
			_touch_event(4, jump_point, true)
			_touch_event(3, point, true)
			_drag_event(3, drag)
			await _step(24)
			_check(hero.health == 3 and hero.position.y < 500 and hero.controls.touch_jump_held,
				"Salto y desplazamiento simultáneos, sin confundir Acción")
			_touch_event(4, jump_point, false)
			for tick in 100:
				await _step(1)
				if not is_instance_valid(actor) or actor.action == BiomeEnemy.Action.RECOVER:
					break
			_touch_event(3, drag, false)
			_check(hero.health == 3 and not hero.controls.touch_jump_held and hero.controls.horizontal() == 0.0,
				"el salto táctil termina con tres vidas y suelta ambas entradas")
		await CLEAN.flush(self)
		current_scene = null
		main.queue_free()
		await _step(4)
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await CLEAN.flush(self)
	print("ESCARABAJO TÁCTIL: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _movement_point(mirror: bool) -> Vector2:
	var play: Rect2 = main.touch._play_area
	return play.position + play.size * Vector2(0.72 if mirror else 0.24, 0.65)


func _touch_event(index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	root.push_input(event, true)


func _drag_event(index: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = at
	root.push_input(event, true)
