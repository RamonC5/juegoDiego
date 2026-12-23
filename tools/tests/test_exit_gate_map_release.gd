extends SceneTree
## Ocho retornos reales mapa/tarjeta/pausa; segunda ronda opcional GL.
## No altera las llaves, la partida ni la lógica de una puerta. No mide FPS de móvil.
const PATH := "res://game/assets/textures/remaster/exit_gates/"
const ASSETS := ["wood-closed.webp", "wood-hardware.webp", "wood-hinge.webp", "iron-closed.webp", "iron-hardware.webp", "iron-hinge.webp", "amethyst.webp"]
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks:=0
var failures:=0
var map_nodes:=-1
var map_memory:Array[float]=[]
func _initialize()->void: _run.call_deferred()
func check(ok:bool,label:String)->bool:
	checks+=1;failures+=int(not ok)
	if not ok: print("FALLO ",label)
	return ok
func _ticks(n:int)->void:
	for i in n:
		await physics_frame
		await process_frame
func _tap(control:Control,index:int=91)->bool:
	if not is_instance_valid(control) or not control.is_visible_in_tree() or not root.get_visible_rect().has_point(control.get_global_rect().get_center()):return false
	var point:=control.get_global_rect().get_center()
	for down in [true,false]:
		var touch:=InputEventScreenTouch.new();touch.index=index;touch.pressed=down;touch.position=point;root.push_input(touch,true);await process_frame
	await process_frame
	return true
func _scroll(button:Control)->void:
	var holder:=button.get_parent()
	while is_instance_valid(holder):
		if holder is ScrollContainer:
			holder.ensure_control_visible(button);break
		holder=holder.get_parent()
	await _ticks(2)
func _open(w:int,n:int)->Node2D:
	var menu:=current_scene
	if not check(is_instance_valid(menu) and menu.get("page")==&"map","real map pre"):return null
	var wb:Button=menu.world_map.world_buttons[w-1]
	await _scroll(wb)
	if not check(await _tap(wb),"real map touch"):return null
	for i in 100:
		await process_frame
		if current_scene is ForestAdventureMenu:break
	if not check(current_scene is ForestAdventureMenu and current_scene.world_id=="world_%02d"%w,"selector identity"):return null
	var card:Control=current_scene.level_buttons[n-1]
	await _scroll(card)
	if not check(await _tap(card),"real level touch"):return null
	for i in 140:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.get("stage") is ForestStage:break
	await _ticks(8)
	if not check(is_instance_valid(current_scene) and current_scene.get("stage") is ForestStage,"real phase scene"):return null
	return current_scene as Node2D
func _sample(label:String)->void:
	var tex:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576.0
	var video:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576.0
	var ram:=Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0
	print("GATE_MAP_RELEASE ",label," nodes=",get_node_count()," orphans=",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)," textureMiB=",tex," videoMiB=",video," staticMiB=",ram)
	if label.begins_with("map"):map_memory.append(tex)
func _exercise(w:int,n:int,index:int)->bool:
	var game:=await _open(w,n)
	if game==null:return false
	var id:="world_%02d_level_%02d"%[w,n]
	var stage:ForestStage=game.stage
	var gate:=stage.exit_door
	if not check(is_instance_valid(gate) and gate.campaign_rules and is_instance_valid(gate.gate_art),id+" gate built"):return false
	var art:Node2D=gate.gate_art
	var textures:Array=[];var refs:Array[WeakRef]=[weakref(game),weakref(stage),weakref(gate),weakref(art)]
	for path in art._textures:
		if str(path).begins_with(PATH):
			textures.append(str(path));refs.append(weakref(art._textures[path]))
	var expected_hinge:String=art.leaf if art._external and art.mechanism=="hinge" else ""
	for leaf in ["wood","iron"]:
		check(ResourceLoader.has_cached(PATH+"shared/"+leaf+"-hinge.webp")== (leaf==expected_hinge),id+" only hinge material "+leaf)
	var profile_path:=PATH+"world_%02d/"%w+id+".tres"
	print("GATE_MAP_RELEASE ",id," mode=",art.mechanism," leaf=",art.leaf," owned=",textures," profile_cached=",ResourceLoader.has_cached(profile_path))
	_sample("active "+id)
	# Pause real keyboard binding (do not change stage logic or fake scene removal).
	for event in InputMap.action_get_events(&"pause"):
		if event is InputEventKey:
			var key:=event.duplicate() as InputEventKey;key.pressed=true;Input.parse_input_event(key);await _ticks(1);key.pressed=false;Input.parse_input_event(key);break
	await _ticks(5)
	if not check(paused,id+" real pause"):return false
	var map_button:Button
	for node in game.find_children("*","Button",true,false):
		if node.text=="Mapa de mundos" and node.is_visible_in_tree():map_button=node;break
	if not check(is_instance_valid(map_button),id+" visible map button"):return false
	await _scroll(map_button)
	if not check(await _tap(map_button),id+" real map return"):return false
	await _ticks(19)
	check(not paused and is_instance_valid(current_scene) and current_scene.get("page")==&"map",id+" map returned")
	# Local variables still hold Nodes, not reference-counted textures.
	check(refs.all(func(r:WeakRef):return r.get_ref()==null),id+" previous scene+gate+texture weak refs cleared")
	for leaf_asset in ASSETS:
		check(not ResourceLoader.has_cached(PATH+"shared/"+leaf_asset),id+" no cached "+leaf_asset)
	check(not ResourceLoader.has_cached(profile_path),id+" profile released")
	check(get_node_count()==map_nodes,id+" map nodes unchanged")
	check(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))==0,id+" zero orphans")
	_sample("map "+id)
	return true
func _normalized(path:String)->String:
	var p:=path.replace("\\","/").simplify_path().trim_suffix("/")
	return p.to_lower() if OS.get_name()=="Windows" else p
func _isolated()->bool:
	var expected:=OS.get_environment("EXIT_GATE_MAP_PROFILE_ROOT")
	if expected.is_empty() or not expected.is_absolute_path() or _normalized(expected)!=_normalized(_normalized(OS.get_user_data_dir()).get_base_dir()):
		push_error("EXIT_GATE_MAP_PROFILE_ROOT debe ser el padre absoluto de user://")
		return false
	for file in ["progress.json","collection.json","controls.cfg","replay.json","tuti_story.cfg"]:
		for suffix in ["",".tmp",".bak"]:
			if FileAccess.file_exists("user://"+file+suffix):
				push_error("Perfil temporal no está vacío; no se sustituye el guardado")
				return false
	return true
func _run()->void:
	if not _isolated():
		quit(2);return
	root.size=Vector2i(640,360) if OS.get_environment("GATE_MAP_COMPACT")=="1" else Vector2i(1280,720);root.content_scale_size=root.size
	if DisplayServer.get_name()!="headless":AudioServer.set_bus_mute(0,true)
	var entrance=load("res://game/boot/entrance.tscn").instantiate();entrance.initial_page=&"map";root.add_child(entrance);current_scene=entrance
	await _ticks(12);map_nodes=get_node_count();_sample("map initial")
	var cases:=[[1,1],[2,2],[4,2],[5,1],[6,2],[7,3],[8,1],[1,2]]
	if OS.get_environment("GATE_MAP_REPEAT")=="1": cases+=cases.duplicate(true)
	var done:=0
	for i in cases.size():
		if not await _exercise(cases[i][0],cases[i][1],i):break
		done+=1
	check(done==cases.size(),"all real return cycles")
	print("GATE MAP MEM ",map_memory," checks=",checks," failures=",failures)
	await CLEANUP.flush(self)
	quit(int(failures!=0))
