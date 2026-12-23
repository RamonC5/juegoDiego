extends "res://tools/tests/test_ruins_optical_stress.gd"
## Navegación real mapa→tarjeta→aventura→pausa→mapa durante mecánicas
## activas, incluida la pesa opcional. Perfil EXCLUSIVO de pruebas; la
## geometría se focaliza sobre apoyos reales antes de cada maniobra. No
## se llama a quit() ni a queue_free() para sustituir una escena jugable:
## el mapa y los botones del juego realizan todas las transiciones.
const SWITCH_CLEAN := preload("res://tools/tests/audio_cleanup.gd")
const SWITCH_MENU_TOUCH := 79
const USER_SAVE_FILES := ["progress.json", "collection.json", "replay.json", "controls.cfg", "tuti_story.cfg"]
const EXCLUSIVE_TEXTURES := ["res://game/assets/textures/remaster/mural.webp",
	"res://game/assets/textures/mechanisms/sun_relief.webp",
	"res://game/assets/textures/mechanisms/solar_lens.png"]
var _map_count := -1
var _counts := {}
var _max_orphans := 0
var _base_mode := false
var _collected_id := ""
var _progress_sentinel := {}
var _progress_bytes := ""
var _returned_games: Array[WeakRef] = []
var _map_memory: Array[float] = []


func _normalized_profile_path(path:String)->String:
	var normalized := path.replace("\\", "/").simplify_path().trim_suffix("/")
	return normalized.to_lower() if OS.get_name()=="Windows" else normalized


func _isolated_profile()->bool:
	# Conjugar una autorización explícita del arnés con lo que Godot usa
	# efectivamente, antes de crear un solo byte de progreso sintético.
	var expected := OS.get_environment("RUINS_SWITCH_PROFILE_ROOT").replace("\\", "/")
	var actual := _normalized_profile_path(OS.get_user_data_dir())
	if expected.is_empty() or not expected.is_absolute_path() or _normalized_profile_path(actual.get_base_dir()) != _normalized_profile_path(expected):
		push_error("Cambios activos exige RUINS_SWITCH_PROFILE_ROOT absoluto igual al directorio padre real de user://.")
		return false
	# También proteger un perfil sin partida completa: configuración,
	# historia, récords o una escritura interrumpida pendiente de recuperar.
	for name:String in USER_SAVE_FILES:
		for suffix:String in ["", ".tmp", ".bak"]:
			if FileAccess.file_exists("user://"+name+suffix):
				push_error("El perfil de cambios activos no está vacío; no se sustituirá ningún archivo de guardado.")
				return false
	return true


func _run() -> void:
	if not _isolated_profile():
		quit(2)
		return
	_base_mode = OS.has_environment("RUINS_SWITCH_BASELINE")
	var height := 540 if OS.get_environment("RUINS_SWITCH_HEIGHT") == "540" else 720
	root.size = Vector2i(1200,540) if height==540 else Vector2i(1280,720)
	root.content_scale_size = root.size
	var prior := LevelProgress.new()
	if prior.record_completion("world_01_level_01",{"keys":3,"leaves":11,"seconds":123.0,"secret_discovered":true}) != OK:
		push_error("No se pudo preparar fixture v1 del perfil exclusivo de prueba.")
		quit(2)
		return
	_progress_sentinel = LevelProgress.new().levels.duplicate(true)
	_progress_bytes = FileAccess.get_file_as_string("user://progress.json")
	var entrance = load("res://game/boot/entrance.tscn").instantiate()
	entrance.initial_page = &"map"
	root.add_child(entrance)
	current_scene = entrance
	await step(12)
	_map_count = get_node_count()
	_measure("mapa inicial")
	await _measure_gl("mapa inicial")
	var order: Array = [[2,"arena"],[3,"peso1"],[2,"coleccion"],[3,"peso2"],
		[2,"aviso"],[3,"peso1"],[2,"oscilacion"],[2,"arena"]]
	for i in order.size():
		var phase:int = order[i][0]
		var mode:String = order[i][1]
		if not await _switch_case(phase,mode,i):
			break
	# Se han usado los botones de escenas de verdad. Solo al terminar
	# el proceso de prueba se drena audio histórico; nunca antes de salir
	# de una aventura: no esconder una retención de juego por un arnés.
	checks += 1
	var clean:bool = _returned_games.size()==order.size() and _returned_games.all(func(w:WeakRef):return w.get_ref()==null) and _max_orphans==0
	failures += int(not clean)
	print("%s %d cambios completos, escenas anteriores liberadas, huérfanos máximos %d"%["OK" if clean else "FALLO",_returned_games.size(),_max_orphans])
	print("RUINAS SWITCH MEMORIA mapas MiB estática=",_map_memory," base=",_base_mode," resolución=",root.size)
	await SWITCH_CLEAN.flush(self)
	print("RUINAS LEGACY CAMBIOS ACTIVOS: %d comprobaciones, %d fallos"%[checks,failures])
	quit(int(failures>0))


