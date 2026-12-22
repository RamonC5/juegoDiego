extends SceneTree
## Capturas reproducibles de escenas reales. Apertura normal por catálogo;
## se coloca a Diego en un apoyo existente antes de cada encuentro y se
## observa sin simular ataque ni cambiar escala. El guion funciona también
## sobre la referencia anterior al nuevo perfil.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const EXAMPLES := [
	[1, 1010.0, "lenguin", 850.0, 600.0, "1-1-lenguin-pequeno"],
	[1, 8640.0, "lenguin", 8510.0, 600.0, "1-1-lenguin-mediano"],
	[1, 16640.0, "velaluz", 16460.0, 600.0, "1-1-velaluz"],
	[1, 9430.0, "bananeco", 9140.0, 515.0, "1-1-bananeco"],
	[2, 21100.0, "avellanin", 20930.0, 600.0, "1-2-avellanin"],
	[2, 46530.0, "bananeco", 46320.0, 515.0, "1-2-bananeco"],
	[3, 29360.0, "trompiz", 29185.0, 600.0, "1-3-trompiz-normal"],
	[3, 32695.0, "trompiz", 32415.0, 600.0, "1-3-trompiz-gigante"],
]
var destination: String
var scratch: String
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		push_error("Indicar directorio de capturas; usar Godot Compatibility con pantalla.")
		quit(1)
		return
	destination = ProjectSettings.globalize_path(args[0])
	DirAccess.make_dir_recursive_absolute(destination)
	root.size = Vector2i(960, 540)
	root.content_scale_size = Vector2i(1280, 720)
	scratch = "user://bosque-tamano-capturas-%d" % OS.get_process_id()
	for sample in EXAMPLES:
		await _example(sample)
	await CLEANUP.flush(self)
	for ext in [".p", ".c", ".p.bak", ".c.bak", ".p.tmp", ".c.tmp"]:
		if FileAccess.file_exists(scratch + ext):
			DirAccess.remove_absolute(scratch + ext)
	print("CAPTURAS DE FAUNA: %d comparables; %d fallos." % [EXAMPLES.size(), failed])
	quit(int(failed > 0))


func _example(sample: Array) -> void:
	var phase: int = sample[0]
	var scene := ForestAdventureCatalog.scene_for("world_01_level_%02d" % phase, LevelProgress.new(scratch + ".p"))
	var m := (load(scene) as PackedScene).instantiate()
	m.collection_progress = CollectionProgress.new(scratch + ".c")
	root.add_child(m)
	current_scene = m
	for t in 8:
		await physics_frame
	var hero: DiegoPlayer = m.player
	var stage: ForestStage = m.stage
	# La historia mantiene sus reglas; utilizar su acción normal de omitir
	# para que el secuestro decorativo no parezca otra talla de fauna.
	var story := stage.get_node_or_null("TutiStoryTrail")
	if is_instance_valid(story) and bool(story.get("opening")):
		story.call("skip_opening")
	var selected: BiomeEnemy
	for e in stage.enemies:
		if e is BiomeEnemy and e.kind == String(sample[2]) and absf(e._home.x - float(sample[1])) < 2.0:
			selected = e
			break
	if not is_instance_valid(selected):
		push_error("No existe la plaza %s." % sample[5])
		failed += 1
	else:
		hero.controls.clear_virtual()
		hero.respawn(Vector2(sample[3], sample[4]))
		hero.invulnerability = 0.0
		hero.health = 3
		# La cámara encuadra por su propia lógica. Esperar que el encuentro
		# tenga la pose activa (sin manipular el reloj, colisión ni aviso).
		for i in 180:
			await physics_frame
			if hero.dead or hero.health < 3:
				break
			if selected.entrance_ready and i > 6 and selected.action == BiomeEnemy.Action.TELL \
					and selected.remaining < selected.duration * 0.68:
				break
			if i > 92 and selected.entrance_ready and selected.action == BiomeEnemy.Action.ROAM:
				break
		await RenderingServer.frame_post_draw
		var screenshot := root.get_texture().get_image()
		if hero.dead or hero.health != 3 or screenshot == null or screenshot.save_jpg(destination.path_join(str(sample[5]) + ".jpg"), 0.88) != OK:
			push_error("No se pudo guardar la captura %s." % sample[5])
			failed += 1
		else:
			print("CAPTURA %s: altura %.1f, %s, estado=%d, entrada_lista=%s, hp=%d; enemigo=%s, Diego=%s" %
				[sample[5], selected._height, selected.kind, selected.action,
					selected.entrance_ready, hero.health, selected.position, hero.position])
	await CLEANUP.flush(self)
	current_scene = null
	m.queue_free()
	await process_frame
	await physics_frame
