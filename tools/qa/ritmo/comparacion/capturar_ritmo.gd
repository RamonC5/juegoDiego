extends "res://tools/tests/capture_revision_diego.gd"
## Usa las utilidades de render real del repositorio. Estos encuadres son
## inspecciones con pies fijos, no pruebas de que Diego cruce el obstáculo.
## Las pruebas de ambas opciones usan los drivers con entradas físicas aparte.

var _cortes: Dictionary = {}
var _marcas: Dictionary = {}
var _view_requested := Vector2i(1280, 720)
const VISUAL_MARGIN := 12.0
const HUD_BUFFER := 8.0


func _sample_adventure(scene: Node2D, id: String, first_frame: float) -> void:
	if _cortes.is_empty():
		var path := OS.get_environment("RITMO_CORTES")
		if not path.is_empty():
			var found: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if found is Dictionary:
				_cortes = found
		var marks := OS.get_environment("RITMO_MARCAS")
		if not marks.is_empty():
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(marks))
			if parsed is Dictionary:
				_marcas = parsed
		var size := OS.get_environment("RITMO_RESOLUCION").split("x")
		if size.size() == 2 and int(size[0]) > 0 and int(size[1]) > 0:
			_view_requested = Vector2i(int(size[0]), int(size[1]))
	var points: Dictionary = _cortes.get(id, {})
	if points.is_empty() or not points.has("decision"):
		failed += 1
		push_error("Sin encuadres de ritmo para %s." % id)
		return
	var stage := scene.stage as ForestStage
	var hero := scene.player as DiegoPlayer
	if root.size != _view_requested or root.content_scale_size != _view_requested:
		root.size = _view_requested
		root.content_scale_size = _view_requested
		await RenderingServer.frame_post_draw
	scene.settings.show_touch = true
	scene.settings.menu_reduced_motion = false
	scene._apply_settings()
	scene.touch.refresh()
	hero.set_physics_process(false)
	var opening := stage.get_node_or_null("TutiStoryTrail")
	if is_instance_valid(opening):
		opening.set_physics_process(false)
		opening.get("_banner").hide()
	if warm_mode:
		var at: Array = points.decision
		var p := Vector2(float(at[0]), float(at[1]))
		_place(hero, p)
		for i in WARMUP_FRAMES:
			await RenderingServer.frame_post_draw
		await _profile(scene, id, first_frame, hero.position)
		return
	for key: String in points.keys():
		var at: Array = points[key]
		var p := Vector2(float(at[0]), float(at[1]))
		_place(hero, p)
		for i in 12:
			await RenderingServer.frame_post_draw
		_save_pair(scene, hero, id, key)


func _save_pair(scene: Node2D, hero: DiegoPlayer, id: String, key: String) -> void:
	# La misma muestra fuente sirve a color y a saturación cero; mantener el
	# contorno/material legible no significa que el jugador haya tomado la ruta.
	var label := id + "-" + key
	var view := root.get_texture().get_image()
	if view == null or view.save_webp(out.path_join(label + ".webp"), true, 0.87) != OK:
		failed += 1
		push_error("No se guardó %s." % label)
		return
	images += 1
	view.adjust_bcs(1.0, 1.0, 0.0)
	if view.save_webp(out.path_join(label + "-gris.webp"), true, 0.87) != OK:
		failed += 1
		push_error("No se guardó el gris de %s." % label)
		return
	images += 1
	var row := {"punto":label, "personaje":[hero.position.x, hero.position.y],
		"camera":[scene._camera.position.x, scene._camera.position.y], "resolucion":[view.get_width(), view.get_height()]}
	if _marcas.has(id):
		row["lectura"] = _measure_visible_markers(scene, view, _marcas[id])
	results.store_line(JSON.stringify(row))
	results.flush()


func _measure_visible_markers(scene: Node2D, view: Image, markers: Array) -> Dictionary:
	var stage := scene.stage as ForestStage
	var transform := stage.get_global_transform_with_canvas()
	var viewport := Rect2(Vector2.ZERO, Vector2(view.get_size()))
	var hud: Control = scene.get("_top_panel")
	var touch := scene.touch as HeroTouchControls
	var occlusion: Dictionary = {}
	if is_instance_valid(hud) and hud.is_visible_in_tree():
		occlusion["hud"] = hud.get_global_rect()
	if is_instance_valid(touch) and touch.is_visible_in_tree():
		for name: StringName in [&"action", &"jump"]:
			occlusion[str(name)] = touch.control_rect(name)
	var observed := []
	var alternatives: Dictionary = {}
	for marker: Dictionary in markers:
		var at: Array = marker["at"]
		var point := transform * Vector2(float(at[0]), float(at[1]))
		var margin := minf(minf(point.x, viewport.end.x - point.x), minf(point.y, viewport.end.y - point.y))
		var covers: Array[String] = []
		for name: String in occlusion:
			var box: Rect2 = occlusion[name]
			if box.grow(HUD_BUFFER).has_point(point):
				covers.append(name)
		observed.append({"id":str(marker.id), "mundo":at, "px":[point.x, point.y],
			"margen_px":snappedf(margin, 0.1), "solape":covers,
			"visible":margin >= VISUAL_MARGIN and covers.is_empty(),
			"rango_gris_p90_p10":_gray_span(view, point) if margin >= 8.0 else null})
		if marker.get("branch", false):
			alternatives[str(marker.id)] = point
	var separations: Dictionary = {}
	var labels := alternatives.keys()
	for i in labels.size():
		for j in range(i + 1, labels.size()):
			var a: Vector2 = alternatives[labels[i]]
			var b: Vector2 = alternatives[labels[j]]
			separations[str(labels[i]) + " → " + str(labels[j])] = snappedf(a.distance_to(b), 0.1)
	return {"marcadores":observed, "separacion_alternativas_px":separations,
		"margen_criterio":VISUAL_MARGIN, "colchon_hud":HUD_BUFFER}


func _gray_span(view: Image, point: Vector2) -> float:
	# Descriptor de textura/contraste LOCAL, no un clasificador de comprensión.
	var values: Array[float] = []
	var ip := Vector2i(point)
	for dy in range(-7, 8, 2):
		for dx in range(-7, 8, 2):
			values.append(view.get_pixel(ip.x + dx, ip.y + dy).r)
	values.sort()
	return snappedf((values[ceili(values.size() * 0.9) - 1] - values[floori(values.size() * 0.1)]) * 255.0, 0.1)
