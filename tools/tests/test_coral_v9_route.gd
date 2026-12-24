extends "res://tools/tests/test_coral_swim_combat_route.gd"
## V9 · Validación de campaña en el medio físico que realmente usa Diego.
## Una misma partida por aventura: mandos de PlayerInput, daño y fauna activos;
## no respawn de fixture, máscaras, invulnerabilidad, reloj ni asignación de llaves.
## --fixed-fps 30/60 -- --ticks=30/60; CORAL_ROUTE_COMPACT=1 reduce viewport.
## SUPER_DIEGO_TEST_CORAL_OCEAN=1/2/3 permite diagnosticar una sola fase.
## Los tiempos fallidos se anotan por separado y se restaura SOLO el contador
## de QA al último farol físicamente tocado; nunca el reloj del juego.

const REFERENCE := "res://tools/tests/fixtures/coral_relief_scope.json"
const STABLE_SECONDS := 0.35
const SURFACE_MIN := 0.55
const SURFACE_MAX := 0.65
var _measure := false
var _clock := 0.0
var _meter := {}
var _snapshot := {}
var _discarded := 0.0
var _switch_age := 0.0
var _candidate_medium := -1
var _stable_medium := -1
var _surface_ready := false
var _entry_depth := false
var _dive_entry := Vector2.INF
var _reentries: Array[Vector2] = []
var _grounded_landings: Array[Vector2] = []
var _checkpoint_hits: Array[int] = []
var _last_position := Vector2.INF
var _max_x := 0.0
var _last_progress_print := 0.0
var _goal := Vector2.INF
var _last_jump_time := -99.0
var _skip_combat_nav := false
var _body_query := PhysicsShapeQueryParameters2D.new()
var _body_shrunk := CapsuleShape2D.new()
var _path_attempts := 0
var _pending_deck_transition:=false


func _new_meter() -> Dictionary:
	return {"land":0.0,"wade":0.0,"swim_shallow":0.0,"dive":0.0,
		"elapsed":0.0,"airborne":0.0,"grounded":0.0,"max_dive_depth":0.0,
		"invalid_swim":0,"max_step":0.0,"cycles":0,"dives":0,"surface_returns":0,
		"progress_forward":0.0,"progress_backward":0.0,"moving_surface":0.0,"moving_swim":0.0,"lift_rides":0,
		"solid_penetrations":0,"valid_one_way":0,"physical_samples":0,"valid_deck_entries":0}


func _reset_measurement() -> void:
	_meter = _new_meter()
	_snapshot = {}
	_discarded = 0.0
	_switch_age = 0.0
	_candidate_medium = 0
	_stable_medium = 0
	_surface_ready = true
	_entry_depth = false
	_dive_entry = Vector2.INF
	_reentries.clear()
	_grounded_landings.clear()
	_checkpoint_hits.clear()
	_last_position = hero.global_position
	_max_x = _last_position.x
	_last_progress_print = _max_x
	_clock = stage.seconds
	_last_jump_time = -99.0
	_path_attempts=0
	_pending_deck_transition=false
	_body_query.shape=_body_shrunk
	_body_query.collision_mask=1
	_body_query.exclude=[hero.get_rid()]
	_measure = true
	stage.checkpoint_reached.connect(_save_meter)


func _save_meter() -> void:
	var index: int = stage.active_checkpoint_index
	if _checkpoint_hits.has(index):
		return
	_checkpoint_hits.append(index)
	_snapshot = {"meter": _meter.duplicate(true), "switch_age":_switch_age,
		"candidate":_candidate_medium,"stable":_stable_medium,"ready":_surface_ready,
		"depth":_entry_depth,"entry":_dive_entry,"reentries":_reentries.duplicate(),
		"landings":_grounded_landings.duplicate(),"max_x":_max_x}
	print("V9 FAROL ",index," ",hero.global_position," ",JSON.stringify(_meter))


func _restore_measurement() -> void:
	_pending_deck_transition=false
	if _snapshot.is_empty():
		_discarded+=float(_meter.elapsed)
		_meter=_new_meter()
		_switch_age=0.0
		_candidate_medium=0
		_stable_medium=0
		_surface_ready=true
		_entry_depth=false
		_dive_entry=Vector2.INF
		_reentries.clear()
		_grounded_landings.clear()
		_clock=stage.seconds
		_last_position=hero.global_position
		_max_x=hero.global_position.x
		return
	_discarded += maxf(0.0,float(_meter.elapsed)-float(_snapshot.meter.elapsed))
	_meter = _snapshot.meter.duplicate(true)
	_switch_age = _snapshot.switch_age
	_candidate_medium = _snapshot.candidate
	_stable_medium = _snapshot.stable
	_surface_ready = _snapshot.ready
	_entry_depth = _snapshot.depth
	_dive_entry = _snapshot.entry
	_reentries.assign(_snapshot.reentries)
	_grounded_landings.assign(_snapshot.landings)
	_max_x = _snapshot.max_x
	_clock = stage.seconds
	_last_position = hero.global_position


