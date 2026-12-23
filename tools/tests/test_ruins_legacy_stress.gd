extends "res://tools/tests/test_ruins_optical_stress.gd"
## Segunda auditoría independiente: no da por resueltos los mecanismos
## históricos después de aprobar las tres salas principales. El actor solo
## se coloca al comienzo de cada caso en un apoyo existente; las maniobras,
## las elecciones, la recogida y la vuelta se hacen con entradas reales.
## Fauna aislada para medir pura geometría y mecanismo; no se añade inmunidad.
const OLD := preload("res://game/features/levels/biomes/solar_sand_room.gd")
const HELIO := preload("res://game/features/levels/biomes/sun_gate_station.gd")
const OPTICS_V2 := preload("res://game/features/levels/biomes/solar_optics.gd")
const CLEAN_LEGACY := preload("res://tools/tests/audio_cleanup.gd")
const MAX_STRESS_SECONDS := 20.0


func _run() -> void:
	root.size = Vector2i(1200,540)
	root.content_scale_size = root.size
	_profile = "user://ruinas-legacy-stress-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	var selected := OS.get_environment("RUINAS_LEGACY_CASE")
	if selected.is_empty() or selected == "ray":
		await _ray_contract()
	if selected.is_empty() or selected == "helio":
		for phase in [1,2]:
			await _open(phase)
			await _source_obstructed()
			await _retire_case()
	if selected.is_empty() or selected == "entrance":
		for phase in [2,3]:
			await _open(phase)
			await _entrance_door()
			await _retire_case()
	if selected.is_empty() or selected == "sand-low":
		await _open(2)
		for room in stage.get_meta(&"pyramid_sand_rooms", []):
			if not OS.has_environment("RUINAS_LEGACY_VARIANT") or room.variant==int(OS.get_environment("RUINAS_LEGACY_VARIANT")):
				await _sand_low(room)
		await _retire_case()
	if selected.is_empty() or selected == "sand-vault-wait":
		await _open(2)
		for room in stage.get_meta(&"pyramid_sand_rooms", []):
			if room.variant==0:
				await _vault_hesitation(room)
				break
		await _retire_case()
	if selected.is_empty() or selected == "sand-high":
		await _open(2)
		for room in stage.get_meta(&"pyramid_sand_rooms", []):
			await _sand_high(room)
		await _retire_case()
	if selected.is_empty() or selected == "weights":
		await _open(3)
		for room in stage.get_meta(&"pyramid_sand_rooms", []):
			await _legacy_weight(room)
		await _retire_case()
	if selected.is_empty() or selected == "recovery":
		await _open(3)
		await _legacy_recovery()
		await _retire_case()
	for n in [1,2,3]:
		for suffix in ["", ".tmp", ".bak"]:
			DirAccess.remove_absolute(_profile + "-%d.collection" % n + suffix)
	await CLEAN_LEGACY.flush(self)
	print("RUINAS · ESTRÉS LEGACY: %d comprobaciones, %d fallos" % [checks,failures])
	quit(int(failures > 0))


func _retire_case() -> void:
	_stop()
	main.process_mode = Node.PROCESS_MODE_DISABLED
	if paused:
		paused = false
	_stop_positional(main)
	await CLEAN_LEGACY.flush(self)
	current_scene = null
	main.queue_free()
	await process_frame
	await step(3)


func _stop_positional(node: Node) -> void:
	if node is AudioStreamPlayer2D or node is AudioStreamPlayer3D:
		node.stop()
	for child in node.get_children():
		_stop_positional(child)


