extends SceneTree
## Navegación real: el prólogo precede a las islas sin convertirse en un requisito.

const ENTRANCE := preload("res://game/boot/entrance.tscn")
const PROLOGUE := "res://game/boot/tuti_prologue.tscn"
const PROFILE := "user://progress.json"
const CAPTURES := [Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(1600, 720)]

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func _frames(count: int = 4) -> void:
	for i in count:
		await process_frame


func _tap(control: Control) -> void:
	var center := control.get_global_rect().get_center()
	# Redondeo como la prueba Android: coordenada normalizada por el viewport
	# y luego convertida en píxeles enteros de pantalla.
	var point := Vector2i(center * Vector2(root.size) / root.get_visible_rect().size)
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = point
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(1)


func _key(code: Key, shift: bool = false) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		event.shift_pressed = shift
		Input.parse_input_event(event)
		await _frames(1)


func _check_layout(entrance: Control) -> void:
	var card: Button = entrance._prologue_button
	var bounds: Rect2 = entrance.get_viewport_rect()
	var rect := card.get_global_rect()
	var map: AdventureWorldMap = entrance.world_map
	_check(card.visible and not card.disabled and rect.size.y >= 52 and bounds.encloses(rect), "Prólogo visible y pulsable")
	_check(card.text == "Mundo 0 · El farol de Tuti" and "Jugar prólogo" in card.accessibility_name, "Nombre visible y accesible")
	for control in [entrance.back_button, entrance.motion_button, entrance._title, entrance._eyebrow, entrance._status]:
		_check(not rect.intersects(control.get_global_rect()), "Sin superponer el encabezado ni el estado")
	if entrance._map_final_button.visible:
		_check(not rect.intersects(entrance._map_final_button.get_global_rect()), "No tapa el desenlace")
		_check(not entrance._status.get_global_rect().intersects(entrance._map_final_button.get_global_rect()), "No tapa el estado final")
	_check(map.world_buttons.size() == 8 and WorldCatalog.WORLDS.size() == 8, "Conserva las ocho islas")
	for i in map.world_buttons.size():
		var island := map.world_buttons[i]
		var island_rect := island.get_global_rect()
		_check(island_rect.size.y >= 52 and bounds.encloses(island_rect) and island_rect.position.y > rect.end.y,
			"Las ocho islas quedan debajo, sin solapes y pulsables")
		_check(island_rect.encloses(map._world_labels[i].get_global_rect()) and map._world_labels[i].size.x <= island_rect.size.x,
			"El nombre completo no invade otra isla")


func _fresh_map() -> Control:
	var scene: Control = ENTRANCE.instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames()
	_check(not scene._prologue_button.visible, "No se duplica como Historia de Tuti en la presentación")
	await _tap(scene.play_button)
	await _frames()
	_check(scene.page == &"map" and scene._prologue_button.has_focus(), "Toque Jugar abre el mapa con primer foco en Mundo 0")
	return scene


