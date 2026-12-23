extends "res://tools/tests/test_ruins_touch_journeys.gd"
## Sonda de cuadros de un recorrido continuo real, reutilizando el driver
## táctil natural de cada revisión. No fija posiciones, velocidades,
## cámaras, inmunidad, máscaras ni estados de mecanismo. Sólo observación.
## Perfil temporal explícito; genera CSV en user://. No mide FPS de móvil.

const PERF_FILE := "user://ruinas-live-travel.csv"
const RETENTION_TEXTURES := ["res://game/assets/textures/remaster/mural.webp",
	"res://game/assets/textures/mechanisms/sun_relief.webp",
	"res://game/assets/textures/mechanisms/solar_lens.png"]
const SAVE_NAMES := ["progress.json", "collection.json", "replay.json", "controls.cfg", "tuti_story.cfg"]
var _perf:FileAccess
var _perf_phase:=0
var _perf_frame:=0
var _perf_last_us:=0
var _perf_distance:=0.0
var _perf_last_position:=Vector2.ZERO
var _perf_start:=0.0
var _perf_move_frames:=0
var _perf_pause_frames:=0
var _perf_max_x:=0.0
var _perf_retention_start:=0
var _perf_initial_orphans:=0
var _perf_draws:Dictionary={}
var _perf_discontinuities:=0


func _normal(path:String)->String:
	var value:=path.replace("\\","/").simplify_path().trim_suffix("/")
	return value.to_lower() if OS.get_name()=="Windows" else value


func _guard()->bool:
	var expected:=OS.get_environment("RUINS_TRAVEL_PROFILE_ROOT").replace("\\","/")
	if expected.is_empty() or not expected.is_absolute_path() or _normal(expected)!=_normal(_normal(OS.get_user_data_dir()).get_base_dir()):
		push_error("Estudio de viaje: requiere RUINS_TRAVEL_PROFILE_ROOT explícito e igual al directorio padre real de user://.")
		return false
	for name:String in SAVE_NAMES:
		for suffix:String in ["",".tmp",".bak"]:
			if FileAccess.file_exists("user://"+name+suffix):
				push_error("Estudio de viaje: el perfil contiene un archivo de guardado y no se reutilizará.")
				return false
	if FileAccess.file_exists(PERF_FILE):
		push_error("Estudio de viaje: no sustituirá una medición previa; use otro perfil.")
		return false
	return true


func _viewport_size()->Vector2i:
	return Vector2i(640,360) if OS.get_environment("RUINS_TRAVEL_SIZE")=="640" else Vector2i(1200,540)


