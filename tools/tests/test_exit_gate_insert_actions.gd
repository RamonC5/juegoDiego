extends SceneTree
## Maniobras focales con las escenas publicadas; los inicios locales se
## preparan por contacto/posición (no certifican rutas completas). Teclado
## real, contactos táctiles reales y controles de juego para los casos
## deterministas. No se asigna ninguna ranura confirmada ni victoria.
const DRIVER := preload("res://tools/tests/exit_gate_driver.gd")
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks:=0
var failures:=0
var scratch:=""
var main:Node2D
var stage:ForestStage
var hero:DiegoPlayer
var door:KeyExitDoor
var commits:Array[int]=[]
var errors:Array[float]=[]
var victories:=0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok:bool,label:String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		print("FALLO ACCIÓN ",label," pie=",hero.global_position if is_instance_valid(hero) else Vector2.ZERO)
	return ok


func _load(id:String,compact:=false,mirror:=false) -> bool:
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	var progress:=LevelProgress.new(scratch+".p")
	main=(load(ForestAdventureCatalog.scene_for(id,progress)) as PackedScene).instantiate()
	main.collection_progress=CollectionProgress.new(scratch+".c")
	root.add_child(main)
	main.progress=progress
	current_scene=main
	stage=main.stage
	hero=main.player
	door=stage.exit_door
	commits.clear()
	errors.clear()
	victories=0
	door.slot_inserted.connect(func(slot:int):
		commits.append(slot)
		errors.append(hero.exit_key_tip_world().distance_to(door.terminal_socket_world(slot))))
	stage.level_completed.connect(func(_id:String,_result:Dictionary):victories+=1)
	main.settings.classic_touch=true
	main.settings.legacy_touch_zones=false
	main.settings.show_touch=true
	main.settings.left_handed=mirror
	main.settings.automatic_run=true
	main.settings.full_jump=true
	main._apply_settings()
	main.touch.refresh()
	await DRIVER.tick(self,6)
	return _check(await DRIVER.collect_fixture_keys(self,stage,hero),id+" recoge por contacto las tres llaves") \
		and _check(await DRIVER.fixture_at_approach(self,stage,hero),id+" partida local sin solapar sólido")


func _retire() -> void:
	paused=false
	if is_instance_valid(main):
		await CLEANUP.retire_scene(self,main)
	main=null
	stage=null
	hero=null
	door=null
	await process_frame


func _pending(port:RefCounted,mode:String) -> bool:
	if not await DRIVER.reach_console(self,stage,hero,mode):
		return false
	port.action(false)
	await DRIVER.tick(self,2)
	port.action(true)
	await DRIVER.tick(self,2)
	port.action(false)
	for i in 8:
		await DRIVER.tick(self)
		if door.has_active_insertion and hero.exit_key_insertion_active:
			return true
	return false


func _cancelled(count:int) -> bool:
	return door.state==KeyExitDoor.State.LOCKED and door.pending_slot==-1 and not hero.exit_key_insertion_active \
		and door.inserted_slots.size()==count and stage.collected_keys.size()==3 and not stage.completed


func _key_hand() -> bool:
	var raster:Sprite2D=hero.get("_exit_key_sprite")
	return hero.exit_key_insertion_active and is_instance_valid(raster) and raster.visible \
		and raster.global_position.distance_to(hero.exit_key_hand_world()) <= .1


