extends SceneTree
## Las tres pantallas con la escala Android de exportación en dos tamaños.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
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