func _sample() -> void:
	if not _measure or not is_instance_valid(hero) or not is_instance_valid(stage):
		return
	var now: float = stage.seconds
	var dt := maxf(0.0, now-_clock)
	_clock = now
	var p: Vector2 = hero.global_position
	if dt <= 0.0 or hero.dead:
		_last_position = p
		return
	if _last_position.is_finite():
		var step: Vector2 = p-_last_position
		_meter.max_step = maxf(_meter.max_step,step.length())
		_meter.progress_forward += maxf(0.0,step.x)
		_meter.progress_backward += maxf(0.0,-step.x)
	_last_position = p
	_max_x = maxf(_max_x,p.x)
	var water: CoralWater = hero.swim_water if is_instance_valid(hero.swim_water) else stage.water_at(p.x)
	var swim: bool = hero.controls.swimming and is_instance_valid(hero.swim_water)
	var depth: float = p.y-water.play_surface_y(p.x) if is_instance_valid(water) else -INF
	# La cápsula es vertical y permanece alineada con los pies aun cuando
	# gira el dibujo del nado. Esta es su altura real, no una cota fija del mapa.
	var body_top: float = -hero.body_collision.position.y+hero.body_collision.shape.height*0.5
	# La orden voluntaria de bajar desde una balsa usa la transición original:
	# el primer paso puede conservar aún los pies 2–3 px sobre el plano.
	# Sólo se reconoce cuando hay cubierta física, desciende, el rig de
	# natación no se dibuja ni está atacando; EXIGIR que el siguiente paso
	# vivo ya haya cruzado el agua. No aceptar vuelo nadando sostenido.
	if _pending_deck_transition:
		if swim and depth>=-0.75 and water.covers_x(p.x):
			_meter.valid_deck_entries+=1
			print("V9 ENTRADA BALSA confirmada por inmersión siguiente ",p," profundidad=",depth)
		else:
			_meter.invalid_swim+=1
			print("V9 ENTRADA BALSA no cruza superficie en el siguiente paso ",p," profundidad=",depth)
		_pending_deck_transition=false
	elif swim and depth < -0.75 and depth >= -8.0 and is_instance_valid(hero._swim_ferry) and not hero.swim_rig.visible and hero.velocity.y>0.0 \
			and hero.controls.swim_direction().y>0.05 and hero.swim_combat_phase==DiegoPlayer.SwimCombatPhase.IDLE and water.covers_x(p.x):
		_pending_deck_transition=true
		swim=false # todavía no ha cruzado físicamente el plano (tiempo de superficie)
		print("V9 ENTRADA BALSA pendiente ",p," profundidad=",depth," descenso=",hero.velocity.y)
	var medium := 0 # superficie (incluye salto y contacto con arena somera)
	if swim:
		medium = 1
		if depth >= body_top-0.7:
			_meter.dive += dt
			_entry_depth = true
		else:
			_meter.swim_shallow += dt
		_meter.max_dive_depth = maxf(_meter.max_dive_depth,depth)
		if depth < -0.75 or not water.covers_x(p.x):
			_meter.invalid_swim += 1
			print("V9 NADO SECO pie=",p," depth=",depth," water=",water.position," ancho=",water.width," v=",hero.velocity," deck=",hero._swim_ferry," rig=",hero.swim_rig.visible," mando=",hero.controls.swim_direction()," acción=",hero._action," cuerpo=",hero.body_collision.global_position)
	elif depth>0.7 and hero.is_on_floor():
		_meter.wade += dt
	else:
		_meter.land += dt
	if not swim:
		if hero.is_on_floor():
			_meter.grounded += dt
		else:
			_meter.airborne += dt
	_meter.elapsed += dt
	if hero.velocity.length()>=25.0:
		if swim: _meter.moving_swim+=dt
		else: _meter.moving_surface+=dt
	# Contrastar la cápsula ligeramente reducida con sólidos reales. Los
	# apoyos de una cara son navegables por abajo; se contabilizan aparte.
	var capsule:=hero.body_collision.shape as CapsuleShape2D
	_body_shrunk.radius=maxf(1.0,capsule.radius-2.0)
	_body_shrunk.height=maxf(_body_shrunk.radius*2.0,capsule.height-4.0)
	_body_query.transform=hero.body_collision.global_transform
	var solid:=false
	var solid_detail:Array=[]
	var pass_through:=false
	for hit in hero.get_world_2d().direct_space_state.intersect_shape(_body_query,16):
		var collider:=hit.collider as CollisionObject2D
		if not is_instance_valid(collider): continue
		var owner:=collider.shape_owner_get_owner(collider.shape_find_owner(int(hit.shape)))
		if (owner is CollisionShape2D or owner is CollisionPolygon2D) and bool(owner.get("one_way_collision")):
			pass_through=true
			continue
		solid=true
		if _meter.solid_penetrations<20:
			var details:Array=[]
			if owner is CollisionShape2D:details=[owner.global_position,owner.shape.get_rect()]
			if owner is CollisionPolygon2D:details=[owner.global_position,owner.polygon]
			solid_detail.append([str(collider.name),collider.global_position,collider.get_groups(),details])
	_meter.solid_penetrations+=int(solid)
	_meter.valid_one_way+=int(pass_through)
	_meter.physical_samples+=1
	if solid and _meter.solid_penetrations<=20:
		var slides:Array=[]
		for idx in hero.get_slide_collision_count():
			var info:KinematicCollision2D=hero.get_slide_collision(idx)
			slides.append([str(info.get_collider()),info.get_normal(),info.get_position()])
		print("V9 PENETRACION pie=",p," muestras=",_meter.solid_penetrations," objetivo=",_goal," v=",hero.velocity," aporte=",hero.controls.swim_direction()," sólidos=",solid_detail," slides=",slides," shape=",_body_shrunk.height,"/",_body_shrunk.radius," center=",hero.body_collision.global_position)
	# Antirrebote por olas, juntas y pies que emergen un fotograma al saltar.
	# Una entrada/retorno requiere estado estable y una inmersión real; el
	# regreso a plataforma, además, debe acabar con los pies en soporte.
	if medium != _candidate_medium:
		_candidate_medium = medium
		_switch_age = 0.0
	else:
		_switch_age += dt
	if medium != _stable_medium and _switch_age >= STABLE_SECONDS:
		if medium==1 and _surface_ready:
			_meter.dives += 1
			_dive_entry = p
			_surface_ready = false
			_entry_depth = depth >= body_top-0.7
		_stable_medium = medium
	if _stable_medium==0 and medium==0 and hero.is_on_floor() and _switch_age >= STABLE_SECONDS \
			and not _surface_ready and _dive_entry.is_finite() and depth<=40.0:
		if _entry_depth:
			_meter.cycles += 1
			_meter.surface_returns += 1
			_reentries.append(_dive_entry)
			_grounded_landings.append(p)
			print("V9 CICLO ",_meter.cycles," agua ",_dive_entry," -> apoyo ",p)
		_surface_ready = true
		_entry_depth = false
		_dive_entry = Vector2.INF
	if p.x > _last_progress_print+1600.0:
		_last_progress_print=p.x
		print("V9 avances ",p," keys=",stage.collected_keys," meter=",JSON.stringify(_meter))


func _step(frames: int) -> void:
	for frame in frames:
		# Mantener el conductor vivo V5 en ataques/evitación, salvo cuando
		# la maniobra de navegación precisa una brecha/salto concreto.
		if _skip_combat_nav:
			await physics_frame
		else:
			await super._step(1)
		_sample()
		if _measure and not swim_paused and is_instance_valid(hero.swim_water) and hero.velocity.length()>90.0 \
				and float(_meter.swim_shallow)+float(_meter.dive)>8.0:
			# Si ya ha habido agua real pero la fauna no comprometió un
			# ataque en esta ruta, comprobar la pausa de corriente/nado.
			var at:Vector2=hero.global_position
			var clock:float=stage.seconds
			var clocks:Array=stage.hunters.map(func(h):return h.elapsed)
			game._toggle_pause()
			for tick in 8: await process_frame
			_check(paused and hero.global_position==at and stage.seconds==clock and clocks==stage.hunters.map(func(h):return h.elapsed),"V9 pausa en corriente/nado con fauna viva")
			game._resume_button.pressed.emit()
			swim_paused=true


