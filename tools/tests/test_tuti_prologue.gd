extends SceneTree
## Todas las acciones de movimiento pasan por InputEventScreenTouch/Drag,
## la cruceta de producción y el cuerpo real. Los perfiles son temporales.
const PROLOGUE := preload("res://game/boot/tuti_prologue.tscn")
const ROUTE := preload("res://game/features/story/prologue_route.gd")
const STORY := preload("res://game/features/story/campaign_story.gd")
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
const STATION := preload("res://game/features/story/prologue_lantern_station.gd")
const COPY := preload("res://game/features/story/tuti_copy.json").data
const ID := 37
var story_file := "user://tuti-prologue-test-%d.cfg" % OS.get_process_id()
var captured := ""
var hz := 60
var checks := 0
var _frames_total := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, words: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", words])


func _step(count: int) -> void:
	for i in maxi(1,roundi(count*hz/60.0)):
		_frames_total+=1
		if _frames_total>hz*280:
			push_error("Prólogo bloqueado: se agotó el presupuesto de 280 s de simulación")
			quit(1)
			await process_frame
			return
		await physics_frame
		await process_frame


func _mount() -> Node2D:
	var scene: Node2D = PROLOGUE.instantiate()
	scene.story_path = story_file
	var old := current_scene
	root.add_child(scene)
	current_scene = scene
	if old != null:
		old.queue_free()
	await _step(6)
	return scene


