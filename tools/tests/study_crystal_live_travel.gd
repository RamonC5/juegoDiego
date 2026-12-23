extends "res://tools/tests/test_crystal_coarse_touch_routes.gd"
## Perfil de una partida continua renderizada, con el mismo pulgar mantenido.
## CSV en perfil temporal explícito; no mide FPS de móvil ni cambia física.

const CSV := "user://cristal-live-travel.csv"
const SAVE_NAMES := ["progress.json","collection.json","replay.json","controls.cfg","tuti_story.cfg"]
var _csv:FileAccess
var _profile_phase:=0
var _frames:=0
var _moving:=0
var _paused_frames:=0
var _last_us:=0
var _last_position:=Vector2.ZERO
var _breaks:=0
var _start_nodes:=0
var _start_orphans:=0
var _draw_counts:Dictionary={}
var _captures:Dictionary={}


func _normal(path:String)->String:
	var value:=path.replace("\\","/").simplify_path().trim_suffix("/")
	return value.to_lower() if OS.get_name()=="Windows" else value


func _guard()->bool:
	var expected:=OS.get_environment("CRISTAL_TRAVEL_PROFILE_ROOT").replace("\\","/")
	if expected.is_empty() or not expected.is_absolute_path() or _normal(expected)!=_normal(_normal(OS.get_user_data_dir()).get_base_dir()):
		push_error("Perfil: CRISTAL_TRAVEL_PROFILE_ROOT debe ser el padre de user://.")
		return false
	for name:String in SAVE_NAMES:
		for suffix:String in ["",".tmp",".bak"]:
			if FileAccess.file_exists("user://"+name+suffix):
				push_error("Perfil: no se reutilizará un archivo de partida.")
				return false
	if FileAccess.file_exists(CSV) or DisplayServer.get_name()=="headless":
		push_error("Perfil: dir nuevo y Compatibility real requerido; headless no renderiza.")
		return false
	return true