func _about_to_fall(dir: float) -> Dictionary:
	var origin: Vector2 = hero.global_position
	var space := hero.get_world_2d().direct_space_state
	var dx := dir*clampf(absf(hero.velocity.x)*0.13+24.0,36.0,63.0)
	var q := PhysicsRayQueryParameters2D.create(origin+Vector2(dx,-37.0),origin+Vector2(dx,58.0),1,[hero.get_rid()])
	return space.intersect_ray(q)


func _try_jump_control() -> void:
	if stage.seconds-_last_jump_time < 0.19:
		return
	hero.controls.request_tap_jump()
	_last_jump_time=stage.seconds


func _move_to(at: Vector2, mode: StringName, key_index: int = -1) -> bool:
	_goal=at
	_driver_goal=at
	# Una etapa transversal corta tiene un límite generoso en segundos,
	# no por número de frames (30 y 60 ven el mismo margen).
	var start: Vector2=hero.global_position
	var best:=start.distance_to(at) if is_finite(at.y) else absf(at.x-start.x)
	var stalled:=0.0
	var limit:=clampf(best/90.0+4.0,7.0,90.0)
	var dt:=1.0/float(Engine.physics_ticks_per_second)
	var threshold:=18.0 if key_index<0 else 10.0
	var time:=0.0
	var last_jump_attempt:=-1.0
	var last_mode:=false
	var detour:Array[Vector2]=[]
	var previous_path_time:=-99.0
	while time<limit:
		if hero.dead:
			break
		if key_index>=0 and stage.collected_keys.has(key_index):
			hero.controls.clear_virtual()
			_driver_goal=Vector2.INF
			return true
		var p:Vector2=hero.global_position
		var diff: Vector2=at-p
		if not detour.is_empty() and p.distance_to(detour[0])<35.0:
			detour.pop_front()
		var swim:bool=is_instance_valid(hero.swim_water)
		var want_dry:=mode in [&"walk",&"jump",&"land",&"surface",&"exit"]
		var want_wet:=mode in [&"swim",&"dive",&"water"]
		var dest_water:CoralWater=stage.water_at(at.x)
		var ahead:CoralWater=stage.water_at(p.x+signf(diff.x)*80.0)
		var travel_surface:bool=want_dry or (want_wet and ((swim and hero.swim_water!=dest_water) or (not swim and ((is_instance_valid(ahead) and ahead!=dest_water) or (not is_instance_valid(ahead) and absf(diff.x)>370.0)))))
		var close_x:=absf(diff.x)<threshold
		if key_index<0 and want_wet and mode==&"swim" and swim and hero.swim_water==dest_water and p.x>at.x+28.0 and p.x-at.x<180.0 and p.y>=dest_water.surface_y()+92.0:
			# Se puede esquivar por un estrato diferente del punto de guía.
			# Hito espacial ya atravesado mediante física; no obligar a
			# regresar contra un depredador por un punto que NO es una llave.
			_driver_goal=Vector2.INF
			return true
		var checkpoint:bool=stage.checkpoint_positions().any(func(l):return Vector2(l).distance_to(at)<1.0)
		var close_y:=not is_finite(at.y) or absf(diff.y)<36.0 or (mode==&"walk" and not checkpoint)
		if key_index<0 and close_x and close_y and (not want_dry or not swim) and (not want_wet or swim) and (mode!=&"land" or hero.is_on_floor()):
			# No exige detenerse en cada punto, para no inflar artificialmente
			# los tiempos de superficie con aceleraciones fabricadas.
			_driver_goal=Vector2.INF
			return true
		if started_media_changed(swim,last_mode,time):
			hero.controls.clear_virtual()
		last_mode=swim
		_skip_combat_nav=false
		if swim:
			var water:CoralWater=hero.swim_water
			if want_wet and not travel_surface and water.covers_x(at.x) and (detour.is_empty() and (stalled>1.2 or (diff.length()<=850.0 and time<0.7 and not _segment_clear(p,at,water)))) and time-previous_path_time>1.5:
				var alternative:=_search_swim_path(p,at,water,key_index<0)
				previous_path_time=time
				if not alternative.is_empty():
					detour.assign(alternative.route)
					var chosen:Vector2=alternative.goal
					if key_index<0 and chosen.distance_to(at)>36.0:
						print("V9 CARRIL ALTERNATIVO físico ",at," -> ",chosen)
						at=chosen
						best=p.distance_to(at)
					stalled=0.0
					_path_attempts+=1
			if not detour.is_empty():
				diff=detour[0]-p
			hero.controls.set_virtual_axis(0)
			var top:=water.play_surface_y(p.x)
			var drift:=water.current_at(p.y,p.x)
			var vertical:=water.vertical_current_at(p.x,p.y)
			var target_y:=p.y+diff.y if is_finite(at.y) else top+115.0
			if travel_surface:
				# Salida por un apoyo existente o una playa. La orden arriba
				# solo llega a flotación. El toque voluntario de salto emerge.
				target_y=top+30.0
			var axis := Vector2(clampf((diff.x-hero.velocity.x*0.12)/64.0-drift/232.0,-1.0,1.0),
				clampf((target_y-p.y-hero.velocity.y*0.10)/73.0-vertical/185.0,-1.0,1.0))
			var near_bank:bool=water.shore_distance(p.x)<130.0
			var near_deck:bool=water.surface_walkable(p.x,102.0)
			if not water.sealed:
				for deck in stage.moving_platforms:
					if is_instance_valid(deck) and absf(deck.position.x-p.x)<145.0 and absf(deck.position.y-top)<90.0: near_deck=true
			if travel_surface and p.y<=top+134.0 and (near_bank or near_deck) \
					and stage.seconds-_last_jump_time>=0.28:
				# No iniciar el impulso ofensivo por error en aguas profundas.
				# Pulso neutro y después recuperar avance normal.
				axis=Vector2.ZERO
				_try_jump_control()
				_skip_combat_nav=true
			hero.controls.set_virtual_swim_direction(axis.limit_length())
		else:
			hero.controls.set_virtual_swim_direction(Vector2.ZERO)
			var axis:=clampf((diff.x-hero.velocity.x*absf(hero.velocity.x)/3600.0)/52.0,-1.0,1.0)
			if travel_surface and want_dry and is_finite(at.y) and diff.y>48.0 and absf(diff.x)<40.0 and hero.is_on_floor():
				var space:=hero.get_world_2d().direct_space_state
				for distance in [45.0,80.0,120.0,160.0,200.0,240.0]:
					var found_drop:=false
					for side in [-1.0,1.0]:
						var hit:=space.intersect_ray(PhysicsRayQueryParameters2D.create(p+Vector2(side*distance,-15.0),p+Vector2(side*distance,40.0),1,[hero.get_rid()]))
						if hit.is_empty():axis=side;found_drop=true;break
					if found_drop:break
			hero.controls.set_virtual_axis(axis)
			var direction:=signf(diff.x)
			if not is_zero_approx(direction):
				var upcoming:=_about_to_fall(direction)
				var should_jump:bool=mode==&"jump" and hero.is_on_floor() and absf(diff.x)>25.0
				if travel_surface and hero.is_on_floor() and absf(diff.x)>30.0:
					should_jump=should_jump or upcoming.is_empty() or (is_finite(at.y) and diff.y < -47.0) or hero.is_on_wall()
				if want_wet and not travel_surface and hero.is_on_floor() and absf(diff.x)<35.0:
					# Para bucear por el bordo hay que salir físicamente del
					# soporte. La marca no debe estar bajo roca transitable.
					axis=direction
				if should_jump:
					_try_jump_control()
					last_jump_attempt=time
				elif travel_surface and not hero.is_on_floor() and hero.jumps_used<2 and hero.velocity.y>50.0 \
						and absf(diff.x)>28.0 and (hero.is_on_wall() or upcoming.is_empty() or (is_finite(at.y) and diff.y< -18.0)) and time-last_jump_attempt>0.24:
					_try_jump_control()
					last_jump_attempt=time
				# El objetivo acuático no desactiva el contrajuego visible:
				# incluso entrando al canal, esquivar la pinza que caza en tierra.
				# La sonda de huecos ya no salta si quiere sumergirse.
			if want_dry and mode==&"land" and absf(diff.x)<110.0:
				_skip_combat_nav=true
		await _step(1)
		time+=dt
		var distance:float=hero.global_position.distance_to(at) if is_finite(at.y) else absf(hero.global_position.x-at.x)
		if distance<best-3.0:
			best=distance
			stalled=0.0
		else:
			stalled+=dt
		if stalled>3.5 and travel_surface and hero.is_on_wall() and not swim:
			_try_jump_control()
		if stalled>10.0:
			break
	_skip_combat_nav=false
	_driver_goal=Vector2.INF
	hero.controls.clear_virtual()
	var contacts:=[]
	for index in hero.get_slide_collision_count():
		var hit:KinematicCollision2D=hero.get_slide_collision(index)
		var collider:=hit.get_collider() as CollisionObject2D
		var details:Array=[]
		if is_instance_valid(collider):
			for owner_id in collider.get_shape_owners():
				var owner:=collider.shape_owner_get_owner(owner_id)
				if owner is CollisionShape2D:
					details.append([owner.global_position,owner.shape.get_rect(),owner.one_way_collision])
				elif owner is CollisionPolygon2D:details.append([owner.global_position,owner.polygon,owner.one_way_collision])
		contacts.append([str(collider),hit.get_normal(),collider.global_position if is_instance_valid(collider) else Vector2.ZERO,collider.get_groups() if is_instance_valid(collider) else [],details])
	print("V9 ATASCO target=",at," medium=",mode," key=",key_index," pie=",hero.global_position,
		" v=",hero.velocity," vida=",hero.health," wet=",hero.controls.swimming,
		" contacts=",contacts," t=",time," st=",stalled)
	return false


