extends SceneTree
## Dos ciclos y poses a escala de juego. Se congela toda la transformación global
## del cuerpo para que la diferencia de píxeles venga solo de las articulaciones.

const FOLDER := "res://art/characters/motion_preview"


func _initialize() -> void:
	_run.call_deferred()


func _pose(visuals: Array[EnemyVisual], sample: int) -> Image:
	for visual in visuals:
		visual.phase = TAU * float(sample % 12) / 12.0
		visual._gait = 1.0
		visual.advance(0.0, 90.0, not visual.profile.flying)
		visual.position = Vector2.ZERO
		visual.rotation = 0.0
		visual._mesh.scale = Vector2.ONE
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _count_delta(before: Image, after: Image, visual: EnemyVisual, pixel_step: int) -> int:
	var location: Vector2 = visual.get_parent().position
	var size := (visual.texture as AtlasTexture).region.size * visual.scale
	var lo: Vector2 = location - Vector2(size.x * 0.56, size.y * 1.07)
	var hi: Vector2 = location + Vector2(size.x * 0.56, size.y * 0.07)
	var count := 0
	for py in range(maxi(0, int(lo.y)), mini(before.get_height(), int(hi.y)), pixel_step):
		for px in range(maxi(0, int(lo.x)), mini(before.get_width(), int(hi.x)), pixel_step):
			var a := before.get_pixel(px, py)
			var b := after.get_pixel(px, py)
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.22:
				count += 1
	return count


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	var gallery: Node2D = load("res://game/features/enemies/enemy_gallery.tscn").instantiate()
	root.add_child(gallery)
	gallery.playing = false
	await process_frame
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var all_ids := EnemyMotionProfiles.IDS + EnemyMotionProfiles.NEW_IDS
	if gallery.visuals.size() != all_ids.size():
		push_error("La captura necesita los diez rasters")
		quit(1)
		return
	for frame in 24:
		var picture := await _pose(gallery.visuals, frame)
		if picture.save_png("%s/frame_%02d.png" % [FOLDER, frame]) != OK:
			push_error("No se pudo guardar la captura de animación")
			quit(1)
			return
	for visual: EnemyVisual in gallery.visuals:
		var size: Vector2 = (visual.texture as AtlasTexture).region.size
		var display_height := 76.0 if visual.profile.flying else 64.0
		visual.scale = Vector2.ONE * (display_height / size.y)
	var before := await _pose(gallery.visuals, 0)
	var max_deltas := PackedInt32Array()
	max_deltas.resize(all_ids.size())
	for frame in [3, 6, 9]:
		var picture := await _pose(gallery.visuals, frame)
		for index in gallery.visuals.size():
			max_deltas[index] = maxi(max_deltas[index], _count_delta(before, picture, gallery.visuals[index], 1))
		if picture.save_png("%s/movil_%02d.png" % [FOLDER, frame]) != OK:
			push_error("No se pudo guardar una pose a escala de juego")
			quit(1)
			return
	for index in all_ids.size():
		if max_deltas[index] < 12:
			push_error("%s no mueve suficientes píxeles a escala de juego: %d" % [all_ids[index], max_deltas[index]])
			quit(1)
			return
		print("MOVIMIENTO RASTER %s píxeles cambiados a escala de juego=%d" % [all_ids[index], max_deltas[index]])
	print("CAPTURA ANIMACIÓN: 24 fotogramas de galería, dos ciclos, y tres poses a escala de juego")
	gallery.queue_free()
	await process_frame
	quit()
