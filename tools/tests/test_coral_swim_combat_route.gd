extends "res://tools/tests/test_coral_crossing.gd"
## Prueba de campaña viva. Mantener el conductor geométrico y adaptar
## únicamente los mandos a la postura visible de la fauna. No modifica
## salud, máscaras, IA ni posiciones durante el recorrido completo.
var attack_requests := 0
var evade_requests := 0
var _gesture_rest := 0
var _last_impacts := 0
var _victories := 0
var _repelled := 0
var _blocks := 0
var _seen_serial := 0
var _active_count := 0
var _manual_recess := false
var _block_origin := Vector2.INF
var _block_until := 0
var _retries := 0
var _death_count := 0
var _counting_campaign := false
var _already_dead := false
var _driver_goal := Vector2.INF


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			Engine.physics_ticks_per_second = int(arg.trim_prefix("--ticks="))
	await super._run()


func _open(number: int, progress: LevelProgress, path: String) -> void:
	if OS.has_environment("CORAL_ROUTE_COMPACT"):
		root.size = Vector2i(640, 360)
		root.content_scale_size = root.size
	await super._open(number, progress, path)
	attack_requests = 0
	evade_requests = 0
	_last_impacts = 0
	_victories = 0
	_repelled = 0
	_blocks = 0
	_seen_serial = 0
	_gesture_rest = 0
	_manual_recess = false
	_block_origin = Vector2.INF
	_block_until = 0
	_retries = 0
	_death_count = 0
	_counting_campaign = false
	_already_dead = false
	_active_count = stage.enemies.filter(func(e): return e.active).size()
	hero.health_changed.connect(_health_trace)
	_check(_active_count == stage.enemies.size() and hero.health == 3 and hero.invulnerability == 0.0,
		"2-%d: censo completo %d + %d depredadores; tres corazones normales" % [number,_active_count,stage.hunters.size()])


func _health_trace(health: int) -> void:
	if not is_instance_valid(hero):
		return
	if _counting_campaign:
		if health<=0 and not _already_dead:
			_death_count+=1
		_already_dead=health<=0
	var center := hero.global_position-Vector2(0,49)
	var near := []
	for family in [stage.enemies,stage.hunters]:
		for actor in family:
			if is_instance_valid(actor) and _body_center(actor).distance_to(center)<240.0:
				near.append([actor.kind, _body_center(actor), actor.get("action") if actor is BiomeEnemy else actor.state])
	print("CONTACTO VIDA ",health," centro ",center," enemigos ",near,
		" impulso ",hero.swim_combat_phase," resultado ",hero.swim_combat_outcome)


func _full_reef_route(id: String, path: String) -> void:
	_counting_campaign=true
	var faroles: Array[int]=[]
	stage.checkpoint_reached.connect(func():
		if not faroles.has(stage.active_checkpoint_index):faroles.append(stage.active_checkpoint_index))
	var waters: Array[CoralWater]=stage.dive_waters.duplicate()
	waters.sort_custom(func(a:CoralWater,b:CoralWater):return a.position.x<b.position.x)
	var cave:float=stage.DEFINITION.secret_grove.x
	var covered:Dictionary={}
	var index:=0
	while index<waters.size():
		var water:=waters[index]
		var left:=water.position.x
		var ok:=true
		if hero.position.x<cave-280.0 and left>cave+1540.0:
			ok=await _dry_cross_grotto(cave)
			if ok: _check(ok,id+" cruza seco el secreto")
		if ok:
			ok=await _walk_to(left-32.0)
			if ok: _check(ok,"%s: llega sin recolocarse a x %.0f"%[id,left])
		if ok and water.sealed:
			var result:=await _swim_span(water,false)
			ok=result.x>water.width-_shore_traversal_margin(water)
			if ok:
				covered[index]=result.x
				_check(ok,"%s: supera corredor submarino %.0f"%[id,left])
		elif ok:
			ok=await _cross_open_pool(water)
			if ok: _check(ok,"%s: sale del canal abierto %.0f"%[id,left])
		if ok:
			index+=1
			continue
		if not hero.dead or _retries>=3 or stage.active_checkpoint_index<0:
			_check(false,"%s: no supera el canal %.0f"%[id,left])
			break
		# Reintento por el menú real: volver al último farol físico,
		# repetir los corredores posteriores, no recolocar ni saltarlos.
		for tick in 150:
			if paused: break
			await physics_frame
		if not _check(paused and hero.dead,id+" menú de pérdida en ruta viva"):break
		var resume_at:Vector2=stage.respawn_position
		game._resume_button.pressed.emit()
		await physics_frame
		if not _check(not hero.dead and hero.global_position.distance_to(resume_at)<4.0,id+" reintento real desde farol"):break
		_retries+=1
		index=0
		while index<waters.size() and waters[index].position.x+waters[index].width<hero.position.x:index+=1
		print(id," REINTENTO ",_retries," en ",hero.position," siguiente tramo ",index)
	if index==waters.size():
		_check(await _walk_to(GATE_DRIVER.approach_x(stage)) and await GATE_DRIVER.finish(self,stage,hero) and stage.completed and stage.collected_keys.size()==3
			and LevelProgress.new(path).is_completed(id),id+" desde aparición hasta victoria persistida")
		_check(faroles==[0,1] and not stage._secret_life_taken(),id+" los dos guardados secos, secreto opcional")
		var span:=0.0
		for distance in covered.values():span+=float(distance)
		_check(span/(stage.DEFINITION.goal.x-stage.DEFINITION.spawn.x)>0.55,id+" mayoría del trayecto nadado")
	print("COSTA V5 ",id," ataques solicitados=",attack_requests,
		" evasiones=",evade_requests," contactos=",_last_impacts," derrotas=",_victories," repelidos=",_repelled," bloqueos=",_blocks," derrotas de Diego=",_death_count," reintentos adicionales=",_retries," salud=",hero.health)
	_counting_campaign=false
	_check(stage.completed and hero.health>0,id+" completada con toda la fauna y daño activo")