func started_media_changed(swim: bool, prior: bool, time: float) -> bool:
	return time>0 and swim!=prior


func _walk_to(x: float) -> bool:
	return await _move_to(Vector2(x,INF),&"walk")


func _jump_to(x: float,y: float) -> bool:
	return await _move_to(Vector2(x,y),&"jump")


func _steer_to(_water: CoralWater, target: Vector2, key_index: int) -> bool:
	var water:CoralWater=stage.water_at(target.x)
	var m:=&"swim" if is_instance_valid(water) and target.y>=water.play_surface_y(target.x)+36.0 else &"exit"
	return await _move_to(target,m,key_index)


func _v9_marks() -> Array:
	var routes:Array=stage.get_meta(&"coral_v9_route",[])
	var result:Array=[]
	var relief_seen:Array=[]
	for mark:Dictionary in routes:
		var at:Vector2=mark.at
		if at.distance_to(stage.DEFINITION.goal)<1.0 and not mark.has("key"):
			# El portón no se puede atravesar antes de insertar las llaves.
			continue
		var replaced:=false
		for passage:Dictionary in stage.ocean_passages:
			if passage.habitat!=&"relief" or Vector2(passage.point).distance_to(at)>1.0 or mark.has("key"):
				continue
			var chapter:Dictionary=stage.relief_at(at.x)
			var chapter_id=chapter.get("id",&"")
			if relief_seen.has(chapter_id):replaced=true;break
			var points:Array=chapter.get("route_points",[])
			if chapter_id in [&"costillas_del_pecio",&"costillas_escalonadas_v9"] and not chapter.get("alternate_route_points",[]).is_empty():
				points=chapter.alternate_route_points
			if not points.is_empty():
				relief_seen.append(chapter_id)
				for p:Vector2 in points:
					var water:CoralWater=stage.water_at(p.x)
					if is_instance_valid(water) and p.y>water.surface_y()+65.0:
						result.append({"at":p,"action":&"swim"})
				replaced=true
			break
		if not replaced:
			# En el pecio redondeado antiguo de 2-3, una llegada oblicua
			# puede rozar el canto inferior si se apunta directamente al
			# centro del casco. Elegir el carril inferior desde antes del
			# labio físico (no eliminar colisión ni cambiar el terreno).
			var approach_water:CoralWater=stage.water_at(at.x)
			if not mark.has("key") and stage.DEFINITION.level_number==3 and is_instance_valid(approach_water):
				for wreck:CoralWreck in approach_water.wrecks:
					if wreck.v9_rounded_boards and at.distance_to(wreck.position+Vector2(0,86))<2.0:
						var lower:=wreck.position+Vector2(-355,126)
						if approach_water.floor_y_at(lower.x)>lower.y+24.0:
							result.append({"at":lower,"action":&"swim"})
							result.append({"at":wreck.position+Vector2(0,126),"action":&"swim"})
							replaced=true
						break
			if not replaced:result.append(mark)
	# Los muelles altos ya presentes se vuelven ahora terrestres. Leer
	# sus elevadores REALES y preparar un itinerario de subida, no saltar
	# por encima de una pared imposible ni suprimir el collider.
	for carrier in stage.moving_platforms:
		if not is_instance_valid(carrier):continue
		var d:MovingPlatformDefinition=carrier.definition
		if absf(d.start_position.x-d.end_position.x)>12.0 or absf(d.start_position.y-d.end_position.y)<205.0:continue
		var x:float=d.start_position.x
		var high:float=minf(d.start_position.y,d.end_position.y)
		if high>420.0:continue # no es un elevador hacia un muelle emergido
		var selected:=Rect2()
		for r:Rect2 in stage.DEFINITION.recovery_platforms:
			if r.position.x<x+40.0 or r.position.x>x+260.0 or absf(r.position.y-high)>76.0 or r.position.y>390.0:continue
			selected=r;break
		if not selected.has_area():continue
		var trigger:=x
		var water:CoralWater=stage.water_at(x)
		if is_instance_valid(water):trigger=maxf(trigger,water.position.x+water.width+70.0)
		result.append({"at":Vector2(trigger,600.0),"action":&"lift","lift":d.platform_id,
			"landing":Vector2(selected.position.x+70.0,selected.position.y),"dock":selected})
	# 2-3 V4: dos carriles alternativos ya libres en la geometría
	# histórica. El conductor evita el núcleo de la tinta por encima
	# (cápsula libre y730, x22600..23240) y el casco por debajo (y1280).
	# No trasladar llaves ni criaturas ni prolongar inmunidades.
	if stage.DEFINITION.level_number==3 and stage.has_meta(&"campaign_expansion_v4"):
		result=result.filter(func(mark:Dictionary)->bool:
			var p:Vector2=mark.at
			return mark.has("key") or StringName(mark.get("action",&"walk")) not in [&"swim",&"dive"] \
				or ((p.x<22620 or p.x>23190) and (p.x<24830 or p.x>25670)))
		for p:Vector2 in [Vector2(22620,730),Vector2(22840,730),Vector2(23090,730),
			Vector2(24830,1280),Vector2(25200,1280),Vector2(25640,1280)]:
			result.append({"at":p,"action":&"swim"})
	# V4 traslada los dos sensores a claros físicos; visitar los activos
	# además de los antiguos hitos de autoría para medir la ruta completa.
	for lamp:Vector2 in stage.checkpoint_positions():
		if not result.any(func(mark:Dictionary)->bool:return Vector2(mark.at).distance_to(lamp)<1.0):
			result.append({"at":lamp,"action":&"walk"})
	result.sort_custom(func(a:Dictionary,b:Dictionary):return a.at.x<b.at.x)
	return result


