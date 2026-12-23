extends "res://tools/tests/test_ruins_touch_journeys.gd"
## Auditoría de separación entre premios y trayectorias ópticas dibujadas.
## Sin modificar ni un ángulo, pila, colisión, premio, estado o reloj.
## Modo habitual: aventuras íntegras con gestos y fauna; RUINAS_OPTICS_SWEEP=1
## inicia en firme antes de las dos cámaras centrales y usa sus pedales
## para recorrer también orientaciones incorrectas y todas las cotas.
## RUINAS_OPTICS_EXPECT_CLEAR=1 convierte las franjas próximas en fallo.

var _rooms: Array[Node2D] = []
var _last_path: Dictionary = {}
var _room_samples: Dictionary = {}
var _closest: Dictionary = {}
var _near: Dictionary = {}
var _visible_near: Dictionary = {}
var _segment_data: Dictionary = {}
var _segment_hashes: Dictionary = {}
var _sweep := OS.get_environment("RUINAS_OPTICS_SWEEP")=="1"
var _expect_clear := OS.get_environment("RUINAS_OPTICS_EXPECT_CLEAR")=="1"
var _enabled := false
var _sand_ranges: Dictionary = {}
var _weight_ranges: Dictionary = {}
var _weight_pairs: Dictionary = {}
var _low_orientations: Dictionary = {}


func _viewport_size() -> Vector2i:
	return Vector2i(1280,720) if OS.get_environment("RUINAS_OPTICS_LARGE")=="1" else super._viewport_size()

func _configure_controls() -> void:
	await super._configure_controls()
	_rooms.clear()
	_last_path.clear()
	_room_samples.clear()
	_closest.clear()
	_near.clear()
	_visible_near.clear()
	_segment_data.clear()
	_segment_hashes.clear()
	_sand_ranges.clear()
	_weight_ranges.clear()
	_weight_pairs.clear()
	_low_orientations.clear()
	var sun := stage.get_node_or_null("SunRuinsStation") as Node2D
	if is_instance_valid(sun):
		_rooms.append(sun)
	for room in stage.get_meta(&"pyramid_chambers", []):
		if is_instance_valid(room) and "beam_paths" in room:
			_rooms.append(room)
	_enabled=true


func step(count: int) -> void:
	for tick in count:
		await super.step(1)
		if not _enabled or not is_instance_valid(stage) or not is_instance_valid(hero):
			continue
		for room in _rooms:
			if not is_instance_valid(room):
				continue
			var radius := 3500.0 if room is SunRuinsStation else 1500.0
			if absf(hero.position.x-room.position.x)>radius:
				continue
			var paths: Array = room.get("beam_paths")
			if paths.is_empty():
				continue
			_record_state(room)
			var key := str(room.name)
			var signature := hash(paths)
			if _last_path.get(key,-1)==signature:
				continue
			_last_path[key]=signature
			for ray: Dictionary in paths:
				_record_ray(room,ray)


func _record_state(room: Node2D) -> void:
	if not ("lift_fraction" in room):
		return
	if int(room.get("phase"))==2:
		var selected: int=room.get("selected_route")
		var cover:PackedFloat32Array=room.get("sand_cover")
		var extremes:Vector4=_sand_ranges.get(selected,Vector4(1,0,1,0))
		_sand_ranges[selected]=Vector4(minf(extremes.x,cover[0]),maxf(extremes.y,cover[0]),minf(extremes.z,cover[1]),maxf(extremes.w,cover[1]))
	else:
		var upper:int=room.get("upper_orientation")
		var lower:int=room.get("lower_orientation")
		var fraction:float=room.get("lift_fraction")
		var extremes:Vector2=_weight_ranges.get(upper,Vector2(1,0))
		_weight_ranges[upper]=Vector2(minf(extremes.x,fraction),maxf(extremes.y,fraction))
		var pair := "%d:%d"%[lower,upper]
		var pair_range:Vector2=_weight_pairs.get(pair,Vector2(1,0))
		_weight_pairs[pair]=Vector2(minf(pair_range.x,fraction),maxf(pair_range.y,fraction))
		_low_orientations[lower]=true


func _room_state(room:Node2D) -> Dictionary:
	var result:Dictionary={}
	for key in ["phase","passage","lit","orientation_index","selected_route","sand_cover","lower_orientation","upper_orientation","lift_fraction","preview_control","preview_slot"]:
		if key in room:
			var value:Variant = room.get(key)
			result[key]=value.duplicate() if value is Array or value is PackedFloat32Array else value
	return result