func _run() -> void:
	hz = 30 if "--hz=30" in OS.get_cmdline_user_args() else 60
	Engine.physics_ticks_per_second = hz
	print("MUNDO 0: ",hz," Hz de física real")
	var args := OS.get_cmdline_user_args()
	var view := Vector2i(640,360) if "--compact" in args else (Vector2i(960,720) if "--4x3" in args else Vector2i(1280,720))
	root.size = view
	root.content_scale_size = view
	captured = OS.get_environment("SUPER_DIEGO_PROLOGUE_CAPTURE")
	STORY.introduction_seen = false
	if FileAccess.file_exists(story_file):
		DirAccess.remove_absolute(story_file)
	var levels := _snapshot(LevelProgress.new().path)
	var collection := _snapshot(CollectionProgress.new().path)
	await _walk_whole_prologue()
	await _exercise_lanterns()
	await _skip_replay_and_enter_forest()
	await _return_wo_mark()
	_check(_snapshot(LevelProgress.new().path) == levels, "El recorrido no reescribe los récords de la campaña")
	_check(_snapshot(CollectionProgress.new().path) == collection, "El recorrido no toca la colección ni el vestuario")
	if FileAccess.file_exists(story_file):
		DirAccess.remove_absolute(story_file)
	await CLEAN.flush(self)
	print("MUNDO 0: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _walk_whole_prologue() -> void:
	var scene: Node2D = await _mount()
	var actor_turns: Array[String] = [scene._dialogue.active_speaker]
	scene._dialogue.spoken.connect(func(speaker: String, _words: String): actor_turns.append(speaker))
	var floor_anchors := 0
	for child: Node in scene._route.get_children():
		if child.has_meta("root_pixel_y") and child is Sprite2D:
			var root_offset: float = child.offset.y + float(child.get_meta("root_pixel_y"))
			var floor_offset: float = child.position.y - ROUTE.height_at(child.position.x)
			if absf(root_offset) < 0.1 and floor_offset >= 0.0 and floor_offset <= 8.0:
				floor_anchors += 1
	_check(floor_anchors == ROUTE.TREE_FOCI.size(), "Los 16 árboles se anclan por sus raíces visibles, no por el borde transparente")
	_check(scene._dialogue.active_speaker == "Diego" and scene._dialogue.stream.get_length() > 1.0,
		"Diego inicia la conversación con una pista de voz de la APK")
	var hero: DiegoPlayer = scene.hero
	var touch: HeroTouchControls = scene.touch
	scene._settings.classic_touch = false
	scene._settings.automatic_run = false
	scene._settings.left_handed = false
	scene._apply_settings()
	touch.refresh()
	await _step(4)
	_check(scene.lit_count == 0 and not FileAccess.file_exists(story_file), "Tres faroles apagados al inicio; sin escritura de perfil")
	_check(scene.skip_button.visible and scene.map_button.visible and not scene.continue_button.is_visible_in_tree(),
		"El jugador puede omitir o volver al mapa en el primer cuadro")
	_check(touch.visible and scene._route._lamps.size() == 3 and not hero.dead, "Escena real de Diego, con mandos y suelo continuo")
	_check(get_nodes_in_group("checkpoint").is_empty(), "Ninguna de las luces es un punto de guardado")
	for down: bool in [true, false]:
		var run := InputEventJoypadButton.new()
		run.button_index = JOY_BUTTON_B
		run.pressed = down
		root.push_input(run, true)
	await _step(3)
	_check(current_scene == scene and scene.phase == 0, "Carrera con B no abandona el prólogo")
	await _capture("01-el-farol-de-tuti")
	var before_turn: float = scene._dialogue._remaining
	var before_actor: Vector2 = hero.position
	scene.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _step(12)
	_check(paused and not hero.controls.enabled and hero.position==before_actor and is_equal_approx(scene._dialogue._remaining,before_turn),"Un aviso del sistema pausa cuerpo y diálogo en el mismo instante")
	scene.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	await _step(1)
	_check(not paused and hero.controls.enabled and scene._dialogue._remaining<=before_turn,"El audio y el control se reanudan sin volver a iniciar el turno")
	var origin := hero.position
	var right := touch.control_rect(&"right").get_center()
	_touch(right, true)
	await _step(34)
	var furthest := hero.position.x
	_check(furthest >= origin.x + 85.0, "Pulsar la cruceta real desplaza al Diego del prólogo")
	var left := touch.control_rect(&"left").get_center()
	_drag(right, left)
	await _step(29)
	_check(hero.position.x <= furthest - 67.0, "Invertir mediante arrastre permite volver por el sendero")
	_drag(left, right)
	await _step(26)
	var jump := touch.control_rect(&"jump").get_center()
	var starting_y := hero.position.y
	_touch(jump, true, ID + 1)
	await _step(9)
	_check(hero.position.y < starting_y - 19.0 and hero.velocity.x > 0.0, "El otro pulgar puede saltar sin soltar Dirección")
	_touch(jump, false, ID + 1)
	_touch(right, false)
	await _step(30)
	var cutoff := 0
	var last := 0
	var alive := true
	var crossed_bridge := false
	var seen_calderon := false
	var attempted_capture := false
	var motion_ticks := 0
	var boss_visible_for := 0
	var saw_open_cage := false
	var saw_closed_cage := false
	var saw_tow := false
	var max_contact_error := 0.0
	var saw_alternation: Dictionary = {}
	var attach_error := 0.0
	var observed_stages := [false,false,false]
	var images: Array[bool] = [false,false,false]
	_touch(right, true)
	while scene.phase != 2 and cutoff < 95*hz:
		await _step(1)
		cutoff += 1
		alive = alive and not hero.dead
		if scene.phase == 0:
			motion_ticks += 1
			saw_alternation[scene.tuti.planted_foot] = true
			max_contact_error = maxf(max_contact_error, absf(scene.tuti.position.y - ROUTE.height_at(scene.tuti.position.x)))
			crossed_bridge = crossed_bridge or (hero.position.x > ROUTE.BRIDGE.x and hero.position.x < ROUTE.BRIDGE.y and hero.is_on_floor())
		if scene.phase == 0 and last<3:
			var station: STATION = scene._route.stations[last]
			if station.active and station.progress>=0.42:
				observed_stages[last]=true
				if not images[last]:
					images[last]=true
					await _capture("farol-%d-gesto" % (last+1))
		if scene.lit_count != last:
			last = scene.lit_count
			var station: STATION = scene._route.stations[last-1]
			var contact := station.contact_foot
			var touch_center := station.goal_for_tuti() if station.helper else (station.focus_x()+72.0 if station.index==2 else station.focus_x())
			_check(station.lit and station._flame.visible and station.event_count==1 and station.entered and absf(contact.x-touch_center)<=114 and absf(ROUTE.height_at(contact.x)-contact.y)<=25,
				"Farol %d responde al gesto y a un apoyo real de %s (%s)" % [last,"Tuti" if station.helper else "Diego",station.cause])
			await _capture("farol-%d-consecuencia"%last)
		if scene.phase == 1 and is_instance_valid(scene._capture.calderon) and scene._capture.calderon.visible:
			seen_calderon = true
			boss_visible_for += 1
			var capture: Node2D = scene._capture
			saw_open_cage = saw_open_cage or capture.door_gap > 0.95
			saw_closed_cage = saw_closed_cage or capture.door_gap < 0.05
			saw_tow = saw_tow or capture.tow_progress > 0.75
			if capture.door_gap < 0.01:
				var interior: Vector2 = capture.cage.to_local(scene.tuti.global_position)
				attach_error = maxf(attach_error, interior.distance_to(Vector2(-6, -21)))
			if capture.elapsed > 4.65 and not attempted_capture:
				attempted_capture = true
				await _capture("03-calderon")
				var time: float=capture.elapsed
				scene.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
				await _step(7)
				_check(paused and is_equal_approx(capture.elapsed,time),"La captura y la jaula no siguen al perder foco")
				scene.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
				_check(not hero.controls.enabled,"Reanudar durante el secuestro no habilita mover a Diego antes de su salida")
	_touch(right, false)
	await _step(3)
	_check(max_contact_error <= 0.05 and saw_alternation.size() == 2, "Tuti alterna los dos apoyos sobre las cuestas reales")
	_check(saw_open_cage and saw_closed_cage and saw_tow and attach_error < 0.12,
		"Se ve cerrar la puerta y la jaula transporta a Tuti sin que sus pies resbalen dentro")
	_check(scene._capture.guardians.size() == 8, "Calderón y los otros siete guardianes participan en el secuestro")
	_check(actor_turns == ["Diego", str(COPY.name), "Diego", "Diego", str(COPY.name), "Calderón", "Diego", str(COPY.name)],
		"Diego y Tuti conversan en el camino y se responden durante el secuestro")
	_check(not scene._dialogue.playing, "Fin sin voces residuales")
	_check(observed_stages.all(func(v):return v) and scene.lamp_events == STATION.EVENTS,
		"Los tres gestos producen tres eventos diferentes y nunca por segunda vez")
	_check(scene._route.stations[0].helper and scene._route.stations[1].cause==&"peso_pedal" and scene._route.stations[2].cause in [&"sotavento",&"ayuda_tuti"],
		"La ruta accesible encadena ayuda, peso físico y resguardo sin pulsar Acción")
	_check(scene._route.stations[1]._disk.rotation>=0.10 and scene._route.stations[2]._ribbon.visible and scene._capture.ribbon_deposited,
		"El espejo queda orientado, el nudo atado y Tuti deja otra señal")
	_check(scene._ribbon_preview.texture!=null and scene._capture.ribbon.visible,"La misma cinta permanece tras la escolta y aparece en la tarjeta")
	_check(scene._route.stations.all(func(st):return st._base.texture!=null and st._flame.texture!=null),"El arte final está importado en las tres estaciones")
	_check(last == 3 and crossed_bridge, "Diego recorre a pie el puente y enciende las tres luces sin teletransporte")
	_check(alive and hero.position.x >= ROUTE.CLEARING_X and seen_calderon and scene.phase == 2,
		"Sin vidas perdidas; Calderón aparece y el prólogo termina")
	_check(scene.continue_button.is_visible_in_tree() and scene.continue_button.has_focus(), "La misión de rescate da paso real a Bosque 1-1")
	_check(not scene.skip_button.visible and scene.map_button.visible, "Al terminar se mantienen Jugar y Volver al mapa")
	await _step(3)
	_check(not scene._result_stack.get_parent().get_global_rect().intersects(scene.map_button.get_global_rect()) and root.get_visible_rect().encloses(scene.map_button.get_global_rect()),"La tarjeta no cubre Volver al mapa; incluso pantalla compacta")
	_check(FileAccess.file_exists(story_file) and STORY.has_seen_prologue(story_file), "Se escribe solo el marcador narrativo al completar")
	print("RECORRIDO: %.2f segundos simulados en marcha normal con toque mantenido, sin contar pausas" % (float(motion_ticks)/hz + 98.0/60.0))
	_check(float(motion_ticks)/hz >= 3220.0/60.0 and float(motion_ticks)/hz <= 5200.0/60.0, "El tramo jugable a velocidad de marcha cae en torno a un minuto")
	await _capture("04-rescata-a-tuti")


func _exercise_lanterns() -> void:
	var scene: Node2D = await _mount()
	var start_frames:=_frames_total
	var previously_muted:=AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0,true)
	var hero: DiegoPlayer = scene.hero
	var touch: HeroTouchControls = scene.touch
	scene._settings.classic_touch = false
	scene._settings.automatic_run = false
	scene._settings.music_volume = 0.0
	scene._settings.menu_reduced_motion = "--reduced" in OS.get_cmdline_user_args()
	scene._settings.left_handed = "--mirrored" in OS.get_cmdline_user_args()
	scene._apply_settings()
	touch.refresh()
	await _step(3)
	var right := touch.control_rect(&"right").get_center()
	var action := touch.control_rect(&"action").get_center()
	var jump := touch.control_rect(&"jump").get_center()
	var left := touch.control_rect(&"left").get_center()
	# Tocar desde fuera de alcance y mantener mientras se aproxima no debe
	# convertirse en un flanco al llegar. Nuevo toque local sí funciona.
	_touch(action,true,ID+1)
	_touch(right,true)
	while hero.position.x < ROUTE.FAROLES[0]-100:
		await _step(1)
	_touch(action,false,ID+1)
	var one: STATION = scene._route.stations[0]
	_check(not one.active and not one.lit,"Acción mantenida fuera de alcance no dispara la portilla")
	await _capture("accion-portilla-antes")
	_touch(action,true,ID+1)
	await _step(2)
	_touch(action,false,ID+1)
	await _step(5)
	_check(one.active and not one.helper and one.cause==&"portilla" and hero.velocity.x>0,"El flanco táctil de Acción abre la portilla sin congelar el movimiento")
	await _capture("accion-portilla-gesto")
	while scene.lit_count<1:
		await _step(1)
	_touch(right,false)
	await _step(12)
	_check(one._base.texture==one._open and one.event_count==1,"La hoja cambia de silueta y queda abierta")
	_touch(left,true)
	await _step(62)
	_touch(left,false)
	await _step(8)
	_check(one.lit and one.event_count==1 and scene.lit_count==1,"Volver atrás no repite ni borra la portilla")
	_touch(right,true)
	# Subir físicamente por cuatro repisas escalonadas con el mismo salto
	# que Diego usa en campaña. Cada destino se alcanza antes de aterrizar.
	var visited := await _reach_lookout(scene,[2765.0,2960.0,3148.0,3335.0],right,jump)
	_check(visited and scene._route.vistas[0],"Ruta alta: cuatro apoyos reales permiten descubrir el primer mirador")
	await _capture("ruta-alta-puente")
	_touch(right,true)
	while hero.position.x<ROUTE.PEDAL_X-110.0:
		await _step(1)
	await _capture("pedal-antes")
	_touch(jump,true,ID+1)
	# Saltar sobre el pedal para obligar a que Tuti lo pise de verdad.
	while hero.position.x<ROUTE.PEDAL_X+114.0:
		await _step(1)
	_touch(jump,false,ID+1)
	var two: STATION=scene._route.stations[1]
	var camera_x: float=scene._camera.position.x
	var monotonic:=true
	while not two.lit:
		await _step(1)
		monotonic=monotonic and scene._camera.position.x>=camera_x-0.1
		camera_x=scene._camera.position.x
	_check(monotonic,"El puente asistido no provoca retroceso de cámara al mantener avance")
	_check(two.helper and two.cause==&"ayuda_tuti" and absf(two.helper_foot.x-ROUTE.PEDAL_X)<20.0,
		"Saltar sobre el pedal activa el apoyo de Tuti, nunca un sensor remoto")
	# Medir los centros pintados de plato y mecha (el arte, no el collider).
	var to_screen: Transform2D=root.get_canvas_transform()
	var disc_screen: Vector2=to_screen*two._disk.global_position
	var flame_screen: Vector2=to_screen*two._flame.global_position
	print("MUNDO 0 PUENTE: plato %s / mecha %s / controles %s"%[disc_screen,flame_screen,[&"left",&"right",&"up",&"down",&"action",&"jump"].map(func(k):return touch.control_rect(k))])
	_check([disc_screen,flame_screen].all(func(p):
		return root.get_visible_rect().has_point(p) and [&"left",&"right",&"up",&"down",&"action",&"jump"].all(func(k):return not touch.control_rect(k).grow(6).has_point(p))),"Plato y mecha visibles fuera de los controles durante ayuda")
	await _capture("pedal-asistido")
	var upper_two := await _reach_lookout(scene,[8740.0,8930.0,9135.0],right,jump)
	_check(upper_two and scene._route.vistas[1],"La segunda rama ofrece otra visita alta accesible")
	await _capture("ruta-alta-viento")
	_touch(right,true)
	while hero.position.x<ROUTE.FAROLES[2]-70.0:
		await _step(1)
	var three: STATION=scene._route.stations[2]
	_check(three.exposed_attempt and not three.lit,"La cara expuesta responde antes de encender")
	await _capture("viento-antes")
	while hero.position.x<ROUTE.FAROLES[2]+65.0:
		await _step(1)
	_touch(right,false)
	while not three.lit:
		await _step(1)
	_check(three._ribbon.visible and three._ribbon.position.distance_to(three._hook)<0.1 and three.exposed_attempt,
		"El nudo viaja desde la mano hasta el asa; queda anclado, con luz")
	await _step(34)
	await _capture("viento-cinta")
	_check(scene.lit_count==3 and scene.lamp_events==STATION.EVENTS and hero.controls.enabled and not hero.dead,
		"Ruta de decisiones: tres consecuencias con bus de sonido silenciado, sin lectura ni bloqueo")
	_check(AudioServer.is_bus_mute(0),"Se alcanzan los tres resultados sin ningún sonido")
	print("MUNDO 0 EXPLORACION: %.2f segundos simulados en dos miradores y retorno al primer farol, antes del claro"%(float(_frames_total-start_frames)/hz))
	AudioServer.set_bus_mute(0,previously_muted)
	_press_button(scene.map_button)
	await _step(12)


