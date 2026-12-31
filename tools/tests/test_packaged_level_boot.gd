extends SceneTree
## Prueba de arranque, también ejecutable desde un directorio vacío con
## --main-pack <ZIP/PCK> --script <ruta absoluta de este archivo>.
## No utiliza recursos de tools/ ni el árbol de fuentes del juego.
var checks := 0
var failures := 0
var label := ""

func _initialize() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label + ": " + message)

func frames(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame

func touch_event(index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	root.push_input(event,true)

func drag(index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	root.push_input(event,true)

func retire(scene: Node) -> void:
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	paused = false
	var players := scene.find_children("*", "AudioStreamPlayer", true, false)
	players.append_array(scene.find_children("*", "AudioStreamPlayer2D", true, false))
	for audio in players:
		audio.stop()
	OS.delay_msec(100)
	await process_frame
	for audio in players:
		audio.stream = null
	current_scene = null
	scene.queue_free()
	OS.delay_msec(100)
	await process_frame

func _check_entrance() -> void:
	label = "entrada V3"
	for name in ["valle","colina","recuerdo_tuti","diego","ramon","bruma"]:
		check(ResourceLoader.exists("res://game/assets/textures/entrance/farol_v3/"+name+".webp","Texture2D"),"arte empaquetado "+name)
	var scene=load("res://game/boot/entrance.tscn")
	check(scene is PackedScene,"portada empaquetada")
	if not scene is PackedScene:
		return
	var title=scene.instantiate()
	root.add_child(title)
	current_scene=title
	await frames(5)
	check(is_instance_valid(title._cover) and title._cover.visible and title._cover.get_script().resource_path=="res://game/ui/menus/title_cover_farol.gd","portada V3 efectiva")
	check(title.play_button.visible and title.play_button.text=="JUGAR" and title._replay_button.visible and title._settings_button.visible,"tres controles disponibles")
	check(ResourceLoader.exists("res://game/features/story/tuti_copy.json"),"manifiesto editorial empaquetado")
	check(title._hero_title.visible and title._hero_title.title_text == "SUPER DIEGO" and title._hero_title.subtitle_text == "y los faroles de Tuti" and title._hero_title.accessibility_name == "Super Diego y los faroles de Tuti" and title._hero_title.visible_subtitle_rect().has_area(),"doble título accesible empaquetado")
	title.show_map()
	await frames(5)
	check(not title._cover.visible and not title._cover.is_processing() and title.world_map.world_buttons.size()==8 and title.world_map._unlocked.count(true)==8,"mapa accesible desde paquete")
	await retire(title)
	var selector=load("res://game/boot/forest_adventures.tscn").instantiate()
	root.add_child(selector)
	current_scene=selector
	await frames(5)
	check(selector.level_buttons.size()==4 and not selector.level_buttons[3].disabled,"fases y guardián accesibles desde paquete")
	await retire(selector)

func _run() -> void:
	await _check_entrance()
	# Cargar desde el paquete; si falta el controlador común el test debe fallar,
	# incluso aunque la exportación y la firma de Android hayan terminado.
	check(ResourceLoader.exists("res://game/features/levels/campaign_extension.gd"), "controlador V4 empaquetado")
	var catalog = load("res://game/features/world_map/forest_adventure_catalog.gd")
	var progress_script = load("res://game/core/services/level_progress.gd")
	var collection_script = load("res://game/core/services/collection_progress.gd")
	var scratch := "user://boot-smoke-%d" % OS.get_process_id()
	var progress = progress_script.new(scratch + ".json")
	for world in range(1,9):
		for phase in range(1,5):
			label = "world_%02d_level_%02d" % [world,phase] if phase < 4 else "world_%02d_boss" % world
			var path: String = catalog.scene_for(label,progress)
			var packed := load(path) as PackedScene if not path.is_empty() else null
			check(packed != null,"escena del selector accesible")
			if packed == null: continue
			var scene = packed.instantiate()
			scene.collection_progress = collection_script.new(scratch + ".collection")
			root.add_child(scene)
			current_scene = scene
			await frames(4)
			check(is_instance_valid(scene._music) and scene._music.playing and scene._music.stream != null and scene._music.stream.resource_path == "res://game/assets/audio/music/world_%02d.ogg" % world,"música del mundo iniciada")
			check(is_instance_valid(scene._camera) and scene._camera.enabled,"cámara inicializada")
			check(is_instance_valid(scene._top_panel) and scene._top_panel.is_visible_in_tree() and is_instance_valid(scene._hud_title),"HUD superior visible")
			var ui = scene.touch
			check(is_instance_valid(ui) and ui.is_visible_in_tree() and ui.input_source == scene.player.controls and scene.player.controls.enabled and not paused,"controles inicializados")
			if phase < 4:
				check(is_instance_valid(scene._journey_hud) and scene.stage.has_meta(&"campaign_expansion_v4") and scene._journey_model != null,"ampliación y HUD de viaje activos")
				if is_instance_valid(ui) and scene.player.controls.enabled:
					# Perfil aislado y distribución actual por defecto; no escribir preferencias.
					var from := Vector2(220,520)
					var start: float = scene.player.position.x
					touch_event(0,from,true)
					drag(0,from+Vector2(120,0))
					await frames(16)
					var right: float = scene.player.position.x
					check(right > start+8,"desplazamiento táctil hacia delante")
					touch_event(0,from+Vector2(120,0),false)
					await frames(3)
					touch_event(1,from,true)
					drag(1,from-Vector2(130,0))
					await frames(28)
					# En Hielo el desplazamiento puede seguir hacia delante por el
					# deslizamiento; comprobar la entrada real negativa sin exigir
					# una frenada que contradiga la spec de ese mundo.
					if world == 4:
						check(scene.player.controls.horizontal() < -0.5,"entrada táctil hacia atrás recibida sobre hielo")
					else:
						check(scene.player.position.x < right-5,"desplazamiento táctil hacia atrás")
					touch_event(1,from-Vector2(130,0),false)
			else:
				var guardian = scene.stage.get("boss")
				check(is_instance_valid(guardian) and is_instance_valid(guardian.actor)
					and is_instance_valid(guardian.actor.rig) and guardian.actor.sprite.texture != null,
					"actor del guardián y atlas aprobado inicializados desde el paquete")
				if is_instance_valid(guardian) and is_instance_valid(guardian.actor):
					check(guardian.actor.has_method("visual_bounds_local") and guardian.actor.has_method("weak_point_local")
						and is_instance_valid(scene._guardian_edges_v3) and is_instance_valid(scene._guardian_reforcements_v3)
						and ResourceLoader.exists("res://game/assets/textures/characters/guardian_reinforcements_v3/world_%02d.webp" % world,"Texture2D")
						and ResourceLoader.exists("res://game/assets/textures/characters/guardian_reinforcements_v3/boca_%02d.webp" % world,"Texture2D")
						and ResourceLoader.exists("res://game/assets/textures/characters/guardian_reinforcements_v3/salida_%02d.webp" % world,"Texture2D")
						and FileAccess.file_exists("res://game/assets/textures/characters/guardian_reinforcements_v3/minion_geometry.json"),
						"actuación, bordes y recursos de refuerzo disponibles desde el paquete")
			print("BOOT ",label," checks=",checks," failures=",failures)
			await retire(scene)
	print("PACKAGED BOOT: ",checks," checks, ",failures," failures")
	quit(int(failures > 0))