func _record_ray(room:Node2D,ray:Dictionary) -> void:
	var a := stage.to_local(room.to_global(Vector2(ray.from)))
	var b := stage.to_local(room.to_global(Vector2(ray.to)))
	if a.distance_squared_to(b)<1.0:
		return
	var mode := "PREVIEW" if bool(ray.get("preview",false)) else "LIVE"
	var room_key := "%s/%s"%[room.name,mode]
	var segment_key := hash([room.name,a,b,mode])
	if not _segment_hashes.has(segment_key):
		_segment_hashes[segment_key]=true
		if not _segment_data.has(str(room.name)):
			_segment_data[str(room.name)]={"origin":[room.position.x,room.position.y],"segments":[]}
		_segment_data[str(room.name)].segments.append([a.x,a.y,b.x,b.y,mode])
	_room_samples[room_key]=int(_room_samples.get(room_key,0))+1
	var ray_rect:=Rect2(Vector2(minf(a.x,b.x),minf(a.y,b.y)),Vector2(absf(a.x-b.x),absf(a.y-b.y))).grow(1200.0)
	for item in stage.collectibles:
		if not is_instance_valid(item) or not ray_rect.has_point(item.position):
			continue
		var closest_point:=Geometry2D.get_closest_point_to_segment(item.position,a,b)
		var separation:float=item.position.distance_to(closest_point)
		var clearance:=44.0 if item.crystal else 34.0
		var near_key:="%s|%s"%[room_key,item.persistent_id]
		var prior:Dictionary=_near.get(near_key,{})
		var best:Dictionary=_closest.get(room_key,{})
		var min_room:=best.is_empty() or separation<float(best.distance)
		var min_pickup:=separation<60.0 and (prior.is_empty() or separation<float(prior.distance))
		var visible_prior:Dictionary=_visible_near.get(near_key,{})
		var maybe_visible:=separation<float(clearance) and not item.taken and (visible_prior.is_empty() or separation<float(visible_prior.distance))
		if not min_room and not min_pickup and not maybe_visible:
			continue
		var screen_item:Vector2=item.get_global_transform_with_canvas()*Vector2.ZERO
		var screen_ray:Vector2=stage.get_global_transform_with_canvas()*closest_point
		var shown:=not item.taken and item.is_visible_in_tree() and root.get_visible_rect().grow(5.0).has_point(screen_item) and root.get_visible_rect().grow(5.0).has_point(screen_ray)
		var record:Dictionary={"id":item.persistent_id,"position":item.position,"label":str(item.get_meta(&"route_pickup","")),
			"crystal":item.crystal,"distance":separation,"clearance":clearance,"from":a,"to":b,"closest":closest_point,
			"visible":shown,"taken":item.taken,"kind":str(ray.kind),"state":_room_state(room),"time":stage.seconds}
		if min_room:
			_closest[room_key]=record
		if min_pickup:
			_near[near_key]=record
		if maybe_visible and shown:
			_visible_near[near_key]=record


func _report() -> void:
	print("OPTICA CORREDORES ",stage.DEFINITION.level_id," alternativo=",ruins_alternate," barrido=",_sweep)
	for key in _room_samples:
		print("OPTICA MIN ",key," muestras=",_room_samples[key]," ",_closest.get(key,{}))
	var violations:=0
	var near_records: Array = _near.keys()
	near_records.sort_custom(func(a,b):return float(_near[a].distance)<float(_near[b].distance))
	for key in near_records:
		var rec:Dictionary=_near[key]
		if float(rec.distance)<float(rec.clearance):
			violations+=1
			print("OPTICA COLISION ",key," ",rec)
		else:
			print("OPTICA PROXIMO ",key," ",rec)
	for key in _visible_near:
		print("OPTICA VISIBLE ",key," ",_visible_near[key])
	print("OPTICA ESTADOS ARENA ",_sand_ranges," PESO ",_weight_ranges," BAJO ",_low_orientations," PARES ",_weight_pairs)
	print("OPTICA RESUMEN ",stage.DEFINITION.level_id," franjas=",violations," pares cercanos=",_near.size()," visibles=",_visible_near.size())
	var out := OS.get_environment("RUINAS_OPTICS_OUTPUT")
	if not out.is_empty():
		var items: Array=[]
		for item in stage.collectibles:
			if is_instance_valid(item):
				items.append({"id":item.persistent_id,"pos":[item.position.x,item.position.y],"label":str(item.get_meta(&"route_pickup","")),"crystal":item.crystal})
		var keys: Array=[]
		for point in stage.DEFINITION.key_positions:
			keys.append([point.x,point.y])
		var file:=FileAccess.open(out.path_join(stage.DEFINITION.level_id+".json"),FileAccess.WRITE)
		if file!=null:
			file.store_string(JSON.stringify({"rooms":_segment_data,"items":items,"keys":keys}))
	if _expect_clear:
		check(violations==0,"Todos los soles/cristales quedan fuera del corredor óptico LIVE y PREVIEW")
	_enabled=false


func _close_scene() -> void:
	if stage.DEFINITION.level_number in [1,2,3]:
		_report()
	await super._close_scene()


