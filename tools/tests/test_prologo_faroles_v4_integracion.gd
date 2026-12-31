extends SceneTree
## Punta a punta; todos los cambios de escena y todas las acciones se disparan por los controles reales.
## Ejecutar con SUPER_DIEGO_QA_V4_PROFILE=<raíz desechable> y XDG_DATA_HOME=<raíz desechable>/data.
## No modifica perfiles existentes. Funciona como script externo al PCK sin importar res://tools/.
const TITLE := "res://game/boot/entrance.tscn"
const PROLOGUE := "res://game/boot/tuti_prologue.tscn"
const FOREST := "res://game/boot/main.tscn"
const ENDING := "res://game/boot/campaign_ending.tscn"
const MARKER := "user://tuti_story.cfg"
const RECORD := "user://progress.json"
const COLLECTION := "user://collection.json"
const CATALOG := preload("res://game/features/world_map/forest_adventure_catalog.gd")
const LEVELS := preload("res://game/core/services/level_progress.gd")
const ITEMS := preload("res://game/core/services/collection_progress.gd")
var checks := 0
var failed := 0
var hz := 60
var legacy := false
var route := "skip"
var completed_flow := false
var walking := false
var forbidden := "abu" + "ela"
var screen_hits: Dictionary = {}
var level_bytes := PackedByteArray()
var collection_bytes := PackedByteArray()


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failed += 1
	print("%s %s" % ["OK" if condition else "FALLO", label])


func _step(count := 3) -> void:
	for _i in count:
		await process_frame


func _scene(path: String, timeout_ms := 30000) -> Node:
	var deadline := Time.get_ticks_msec() + timeout_ms
	while Time.get_ticks_msec() < deadline:
		if is_instance_valid(current_scene) and current_scene.scene_file_path == path:
			await _step(3)
			return current_scene
		await process_frame
	_check(false, "Cargar escena " + path)
	return null


func _tap(control: Control) -> bool:
	if not is_instance_valid(control) or not control.is_visible_in_tree() or not control.get_global_rect().has_area():
		_check(false, "Botón visible y con superficie física de pulsación")
		return false
	var position := control.get_global_rect().get_center()
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = position
		event.pressed = down
		root.push_input(event, true)
		await process_frame
	await _step(2)
	return true


func _scan_surface(node: Node, where: String) -> void:
	# Los identificadores internos nunca son texto del jugador, las descripciones sí.
	if node is CanvasItem and not node.is_visible_in_tree():
		return
	if node is CanvasLayer and not node.visible:
		return
	if node is Control:
		var words := "%s %s %s" % [node.accessibility_name, node.accessibility_description, node.tooltip_text]
		if node is Label or node is Button or node is RichTextLabel:
			words += " " + str(node.text)
		if forbidden in words.to_lower():
			screen_hits["%s / %s" % [where, str(node.get_path())]] = words.strip_edges()
	for child in node.get_children():
		_scan_surface(child, where)


func _button_named(node: Node, words: String) -> Button:
	if node is Button and node.accessibility_name == words and node.is_visible_in_tree():
		return node
	for child in node.get_children():
		var found := _button_named(child, words)
		if is_instance_valid(found):
			return found
	return null


func _bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()