func _full_reef_route(id: String, path: String) -> void:
	_reset_measurement()
	_counting_campaign=true
	var marks:=_v9_marks()
	var index:=0
	_check(not marks.is_empty(),id+": marcas de ruta principal de autoría")
	while index<marks.size():
		var mark:Dictionary=marks[index]
		var at:Vector2=mark.at
		var mode:StringName=mark.get("action",mark.get("medium",&"walk"))
		var key_index:int=mark.get("key",-1)
		var moved:=false
		if mode==&"lift": moved=await _ride_lift(mark)
		else: moved=await _move_to(at,mode,key_index)
		if moved:
			index+=1
			continue
		if not hero.dead or _retries>=3:
			_check(false,"%s: no supera la marca %d %s"%[id,index,mark])
			break
		_measure=false
		for tick in range(roundi(3.0*Engine.physics_ticks_per_second)):
			if paused: break
			await physics_frame
		if not _check(paused and hero.dead,id+": menú real de pérdida"):
			break
		var resume_at:Vector2=stage.respawn_position
		game._resume_button.pressed.emit()
		await physics_frame
		if not _check(not hero.dead and hero.global_position.distance_to(resume_at)<4.0,id+": recuperación real desde farol"):
			break
		_retries+=1
		_restore_measurement()
		_measure=true
		index=0
		while index<marks.size() and Vector2(marks[index].at).x<hero.global_position.x-24.0:
			index+=1
		print(id," RETORNO ",_retries," ",hero.global_position," -> ",index," tiempo descartado ",_discarded)
	var completed:=false
	if index==marks.size() and not marks.is_empty():
		completed=await _walk_to(GATE_DRIVER.approach_x(stage)) and await GATE_DRIVER.finish(self,stage,hero)
	_measure=false
	_counting_campaign=false
	if _pending_deck_transition:
		_meter.invalid_swim+=1
		_pending_deck_transition=false
	_check(completed and stage.completed and stage.collected_keys.size()==3 and LevelProgress.new(path).is_completed(id),id+": aparición → tres llaves → portón físico → guardado real")
	_check(_checkpoint_hits==[0,1] and stage.checkpoint_positions().size()==2 and not stage._secret_life_taken(),id+": dos faroles jugables alcanzados en orden; secreto opcional")
	_check(_meter.cycles>=2,id+": %d inmersiones completas seguidas de salida a apoyo real"%_meter.cycles)
	var land:=float(_meter.land)+float(_meter.wade)
	var aqua:=float(_meter.dive)+float(_meter.swim_shallow)
	var total:=maxf(0.001,land+aqua)
	var share:=land/total
	var report:Dictionary=_meter.duplicate()
	report["surface_share"]=share
	report["underwater_share"]=_meter.dive/total
	report["moving_surface_share"]=_meter.moving_surface/maxf(0.001,_meter.moving_surface+_meter.moving_swim)
	report["swim_share"]=aqua/total
	report["discarded_attempt_seconds"]=_discarded
	report["stage_seconds"]=stage.seconds
	report["checkpoint_hits"]=_checkpoint_hits
	report["retries"]=_retries
	report["deaths"]=_death_count
	report["completed"]=completed
	report["health"]=hero.health
	report["marks"]=index
	report["marks_total"]=marks.size()
	report["collision_route_searches"]=_path_attempts
	report["physics_hz"]=Engine.physics_ticks_per_second
	print("V9 RESULTADO ",id," ",JSON.stringify(report))
	_check(completed and share>=SURFACE_MIN and share<=SURFACE_MAX, "%s: %.2f%% tiempo de superficie / %.2f%% nado (%.2f%% completamente sumergido)"%[id,100.0*share,100.0*aqua/total,100.0*float(_meter.dive)/total])
	_check(_meter.invalid_swim==0 and _meter.max_step<=maxf(40.0,1200.0/Engine.physics_ticks_per_second),id+": sin nado seco ni discontinuidad física (%d entradas válidas desde balsa)"%_meter.valid_deck_entries)
	_check(_meter.solid_penetrations==0,id+": %d muestras físicas, cero penetraciones de sólidos (%d ascensos válidos de una cara)"%[_meter.physical_samples,_meter.valid_one_way])
	_check(completed and hero.health>0 and _active_count==stage.enemies.size(),id+": campaña con fauna íntegra y daño habilitado")


