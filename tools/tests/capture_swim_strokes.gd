extends SceneTree
## Secuencia de un ciclo de nado en la aventura real, sin cámara simulada.
## Ejecutar con renderizador Compatibility y servidor de pantalla.

const AUDIO_CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var output := "res://art/characters/diego/swim_preview"
var main: Node2D
var hero: DiegoPlayer
var failures: int


func _initialize() -> void:
	_run.call_deferred()


func _frames(count: int) -> void:
	for _index in count:
		await physics_frame
		if is_instance_valid(main):
			main._camera.position = hero.position + Vector2(0, -58)
			main._camera.force_update_scroll()
		await process_frame
	await RenderingServer.frame_post_draw


func _save(name: String, clip := false) -> void:
	var at := "%s/%s.png" % [output, name]
	var frame := root.get_texture().get_image()
	if clip and frame != null:
		var region := Rect2i(Vector2i(frame.get_size() / 2) - Vector2i(190, 130), Vector2i(380, 260))
		frame = frame.get_region(region)
	if frame == null or frame.save_png(at) != OK:
		failures += 1
		push_error("No se pudo guardar " + at)
	else:
		print("CAPTURA NATACIÓN ", at)


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("La secuencia de nado requiere un renderizador")
		quit(1)
		return
	if not OS.get_environment("SUPER_DIEGO_SWIM_PREVIEW_DIR").is_empty():
		output = OS.get_environment("SUPER_DIEGO_SWIM_PREVIEW_DIR")
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	var storage := "user://swim-capture-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(storage)
	for suffix in ["level_01", "level_02", "level_03", "boss"]:
		progress.record_completion("world_01_" + suffix, {})
	var resource := ForestAdventureCatalog.scene_for("world_02_level_01", progress)
	main = (load(resource) as PackedScene).instantiate()
	main.collection_progress = CollectionProgress.new(storage + ".collection")
	root.add_child(main)
	current_scene = main
	hero = main.player
	await _frames(3)
	var stage := main.stage as CoralStage
	var ocean: CoralWater = stage.dive_waters.filter(func(water: CoralWater) -> bool: return water.sealed).front()
	var at := ocean.position + Vector2(385, 340)
	DirAccess.make_dir_recursive_absolute(output)
	main.set_process(false)
	main._camera.zoom = Vector2(2.4, 2.4)
	hero.respawn(at)
	await _frames(3)
	hero.controls.set_virtual_swim_direction(Vector2.RIGHT)
	await _frames(24)
	if not hero.controls.swimming or hero.facing_node.transform.basis_xform(Vector2.UP).normalized().dot(Vector2.RIGHT) < 0.99:
		push_error("La secuencia debe mostrar nado horizontal y no flotación")
		quit(1)
		return
	if OS.get_environment("SUPER_DIEGO_SWIM_CYCLE") == "1":
		# Dos ciclos desde el juego a 20 imágenes por segundo de animación.
		for index in 35:
			_save("ciclo_%03d" % index, true)
			await _frames(3)
		hero.controls.set_virtual_swim_direction(Vector2.ZERO)
		for index in 16:
			_save("planeo_%03d" % index, true)
			await _frames(3)
	else:
		for index in 8:
			_save("brazada_%d" % (index + 1))
			await _frames(6)
	hero.respawn(at)
	await _frames(3)
	hero.controls.set_virtual_swim_direction(Vector2(-0.75, 0.66))
	await _frames(23)
	_save("buceo_diagonal")
	var item := ThrowableObject.new()
	stage.add_child(item)
	hero.held_object = item
	item.pick_up(hero.hand)
	hero.controls.set_virtual_swim_direction(Vector2.LEFT)
	await _frames(15)
	_save("con_objeto")
	hero.respawn(stage.respawn_position)
	await _frames(3)
	_save("seco")
	main.queue_free()
	main = null
	await _frames(2)
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak"]:
		if FileAccess.file_exists(storage + suffix):
			DirAccess.remove_absolute(storage + suffix)
	await AUDIO_CLEANUP.flush(self)
	quit(0 if failures == 0 else 1)