func _check_map(ok:bool,label:String)->bool:
	checks+=1
	failures+=int(not ok)
	print("%s %s"%["OK" if ok else "FALLO",label])
	return ok


func _tap(control:Control,index:int=SWITCH_MENU_TOUCH)->bool:
	if not is_instance_valid(control) or not control.is_visible_in_tree() or not root.get_visible_rect().has_point(control.get_global_rect().get_center()):
		return false
	var at:=control.get_global_rect().get_center()
	_touch(index,at,true)
	await process_frame
	_touch(index,at,false)
	await process_frame
	await process_frame
	return true


func _open_real_phase(phase:int,mirror:bool)->bool:
	var entry = current_scene
	if not _check_map(is_instance_valid(entry) and entry.get("page")==&"map","mapa real antes de 3-%d"%phase):
		return false
	var world_button:Button=entry.world_map.world_buttons[2]
	if not _check_map(not world_button.disabled and await _tap(world_button),"toque real sobre isla Ruinas"):
		return false
	for f in 100:
		if current_scene is ForestAdventureMenu:
			break
		await process_frame
	if not _check_map(current_scene is ForestAdventureMenu and current_scene.world_id=="world_03","el mapa abrió selector real"):
		return false
	var selector:=current_scene as ForestAdventureMenu
	var card:Button=selector.level_buttons[phase-1]
	if not _check_map(not card.disabled and await _tap(card),"toque real sobre tarjeta de 3-%d"%phase):
		return false
	for f in 120:
		if is_instance_valid(current_scene) and current_scene.get("stage") is ForestStage:
			break
		await process_frame
	if not _check_map(is_instance_valid(current_scene) and current_scene.get("stage") is ForestStage,"la tarjeta cargó aventura real"):
		return false
	main=current_scene
	stage=main.stage
	hero=stage.player
	_mirror=mirror
	_keyboard=false
	_moving=false
	_axis_value=0.0
	_down_value=false
	main.settings.classic_touch=true
	main.settings.legacy_touch_zones=false
	main.settings.left_handed=mirror
	main.settings.show_touch=true
	main.settings.full_jump=true
	main.settings.automatic_run=true
	main._apply_settings()
	main.touch.refresh()
	var play:Rect2=main.touch._play_area
	_touch_origin=play.position+play.size*Vector2(0.74 if mirror else 0.26,0.65)
	await step(12)
	var clean:bool=stage.DEFINITION.level_id=="world_03_level_%02d"%phase and not stage.completed and stage.active_checkpoint_index==-1 and stage.collected_keys.is_empty() and not stage.exit_door.is_open and hero.health==3
	_check_map(clean,"nuevo intento limpio: ningún farol/llave/victoria heredado")
	_check_map(main.touch._pointers.is_empty() and is_zero_approx(hero.controls.horizontal()) and is_zero_approx(hero.controls._virtual_axis),"mandos neutros al reentrar")
	if not _collected_id.is_empty():
		_check_map(main.collection_progress.has_item(_collected_id),"colección física sobrevive navegación por mapa")
		if phase==2:
			_check_map(stage.collectibles.any(func(item):return str(item.persistent_id)==_collected_id and item.taken),"premio histórico no reaparece en aventura de origen")
	var count:=get_node_count()
	if _counts.has(phase):
		_check_map(_counts[phase]==count,"3-%d recreada: nodos vivos %d (antes %d)"%[phase,count,_counts[phase]])
	else:
		_counts[phase]=count
	# Separar una sola variable: salida durante física de mecanismos.
	# Los enemigos conservan sus nodos y recursos, se aíslan sus daños
	# para no transformar este ensayo en una derrota involuntaria.
	hero.collision_mask=1
	hero.foot_sensor.collision_mask=0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer=0
		enemy._contact.monitoring=false
	return true


func _legacy_room(variant:int)->Node2D:
	for room in stage.get_meta(&"pyramid_sand_rooms",[]):
		if room.variant==variant:
			return room
	return null


func _active_arena()->Node2D:
	var room:=_legacy_room(2)
	if not is_instance_valid(room):
		return null
	await _place(room.position+Vector2(102,600))
	_gesture(0,true)
	if not await _until(func():return room._started,2.0):
		return null
	_gesture(0,false)
	if _base_mode:
		if not await _until(func():return room._fill>0.15 and room._fill<0.7,3.0):
			return null
	else:
		if not await _until(func():return room.pulse_changing,12.0):
			return null
	# Mantener un dedo real al pausar; se deberá soltar en el mapa.
	_gesture(0,true)
	return room