func _ray_contract() -> void:
	# Receptor fuera del eje: un segmento que visualmente se encorvaba
	# hacia el centro tras la consulta podía parecer que atravesaba roca.
	var owner := Node2D.new()
	root.add_child(owner)
	var stone := StaticBody2D.new()
	stone.collision_layer = 1
	stone.collision_mask = 0
	stone.position = Vector2(95,9.5)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(10,4)
	var slab := CollisionShape2D.new()
	slab.shape = rect
	stone.add_child(slab)
	owner.add_child(stone)
	await step(2)
	var blockers: Array[PackedVector2Array] = []
	var target := Vector2(100,10)
	var ray := OPTICS_V2.trace(owner,Vector2.ZERO,Vector2.RIGHT,PackedVector2Array([target]),blockers,120.0,13.0)
	var query := PhysicsRayQueryParameters2D.create(ray.from,ray.to,1)
	query.hit_from_inside = true
	var drawn_hit := root.world_2d.direct_space_state.intersect_ray(query)
	# Si se ilumina la montura, el rayo dibujado debe ser la misma recta
	# sin piedra, y acabar en el disco. Es igualmente correcto rechazar
	# el receptor por obstrucción de su montura, nunca inventar un tramo.
	var exact: bool = absf(float(ray.to.y)) < 0.01
	var received: bool = int(ray.hit) == 0
	checks += 1
	var good: bool = exact and (not received or (drawn_hit.is_empty() and ray.to.distance_to(target) <= 13.01))
	failures += int(not good)
	print("%s traza consultada coincide con segmento dibujado (fuera de eje): %s, choque dibujado=%s" % ["OK" if good else "FALLO",str(ray),str(drawn_hit.get("position",Vector2.INF))])
	# Despejar la montura: no penalizar la tolerancia de 13px para un niño.
	stone.queue_free()
	await step(2)
	ray = OPTICS_V2.trace(owner,Vector2.ZERO,Vector2.RIGHT,PackedVector2Array([target]),blockers,120.0,13.0)
	good = int(ray.hit) == 0 and absf(float(ray.to.y)) < 0.01 and ray.to.distance_to(target) <= 13.01
	checks += 1
	failures += int(not good)
	print("%s sin roca conserva tolerancia física fuera del eje: %s" % ["OK" if good else "FALLO",str(ray)])
	owner.queue_free()
	await process_frame


func _source_obstructed() -> void:
	var plate: Node2D
	for actor in stage.throw_targets:
		if actor is HELIO:
			plate = actor
			break
	if not check(is_instance_valid(plate), "heliostato de aventura real (no demo)"):
		return
	var constants: Dictionary = plate.get_script().get_script_constant_map()
	if not check(constants.has("SOURCE") and "_incoming" in plate, "heliostato local declara entrada física independiente"):
		return
	var mid: Vector2 = constants.SOURCE.lerp(constants.CENTER, 0.10)
	var stone := StaticBody2D.new()
	stone.collision_layer = 1
	stone.collision_mask = 0
	stone.position = plate.position + mid
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(10,9)
	var barrier := CollisionShape2D.new()
	barrier.shape = rectangle
	stone.add_child(barrier)
	stage.add_child(stone)
	await _place(plate.position - Vector2(0,2))
	var attempted := await _land_on_pedal(plate)
	await _wait(1.0)
	var incoming: Dictionary = plate.get("_incoming")
	print("FUENTE OBSTRUIDA intento=", attempted," active=",plate.active," incoming=",incoming," hero=",hero.position)
	check(attempted and plate.active and not stage.activated_mechanisms.has(plate.definition.mechanism_id)
		and int(incoming.get("hit",-2)) == -1 and incoming.get("kind",&"") == &"stone",
		"heliostato: piedra entre fuente y espejo corta entrada, aterrizar no activa")
	stone.queue_free()
	await step(4)
	var retried := await _land_on_pedal(plate)
	var accepted := await _until(func(): return stage.activated_mechanisms.has(plate.definition.mechanism_id),3.0)
	check(retried and accepted and hero.health == 3 and not plate.active,
		"heliostato: quitar obstáculo y volver a aterrizar permite reintento sin daño")