func _valid_marker() -> bool:
	var cfg := ConfigFile.new()
	return FileAccess.file_exists(MARKER) and cfg.load(MARKER) == OK and cfg.get_sections() == PackedStringArray(["story"]) and cfg.get_section_keys("story") == PackedStringArray(["prologue_seen"]) and cfg.get_value("story", "prologue_seen", false) == true


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	hz = 30 if "--hz=30" in args else 60
	legacy = "--legacy" in args
	walking = "--marcha" in args
	route = "directa" if "--directa" in args else ("exploracion" if "--exploracion" in args else "skip")
	root.size = Vector2i(640, 360) if hz == 30 else Vector2i(1280,720)
	root.content_scale_size = root.size
	Engine.physics_ticks_per_second = hz
	var isolated := OS.get_environment("SUPER_DIEGO_QA_V4_PROFILE").simplify_path()
	if isolated.length() < 5 or not isolated.is_absolute_path() or not OS.get_user_data_dir().simplify_path().begins_with(isolated.trim_suffix("/") + "/"):
		printerr("Se requiere perfil temporal vacío en SUPER_DIEGO_QA_V4_PROFILE; no se ha escrito nada.")
		quit(2)
		return
	for path in [MARKER, RECORD, COLLECTION, "user://controls.cfg"]:
		if FileAccess.file_exists(path):
			printerr("Perfil no vacío: no se ha escrito nada.")
			quit(2)
			return
	if walking:
		var cfg:=ConfigFile.new()
		cfg.set_value("controls","touch_layout_revision",1)
		cfg.set_value("controls","automatic_run",false)
		cfg.set_value("controls","classic_touch",false)
		cfg.set_value("controls","left_handed",true)
		_check(cfg.save("user://controls.cfg")==OK,"Perfil de marcha: cruceta física zurda, sin carrera automática")
	print("Perfil: %s · %d Hz · %s" % ["histórico" if legacy else "nuevo", hz, root.size])
	if legacy:
		var record := LEVELS.new()
		var items := ITEMS.new()
		_check(record.record_completion("world_01_level_01", {"leaves":41,"seconds":83.5,"keys":3,"secret_discovered":true}) == OK
			and record.record_completion("world_08_boss", {"seconds":102.25,"keys":0}) == OK, "Partida histórica: dos resultados reales, uno con secreto")
		items.register_level("world_01_level_01", {"world_01_level_01_leaf_17":"leaf"})
		_check(items.collect_item("world_01_level_01", "world_01_level_01_leaf_17", "leaf"), "Colección histórica guardada por el servicio real")
	level_bytes = _bytes(RECORD)
	collection_bytes = _bytes(COLLECTION)
	await _exercise()
	_check(completed_flow,"El flujo solicitado alcanzó su último control físico")
	_check(_bytes(RECORD) == level_bytes and _bytes(COLLECTION) == collection_bytes,
		"Récords y colección no se crean ni se reescriben (comparación byte a byte)")
	_check(screen_hits.is_empty(), "Nombre canónico en superficies visibles y accesibles: " + str(screen_hits))
	if is_instance_valid(current_scene):
		var last_scene:=current_scene
		last_scene.process_mode=Node.PROCESS_MODE_DISABLED
		paused=false
		var players:=last_scene.find_children("*","",true,false).filter(func(n):
			return n is AudioStreamPlayer or n is AudioStreamPlayer2D or n is AudioStreamPlayer3D)
		for player in players:
			player.stop()
		await _step(3)
		OS.delay_msec(130)
		for player in players:
			player.stream=null
		await _step(3)
		OS.delay_msec(130)
		current_scene=null
		last_scene.queue_free()
	await _step(5)
	if failed == 0:
		print("V4 INTEGRACION: %d/%d OK" % [checks, checks])
	else:
		print("V4 INTEGRACION: %d/%d; %d fallos" % [checks-failed, checks, failed])
	quit(0 if failed == 0 else 1)


