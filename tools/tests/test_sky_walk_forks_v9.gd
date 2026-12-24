extends SceneTree
## Ensayo focal de los nueve desvíos de Cielo V9. Se colocan las entradas
## en sus bancos reales para aislar los nueve tramos. Desde ahí se cruza
## con el controlador auténtico de Diego, sin vuelo ni reposición en mitad.

const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
const WALK_FORK := preload("res://tools/tests/sky_walk_fork_driver.gd")
var checks := 0
var failures := 0
var scratch := "user://sky-walk-v9-%d" % Time.get_ticks_usec()
var rate := 60
var compact := false
var mirrored := false


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	if not ok:
		print("FALLO: ", label)


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg in ["--ticks=30", "--ticks=60"]:
			Engine.physics_ticks_per_second = int(arg.trim_prefix("--ticks="))
		elif arg == "--compact":
			compact = true
		elif arg == "--mirror":
			mirrored = true
	rate = int(Engine.physics_ticks_per_second)
	root.size = Vector2i(640, 360) if compact else Vector2i(1280,720)
	root.content_scale_size = root.size
	for phase in [1, 2, 3]:
		var game = load("res://game/boot/campaign/world_07/level_%02d.tscn" % phase).instantiate()
		game.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(game)
		current_scene = game
		game.settings.left_handed = mirrored
		game.settings.show_touch = true
		game._apply_settings()
		game.touch.refresh()
		var stage: ForestStage = game.stage
		var hero: DiegoPlayer = game.player
		var flight = stage.get_node("SkyFlightCourse")
		hero.controls.full_jump = true
		hero.controls.automatic_run = true
		# Solo se aíslan las colisiones de fauna para medir la geometría
		# alternativa. La ruta viva se comprueba por separado sin aislarlas.
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await _ticks(5)
		var forks: Array = stage.get_meta(&"sky_route_forks_v9", [])
		_check(forks.size() == 3, "7-%d: tres bifurcaciones de verdad" % phase)
		var ids: Array = []
		var physical := 0
		for fork: Dictionary in forks:
			var tag := str(fork.id)
			_check(not ids.has(fork.id) and fork.span == flight.crossings[fork.gap_index], tag + ": ID único y aire vigente")
			ids.append(fork.id)
			_check(not flight.relays.has(fork.gap_index) and not flight.fronts.has(fork.gap_index)
				and not flight.soaring_lanes.has(fork.gap_index) and flight.obstructions[fork.gap_index].is_empty(),
				tag + ": no esquiva estación obligatoria")
			var decks: Array[Rect2] = fork.decks
			_check(decks.size() >= 3, tag + ": cadena de apoyos alternativa")
			for rect: Rect2 in decks:
				var surface: ForestPlatform = null
				for tile in stage.get_children():
					if tile is ForestPlatform and tile.has_meta(&"sky_walk_fork_v9") and Rect2(tile.position, tile.dimensions) == rect:
						surface = tile
						break
				_check(is_instance_valid(surface), tag + ": isla visible realmente instanciada")
				if not is_instance_valid(surface):
					continue
				physical += 1
				var shape := surface.get_child(0) as CollisionShape2D
				_check(surface.is_visible_in_tree() and surface.is_ground and shape.shape is ConvexPolygonShape2D
					and not shape.one_way_collision and surface.rock_face == shape.shape.points,
					tag + ": roca ilustrada y mismo contorno físico")
				_check(rect in stage.DEFINITION.recovery_platforms and not rect in stage.DEFINITION.ground_sections,
					tag + ": ruta alternativa no borra el cruce alto")
			for direction in [1, -1]:
				hero.controls.clear_virtual()
				hero.respawn(fork.start if direction > 0 else fork.end)
				await _ticks(6)
				var walked := await WALK_FORK.cross(hero, flight, fork, direction, _ticks, rate)
				_check(walked, "%s dirección %+d: saltos físicos, reencuentro y cero planeo" % [tag, direction])
		print("7-%d: tres bifurcaciones (%d islas físicas), %d Hz compacto=%s espejo=%s" % [phase,physical,rate,compact,mirrored])
		_check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2
			and stage.authored_rest_positions().size() == 3 and stage.collectibles.size() + stage.fragments.size() <= 100,
			"7-%d: misión y colección invariantes" % phase)
		await AUDIO.flush(self)
		current_scene = null
		game.queue_free()
		await _ticks(4)
	await AUDIO.flush(self)
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	print("CIELO V9 RAMAS: %d/%d; fallos %d" % [checks-failures,checks,failures])
	quit(int(failures != 0))


func _ticks(frames: int) -> void:
	for _index in frames:
		await physics_frame
		await process_frame
