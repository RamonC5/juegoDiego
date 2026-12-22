extends "res://tools/tests/test_ruins_fauna.gd"
## Evidencia Compatibility de la situación real, sin pausar ni aislar fauna.


func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var scratch := "user://ruins-scarab-capture-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	main = (load(ForestAdventureCatalog.scene_for("world_03_level_02", progress)) as PackedScene).instantiate()
	main.collection_progress = CollectionProgress.new(scratch + ".collection")
	root.add_child(main)
	current_scene = main
	stage = main.stage
	hero = stage.player
	await _step(6)
	var idx := int(stage.get_meta(PLAN.SCARAB, -1))
	if _check(idx == 5, "la variante ocupa la plaza histórica"):
		var actor := stage.enemies[idx] as BiomeEnemy
		await _start_at(actor, 27525.0)
		if _check(await _wait_warning(actor), "aviso real con fauna activa"):
			_check(hero.health == 3 and actor.duration >= 1.25, "aviso inocuo")
			await _step(18)
			await _capture("escarabajo-aviso")
			while actor.action == BiomeEnemy.Action.TELL and actor.remaining > 0.21:
				await _step(1)
			hero.controls.set_virtual_action(&"jump", true)
			hero.controls.set_virtual_axis(1.0)
			var captured := false
			for i in 95:
				await _step(1)
				if i == 24:
					hero.controls.set_virtual_action(&"jump", false)
				if not is_instance_valid(actor):
					break
				if not captured and actor.action == BiomeEnemy.Action.STRIKE and 1.0 - actor.remaining / actor.duration >= 0.30:
					captured = true
					_check(hero.health == 3 and hero.position.y < 500.0, "Diego esquiva por encima del vuelo real")
					await _capture("escarabajo-salto")
				if actor.action == BiomeEnemy.Action.RECOVER:
					break
			hero.controls.clear_virtual()
			_check(captured and hero.health == 3, "la maniobra se completa sin perder vida")
	await CLEAN.flush(self)
	current_scene = null
	main.queue_free()
	await _step(4)
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await CLEAN.flush(self)
	print("CAPTURA ESCARABAJO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)