func _active_weight(second:bool)->Node2D:
	var room:=_legacy_room(1 if second else 0)
	if not is_instance_valid(room):
		return null
	await _place(room.position+Vector2(102,600))
	_gesture(0,true)
	if second:
		var first:=await _until(func():return room._left_charge>=0.999 if _base_mode else bool(room.get("_first_latched")),6.0)
		_gesture(0,false)
		if not first or not await _jump_real(room.position+Vector2(130,548)) or not await _jump_real(room.position+Vector2(258,454)):
			return null
		_gesture(0,true)
		if not await _until(func():return room._right_charge>0.22 and room._right_charge<0.68,3.0):
			return null
	else:
		if not await _until(func():return room._left_charge>0.22 and room._left_charge<0.68,3.0):
			return null
	return room


func _active_trap(target_state:int)->Node2D:
	var trap:=stage.get_node_or_null("SolarPendulumTrap") as Node2D
	if not is_instance_valid(trap):
		return await _active_arena() if _base_mode else null
	await _place(Vector2(40033,446))
	if not await _until(func():return int(trap.get("state"))==target_state,4.0):
		return null
	_gesture(0,true)
	return trap


func _collect_real_prize()->Node2D:
	var trap:=stage.get_node_or_null("SolarPendulumTrap") as Node2D
	var prize:Node2D
	if not _base_mode and is_instance_valid(trap):
		for item in stage.collectibles:
			if str(item.get_meta(&"route_pickup",""))=="repisa del contrafuerte":
				prize=item
				break
		await _place(Vector2(40033,446))
		if not await _until(func():return trap.call("safe_to_cross"),5.0):
			return null
		if not is_instance_valid(prize):
			return null
		var reached := await _walk(prize.position.x)
		# Acertar el centro no es objetivo: el objeto se recoge por contacto
		# físico, incluso 12px antes del centro del premio.
		if not reached and not prize.taken:
			return null
		if not hero.is_on_floor() or absf(hero.position.y-446)>6.0 or hero.health!=3:
			return null
	else:
		# Referencia antigua: pieza física preexistente sobre suelo firme.
		# No se inventa una clave ni se escribe la colección por código.
		for item in stage.collectibles:
			if not item.taken and item.position.y>500 and item.position.y<570 and stage.DEFINITION.ground_sections.any(func(bank:Rect2):return bank.position.y==600 and item.position.x>bank.position.x+70 and item.position.x<bank.end.x-60):
				prize=item
				break
		if not is_instance_valid(prize):
			return null
		await _place(Vector2(prize.position.x-45,600))
		var reached := await _walk(prize.position.x)
		if not reached and not prize.taken:
			return null
	if not await _until(func():return prize.taken,1.0):
		return null
	_collected_id=str(prize.persistent_id)
	if not _check_map(main.collection_progress.has_item(_collected_id) and CollectionProgress.new().has_item(_collected_id),"premio recogido por contacto real persistido: "+_collected_id):
		return null
	return trap if is_instance_valid(trap) else await _active_arena()


func _snapshot_act(mechanism:Node2D)->Array:
	var values:Array=[]
	for key in [&"state",&"elapsed",&"angle",&"pulse_changing",&"_t",&"_fill",&"_left_charge",&"_right_charge",&"_first_latched",&"_second_latched",&"passage"]:
		if key in mechanism:
			values.append(mechanism.get(key))
	for body in mechanism.find_children("*","CollisionObject2D",true,false):
		if body is Node2D:
			values.append(body.position)
	return values


func _measure(label:String)->void:
	var memory:=float(Performance.get_monitor(Performance.MEMORY_STATIC))/1048576.0
	var textures:=float(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))/1048576.0
	if label.begins_with("mapa"):
		_map_memory.append(memory)
	print("SWITCH METRIC ",label," nodos=",get_node_count()," recursos=",Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		" memoria_estática_MiB=",memory," textura_MiB=",textures," huérfanos=",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _measure_gl(label:String)->void:
	# Solo con un servidor de render real. Reloj fijo de simulación para
	# reproducibilidad; latencia de software compartido no es FPS móvil.
	if DisplayServer.get_name() == "headless":
		return
	for f in 8:
		await RenderingServer.frame_post_draw
	var draws: Array[float] = []
	var textures: Array[float] = []
	var video: Array[float] = []
	var frame_ms: Array[float] = []
	var last := Time.get_ticks_usec()
	for f in 12:
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		frame_ms.append(float(now-last)/1000.0)
		last=now
		draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		textures.append(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0)
		video.append(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0)
	for series in [draws,textures,video,frame_ms]:
		series.sort()
	print("GL SWITCH METRIC ",label," draw_med=",(draws[5]+draws[6])*0.5," draw_peak=",draws[-1],
		" tex_med_MiB=",(textures[5]+textures[6])*0.5," tex_peak_MiB=",textures[-1],
		" video_med_MiB=",(video[5]+video[6])*0.5," video_peak_MiB=",video[-1],
		" frame_real_med_ms=",(frame_ms[5]+frame_ms[6])*0.5," frame_real_peak_ms=",frame_ms[-1],
		" nodes=",get_node_count()," resources=",Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))