func _land_on_pedal(plate: Node2D) -> bool:
	var start := stage.seconds
	var airborne := false
	var turning := false
	_jump(true)
	for f in 180:
		await step(1)
		airborne = airborne or not hero.is_on_floor()
		turning = turning or bool(plate.get("_turning"))
		if stage.seconds-start>=0.16:
			_jump(false)
		if airborne and hero.is_on_floor() and stage.seconds-start>0.22:
			await step(2)
			turning = turning or bool(plate.get("_turning"))
			break
	_jump(false)
	return airborne and turning


func _entrance_door() -> void:
	var sun := stage.get_node("SunRuinsStation") as SunRuinsStation
	if not check(is_instance_valid(sun) and not sun.is_open, "entrada legacy existe y empieza cerrada"):
		return
	for index in sun.discs.size():
		await _place(Vector2(sun.discs[index],600))
		_gesture(0,true)
		var success := await _until(func(): return sun.aligned > index,4.0)
		_gesture(0,false)
		if not check(success, "entrada: pedal %d responde al control físico" % index):
			return
		if index < sun.discs.size()-1:
			check(not sun.is_open and not sun._barrier.disabled,"entrada: un relevo solamente no abre toda la puerta")
	var sync := true
	var samples := 0
	for f in 100:
		await step(1)
		# Se recoge piedra continua desde abajo. La fórmula debe ser la
		# misma que el dibujo y no basta el indicador lógico de apertura.
		var remaining: float = (SunRuinsStation.FLOOR_Y-SunRuinsStation.DOOR_TOP) * (1.0-smoothstep(0.0,1.0,sun._opening))
		var actual: float = 0.0 if sun._barrier.disabled else (sun._barrier.shape as RectangleShape2D).size.y
		sync = sync and absf(actual-remaining) <= 1.05
		samples += int(remaining > 1.0 and remaining < 474.0)
		if sun._opening >= 1.0:
			break
	check(sync and samples >= 3, "entrada: la altura sólida coincide con la visible en %d muestras, nunca desaparece de golpe"%samples)
	var across := await _walk(sun.shutter_x+90.0)
	var back := await _walk(sun.discs[-1])
	check(across and back and hero.health == 3, "entrada: cruce y vuelta físicos tras el encaje sin aplastamiento")