func _run()->void:
	if not _guard():
		quit(2)
		return
	_perf=FileAccess.open(PERF_FILE,FileAccess.WRITE)
	if _perf==null:
		push_error("No se pudo crear CSV de viaje en perfil temporal.")
		quit(2)
		return
	_perf.store_line("phase,frame,sim_s,x,y,vx,vy,floor,support_x,support_y,support_w,support_h,cam_x,cam_y,zoom_x,mechanism,site,warning,paused,health,invulnerability,draw_calls,render_objects,total_objects,nodes,resources,orphans,static_MiB,texture_MiB,video_MiB,frame_ms,process_ms,physics_ms,physics_active,physics_pairs,physics_islands")
	RenderingServer.frame_post_draw.connect(_drawn)
	_perf_retention_start=get_node_count()
	_perf_initial_orphans=roundi(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_retention("inicio",0)
	await super._run()
	_perf.flush()
	_perf.close()


func _configure_controls()->void:
	await super._configure_controls()
	# Mismo gesto de pantalla en cada edición; origen proporcional a la
	# zona de juego real, no coordenada 1200x540 proyectada fuera de 640.
	var play:Rect2=main.touch._play_area
	var mirror:=OS.get_environment("RUINAS_TOUCH_MIRROR")=="1"
	_move_at=play.position+play.size*Vector2(0.74 if mirror else 0.26,0.65)
	_jump_at=main.touch.control_rect(&"jump").get_center()
	print("TRAVEL TOUCH size=",root.size," area=",play," mover=",_move_at," salto=",_jump_at)


func _journey(level_number:int)->bool:
	_perf_phase=level_number
	_perf_frame=0
	_perf_last_us=0
	_perf_move_frames=0
	_perf_pause_frames=0
	_perf_distance=0.0
	_perf_discontinuities=0
	_perf_draws.clear()
	_perf_last_position=hero.global_position
	_perf_start=stage.seconds
	_perf_max_x=hero.global_position.x
	_connect_draw_observers()
	_retention("entrada",level_number)
	var ok:=await super._journey(level_number)
	_perf_phase=0
	_perf.flush()
	print("TRAVEL RESULT phase=",level_number," outcome=",ok," sim_s=",stage.seconds-_perf_start,
		" drawn=",_perf_frame," moving=",_perf_move_frames," paused=",_perf_pause_frames,
		" travel_x=",_perf_distance," discontinuities=",_perf_discontinuities," max_x=",_perf_max_x," goal=",stage.DEFINITION.goal.x," salud=",hero.health)
	for key:String in _perf_draws:
		var counters:Array=_perf_draws[key]
		print("TRAVEL REDRAW phase=",level_number," node=",key," draws=",counters[0]," far=",counters[1])
	_retention("final_aventura",level_number)
	return ok


func _connect_draw_observers()->void:
	var nodes:Array[Node2D]=[]
	for path:String in ["SunRuinsStation","SolarPendulumTrap"]:
		var node:=stage.get_node_or_null(path) as Node2D
		if is_instance_valid(node):
			nodes.append(node)
	for node in stage.get_meta(&"pyramid_chambers",[]):
		if is_instance_valid(node) and node not in nodes:
			nodes.append(node)
	for node in stage.throw_targets:
		if is_instance_valid(node) and node.has_method("camera_preview_points") and node not in nodes:
			nodes.append(node)
	for node:Node2D in nodes:
		var key:String=node.get_script().resource_path.get_file().get_basename()+"@"+str(roundi(node.global_position.x))
		_perf_draws[key]=[0,0]
		node.draw.connect(_mark_draw.bind(node,key))


func _mark_draw(node:Node2D,key:String)->void:
	if _perf_phase==0 or not is_instance_valid(main) or not is_instance_valid(hero):
		return
	var counts:Array=_perf_draws[key]
	counts[0]+=1
	var camera:Camera2D=main.get("_camera")
	if is_instance_valid(camera):
		# Margen conservador: semiancho visible más 1100px (incluye las
		# cámaras de ancho 870 y el extremo de los relés/avisos). No
		# confundir el origen del nodo con toda su geometría dibujada.
		var far_margin:=float(root.size.x)/maxf(0.1,camera.zoom.x)*0.5+1100.0
		counts[1]+=int(absf(node.global_position.x-camera.get_screen_center_position().x)>far_margin)
	_perf_draws[key]=counts


func _monitor(id:Performance.Monitor)->float:
	return Performance.get_monitor(id)


func _drawn()->void:
	if _perf_phase==0 or _perf==null or not is_instance_valid(hero) or not is_instance_valid(stage):
		return
	var now:=Time.get_ticks_usec()
	var frame_ms:=float(now-_perf_last_us)/1000.0 if _perf_last_us>0 else 0.0
	_perf_last_us=now
	_perf_frame+=1
	var travel:=absf(hero.global_position.x-_perf_last_position.x)
	if travel<128.0:
		_perf_distance+=travel
	else:
		_perf_discontinuities+=1
	_perf_last_position=hero.global_position
	_perf_max_x=maxf(_perf_max_x,hero.global_position.x)
	_perf_move_frames+=int(absf(hero.velocity.x)>100.0 and not paused)
	_perf_pause_frames+=int(paused)
	# El pie sobre un rectángulo de ForestPlatform permite comparar sólo
	# apoyos físicamente idénticos entre ediciones, no escenarios distintos.
	var support:=Rect2(-1,-1,0,0)
	if hero.is_on_floor():
		for i in hero.get_slide_collision_count():
			var hit:=hero.get_slide_collision(i)
			if hit.get_normal().dot(Vector2.UP)>0.62 and hit.get_collider() is ForestPlatform:
				var bank:ForestPlatform=hit.get_collider()
				support=Rect2(bank.global_position,bank.dimensions)
				break
	var camera:Camera2D=main.get("_camera")
	var screen:=camera.get_screen_center_position() if is_instance_valid(camera) else Vector2.ZERO
	var camera_zoom:=camera.zoom.x if is_instance_valid(camera) else 0.0
	var mechanism:="none"
	var site:="none"
	var warning:=false
	var preview:Variant=main.get("_ruins_camera_preview")
	if is_instance_valid(preview):
		var room:Node2D=preview.get("active_room")
		if is_instance_valid(room):
			mechanism=room.get_script().resource_path.get_file().get_basename()+"@"+str(roundi(room.global_position.x))
			for key:String in ["pulse_warning","falling","weight_held","dune_clearance_hold"]:
				if key in room and bool(room.get(key)):
					warning=true
			if "warning_remaining" in room and float(room.get("warning_remaining"))>0.0:
				warning=true
		if "active_site" in preview:
			var context:Dictionary=preview.get("active_site")
			site=str(context.get("id","none"))
		if "hazard_reading" in preview:
			warning=warning or bool(preview.get("hazard_reading"))
	_perf.store_line("%d,%d,%.5f,%.2f,%.2f,%.2f,%.2f,%d,%.2f,%.2f,%.1f,%.1f,%.2f,%.2f,%.4f,%s,%s,%d,%d,%d,%.4f,%d,%d,%d,%d,%d,%d,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%d,%d,%d"%[
		_perf_phase,_perf_frame,stage.seconds,hero.global_position.x,hero.global_position.y,hero.velocity.x,hero.velocity.y,int(hero.is_on_floor()),
		support.position.x,support.position.y,support.size.x,support.size.y,screen.x,screen.y,camera_zoom,mechanism,site,int(warning),int(paused),hero.health,hero.invulnerability,
		roundi(_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),roundi(_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),roundi(_monitor(Performance.OBJECT_COUNT)),
		get_node_count(),roundi(_monitor(Performance.OBJECT_RESOURCE_COUNT)),roundi(_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		_monitor(Performance.MEMORY_STATIC)/1048576.0,_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0,_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,frame_ms,
		1000.0*_monitor(Performance.TIME_PROCESS),1000.0*_monitor(Performance.TIME_PHYSICS_PROCESS),
		roundi(_monitor(Performance.PHYSICS_2D_ACTIVE_OBJECTS)),roundi(_monitor(Performance.PHYSICS_2D_COLLISION_PAIRS)),roundi(_monitor(Performance.PHYSICS_2D_ISLAND_COUNT))])


func _retention(tag:String,phase:int)->void:
	print("TRAVEL RETAIN ",tag," phase=",phase," nodes=",get_node_count()," objects=",roundi(_monitor(Performance.OBJECT_COUNT)),
		" resources=",roundi(_monitor(Performance.OBJECT_RESOURCE_COUNT))," orphans=",roundi(_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		" static_MiB=",_monitor(Performance.MEMORY_STATIC)/1048576.0," texture_MiB=",_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0,
		" video_MiB=",_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0)


func _close_scene()->void:
	var phase:=stage.DEFINITION.level_number
	var refs:Array[WeakRef]=[weakref(main),weakref(stage),weakref(hero)]
	var camera:Camera2D=main.get("_camera")
	if is_instance_valid(camera):
		refs.append(weakref(camera))
	if "_ruins_camera_preview" in main:
		var preview:Variant=main.get("_ruins_camera_preview")
		if is_instance_valid(preview):
			refs.append(weakref(preview))
			for room in preview.get("_entries"):
				if is_instance_valid(room):
					refs.append(weakref(room))
			if "_support_shapes" in preview:
				for shapes in preview.get("_support_shapes").values():
					for geometry in shapes:
						if is_instance_valid(geometry):
							refs.append(weakref(geometry))
			# Revisiones con anticipación de suelo firme indexan además las
			# caras de los bancos. También deben morir tras el recorrido.
			if "_firm_sections" in preview:
				for entry:Dictionary in preview.get("_firm_sections"):
					if is_instance_valid(entry.get("shape")):
						refs.append(weakref(entry.shape))
			if "_firm_floor" in preview and is_instance_valid(preview.get("_firm_floor")):
				refs.append(weakref(preview.get("_firm_floor")))
		# Soltar la referencia local fuerte al objeto RefCounted antes de
		# pedir al driver cerrar escena: el propio ensayo no debe retenerla.
		preview=null
	await super._close_scene()
	for f in 10:
		await process_frame
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
	var retained:=refs.filter(func(ref:WeakRef):return ref.get_ref()!=null).size()
	var texture_paths:Array[String]=[]
	for path:String in RETENTION_TEXTURES:
		if ResourceLoader.has_cached(path):
			texture_paths.append(path)
	check(retained==0 and get_node_count()==_perf_retention_start and roundi(_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))==_perf_initial_orphans,
		"Viaje: cámara, vista previa, entradas, geometría y escena se liberan (refs=%d/%d, nodos=%d)"%[retained,refs.size(),get_node_count()])
	check(texture_paths.is_empty(),"Viaje: texturas exclusivas liberadas "+str(texture_paths))
	_retention("tras_cierre",phase)