func _keyboard_and_recovery() -> void:
	if not await _load("world_01_level_01"):
		await _retire()
		return
	var port:=DRIVER.InputPort.new(self,stage,hero,"keyboard")
	# Una tecla ya apretada fuera del cierre no equivale a pulsarla de
	# nuevo al entrar. El movimiento real no debe generar evento Acción.
	hero.respawn(door.approach_point_world(0)-Vector2(130,0),hero.health)
	await DRIVER.tick(self,5)
	_check(not door.can_insert(hero),"tecla fuera del alcance")
	port.action(true)
	port.axis(1)
	var arrived:=false
	for i in 95:
		await DRIVER.tick(self)
		if door.can_insert(hero):
			arrived=true
			break
	port.axis(0)
	await DRIVER.tick(self,6)
	_check(arrived and door.inserted_slots.is_empty() and not door.has_active_insertion,"mantener E desde fuera y acercarse no inserta")
	port.clear()
	if not _check(await DRIVER.reach_console(self,stage,hero,"keyboard"),"teclado alcanza cierre"):
		await _retire()
		return
	port.action(true)
	var hand_samples:=0
	var grip:=true
	for i in ceili(Engine.physics_ticks_per_second*1.1):
		await DRIVER.tick(self)
		if hero.exit_key_insertion_active:
			hand_samples+=1
			grip=grip and _key_hand()
	_check(commits==[0] and door.inserted_slots==[0] and not door.has_active_insertion and not door.is_open,
		"E mantenida 1.1 s encaja exactamente una llave")
	_check(grip and hand_samples>=5 and errors.size()==1 and errors[0]<=2.0,"la pieza raster viaja con la mano y toca el encaje real <=2 px")
	port.clear()
	# Segundo gesto cancelado alejándose de verdad. Una entrada nueva se
	# efectuará con otra pulsación, nunca al dejar de retroceder.
	_check(await _pending(port,"keyboard"),"segundo gesto empieza pendiente")
	var before:=hero.global_position.x
	port.axis(-1)
	await DRIVER.tick(self,ceili(Engine.physics_ticks_per_second*.38))
	port.clear()
	_check(_cancelled(1) and hero.global_position.x<before-15.0,"retroceso físico cancela sin perder lo confirmado")
	_check(await _pending(port,"keyboard"),"nueva pulsación después de retirada")
	main._open_menu("Prueba pausa pendiente",true)
	await DRIVER.tick(self,22)
	_check(paused and _cancelled(1),"pausa cancela sólo el encaje pendiente y conserva inventario")
	main._resume()
	await DRIVER.tick(self,12)
	_check(_cancelled(1),"reanudar no reemite Acción")
	_check(await _pending(port,"keyboard"),"nueva pulsación antes de pérdida de foco")
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await DRIVER.tick(self,12)
	_check(_cancelled(1),"pérdida de foco real cancela pendiente")
	if paused:
		main._resume()
	await DRIVER.tick(self,6)
	_check(await _pending(port,"keyboard"),"nueva pulsación antes de recibir daño")
	var old_health:=hero.health
	_check(hero.take_damage(hero.global_position+Vector2(50,0)) and hero.health==old_health-1,"daño pasa por el controlador real")
	await DRIVER.tick(self,ceili(Engine.physics_ticks_per_second*2.0))
	_check(_cancelled(1),"daño cancela sin confirmar ni quitar recogidas")
	# Preparación de muerte focal: una vida, daño real. No se usa para la
	# aceptación de una travesía completa ni se protege al personaje.
	_check(await DRIVER.fixture_at_approach(self,stage,hero),"regreso local después del daño")
	hero.health=1
	_check(await _pending(port,"keyboard"),"gesto pendiente con una vida")
	_check(hero.take_damage(hero.global_position+Vector2(50,0)) and hero.dead,"muere mediante daño normal antes del encaje")
	for i in 150:
		if paused: break
		await DRIVER.tick(self)
	_check(paused and _cancelled(1) and commits==[0],"menú de derrota no confirma el gesto")
	main._resume()
	await DRIVER.tick(self,6)
	_check(not hero.dead and _cancelled(1) and commits==[0],"volver al farol real conserva confirmada e inventario")
	_check(await DRIVER.fixture_at_approach(self,stage,hero),"regreso local tras reaparición de farol")
	_check(await DRIVER.press_slot(self,stage,hero,"keyboard"),"segunda llave sólo con nueva pulsación tras reaparecer")
	_check(await DRIVER.press_slot(self,stage,hero,"keyboard"),"tercera llave sólo con tercera pulsación")
	_check(not door.is_open and door.inserted_slots==[0,1,2],"tres confirmadas, inicio de apertura")
	hero.health=1
	_check(hero.take_damage(hero.global_position+Vector2(50,0)) and hero.dead,"muerte real durante apertura")
	for i in 150:
		if paused:break
		await DRIVER.tick(self)
	_check(paused and not stage.completed and victories==0,"morir con tres insertadas no completa")
	main._resume()
	await DRIVER.tick(self,10)
	_check(not hero.dead and door.is_open and door.inserted_slots==[0,1,2] and commits==[0,1,2],
		"reanudar después de apertura restaura paso libre, sin confirmar dos veces")
	_check(await DRIVER.fixture_at_approach(self,stage,hero) and await DRIVER.cross(self,stage,hero,"keyboard"),"teclado cruza físicamente después de recuperar")
	_check(victories==1 and errors.size()==3 and errors.all(func(e:float):return e<=2.0),"una victoria y tres contactos exactos")
	var stored:=LevelProgress.new(scratch+".p").levels.duplicate(true)
	main._restart()
	for i in 12:
		await process_frame
	main=current_scene as Node2D
	if _check(is_instance_valid(main) and main.get("stage") is ForestStage,"botón reiniciar recarga la escena real"):
		stage=main.stage
		hero=main.player
		door=stage.exit_door
		_check(stage.collected_keys.is_empty() and door.inserted_slots.is_empty() and not door.is_open and not stage.completed,
			"reiniciar aventura vacía llaves/encajes del intento y vuelve a cerrar")
		_check(LevelProgress.new(scratch+".p").levels==stored,"reiniciar no borra el resultado consolidado")
	await _retire()


