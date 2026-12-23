extends SceneTree
## Ocho cambios de escena desde menú real durante un pulso de Cristal.
## Perfil temporal explícito. No sustituir escena con queue_free, no
## activar notas por código. Focal se prepara en pie real; luego el
## mecanismo reacciona al contacto. No medir duración de campaña.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks:=0
var failures:=0
var map_nodes:=-1
var phase_counts:={}
var orphan_peak:=0
var saved_bytes:=""
var map_texture: Array[float]=[]
var map_video: Array[float]=[]

func _initialize()->void:
	_run.call_deferred()

func check(ok:bool,label:String)->bool:
	checks+=1
	failures+=int(not ok)
	print("%s %s"%["OK" if ok else "FALLO",label])
	return ok

func _ticks(count:int)->void:
	for i in count:
		await physics_frame
		await process_frame

func _normalized(path:String)->String:
	var p:=path.replace("\\","/").simplify_path().trim_suffix("/")
	return p.to_lower() if OS.get_name()=="Windows" else p

func _isolated()->bool:
	var expected:=OS.get_environment("CRYSTAL_SWITCH_PROFILE_ROOT")
	if expected.is_empty() or not expected.is_absolute_path() or _normalized(expected)!=_normalized(_normalized(OS.get_user_data_dir()).get_base_dir()):
		push_error("CRYSTAL_SWITCH_PROFILE_ROOT debe coincidir con el padre absoluto de user://")
		return false
	for file in ["progress.json","collection.json","controls.cfg","replay.json","tuti_story.cfg"]:
		for suffix in ["",".tmp",".bak"]:
			if FileAccess.file_exists("user://"+file+suffix):
				push_error("Perfil Crystal Switch no está vacío; no se sustituye el guardado")
				return false
	return true

func _tap(control:Control,index:int=91)->bool:
	if not is_instance_valid(control) or not control.is_visible_in_tree() or not root.get_visible_rect().has_point(control.get_global_rect().get_center()):
		return false
	var point:=control.get_global_rect().get_center()
	for down in [true,false]:
		var touch:=InputEventScreenTouch.new()
		touch.index=index
		touch.pressed=down
		touch.position=point
		root.push_input(touch,true)
		await process_frame
	await process_frame
	return true

