extends SceneTree
## Las mismas poses y los mismos materiales del jugador, sin escribir perfil.
## Headless valida el contrato. Con render también compara píxeles por prenda.
const PLAYER := preload("res://game/features/player/diego.tscn")
const FRAMES := preload("res://game/features/player/diego_frames.tres")
const TUTI := preload("res://game/features/story/tuti_actor.gd")
const VINE := preload("res://game/features/player/vine_rig.gd")
const PATH := "res://builds/actor-gestures"
var failed := 0
var checks := 0
var stage: Node2D


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, words: String) -> void:
	checks += 1
	if not condition:
		failed += 1
		push_error(words)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var render := DisplayServer.get_name() != "headless"
	if render:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PATH))
	RenderingServer.set_default_clear_color(Color("314754"))
	stage = Node2D.new()
	root.add_child(stage)
	_costumes()
	if render:
		var frame := await _capture("poses-vestuario")
		if frame != null:
			_compare(frame)
	stage.queue_free()
	await process_frame
	stage = Node2D.new()
	root.add_child(stage)
	_reactions()
	if render:
		await _capture("expresiones")
	stage.queue_free()
	await process_frame
	print("GESTOS · ", checks, " comprobaciones, ", failed, " fallos. Render ", render)
	quit(1 if failed else 0)


func _legend(words: String, x: int, y: int, width: int) -> void:
	var label := Label.new()
	label.position = Vector2(x, y)
	label.size = Vector2(width, 56)
	label.text = words
	label.add_theme_font_size_override("font_size", 17)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stage.add_child(label)


func _costumes() -> void:
	var rows := [[&"idle", 8], [&"idle", 9], [&"victory", 4], [&"victory", 5]]
	_check(FRAMES.get_frame_count(&"idle") == 4, "La espera de portada debe seguir intacta")
	for col in CollectionRewards.OUTFITS.size():
		var outfit: Dictionary = CollectionRewards.OUTFITS[col]
		_legend(outfit.name, 14 + col * 180, 14, 172)
		for row in rows.size():
			var player: DiegoPlayer = PLAYER.instantiate()
			stage.add_child(player)
			player.set_physics_process(false)
			player.position = Vector2(100 + col * 180, 190 + row * 160)
			player.facing_node.scale.x = 1.0 if row % 2 == 0 else -1.0
			var shape := player.body_collision.shape
			var grip := player.hand.position
			player.sprite.material = PlayerWardrobe.material_for(outfit.id)
			player._play(rows[row][0])
			player.sprite.pause()
			player.sprite.set_frame_and_progress(rows[row][1], 0.0)
			var atlas := player.sprite.sprite_frames.get_frame_texture(rows[row][0], rows[row][1]) as AtlasTexture
			_check(atlas != null and atlas.atlas == DiegoPlayer.GESTURES and atlas.filter_clip,
				"Recorte de gesto ausente en %s / %d" % [outfit.id, row])
			_check(player.sprite.offset == -DiegoPlayer.GESTURE_PIVOTS[row] and
				is_equal_approx(player.sprite.scale.y * 363.0, 112.0), "Raíz o tamaño incorrectos")
			_check(grip == player.hand.position and shape == player.body_collision.shape,
				"El gesto no debe modificar mano ni cápsula")
	var sample := stage.get_child(1) as DiegoPlayer
	var original := sample.sprite.sprite_frames
	sample._play(&"walk")
	sample.sprite.set_frame_and_progress(2, 0.47)
	sample._play(&"run")
	_check(sample.sprite.frame == 2 and is_equal_approx(sample.sprite.frame_progress, 0.47),
		"La aceleración debe conservar la fase del pie")
	_check(sample.sprite.offset == Vector2(-512, -900), "Volver al pivote original después del gesto")
	for action in [&"throw", &"grab", &"hurt", &"defeated", &"crouch", &"jump_up", &"double_jump"]:
		_check(original.get_frame_count(action) == FRAMES.get_frame_count(action),
			"Secuencia de control alterada en " + str(action))
	sample._play(&"idle")
	sample.sprite.pause()
	sample.sprite.set_frame_and_progress(8, 0.0)


func _compare(image: Image) -> void:
	for col in range(1, CollectionRewards.OUTFITS.size()):
		for row in 4:
			var changed := 0
			var opaque := 0
			for y in range(72 + row * 160, 192 + row * 160):
				for x in range(52, 148):
					var base := image.get_pixel(x, y)
					var dressed := image.get_pixel(x + col * 180, y)
					var background := image.get_pixel(10, y)
					if base != background:
						opaque += 1
					if maxf(absf(base.r - dressed.r), maxf(absf(base.g - dressed.g), absf(base.b - dressed.b))) > 0.12:
						changed += 1
			var label := "%s, pose %d" % [CollectionRewards.OUTFITS[col].id, row]
			print("PRENDA ", label, " · ", changed, " píxeles distintos")
			_check(opaque > 1400 and changed > 25, "Prenda indistinguible a escala de juego en " + label)


func _reactions() -> void:
	var names := ["Espera", "Paso izquierdo", "Paso derecho", "Abrazo", "Preocupación", "Alivio", "Alegría", "Saludo"]
	for i in names.size():
		var actor := TUTI.new()
		stage.add_child(actor)
		var x := 160 + i % 4 * 320
		var y := 188 if i < 4 else 398
		actor.position = Vector2(x, y)
		actor.scale = Vector2.ONE * 1.36
		actor.show_pose(i, i % 2 == 0)
		_legend(names[i], x - 150, y + 5, 300)
		var visual := actor._actor
		_check(visual.texture == (TUTI.ATLAS if i < 4 else TUTI.EXPRESSIONS),
			"Atlas incorrecto en " + names[i])
		_check(signf(visual.scale.x) == (1.0 if i % 2 == 0 else -1.0), "Orientación incorrecta")
	_legend("Trepa de Diego · la mano queda anclada en ambos sentidos", 0, 450, 1280)
	for i in 8:
		var drawing := VINE.new()
		stage.add_child(drawing)
		var ratio := 0.163
		drawing.scale = Vector2(-ratio if i >= 4 else ratio, ratio)
		drawing.position = Vector2(80 + i * 160, 501) - DiegoPlayer.VINE_SPRITE_GRIP * drawing.scale
		drawing.fit(VINE.STRIDE * i / 8.0, PlayerWardrobe.material_for("fern_vest"))
		_check(drawing.mesh != null and drawing.mesh.get_surface_count() == 1, "Falta la malla de trepa")
		_check(is_equal_approx(drawing.to_global(DiegoPlayer.VINE_SPRITE_GRIP).y, 501.0),
			"La mano no debe derivar en la trepa")


func _capture(label: String) -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_check(image != null and image.save_png(PATH.path_join(label + ".png")) == OK, "Falta la captura " + label)
	return image