func _held_object() -> void:
	if not await _load("world_01_level_01"):
		await _retire(); return
	var port:=DRIVER.InputPort.new(self,stage,hero,"virtual")
	hero.respawn(door.approach_point_world(0)-Vector2(140,0),hero.health)
	await DRIVER.tick(self,5)
	# Objeto de idéntica definición al puesto real, en una plaza de prueba
	# local: el puesto original se recuperaría automáticamente al alejarlo.
	var prototype:ThrowableObject=stage.pine_stations[0] if not stage.pine_stations.is_empty() else stage.object_stations[0]
	var object:=ThrowableObject.new()
	object.definition=prototype.definition
	object.position=hero.global_position+Vector2(24,-20)
	stage.add_child(object)
	await DRIVER.tick(self,12)
	var serial:=object.launch_serial
	port.action(true)
	await DRIVER.tick(self,2)
	port.action(false)
	await DRIVER.tick(self,ceili(Engine.physics_ticks_per_second*.7))
	_check(hero.held_object==object and object.state==ThrowableObject.State.HELD,"Acción fuera del portón recoge objeto normalmente")
	_check(await DRIVER.press_slot(self,stage,hero),"insertar con objeto en la otra mano")
	_check(hero.held_object==object and object.state==ThrowableObject.State.HELD and object.launch_serial==serial,
		"contexto no lanza ni consume el objeto")
	port.axis(-1)
	await DRIVER.tick(self,ceili(Engine.physics_ticks_per_second*.75))
	port.clear()
	await DRIVER.tick(self,6)
	_check(not door.can_insert(hero),"vuelve físicamente fuera de alcance")
	port.action(true)
	await DRIVER.tick(self,2)
	port.action(false)
	await DRIVER.tick(self,ceili(Engine.physics_ticks_per_second*.6))
	_check(hero.held_object!=object and object.launch_serial==serial+1 and door.inserted_slots==[0],"Acción fuera vuelve a lanzar, no inserta")
	await _retire()


func _touch(id:String, compact:bool, mirror:bool) -> void:
	if not await _load(id,compact,mirror):
		await _retire(); return
	var port:=DRIVER.InputPort.new(self,stage,hero,"touch")
	var button:Rect2=main.touch.control_rect(&"action")
	_check(button.get_center().x<root.size.x*.5 if mirror else button.get_center().x>root.size.x*.5,id+" botón Acción en mitad correcta")
	# Mantener el dedo de Acción desde fuera mientras otro avanza, y
	# soltarlo al llegar: no reconocerlo como gesto iniciado ante cierre.
	hero.respawn(door.approach_point_world(0)-Vector2(70,0),hero.health)
	await DRIVER.tick(self,5)
	_check(not door.can_insert(hero),id+" arranca fuera del alcance táctil")
	port.action(true)
	port.axis(1)
	var arrived:=false
	for i in ceili(Engine.physics_ticks_per_second*.6):
		await DRIVER.tick(self)
		if door.can_insert(hero):arrived=true;break
	port.axis(0)
	port.action(false)
	await DRIVER.tick(self,4)
	_check(arrived and door.inserted_slots.is_empty() and not door.has_active_insertion,id+" Acción comenzada fuera no inserta al soltar dentro")
	_check(await DRIVER.reach_console(self,stage,hero,"touch"),id+" aproxima con dedo real")
	# Una mera pulsación táctil de desplazamiento no inserta; el botón de
	# Acción es independiente incluso con los lados intercambiados.
	port.axis(-.3)
	await DRIVER.tick(self,3)
	port.axis(0)
	await DRIVER.tick(self,5)
	_check(door.inserted_slots.is_empty() and not door.has_active_insertion,id+" el dedo de movimiento no inserta")
	_check(await DRIVER.insert_all(self,stage,hero,"touch"),id+" tres gestos reales separados en Acción")
	_check(commits==[0,1,2] and errors.all(func(e:float):return e<=2.0) and not stage.completed,id+" encajes exactos, sin final automático")
	_check(await DRIVER.cross(self,stage,hero,"touch") and victories==1,id+" cruce táctil completo")
	await _retire()


