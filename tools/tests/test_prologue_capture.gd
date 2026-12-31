extends SceneTree
## Verifica el director visual con la escena real que va a alojarlo. La
## prueba posiciona a Diego en el claro para no repetir el recorrido previo.
const CAPTURE := preload("res://game/features/story/prologue_capture.gd")
const PROLOGUE := preload("res://game/boot/tuti_prologue.tscn")
const ROUTE := preload("res://game/features/story/prologue_route.gd")
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
const GUARD := preload("res://game/features/bosses/guardian_actor.gd")
const PROBES := preload("res://tools/tests/test_guardian_stride.gd").PROBES
var hz := 60
var units := 0
var ticks := 0
var observe_tow := false
var movement: Dictionary = {}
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
	hz = 30 if "--hz=30" in OS.get_cmdline_user_args() else 60
	Engine.physics_ticks_per_second = hz
	var mobile := OS.get_environment("SUPER_DIEGO_CAPTURE_ASPECT") == "mobile"
	var narrow := OS.get_environment("SUPER_DIEGO_CAPTURE_ASPECT") == "4:3"
	root.size = Vector2i(960,720) if narrow else Vector2i(1280,720)
	root.content_scale_size = root.size
	if mobile: root.size = Vector2i(640,360) # misma cámara lógica en una pantalla compacta
	print("CAPTURE settings: Hz=",hz," window=",root.size," logical=",root.content_scale_size)
	var game: Node2D = PROLOGUE.instantiate()
	game.story_path = "user://capture-story-fixture-%d.cfg"%OS.get_process_id()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.hero.controls.enabled = false
	game.touch.hide()
	var origin := Vector2(ROUTE.CLEARING_X, ROUTE.height_at(ROUTE.CLEARING_X))
	game.hero.global_position = origin
	game.tuti.global_position = origin + Vector2(92,0)
	for i: int in 3: game._route.light(i)
	game.lit_count = 3
	game._update_counter()
	game.phase = game.Beat.CALDERON
	game._dialogue.reset()
	game._banner.panel.hide()
	game._tuti_contact.hide()
	var director: CAPTURE = game._capture
	director.cue.connect(func(title: String, _line: String): heard.append(title))
	director.finished.connect(func(): ended += 1)
	_check(director.guardians.is_empty() and not director._built,"Sin elenco ni atlas instanciados antes del secuestro")
	director.start(origin, game.tuti)
	_check(director.active and director.guardians.size() == 8 and director.calderon == director.guardians[7],
		"El director crea los ocho guardianes originales")
	var identities: Dictionary = {}
	for actor: Node2D in director.guardians:
		identities[actor.name] = actor.get_child_count()
		var i: int = director.guardians.find(actor)
		var a := actor as GUARD
		var id: String = director.ROSTER[i].id
		_check(a!=null and a.guardian_id==id and a.sprite.texture.resource_path==
			"res://game/assets/textures/characters/%s/acting_v002.png"%id and
			not a.sprite.visible and a.rig.actor._mesh.visible and a.rig.actor.profile.joints.size()>=9,
			"%s: atlas, malla y articulación real de su arena, sin dibujo viejo superpuesto"%actor.name)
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
	var visible_at_stop := true
	for a: GUARD in director.guardians:
		var r := a.get_global_transform_with_canvas()*a.visual_bounds_local()
		var visible := r.intersection(root.get_visible_rect())
		if visible.get_area() < 0.99*r.get_area():
			print("Encuadre: ",a.name," visible=",visible.get_area()/r.get_area()," bounds=",r," viewport=",root.get_visible_rect())
			visible_at_stop = false
	_check(visible_at_stop,"Los ocho se reconocen al cerrarse el cerco en este encuadre")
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
	observe_tow = true
	await _advance(director, 75)
	observe_tow = false
	for i: int in director.guardians.size():
		var a: GUARD = director.guardians[i]
		var stats: Dictionary = movement[a.guardian_id]
		var air := a.guardian_id in ["amatista","alisol"]
		_check(stats.solid and stats.floor_error<0.20 and stats.grip.size.length()>0.65,
			"%s: %s, cabo en tejido opaco y extremo articulado (%.2f px)" %
			[a.name, "vuela sobre el camino" if air else "pisa el terreno", stats.grip.size.length()])
		_check(stats.strength>.40 and stats.limb.size.length()>(1.05 if air else 0.7)
			and stats.other.size.length()>(1.05 if air else 0.7),
			"%s: %s se alternan sin mover artificialmente la raíz (%.2f/%.2f px)" %
			[a.name,"alas y puntas" if air else "dos apoyos",stats.limb.size.length(),stats.other.size.length()])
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
	game.phase = game.Beat.CALDERON
	game._card.hide()
	game._settings.menu_reduced_motion = true
	game._dialogue.reset()
	director.start(origin, game.tuti, true)
	await _advance(director, 250)
	var paused_time: float = director.elapsed
	director.hide()
	director.tick(0.5)
	director.show()
	paused = true
	director.tick(0.5)
	paused = false
	_check(director.elapsed==paused_time,"Oculto y en pausa, sin avanzar discurso, piernas ni cabos")
	await _advance(director, 130)
	await _capture("05-movimiento-reducido")
	await _advance(director, 290)
	_check(ended == 2 and director.cage.rotation == 0.0 and heard.size() == 6 and
		director.guardians.size() == 8, "Movimiento reducido y rejugar conservan el cierre legible sin duplicar actores")
	await CLEAN.flush(self)
	if FileAccess.file_exists(game.story_path): DirAccess.remove_absolute(game.story_path)
	game.queue_free()
	await process_frame
	print("CAPTURA DE TUTI: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _advance(director: CAPTURE, frames: int) -> void:
	# Los horarios históricos están escritos en unidades de 1/60. Un único
	# acumulador mantiene la misma duración con pasos verdaderos de 1/30.
	units += frames
	while ticks*60 < units*hz:
		ticks += 1
		director.get_parent()._physics_process(1.0/float(hz))
		if observe_tow: _sample_rigs(director)
		if ticks % max(1,hz/2) == 0: await process_frame


func _sample_rigs(director: CAPTURE) -> void:
	for i: int in director.guardians.size():
		var a: GUARD = director.guardians[i]
		var info: Dictionary = director.ROSTER[i]
		var id := a.guardian_id
		var flying := id in ["amatista","alisol"]
		var j: int = info.grip
		var z: Vector4 = a.rig.actor.profile.joints[j].zone
		var grip: Vector2 = a.to_local(director.to_global(director.rope_grip(i)))
		var feet: Array = PROBES[id]
		var first: Vector2 = feet[1]
		var second: Vector2 = feet[2]
		if flying:
			var wing: Vector4 = a.rig.actor.profile.joints[0].zone
			var tip: Vector4 = a.rig.actor.profile.joints[1].zone
			first = Vector2(wing.x,wing.y)*256.0
			second = Vector2(tip.x,tip.y)*256.0
		first = a.rig.painted_point(first)
		second = a.rig.painted_point(second)
		if not movement.has(id):
			var image := a.sprite.texture.get_image()
			if image!=null and image.is_compressed(): image.decompress()
			var solid := image!=null and not image.is_empty() and image.get_pixel(a.rig.frame*256+roundi(z.x*256.0),roundi(z.y*256.0)).a>.65
			movement[id]={"solid":solid,"grip":Rect2(grip,Vector2.ZERO),"limb":Rect2(first,Vector2.ZERO),
				"other":Rect2(second,Vector2.ZERO),"floor_error":0.0,"strength":0.0}
		var d: Dictionary = movement[id]
		d.grip = d.grip.expand(grip)
		d.limb = d.limb.expand(first)
		d.other = d.other.expand(second)
		var clearance := ROUTE.height_at(a.global_position.x)-a.global_position.y
		var error := absf(clearance) if not flying else maxf(0.0,140.0-clearance)
		d.floor_error = maxf(d.floor_error,error)
		d.strength = maxf(d.strength,a.rig.stride.airborne if flying else a.rig.stride.drive)


func _capture(name: String) -> void:
	if directory.is_empty() or DisplayServer.get_name() == "headless":
		return
	await process_frame
	RenderingServer.force_draw()
	var filename := directory.path_join(name + ".png")
	root.get_texture().get_image().save_png(filename)