func _open_and_verify(number: int,id: String,progress: LevelProgress,path: String) -> void:
	# Apertura mediante selector real, verificando el ID; a continuación
	# volver a crear esa escena con almacenamiento aislado ANTES de ready.
	var selector:Control=load("res://game/boot/coral_adventures.tscn").instantiate()
	selector.progress=progress
	root.add_child(selector)
	current_scene=selector
	for f in 4: await process_frame
	selector.level_buttons[number-1].pressed.emit()
	for f in 10: await process_frame
	game=current_scene as Node2D
	if not _check(is_instance_valid(game) and game.get("stage") is CoralStage \
			and game.stage.DEFINITION.level_id==id,id+": carga selector real"):
		return
	var scene_path:String=game.scene_file_path
	await AUDIO_CLEANUP.retire_scene(self,game)
	var inventory:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(REFERENCE))
	var expected:Dictionary=inventory.phases[str(number)]
	var old_collection:=CollectionProgress.new(path+".collection")
	old_collection.register_level(id,expected.collection_ids)
	var old_id:String=expected.collection_ids.keys()[0]
	if not old_collection.has_item(old_id):
		_check(old_collection.collect_item(id,old_id,expected.collection_ids[old_id]),id+": carga del ID histórico en el guardado temporal")
	await _open(number,progress,path)
	_check(game.scene_file_path==scene_path,id+": misma escena con almacén temporal")
	swim_paused=false
	_check_scope(id,expected,old_id)
	await _full_reef_route(id,path)
	_check(stage.completed and LevelProgress.new(path).is_completed(id),id+": progreso persistido")
	var saved:=CollectionProgress.new(path+".collection")
	_check(saved.collected==game.collection_progress.collected,id+": colección persistente al recargar")
	if _meter.swim_shallow+_meter.dive>4.0:
		_check(swim_paused,id+": pausa durante nado/corriente con fauna viva (motor/duración congelados)")
	await _close()
	if OS.has_environment("CORAL_ROUTE_COMPACT"):
		# La sonda local no se mezcla con estadísticas de campaña.
		_measure=false
		await _open(number,progress,path)
		await _compact_touch_real(number,id)
		await _close()


func _xy(a:Array) -> Vector2:
	return Vector2(a[0],a[1])


func _check_scope(id:String, original:Dictionary, old_id:String) -> void:
	var d:ForestLevelDefinition=stage.DEFINITION
	var ext:Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
	var prefix_ok:=d.spawn==_xy(original.spawn)
	var meta_ok:=d.goal==_xy(original.goal) and is_equal_approx(d.width,float(original.world_width))
	if not ext.is_empty():
		var length:float=[30600.0,29350.0,27100.0][d.level_number-1]
		meta_ok=ext.old_goal==_xy(original.goal) and is_equal_approx(float(ext.old_width),float(original.world_width)) \
			and is_equal_approx(d.width,float(original.world_width)+length) and d.goal==Vector2(d.width-200,600) \
			and stage.exit_door.position==d.goal
	_check(prefix_ok and meta_ok,id+": origen y longitud V9 conservados, delta V4 declarada y portón real")
	var key_count:int=stage.level_keys.size()
	var keys_ok:bool=key_count==3 and stage.collected_keys.is_empty() and not stage.exit_door.is_open
	for i in key_count:
		keys_ok=keys_ok and stage.level_keys[i].slot==i
	var lamps:Array=stage.checkpoint_positions()
	var lamps_ok:bool=lamps.size()==2 and lamps[0]==_xy(original.checkpoints[0]) and lamps[1]==_xy(original.checkpoints[1])
	if not ext.is_empty():
		lamps_ok=lamps.size()==2 and lamps==ext.checkpoint_positions and lamps[0].x<lamps[1].x
	_check(keys_ok and lamps_ok \
		and d.secret_grove==_xy(original.secret),id+": 3 llaves ranuradas, 2 faroles y secreto original, puerta cerrada")
	var ids:Dictionary=stage.collection_progress._manifests.get(d.level_id,{})
	var expected:Dictionary=original.collection_ids
	_check(ids==expected and ids.size()<=100 and stage.collection_progress.has_item(old_id) and stage.collectibles.any(func(i):return i.persistent_id==old_id and not i.visible),id+": %d IDs de colección intactos; el guardado anterior no reaparece"%ids.size())
	var ordinary:Dictionary={}
	var hunters:Dictionary={}
	for e in stage.enemies:
		ordinary[e.kind]=ordinary.get(e.kind,0)+1
	for e in stage.hunters:
		hunters[e.kind]=hunters.get(e.kind,0)+1
	var seen:Array=ordinary.keys();seen.sort()
	var previous:Array=original.fauna.keys();previous.sort()
	_check(seen==previous and stage.enemies.all(func(e):return e.active and e.has_visible_art()) \
		and stage.hunters.all(func(e):return not e.defeated and e.get_parent()==stage and e.has_method("advance")) \
		and hero.coral_combat_enabled and hero.swim_combat_resolver.is_valid(),id+": elenco exclusivo 3/4/5 y combate real V5 activo")
	print("V9 CENSO ",id," normal=",ordinary," prev=",original.fauna," predadores=",hunters," prev=",original.hunters)
	var flat:bool=stage.ocean_paths.size()>=2 and stage.ocean_paths.all(func(w):return is_equal_approx(w.surface_y(),CoralWater.BEACH_SURFACE))
	_check(flat,id+": al menos dos bahías con nivel del mar horizontal")


func _touch(index:int, at:Vector2, down:bool) -> void:
	var event:=InputEventScreenTouch.new()
	event.index=index
	event.position=at
	event.pressed=down
	root.push_input(event,true)


func _drag(index:int, at:Vector2) -> void:
	var event:=InputEventScreenDrag.new()
	event.index=index
	event.position=at
	root.push_input(event,true)


func _touch_move(index:int, direction:Vector2) -> bool:
	if not game.touch._pointers.has(index): return false
	var pointer:Dictionary=game.touch._pointers[index]
	_drag(index,pointer.origin+direction.limit_length()*game.touch._travel*1.14)
	return true


func _capsule_clear(at:Vector2) -> bool:
	var q:=PhysicsShapeQueryParameters2D.new()
	q.shape=hero.body_collision.shape
	q.collision_mask=1
	q.exclude=[hero.get_rid()]
	q.transform=Transform2D(0.0,at+hero.body_collision.position-Vector2(0,2.0))
	return hero.get_world_2d().direct_space_state.intersect_shape(q,8).is_empty()