func _sand_low(room: Node2D) -> void:
	var variant: int = room.variant
	var start:float = -570.0 if variant == 0 else -795.0
	await _place(room.position+Vector2(start,600))
	check(hero.is_on_floor() and not room._started,"arena %d: llega a banco inicial real antes de activar"%variant)
	var rebuilt_arch: bool = variant==2 and stage.has_meta(&"ruins_route_variation")
	if rebuilt_arch:
		# Ahora el segundo arco antiguo es un contrafuerte macizo real.
		# No recolocar a Diego detrás: saltar a su cara y continuar al suelo.
		if not check(await _jump_real(room.position+Vector2(-615,508)) and await _walk(room.position.x-100)
			and await _until(func():return hero.is_on_floor() and absf(hero.position.y-600)<7,2.5),
			"arena 2: llega de verdad por el contrafuerte nuevo y baja antes del desvío"):
			return
	if variant==2 and rebuilt_arch:
		_gesture(1.0,true)
		if not check(await _until(func():return room.to_local(hero.global_position).x>OLD.LEVER_X+43,5.0) and not room._started,
			"arena 2: pasar agachado en movimiento sobre el torno no descarga"):
			_stop()
			return
		_gesture(1.0,false)
	else:
		_gesture(1.0,variant==2 and not rebuilt_arch)
	var crossed := false
	var while_floor := true
	var max_roof_depth := 0.0
	var roof_intersections := 0
	var deliberate := true
	var start_seconds := stage.seconds
	for tick in 1200:
		await step(1)
		var at:Vector2 = room.to_local(hero.global_position)
		if variant==2 and not rebuilt_arch and at.x>-235 and at.x<440:
			_gesture(1.0,false)
		if variant==2 and at.x<490:
			deliberate = deliberate and not room._started
		if at.x>=440:
			_gesture(1.0,true)
		if at.x>=OLD.WALL_X-12 and at.x<=OLD.WALL_X+65:
			var shape := hero.body_collision.shape as CapsuleShape2D
			var capsule_top: float = room.to_local(hero.body_collision.global_position).y-shape.height*0.5
			max_roof_depth = maxf(max_roof_depth, OLD.LOW_TOP-capsule_top)
			var probe := PhysicsShapeQueryParameters2D.new()
			probe.shape = shape
			probe.transform = hero.body_collision.global_transform
			probe.collision_mask = 1
			probe.exclude = [hero.get_rid()]
			for hit in root.world_2d.direct_space_state.intersect_shape(probe, 20):
				if hit.collider==room._rock:
					var piece:=room._rock.shape_owner_get_owner(room._rock.shape_find_owner(hit.shape)) as CollisionShape2D
					if is_instance_valid(piece) and absf(piece.position.y-(OLD.CREST+OLD.LOW_TOP)*0.5)<2.0:
						roof_intersections += 1
			var clear_low: bool = capsule_top>=OLD.LOW_TOP-2.0 and at.y<=OLD.BASE+5.0 and hero.crouching and room._lower.disabled
			if not clear_low and while_floor:
				print("PASO BAJO DESVÍO at=",at," top=",capsule_top," floor=",hero.is_on_floor()," crouch=",hero.crouching," lower disabled=",room._lower.disabled," depth=",room.get("_low_depth")," state=",room.passage," fill=",room._fill)
			while_floor=while_floor and clear_low
		if at.x>=OLD.WALL_X+89 and absf(at.y-OLD.BASE)<8:
			crossed=true
			break
		if hero.dead or stage.seconds-start_seconds>MAX_STRESS_SECONDS:
			break
	_stop()
	print("MEDIDA VANO ",room.name," max_invasión_vertical=",max_roof_depth," intersecciones_reales_techo=",roof_intersections," final=",room.to_local(hero.global_position))
	if not check(crossed and while_floor and roof_intersections==0 and deliberate and hero.health==3,
		"arena %d: entrada temprana cruza el vano bajo con cápsula física dentro de su hueco y aterriza en firme, sin palanca involuntaria"%variant):
		return
	await step(7)
	check(room._lower.disabled and not hero.crouching,
		"arena %d: al salir conserva apertura y postura recuperada"%variant)
	if not await _return_stairs_key(room):
		return
	# La ruta elegida no pierde el regreso bajo por haber recogido la llave.
	if variant==2 and room.has_method("control_points"):
		# Este mando de retorno completa la ruta alta sin cerrar la baja.
		var points: Array = room.call("control_points")
		if points.size() > 1:
			await _walk(room.position.x+607)
			_gesture(0,true)
			await _wait(0.6)
			_gesture(0,false)
			check(await _until(func():return room._upper.disabled,8.0),"arena 2: mando del otro lado permite abrir arriba tras elegir abajo")
			check(room._lower.disabled,"arena 2: abrir arriba nunca borra la vuelta por abajo elegida")
	await _walk(room.position.x+OLD.WIDTH+42.0)
	await _until(func():return hero.is_on_floor() and absf(hero.position.y-600)<6.0,3.0)
	await _walk(room.position.x+607.0)
	_gesture(-1.0,true)
	var returned := await _until(func():return room.to_local(hero.global_position).x<OLD.WALL_X-70 and absf(hero.position.y-600)<7,6.0)
	_stop()
	check(returned and hero.health==3 and room._lower.disabled,"arena %d: vuelve por el mismo arco sin reiniciar ni perder corazón"%variant)