func _body_center(actor: Node2D) -> Vector2:
	if actor is BiomeEnemy:
		return actor.global_position - Vector2(0,actor._height * 0.53)
	return actor.global_position


func _visible_foe(at: Vector2) -> bool:
	var camera := root.get_camera_2d()
	if camera == null:
		return true
	return root.get_visible_rect().has_point(hero.get_canvas_transform() * at)


func _clear_swim_path(center: Vector2, aim: Vector2, length: float) -> bool:
	var end := center + aim * length
	if not hero.swim_water.covers_x(end.x) or end.y < hero.swim_water.play_surface_y(end.x) + 60.0 \
			or end.y > hero.swim_water.floor_y_at(end.x) - 47.0:
		return false
	var query := PhysicsRayQueryParameters2D.create(center,end,1)
	if not stage.get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		return false
	if not stage.relief_at(center.x,260.0).is_empty():
		# En relieve no basta el rayo del centro: una brazada corta
		# contra una esquina puede parar la cápsula. Prever el ancho/alto
		# visible del cuerpo antes de intentar atacar con el mando.
		for offset: Vector2 in [Vector2(-16,-28),Vector2(16,-28),Vector2(-16,28),Vector2(16,28)]:
			var flank := PhysicsRayQueryParameters2D.create(center+offset,end+offset,1)
			if not stage.get_world_2d().direct_space_state.intersect_ray(flank).is_empty():
				return false
	return true


func _observed_threat(center: Vector2, wanted: Vector2) -> Dictionary:
	var best := INF
	var chosen := {}
	var relief_mode: bool = not stage.relief_at(center.x,260.0).is_empty()
	for family in [stage.enemies, stage.hunters]:
		for actor in family:
			if not is_instance_valid(actor):
				continue
			var dangerous := false
			var committed := false
			var rest := false
			var width := 44.0
			if actor is BiomeEnemy:
				if not actor.active or not actor.entrance_ready or actor.get("water") != hero.swim_water:
					continue
				dangerous = actor.action in [BiomeEnemy.Action.TELL,BiomeEnemy.Action.STRIKE]
				committed = actor.action == BiomeEnemy.Action.STRIKE
				rest = actor.action == BiomeEnemy.Action.RECOVER or actor.action == BiomeEnemy.Action.ROAM
				width = actor._half_width
			else:
				if actor.defeated or actor.broken or actor.water != hero.swim_water:
					continue
				dangerous = actor.state in ["warn","attack"]
				committed = actor.state == "attack"
				rest = actor.state == "recover"
			var point := _body_center(actor)
			var offset := point-center
			var distance := offset.length()
			if distance > (285.0 if dangerous and actor.kind in ["jelly","tintapop","erifaro"] else (245.0 if dangerous else (185.0 if actor.kind in ["jelly","tintapop","erifaro"] and rest else 135.0))) or not _visible_foe(point):
				continue
			var ray := PhysicsRayQueryParameters2D.create(center,point,1)
			if not stage.get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
				continue
			if offset.dot(wanted) < -35.0 and (not dangerous or (relief_mode and not actor.kind in ["jelly","tintapop","erifaro"] and distance>95.0)):
				continue
			var rank := distance - (38.0 if dangerous else 0.0)
			if rank < best:
				best = rank
				chosen = {"actor":actor,"offset":offset,"dangerous":dangerous,"committed":committed,"rest":rest,"width":width}
	return chosen


