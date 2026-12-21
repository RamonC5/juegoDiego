extends SceneTree
## Independencia: escena de arranque → mapa → tarjeta → pulgar de movimiento → pausa → mapa.
## La GUI de escritorio recibe eventos de puntero; en la partida se inyectan eventos táctiles explícitos.
const FILM := preload("res://game/boot/entrance_film.gd")
const ENTRANCE := "res://game/boot/entrance.tscn"
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var stored := ""
var seen: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	stored = args[0] if not args.is_empty() else ""
	if not stored.is_empty():
		DirAccess.make_dir_recursive_absolute(stored)
	root.size = Vector2i(1280,720)
	root.content_scale_size = Vector2i(1280,720)
	var boot_path: String = ProjectSettings.get_setting("application/run/main_scene")
	_check(change_scene_to_file(boot_path) == OK, "Arranque real configurado por el proyecto")
	var boot := await _await_scene(boot_path)
	if boot == null:
		_end()
		return
	var film: Node = boot.get("_film")
	_check(is_instance_valid(film) and film.get("_video").stream != null, "Película de Tuti visible en carga fría")
	if is_instance_valid(film):
		await _tap(film.get("_skip"))
	var title: Node = await _await_scene(ENTRANCE)
	if title == null:
		_end()
		return
	_check(title.get("page") == &"intro", "Saltar vuelve al menú principal real")
	await _tap(title.get("play_button"))
	_check(title.get("page") == &"map", "Jugar ahora abre el mapa")
	for world in [1,4,8]:
		for phase in [1,2,3]:
			var id := "world_%02d_level_%02d" % [world,phase]
			title = current_scene
			if not is_instance_valid(title) or title.get("page") != &"map":
				_check(false,id + " mapa de mundos perdido")
				_end()
				return
			var map: Node = title.get("world_map")
			var profile: LevelProgress = map.get("progress")
			var world_id := "world_%02d" % world
			var map_scene := WorldCatalog.scene_for(world_id,profile)
			await _tap(map.get("world_buttons")[world-1])
			var cards := (await _await_scene(map_scene)) as ForestAdventureMenu
			if not is_instance_valid(cards):
				_end()
				return
			var choice := cards.level_buttons[phase-1]
			var expected := ForestAdventureCatalog.scene_for(id,cards.progress)
			_check(not choice.disabled and choice.get_node("ImagenFase").visible
				and root.get_visible_rect().encloses(choice.get_global_rect()),
				id + " tarjeta visible y jugable sin completar otra")
			await _tap(choice.get_node("ImagenFase"))
			var instance := await _await_scene(expected)
			if not is_instance_valid(instance):
				_end()
				return
			seen.append(id)
			var stage: ForestStage = instance.get("stage")
			var hero: DiegoPlayer = instance.get("player")
			_check(stage.checkpoint_positions().size() == 2 and stage.level_keys.size() == 3 and not stage.completed,
				id + " conserva dos faroles, tres llaves y progreso inicial")
			var settings: ControlSettings = instance.get("settings")
			_check(settings.classic_touch and not settings.left_handed, id + " controles clásicos nuevos")
			# Esta ruta no toca posición, velocidad, colisión ni input virtual.
			var old_x := hero.position.x
			_touch(Vector2(205,499),true)
			var drag := InputEventScreenDrag.new()
			drag.index = 4
			drag.position = Vector2(349,499)
			drag.relative = Vector2(144,0)
			root.push_input(drag,true)
			for i in 12:
				await physics_frame
			_touch(drag.position,false)
			_check(hero.position.x > old_x + 12.0 and not hero.dead,id + " responde a arrastre clásico real")
			if not stored.is_empty():
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				_check(img != null and img.save_jpg(stored.path_join(id+".jpg"),0.85) == OK,id + " captura de entrada real")
			var pause := _button(instance,"Pausa y opciones", true)
			_check(is_instance_valid(pause),id + " botón visible de pausa")
			if not is_instance_valid(pause):
				_end()
				return
			await _tap(pause)
			var map_button := _button(instance,"Mapa de mundos",false)
			_check(paused and is_instance_valid(map_button),id + " pausa ofrece volver al mapa")
			if not is_instance_valid(map_button):
				_end()
				return
			await _tap(map_button)
			title = await _await_scene(ENTRANCE)
			_check(is_instance_valid(title) and title.get("page") == &"map" and not paused,
				id + " mapa recuperado y juego fuera de pausa")
			if not is_instance_valid(title):
				_end()
				return
			var after_profile: LevelProgress = title.get("world_map").get("progress")
			_check(after_profile.levels.is_empty(),id + " entrar no crea victorias")
	_check(seen.size() == 9, "Las nueve aventuras abren por arranque, mapa y selector")
	await CLEANUP.flush(self)
	_end()


func _await_scene(path: String) -> Node:
	var limit := Time.get_ticks_msec() + 7000
	while Time.get_ticks_msec() < limit:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.scene_file_path == path:
			await process_frame
			await process_frame
			return current_scene
	_check(false,"Expiró la carga de " + path)
	return null


func _tap(control: Control) -> void:
	var p := control.get_global_rect().get_center()
	for down in [true,false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = p
		click.pressed = down
		root.push_input(click,true)
		await process_frame
	for i in 3:
		await process_frame


func _touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 4
	event.position = at
	event.pressed = down
	root.push_input(event,true)


func _button(from: Node, label: String, accessibility: bool) -> Button:
	for child in from.get_children():
		if child is Button and child.is_visible_in_tree() and (child.accessibility_name if accessibility else child.text) == label:
			return child
		var candidate := _button(child,label,accessibility)
		if candidate != null:
			return candidate
	return null


func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO",label])


func _end() -> void:
	print("PORTADA / MAPA / PARTIDA: %d comprobaciones, %d fallos. %s" % [checks,failures,seen])
	quit(int(failures > 0))