func _compact_touch_real(number:int,id:String) -> void:
	# Banco focal (instancia diferente): solo la colocación inicial se
	# prepara mediante fixture de orilla, verificado por collider. Desde
	# aquí todos los cambios de medio y pausa son por dos dedos REALES.
	game.settings.legacy_touch_zones=false
	game.settings.classic_touch=true
	game.settings.left_handed=true
	game.settings.show_touch=true
	game.touch.refresh()
	_skip_combat_nav=true
	await _step(3)
	var source:CoralWater
	var initial:=Vector2.INF
	for w in stage.ocean_paths:
		if w.shore_banks.x<=0.0: continue
		var x:float=w.position.x-160.0
		var hit:=hero.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x,200),Vector2(x,720),1,[hero.get_rid()]))
		if hit.is_empty():continue
		var p:Vector2=hit.position
		if _capsule_clear(p):
			source=w;initial=p;break
	if not _check(is_instance_valid(source),id+": fixture independiente de playa física para tacto"):
		_skip_combat_nav=false
		return
	hero.respawn(initial)
	await _step(5)
	var move:=Vector2(root.size.x*0.74,root.size.y*0.53)
	var finger:=71
	_touch(finger,move,true)
	var reached_deep:=false
	var held_during_transition:=false
	var jump_at:Vector2=game.touch.control_rect(&"jump").get_center()
	var depth:=0.0
	var surface:float=source.surface_y()
	var rate:=Engine.physics_ticks_per_second
	var entry:=Vector2.INF
	for i in range(roundi(rate*6.0)):
		var direction:=Vector2.RIGHT
		if hero.swim_water==source:
			held_during_transition=game.touch._pointers.has(finger)
			direction=Vector2(0.72,0.68)
		if not _touch_move(finger,direction):break
		await _step(1)
		if hero.dead:break
		depth=maxf(depth,hero.global_position.y-source.play_surface_y(hero.position.x))
		if hero.swim_water==source and depth>205.0 and hero.position.x>source.position.x+430.0:
			reached_deep=true
			entry=hero.global_position
			break
	_check(reached_deep and held_during_transition and not hero.dead and hero.swim_rig.visible and is_equal_approx(surface,source.surface_y()),id+": dedo continuo cruza playa al nado; profundidad real y mar horizontal")
	if reached_deep:
		var can_diagonal:=false
		var aim:=Vector2(1.0,-0.65).normalized()
		for dir in [aim,Vector2(-1.0,-0.65).normalized(),Vector2(1.0,0.65).normalized()]:
			if _capsule_clear(hero.global_position+dir*100.0):
				aim=dir;can_diagonal=true;break
		var serial:int=hero.swim_combat_serial
		if can_diagonal and _touch_move(finger,aim):
			_touch(72,jump_at,true)
			await _step(1)
			_check(hero.swim_combat_serial==serial+1 and hero.controls.swim_direction().dot(aim)>0.70 and not hero.controls._presses.has(&"grab_throw"),id+": dos dedos espejo: brazada diagonal no se confunde con acción")
			var at:Vector2=hero.global_position
			var clock:float=stage.seconds
			var strike:float=hero.swim_combat_elapsed
			game._toggle_pause()
			for i in 5: await process_frame
			_check(paused and hero.global_position==at and is_equal_approx(stage.seconds,clock) and is_equal_approx(hero.swim_combat_elapsed,strike),id+": pausa física en la brazada táctil")
			game._resume_button.pressed.emit()
			_touch(72,jump_at,false)
			_touch(finger,move,false)
			await _step(roundi(rate*0.95))
			_check(hero.swim_combat_serial==serial+1 and hero.controls.swim_direction().is_zero_approx(),id+": reanudar y soltar no repite impulso ni deja dirección")
			_touch(finger,move,true)
		else:
			_check(false,id+": espacio real para la brazada diagonal del mando")
		for i in range(roundi(rate*7.0)):
			if hero.dead:break
			var dir:=Vector2.LEFT
			if hero.swim_water==source and hero.position.y>source.surface_y()+110.0:
				dir=Vector2(-0.2,-1.0) if hero.position.x<source.position.x+390.0 else Vector2(-0.85,-0.60)
			if not _touch_move(finger,dir):break
			await _step(1)
			if hero.position.x<source.position.x-40.0 and not hero.controls.swimming and hero.is_on_floor():break
		_check(hero.position.x<source.position.x-40.0 and not hero.controls.swimming and hero.is_on_floor() and hero.global_position.distance_to(entry)>300.0 and not hero.dead,id+": remonta playa desde el agua con pulgar y vuelve a suelo real")
	_touch(finger,move,false)
	await _step(3)
	_check(hero.controls.swim_direction().is_zero_approx() and is_zero_approx(hero.controls.horizontal()) and not hero.controls._presses.has(&"grab_throw"),id+": soltar el mando elimina dirección y no produce acción")
	_skip_combat_nav=false


func _clear_foot(at:Vector2, water:CoralWater) -> bool:
	if not water.covers_x(at.x) or at.y<water.play_surface_y(at.x)+90.0 or at.y>water.floor_y_at(at.x)-2.0:
		return false
	_body_query.transform=Transform2D(0.0,at+hero.body_collision.position)
	var capsule:=hero.body_collision.shape as CapsuleShape2D
	_body_shrunk.radius=maxf(1.0,capsule.radius-2.0)
	_body_shrunk.height=maxf(_body_shrunk.radius*2.0,capsule.height-4.0)
	return hero.get_world_2d().direct_space_state.intersect_shape(_body_query,1).is_empty()


func _segment_clear(from:Vector2,to:Vector2,water:CoralWater) -> bool:
	if not from.is_finite() or not to.is_finite():return false
	var count:=maxi(1,ceili(from.distance_to(to)/28.0))
	for index in range(1,count+1):
		if not _clear_foot(from.lerp(to,float(index)/count),water):return false
	return true