func _reach_lookout(scene: Node2D, targets: Array, right: Vector2, jump: Vector2) -> bool:
	var hero: DiegoPlayer=scene.hero
	var grounded := true
	for i in targets.size():
		var x: float = targets[i]
		if i==0:
			_touch(right,true)
			var bound := 30*hz
			while hero.position.x < x-4.0 and bound>0:
				await _step(1)
				bound-=1
			_touch(right,false)
			await _step(9)
			_touch(jump,true,ID+1)
			await _step(51)
			_touch(jump,false,ID+1)
			await _step(5)
		else:
			_touch(right,true)
			var bound := 3*hz
			while hero.position.x < x-125.0 and bound>0:
				await _step(1)
				bound-=1
			_touch(jump,true,ID+1)
			bound=3*hz
			while hero.position.x < x-4.0 and bound>0:
				await _step(1)
				bound-=1
			_touch(right,false)
			await _step(46)
			_touch(jump,false,ID+1)
			await _step(5)
		var height := ROUTE.height_at(hero.position.x)-hero.position.y
		grounded=grounded and hero.is_on_floor() and height>75.0
		print("MUNDO 0 MIRADOR apoyo %.1f, altura %.1f, contacto %s"%[hero.position.x,height,hero.is_on_floor()])
	_touch(right,false)
	return grounded