## Los corredores estrechos conservan las trayectorias físicas de
## roca y pueden exigir un descenso recto antes de girar. Se conserva
## la fauna viva: estos son mandos y no cambios a la escena.
func _steer_to(water: CoralWater,target: Vector2,key_index: int) -> bool:
	# En la abertura alta del 2-2 el recorrido original sube sobre las
	# repisas antes de descender. No intentar golpear al animal a través
	# del canto de roca; seguir el corredor visible.
	if stage.DEFINITION.level_number==2 and absf(target.x-20972.0)<1.0:
		_manual_recess=true
		var clear_pass:=await super._steer_to(water,target,key_index)
		_manual_recess=false
		return clear_pass
	if stage.DEFINITION.level_number == 3 and absf(target.x-35585.0)<1.0 and target.y>1500.0:
		# La garganta es el corredor entre los dos bloques de roca,
		# no una línea diagonal hacia la medusa de la repisa. Bajar
		# en la abertura antes de girar por debajo de Tintapop deja
		# el techo entre la raya y Diego. Mando real, fauna viva.
		_manual_recess=true
		var clear_pass:=true
		for waypoint in [Vector2(35320,930),Vector2(35525,1230),Vector2(35525,1615),Vector2(35585,1615)]:
			if not await super._steer_to(water,waypoint,-1):
				clear_pass=false
				break
		_manual_recess=false
		print("TINTA ZANJA: paso físico bajo el guardián ",clear_pass," vidas ",hero.health)
		return clear_pass
	_driver_goal=target
	var reached:=await super._steer_to(water,target,key_index)
	_driver_goal=Vector2.INF
	if not reached and not hero.dead:
		var collisions:=[]
		for i in hero.get_slide_collision_count():
			var hit:KinematicCollision2D=hero.get_slide_collision(i)
			var collider=hit.get_collider()
			collisions.append([collider.kind if collider is BiomeEnemy else str(collider),hit.get_normal()])
		print("ATASCO ",target," pos=",hero.global_position," v=",hero.velocity," colisiones=",collisions)
	return reached


func _cross_open_pool(water: CoralWater) -> bool:
	var crossed := await super._cross_open_pool(water)
	if not crossed:
		var names := []
		for i in hero.get_slide_collision_count():
			var hit: KinematicCollision2D = hero.get_slide_collision(i)
			names.append([str(hit.get_collider()),hit.get_normal()])
		print("CANAL NO PASO ",water.position.x," pie=",hero.global_position,
			" v=",hero.velocity," agua=",hero.swim_water==water," suelo=",hero.is_on_floor(),
			" mando=",hero.controls.swim_direction()," choque=",names," llave=",stage.collected_keys)
	return crossed


