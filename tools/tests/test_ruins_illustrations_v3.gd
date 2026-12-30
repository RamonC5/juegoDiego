extends SceneTree
## Contrato de las láminas originales de Ruinas. No conduce el combate.
const PLATES := preload("res://game/features/levels/biomes/solar_gallery_illustration.gd")
const GALLERY := preload("res://game/features/levels/biomes/solar_gallery_v2.gd")
const ROOFS := preload("res://game/features/levels/biomes/solar_roof_forks.gd")
const VIS := preload("res://game/features/levels/biomes/solar_ruins_art.gd")
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, words: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(words)


func _cached(expected: int) -> bool:
	for i in PLATES.PATHS.size():
		if ResourceLoader.has_cached(PLATES.PATHS[i]) != (i == expected - 1):
			return false
	return true


func _run() -> void:
	var profile := CollectionProgress.new("user://ruinas-laminas-%d" % OS.get_process_id())
	_check(_cached(0), "Láminas exclusivas precargadas antes de entrar")
	for bay: float in [825.0, 960.0, 1100.0]:
		for count: int in [1, 2]:
			var end := 0.0
			for side in count:
				var region := PLATES.sample_region(Vector2(1536, 1024), bay, bay, Vector2i(side, count))
				_check(Rect2(0, 0, 1536, 1024).grow(0.001).encloses(region), "Muestreo fuera de la ilustración")
				_check(is_equal_approx(region.size.x / bay, region.size.y / PLATES.HEIGHT), "Motivo deformado")
				_check(side == 0 or is_equal_approx(end, region.position.x), "Costura geométrica en panorama continuo")
				end = region.end.x
	for phase in [1, 2, 3]:
		var scene = load("res://game/boot/campaign/world_03/level_%02d.tscn" % phase).instantiate()
		scene.collection_progress = profile
		root.add_child(scene)
		current_scene = scene
		for f in 7:
			await physics_frame
		var pyramid = scene.stage.get_node("SolarPyramid")
		var label := "3-%d: " % phase
		_check(_cached(phase), label + "se importó una lámina de otra fase")
		_check(pyramid._chapter_plate.get_size() == Vector2(1536, 1024), label + "panorama nativo incompleto")
		_check(pyramid._chapter_plate.resource_path == PLATES.PATHS[phase - 1], label + "se repite la lámina")
		var real_bays := 0
		var double_bays := 0
		for id in range(1, 43):
			if not pyramid._illustrated(phase, id):
				continue
			real_bays += 1
			var spread: Vector2i = pyramid._spread(phase, id)
			double_bays += int(spread.y == 2)
			_check(not ROOFS.roof_panel(scene.stage, id) and pyramid.gallery_style(phase, id) == GALLERY.CLOSED,
				label + "arte tapa el cielo de una azotea o una rotura auténtica")
		_check(real_bays >= 5 and double_bays >= 2, label + "no hay cámaras con panorámica continua")
		_check(scene.stage.level_keys.size() == 3 and scene.stage.checkpoint_positions().size() == 2,
			label + "cambió el avance de las aventuras")
		_check(scene.stage.get_meta(&"campaign_expansion_v4", {}).get("chapters", []).size() == 7,
			label + "no se instala el anexo jugable")
		print("GALERÍA V3 ", label, real_bays, " paños cerrados, ", double_bays / 2, " pares")
		await AUDIO.retire_scene(self, scene)
		_check(_cached(0),label + "lámina retenida tras salir")
	for uri: String in ["res://game/boot/campaign/world_03/boss.tscn", "res://game/boot/campaign/world_05/level_01.tscn"]:
		var scene = load(uri).instantiate()
		scene.collection_progress = profile
		root.add_child(scene)
		current_scene = scene
		for f in 5:
			await physics_frame
		_check(_cached(0), "Arte de las galerías en jefe/otro mundo: " + uri)
		await AUDIO.retire_scene(self, scene)
	var sand := load(VIS.SAND_PATH) as Texture2D
	_check(sand != null and sand.get_size() == Vector2(720, 256), "Dimensiones del material seco alteradas")
	print("ILUSTRACIONES RUINAS V3: %d comprobaciones, %d fallos." % [checks, failures])
	quit(int(failures > 0))