func _exercise() -> void:
	var boot_path: String = ProjectSettings.get_setting("application/run/main_scene", "")
	if boot_path.begins_with("uid://"):
		boot_path = ResourceUID.get_id_path(ResourceUID.text_to_id(boot_path))
	_check(boot_path == "res://game/boot/startup.tscn" and ProjectSettings.get_setting("application/config/name") == "Super Diego", "Usa el arranque y el nombre de paquete de producción")
	if change_scene_to_file(boot_path) != OK:
		_check(false, "Arrancar el proyecto exportable")
		return
	var boot: Node = await _scene(boot_path)
	if not is_instance_valid(boot):
		return
	var film: Node = boot.find_child("LoadingFilm", true, false)
	_check(is_instance_valid(film), "La película se monta antes de la portada")
	if not is_instance_valid(film): return
	_scan_surface(film, "carga")
	if not await _tap(film._skip): return
	var menu: Node = await _scene(TITLE)
	if not is_instance_valid(menu): return
	_scan_surface(menu, "portada")
	var logo: Control = menu.find_child("SuperDiegoTitle", true, false)
	_check(is_instance_valid(logo) and logo.is_visible_in_tree() and logo.accessibility_name == "Super Diego y los faroles de Tuti", "Doble título anunciado en una sola frase")
	_check(menu.play_button.is_visible_in_tree() and menu._replay_button.is_visible_in_tree() and menu._settings_button.is_visible_in_tree(), "JUGAR, Historia y Ajustes disponibles al arrancar")
	if not await _tap(menu._settings_button): return
	_check(menu._settings_panel.is_visible_in_tree(), "Ajustes se abren desde la portada")
	if not await _tap(menu._settings_done): return
	_check(menu.play_button.is_visible_in_tree(), "Salir de ajustes devuelve JUGAR")
	if not await _tap(menu._replay_button): return
	_check(menu.page == &"film" and is_instance_valid(menu._film), "Historia vuelve a abrir el vídeo tras el arranque")
	if not is_instance_valid(menu._film) or not await _tap(menu._film._skip): return
	_check(menu.page == &"intro" and menu._replay_button.has_focus(), "Volver de Historia restituye el foco al mismo acceso")
	if not await _tap(menu.play_button): return
	_scan_surface(menu, "mapa")
	_check(menu.page == &"map" and menu._prologue_button.has_focus(), "JUGAR abre el mapa y enfoca el prólogo opcional")
	_check(menu.world_map.world_buttons.size() == 8 and menu._prologue_button.is_visible_in_tree(), "Nueve accesos distintos: prólogo y ocho mundos")
	var ids: Dictionary = {}
	for n in range(1,9):
		var id := "world_%02d" % n
		var b: Button = menu.world_map.world_buttons[n-1]
		var list := CATALOG.levels_for(id)
		var present := list.size() == 4 and b.is_visible_in_tree() and not b.disabled
		for i in list.size():
			var entry: Dictionary = list[i]
			var key := id + ("_boss" if i == 3 else "_level_%02d" % (i+1))
			present = present and entry.id == key and not ids.has(key) and ResourceLoader.exists(entry.scene, "PackedScene")
			ids[key] = true
		_check(present, "%s: tres aventuras y un guardián accesibles en el catálogo, con sus escenas originales" % id)
	_check(ids.size() == 32, "24 aventuras y ocho guardianes, con 32 identificadores únicos")
	if "--atajo" in OS.get_cmdline_user_args():
		if not await _tap(menu.world_map.world_buttons[0]): return
		var stage_choice: Node = await _scene("res://game/boot/forest_adventures.tscn")
		if not is_instance_valid(stage_choice) or not await _tap(stage_choice.level_buttons[0]): return
		var first: Node = await _scene(FOREST)
		if not is_instance_valid(first): return
		var hint=first.stage.get_node_or_null("TutiStoryTrail")
		_scan_surface(first,"entrada abreviada")
		_check(is_instance_valid(hint) and hint.opening==(not legacy),"El acceso directo explica el rescate solo a quien no tiene historia previa")
		if not legacy and is_instance_valid(hint):
			_check(hint.notice_visible() and "cinta" in str(hint._banner.line_label.text),"La pista abreviada es visible y habla de la misma cinta")
		_check(not FileAccess.file_exists(MARKER),"Ir directamente a la fase no falsea el marcador de M0")
		completed_flow=true
		return
	if legacy:
		_check(menu._map_final_button.is_visible_in_tree(), "El mapa respeta la victoria histórica de Calderón")
		if not await _tap(menu._map_final_button): return
		var ending: Node = await _scene(ENDING)
		if not is_instance_valid(ending): return
		_scan_surface(ending, "final")
		_check(is_instance_valid(ending.hero) and is_instance_valid(ending.tuti) and ending.phase == 0, "Abrir el desenlace carga personajes y puente jugables, no créditos automáticos")
		if not await _tap(ending._banner.skip_button): return
		menu = await _scene(TITLE)
		if not is_instance_valid(menu): return
	else:
		_check(not menu._map_final_button.is_visible_in_tree(), "El final narrativo no equivale a desbloquear todos los niveles")
	if not await _tap(menu._prologue_button): return
	var prologue: Node = await _scene(PROLOGUE)
	if not is_instance_valid(prologue): return
	_scan_surface(prologue, "M0 inicial")
	_check(prologue.lit_count == 0 and prologue.hero.controls.enabled and not FileAccess.file_exists(MARKER), "M0 es jugable; entrar no marca visto ni enciende faroles")
	if not await _tap(prologue.map_button): return
	menu = await _scene(TITLE)
	if not is_instance_valid(menu): return
	_check(menu.page == &"map" and not FileAccess.file_exists(MARKER), "Abandonar M0 devuelve al mapa sin marcar visto")
	if not await _tap(menu._prologue_button): return
	prologue = await _scene(PROLOGUE)
	if not is_instance_valid(prologue): return
	if not await _tap(prologue.skip_button): return
	_scan_surface(prologue, "M0 omitido")
	_check(prologue.phase == 2 and prologue.lit_count == 0 and prologue.continue_button.has_focus() and _valid_marker(), "Omitir desde el primer instante da objetivo y solo guarda el marcador compatible")
	var marker_first := _bytes(MARKER)
	if not await _tap(prologue.map_button): return
	menu = await _scene(TITLE)
	if not is_instance_valid(menu): return
	if not await _tap(menu._prologue_button): return
	prologue = await _scene(PROLOGUE)
	if not is_instance_valid(prologue): return
	_check(prologue.phase == 0 and prologue.lit_count == 0 and _valid_marker(), "Un perfil que ya vio u omitió la historia puede rejugarla, sin arrastrar estado de faroles")
	if route == "skip":
		if not await _tap(prologue.skip_button): return
	else:
		if not await _ride(prologue): return
	if not await _tap(prologue.continue_button): return
	var forest: Node = await _scene(FOREST)
	if not is_instance_valid(forest): return
	_scan_surface(forest, "Bosque en juego")
	_check(forest.stage.DEFINITION.level_id == "world_01_level_01" and forest.player.controls.enabled
		and forest.stage.level_keys.size() == 3 and forest.stage.checkpoint_positions().size() == 2, "Entrar físicamente a Bosque 1-1 preserva controles, tres llaves y dos faroles")
	var trail: Node = forest.stage.get_node_or_null("TutiStoryTrail")
	_check(is_instance_valid(trail) and not trail.opening and not forest.player.dead, "Bosque no repite el secuestro cuando el prólogo fue omitido")
	var pause := _button_named(forest, "Pausa y opciones")
	if not await _tap(pause): return
	_scan_surface(forest, "Bosque en pausa")
	_check(forest._pause_summary.is_visible_in_tree() and str(forest._pause_summary.text).begins_with("Rescata a Tuti"), "La pausa real dice a quién rescatar")
	if not await _tap(forest._resume_button): return
	_check(not forest._pause_summary.is_visible_in_tree() and forest.player.controls.enabled and _bytes(MARKER) == marker_first,
		"Reanudar devuelve control; rejugar y omitir no reescribe el marcador")
	if legacy:
		if not await _visit_swamp_from_forest(forest): return
	completed_flow = true


