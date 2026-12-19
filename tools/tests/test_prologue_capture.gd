extends SceneTree
## Verifica el director visual con la escena real que va a alojarlo. La
## prueba posiciona a Diego en el claro para no repetir el recorrido previo.
const CAPTURE := preload("res://game/features/story/prologue_capture.gd")
const PROLOGUE := preload("res://game/boot/tuti_prologue.tscn")
const ROUTE := preload("res://game/features/story/prologue_route.gd")
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var heard: Array[String] = []
var ended := 0
var directory: String


func _initialize() -> void:
	_run.call_deferred()


func _check(expect: bool, words: String) -> void:
	checks += 1
	failures += int(not expect)
	print("%s %s" % ["OK" if expect else "FALLO", words])


func _run() -> void:
	directory = OS.get_environment("SUPER_DIEGO_CAPTURE_VISUAL")
	var narrow := OS.get_environment("SUPER_DIEGO_CAPTURE_ASPECT") == "4:3"
	root.size = Vector2i(960,720) if narrow else Vector2i(1280,720)
	root.content_scale_size = root.size
	var game: Node2D = PROLOGUE.instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.hero.controls.enabled = false
	game.touch.hide()
	var origin := Vector2(ROUTE.CLEARING_X, ROUTE.height_at(ROUTE.CLEARING_X))
	game.hero.global_position = origin
	game.tuti.global_position = origin + Vector2(92,0)
	var offset := 334.0 if narrow else 282.0
	game._camera.position = Vector2(origin.x + offset, 356)
	game._background.camera_x = game._camera.position.x
	for i: int in 3:
		game._route.light(i)
	var director := CAPTURE.new()
	game.add_child(director)
	director.cue.connect(func(title: String, line: String):
		heard.append(title)
		game._banner.display(title, line, -1.0))
	director.finished.connect(func(): ended += 1)
	director.start(origin, game.tuti)
	_check(director.active and director.guardians.size() == 8 and director.calderon == director.guardians[7],
		"El director crea los ocho guardianes originales")
	var identities: Dictionary = {}
	for actor: Node2D in director.guardians:
		identities[actor.name] = actor.get_child_count()
	_check(identities.size() == 8 and identities.has(&"Nudor") and identities.has(&"Corazán") and identities.has(&"Alisol"),
		"Cada guardián tiene identidad y visual físico en escena")
	_check(director.door_gap == 1.0 and game.tuti.global_position.distance_to(director.cage.global_position) > 220.0,
		"Tuti empieza fuera de la jaula y la puerta está abierta")
	await _advance(director, 77)
	_check(game.tuti.global_position.x < origin.x + 82.0 and director.door_gap == 1.0,
		"Tuti intenta volver hacia Diego antes de que le cierren el paso")
	await _advance(director, 58)
	_check(game.tuti.global_position.x > director.guardians[0].global_position.x and
		game.tuti.global_position.x > director.guardians[5].global_position.x,
		"Nudor y Manglón quedan entre Tuti y Diego cuando ella retrocede")
	_check(director.door_gap == 1.0 and heard == ["Calderón"], "La jaula llega abierta con el primer aviso")
	await _capture("01-llega-la-jaula")
	await _advance(director, 73)
	_check(director.door_gap > 0.0 and director.door_gap < 1.0 and director.tow_progress == 0.0,
		"La puerta gira y se cierra sin arrastrar todavía la jaula")
	_check(absf(game.tuti.global_position.x - director.cage.global_position.x) < 10.0,
		"Tuti cruza el umbral antes de que la puerta termine de cerrar")
	await _capture("02-se-cierra")
	await _advance(director, 38)
	_check(director.door_gap == 0.0 and heard == ["Calderón","Diego"] and director.tow_progress == 0.0,
		"La puerta se cierra antes de la súplica y el transporte")
	await _advance(director, 86)
	_check(director.tow_progress > 0.0 and director.cage.position.y < -27.0,
		"Los ocho levantan el armazón y salen en formación")
	var carried_x := director.cage.global_position.x
	var formation := PackedFloat32Array()
	for actor: Node2D in director.guardians:
		formation.append(actor.global_position.x)
	_check(game.tuti.global_position.distance_to(director.cage.to_global(Vector2(-6,-21))) < 0.5,
		"Tuti y la jaula forman una carga que se mueve junta")
	await _capture("03-se-la-llevan")
	await _advance(director, 75)
	for i: int in director.guardians.size():
		var actor: Node2D = director.guardians[i]
		var same_tow := absf(actor.global_position.x - formation[i] - (director.cage.global_position.x - carried_x)) < 0.5
		_check(same_tow, "%s avanza con la carga, no queda de espectador" % actor.name)
	_check(heard == ["Calderón","Diego","Abuela Tuti"] and ended == 0,
		"Los tres diálogos llegan en orden y dejan tiempo de lectura")
	await _capture("04-la-pista-de-tuti")
	await _advance(director, 270)
	_check(ended == 1 and not director.active and director.tow_progress == 1.0 and director.door_gap == 0.0,
		"Desenlace único tras salir con la jaula cerrada")
	director.tick(20.0)
	_check(ended == 1 and heard.size() == 3, "No se repiten ni las voces ni el desenlace")
	game.tuti.global_position = origin + Vector2(92,0.0)
	director.start(origin, game.tuti, true)
	await _advance(director, 670)
	_check(ended == 2 and director.cage.rotation == 0.0 and heard.size() == 6 and
		director.guardians.size() == 8, "Movimiento reducido y rejugar conservan el cierre legible sin duplicar actores")
	await CLEAN.flush(self)
	game.queue_free()
	await process_frame
	print("CAPTURA DE TUTI: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _advance(director: Node2D, frames: int) -> void:
	for i: int in frames:
		director.tick(1.0/60)
		if i % 36 == 0:
			await process_frame


func _capture(name: String) -> void:
	if directory.is_empty() or DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var filename := directory.path_join(name + ".png")
	root.get_texture().get_image().save_png(filename)
