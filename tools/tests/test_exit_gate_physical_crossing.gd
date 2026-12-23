extends SceneTree
## Las 24 metas reales del selector: recogida por contacto en las tres
## plazas (fixture local), llegada al cierre, tres pulsaciones y travesía.
## No es recorrido completo de nivel. Las pruebas de ruta complementarias
## usan ExitGateDriver sin recolocar a Diego.
const DRIVER := preload("res://tools/tests/exit_gate_driver.gd")
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks:=0
var failures:=0
var wins:=0
var signals:=0
var entry_signals:=0
var stage:ForestStage
var hero:DiegoPlayer
var door:Node2D
var scratch:=""
var selected_world:=0
var selected_phase:=0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		print("FALLO CRUCE ",label," pie=",hero.global_position if is_instance_valid(hero) else Vector2.ZERO)
	return ok


func _ray_hits_leaf(rect: Rect2, reverse: bool=false) -> bool:
	var a:=Vector2(rect.position.x-70,rect.get_center().y)
	var b:=Vector2(rect.end.x+70,rect.get_center().y)
	var query:=PhysicsRayQueryParameters2D.create(b if reverse else a,a if reverse else b,1)
	query.exclude=[hero.get_rid()]
	var hit:=hero.get_world_2d().direct_space_state.intersect_ray(query)
	var body=hit.get("collider")
	return is_instance_valid(body) and door.get("_leaf_bodies").has(body)


func _full_leaf_geometry() -> bool:
	var aperture:Rect2=door.passage_rect_world()
	var expected:Array[Rect2]=[]
	for local:Rect2 in door.gate_art.leaf_rects(door.opening_progress):
		var rect:Rect2=(door.global_transform*local).intersection(aperture)
		if rect.has_area():
			expected.append(rect)
	var real:Array[Rect2]=door.physical_leaf_rects()
	if expected.size()!=real.size():
		return false
	for i in expected.size():
		if expected[i].position.distance_to(real[i].position)>1.0 or expected[i].size.distance_to(real[i].size)>1.0:
			return false
	return true


func _walk_x(x:float,seconds:=2.5) -> bool:
	hero.controls.clear_virtual()
	for i in ceili(seconds*float(Engine.physics_ticks_per_second)):
		if hero.dead or stage.completed:
			break
		var distance:=x-hero.global_position.x
		var brake:=hero.velocity.x*absf(hero.velocity.x)/2800.0
		if absf(distance)<8.0 and absf(hero.velocity.x)<45.0:
			hero.controls.clear_virtual()
			return true
		hero.controls.set_virtual_axis(clampf((distance-brake)/30.0,-.8,.8))
		await DRIVER.tick(self)
	hero.controls.clear_virtual()
	return not hero.dead and absf(hero.global_position.x-x)<12.0


func _negatives(id:String, aperture:Rect2) -> void:
	# La puerta ya está abierta pero no se ha cruzado.
	var y:=stage.DEFINITION.goal.y
	var left:=aperture.position.x-60.0
	var right:=aperture.end.x+60.0
	# Estar dentro del antiguo sensor o forzar el evento no vale.
	stage._on_goal(hero)
	door.entry_requested.emit(hero)
	_check(not stage.completed and signals==0,id+" una señal falsa y proximidad no dan victoria")
	# Fixture deliberado de ataque al contrato: teletransporte directo
	# de aproximación a salida (no confundir con una maniobra jugable).
	hero.respawn(Vector2(left,y),hero.health)
	await DRIVER.tick(self,6)
	hero.global_position=Vector2(right,y)
	await DRIVER.tick(self,6)
	_check(not stage.completed and not door.crossed_by(hero),id+" posición discontinua no simula un cruce")
	# Caminar desde la salida hacia la aproximación sin armar el sentido válido.
	_check(await _walk_x(left) and not stage.completed,id+" cruce en sentido contrario no completa")
	# Entrada parcial y retirada auténtica.
	_check(await _walk_x(aperture.get_center().x-6.0) and not stage.completed,id+" entrar en el vano sin salir no completa")
	_check(await _walk_x(left) and not stage.completed and signals==0,id+" retirada al mismo lado no completa")
	# Sobrevolar el vano a una altura físicamente fuera de su caja. Se
	# prepara altura de prueba, luego el cruce horizontal sí usa movimiento.
	hero.respawn(Vector2(left,aperture.position.y-360.0),hero.health)
	await DRIVER.tick(self,2)
	hero.controls.set_virtual_axis(1)
	var flew:=false
	for i in 120:
		await DRIVER.tick(self)
		if hero.global_position.x>=right and hero.global_position.y<aperture.position.y:
			flew=true
			break
		if hero.dead or stage.completed or hero.global_position.y>aperture.position.y:
			break
	hero.controls.clear_virtual()
	_check(flew and not stage.completed and not door.crossed_by(hero),id+" paso físico sobre el dintel no da victoria")
	# Única colocación local para la maniobra de aceptación posterior.
	_check(await DRIVER.fixture_at_approach(self,stage,hero),id+" vuelve a aproximación de fixture")