func _run()->void:
	if not _guard():
		quit(2)
		return
	_csv=FileAccess.open(CSV,FileAccess.WRITE)
	if _csv==null:
		quit(2)
		return
	_csv.store_line("phase,frame,sim_s,x,y,vx,vy,floor,support_x,support_y,support_w,support_h,cam_x,cam_y,zoom_x,mechanism,site,warning,paused,health,invulnerability,draw_calls,render_objects,total_objects,nodes,resources,orphans,static_MiB,texture_MiB,video_MiB,frame_ms,process_ms,physics_ms,physics_active,physics_pairs,physics_islands")
	DirAccess.make_dir_recursive_absolute("user://cristal-travel-captures")
	if OS.get_environment("CRISTAL_TRAVEL_GRAY")=="1":
		_install_monochrome()
	RenderingServer.frame_post_draw.connect(_drawn)
	_start_nodes=get_node_count()
	_start_orphans=roundi(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_retention("inicio",0)
	await super._run()
	_csv.flush()
	_csv.close()


func _install_monochrome()->void:
	# La imagen realmente presentada al jugador es monocroma; no se
	# altera el shader de producción, no se interceptan pulsaciones.
	var layer:=CanvasLayer.new()
	layer.name="SondaMonocroma"
	layer.layer=200
	layer.process_mode=Node.PROCESS_MODE_ALWAYS
	root.add_child(layer)
	var screen:=ColorRect.new()
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shader:=Shader.new()
	shader.code="shader_type canvas_item; render_mode unshaded; uniform sampler2D screen_texture : hint_screen_texture, filter_nearest; void fragment(){ vec3 src=texture(screen_texture, SCREEN_UV).rgb; float g=dot(src,vec3(.299,.587,.114)); COLOR=vec4(g,g,g,1.0); }"
	var material:=ShaderMaterial.new()
	material.shader=shader
	screen.material=material
	layer.add_child(screen)
	print("CRISTAL TRAVEL: imagen monocroma en CanvasLayer de prueba (no producción)")


func _configure_inputs()->void:
	await super._configure_inputs()
	_profile_phase=stage.DEFINITION.level_number
	_frames=0
	_moving=0
	_paused_frames=0
	_last_us=0
	_breaks=0
	_last_position=hero.global_position
	_draw_counts.clear()
	var nodes:Array[Node2D]=[]
	for name:String in ["CrystalResonance","CrystalEchoFork"]:
		var node:=stage.get_node_or_null(name) as Node2D
		if is_instance_valid(node):
			nodes.append(node)
	for node in stage.bridges+stage.throw_targets:
		if is_instance_valid(node) and node not in nodes:
			nodes.append(node)
	for node:Node2D in nodes:
		var key:String=node.get_script().resource_path.get_file().get_basename()+"@"+str(roundi(node.global_position.x))
		_draw_counts[key]=[0,0]
		node.draw.connect(_mark_draw.bind(node,key))
		# El renderer nuevo separa arquitectura, marcas y ondas.
		# Medir los CanvasItem reales, no sólo el contenedor padre.
		for child in node.find_children("*","Node2D",true,false):
			if child.get_signal_connection_list("draw").is_empty():
				continue
			var child_key:String=key+"/"+str(node.get_path_to(child))
			_draw_counts[child_key]=[0,0]
			child.draw.connect(_mark_draw.bind(child,child_key))
	_retention("entrada",_profile_phase)


func _test_route(number:int)->bool:
	var ok:=await super._test_route(number)
	_profile_phase=0
	_csv.flush()
	if is_instance_valid(stage) and is_instance_valid(hero):
		print("CRISTAL TRAVEL phase=",number," resultado=",ok," sim_s=",stage.seconds,
			" dibujados=",_frames," moving=",_moving," paused=",_paused_frames," discontinuidades=",_breaks," vida=",hero.health)
		for key:String in _draw_counts:
			print("CRISTAL RETENCION DIBUJO phase=",number," node=",key," total=",_draw_counts[key][0]," lejos=",_draw_counts[key][1])
		_retention("final_aventura",number)
	return ok


func _mark_draw(node:Node2D,key:String)->void:
	if _profile_phase==0 or not is_instance_valid(main):
		return
	var counts:Array=_draw_counts[key]
	counts[0]+=1
	var cam:Camera2D=main.get("_camera")
	if is_instance_valid(cam):
		# Margen conservador: semiancho visible más 1100px (incluye la
		# partitura y el extremo de la sala). No uno por cada píxel.
		var margin:=float(root.size.x)/maxf(0.1,cam.zoom.x)*0.5+1100.0
		counts[1]+=int(absf(node.global_position.x-cam.get_screen_center_position().x)>margin)
	_draw_counts[key]=counts


func _drawn()->void:
	if _profile_phase==0 or _csv==null or not is_instance_valid(hero) or not is_instance_valid(stage):
		return
	var now:=Time.get_ticks_usec()
	var frame_ms:=float(now-_last_us)/1000.0 if _last_us>0 else 0.0
	_last_us=now
	_frames+=1
	_moving+=int(absf(hero.velocity.x)>100.0 and not paused)
	_paused_frames+=int(paused)
	_breaks+=int(absf(hero.global_position.x-_last_position.x)>128.0)
	_last_position=hero.global_position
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
	var zoom:=camera.zoom.x if is_instance_valid(camera) else 0.0
	var mechanism:="none"
	var site:="none"
	var warning:=false
	var preview:Variant=main.get("_crystal_camera_preview")
	if is_instance_valid(preview):
		var active:Node2D=preview.get("active_mechanism")
		if is_instance_valid(active):
			mechanism=active.get_script().resource_path.get_file().get_basename()+"@"+str(roundi(active.global_position.x))
			if "warning_active" in active:
				warning=bool(active.get("warning_active"))
	for entry:Dictionary in stage.get_meta(&"crystal_route_variation",[]):
		var bounds:Rect2=entry.bounds
		if hero.position.x>=bounds.position.x and hero.position.x<=bounds.end.x:
			site=str(entry.id)
			break
	_csv.store_line("%d,%d,%.5f,%.2f,%.2f,%.2f,%.2f,%d,%.2f,%.2f,%.1f,%.1f,%.2f,%.2f,%.4f,%s,%s,%d,%d,%d,%.4f,%d,%d,%d,%d,%d,%d,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%d,%d,%d"%[
		_profile_phase,_frames,stage.seconds,hero.global_position.x,hero.global_position.y,hero.velocity.x,hero.velocity.y,int(hero.is_on_floor()),
		support.position.x,support.position.y,support.size.x,support.size.y,screen.x,screen.y,zoom,mechanism,site,int(warning),int(paused),hero.health,hero.invulnerability,
		roundi(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),roundi(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		roundi(Performance.get_monitor(Performance.OBJECT_COUNT)),get_node_count(),roundi(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),roundi(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0,Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0,Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,
		frame_ms,1000.0*Performance.get_monitor(Performance.TIME_PROCESS),1000.0*Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS),
		roundi(Performance.get_monitor(Performance.PHYSICS_2D_ACTIVE_OBJECTS)),roundi(Performance.get_monitor(Performance.PHYSICS_2D_COLLISION_PAIRS)),roundi(Performance.get_monitor(Performance.PHYSICS_2D_ISLAND_COUNT))])
	# Capturas de momentos jugados, no teletransportes ni escenario sin UI.
	for bridge in stage.bridges:
		if is_instance_valid(bridge) and int(bridge.get("pulse_count"))==2 and hero.position.x>bridge.position.x+20 and hero.position.x<bridge.definition.bridge_rect.end.x-20:
			_capture("puente-%d"%_profile_phase)
	var geode:=stage.get_node_or_null("CrystalResonance")
	if is_instance_valid(geode) and int(geode.get("pulse_count"))==1 and absf(hero.position.x-geode.position.x)<630.0:
		_capture("geoda-%d"%_profile_phase)
	var fork:=stage.get_node_or_null("CrystalEchoFork")
	if is_instance_valid(fork) and int(fork.get("pulse_count"))==2 and hero.position.y<470.0 and absf(hero.position.x-fork.position.x)<900.0:
		_capture("bifurcacion-%d"%_profile_phase)
	if site=="ascenso_diagonal" and hero.position.y<460.0:
		_capture("ascenso-diagonal")


func _capture(name:String)->void:
	if _captures.has(name):
		return
	_captures[name]=true
	var image:=root.get_texture().get_image()
	if is_instance_valid(image) and not image.is_empty():
		var filename:="user://cristal-travel-captures/"+name+".png"
		if image.save_png(filename)==OK:
			print("CRISTAL TRAVEL CAPTURA ",filename," pie=",hero.position)


func _retention(tag:String,phase:int)->void:
	print("CRISTAL RETAIN ",tag," phase=",phase," nodes=",get_node_count()," objects=",roundi(Performance.get_monitor(Performance.OBJECT_COUNT)),
		" resources=",roundi(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))," orphans=",roundi(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		" static_MiB=",Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0," texture_MiB=",Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0,
		" video_MiB=",Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0)


func _close_route()->void:
	var phase:=stage.DEFINITION.level_number
	var refs:Array[WeakRef]=[weakref(main),weakref(stage),weakref(hero)]
	var cam:Camera2D=main.get("_camera")
	if is_instance_valid(cam):
		refs.append(weakref(cam))
	var preview:Variant=main.get("_crystal_camera_preview")
	if is_instance_valid(preview):
		refs.append(weakref(preview))
	preview=null
	for bridge in stage.bridges:
		refs.append(weakref(bridge))
	await super._close_route()
	for frame in 10:
		await process_frame
		await RenderingServer.frame_post_draw
	var retained:=refs.filter(func(ref:WeakRef):return ref.get_ref()!=null).size()
	check(retained==0 and get_node_count()==_start_nodes and roundi(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))==_start_orphans,
		"Viaje Cristal: liberar escena, cámara, vista previa y apoyos (refs=%d/%d nodos=%d)"%[retained,refs.size(),get_node_count()])
	_retention("tras_cierre",phase)
