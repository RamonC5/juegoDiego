extends SceneTree
## Contrato de la escena ilustrada ya aprobada. Usa la entrada real.
const COVER := preload("res://game/ui/menus/title_cover_farol.gd")
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
const ROOT := "res://game/assets/textures/entrance/farol_v3/"
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func _frames(count: int = 3) -> void:
	for f in count:
		await process_frame


func _tap(button: Button) -> void:
	for down in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.position = button.get_global_rect().get_center()
		touch.pressed = down
		Input.parse_input_event(touch)
		await _frames(1)
	await _frames()


func _run() -> void:
	for name: String in ["valle", "colina", "recuerdo_tuti", "bruma", "diego", "ramon"]:
		var texture := load(ROOT + name + ".webp") as Texture2D
		_check(texture != null, "Falta recurso de portada " + name)
		if texture == null: continue
		var image := texture.get_image()
		if image.is_compressed(): image.decompress()
		if name in ["diego", "ramon"]:
			_check(image.get_size() == Vector2i(1280, 1408) and image.detect_alpha() != Image.ALPHA_NONE, "Hoja de cuatro poses sin alfa o incompleta " + name)
			for pose in 4:
				var region := Rect2i(Vector2i(pose % 2, floori(float(pose) / 2.0)) * Vector2i(640, 704), Vector2i(640, 704))
				var frame := image.get_region(region)
				var drawn := frame.get_used_rect()
				_check(drawn.has_area() and drawn.position.x > 0 and drawn.end.x < 640 and drawn.end.y < 704, "Pose recortada " + name + str(pose))
		elif name != "valle":
			_check(image.detect_alpha() != Image.ALPHA_NONE and minf(image.get_pixel(0, 0).a, image.get_pixel(image.get_width() - 1, image.get_height() - 1).a) < 0.1, "Capa independiente sin alfa verdadero " + name)
	for resolution in [Vector2i(1280,720), Vector2i(640,360), Vector2i(1440,648), Vector2i(1024,768)]:
		root.size = resolution
		root.content_scale_size = resolution
		var title = load("res://game/boot/entrance.tscn").instantiate()
		root.add_child(title)
		current_scene = title
		title.settings.menu_reduced_motion = false
		title._apply_motion()
		await _frames(3)
		var cover: COVER = title._cover
		var label := str(resolution) + ": "
		_check(cover != null and cover.visible and title.page == &"intro", label + "la entrada debe usar V3")
		_check(cover._valley.texture == COVER.VALLEY and cover._ridge.texture == COVER.RIDGE and cover._clouds.texture.resource_path == ROOT + "bruma.webp" and cover._memory.texture == COVER.MEMORY, label + "capas originales independientes")
		_check(title.play_button.text == "JUGAR" and title._replay_button.text.is_empty() and title._settings_button.text.is_empty(), label + "mismos tres accesos")
		var buttons: Array[Button] = [title._replay_button, title.play_button, title._settings_button]
		var boxes: Array[Rect2] = []
		for i in buttons.size():
			var button := buttons[i]
			var box := button.get_global_rect()
			boxes.append(box)
			_check(button.visible and not button.disabled and button.size.x >= 48 and button.size.y >= 48
				and title._safe.encloses(box) and not button.accessibility_name.is_empty(), label + "Objetivo táctil accesible: " + str(i))
			_check(button.get_node_or_null(button.focus_next) == buttons[(i + 1) % buttons.size()], label + "foco siguiente " + str(i))
		var disjoint := true
		for i in boxes.size():
			disjoint = disjoint and not boxes[i].intersects(title._hero_title.get_global_rect())
			for j in range(i + 1, boxes.size()):
				disjoint = disjoint and not boxes[i].intersects(boxes[j])
		_check(disjoint and title.play_button.has_focus(), label + "logo, controles y foco independientes")
		var seen_hero := {}
		var seen_ramon := {}
		var okay := true
		var root_motion := true
		cover.clock = 0.0
		cover._arrange()
		var previous := cover.diego.position
		cover.set_process(false)
		for tick in range(961):
			cover.clock = fposmod(tick / 60.0, 16.0)
			cover._arrange()
			seen_hero[cover.diego.animation] = true
			seen_ramon[cover.ramon.animation] = true
			okay = okay and title._safe.encloses(cover.hero_rect) and title._safe.encloses(cover.ramon_rect)
			okay = okay and not cover.hero_rect.intersects(title._hero_title.get_global_rect().grow(-2.0))
			okay = okay and is_equal_approx(cover._base_hero.y, cover._ground_y(cover._base_hero.x)) and is_equal_approx(cover._base_ramon.y, cover._ground_y(cover._base_ramon.x))
			okay = okay and is_equal_approx(cover._hero_shadow.position.y + cover._hero_shadow.size.y * 0.49, cover._base_hero.y)
			okay = okay and not cover.hero_rect.intersects(title.play_button.get_global_rect().grow(-2.0))
			if tick > 0: root_motion = root_motion and cover.diego.position.distance_to(previous) < 4.5
			previous = cover.diego.position
		_check(okay, label + "personajes, contactos y UI válidos durante 961 muestras")
		_check(root_motion and seen_hero.size() == 4 and seen_ramon.size() == 4, label + "actuaciones realmente distintas y raíz sin saltos")
		cover.set_reduced(true)
		var before := [cover.diego.position, cover.ramon.position, cover._valley.position, cover._clouds.position, cover._ridge.position, cover._memory.position, cover.clock]
		await _frames(24)
		_check(before == [cover.diego.position, cover.ramon.position, cover._valley.position, cover._clouds.position, cover._ridge.position, cover._memory.position, cover.clock] and not cover.is_processing(), label + "movimiento reducido congela todos los planos")
		cover.set_reduced(false)
		await _tap(title._settings_button)
		_check(not cover.is_processing() and cover.suspended and title._settings_panel.visible, label + "ajustes táctiles pausa escena")
		await _tap(title._settings_panel.tabs[3])
		await _tap(title._settings_panel._switches["menu_reduced_motion"])
		_check(title.settings.menu_reduced_motion and cover.reduced_motion, label + "preferencia aplicada desde ajustes")
		await _tap(title._settings_panel.back_button)
		_check(title._settings_button.has_focus() and not cover.is_processing(), label + "retorno de ajustes y animación detenida")
		var persisted := ControlSettings.new()
		root.add_child(persisted)
		_check(persisted.menu_reduced_motion, label + "preferencia persistida")
		persisted.queue_free()
		await _tap(title._replay_button)
		_check(is_instance_valid(title._film) and not cover.is_processing(), label + "historia bajo demanda con escena pausada")
		if is_instance_valid(title._film):
			await _tap(title._film._skip)
			_check(not is_instance_valid(title._film) and cover.visible and title._replay_button.visible, label + "saltar historia retorna inmediatamente")
		await _tap(title.play_button)
		_check(not cover.visible and not cover.is_processing() and title.world_map.world_buttons.size() == 8
			and title.world_map._unlocked.count(true) == 8, label + "JUGAR táctil inmediato, ocho mundos desbloqueados")
		title.show_intro()
		_check(cover.visible and title.play_button.has_focus(), label + "retorno intacto")
		await AUDIO.retire_scene(self, title)
	print("PORTADA V3: %d comprobaciones, %d fallos." % [checks, failures])
	quit(int(failures > 0))
