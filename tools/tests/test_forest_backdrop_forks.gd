extends SceneTree
## Diagnóstico de continuidad en las tres escenas reales de Bosque. Los
## barridos de altura son muestras de cámara, no partidas individuales.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var rate := 30
var compact := false
var captures := ""

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FALLO ",label)

func frame(count: int = 1) -> void:
	for i in count:
		await physics_frame
		await process_frame
	# process_frame precede _process de la escena. Leer tras el siguiente
	# límite de cuadro para no confundir un salto de muestreo con parpadeo.
	await process_frame

func snapshot(name: String) -> void:
	if captures.is_empty(): return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_webp(captures.path_join(name + ".webp"))

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--compact": compact = true
		elif arg.begins_with("--ticks="): rate = int(arg.trim_prefix("--ticks="))
		elif arg.begins_with("--capture="): captures = arg.trim_prefix("--capture=")
	if not captures.is_empty(): DirAccess.make_dir_recursive_absolute(captures)
	Engine.physics_ticks_per_second = rate
	root.size = Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size = root.size
	for phase in [1,2,3]:
		var id := "world_01_level_%02d" % phase
		var game: Node2D = load(ForestAdventureCatalog.scene_for(id, LevelProgress.new("user://forkback%d"%Time.get_ticks_usec()))).instantiate()
		game.collection_progress = CollectionProgress.new("user://forkbackcoll%d"%Time.get_ticks_usec())
		root.add_child(game)
		current_scene = game
		var stage: ForestStage = game.stage
		var hero: DiegoPlayer = game.player
		var backdrop: ForestBackdrop = game.backdrop
		var presenter: Node2D = stage.get_meta(&"campaign_fork_presentation_v3")
		var record: Dictionary = presenter.records[0]
		var original_material: Material = backdrop._tiles.material
		var panorama: Texture2D = backdrop.background
		var bands: Array = backdrop.scenery._bands.duplicate()
		var tree_module: Node2D = stage.get_node("ForestLongCanopyRoutes")
		var trees := tree_module.get_children().filter(func(n): return n is Sprite2D)
		var transforms := trees.map(func(n): return n.transform)
		var stats := {"veil_frames":0,"material_switches":0,"max_band_y_step":0.0,"max_base_y_step":0.0}
		hero.set_physics_process(false)
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
		var route_x: float = (record.overlap.x + record.overlap.y) * 0.5
		var trail := stage.get_node_or_null("TutiStoryTrail")
		if is_instance_valid(trail):
			if trail.opening and not trail.finished:trail.skip_opening()
			trail._notice=true
			trail._banner._lifetime=0.0
			trail._banner.panel.hide()
			trail._banner.dismiss_skip()
		if is_instance_valid(game._reward_toast):game._toast_seconds=0.0;game._reward_toast.hide()
		hero.position = Vector2(route_x,600)
		await frame(24)
		await snapshot("%d-bajo"%phase)
		var stable_art: Array = presenter.get("_forest_route_art") if "_forest_route_art" in presenter else []
		var high_art := stable_art.filter(func(item): return item.high)
		var low_art := stable_art.filter(func(item): return not item.high)
		check(high_art.size() >= 5 and low_art.size() >= 2,id+" aislamiento usa apoyos y premios concretos, no una pantalla")
		check(high_art.all(func(item): return item.node.self_modulate.a <= .01),id+" dosel lejano no se dibuja desde el suelo")
		check(low_art.all(func(item): return is_equal_approx(item.node.self_modulate.a,item.alpha)),id+" los objetos del brazo bajo siguen enteros")
		var last_alpha: Dictionary = {}
		for item in stable_art:last_alpha[item.node] = item.node.self_modulate.a
		var max_alpha_step := 0.0
		var reachable_always := true
		# Cruce lento en ambos sentidos, incluido el pequeño intervalo 235–245
		# donde el antiguo telón cambiaba de lado o desaparecía de golpe.
		for direction in [-1,1]:
			var from_y := 600 if direction<0 else 100
			var to_y := 100 if direction<0 else 600
			var previous_pan: float = backdrop._tiles.position.y
			var previous_band: float = backdrop.scenery._bands[2].position.y
			for y in range(from_y,to_y+direction,5*direction):
				hero.position = Vector2(route_x,y)
				await frame()
				stats.veil_frames += int(presenter._screen.visible)
				stats.material_switches += int(backdrop._tiles.material != original_material)
				stats.max_band_y_step = maxf(stats.max_band_y_step, absf(backdrop.scenery._bands[2].position.y-previous_band))
				stats.max_base_y_step = maxf(stats.max_base_y_step,absf(backdrop._tiles.position.y-previous_pan))
				previous_band = backdrop.scenery._bands[2].position.y
				previous_pan = backdrop._tiles.position.y
				for item in stable_art:
					var alpha: float = item.node.self_modulate.a
					max_alpha_step = maxf(max_alpha_step,absf(alpha-last_alpha[item.node]))
					last_alpha[item.node] = alpha
					if absf(y-item.at.y)<=210.0 and not is_equal_approx(alpha,item.alpha):reachable_always=false
				if direction < 0 and y in [430,250,240,230,100]:await snapshot("%d-altura-%d"%[phase,y])
			if direction<0:
				check(high_art.all(func(item): return is_equal_approx(item.node.self_modulate.a,item.alpha)),id+" dosel entero al llegar arriba")
		check(stats.veil_frames == 0,id+" sin telón dinámico gigante: %s"%stats)
		check(stats.material_switches == 0,id+" material continuo al subir y con fps fijo=%d"%rate)
		check(backdrop.background == panorama and backdrop.scenery._bands == bands,id+" mismo panorama y tres planos")
		check(trees.all(func(n): return is_instance_valid(n) and n.visible) and trees.map(func(n): return n.transform) == transforms,id+" arbolado ya presente, mismas transformaciones")
		check(stats.max_band_y_step <= 5.0,id+" paralaje vertical suave (paso 5px de Diego)")
		check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2,id+" misión intacta")
		check(max_alpha_step <= .075 and reachable_always,id+" transiciones de arte suave y ningún apoyo próximo oculto")
		hero.position=record.merge
		await frame(3)
		check(stable_art.all(func(item):return is_equal_approx(item.node.self_modulate.a,item.alpha)),id+" composición restituida al reencuentro")
		hero.position=Vector2(route_x,600)
		await frame(3)
		stage.biome_respawned.emit(record.start)
		check(stable_art.all(func(item):return is_equal_approx(item.node.self_modulate.a,item.alpha)),id+" restitución real por señal de reaparición")
		print(id," ",stats," arte alto/bajo=",high_art.size(),"/",low_art.size()," max alfa=",max_alpha_step)
		await AUDIO.flush(self)
		current_scene = null
		game.queue_free()
		await process_frame
	print("FONDO BOSQUE %d Hz compacto=%s: %d comprobaciones, %d fallos"%[rate,compact,checks,failures])
	quit(int(failures>0))
