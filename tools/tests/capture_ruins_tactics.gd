extends SceneTree
## Captura comparativa reproducible de siete plazas reales de Ruinas.
## Funciona también con f2a25b4; no altera fauna ni estados del ataque.

var main: Node2D
var stage: ForestStage
var hero: DiegoPlayer
var captures := 0
var failures := 0
var expected := 0


func _initialize() -> void:
	_run.call_deferred()


func _step(count: int) -> void:
	for i in count:
		await physics_frame


func _capture(name: String) -> void:
	var path := OS.get_environment("SUPER_DIEGO_RUINS_TACTICS_CAPTURE")
	if path.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var ok := root.get_texture().get_image().save_png(path.path_join(name + ".png")) == OK
	captures += int(ok)
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", name])


func _run() -> void:
	root.size = Vector2i(640,360) if OS.has_environment("SUPER_DIEGO_RUINS_TACTICS_CAPTURE_COMPACT") else Vector2i(1280,720)
	root.content_scale_size = root.size
	var scratch := "user://ruins-tactics-capture-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	for item in [[1,3,100.0,"arcilon"], [1,6,100.0,"dunizco"], [1,5,-100.0,"tablizo"], [2,16,-86.0,"arcilon-alto"], [2,3,95.0,"pilastron-gigante"], [2,11,-90.0,"pilastron"], [3,11,-132.0,"solrueda"]]:
		var phase: int = item[0]
		var idx: int = item[1]
		main = (load(ForestAdventureCatalog.scene_for("world_03_level_%02d" % phase, progress)) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = stage.player
		await _step(6)
		var actor := stage.enemies[idx] as BiomeEnemy
		if not OS.get_environment("SUPER_DIEGO_RUINS_TACTICS_CAPTURE").is_empty() and DisplayServer.get_name()!="headless":
			expected += 1
			var tactic:StringName=actor.design.get("ruins_tactic",&"")
			if tactic in [&"fixed_leap",&"ground_pulse",&"front_wave"] or actor.kind=="tablizo": expected+=1
			if tactic==&"return_roll": expected+=2
		hero.respawn(Vector2(actor._home.x + float(item[2]),600.0 if actor.kind=="tablizo" else actor._home.y),3)
		hero.invulnerability = 0.0
		for i in 250:
			await _step(1)
			if actor.action == BiomeEnemy.Action.TELL:
				break
			if hero.dead or hero.health != 3:
				break
		if actor.action != BiomeEnemy.Action.TELL or hero.health != 3:
			print("FALLO aviso ", item[3], " vida ",hero.health, " actor ",actor.position," héroe ",hero.position, " eligible ",actor.can_see_player()," estado ",actor.action," reposo ",actor._rest)
			failures += 1
		else:
			await _step(18)
			await _capture(String(item[3]) + "-aviso")
			if actor.design.get("ruins_tactic") == &"fixed_leap":
				for tick in 100:
					await _step(1)
					if actor.action == BiomeEnemy.Action.STRIKE and actor.position.y<actor._home.y-32.0:
						await _capture("dunizco-vuelo")
						break
			elif actor.kind == "tablizo":
				while actor.action==BiomeEnemy.Action.TELL and actor.remaining>0.25: await _step(1)
				hero.controls.set_virtual_axis(-0.85)
				for tick in 90:
					await _step(1)
					if actor.action==BiomeEnemy.Action.STRIKE and 1.0-actor.remaining/actor.duration>=0.48:
						await _capture("tablizo-rayo")
						break
				hero.controls.clear_virtual()
			elif actor.design.get("ruins_tactic") == &"ground_pulse":
				while actor.action==BiomeEnemy.Action.TELL and actor.remaining>0.19: await _step(1)
				hero.controls.set_virtual_action(&"jump",true)
				for tick in 95:
					await _step(1)
					if actor.action==BiomeEnemy.Action.STRIKE and 1.0-actor.remaining/actor.duration>=0.53:
						await _capture("pilastron-gigante-onda")
						break
				hero.controls.clear_virtual()
			elif phase == 2 and actor.design.get("ruins_tactic") == &"front_wave":
				while actor.action == BiomeEnemy.Action.TELL and actor.remaining > 0.22:
					await _step(1)
				hero.controls.set_virtual_action(&"jump",true)
				for tick in 95:
					await _step(1)
					if not is_instance_valid(actor):
						break
					if actor.action == BiomeEnemy.Action.STRIKE and 1.0 - actor.remaining/actor.duration >= 0.46:
						await _capture("pilastron-frente")
						break
				hero.controls.clear_virtual()
			elif phase == 3 and actor.design.get("ruins_tactic") == &"return_roll":
				var start: Vector2 = actor.get("_roll_start")
				var end: Vector2 = actor.get("_roll_end")
				var d := signf(end.x - start.x)
				var refuge := end.x + d * 76.0
				for tick in 110:
					var gap := (refuge - hero.position.x) * d
					if gap <= 10.0:
						break
					hero.controls.set_virtual_axis(d * clampf(gap / 46.0,0.22,0.85))
					await _step(1)
				hero.controls.clear_virtual()
				var rolled := false
				for tick in 190:
					await _step(1)
					if not rolled and actor.action == BiomeEnemy.Action.STRIKE and 1.0 - actor.remaining/actor.duration > 0.35:
						await _capture("solrueda-en-carrera")
						rolled = true
					if actor.action == BiomeEnemy.Action.TELL and bool(actor.get("_roll_returning")):
						break
				if actor.action == BiomeEnemy.Action.TELL and bool(actor.get("_roll_returning")) and hero.health == 3:
					await _step(18)
					await _capture("solrueda-retorno")
				else:
					failures += 1
					print("FALLO captura de vuelta vida ",hero.health)
		main.process_mode = Node.PROCESS_MODE_DISABLED
		await preload("res://tools/tests/audio_cleanup.gd").flush(self)
		current_scene = null
		main.queue_free()
		await _step(4)
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	if captures != expected:
		failures += 1
		print("FALLO: faltan capturas reales (%d/%d)"%[captures,expected])
	print("CAPTURAS TÁCTICAS RUINAS: %d/%d capturas, %d fallos" % [captures,expected,failures])
	quit(0 if failures == 0 else 1)
