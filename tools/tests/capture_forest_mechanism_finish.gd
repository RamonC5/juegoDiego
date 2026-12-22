extends SceneTree
# Capturas de momentos controlados en escenas reales; no recorrido completo.
const STORY := preload("res://game/features/story/campaign_story.gd")
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
var output_dir: String
var main: Node2D
var stage: ForestStage
var hero: DiegoPlayer
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func tick(count: int) -> void:
	for i in count:
		await physics_frame

func shot(target: ForestThrowTarget, side: float) -> void:
	# La diana recibe el barrido del lanzable real desde ambos lados. Colocación
	# local del puesto/actor solo para fotografiar, no es la prueba de recorrido.
	var pine := ThrowableObject.new()
	pine.definition = ThrowableCatalog.DEFINITIONS[2]
	stage.add_child(pine)
	var hand := Marker2D.new()
	stage.add_child(hand)
	hand.global_position = target.global_position + Vector2(side * 140.0, 0)
	pine.pick_up(hand)
	pine.release(-side, Vector2(0, 800))
	for i in 36:
		await physics_frame
		if not target.active:
			break
	if target.active:
		failures += 1
		push_error("No hubo impacto real para " + str(target.definition.mechanism_id))
	pine.queue_free()
	hand.queue_free()

func target_for(id: StringName) -> ForestThrowTarget:
	for t in stage.throw_targets:
		if t.definition.mechanism_id == id:
			return t
	return null

func save_frame(label: String) -> void:
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if frame == null or frame.save_jpg(output_dir.path_join(label + ".jpg"), 0.92) != OK:
		failures += 1
		push_error("No se guardó " + label)
	else:
		print("CAPTURA ", label)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	output_dir = "user://bosque-mecanismos" if args.is_empty() else args[0]
	root.size = Vector2i(1280,720) if args.size() < 2 else Vector2i(1200,540)
	root.content_scale_size = root.size
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	STORY.introduction_seen = true
	var scratch := "user://mecanismos-captura-%d" % OS.get_process_id()
	for phase in range(1,4):
		main = load(ForestAdventureCatalog.scene_for("world_01_level_%02d" % phase, LevelProgress.new(scratch + ".p"))).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".c")
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = main.player
		main.settings.show_touch = true
		main.settings.menu_reduced_motion = false
		main._apply_settings()
		main.touch.refresh()
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		var bridge := stage.bridges[0]
		var target := target_for(bridge.definition.mechanism_id)
		hero.respawn(bridge.position - Vector2(125.0,0))
		await tick(300)
		await save_frame("1-%d-puente-cerrado" % phase)
		await shot(target, -1.0)
		await tick(3)
		await save_frame("1-%d-impacto" % phase)
		await tick(12)
		await save_frame("1-%d-puente-en-apertura" % phase)
		await tick(18)
		await save_frame("1-%d-diana-disipacion" % phase)
		await tick(27)
		await save_frame("1-%d-puente-abierto" % phase)
		var gate: ForestRootGate
		for candidate in stage.root_gates:
			if not candidate.has_meta(&"forest_rhythm_passage") and candidate.definition.stations.size() == 2:
				gate = candidate
				break
		hero.respawn(gate.position - Vector2(150.0,0))
		await tick(90)
		await save_frame("1-%d-porton-cerrado" % phase)
		# La captura se encuadra en la barrera, a distancia de las dianas elevadas.
		# Las pruebas de interacción y recorrido resuelven esos blancos físicamente.
		for index in gate.definition.stations.size():
			var id := gate.definition.stations[index].mechanism_id
			var station := target_for(id)
			stage._on_mechanism_activated(id)
			station.restore_activated()
			await tick(4)
			await save_frame("1-%d-porton-marca-%d" % [phase,index+1])
			if index == 0:
				await tick(13)
				await save_frame("1-%d-porton-un-amarre" % phase)
		await tick(4)
		await save_frame("1-%d-porton-despega" % phase)
		await tick(6)
		await save_frame("1-%d-porton-retirada" % phase)
		await tick(40)
		await save_frame("1-%d-porton-abierto" % phase)
		if phase == 3:
			for low in stage.root_gates:
				if low.definition.gate_id != &"raices_porton_03":
					continue
				hero.respawn(low.position - Vector2(130,0))
				await tick(60)
				await save_frame("1-3-porton-bajo")
				for station in low.definition.stations:
					stage._on_mechanism_activated(station.mechanism_id)
					target_for(station.mechanism_id).restore_activated()
				await tick(12)
				await save_frame("1-3-porton-bajo-retirada")
				await tick(28)
				await save_frame("1-3-porton-bajo-abierto")
				break
		await CLEAN.flush(self)
		main.queue_free()
		await tick(4)
	await CLEAN.flush(self)
	print("CAPTURAS MECANISMOS: %d fallos." % failures)
	quit(failures > 0)