func _mounted() -> void:
	if not await _load("world_01_level_02"):
		await _retire();return
	var mount:ForestRideMount=stage.forest_ride_mount
	_check(is_instance_valid(mount),"Ramón real en 1-2")
	hero.respawn(door.approach_point_world(0)-Vector2(145,0),hero.health)
	mount.global_position=hero.global_position+Vector2(40,0)
	await DRIVER.tick(self,6)
	var port:=DRIVER.InputPort.new(self,stage,hero,"touch")
	port.action(true)
	await DRIVER.tick(self,2)
	port.action(false)
	await DRIVER.tick(self,10)
	_check(mount.rider==hero and hero._riding(),"Acción normal monta a Ramón")
	var original_mask:=hero.collision_mask
	var prey:=stage.defeated_enemies
	var reached:=true
	for i in 3:
		reached=reached and await DRIVER.press_slot(self,stage,hero,"touch")
	_check(reached and mount.rider==hero and hero._riding() and stage.defeated_enemies==prey and hero.collision_mask==original_mask,
		"las tres llaves se encajan montado, no se dispara lengua ni se desmonta")
	_check(commits==[0,1,2] and errors.all(func(e:float):return e<=2.0),"mano de jinete toca físicamente cada ranura")
	# Mantener avance desde el último encaje, no esperar artificialmente
	# a que la hoja haya desaparecido. La silueta de Ramón debe caber.
	var aperture:=door.passage_rect_world()
	var alive:=true
	var closed_samples:=0
	var early_open:=false
	var blocked_forward:=false
	var crossed_position:=0.0
	port.clear()
	port.axis(1)
	for i in ceili(Engine.physics_ticks_per_second*4.0):
		await DRIVER.tick(self)
		alive=alive and not hero.dead and hero.health==3
		if not door.is_open:
			closed_samples+=1
			blocked_forward=blocked_forward or (absf(hero.velocity.x)<10.0 and hero.global_position.x<aperture.position.x)
		elif door.opening_progress<1.0:
			early_open=true
		if stage.completed:
			crossed_position=hero.global_position.x
			break
		if hero.dead:break
	port.clear()
	_check(alive and closed_samples>=3 and blocked_forward and early_open,"avance sostenido de montura espera hoja física y no aplasta")
	_check(stage.completed and victories==1 and door.crossed_by(hero) and crossed_position>=aperture.end.x+82.0,"cruce real montado exige salir con toda silueta (celebración desmonta después)")
	await _retire()