func _step(frames: int) -> void:
	for frame in frames:
		var changed := false
		var original := Vector2.ZERO
		if is_instance_valid(hero) and not hero.dead:
			if hero.is_on_floor() and not is_instance_valid(hero.swim_water):
				# En el canal de llave, si se aterriza sobre una balsa,
				# el gesto existente de abajo permite sumergirse por ella.
				var dive_from_raft := false
				for index in hero.get_slide_collision_count():
					var contact: KinematicCollision2D = hero.get_slide_collision(index)
					var carrier := contact.get_collider() as ForestMovingPlatform
					if carrier != null and carrier.is_ferry:
						var water := stage.water_at(hero.position.x) as CoralWater
						if is_instance_valid(water) and water.has_key and not stage.collected_keys.has(0):
							dive_from_raft = true
							break
				hero.controls.set_virtual_action(&"crouch",dive_from_raft)
				for enemy in stage.enemies:
					if not is_instance_valid(enemy) or not enemy.active:
						continue
					var diff: Vector2 = enemy.position - hero.position
					if (diff.x * signf(hero.controls.horizontal()) > 0.0 or enemy is BiomeEnemy and enemy.action in [BiomeEnemy.Action.TELL,BiomeEnemy.Action.STRIKE]) and absf(diff.x) < 170.0 and absf(diff.y) < 110.0:
						hero.controls.request_tap_jump()
						break
			elif is_instance_valid(hero.swim_water):
				hero.controls.set_virtual_action(&"crouch",false)
				original = hero.controls.swim_direction()
				_gesture_rest = maxi(0,_gesture_rest-1)
				_block_until = maxi(0,_block_until-1)
				if _block_origin.is_finite() and hero.global_position.distance_to(_block_origin)>190.0:
					_block_until=0
				var center := hero.global_position - Vector2(0,49)
				var near_goal := _driver_goal.is_finite() and hero.global_position.distance_to(_driver_goal)<100.0
				# No perseguir un foe que siempre se retira al acercarse a una
				# recepción libre: el jugador puede sencillamente ganar el paso.
				var pass_now := near_goal and _clear_swim_path(center,(Vector2(_driver_goal)-hero.global_position).normalized(),minf(72.0,hero.global_position.distance_to(_driver_goal)))
				if not _manual_recess and not pass_now and original.length() > 0.25 and not stage.sheltered(center) and (hero.swim_water.sealed or hero.global_position.y > hero.swim_water.play_surface_y(hero.global_position.x)+135.0):
					var threat := _observed_threat(center,original)
					if not threat.is_empty():
						var offset: Vector2 = threat.offset
						var dir := offset.normalized()
						var distance := offset.length()
						var ready: bool = _gesture_rest == 0 and _block_until == 0 and hero.swim_combat_cooldown <= 0.0
						if threat.rest and not threat.dangerous and distance <= (176.0 if threat.actor.kind in ["jelly","tintapop","erifaro"] else 135.0) and ready \
								and (threat.actor.kind != "shark" or distance < 82.0 and offset.dot(original)>35.0):
							if _clear_swim_path(center,dir,70.0):
								hero.controls.set_virtual_swim_direction(dir)
								hero.controls.request_tap_jump()
								changed = true
								attack_requests += 1
								_gesture_rest = roundi(Engine.physics_ticks_per_second*0.88)
						elif threat.dangerous:
							var kind: String = threat.actor.kind
							var pulse := kind in ["jelly","tintapop","erifaro"]
							var vertical := Vector2(0,-1.0 if offset.y >= 0.0 else 1.0)
							if absf(dir.y) > 0.75:
								vertical = Vector2(signf(original.x) if absf(original.x)>0.1 else 1.0,0)
							if pulse:
								vertical = -dir
							# El jugador conserva margen para elegir altura y salir.
							# En preparación guardamos distancia con el mando
							# normal. La ráfaga se reserva para el peligro ya
							# visible, no para el reloj privado de un ataque.
							var relief_mode: bool = not stage.relief_at(center.x,260.0).is_empty()
							var evade := (vertical*0.90+original*(0.65 if relief_mode else 0.24)).normalized()
							if not _clear_swim_path(center,evade,86.0):
								evade = (vertical*-0.82+original*0.45).normalized() if not pulse else (vertical.rotated(0.8)*0.82+original*0.22).normalized()
							if relief_mode and evade.dot(original)<0.18 and _clear_swim_path(center,original,86.0):
								evade=original.normalized()
							if _clear_swim_path(center,evade,86.0) and (threat.committed or distance < (220.0 if pulse else 160.0)):
								hero.controls.set_virtual_swim_direction(evade)
								changed = true
								if ready and (threat.committed and distance < 180.0 or pulse and distance < 140.0):
									hero.controls.request_tap_jump()
									evade_requests += 1
									_gesture_rest = roundi(Engine.physics_ticks_per_second*0.88)
						elif distance < 90.0 and not ready and offset.dot(original) > 0.0:
							var avoid := (Vector2(0,-1 if offset.y>=0 else 1)+original*0.4).normalized()
							if _clear_swim_path(center,avoid,65.0):
								hero.controls.set_virtual_swim_direction(avoid)
								changed = true
		await physics_frame
		if changed and is_instance_valid(hero):
			hero.controls.set_virtual_swim_direction(original)
		if is_instance_valid(hero) and hero.get("swim_combat_serial") != null:
			var serial := int(hero.get("swim_combat_serial"))
			var outcome := StringName(hero.get("swim_combat_outcome"))
			if serial != _seen_serial and outcome in [&"hit",&"defeated",&"repelled",&"blocked"]:
				_seen_serial = serial
				_last_impacts += 1
				_victories += int(outcome == &"defeated")
				_repelled += int(outcome == &"repelled")
				_blocks += int(outcome == &"blocked")
				if outcome == &"blocked":
					# Después de chocar o encontrar una defensa, cambiar de
					# táctica y atravesar con nado normal, no insistir
					# bloqueado contra la misma pared o caparazón.
					_block_origin=hero.global_position
					_block_until=roundi(Engine.physics_ticks_per_second*3.2)
		if not swim_paused and is_instance_valid(hero) and is_instance_valid(hero.swim_water) \
				and hero.velocity.length() > 100 and stage.hunters.any(func(h):return h.state=="attack"):
			swim_paused = true
			var at: Vector2 = hero.position
			var seconds: float = stage.seconds
			var clocks: Array = stage.hunters.map(func(h):return h.elapsed)
			game._toggle_pause()
			for tick in 8:
				await process_frame
			_check(paused and hero.position == at and stage.seconds == seconds and clocks == stage.hunters.map(func(h):return h.elapsed),
				"Pausa durante ataque de fauna viva")
			game._resume_button.pressed.emit()