func _vault_hesitation(room:Node2D) -> void:
	# Entrada rápida pero una parada accidental bajo el dintel. Si el
	# jugador se queda pensando ahí hasta que llega toda la arena, el
	# resguardo no debe cerrarse ni elevar la cápsula contra el techo.
	await _place(room.position+Vector2(-570,600))
	_gesture(1)
	for f in 500:
		await step(1)
		var x:float=room.to_local(hero.global_position).x
		if x>=440:
			_gesture(1,true)
		if x>=529:
			break
	_gesture(0,true)
	await step(10)
	var at:Vector2=room.to_local(hero.global_position)
	if not check(absf(at.x-530)<28 and hero.crouching and room._lower.disabled and hero.health==3,
		"arena 0: puede quedarse voluntariamente bajo el dintel, no se recoloca en la prueba"):
		_stop()
		return
	# Soltar abajo dentro del arco no permite ponerse de pie ni cruzar
	# a través de su techo; puede esperar sin un gesto mantenido perfecto.
	_gesture(0,false)
	var safe := true
	var before := stage.seconds
	var max_depth := 0.0
	for f in 420:
		await step(1)
		var shape:=hero.body_collision.shape as CapsuleShape2D
		var top:float=room.to_local(hero.body_collision.global_position).y-shape.height*0.5
		max_depth=maxf(max_depth,OLD.LOW_TOP-top)
		var p:Vector2=room.to_local(hero.global_position)
		safe = safe and hero.crouching and room._lower.disabled and absf(p.x-530)<34 and hero.health==3 and top>=OLD.LOW_TOP-1.0
		if room._fill>=0.999 and stage.seconds-before>1.0:
			break
	check(safe and room._fill>=0.999 and room._low_depth<1.0,
		"arena 0: espera hasta llenar bajo el techo sin cerrar ni apretar, top máx invade %.3fpx"%max_depth)
	_gesture(1,true)
	var crossed := await _until(func():return room.to_local(hero.global_position).x>OLD.WALL_X+100 and absf(hero.position.y-600)<6,5.0)
	_stop()
	var open_after := await _until(func():return room._upper.disabled,4.0)
	check(crossed and open_after and room._low_latched and room._lower.disabled and hero.health==3,
		"arena 0: tras esperar tarde dentro, sale y la duna termina de subir sin perder el regreso")
	_gesture(-1,true)
	var returned := await _until(func():return room.to_local(hero.global_position).x<OLD.WALL_X-80,6.0)
	_stop()
	check(returned and not hero.dead and hero.health==3 and room._lower.disabled,
		"arena 0: rectifica personalmente por el mismo vano aun después del derrame")


func _return_stairs_key(room: Node2D) -> bool:
	var side := room.position
	if not check(await _walk(side.x+803.0),"alcanzar bancada derecha del desvío bajo"):
		return false
	for point in [Vector2(803,526),Vector2(710,452),Vector2(613,378)]:
		if not check(await _jump_real(side+point),"la repisa derecha física permite subir a la cota %d"%int(point.y)):
			return false
	await _wait(0.25)
	var found:bool = stage.level_keys.any(func(key):return absf(key.position.x-side.x-613)<2 and key.taken)
	return check(found,"la salida baja requiere todavía la misma llave elevada, alcanzada por apoyos reales")


