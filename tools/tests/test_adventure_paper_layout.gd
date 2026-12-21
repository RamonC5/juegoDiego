extends SceneTree
## Las tres pantallas con la escala Android de exportación en dos tamaños.
const MARK := preload("res://game/ui/menus/phase_picker_icon.gd")
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _check_atlas_and_map()
	var save := "user://paper-ui-%s.json" % Time.get_ticks_usec()
	var result := LevelProgress.new(save)
	result.record_completion("world_01_level_01", {"seconds": 219.0})
	var collection := CollectionProgress.new(save + ".collection")
	for dimensions: Vector2i in [Vector2i(640, 360), Vector2i(1280, 720)]:
		root.content_scale_size = Vector2i(1280, 720)
		root.size = dimensions
		await _frames(3)
		var home := (load("res://game/boot/entrance.tscn") as PackedScene).instantiate()
		home.set("initial_page", &"map")
		root.add_child(home)
		await _frames(5)
		var map: AdventureWorldMap = home.get("world_map")
		var view: Rect2 = map.get_viewport_rect()
		_check(map.world_buttons.size() == 8 and view.encloses(map.get_global_rect()),
			"%s: ocho islas dentro del mapa" % dimensions)
		var all_buttons_fit := true
		for i in map.world_buttons.size():
			var button := map.world_buttons[i]
			all_buttons_fit = all_buttons_fit and view.encloses(button.get_global_rect()) \
				and button.focus_mode != Control.FOCUS_NONE and not button.accessibility_name.is_empty() \
				and button.get_child(0).mouse_filter == Control.MOUSE_FILTER_IGNORE
		_check(all_buttons_fit, "%s: etiquetas transparentes al toque y focos con nombre" % dimensions)
		await _close(home)
		var menu := (load("res://game/boot/forest_adventures.tscn") as PackedScene).instantiate()
		menu.set("progress", result)
		root.add_child(menu)
		await _frames(5)
		var regular: Button = menu.get("level_buttons")[0]
		var trial := menu.find_child("Contrarreloj1", true, false) as Button
		_check(trial != null and trial.visible and view.encloses(trial.get_global_rect())
			and not trial.get_global_rect().intersects(regular.get_global_rect()),
			"%s: contrarreloj y fase tienen hitboxes separados" % dimensions)
		await _close(menu)
		var book := CollectionMenu.new()
		book.progress = collection
		root.add_child(book)
		book.open()
		await _frames(5)
		var scroll := book.find_child("RewardScroll", true, false) as ScrollContainer
		_check(view.encloses(book._close_button.get_global_rect()) and view.encloses(book._play_button.get_global_rect())
			and book._close_button.has_focus(), "%s: salidas fijas y foco visible" % dimensions)
		_check(scroll.get_v_scroll_bar().size.x >= 8.0 and book._body.get_global_rect().encloses(scroll.get_global_rect()),
			"%s: la página puede desplazarse y conserva una barra con ancho visible" % dimensions)
		var decorative := book._panel.get_node_or_null("MarcasDelCuaderno") as Control
		_check(decorative != null and decorative.mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"%s: el arte no intercepta ningún botón" % dimensions)
		await _close(book)
	for suffix in ["", ".tmp", ".collection", ".collection.tmp", ".collection.bak"]:
		DirAccess.remove_absolute(save + suffix)
	await CLEANUP.flush(self)
	print("VISTA DEL CUADERNO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _check_atlas_and_map() -> void:
	var unique := {}
	for index in MARK.Kind.size():
		var icon := MARK.texture_for(index)
		var key := "%s %s" % [icon.atlas.resource_path, icon.region]
		_check(icon.filter_clip and Rect2(Vector2.ZERO, icon.atlas.get_size()).encloses(icon.region)
			and not unique.has(key), "Celda propia y sin sangrado · %d" % index)
		unique[key] = true
	var profile := LevelProgress.new("user://atlas-%d.json" % Time.get_ticks_usec())
	profile.levels = {"world_01_level_02": {"completed": true, "secret_discovered": true},
		"world_02_level_01": {"completed": true}, "world_02_level_02": {"completed": true},
		"world_02_level_03": {"completed": true}, "world_02_boss": {"completed": true}}
	var snapshot := profile.levels.duplicate(true)
	var previous := WorldCatalog.preview_routes()
	for review in [true, false]:
		ProjectSettings.set_setting("super_diego/preview_routes", review)
		var map := AdventureWorldMap.new()
		map.size = Vector2(1024, 480)
		map.progress = profile
		root.add_child(map)
		map.reduced_motion = true
		map.world_buttons[0].grab_focus()
		var start := map._clock
		await _frames(3)
		_check(map._clock == start and map.world_buttons[0].has_focus(), "Foco sin movimiento")
		_check(map._wins[0] == 2 and map._secrets[0] == 1 and not map._earned[0],
			"Una sola aventura superada sin inventar el resto")
		_check("Secretos encontrados: 1" in map.world_buttons[0].accessibility_description
			and "Guardián vencido" in map.world_buttons[1].accessibility_description, "Estado leído sin color")
		_check(map._unlocked[2] and map._unlocked[3] == review and map._wins[3] == 0,
			"El acceso de prueba no enciende una gema")
		await _close(map)
	ProjectSettings.set_setting("super_diego/preview_routes", previous)
	_check(snapshot == profile.levels and not FileAccess.file_exists(profile.path), "Mapa sin escritura")


func _close(node: Node) -> void:
	node.queue_free()
	await _frames(3)


func _frames(count: int) -> void:
	for frame in count:
		await process_frame


func _check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		print("FALLO " + label)
