extends "res://tools/tests/test_ruins_touch_journeys.gd"
## Capturas Compatibility de las seis sustituciones espaciales. La única
## colocación focal es una vez, sobre el suelo firme ANTERIOR al reto.
## Tras ella, se avanza por arrastres del HUD y saltos; toda la fauna,
## daño, cámara y colisiones originales siguen activos.
## El archivo PNG es el framebuffer real, sin dibujar a Diego encima.
## RUINAS_CAPTURE_FULL=1 recorre desde el nacimiento; opcionalmente
## RUINAS_CAPTURE_FULL_RENDER=1 dibuja también todos los cuadros intermedios.

const STARTS := {&"vigia":16630.0, &"patio_hundido":32810.0,
	&"cantera_doble":16630.0, &"contrafuerte":38780.0,
	&"gradas_del_templo":22950.0, &"losa_ascendente":38810.0}
const SHOTS := {&"vigia":["3-1-vigia-corona"], &"patio_hundido":["3-1-patio-fondo"],
	&"cantera_doble":["3-2-cantera-transporte"], &"contrafuerte":["3-2-pesa-aviso-borde", "3-2-cristal-recogido"],
	&"gradas_del_templo":["3-3-gradas-cima"], &"losa_ascendente":["3-3-losa-viaje-fisico", "3-3-percha-cristal"]}

const FULL_PRINCIPAL := {&"vigia":["3-1-vigia-corona"], &"patio_hundido":["3-1-patio-cornisa"],
	&"cantera_doble":["3-2-cantera-superior"], &"contrafuerte":["3-2-pesa-aviso-borde", "3-2-cristal-recogido"],
	&"gradas_del_templo":["3-3-gradas-cima"], &"losa_ascendente":["3-3-losa-viaje-fisico", "3-3-percha-cristal"]}
const FULL_ALTERNATE := {&"vigia":["3-1-vigia-agachado"], &"patio_hundido":["3-1-patio-fondo"],
	&"cantera_doble":["3-2-cantera-transporte"], &"contrafuerte":["3-2-contrafuerte-bajo"],
	&"gradas_del_templo":["3-3-gradas-recuperacion", "3-3-gradas-cima"], &"losa_ascendente":["3-3-losa-frenada", "3-3-losa-viaje-fisico"]}

var _full := OS.get_environment("RUINAS_CAPTURE_FULL") == "1"
var _out := ""
var _site: Dictionary = {}
var _transport: ForestMovingPlatform
var _shots: Dictionary = {}
var _captures := 0


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("Se necesita ventana Compatibility, no headless")
		quit(2)
		return
	root.size = _viewport_size()
	root.content_scale_size = root.size
	var args := OS.get_cmdline_user_args()
	_out = "user://ruinas-v2-recorridos" if args.is_empty() else args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	AudioServer.set_bus_mute(0, true)
	live = true
	if _full:
		# Campaña íntegra desde nacimiento. Se omiten solo los dibujos
		# intermedios que no guardamos, no los ticks, cámara, daño, UI
		# ni entrada. Los fotogramas guardados son GL Compatibility.
		RenderingServer.render_loop_enabled = OS.get_environment("RUINAS_CAPTURE_FULL_RENDER") == "1"
		await super._run()
		return
	var requested := int(OS.get_environment("RUINAS_SUITE"))
	var phases := [requested] if requested in [1,2,3] else [1,2,3]
	for phase in phases:
		var names: Array = [[&"vigia", &"patio_hundido"], [&"cantera_doble", &"contrafuerte"], [&"gradas_del_templo", &"losa_ascendente"]][phase-1]
		for name: StringName in names:
			await _capture_site(phase, name)
	print("RUINAS V2 GESTOS Y CAPTURAS: %d vistas, %d verificaciones, %d fallos" % [_captures,checks,failures])
	quit(0 if failures == 0 else 1)


func _capture_site(phase: int, name: StringName) -> void:
	var id := "world_03_level_%02d" % phase
	var scratch := "user://ruinas-v2-route-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	main = (load(ForestAdventureCatalog.scene_for(id, LevelProgress.new(scratch))) as PackedScene).instantiate()
	main.collection_progress = CollectionProgress.new(scratch + ".collection")
	root.add_child(main)
	current_scene = main
	main.progress = LevelProgress.new(scratch)
	stage = main.stage
	hero = main.player
	await _configure_controls()
	_observe = true
	await step(300)
	_site = _variation_site(name)
	if not check(not _site.is_empty(), "Maniobra física instalada: %s" % name):
		_observe = false
		await _release_site()
		return
	_transport = null
	for candidate in stage.moving_platforms:
		if candidate.definition.platform_id == _site.moving_id:
			_transport = candidate
	# La posición inicial se toma del suelo auténtico, ANTES de subir.
	hero.respawn(Vector2(STARTS[name],585.0))
	await step(20)
	if check(hero.is_on_floor() and absf(hero.position.y - 600.0) < 5.0 and hero.health == 3,
		"%s inicio en firme con tres corazones" % name):
		ruins_alternate = name in [&"patio_hundido", &"cantera_doble"]
		var crossed := await _solve_variation(name, _transport)
		check(crossed and not hero.dead and _only_touch and _masks_intact and _max_immunity <= hero.tuning.invulnerability_seconds + .01,
			"%s salida por gestos y física, fauna activa. Salud %d/3, eventos %d" % [name,hero.health,_events])
		for expected: String in SHOTS[name]:
			check(_shots.has(expected), "Fotograma de estado físico %s" % expected)
	_observe = false
	_site = {}
	await _release_site()
	for suffix in ["", ".bak", ".tmp", ".new", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)