func _search_swim_path(from:Vector2,target:Vector2,water:CoralWater,allow_alt:bool) -> Dictionary:
	# Una decisión de itinerario utiliza exclusivamente sólidos físicos
	# (sin cambiar IA ni posiciones). No exigir punto de autoría situado
	# bajo una repisa unilateral si existe carril visible por arriba/abajo.
	# Los puntos candidatos son pies; cada arista verifica la cápsula.
	var x0:=maxf(water.position.x+70.0,minf(from.x,target.x)-250.0)
	var x1:=minf(water.position.x+water.width-70.0,maxf(from.x,target.x)+250.0)
	if x1-x0<40.0 or x1-x0>2800.0:return {}
	var y0:=water.surface_y()+92.0
	var y1:=water.floor_y()-12.0
	var nx:=maxi(2,ceili((x1-x0)/63.0)+1)
	var ny:=maxi(2,ceili((y1-y0)/62.0)+1)
	var a:=AStar2D.new()
	var cells:Dictionary={}
	var sources:Array=[]
	var destinations:Array=[]
	for x in nx:
		for y in ny:
			var p:=Vector2(lerpf(x0,x1,float(x)/(nx-1)),lerpf(y0,y1,float(y)/(ny-1)))
			if not _clear_foot(p,water):continue
			var idx:=x*ny+y+2
			a.add_point(idx,p)
			cells[Vector2i(x,y)]=idx
			if p.distance_to(from)<=240.0: sources.append([p.distance_to(from),idx])
			if p.distance_to(target)<=390.0: destinations.append([p.distance_to(target)+absf(p.x-target.x)*1.5,idx])
	if cells.is_empty():return {}
	for cell:Vector2i in cells:
		var left:int=cells[cell]
		var p:=a.get_point_position(left)
		for offset in [Vector2i(1,0),Vector2i(0,1),Vector2i(1,1),Vector2i(1,-1)]:
			var neighbor:Vector2i=cell+offset
			if not cells.has(neighbor):continue
			var right:int=cells[neighbor]
			if _segment_clear(p,a.get_point_position(right),water):a.connect_points(left,right)
	a.add_point(0,from)
	sources.sort_custom(func(l,r):return l[0]<r[0])
	var source_count:=0
	for item in sources:
		var point:=a.get_point_position(item[1])
		if not _segment_clear(from,point,water):continue
		a.connect_points(0,item[1]);source_count+=1
		if source_count>=8:break
	if source_count==0:return {}
	var destination:=target
	a.add_point(1,target)
	destinations.sort_custom(func(l,r):return l[0]<r[0])
	for item in destinations:
		if a.get_point_position(item[1]).distance_to(target)>240.0:continue
		if _segment_clear(a.get_point_position(item[1]),target,water):a.connect_points(item[1],1)
	var route:=a.get_point_path(0,1)
	if route.is_empty() and allow_alt:
		for item in destinations:
			if absf(a.get_point_position(item[1]).x-target.x)>67.0:continue
			route=a.get_point_path(0,item[1])
			if not route.is_empty():destination=route[-1];break
	if route.size()<2:return {}
	# Suavizar sobre las mismas consultas: sólo saltar vértices si la
	# cápsula es navegable en TODO el segmento recto, sin ensancharla.
	var simplified:Array[Vector2]=[]
	var cursor:=0
	while cursor<route.size()-1:
		var next:=cursor+1
		for candidate in range(mini(route.size()-1,cursor+7),cursor,-1):
			if _segment_clear(route[cursor],route[candidate],water):next=candidate;break
		simplified.append(route[next]);cursor=next
	return {"route":simplified,"goal":destination}


func _ride_lift(mark:Dictionary) -> bool:
	var lift:ForestMovingPlatform
	for candidate in stage.moving_platforms:
		if candidate.definition.platform_id==mark.lift:lift=candidate;break
	if not is_instance_valid(lift):return false
	var d:MovingPlatformDefinition=lift.definition
	var x:float=d.start_position.x
	var low:float=maxf(d.start_position.y,d.end_position.y)
	var high:float=minf(d.start_position.y,d.end_position.y)
	var landing:Vector2=mark.landing
	var dock:Rect2=mark.dock
	print("V9 ELEVADOR ",d.platform_id," pie=",hero.global_position," inferior=",low," superior=",high," destino=",landing)
	# Si el héroe ya está sobre la misma cubierta por vía alta, no forzar
	# una vuelta artificial a un elevador inferior. Exigir llegada física.
	if hero.global_position.x>=dock.position.x and hero.global_position.x<=dock.end.x and absf(hero.position.y-dock.position.y)<36.0:
		return true
	var side:float=1.0 if hero.position.x>x+10.0 else -1.0
	var approach:=x+side*(d.width*0.5+32.0)
	approach=minf(approach,dock.position.x-33.0)
	if stage.has_meta(&"campaign_expansion_v4") and d.platform_id==&"coral_03_platform_17":
		# La pinza persigue desde la orilla izquierda. El suelo derecho
		# es alcanzable por debajo del carro; esperar fuera de su contacto.
		var alternate:=dock.position.x-33.0
		var floor:=hero.get_world_2d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters2D.create(Vector2(alternate,580),Vector2(alternate,650),1))
		if not floor.is_empty() and Vector2(floor.position).y>=580.0: approach=alternate
	if not await _move_to(Vector2(approach,INF),&"walk"):return false
	var began:float=stage.seconds
	var board_y:=INF
	var lifted:=0.0
	var boarded:=false
	var departure:=false
	var rate:=Engine.physics_ticks_per_second
	var budget:=2.0*(d.travel_seconds+d.stop_seconds)+7.0
	for frame in range(ceili(rate*budget)):
		if hero.dead:break
		var p:Vector2=hero.global_position
		var deck_y:float=lift.global_position.y
		var carries:=lift.carries(hero)
		if carries:
			if not boarded:
				boarded=true;board_y=p.y
				print("V9 PISA ELEVADOR ",d.platform_id," ",p)
			lifted=maxf(lifted,board_y-p.y)
			if deck_y<=high+26.0 and lifted>=75.0:
				departure=true
				break
			hero.controls.set_virtual_axis(clampf((x-p.x-hero.velocity.x*0.12)/42.0,-0.65,0.65))
		else:
			if is_instance_valid(hero.swim_water):
				var water:CoralWater=hero.swim_water
				var top:=water.play_surface_y(p.x)
				hero.controls.set_virtual_axis(0)
				if p.y>top+100.0:
					hero.controls.set_virtual_swim_direction(Vector2(clampf((x-p.x)/90.0,-0.75,0.75),-1.0).limit_length())
				else:
					hero.controls.set_virtual_swim_direction(Vector2(clampf((approach-p.x)/70.0,-1.0,1.0),-0.65).limit_length())
					if stage.seconds-_last_jump_time>0.3:_try_jump_control()
			elif deck_y>=low-115.0 or (boarded and p.y<deck_y+45.0):
				var dx:=x-p.x
				hero.controls.set_virtual_axis(clampf((dx-hero.velocity.x*absf(hero.velocity.x)/3200.0)/44.0,-1.0,1.0))
				if hero.is_on_floor() and p.y>deck_y-8.0 and absf(dx)<260.0:_try_jump_control()
			else:
				hero.controls.set_virtual_axis(clampf((approach-p.x-hero.velocity.x*0.15)/46.0,-0.85,0.85))
		await _step(1)
	hero.controls.clear_virtual()
	if not departure:
		print("V9 ELEVADOR NO SUBE ",d.platform_id," pie=",hero.global_position," plataforma=",lift.position," salud=",hero.health," subido=",lifted," tiempo=",stage.seconds-began)
		return false
	# Un salto voluntario desde la cubierta del elevador hasta el apoyo
	# del muelle. La inercia y posición proceden del CharacterBody2D.
	_try_jump_control()
	var ok:=await _move_to(landing,&"land")
	if ok and hero.is_on_floor() and hero.global_position.x>dock.position.x and absf(hero.position.y-dock.position.y)<9.0:
		_meter.lift_rides+=1
		print("V9 ELEVADOR REAL ",d.platform_id," alza=",lifted," llegada=",hero.global_position," t=",stage.seconds-began)
		return true
	print("V9 ELEVADOR aterrizaje fallido ",d.platform_id," pie=",hero.global_position," destino=",landing)
	return false