func _visit_swamp_from_forest(forest: Node) -> bool:
	if not await _tap(_button_named(forest,"Pausa y opciones")): return false
	var map_button: Button
	for control in forest._actions.get_children():
		if control is Button and control.text=="Mapa de mundos":
			map_button=control
	if not await _tap(map_button): return false
	var menu: Node = await _scene(TITLE)
	if not is_instance_valid(menu) or not await _tap(menu.world_map.world_buttons[5]): return false
	var stages: Node = await _scene("res://game/boot/campaign/world_06/menu.tscn")
	if not is_instance_valid(stages) or not await _tap(stages.level_buttons[2]): return false
	var list := CATALOG.levels_for("world_06")
	var swamp: Node = await _scene(list[2].scene)
	if not is_instance_valid(swamp): return false
	_scan_surface(swamp,"Pantano 6-3")
	var expansions: Dictionary=swamp.stage.get_meta(&"campaign_expansion_v4",{})
	var chapter: Dictionary={}
	for value: Dictionary in expansions.get("chapters",[]):
		if str(value.id).ends_with("vivero-"+forbidden): chapter=value
	_check(not chapter.is_empty() and chapter.name=="Vivero de Tuti","6-3 carga el capítulo real con nombre canónico e ID anterior")
	if chapter.is_empty(): return false
	var model: RefCounted=swamp._journey_model
	var x := (Vector2(chapter.start).x+Vector2(chapter.end).x)*0.5
	var index: int=model.corridor.zone_at(x)
	_check(index>=0 and str(model.corridor.zones[index].name)=="Vivero de Tuti",
		"El consumidor de orientación de la fase resuelve el tramo final con el nombre actualizado")
	return true


func _finger(at: Vector2, down: bool, index: int) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = down
	root.push_input(event,true)