func _run() -> void:
	# Este guion comprueba expresamente los bloqueos de la campaña normal.
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	root.content_scale_size = Vector2i(1280, 720)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	# No reutilizamos ni sobrescribimos datos de una partida real.
	if FileAccess.file_exists(PROFILE):
		push_error("Usa un perfil de prueba aislado para validar el selector de Mundo 0.")
		quit(1)
		return
	var selector_only := "--selector-only" in OS.get_cmdline_user_args()
	var capture := "--capture" in OS.get_cmdline_user_args()
	if not selector_only:
		_check(ResourceLoader.exists(PROLOGUE, "PackedScene"), "Existe la escena jugable del prólogo independiente")
	for size in CAPTURES:
		root.size = size
		await _frames()
		var scene := await _fresh_map()
		_check_layout(scene)
		if capture:
			await RenderingServer.frame_post_draw
			var file := "user://prologue_map_%dx%d.png" % [size.x, size.y]
			_check(root.get_texture().get_image().save_png(file) == OK, "Captura guardada")
		var forest: Button = scene.world_map.world_buttons[0]
		await _key(KEY_TAB)
		_check(forest.has_focus(), "Tab desde Mundo 0 llega a Bosque")
		await _key(KEY_TAB, true)
		_check(scene._prologue_button.has_focus(), "Mayús+Tab desde Bosque vuelve a Mundo 0")
		await _key(KEY_DOWN)
		_check(forest.has_focus(), "Dirección abajo desde el prólogo lleva a Bosque")
		await _key(KEY_UP)
		_check(scene._prologue_button.has_focus(), "Dirección arriba desde Bosque lleva al prólogo")
		await _tap(scene.back_button)
		_check(scene.page == &"intro", "Inicio vuelve a la portada")
		scene.settings.menu_reduced_motion = false
		scene._apply_motion()
		# La portada V2/V3 concentra los ajustes en un icono visible. El
		# antiguo botón de movimiento pertenece al mapa, no al ciclo de portada.
		_check(scene.play_button.has_focus() and not scene.motion_button.visible, "Al volver de mapa, foco visible en JUGAR")
		await _key(KEY_TAB, true)
		_check(scene._replay_button.has_focus(), "Mayús+Tab desde JUGAR llega a Historia tras cerrar mapa")
		await _key(KEY_TAB)
		_check(scene.play_button.has_focus(), "Tab desde Historia vuelve a JUGAR")
		await _tap(scene.play_button)
		_check(scene.world_map._unlocked.count(true) == 8, "El mapa abre ocho mundos sin jugar el prólogo")
		await _tap(scene.world_map.world_buttons[2])
		await _frames(12)
		_check(current_scene is ForestAdventureMenu and current_scene.world_id == "world_03",
			"El toque en Ruinas abre su selector sin jugar el prólogo")
		current_scene.queue_free()
		await _frames()
	_check(not FileAccess.file_exists(PROFILE), "Visitar mapa o selector no añade datos de progreso limpio")

	# Perfil antiguo: simula los ocho jefes ganados, incluido Calderón.
	var archived := LevelProgress.new()
	for i in range(1, 9):
		_check(archived.record_completion("world_%02d_boss" % i, {"seconds": 84.0 + i}) == OK, "Prepara victoria anterior")
	var original := FileAccess.get_file_as_bytes(PROFILE)
	var scene := await _fresh_map()
	_check_layout(scene)
	_check(scene._map_final_button.visible and scene._map_final_button.text == "Rescatar a Tuti", "Perfil antiguo mantiene el desenlace")
	_check(scene._prologue_button.visible and scene._prologue_button.has_focus(), "Perfil antiguo puede jugar Mundo 0")
	for i in range(2, 8):
		var id: String = WorldCatalog.WORLDS[i].id
		_check(not WorldCatalog.scene_for(id, scene.world_map.progress).is_empty(), "Conserva islas desbloqueadas del perfil antiguo")
	if not selector_only:
		for attempt in 2:
			await _tap(scene._prologue_button)
			await _frames(14)
			_check(current_scene != null and current_scene.scene_file_path == PROLOGUE, "Un toque abre Mundo 0, también al rejugarlo")
			if current_scene == null or current_scene.scene_file_path != PROLOGUE:
				break
			var return_button: Button = current_scene.get("map_button")
			_check(is_instance_valid(return_button) and return_button.is_visible_in_tree(), "Volver al mapa está disponible desde la caminata")
			if not is_instance_valid(return_button):
				break
			await _tap(return_button)
			await _frames(10)
			_check(current_scene != null and current_scene.scene_file_path == ENTRANCE.resource_path, "Se vuelve al mapa auténtico")
			if current_scene == null or current_scene.scene_file_path != ENTRANCE.resource_path:
				break
			scene = current_scene
			_check(scene.page == &"map" and scene._prologue_button.visible, "El prólogo sigue visible y rejugable al volver")
	elif not ResourceLoader.exists(PROLOGUE, "PackedScene"):
		await _tap(scene._prologue_button)
		await _frames(10)
		_check(current_scene == scene and not scene._loading and not scene._prologue_button.disabled,
			"Si falta el recurso, la UI se recupera sin abrir Bosque ni quedarse bloqueada")
	if is_instance_valid(scene) and scene == current_scene:
		await _tap(scene._map_final_button)
		await _frames(10)
		_check(current_scene != null and current_scene.scene_file_path == "res://game/boot/campaign_ending.tscn", "El desenlace existente sigue abriendo por toque")
	_check(FileAccess.get_file_as_bytes(PROFILE) == original, "Selector, ir y volver no reescriben victorias")
	DirAccess.remove_absolute(PROFILE)
	if is_instance_valid(current_scene):
		current_scene.queue_free()
	await _frames()
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("SELECTOR MUNDO 0: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