func _solve_variation(id: StringName, platform: ForestMovingPlatform = null) -> bool:
	if not _full:
		return await super._solve_variation(id, platform)
	_site = _variation_site(id)
	_transport = platform
	var crossed := await super._solve_variation(id, platform)
	var expected: Array = (FULL_ALTERNATE if ruins_alternate else FULL_PRINCIPAL)[id]
	for label: String in expected:
		check(_shots.has(label), "Fotograma del viaje continuo: %s" % label)
	_site = {}
	_transport = null
	return crossed


func _release_site() -> void:
	_input_clear()
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	main.process_mode = Node.PROCESS_MODE_DISABLED
	current_scene = null
	main.queue_free()
	await process_frame
	await physics_frame


func step(count: int) -> void:
	for i in count:
		await super.step(1)
		if _site.is_empty() or not is_instance_valid(hero) or hero.dead:
			continue
		var at := hero.position
		var floor := hero.is_on_floor()
		match StringName(_site.id):
			&"vigia":
				if floor and absf(at.y-370)<4 and at.x>=17260 and at.x<=17480:
					await _capture("3-1-vigia-corona", "pie sobre corona de piedra, ascenso desde suelo", true)
				if _full and floor and hero.crouching and absf(at.y-600)<4 and at.x>=17300 and at.x<=17480:
					await _capture("3-1-vigia-agachado", "corre por debajo del pórtico físico", true)
			&"patio_hundido":
				if floor and absf(at.y-688)<4 and at.x>=33330 and at.x<=33630:
					await _capture("3-1-patio-fondo", "pie sobre fondo hundido, cornisas de rescate", true)
				if _full and floor and absf(at.y-458)<4 and at.x>=33330 and at.x<=33520:
					await _capture("3-1-patio-cornisa", "cornisa del patio, con fondo recuperable", true)
			&"cantera_doble":
				if is_instance_valid(_transport) and _transport.carries(hero) and at.x>17280 and at.x<17500:
					await _capture("3-2-cantera-transporte", "Diego viaja con contacto físico, opción baja", true)
				if _full and floor and absf(at.y-418)<4 and at.x>=17450 and at.x<=17550:
					await _capture("3-2-cantera-superior", "ruta alta voluntaria sobre la cantera", true)
			&"contrafuerte":
				var trap:Node2D = stage.get_meta(&"ruins_pendulum_trap",null)
				if is_instance_valid(trap) and floor and absf(at.y-446)<4 and at.x>=40000 and at.x<40048 and int(trap.get("state")) == 1 and float(trap.get("elapsed")) > .65:
					await _capture("3-2-pesa-aviso-borde", "pesa activa, borde seguro alcanzado por salto", true)
				if at.x>=40150 and at.x<=40215 and at.y<390 and stage.collectibles.any(func(item):return item.position == _site.crystal_reward and item.taken):
					await _capture("3-2-cristal-recogido", "salto voluntario después del barrido y cristal recogido", true)
				if _full and ruins_alternate and at.y>=520.0 and at.x>=40055 and at.x<=40205 and is_instance_valid(trap):
					await _capture("3-2-contrafuerte-bajo", "paso a cota inferior, fuera del barrido de la pesa", true)
			&"gradas_del_templo":
				if floor and absf(at.y-355)<4 and at.x>=23780 and at.x<23950:
					await _capture("3-3-gradas-cima", "pie sobre tercera grada y descenso visible", true)
				if _full and ruins_alternate and floor and absf(at.y-505)<4 and at.x>=23650 and at.x<=23735:
					await _capture("3-3-gradas-recuperacion", "apoyo intermedio tras descenso, volver a subir", true)
			&"losa_ascendente":
				if is_instance_valid(_transport) and _transport.carries(hero) and at.x>39450 and at.x<39620:
					await _capture("3-3-losa-viaje-fisico", "cubierta diagonal con contacto, no colocando a Diego", true)
				if _full and ruins_alternate and is_instance_valid(_transport) and _transport.carries(hero) and hero.crouching:
					await _capture("3-3-losa-frenada", "Diego agachado frena el transporte real", true)
				if floor and absf(at.y-235)<4 and at.x>=40145 and at.x<40265:
					await _capture("3-3-percha-cristal", "apoyo alto real tras doble salto", true)


func _capture(label:String, state:String, valid:bool) -> void:
	if _shots.has(label):
		return
	if not check(valid and not hero.dead and hero.collision_mask == 5 and hero.foot_sensor.collision_mask == 64
		and stage.enemies.all(func(enemy):return not is_instance_valid(enemy) or enemy.is_physics_processing()) and _only_touch
		and hero.invulnerability <= hero.tuning.invulnerability_seconds + .01,
		label + ": cámara, física y fauna activa"):
		return
	var prior_rendering := RenderingServer.render_loop_enabled
	RenderingServer.render_loop_enabled = true
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var result := image.save_png(_out.path_join(label + ".png"))
	RenderingServer.render_loop_enabled = prior_rendering
	if check(result == OK, label + ": framebuffer capturado"):
		_shots[label] = state
		_captures += 1
		print("CAPTURA ", label, " · ", state, " · pie=",hero.position," salud=",hero.health,"/3")
