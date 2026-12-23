extends SceneTree
## Comparación gráfica controlada, no prueba de impacto: mismo actor del
## catálogo, punto, cámara y pose; se cambia únicamente la representación
## del ataque. La referencia reconstruye _draw() de 74d5c7b y su origen
## Vector2(0,-33). La candidata recibe una polilínea anatómica de muestra.
const TONGUE := preload("res://game/features/enemies/fauna/forest_tongue_art.gd")
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var output: String
var scratch: String
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		push_error("Indicar directorio y usar Compatibility con pantalla.")
		quit(1)
		return
	output = args[0]
	DirAccess.make_dir_recursive_absolute(output)
	scratch = "user://lenguin-arte-capturas-%s" % OS.get_process_id()
	for window in [Vector2i(1280, 720), Vector2i(640, 360)]:
		root.size = window
		root.content_scale_size = Vector2i(1280, 720)
		# La selección de plazas usa la campaña real, sin crear otro sprite.
		for slot in [1010.0, 8640.0]:
			await _sample(slot, window.x)
	await CLEANUP.flush(self)
	for ext in [".p", ".c", ".p.bak", ".c.bak", ".p.tmp", ".c.tmp"]:
		if FileAccess.file_exists(scratch + ext):
			DirAccess.remove_absolute(scratch + ext)
	print("CAPTURAS LENGÜÍN: %d fallos" % failed)
	quit(int(failed > 0))


func _sample(slot: float, width: int) -> void:
	var scene := ForestAdventureCatalog.scene_for("world_01_level_01", LevelProgress.new(scratch + ".p"))
	var m := (load(scene) as PackedScene).instantiate()
	m.collection_progress = CollectionProgress.new(scratch + ".c")
	root.add_child(m)
	current_scene = m
	for tick in 8:
		await physics_frame
	var hero: DiegoPlayer = m.player
	var stage: ForestStage = m.stage
	var story := stage.get_node_or_null("TutiStoryTrail")
	if is_instance_valid(story) and bool(story.get("opening")):
		story.call("skip_opening")
	var actor: BiomeEnemy
	for e in stage.enemies:
		if e is BiomeEnemy:
			e.set_physics_process(false)
			if e.kind == "lenguin" and absf(e._home.x - slot) < 2.0:
				actor = e
	if not is_instance_valid(actor):
		push_error("No existe la plaza %.1f" % slot)
		failed += 1
		await _cleanup_scene(m)
		return
	actor.position = actor._home
	actor.entrance_ready = true
	actor.entrance_progress = 1.0
	actor._paint_entrance()
	actor.action = BiomeEnemy.Action.ROAM
	actor._trace.clear()
	actor.queue_redraw()
	var v := actor._visual
	var render := Node2D.new()
	render.show_behind_parent = true
	actor.add_child(render)
	var preview := {"path": PackedVector2Array(), "old": false, "warn": false}
	var thick := 12.0 if actor._height < 40.0 else 15.0
	var tint: Color = actor.design.color
	render.draw.connect(func():
		var path: PackedVector2Array = preview.path
		if path.size() < 2:
			return
		if preview.old:
			# Precisamente la línea/bola antigua (el grosor era 12 incluso
			# en talla mediana) y su luz, sin cambiar el raster de la criatura.
			var start := path[0]
			var end := path[1]
			var n := start.direction_to(end).orthogonal()
			render.draw_line(start, end, Color(tint.darkened(.69), .78), 15.0, true)
			render.draw_line(start, end, tint.darkened(.16), 12.0, true)
			render.draw_line(start + n * 1.5, end + n * 1.5, Color(tint.lightened(.22), .82), 3.36, true)
			# _painted_orb de referencia emite el abanico sobre el CanvasItem.
			# Reproducimos el mismo aro/tinte y punto, no lo alargamos a mano.
			var points := PackedVector2Array([end - Vector2.ONE * 6.0 * .22])
			var colors := PackedColorArray([Color(tint.lightened(.35), .95)])
			for i in 16:
				var normal := Vector2.from_angle(float(i) / 16 * TAU)
				points.append(end + normal * 6)
				var shade := (normal.dot(Vector2(-.74, -.67)) + 1.0) * .5
				colors.append(Color(tint.darkened(.48).lerp(tint, shade * .54), .95 * .83))
			RenderingServer.canvas_item_add_triangle_array(render.get_canvas_item(),
				actor.ORB_TRIANGLES, points, colors)
		elif preview.warn:
			TONGUE.draw_warning(render, path, thick, 0.9, tint)
		else:
			TONGUE.draw_strike(render, path, thick, tint))
	for side in [-1.0, 1.0]:
		hero.controls.clear_virtual()
		hero.respawn(actor.position + Vector2(side * 230.0, 0.0))
		hero.invulnerability = 0.0
		hero.health = 3
		# No se usa un zoom de inspector. La cámara habitual sigue a Diego.
		for tick in 12:
			await physics_frame
		m.process_mode = Node.PROCESS_MODE_DISABLED
		v.reduced_motion = width == 640
		v.action_tag = "tongue"
		v.face_left(side < 0.0)
		v.action_tell = 0.0
		v.action_strike = 1.0
		v.advance(0.0, 0.0, true, true, false)
		v.rotation = -side * .035
		v.scale.y = actor._scale
		var start := actor.to_local(v.mouth_socket_world())
		var reach := 143.0 if actor._height < 40.0 else 180.0
		var end := start + Vector2(side * reach, -9.0)
		var label := "%d_%d_%s" % [width, int(actor._height), "izq" if side < 0.0 else "der"]
		preview.old = true
		preview.warn = false
		preview.path = PackedVector2Array([Vector2(0, -33), Vector2(side * 143, -33)])
		render.queue_redraw()
		await _save(label + "_base", actor, start)
		preview.old = false
		preview.path = PackedVector2Array([start, start.lerp(end, .5) + Vector2(0, 3.0), end])
		render.queue_redraw()
		await _save(label + "_nueva", actor, start)
		preview.warn = true
		render.queue_redraw()
		await _save(label + "_aviso", actor, start)
		preview.path = PackedVector2Array()
		render.queue_redraw()
		m.process_mode = Node.PROCESS_MODE_INHERIT
	await _cleanup_scene(m)


func _save(label: String, actor: BiomeEnemy, socket: Vector2) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	var point := actor.get_global_transform_with_canvas() * socket
	var p := actor.get_global_transform_with_canvas().origin
	if picture == null or picture.save_png(output.path_join(label + ".png")) != OK:
		push_error("No se pudo capturar " + label)
		failed += 1
	else:
		print("%s %s actor=(%.2f,%.2f) boca=(%.2f,%.2f)" %
			[label, str(picture.get_size()), p.x, p.y, point.x, point.y])


func _cleanup_scene(m: Node) -> void:
	m.process_mode = Node.PROCESS_MODE_INHERIT
	await CLEANUP.flush(self)
	current_scene = null
	m.queue_free()
	await process_frame
	await physics_frame