func _run() -> void:
	if not _sweep:
		await super._run()
		return
	live=true
	root.size=_viewport_size()
	root.content_scale_size=root.size
	var requested:=int(OS.get_environment("RUINAS_SUITE"))
	var phases: Array = [requested] if requested in [2,3] else [2,3]
	for phase in phases:
		var id:="world_03_level_%02d"%phase
		var scratch:="user://ruins-optics-sweep-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
		main=(load(ForestAdventureCatalog.scene_for(id,LevelProgress.new(scratch))) as PackedScene).instantiate()
		main.collection_progress=CollectionProgress.new(scratch+".collection")
		root.add_child(main)
		current_scene=main
		main.progress=LevelProgress.new(scratch)
		stage=main.stage
		hero=main.player
		await _configure_controls()
		await step(12)
		var room:Node2D=stage.get_meta(&"ruins_sand_decision" if phase==2 else &"ruins_weight_ascent")
		# Colocación única previa a cada cámara, sobre banco real; no
		# se colocan pies en pedales ni se cambian relojes/ángulos.
		hero.respawn(room.position+Vector2(-105,585))
		await step(22)
		check(hero.is_on_floor() and hero.health==3,"Inicio focal sobre suelo firme, fauna y daño activos")
		if phase==2:
			await _sweep_sand(room)
		else:
			await _sweep_weight(room)
		_report()
		_input_clear()
		await preload("res://tools/tests/audio_cleanup.gd").flush(self)
		main.process_mode=Node.PROCESS_MODE_DISABLED
		current_scene=null
		main.queue_free()
		await process_frame
		await physics_frame
		for suffix in ["", ".bak", ".tmp", ".new", ".collection", ".collection.bak", ".collection.tmp"]:
			if FileAccess.file_exists(scratch+suffix):
				DirAccess.remove_absolute(scratch+suffix)
	print("OPTICA BARRIDO REAL: ",checks," comprobaciones, ",failures," fallos")
	quit(0 if failures==0 else 1)


func _turn_local() -> void:
	_input_clear()
	_set_down(true)
	await step(25)
	_input_clear()
	await step(60)


func _near_walk(x: float) -> bool:
	# El pedal admite su área física de ±33 px. Un arnés de prueba
	# no exige resolver el último píxel del centro del pulgar.
	if hero.is_on_floor() and absf(hero.position.x-x)<=20.0:
		return true
	var moved:=await _travel_to(x,360)
	return moved or (not hero.dead and hero.is_on_floor() and absf(hero.position.x-x)<=20.0)

func _sweep_sand(room:Node2D) -> void:
	var niche:Vector2=room.position+Vector2(room.control_points()[0])
	if not check(await _near_walk(niche.x) and await jump_to(niche.x,niche.y),"Nicho alcanzado por gesto real"):
		return
	for route in [-1,0,1]:
		if route!=-1:
			await _turn_local()
		if not check(int(room.get("selected_route"))==route,"Orientación de arena por pedal: %d"%route):
			return
		await step(850)
		var span:Vector4=_sand_ranges.get(route,Vector4(1,0,1,0))
		check(span.x<.03 and span.y>.97 and span.z<.03 and span.w>.97,"Dos montículos recorren toda cobertura con la orientación %d"%route)


func _rotate_weight(room:Node2D,index:int,desired:int) -> bool:
	for cycle in 3:
		if int(room.orientation(index))==desired:
			return true
		await _turn_local()
	return int(room.orientation(index))==desired


func _sweep_weight(room:Node2D) -> void:
	var points:Array=room.control_points()
	var lower:Vector2=room.position+Vector2(points[0])
	var upper:Vector2=room.position+Vector2(points[1])
	var weight:Vector2=room.position+Vector2(points[2])
	# El único par que enclava permanentemente es (1,2). Dejarlo
	# para el final permite registrar cada orientación de ambos
	# espejos con la losa en todo el recorrido de ida y vuelta,
	# incluyendo obstáculos que se apartan de un rayo bajo.
	for low in [0,2,1]:
		if not check(await _near_walk(lower.x) and await _rotate_weight(room,0,low),"Orientación baja %d por pedal real"%low):
			return
		for high in [0,1,2]:
			if not check(await _near_walk(upper.x) and await _rotate_weight(room,1,high),"Orientación alta %d por pedal real"%high):
				return
			if not check(await _near_walk(weight.x),"Contrapeso alcanzado"):
				return
			_set_down(true)
			await step(135)
			_input_clear()
			var pair:="%d:%d"%[low,high]
			if low==1 and high==2:
				check(room.locked and room.receiver_hits==[true,true],"Enclavamiento real con ambos haces y la losa elevada")
			else:
				await step(100)
			var span:Vector2=_weight_pairs.get(pair,Vector2(1,0))
			check(span.x<.03 and span.y>.97 and (room.locked==(low==1 and high==2)),"Lente recorre toda cota con par %s"%pair)
