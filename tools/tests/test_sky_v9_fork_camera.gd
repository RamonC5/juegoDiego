extends SceneTree
## Encuadre diagnóstico de ambas ramas de cada bifurcación, usando los
## apoyos y el vuelo real. Los inicios aislados no constituyen una partida.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var tick_rate := 60
var compact := false
var scratch := "user://sky-v9-camera-%d" % Time.get_ticks_usec()

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			tick_rate = int(arg.trim_prefix("--ticks="))
		elif arg == "--compact":
			compact = true
	Engine.physics_ticks_per_second = tick_rate
	root.size = Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size = root.size
	for phase in [1,2,3]:
		var game: Node2D = (load("res://game/boot/campaign/world_07/level_%02d.tscn" % phase) as PackedScene).instantiate()
		game.collection_progress = CollectionProgress.new(scratch + ".c")
		root.add_child(game)
		current_scene = game
		game.settings.left_handed = compact
		game.settings.menu_reduced_motion = compact
		game._apply_settings()
		var stage: ForestStage = game.stage
		var hero: DiegoPlayer = game.player
		for foe in stage.enemies:
			if is_instance_valid(foe):
				foe.set_physics_process(false)
				foe.collision_layer = 0
				foe._contact.set_deferred("monitoring", false)
				foe._stomp.collision_layer = 0
		var forks: Array = stage.get_meta(&"sky_route_forks_v9", [])
		_check(forks.size() >= 2, "7-%d: decisiones físicas separadas" % phase)
		for fork: Dictionary in forks:
			var decks: Array = fork.decks
			var deck: Rect2 = decks[decks.size() / 2]
			var id := str(fork.id)
			hero.controls.clear_virtual()
			hero.respawn(Vector2(deck.get_center().x, deck.position.y - 4.0))
			await _ticks(0.25)
			var preview = game._sky_camera_preview
			_check(hero.is_on_floor() and absf(hero.position.y - deck.position.y) < 3.0, id + ": pies sobre apoyo plano real")
			_check(preview.route_choice == &"platform" and preview.route_fork_id == fork.id, id + ": cámara reconoce elección baja por posición")
			hero.controls.set_virtual_axis(1.0)
			await _ticks(0.10)
			_check(preview.target.has_area() and game._camera.position.is_finite(), id + ": vista anticipa soporte próximo")
			_check(_body_visible(hero), id + ": cuerpo dentro del cuadro durante la marcha")
			hero.controls.clear_virtual()
			hero.respawn(Vector2(deck.get_center().x, 374.0))
			hero.jumps_used = 2
			hero.controls.touch_jump_held = true
			hero.controls.set_virtual_axis(-1.0)
			await _ticks(0.30)
			_check(hero.paraglider_pose_active and preview.route_choice == &"air" and preview.route_fork_id == fork.id, id + ": selección superior por vuelo real")
			_check(preview.target.has_area() and _body_visible(hero), id + ": piloto/recepción presentes en vuelo")
			var before: float = game._sky_vertical
			hero.controls.set_virtual_axis(1.0)
			await _ticks(1.0 / float(tick_rate))
			_check(absf(game._sky_vertical - before) <= 640.0 / float(tick_rate) + 2.0 and game._camera.position.is_finite(), id + ": cambio de sentido sin salto de encuadre")
			hero.controls.clear_virtual()
		await AUDIO.flush(self)
		game.queue_free()
		await process_frame
		await physics_frame
	await AUDIO.flush(self)
	print("CÁMARA BIFURCACIONES V9: %d Hz compacto=%s, %d pruebas, %d fallos" % [tick_rate,compact,checks,failures])
	quit(int(failures > 0))

func _body_visible(hero: DiegoPlayer) -> bool:
	var view: Rect2 = root.get_visible_rect()
	var feet: Vector2 = hero.get_canvas_transform() * hero.global_position
	var head: Vector2 = hero.get_canvas_transform() * (hero.global_position - Vector2(0,98))
	return view.grow(-1.0).has_point(feet) and view.grow(-1.0).has_point(head)

func _ticks(seconds: float) -> void:
	for i in maxi(1, ceili(seconds * tick_rate)):
		await physics_frame
		await process_frame
