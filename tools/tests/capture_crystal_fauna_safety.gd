extends "res://tools/tests/test_crystal_fauna_safety.gd"
## Capturas del vuelo, los dos pulsos y la percha desde la escena real.
## Usar Compatibility con pantalla (p. ej. Xvfb), no --headless.
var _captures := {}
var _output := ""


func _run() -> void:
	_output = OS.get_environment("CRYSTAL_FAUNA_CAPTURE_DIR")
	if _output.is_empty() or not _output.is_absolute_path():
		push_error("Indica CRYSTAL_FAUNA_CAPTURE_DIR, ruta absoluta de salida de capturas.")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_output)
	root.size = Vector2i(640, 360) if OS.has_environment("CRYSTAL_FAUNA_COMPACT") else Vector2i(1280, 720)
	root.content_scale_size = root.size
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	await _open(2)
	# Dejar expirar el aviso inicial de colección en el punto seguro
	# de entrada antes de preparar el banco focal de la orilla.
	await _step(210)
	await _layout(2)
	await _echo_crossing()
	_check(_captures.size() == 4, "cuatro imágenes de momentos físicos diferentes, no de un montaje")
	await CLEAN.retire_scene(self, main)
	main = null
	stage = null
	hero = null
	for suffix in [".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await CLEAN.flush(self)
	print("CRISTAL CAPTURAS: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _step(count: int) -> void:
	for frame in count:
		await super._step(1)
		if not is_instance_valid(main) or not is_instance_valid(stage) or not is_instance_valid(hero):
			continue
		if stage.DEFINITION.level_number != 2 or stage.bridges.is_empty():
			continue
		var bridge := stage.bridges[0]
		var x := hero.global_position.x - bridge.global_position.x
		if x < -220.0 or x > bridge.definition.bridge_rect.size.x + 220.0:
			continue
		var idx := int(stage.get_meta(&"crystal_echo_bird", -1))
		if idx < 0 or idx >= stage.enemies.size() or not is_instance_valid(stage.enemies[idx]):
			continue
		var bird := stage.enemies[idx] as BiomeEnemy
		var id := ""
		var direction := int(bridge.get("wave_direction"))
		if bird.action == BiomeEnemy.Action.TELL and bird.duration - bird.remaining >= 0.60 and direction > 0:
			id = "01-aviso-carril-fijo"
		elif bird.action == BiomeEnemy.Action.STRIKE and direction > 0 and bird.duration - bird.remaining >= 0.38:
			id = "02-vuelo-sobre-el-pulso"
		elif int(bridge.get("pulse_count")) == 2 and bool(bridge.get("pinned")) and direction > 0 \
				and x > 100.0 and x < 207.0 and hero.is_on_floor():
			id = "03-recepcion-ocupada"
		elif bird.action == BiomeEnemy.Action.STRIKE and direction < 0 and bird.duration - bird.remaining >= 0.28:
			id = "04-vuelo-de-retorno"
		if id.is_empty() or _captures.has(id):
			continue
		_captures[id] = true
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var output := _output.path_join(id + ".webp")
		var err := image.save_webp(output, true, 0.90)
		print("CRISTAL CAPTURA ", id, " resolución ", image.get_size(), " estado ", bird.action,
			" pie ", hero.position, " vida ", hero.health, " ave ", bird.position, " resultado ", err)
