extends SceneTree
## Contrato de la textura de Cumbres, sus puntos de anclaje y los límites de la
## edición. Las pruebas de bifurcación y mecánicas conducen a Diego por separado.
const SURFACE := preload("res://game/features/levels/biomes/ice_surface_art.gd")
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
	else:
		print("OK · ", label)


func _run() -> void:
	_check(not ResourceLoader.has_cached(SURFACE.STRATA_PATH), "cargar las clases comunes no arrastra el raster de Hielo")
	var profile := "user://qa-hielo-estratos-%d" % OS.get_process_id()
	var book := CollectionProgress.new(profile)
	for phase in [1, 2, 3]:
		var session := (load("res://game/boot/campaign/world_04/level_%02d.tscn" % phase) as PackedScene).instantiate()
		session.collection_progress = book
		root.add_child(session)
		current_scene = session
		await physics_frame
		var stage: ForestStage = session.stage
		var course := stage.get_node("IcePeaksRuns") as IcePeaksRuns
		var sectors := course.find_children("VetaGlaciar_*", "Node2D", false, false)
		_check(sectors.size() >= 2, "%d: sectores reales que pinta el juego" % phase)
		if sectors.size() >= 2:
			var a := sectors[0] as Node2D
			var b := sectors[1] as Node2D
			var ink: CanvasTexture = SURFACE._ink(a)
			_check(ink != null and ink == SURFACE._ink(b), "%d: un solo material compartido por los soportes" % phase)
			if ink != null:
				var bitmap := ink.diffuse_texture
				_check(bitmap.get_size() == Vector2(576, 384) and bitmap.get_size().aspect() == SURFACE.STRATA_SIZE.aspect(), "%d: proporción exacta del original, también en pendiente" % phase)
				_check(ink.texture_repeat == CanvasItem.TEXTURE_REPEAT_MIRROR and ink.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS and bitmap.get_image().has_mipmaps(), "%d: recorte continuo y mipmaps reales disponibles" % phase)
			var mark := Vector2(1377, 600)
			var ua: Vector2 = (SURFACE._paint_origin(a) + a.to_local(mark)) / SURFACE.STRATA_SIZE
			var ub: Vector2 = (SURFACE._paint_origin(b) + b.to_local(mark)) / SURFACE.STRATA_SIZE
			_check(ua.is_equal_approx(ub), "%d: misma coordenada de pintura en dos sectores contiguos" % phase)
			var decoration := Node2D.new()
			a.add_child(decoration)
			var at := SURFACE._paint_origin(decoration)
			decoration.position += Vector2(137, 53)
			_check(at.is_equal_approx(SURFACE._paint_origin(decoration)), "%d: la veta viaja con un soporte en movimiento" % phase)
			decoration.free()
		_check(course.snow_bays.size() == 4 and stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2, "%d: cuatro frenadas, tres llaves y dos faroles siguen siendo independientes del material" % phase)
		await CLEANUP.retire_scene(self, session)
	# El único alcance de la pintura del jefe es su propio apoyo curvo.
	var arena := (load("res://game/boot/campaign/world_04/boss.tscn") as PackedScene).instantiate()
	arena.collection_progress = book
	root.add_child(arena)
	current_scene = arena
	await physics_frame
	var groove: Node2D
	for candidate in arena.find_children("*", "Node2D", true, false):
		if candidate.get_script() != null and candidate.get_script().resource_path == "res://game/features/bosses/early_guardian_ground.gd":
			groove = candidate
			break
	_check(groove != null and groove.get("kind") == "ventisquin", "cubeta real del guardián")
	if groove != null:
		_check(is_equal_approx(groove.call("surface", 519.0).x, 643.0) and is_equal_approx(groove.call("surface", 359.0).x, 600.0), "perfil del valle y tramo de frenada sin desplazar")
	await CLEANUP.retire_scene(self, arena)
	for i in 3:
		await process_frame
	_check(not ResourceLoader.has_cached(SURFACE.STRATA_PATH), "salir de Cumbres libera su material en vez de retener los ocho mundos")
	print("ESTRATOS GLACIARES V3: %d/%d; fallos=%d" % [checks - failures, checks, failures])
	quit(int(failures != 0))
