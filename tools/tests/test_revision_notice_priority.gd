extends SceneTree
## The story and wardrobe notices must not fight for the same part of the view.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var _capture_dir := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_capture_dir = OS.get_environment("SUPER_DIEGO_NOTICE_CAPTURE")
	if not _capture_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(_capture_dir)
	var seq := 0
	for screen in [Vector2i(1280, 720), Vector2i(960, 450)]:
		root.size = screen
		root.content_scale_size = screen
		for world in [1, 4, 8]:
			seq += 1
			await _sample(world, seq)
	await CLEANUP.flush(self)
	print("AVISOS DE CAMPAÑA: %d comprobaciones, %d fallos." % [checks, failures])
	quit(int(failures > 0))


func _sample(world: int, seq: int) -> void:
	var id := "world_%02d_level_01" % world
	var storage := "user://notice-priority-%s-%d-%d" % [id, OS.get_process_id(), seq]
	var progress := LevelProgress.new(storage + ".progress")
	var path := ForestAdventureCatalog.scene_for(id, progress)
	var main: Node2D = (load(path) as PackedScene).instantiate()
	main.collection_progress = CollectionProgress.new(storage + ".collection")
	root.add_child(main)
	current_scene = main
	var stage: ForestStage = main.stage
	var hero: DiegoPlayer = main.player
	await _ticks(5)
	var trail: Node = stage.get_node_or_null("TutiStoryTrail")
	_check(trail != null, id + ": conserva la señal de Tuti")
	if trail == null:
		main.queue_free()
		await _ticks(4)
		return
	var banner: CanvasLayer = trail.get("_banner")
	var card: Panel = banner.get("panel")
	var reward: Button = main.get("_reward_toast")
	var goal_text: Label = main.get("_objective")
	var phase_text: Label = main.get("_hud_title")
	_check(phase_text.is_visible_in_tree() and not goal_text.is_visible_in_tree() and is_instance_valid(main.get("_phase_plate")),
		id + ": HUD sin objetivo imperativo y con placa del número de fase")
	# Enter from the actual spawn with movement. The campaign trail handles its
	# own trigger and text; no synthetic banner or paused camera is painted.
	hero.controls.set_virtual_axis(1.0)
	for tick in 95:
		await physics_frame
		if card.is_visible_in_tree() and (world != 1 or card.accessibility_name.begins_with("¡Calderón")
				or not bool(trail.get("opening"))):
			break
	hero.controls.clear_virtual()
	await _ticks(2)
	_check(card.is_visible_in_tree(), id + ": señal visible durante el juego")
	var intersects := card.get_global_rect().intersects(reward.get_global_rect())
	_check(not intersects or not reward.is_visible_in_tree(), id + ": no se superponen los avisos")
	if not _capture_dir.is_empty():
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		_check(frame != null and frame.save_jpg(_capture_dir.path_join("%s-%dx%d.jpg" % [id, root.size.x, root.size.y]), 0.82) == OK,
			id + ": captura en el punto de coincidencia")
		main.queue_free()
		await _ticks(4)
		return
	main.call_deferred("_toggle_pause")
	await process_frame
	await _ticks(4)
	_check(not card.is_visible_in_tree() and not reward.is_visible_in_tree(), id + ": pausa limpia ambos avisos")
	main.call_deferred("_resume")
	await process_frame
	await _ticks(4)
	_check(card.is_visible_in_tree() and (not reward.is_visible_in_tree() or not intersects), id + ": retoma solo la historia")
	for tick in 465:
		if not card.is_visible_in_tree():
			break
		await physics_frame
	await _ticks(4)
	_check(not card.is_visible_in_tree() and reward.is_visible_in_tree()
		and "primer pañuelo" in reward.accessibility_name, id + ": el aviso de colección reaparece sin perderse")
	banner.call("display", "Señal de Tuti", "Sigue los faroles.", 3.0)
	main.call("_on_reward_unlocked", "autumn_scarf")
	await _ticks(3)
	_check(card.is_visible_in_tree() and reward.is_visible_in_tree() and not card.get_global_rect().intersects(reward.get_global_rect())
		and "Pañuelo" in reward.accessibility_name, id + ": un premio real aparece en otro espacio sin tapar la historia")
	main.queue_free()
	paused = false
	await _ticks(4)


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("%s %s" % ["OK" if ok else "FALLO", label])