func _sand_high(room: Node2D) -> void:
	var variant:int=room.variant
	await _place(room.position+Vector2(-165 if variant==0 else 102,600))
	if variant==2:
		await _wait(0.6)
		check(not room._started,"arena 2: aguardar de pie sobre palanca no inicia derrame")
		_gesture(0,true)
		var active := await _until(func():return room._started,2.0)
		_gesture(0,false)
		if not check(active,"arena 2: iniciar derrame manual requiere peso deliberado"):
			return
	else:
		check(room._started,"arena 0: progreso provoca aviso antes del derrame")
	check(await _pause_unchanged(func():return _sand_snapshot(room)),"arena %d: pausa real detiene tiempo, carga y losa"%variant)
	if not check(await _until(func():return room._upper.disabled and not room._lower.disabled,9.0),"arena %d: esperar/accionar construye alternativa alta, cancela baja no elegida"%variant):
		return
	if variant==2 and "pulse_warning" in room:
		var warned := await _until(func():return room.pulse_warning,7.0)
		var frozen := await _pause_unchanged(func():return _sand_snapshot(room))
		check(warned and frozen,"arena 2: aviso de pulso de duna realmente se congela")
		var start_positions: Array = _sand_positions(room)
		var shifted := await _until(func():return _sand_positions(room)!=start_positions,3.0)
		check(shifted and room.pulse_changing,"arena 2: después de aviso una terraza física cambia cota, no solo dibujo")
	# Intentar tarde el paso bajo no permite atravesar la nueva bancada.
	# El cuerpo puede recibir impulso de la duna, por eso medimos también
	# la cota real; solo vale cruce bajo si y≈600, que está cerrado.
	_gesture(1.0,true)
	var bad := false
	for tick in 420:
		await step(1)
		if room.to_local(hero.global_position).x>OLD.WALL_X+61 and absf(hero.position.y-600)<8:
			bad=true
			break
		if room.to_local(hero.global_position).x>=OLD.WALL_X-27:
			break
	_stop()
	check(not bad and hero.health==3,"arena %d: no se atraviesa el tapón bajo tras derrame tardío"%variant)
	# La cámara debe ofrecer salida real: si nos llevó una terraza a media
	# altura, retroceder o subir desde su apoyo sin perder vida.
	await _walk(room.position.x+160.0)
	await _until(func():return hero.is_on_floor(),2.0)
	var up := await _sand_climb(room)
	check(up and hero.health==3,"arena %d: espera tardía conduce por la vía alta física tras corregir"%variant)


func _sand_positions(room: Node2D) -> Array:
	var positions: Array = []
	if "_dune_parts" in room:
		for part: AnimatableBody2D in room.get("_dune_parts"):
			positions.append(part.position)
	else:
		positions.append(room._dune.position)
	return positions


func _sand_snapshot(room: Node2D) -> Array:
	var snap: Array = [room._t,room._fill,_sand_positions(room),room.passage]
	if "pulse_warning" in room:
		snap.append([room.pulse_warning,room.pulse_changing,room._pulse_elapsed,room._low_depth,room._gate_progress])
	return snap


func _sand_climb(room: Node2D) -> bool:
	for i in 3:
		var rect:Rect2=OLD.DUNE_LEDGES[i]
		var dune: AnimatableBody2D = room._dune_parts[i] if "_dune_parts" in room else room._dune
		var point:Vector2=room.position+Vector2(rect.get_center().x,rect.position.y+dune.position.y)
		if _highest_real_dune(room)>=i:
			continue
		if not await _jump_to_dune(room, dune, rect, i):
			return false
	if not await _walk(room.position.x+611):
		return false
	return stage.level_keys.any(func(key):return absf(key.position.x-room.position.x-613)<2 and key.taken)


func _jump_to_dune(room:Node2D, dune:AnimatableBody2D, rect:Rect2, requested:int) -> bool:
	# El apoyo realmente se mueve 38px, por eso se verifica su cota viva
	# y collider al aterrizar, no se obliga al jugador a acertar una Y vieja.
	var goal: float = room.position.x+rect.get_center().x
	for attempt in 3:
		if hero.dead or not hero.is_on_floor():
			return false
		var start := stage.seconds
		_jump(true)
		for f in 180:
			if f%5==0:
				_guide(goal)
			await step(1)
			if stage.seconds-start>0.20:
				_jump(false)
			if stage.seconds-start>0.30 and hero.is_on_floor():
				break
		_stop()
		await step(5)
		var actual_y: float = room.position.y+rect.position.y+dune.position.y
		var highest := _highest_real_dune(room)
		if highest>=requested:
			if highest>requested:
				print("DUNA SALTO llega directamente a apoyo físico más alto ",requested,"→",highest)
			return true
		print("DUNA INTENTO ",rect," objetivo=",goal," actual_y=",actual_y," pies=",hero.position," floor=",hero.is_on_floor()," collider=",hero.get_slide_collision(0).get_collider() if hero.get_slide_collision_count()>0 else null)
	return false


