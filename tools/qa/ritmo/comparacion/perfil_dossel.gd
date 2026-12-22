extends "res://tools/tests/capture_revision_diego.gd"
## Contraste diagnóstico del coste en el mismo encuadre 1-3 del perfil A/B/A.
## Oculta únicamente los CanvasItem de la adición DOSSEL, con sus cuerpos
## habilitados, sin mover a Diego ni adjudicar FPS de móvil. No se exporta.

const LOOK := Vector2(12090.0, 506.0)


func _run() -> void:
	if _forced_clock_requested() or DisplayServer.get_name() == "headless":
		push_error("El diagnóstico del dosel requiere render de reloj real, no headless ni fixed-fps.")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		quit(2)
		return
	out = args[0]
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out)) != OK:
		quit(2)
		return
	results = FileAccess.open(out.path_join("dossel.jsonl"), FileAccess.WRITE)
	if results == null:
		quit(2)
		return
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	seed(REPEATABLE_SEED)
	var progress := LevelProgress.new("user://diagnostico-dosel-%d" % OS.get_process_id())
	var path := ForestAdventureCatalog.scene_for("world_01_level_03", progress)
	var start := Time.get_ticks_usec()
	var pack := load(path) as PackedScene
	if pack == null:
		quit(2)
		return
	var scene := pack.instantiate() as Node2D
	var book := CollectionProgress.new("user://progreso-diagnostico-dosel-%d" % OS.get_process_id())
	book.collected["world_01_level_01/leaf/310/551"] = {"level":"world_01_level_01","kind":"leaf"}
	scene.collection_progress = book
	root.add_child(scene)
	current_scene = scene
	await RenderingServer.frame_post_draw
	var first_frame := (Time.get_ticks_usec() - start) / 1000.0
	var stage := scene.stage as ForestStage
	var hero := scene.player as DiegoPlayer
	scene.settings.show_touch = true
	scene.settings.menu_reduced_motion = false
	scene._apply_settings()
	scene.touch.refresh()
	hero.set_physics_process(false)
	_place(hero, LOOK)
	var opening := stage.get_node_or_null("TutiStoryTrail")
	if is_instance_valid(opening):
		opening.set_physics_process(false)
		opening.get("_banner").hide()
	var variant := OS.get_environment("RITMO_DOSSEL_MODE") == "candidato"
	var dosel: CanvasItem = null
	if stage.has_meta(&"forest_rhythm_passage"):
		dosel = stage.get_meta(&"forest_rhythm_passage") as CanvasItem
	if variant and (not is_instance_valid(dosel) or not str(dosel.name).ends_with("raices_porton_02")):
		push_error("No se identificó el runtime DOSSEL del candidato.")
		quit(2)
		return
	if not variant and is_instance_valid(dosel):
		push_error("La referencia no debe contener el DOSSEL nuevo.")
		quit(2)
		return
	var physical_before := _hit_state(dosel)
	var bools: Array = [true, false, true, false, true] if variant else [true, true]
	var id := stage.DEFINITION.level_id
	for i in bools.size():
		var state := "referencia"
		if variant:
			dosel.visible = bools[i]
			state = "visible" if bools[i] else "oculto"
		for f in WARMUP_FRAMES:
			await RenderingServer.frame_post_draw
		if _hit_state(dosel) != physical_before:
			push_error("Se modificó estado físico al alternar presentación.")
			failed += 1
			break
		await _profile(scene, "%s/%s-%02d" % [id,state,i+1], first_frame, hero.position)
		results.flush()
		if _hit_state(dosel) != physical_before:
			push_error("Se modificó estado físico durante el perfil visual.")
			failed += 1
			break
	if variant:
		dosel.show()
	print("ESTADO DE COLISIÓN DOSSEL ", JSON.stringify(physical_before))
	scene.queue_free()
	await process_frame
	await CLEANUP.flush(self)
	results.close()
	print("DOSSEL REAL: %d perfiles, %d fallos." % [profiled,failed])
	quit(int(failed > 0))


func _hit_state(node: CanvasItem) -> Dictionary:
	if not is_instance_valid(node):
		return {}
	var out_shapes := {}
	for key: String in ["obstacle", "recovery"]:
		var body := node.get(key) as CollisionObject2D
		if not is_instance_valid(body):
			continue
		var shapes := []
		for child in body.get_children():
			var shape := child as CollisionShape2D
			if shape != null:
				shapes.append({"pos":[shape.global_position.x,shape.global_position.y],
					"disabled":shape.disabled,"one_way":shape.one_way_collision})
		out_shapes[key] = {"layer":body.collision_layer,"mask":body.collision_mask,"shapes":shapes}
	return out_shapes