func _still_in_case(mechanism:Node2D,mode:String)->bool:
	if mode=="coleccion":
		return not _collected_id.is_empty() and main.collection_progress.has_item(_collected_id)
	if mode=="arena" or (_base_mode and mode in ["aviso","oscilacion"]):
		return float(mechanism.get("_fill"))<1.0 if _base_mode else bool(mechanism.get("pulse_changing"))
	if mode=="peso1":
		return float(mechanism.get("_left_charge"))>0.0 and float(mechanism.get("_left_charge"))<1.0
	if mode=="peso2":
		return float(mechanism.get("_right_charge"))>0.0 and float(mechanism.get("_right_charge"))<1.0
	return int(mechanism.get("state")) == (1 if mode=="aviso" else 2)


func _switch_case(phase:int,mode:String,index:int)->bool:
	var label:="vuelta %d 3-%d %s"%[index+1,phase,mode]
	if not await _open_real_phase(phase,index%2==1):
		return false
	await _measure_gl("spawn "+label)
	var mechanism:Node2D
	match mode:
		"arena": mechanism=await _active_arena()
		"peso1": mechanism=await _active_weight(false)
		"peso2": mechanism=await _active_weight(true)
		"coleccion": mechanism=await _collect_real_prize()
		"aviso": mechanism=await _active_trap(1)
		"oscilacion": mechanism=await _active_trap(2)
	if not _check_map(is_instance_valid(mechanism) and not hero.dead,label+": estado activo alcanzado con mandos/tiempo real"):
		return false
	var thumb_was_down:=_moving
	var refs:Array[WeakRef]=[weakref(main),weakref(stage),weakref(hero),weakref(mechanism)]
	_returned_games.append(weakref(main))
	for body in mechanism.find_children("*","CollisionObject2D",true,false):
		refs.append(weakref(body))
	for voice in main.find_children("*","AudioStreamPlayer",true,false):
		refs.append(weakref(voice))
	_measure("aventura "+label)
	await _measure_gl("aventura "+label)
	_check_map(_still_in_case(mechanism,mode),label+": todavía en estado activo al terminar la muestra de cuadros")
	var pause_button:Button=main.touch.excluded_controls[0]
	var tapped:=await _tap(pause_button,80)
	await step(5)
	if not _check_map(tapped and paused and main._menu.visible,label+": toca pausa real con gesto previo activo"):
		return false
	var snapshot:=_snapshot_act(mechanism)
	var at:=hero.position
	await _measure_gl("pausa "+label)
	await step(20)
	_check_map(snapshot==_snapshot_act(mechanism) and hero.position==at and hero.health>=1,label+": congela máquina/cuerpo y no daña al consultar menú")
	var map_button:Button
	for node in main.find_children("*","Button",true,false):
		if node.text=="Mapa de mundos" and node.is_visible_in_tree():
			map_button=node
			break
	if not _check_map(is_instance_valid(map_button) and await _tap(map_button,81),label+": toca botón Mapa de mundos, sin liberar la escena por código"):
		return false
	for f in 90:
		if is_instance_valid(current_scene) and current_scene.get("page")==&"map":
			break
		await process_frame
	if thumb_was_down:
		_touch(MOVE_TOUCH,_last_touch,false)
		_moving=false
		_axis_value=0.0
		_down_value=false
	await step(15)
	await process_frame
	_max_orphans=maxi(_max_orphans,int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
	_check_map(not paused and is_instance_valid(current_scene) and current_scene.get("page")==&"map",label+": vuelta efectiva al mapa real")
	_check_map(refs.all(func(w:WeakRef):return w.get_ref()==null),label+": libera escena, actor, mecanismo, cuerpos y voces de audio")
	_check_map(get_node_count()==_map_count,label+": mapa conserva %d nodos, no %d"%[_map_count,get_node_count()])
	var retained:Array=[]
	for path in EXCLUSIVE_TEXTURES:
		if ResourceLoader.has_cached(path):
			retained.append(path)
	_check_map(retained.is_empty(),label+": texturas exclusivas de Ruinas liberadas "+str(retained))
	_check_map(LevelProgress.new().levels==_progress_sentinel and FileAccess.get_file_as_string("user://progress.json")==_progress_bytes,label+": resultados v1 anteriores intactos, incluso los bytes; salir no escribe victoria")
	if not _collected_id.is_empty():
		_check_map(CollectionProgress.new().has_item(_collected_id),label+": ID recogido sigue persistido")
	_measure("mapa "+label)
	await _measure_gl("mapa "+label)
	return true