func _skip_replay_and_enter_forest() -> void:
	var scene: Node2D = await _mount()
	_check(scene.lit_count == 0 and scene.phase == 0 and scene.hero.controls.enabled, "El Mundo 0 se deja rejugar completo desde cero")
	var prior := _snapshot(story_file)
	_press_button(scene.skip_button)
	await _step(6)
	_check(scene.phase == 2 and scene.lit_count == 0, "Omitir desde el primer cuadro muestra el objetivo sin exigir faroles")
	_check(prior == _snapshot(story_file), "El replay y omitir no consumen ni modifican un guardado narrativo previo")
	_press_button(scene.continue_button)
	await _step(21)
	var forest := current_scene
	_check(is_instance_valid(forest) and forest.scene_file_path == "res://game/boot/main.tscn" and forest.level_definition.level_id == "world_01_level_01",
		"Botón final carga la aventura auténtica 1-1")
	if is_instance_valid(forest) and forest.scene_file_path == "res://game/boot/main.tscn":
		var clue: Node = forest.stage.get_node_or_null("TutiStoryTrail")
		_check(clue != null and not clue.opening, "En Bosque 1-1 está la señal, sin repetir el secuestro")
		_check(forest.stage.checkpoint_positions().size() == 2 and forest.stage.level_keys.size() == 3, "Bosque conserva dos guardados y tres llaves")
	await CLEAN.flush(self)