func _highest_real_dune(room:Node2D) -> int:
	# Una terraza se solapa parcialmente con la anterior. Al saltar
	# hacia la primera se puede caer directamente en la segunda: aceptar
	# solo el apoyo superior REAL, no repetir saltos hacia un punto más bajo.
	for index in range(2,-1,-1):
		var dune: AnimatableBody2D = room._dune_parts[index] if "_dune_parts" in room else room._dune
		if _on_dune(room,dune,OLD.DUNE_LEDGES[index]):
			return index
	return -1


func _on_dune(room:Node2D,dune:AnimatableBody2D,rect:Rect2) -> bool:
	var actual_y:float=room.position.y+rect.position.y+dune.position.y
	var feet_x:float=hero.position.x-room.position.x
	var margin:float=(hero.body_collision.shape as CapsuleShape2D).radius
	if not hero.is_on_floor() or absf(hero.position.y-actual_y)>=6.0 or feet_x+margin<rect.position.x or feet_x-margin>rect.end.x:
		return false
	for f in hero.get_slide_collision_count():
		var collision := hero.get_slide_collision(f)
		if collision.get_collider()==dune and collision.get_normal().dot(Vector2.UP)>0.6:
			return true
	return false


func _legacy_weight(room: Node2D) -> void:
	var variant:int=room.variant
	await _place(room.position+Vector2(OLD.LEVER_X-58,600))
	_gesture(1.0,true)
	var crossed_plate := await _until(func():return room.to_local(hero.global_position).x>OLD.LEVER_X+43,2.4)
	_stop()
	check(crossed_plate and room._left_charge<0.01,"pesos %d: pasar agachado en movimiento no carga el peso"%variant)
	if not check(await _walk(room.position.x+OLD.LEVER_X),"pesos %d: volver físicamente al pedal de peso"%variant):
		return
	_gesture(0,true)
	await _wait(0.45)
	var partial:float=room._left_charge
	check(partial>0 and partial<0.9 and room.passage==OLD.CLOSED,"pesos %d: peso incompleto no abre"%variant)
	check(await _pause_unchanged(func():return [room._left_charge,room._right_charge,room._left.position,room._right.position,room.passage]),
		"pesos %d: pausa real mantiene peso parcial y ambos apoyos exactos"%variant)
	_gesture(0,false)
	await _wait(2.2)
	if not check(room._left_charge<0.01 and absf(room._left.position.y-room._left_pos.y)<1.0 and room.passage==OLD.CLOSED,
		"pesos %d: soltar pronto devuelve la primera losa, no continúa por reloj"%variant):
		return
	# Recarga sostenida, comprobar estados enclavados sin tocar carga.
	_gesture(0,true)
	var first := await _until(func():return bool(room.get("_first_latched")),6.0)
	_gesture(0,false)
	if not check(first,"pesos %d: carga real sostenida enclava primer apoyo"%variant):
		return
	await _wait(0.3)
	check(absf(room._left.position.y-454)<1.2,"pesos %d: apoyo enclavado conserva su cota al soltar"%variant)
	if not check(await _jump_real(room.position+Vector2(130,548)) and await _jump_real(room.position+Vector2(OLD.LEFT_X+19,454)),
		"pesos %d: se alcanza primera losa por repisa física"%variant):
		return
	if variant==1:
		_gesture(0,true)
		await _wait(0.35)
		check(room._right_charge>0 and room._right_charge<0.9 and room.passage==OLD.CLOSED,"pesos 1: segundo peso parcial deja galería cerrada")
		_gesture(0,false)
		await _wait(2.0)
		check(room._right_charge<0.01 and absf(room._right.position.y-room._right_pos.y)<1.0
			and absf(room._left.position.y-454)<1.2 and hero.is_on_floor() and hero.health==3,
			"pesos 1: soltar el segundo devuelve su losa sin borrar primer apoyo ni dañar al actor")
		_gesture(0,true)
		var second:=await _until(func():return bool(room.get("_second_latched")),6.0)
		_gesture(0,false)
		if not check(second and await _until(func():return room._upper.disabled,2.0),"pesos 1: carga segunda enclava salida real"):
			return
	else:
		check(bool(room.get("_second_latched")) and room._upper.disabled,"pesos 0: ambas losas fijadas antes de ascender")
	var across := await _jump_real(room.position+Vector2(OLD.RIGHT_X,OLD.CREST)) and await _walk(room.position.x+613)
	check(across and stage.level_keys.any(func(key):return absf(key.position.x-room.position.x-613)<2 and key.taken),
		"pesos %d: salta a losa superior y recoge la llave elevada físicamente"%variant)
	check(await _walk(room.position.x+470) and hero.health==3,"pesos %d: regreso por la abertura alta sin aplastamiento"%variant)


