extends "res://tools/tests/test_ruins_scarab_touch.gd"
## Encuentro real al inicio de 3-2. No desactiva fauna ni cambia máscaras.
## Tras un toque tardío y desplazamiento corto, salir del arco y volver.


func _run() -> void:
	root.size = Vector2i(1200,540) if OS.has_environment("SUPER_DIEGO_RUINS_FAUNA_COMPACT") else Vector2i(1280,720)
	root.content_scale_size = root.size
	var scratch := "user://ruins-dust-touch-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	for mirror in [false,true]:
		main = (load(ForestAdventureCatalog.scene_for("world_03_level_02",progress)) as PackedScene).instantiate()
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
		var actor := stage.enemies[16] as BiomeEnemy
		await _start_at(actor,2689.0)
		if _check(actor.kind == "arcilon" and actor.design.ruins_tactic == &"sand_loft" and await _wait_warning(actor),
			"3-2 vasija #16 avisa con los mandos %s y 19 plazas activas" % ("espejados" if mirror else "normales")):
			var path: PackedVector2Array = actor.get("_puff_path")
			_check(stage.enemies.size() == 19 and hero.health == 3 and hero.collision_mask == 5 and _valid_tell_duration(actor)
				and path.size() > 10, "arco físico avisado, niño conserva sus tres vidas")
			var origin := hero.position.x
			var count := actor.strike_count
			while actor.action == BiomeEnemy.Action.TELL and actor.remaining > 0.18:
				await _step(1)
			# Toca 20 px fuera del centro recomendado y arrastra sólo hasta
			# el 85% del radio. No necesita precisión ni velocidad máximas.
			var start := _movement_point(mirror) + Vector2(18,9)
			var retreat := start - Vector2(main.touch._travel * 0.85,0)
			_touch_event(2,start,true)
			_drag_event(2,retreat)
			for tick in 95:
				await _step(1)
				if hero.position.x < origin - 136.0:
					break
			_touch_event(2,retreat,false)
			await _step(65)
			_check(actor.strike_count > count and hero.health == 3 and hero.is_on_floor()
				and hero.position.x < origin - 90.0 and hero.controls.horizontal() == 0.0,
				"retroceso tardío real %.1f px, disparo ejecutado, 3/3 vidas, control liberado" % (origin-hero.position.x))
			# Puede reanudar después del proyectil, en lugar de quedar
			# paralizado esperando un ataque imaginario.
			var advance := start + Vector2(main.touch._travel * 0.85,0)
			var before := hero.position.x
			_touch_event(3,start,true)
			_drag_event(3,advance)
			for i in 75:
				await _step(1)
				if hero.position.x > before + 85.0:
					break
			_touch_event(3,advance,false)
			_check(hero.position.x > before + 80.0 and hero.health == 3 and hero.controls.horizontal() == 0.0,
				"reanuda el paso con fauna activa, %.1fpx con salud 3/3" % (hero.position.x-before))
		main.process_mode = Node.PROCESS_MODE_DISABLED
		await CLEAN.flush(self)
		current_scene = null
		main.queue_free()
		await _step(4)
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await CLEAN.flush(self)
	print("POLVO TÁCTIL: %d comprobaciones, %d fallos" % [checks,failures])
	quit(0 if failures == 0 else 1)