func _return_wo_mark() -> void:
	STORY.introduction_seen = false
	if FileAccess.file_exists(story_file):
		DirAccess.remove_absolute(story_file)
	var scene: Node2D = await _mount()
	scene._settings.classic_touch = true
	scene._settings.legacy_touch_zones = true
	scene._settings.automatic_run = true
	scene._settings.left_handed = true
	scene._settings.menu_reduced_motion = true
	scene._apply_settings()
	scene.touch.refresh()
	await _step(3)
	var before: float = scene.hero.position.x
	var parea: Rect2=scene.touch._play_area
	var pad := parea.position+parea.size*Vector2(260.0/1280.0,500.0/720.0)
	var slide := Vector2(parea.size.x*111.0/1280.0,1.0)
	_touch(pad, true)
	_drag(pad, pad + slide)
	await _step(31)
	_touch(pad + slide, false)
	_check(scene.hero.position.x > before + 85.0, "Los gestos también funcionan con modo zurdo y movimiento reducido")
	_press_button(scene.map_button)
	await _step(9)
	var map := current_scene
	_check(is_instance_valid(map) and map.scene_file_path == "res://game/boot/entrance.tscn" and map.initial_page == &"map", "Volver al mapa abre directamente el mapa real")
	_check(not FileAccess.file_exists(story_file) and not STORY.has_seen_prologue(story_file), "Abandonar no marca el prólogo como visto")
	var fresh: Node2D = await _mount()
	_press_button(fresh.skip_button)
	await _step(5)
	_check(FileAccess.file_exists(story_file) and STORY.has_seen_prologue(story_file), "Omitir en una partida nueva sí marca la introducción")
	await CLEAN.flush(self)


func _touch(at: Vector2, down: bool, finger: int = ID) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = down
	root.push_input(event, true)


func _drag(before: Vector2, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = ID
	event.position = at
	event.relative = at - before
	root.push_input(event, true)


func _press_button(button: Button) -> void:
	var at := button.get_global_rect().get_center()
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = down
		root.push_input(event, true)


func _snapshot(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()


func _capture(name: String) -> void:
	if captured.is_empty() or DisplayServer.get_name() == "headless":
		return
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(captured.path_join(name + ".png"))