func _legacy_recovery() -> void:
	# Caso focal declarado: el guardado se activa por contacto normal;
	# después se prepara una sola vez la entrada de la cámara posterior.
	# Desde allí todo el recorrido al barranco y menú es físico.
	var checkpoint:Vector2=stage.checkpoint_positions()[0]
	await _place(checkpoint-Vector2(76,0))
	if not check(await _walk(checkpoint.x) and stage.active_checkpoint_index==0 and hero.health==3,
		"recuperación: farol anterior físicamente activado, no cura ni simula checkpoint"):
		return
	var room:Node2D
	for item in stage.get_meta(&"pyramid_sand_rooms", []):
		if item.variant==1:
			room=item
			break
	if not check(is_instance_valid(room),"recuperación: cámara de pesos de dos mandos después del primer farol"):
		return
	await _legacy_weight(room)
	if not check(room._first_latched and room._second_latched and stage.collected_keys.has(1),
		"recuperación: ambos pesos fijados y segunda llave recogida físicamente"):
		return
	var gap_left:=29410.0
	if not check(await _walk(gap_left-58.0,12.0) and await _until(func():return hero.is_on_floor() and absf(hero.position.y-600)<7,2.0),
		"recuperación: baja del recinto y llega al borde de la cantera real"):
		return
	var ferry:ForestMovingPlatform
	for platform in stage.moving_platforms:
		if platform.definition.platform_id==&"ruinas_03_09_0":
			ferry=platform
			break
	if not check(is_instance_valid(ferry) and await _until(func():return ferry.global_position.x>gap_left+310,12.0),
		"recuperación: espera a que la losa deje el barranco libre"):
		return
	_gesture(1.0)
	await _until(func():return hero.dead,4.0)
	_stop()
	await step(90)
	if not check(hero.dead and paused and main._menu.visible and main._resume_button.text=="Volver al farol",
		"recuperación: caída física muestra menú de derrota real"):
		return
	var resume_at:Vector2=main._resume_button.get_global_rect().get_center()
	_touch(61,resume_at,true)
	_touch(61,resume_at,false)
	await step(12)
	check(not hero.dead and not paused and hero.position.distance_to(checkpoint+Vector2(55,0))<10,
		"recuperación: botón táctil devuelve a guardado activo")
	check(stage.collected_keys.has(1) and stage.level_keys[1].taken and not stage.exit_door.is_open,
		"recuperación: la llave física sobrevive, las otras siguen siendo necesarias")
	check(not room._first_latched and not room._second_latched and room.passage==OLD.CLOSED
		and not room._upper.disabled and room._left.position.distance_to(room._left_pos)<1 and room._right.position.distance_to(room._right_pos)<1,
		"recuperación: rearma los dos pesos posteriores al farol y sus colliders, preparado para otro intento")