func _scene(id: String) -> void:
	var progress:=LevelProgress.new(scratch+".p")
	var path:=ForestAdventureCatalog.scene_for(id,progress)
	var main:Node2D=(load(path) as PackedScene).instantiate()
	main.collection_progress=CollectionProgress.new(scratch+".c")
	root.add_child(main)
	main.progress=progress
	current_scene=main
	stage=main.stage
	hero=main.player
	door=stage.exit_door
	signals=0
	entry_signals=0
	stage.level_completed.connect(func(_level:String,_result:Dictionary):signals+=1)
	door.entry_requested.connect(func(_actor:Node2D):entry_signals+=1)
	await DRIVER.tick(self,8)
	if not _check(is_instance_valid(door) and door.campaign_rules and door.position==stage.DEFINITION.goal
		and stage.checkpoint_positions().size()==2 and stage.level_keys.size()==3,id+" catálogo y salida efectiva reales"):
		await CLEANUP.retire_scene(self,main)
		return
	var initial_mask:=hero.collision_mask
	var initial_feet_mask:=hero.foot_sensor.collision_mask
	var aperture:Rect2=door.passage_rect_world()
	_check(_full_leaf_geometry() and _ray_hits_leaf(aperture) and _ray_hits_leaf(aperture,true),id+" hoja visible y colisión real en ambos sentidos")
	if not _check(await DRIVER.collect_fixture_keys(self,stage,hero),id+" tres contactos físicos en sus posiciones"):
		await CLEANUP.retire_scene(self,main)
		return
	_check(door.inserted_slots.is_empty() and not door.is_open and not stage.completed and _ray_hits_leaf(aperture),
		id+" las tres recogidas no retiran colisión")
	if not _check(await DRIVER.fixture_at_approach(self,stage,hero),id+" apoyo real delante del cierre"):
		await CLEANUP.retire_scene(self,main)
		return
	# Carrera real hacia la hoja cerrada desde la zona de aproximación.
	hero.controls.automatic_run=true
	hero.controls.set_virtual_axis(1)
	await DRIVER.tick(self,70)
	hero.controls.clear_virtual()
	_check(hero.global_position.x<aperture.get_center().x and not stage.completed and not hero.dead,
		id+" la hoja cerrada impide caminar a través")
	stage._on_goal(hero)
	door.entry_requested.emit(hero)
	_check(not stage.completed and signals==0,id+" ni señal ni tres recogidas ganan")
	main._play_next_level()
	await process_frame
	_check(current_scene==main and not stage.completed,id+" continuar no salta una aventura sin terminar")
	var health_before:=hero.health
	for i in 3:
		if not _check(await DRIVER.press_slot(self,stage,hero),id+" pulsación distinta para ranura "+str(i+1)):
			await CLEANUP.retire_scene(self,main)
			return
		_check(door.inserted_slots==[0,1,2].slice(0,i+1) and not stage.completed,
			id+" encajes físicos ordenados "+str(i+1))
		if i<2:
			_check(not door.is_open and _ray_hits_leaf(aperture),id+" hoja bloquea hasta confirmar la tercera")
	# El tercer encaje no abre instantáneamente. Medir geometría y progreso,
	# detener de verdad el reloj a mitad de la apertura.
	_check(not door.is_open and door.opening_progress==0.0 and not stage.completed,
		id+" tercera inserción comienza desbloqueo, aún no hay vano")
	var valid_geometry:=true
	var monotonic:=true
	var last_progress:=0.0
	var paused_checked:=false
	var early_passable_clear:=true
	for i in 180:
		if door.is_open and door.opening_progress>=1.0 and door.physical_leaf_rects().is_empty():
			break
		await DRIVER.tick(self)
		valid_geometry=valid_geometry and _full_leaf_geometry()
		monotonic=monotonic and door.opening_progress>=last_progress
		last_progress=door.opening_progress
		if door.is_open:
			# Una hoja elevada puede seguir visible arriba; el paso se
			# habilita cuando la cápsula al suelo cabe por su hueco real.
			var capsule:=hero.body_collision.shape as CapsuleShape2D
			var height:=capsule.height
			var corridor:=Rect2(Vector2(aperture.position.x,stage.DEFINITION.goal.y-height+1.0),
				Vector2(aperture.size.x,height-2.0))
			for leaf:Rect2 in door.physical_leaf_rects():
				early_passable_clear=early_passable_clear and not leaf.intersects(corridor)
		if door.opening_progress>.18 and not paused_checked:
			var before:float=door.opening_progress
			var shapes:Array=door.physical_leaf_rects().duplicate()
			paused=true
			await DRIVER.tick(self,11)
			_check(is_equal_approx(before,door.opening_progress) and shapes==door.physical_leaf_rects(),
				id+" pausa congela hoja y colisión durante apertura")
			paused=false
			paused_checked=true
	_check(door.is_open and door.physical_leaf_rects().is_empty() and not stage.completed and signals==0
		and valid_geometry and monotonic and early_passable_clear and paused_checked and not _ray_hits_leaf(aperture),
		id+" sincronía física durante apertura, vano libre sin victoria")
	_check(hero.health==health_before,id+" apertura no aplasta ni cura")
	# Casos adversariales por familia en primera aventura; el resto conserva
	# la prueba física de avance y señal falsa con 3 insertadas.
	if id.ends_with("_01"):
		await _negatives(id,aperture)
	else:
		stage._on_goal(hero)
		door.entry_requested.emit(hero)
		_check(not stage.completed and signals==0,id+" estando cerca con tres encajes tampoco termina")
	if not _check(await DRIVER.cross(self,stage,hero),id+" cruza a pie hasta que la cápsula deja el vano"):
		await CLEANUP.retire_scene(self,main)
		return
	wins+=1
	_check(stage.completed and signals==1 and door.crossed_by(hero) and not hero.dead
		and progress.is_completed(id),id+" victoria real se escribe una vez")
	var next_id:=id.left(8)+"_boss" if id.ends_with("_03") else id.left(id.length()-2)+"%02d"%(int(id.right(2))+1)
	_check(ForestAdventureCatalog.next_after(id,progress)==ForestAdventureCatalog.scene_for(next_id,progress),id+" destino del catálogo conserva la fase o jefe correcto")
	var saved:=LevelProgress.new(progress.path)
	var stats:Dictionary=saved.levels.get(id,{})
	_check(saved.is_completed(id) and int(stats.get("best_keys",0))==3
		and is_equal_approx(float(stats.get("best_seconds",-1)),stage.seconds),id+" tres llaves, mejor tiempo y persistencia")
	stage._on_goal(hero)
	door.entry_requested.emit(hero)
	await DRIVER.tick(self,5)
	_check(signals==1 and LevelProgress.new(progress.path).levels[id]==stats,id+" doble emisión no repite escritura")
	_check(hero.collision_mask==initial_mask and hero.foot_sensor.collision_mask==initial_feet_mask,id+" máscaras del jugador intactas")
	print("CRUCE ",id," final=",hero.global_position," paso=",aperture," recogidas=",stage.collected_keys," encajadas=",door.inserted_slots,
		" señales de victoria=",signals," entradas observadas=",entry_signals," salud=",hero.health)
	await CLEANUP.retire_scene(self,main)
	paused=false
	await process_frame


func _run() -> void:
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--world="):
			selected_world=int(arg.trim_prefix("--world="))
		if arg.begins_with("--phase="):
			selected_phase=int(arg.trim_prefix("--phase="))
	scratch="user://gate-crossing-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	var scenes:=0
	for w in range(1,9):
		if selected_world and w!=selected_world:
			continue
		for n in range(1,4):
			if selected_phase and n!=selected_phase:
				continue
			scenes+=1
			await _scene("world_%02d_level_%02d"%[w,n])
	_check(wins==scenes,"24/24 salidas físicas (según filtro)")
	await CLEANUP.flush(self)
	for suffix in [".p",".c",".p.bak",".c.bak",".p.tmp",".c.tmp"]:
		if FileAccess.file_exists(scratch+suffix):
			DirAccess.remove_absolute(scratch+suffix)
	print("PORTONES CRUCE: %d comprobaciones, %d fallos, %d/%d victorias."%[checks,failures,wins,scenes])
	quit(int(failures>0))