func _swimming() -> void:
	if not await _load("world_02_level_01"):
		await _retire();return
	var coral:=stage as CoralStage
	_check(coral.water_at(door.global_position.x)==null,"la salida real de 2-1 está en seco")
	# Caso focal de contexto: se traslada SOLO este portón de prueba a un
	# volumen real del arrecife, que no sucede en la aventura publicada.
	# No asignamos estado swimming ni invocamos métodos de encaje.
	if not _check(not coral.ocean_paths.is_empty(),"Coral tiene un volumen oceánico real"):
		await _retire();return
	var water:CoralWater=coral.ocean_paths[0]
	var x:=water.position.x+water.width*.44
	var y:=water.surface_y()+220.0
	door.global_position=Vector2(x,y)
	var target:=door.terminal_socket_world(0)
	hero.respawn(target+Vector2(-30,56),hero.health)
	await DRIVER.tick(self,8)
	_check(hero.controls.swimming and hero.swim_water==water,"entrada física al medio submarino real")
	# Nado usa sus controles originales, no una animación de tierra forzada.
	var port:=DRIVER.InputPort.new(self,stage,hero,"virtual")
	var found:=false
	for i in 150:
		if door.can_insert(hero):
			found=true; break
		if hero.dead:break
		var distance:=target+Vector2(-28,56)-hero.global_position
		port.axis(clampf(distance.x/24.,-1.,1.),clampf(distance.y/24.,-1.,1.))
		await DRIVER.tick(self)
	port.clear()
	_check(found,"cierre alcanzable con brazada dentro del volumen")
	if found:
		# La localización del banco usa eje de nado para mantener el
		# volumen; la inserción propiamente dicha llega del botón táctil.
		var touch_port:=DRIVER.InputPort.new(self,stage,hero,"touch")
		touch_port.action(true)
		await DRIVER.tick(self,2)
		touch_port.action(false)
		var swimming:=true
		var samples:=0
		for i in ceili(Engine.physics_ticks_per_second*.5):
			await DRIVER.tick(self)
			if hero.exit_key_insertion_active:
				samples+=1
				swimming=swimming and hero.controls.swimming and hero.swim_water==water and _key_hand()
		_check(swimming and samples>=4 and commits==[0] and errors[0]<=2.0,"Acción táctil en nado real conserva pose/medio y contacto de la pieza")
	await _retire()


func _count_campaign_gates(node:Node) -> int:
	var count:=int(node is KeyExitDoor and node.campaign_rules)
	for child:Node in node.get_children():count+=_count_campaign_gates(child)
	return count


func _scope() -> void:
	# Los jefes accesibles en selector y el entrenamiento nunca ganan el
	# contrato de tres ranuras. No simular derrotas de jefes en este banco.
	for w in range(1,9):
		var id:="world_%02d_boss"%w
		var progress:=LevelProgress.new(scratch+".p")
		var boss:Node2D=(load(ForestAdventureCatalog.scene_for(id,progress)) as PackedScene).instantiate()
		root.add_child(boss)
		current_scene=boss
		await DRIVER.tick(self,3)
		_check(boss.stage.get("exit_door")==null and boss.stage.DEFINITION.level_id==id,id+" sin nuevo portón ni alteración de ID")
		await CLEANUP.retire_scene(self,boss)
	var prologue:Node=(load("res://game/boot/tuti_prologue.tscn") as PackedScene).instantiate()
	root.add_child(prologue)
	current_scene=prologue
	await DRIVER.tick(self,3)
	_check(_count_campaign_gates(prologue)==0,"prólogo real queda fuera del contrato de campaña")
	await CLEANUP.retire_scene(self,prologue)
	var legacy:=KeyExitDoor.new()
	legacy.key_definition=load("res://game/features/levels/keys/definitions/ramas.tres")
	legacy.set_biome("world_01","practice")
	root.add_child(legacy)
	await DRIVER.tick(self,2)
	legacy.set_keys([0,1,2])
	await DRIVER.tick(self,3)
	_check(not legacy.campaign_rules and legacy.is_open,"puerta histórica de práctica conserva contrato anterior")
	legacy.queue_free()


func _run() -> void:
	scratch="user://exit-gate-actions-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	var filters:=OS.get_cmdline_user_args()
	if filters.is_empty() or "keyboard" in filters:await _keyboard_and_recovery()
	if filters.is_empty() or "object" in filters:await _held_object()
	if filters.is_empty() or "touch" in filters:
		await _touch("world_07_level_01",true,true)
		await _touch("world_08_level_01",false,false)
	if filters.is_empty() or "mounted" in filters:await _mounted()
	if filters.is_empty() or "swim" in filters:await _swimming()
	if filters.is_empty() or "scope" in filters:await _scope()
	await CLEANUP.flush(self)
	for suffix in [".p",".c",".p.bak",".c.bak",".p.tmp",".c.tmp"]:
		if FileAccess.file_exists(scratch+suffix):DirAccess.remove_absolute(scratch+suffix)
	print("PORTONES ACCIÓN: %d comprobaciones, %d fallos."%[checks,failures])
	quit(int(failures>0))
