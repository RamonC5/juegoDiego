extends SceneTree
## Contrato de lectura visual y liberación de recursos. La suite óptica
## independiente comprueba activación, obstáculos, controles y recorridos.
const VIS := preload("res://game/features/levels/biomes/solar_ruins_art.gd")
const PYRAMID := preload("res://game/features/levels/biomes/solar_pyramid.gd")
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
const MURAL_PATH := "res://game/assets/textures/remaster/mural.webp"
const MIRROR_PATH := VIS.MIRROR_PATH
const RELIEF_PATH := VIS.RELIEF_PATH
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, words: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO",words])


func _run() -> void:
	var collection := CollectionProgress.new("user://ruins-presentation-%d" % OS.get_process_id())
	# Cada grano visible y obstructor comparte la silueta triangulable.
	var impact := Vector2(170,352)
	_check(VIS.sand_mound(impact,72.0,0.0).is_empty(),"sin arena: sin contorno óptico")
	var previous := impact.y + 8.0
	for cover_index in range(2,101):
		var cover := float(cover_index) / 100.0
		var mound := VIS.sand_mound(impact,72.0,cover)
		var lower := impact.y + 8.0
		var geometry := mound.size() == 7 and Geometry2D.triangulate_polygon(mound).size() == 15
		if geometry:
			geometry = mound[3].y <= previous + 0.001 and is_equal_approx(mound[0].y,lower) \
				and is_equal_approx(mound[6].y,lower)
			for vertex in mound:
				geometry = geometry and vertex.y <= lower + 0.001 and vertex.x >= impact.x - 36.0 - 0.001 \
					and vertex.x <= impact.x + 36.0 + 0.001
			previous = mound[3].y
		_check(geometry,"silueta de arena compartida y triangulable al %.2f" % cover)
	_check(is_equal_approx(previous,298.0),"el montón completo tapa a su reflector real")
	# Mismas marcas geométricas en espejo, pedestal y receptor.
	# La traducción de la posición no cambia el grabado.
	for symbol in 3:
		var a := VIS.symbol_outline(Vector2(170,325),symbol,12)
		var b := VIS.symbol_outline(Vector2(487,260),symbol,12)
		var equal: bool = a.size() == [25,4,5][symbol] and b.size() == a.size()
		for i in a.size():
			equal = equal and (a[i]-Vector2(170,325)).is_equal_approx(b[i]-Vector2(487,260))
		_check(equal and a[0].is_equal_approx(a[-1]),"símbolo gemelo cerrado %d" % symbol)
	# Composición por motivos del atlas original; no repetir una sola
	# lámina en las tres fases ni estirar los últimos fragmentos.
	for phase in [1,2,3]:
		var motifs: Dictionary = {}
		for panel in range(8):
			var glyph := PYRAMID.gallery_motif(phase,panel)
			motifs[glyph] = motifs.get(glyph,0) + 1
		_check(int(motifs.get(phase,0)) >= 4 and motifs.size() >= 2,
			"galería 3-%d: motivo propio predominante y alternancia" % phase)
	# El raster original de espejo es de carga perezosa por CanvasItem.
	_check(not ResourceLoader.has_cached(MIRROR_PATH) and not ResourceLoader.has_cached(RELIEF_PATH),
		"espejo y relieve originales no precargados por script compartido")
	var probe := Node2D.new()
	root.add_child(probe)
	var mirror_texture := VIS._texture(probe,MIRROR_PATH,&"_ruins_test_mirror")
	_check(mirror_texture != null and mirror_texture.get_size() == Vector2(180,180)
		and ResourceLoader.has_cached(MIRROR_PATH),"raster de espejo 180x180 disponible sólo al necesitarlo")
	mirror_texture = null
	probe.queue_free()
	probe = null
	await _ticks(3)
	_check(not ResourceLoader.has_cached(MIRROR_PATH),"raster de lente liberado con instancia")

	for phase in [1,2,3]:
		var scene := (load("res://game/boot/campaign/world_03/level_%02d.tscn" % phase) as PackedScene).instantiate()
		scene.collection_progress = collection
		root.add_child(scene)
		current_scene = scene
		await _ticks(3)
		var pyramid: Node2D = scene.stage.get_node_or_null("SolarPyramid")
		_check(is_instance_valid(pyramid) and ResourceLoader.has_cached(MURAL_PATH)
			and ResourceLoader.has_cached(RELIEF_PATH),
			"3-%d: fresco y relieve raster sólo dentro de pirámide" % phase)
		if is_instance_valid(pyramid):
			var panels: Array[Node2D] = []
			for child in pyramid.get_children():
				if child is Node2D and child.z_index == -6:
					panels.append(child)
			var limits: Vector2 = scene.stage.get_meta(&"pyramid_bounds")
			var continuous := panels.size() == ceili((limits.y-limits.x)/PYRAMID.SPAN)
			for i in panels.size():
				var p := panels[i]
				continuous = continuous and is_equal_approx(p.position.x,limits.x+i*PYRAMID.SPAN)
				continuous = continuous and p.get_child_count() == 0 and not p.get_signal_connection_list("draw").is_empty()
			_check(continuous,"3-%d: fondo continuo, no añade colisiones ni apoyos" % phase)
		var hero: DiegoPlayer = scene.player
		hero.controls.automatic_run = false
		scene.settings.menu_reduced_motion = false
		hero.reduced_actor_motion = false
		var optics: Node2D = scene.stage.get_meta(&"ruins_first_reflection") if phase == 1 else scene.stage.get_meta(&"ruins_sand_decision" if phase == 2 else &"ruins_weight_ascent")
		_check(is_instance_valid(optics),"3-%d: mecanismo óptico de campaña" % phase)
		if is_instance_valid(optics):
			var control: Vector2 = optics.control_points()[0]
			hero.respawn(optics.position + control - Vector2(0,32))
			await _ticks(24)
			var field := &"_light_clock" if phase == 1 else &"_clock"
			var before: float = optics.get(field)
			await _ticks(7)
			_check(float(optics.get(field)) > before,"3-%d: polvo sigue reloj local" % phase)
			scene.settings.menu_reduced_motion = true
			hero.reduced_actor_motion = true
			await _ticks(2)
			var frozen: float = optics.get(field)
			var sand_time: float = optics.get("sand_elapsed") if phase == 2 else 0.0
			await _ticks(14)
			_check(is_equal_approx(float(optics.get(field)),frozen),
				"3-%d: movimiento reducido congela polvo" % phase)
			if phase == 2:
				_check(float(optics.get("sand_elapsed")) > sand_time,
					"3-2: ciclo funcional de arena continúa con polvo reducido")
		await _release(scene)
		_check(not ResourceLoader.has_cached(MURAL_PATH) and not ResourceLoader.has_cached(MIRROR_PATH)
			and not ResourceLoader.has_cached(RELIEF_PATH),
			"3-%d: galería, relieve y lente liberados al salir" % phase)

	# Manglón/Pantano y Escaral siguen sus composiciones previas; el jefe
	# de Ruinas y los demás mundos nunca instalan decorado de pirámide.
	for path in ["res://game/boot/campaign/world_03/boss.tscn",
		"res://game/boot/campaign/world_05/level_01.tscn",
		"res://game/boot/campaign/world_06/level_01.tscn",
		"res://game/boot/campaign/world_07/level_01.tscn"]:
		var scene := (load(path) as PackedScene).instantiate()
		scene.collection_progress = collection
		root.add_child(scene)
		current_scene = scene
		await _ticks(3)
		_check(scene.stage.get_node_or_null("SolarPyramid") == null and not ResourceLoader.has_cached(MURAL_PATH)
			and not ResourceLoader.has_cached(MIRROR_PATH) and not ResourceLoader.has_cached(RELIEF_PATH),"sin decoración óptica ajena: " + path.get_file())
		await _release(scene)
	print("PRESENTACIÓN RUINAS: %d comprobaciones, %d fallos." % [checks,failures])
	quit(0 if failures == 0 else 1)


func _ticks(frames: int) -> void:
	for _i in frames:
		await physics_frame
		await process_frame


func _release(scene: Node) -> void:
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	_stop_positional(scene)
	await AUDIO.flush(self)
	current_scene = null
	scene.queue_free()
	await _ticks(4)


func _stop_positional(node: Node) -> void:
	if node is AudioStreamPlayer2D:
		(node as AudioStreamPlayer2D).stop()
	elif node is AudioStreamPlayer3D:
		(node as AudioStreamPlayer3D).stop()
	for child in node.get_children():
		_stop_positional(child)