func _sample(label:String)->void:
	var tex:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576.0
	var video:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576.0
	var static_mem:=Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0
	var orphans:=roundi(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	orphan_peak=maxi(orphan_peak,orphans)
	print("CRISTAL RETENCION ",label," nodes=",get_node_count()," orphans=",orphans," textureMiB=",tex," videoMiB=",video," staticMiB=",static_mem)
	if label.begins_with("mapa"):
		map_texture.append(tex)
		map_video.append(video)

func _open_phase(phase:int)->Node2D:
	var menu:=current_scene
	if not check(is_instance_valid(menu) and menu.get("page")==&"map","mapa antes de 5-%d"%phase):
		return null
	var world_button:Button=menu.world_map.world_buttons[4]
	if not check(not world_button.disabled and await _tap(world_button),"toque real sobre Cueva de Cristal"):
		return null
	for i in 100:
		await process_frame
		if current_scene is ForestAdventureMenu:
			break
	if not check(current_scene is ForestAdventureMenu and current_scene.world_id=="world_05","selector Cristal"):
		return null
	var selector:=current_scene as ForestAdventureMenu
	var card:=selector.level_buttons[phase-1]
	var scroll_parent:=card.get_parent()
	while is_instance_valid(scroll_parent):
		if scroll_parent is ScrollContainer:
			scroll_parent.ensure_control_visible(card)
			break
		scroll_parent=scroll_parent.get_parent()
	await process_frame
	await process_frame
	if not check(await _tap(card),"tarjeta real 5-%d"%phase):
		return null
	for i in 140:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.get("stage") is ForestStage:
			break
	await _ticks(8)
	if not check(is_instance_valid(current_scene) and current_scene.get("stage") is ForestStage,"aventura abierta"):
		return null
	return current_scene as Node2D

func _snapshot(mechanism:Node2D)->Array:
	var values:Array=[]
	for key in [&"progress",&"pulse_count",&"wave_age",&"phase",&"cycle",&"alignment",&"warning_seconds",&"hint_index"]:
		if key in mechanism:
			values.append(mechanism.get(key))
	for body in mechanism.find_children("*","CollisionObject2D",true,false):
		values.append([body.position,body.collision_layer])
	return values

func _exercise(phase:int,index:int)->bool:
	var game:=await _open_phase(phase)
	if game==null:
		return false
	var stage:ForestStage=game.stage
	var hero:DiegoPlayer=game.player
	var label:="vuelta %d 5-%d"%[index,phase]
	check(stage.DEFINITION.level_id=="world_05_level_%02d"%phase and stage.collected_keys.is_empty(),label+" intento sin llaves prestadas")
	var count:=get_node_count()
	if phase_counts.has(phase):
		check(count==phase_counts[phase],label+" nodos de nivel constantes")
	else:
		phase_counts[phase]=count
	# Alternar geoda de llave y veta opcional (no un mock). El perfil
	# no cambia mecanismos por método privado: esperar al contacto real.
	var room:Node2D=stage.get_node_or_null("CrystalResonance")
	var fork:Node2D=stage.get_node_or_null("CrystalEchoFork")
	var mechanism:Node2D=fork if index%2==0 and is_instance_valid(fork) else room
	if not check(is_instance_valid(mechanism),label+" mecanismo real"):
		return false
	var refs:Array[WeakRef]=[weakref(game),weakref(stage),weakref(hero),weakref(mechanism)]
	for child in mechanism.find_children("*","CollisionObject2D",true,false):
		refs.append(weakref(child))
	# Aislar el foco del ataque de fauna (la ruta viva se mide aparte).
	hero.collision_mask=1
	hero.foot_sensor.collision_mask=0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer=0
		enemy._contact.monitoring=false
	var start:Vector2
	if mechanism==fork:
		if "pad_points" in fork:
			start=fork.pad_points[0]
		else:
			# Base cíclica: repisa real de observación.
			start=Vector2(81,523)
	else:
		var note:int=room.sequence[0]
		start=room.call("pad_point",note) if room.has_method("pad_point") else Vector2(room.PAD_X[note],0)
	hero.respawn(stage.to_local(mechanism.to_global(start)))
	await _ticks(6)
	var active:=false
	for i in 95:
		await _ticks(1)
		if mechanism==room:
			active=int(room.progress)>0
		elif "pulse_count" in fork:
			active=int(fork.pulse_count)>0
		else:
			active=float(fork.alignment)>0.1
		if active:
			break
	if not check(active and not hero.dead,label+" pulso vivo por contacto, no forzado"):
		return false
	_sample("aventura activa "+label)
	# Abrir pausa con acción real del teclado actual; la salida de mapa
	# mediante pulsación de la UI, no una eliminación desde el test.
	for event in InputMap.action_get_events(&"pause"):
		if event is InputEventKey:
			var key:=event.duplicate() as InputEventKey
			key.pressed=true
			Input.parse_input_event(key)
			await _ticks(1)
			key.pressed=false
			Input.parse_input_event(key)
			break
	await _ticks(6)
	var state:=_snapshot(mechanism)
	await _ticks(18)
	check(paused and state==_snapshot(mechanism),label+" pausa congela onda/losas")
	var map_button:Button
	for node in game.find_children("*","Button",true,false):
		if node.text=="Mapa de mundos" and node.is_visible_in_tree():
			map_button=node
			break
	if not check(is_instance_valid(map_button),label+" botón Mapa en pausa"):
		return false
	# En lienzo pequeño la columna es desplazable. Scrollear al botón
	# igual que usuario; no invocar su callback directamente.
	var parent:=map_button.get_parent()
	while is_instance_valid(parent):
		if parent is ScrollContainer:
			parent.ensure_control_visible(map_button)
			break
		parent=parent.get_parent()
	await process_frame
	if not check(await _tap(map_button),label+" salida por toque real"):
		return false
	await _ticks(14)
	check(not paused and is_instance_valid(current_scene) and current_scene.get("page")==&"map",label+" vuelve al mapa")
	check(refs.all(func(w:WeakRef):return w.get_ref()==null),label+" actores, losas y mecanismo liberados")
	check(get_node_count()==map_nodes,label+" mapa conserva nodos")
	check(not ResourceLoader.has_cached("res://game/assets/textures/remaster/world5.webp"),label+" atlas W5 liberado al volver")
	check(FileAccess.get_file_as_string("user://progress.json")==saved_bytes,label+" guardado anterior intacto")
	_sample("mapa "+label)
	return true

func _run()->void:
	if not _isolated():
		quit(2)
		return
	root.size=Vector2i(640,360) if OS.get_environment("CRYSTAL_SWITCH_HEIGHT")=="360" else Vector2i(1200,540)
	root.content_scale_size=root.size
	var prior:=LevelProgress.new()
	if prior.record_completion("world_01_level_01",{"keys":3,"leaves":11,"seconds":123.0,"secret_discovered":true})!=OK:
		quit(2)
		return
	saved_bytes=FileAccess.get_file_as_string("user://progress.json")
	var entrance=load("res://game/boot/entrance.tscn").instantiate()
	entrance.initial_page=&"map"
	root.add_child(entrance)
	current_scene=entrance
	await _ticks(12)
	map_nodes=get_node_count()
	_sample("mapa inicial")
	var order:=[1,2,3,3,2,1,1,3]
	var total:=0
	for i in order.size():
		if not await _exercise(order[i],i):
			break
		total+=1
	check(total==order.size() and orphan_peak==0,"ocho cambios y cero nodos huérfanos")
	print("CRISTAL MEMORIA MAPAS ",map_texture," / ",map_video)
	await CLEANUP.flush(self)
	print("CRISTAL CAMBIOS ACTIVOS: %d comprobaciones, %d fallos"%[checks,failures])
	quit(int(failures!=0))