func _ride(scene: Node) -> bool:
	# Sondas de distancia son SOLO observación. Nunca se setea posición, velocidad, lámpara ni señal.
	var right: Vector2 = scene.touch.control_rect(&"right").get_center()
	var left: Vector2 = scene.touch.control_rect(&"left").get_center()
	var jump: Vector2 = scene.touch.control_rect(&"jump").get_center()
	var gestural: bool = scene._settings.classic_touch
	var gesture_start := Vector2(root.get_visible_rect().size.x*0.23, root.get_visible_rect().size.y*0.70)
	if gestural:
		right=gesture_start+Vector2(70,0)
		left=gesture_start-Vector2(70,0)
	var touches := 0
	var stopwatch := 0
	var walk := 0
	var capture_start := 0
	var capture_end := 0
	var reached: Array[float] = []
	var last_lit := 0
	var goals: Array = [13580.0] if route=="directa" else [
		1150.0,720.0,3570.0,2550.0,3570.0,7040.0,5840.0,7040.0,
		9560.0,8460.0,9560.0,12630.0,12160.0,13580.0]
	var step_index := 0
	var dir := 0
	var jumping := 0
	var jump_cd := 0
	var idle := 0
	var heard := 0
	var listen := "--escuchar" in OS.get_cmdline_user_args()
	var help_string := ""
	while scene.phase!=2 and stopwatch<hz*185:
		# Variante voluntaria: soltar el mando solo mientras los personajes hablan
		# realmente, hasta que el reproductor de diálogo libera el último turno.
		# No hay esperas prefijadas y esta variante no se usa para la ruta directa.
		if route=="exploracion" and listen and scene.phase==0 and not str(scene._dialogue.active_speaker).is_empty():
			if dir!=0:
				_finger(right if dir==1 else left,false,41)
				dir=0
			if jumping>0:
				_finger(jump,false,42)
				jumping=0
			await physics_frame
			await process_frame
			stopwatch+=1
			heard+=1
			continue
		var x: float = scene.hero.position.x
		var goal: float = goals[mini(step_index,goals.size()-1)]
		var desired := -1 if goal<x-12.0 else 1
		if scene.phase==0:
			walk+=1
			var crossed := (dir==1 and x>=goal-12.0) or (dir==-1 and x<=goal+12.0)
			if step_index<goals.size()-1 and crossed:
				step_index+=1
				goal = goals[step_index]
				desired = -1 if goal<x-12.0 else 1
			if dir!=desired:
				if dir!=0: _finger(right if dir==1 else left,false,41)
				if gestural:
					_finger(gesture_start,true,41)
					var drag:=InputEventScreenDrag.new()
					drag.index=41
					drag.position=right if desired==1 else left
					drag.relative=drag.position-gesture_start
					root.push_input(drag,true)
				else:
					_finger(right if desired==1 else left,true,41)
				dir=desired
				touches+=1
			# Únicamente en la exploración: probar las entradas elevadas de los dos desvíos con Salto.
			if route=="exploracion" and jumping==0 and jump_cd<=0 and scene.hero.is_on_floor():
				if ((x>=2520 and x<3500) or (x>=8500 and x<9380)) and dir==1:
					_finger(jump,true,42)
					jumping=maxi(2,roundi(hz*0.21))
					jump_cd=roundi(hz*0.47)
			if absf(scene.hero.velocity.x)<6.0: idle+=1
		else:
			if capture_start==0: capture_start=stopwatch
		if jumping>0:
			jumping-=1
			if jumping==0: _finger(jump,false,42)
		jump_cd-=1
		await physics_frame
		await process_frame
		stopwatch+=1
		if scene.lit_count!=last_lit:
			reached.append(float(stopwatch)/hz)
			last_lit=scene.lit_count
		if stopwatch%hz==0: _scan_surface(scene,"M0 "+route)
		if scene.phase==2: capture_end=stopwatch
	if dir!=0: _finger(right if dir==1 else left,false,41)
	if jumping>0: _finger(jump,false,42)
	for st in scene._route.stations:
		help_string+=str(st.cause)+";"
	print("V4 RITMO ",JSON.stringify({"ruta":route,"hz":hz,"mando":"cruceta zurda a pie" if walking else "gesto/carrera por defecto","tiempo_s":float(stopwatch)/hz,
		"marcha_s":float(walk)/hz,"escolta_s":float(capture_end-capture_start)/hz,
		"escucha_voluntaria_s":float(heard)/hz,"marcha_casi_inmovil_s":float(idle)/hz,"reacciones_s":reached,"causas":help_string,
		"ramales_altos":scene._route.vistas,"inversiones_y_salida":touches}))
	_check(scene.phase==2 and scene.lit_count==3 and reached.size()==3 and not scene.hero.dead,"Los tres sucesos y la escolta son alcanzables sin teletransporte")
	_check(capture_start>0 and capture_end>capture_start and scene._capture.guardians.size()==8 and scene._capture.ribbon_deposited, "Los ocho guardianes salen con Tuti y su nudo queda en la rama")
	if route=="directa":
		_check(float(stopwatch)/hz<=90.0,"La ruta directa jugada y el traslado juntos no sobrepasan 90 segundos")
	else:
		_check(step_index==goals.size()-1 and touches>=7,"Exploración con retornos ante los faroles y dos desvíos, sin espera cronometrada")
	return scene.phase==2
