extends "res://tools/tests/test_ruins_optical_stress.gd"
## Retención de comandos de las cámaras históricas: leer el estado y la
## señal draw en las escenas reales, también cuando el jugador está cerca.
## Las únicas actuaciones son los gestos de los mandos y las opciones.
const ROOM := preload("res://game/features/levels/biomes/solar_sand_room.gd")

func _run() -> void:
	root.size = Vector2i(1200,540)
	root.content_scale_size = root.size
	_profile = "user://ruinas-retained-" + str(OS.get_process_id()) + "-" + str(Time.get_ticks_usec())
	await _open(2)
	await _sand_room()
	await _close()
	await _open(3)
	await _weight_room()
	await _close()
	for n in [2,3]:
		for suffix in ["", ".tmp", ".bak"]:
			DirAccess.remove_absolute(_profile + "-%d.collection" % n + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("RUINAS · ORNAMENTO RETENIDO: %d comprobaciones, %d fallos" % [checks,failures])
	quit(0 if failures==0 else 1)


func _room(variant: int) -> Node2D:
	for item in stage.get_meta(&"pyramid_sand_rooms",[]):
		if int(item.variant)==variant:
			return item
	return null


func _positions(room: Node2D) -> Array[Vector2]:
	var values: Array[Vector2] = []
	if int(room.phase)==2:
		for body in room._dune_parts:
			values.append(body.position)
	else:
		values.assign([room._left.position,room._right.position])
	return values


func _observe(room: Node2D, duration: float) -> Dictionary:
	var draws := [0]
	var listener := func(): draws[0] += 1
	room.draw.connect(listener)
	var last: int = room._redraw
	var invalidations := 0
	var clock: float = room._visual_clock
	var time: float = room._t
	var pos := _positions(room)
	var start := stage.seconds
	while stage.seconds-start < duration:
		await step(1)
		if last != int(room._redraw):
			invalidations+=1
			last = int(room._redraw)
	room.draw.disconnect(listener)
	return {"dirty":invalidations,"draws":draws[0],"clock":room._visual_clock-clock,
		"time":room._t-time,"moving":pos!=_positions(room),"elapsed":stage.seconds-start}


func _quiet(room: Node2D, duration: float, title: String) -> void:
	var state := await _observe(room,duration)
	print("RETAIN ",title," ",state)
	check(int(state.dirty)==0 and int(state.draws)<=1 and absf(float(state.clock))<.001
		and not bool(state.moving) and float(state.time)>duration-.05 and hero.health==3,title)


func _sand_room() -> void:
	var room := _room(2)
	if not check(is_instance_valid(room),"3-2: cámara de arena manual real"):
		return
	await _place(room.position+Vector2(ROOM.LEVER_X,600))
	await _wait(.12)
	await _quiet(room,3.0,"Arena: de pie antes del torno no invalida el dibujo durante 3s")
	_gesture(0,true)
	if not check(await _until(func(): return room._started,.9),"El torno real avisa al sostener abajo"):
		return
	_gesture(0,false)
	await _wait(.12)
	var warning := await _observe(room,.48)
	print("RETAIN aviso activo ",warning)
	check(room._fill==0.0 and float(warning.clock)>.40 and int(warning.dirty)>=4 and not bool(warning.moving),
		"El aviso inicial sí anima el grano aun antes de mover el apoyo")
	if not check(await _pause_unchanged(func(): return [room._t,room._visual_clock,room._redraw,room._fill,_positions(room)]),
		"Pausa del aviso conserva reloj decorativo, reloj físico y hash"):
		return
	main.settings.menu_reduced_motion = true
	main._apply_settings()
	await _wait(.04)
	var reduced_clock: float = room._visual_clock
	var initial := _positions(room)
	check(await _until(func(): return room._fill>0.45,3.1) and _positions(room)!=initial
		and room._visual_clock==reduced_clock,"En reducido las dunas suben realmente con reloj decorativo fijo")
	main.settings.menu_reduced_motion = false
	main._apply_settings()
	check(await _until(func(): return room._upper.disabled and room.passage==ROOM.OPEN_HIGH,6.0),"La galería alta abre por cotas reales")
	if not check(await _until(func(): return room.pulse_changing,3.4),"Comienza vaciado anunciado de una terraza"):
		return
	var flowing := await _observe(room,.50)
	print("RETAIN descarga activa ",flowing)
	check(float(flowing.clock)>.44 and int(flowing.dirty)>3 and bool(flowing.moving),"El desagüe real mantiene motas y altura en movimiento")
	if not check(await _until(func(): return not room.pulse_warning and not room.pulse_changing,2.4),"Termina el pulso en reposo verdadero"):
		return
	await _wait(.08)
	await _quiet(room,1.30,"Arena: terrazas inmóviles tras pulso retienen comandos sin invalidación")
	if not check(await _until(func(): return room.pulse_warning,4.0),"El reloj físico continúa y aparece aviso de la siguiente terraza"):
		return
	await _wait(.06)
	await _quiet(room,.58,"El aviso grabado estático del siguiente pulso permanece sin redibujar motas inexistentes")
	check(await _until(func(): return room.pulse_changing,2.0),"El aviso estático conduce a un nuevo desplazamiento real")


func _weight_room() -> void:
	var room := _room(0)
	if not check(is_instance_valid(room),"3-3: dos pesos vinculados a un pedal real"):
		return
	await _place(room.position+Vector2(ROOM.LEVER_X,600))
	await _wait(.12)
	await _quiet(room,3.0,"Pesos: esperar sobre pedal no invalida comandos en reposo")
	_gesture(0,true)
	if not check(await _until(func(): return room.weight_hold_index>=0,.9),"La carga deliberada requiere contacto y plazo real"):
		return
	var charging := await _observe(room,.52)
	print("RETAIN carga activa ",charging)
	check(float(charging.clock)>.45 and int(charging.dirty)>3 and bool(charging.moving),"Mientras se vierte arena, cuerda, cuerpos y motas cambian")
	_gesture(0,false)
	await _wait(.08)
	var return_motion := await _observe(room,.26)
	print("RETAIN descarga sin motas ",return_motion)
	check(absf(float(return_motion.clock))<.001 and int(return_motion.dirty)>2 and bool(return_motion.moving),
		"Al soltar el reloj ornamental se detiene, pero las colisiones y la cuerda siguen bajando")
	check(await _until(func(): return room._left_charge<.001 and room._right_charge<.001,2.5),"La carga se recupera sin fijar ambas piezas")
	await _wait(.10)
	await _quiet(room,1.3,"Pesos: tras liberar vuelve a retener el mismo dibujo")
	_gesture(0,true)
	check(await _until(func(): return room._second_latched and room._upper.disabled,5.0),"La presión completa enclava ambas cotas y abre puerta")
	_gesture(0,false)
	await _wait(.15)
	await _quiet(room,3.0,"Pesos: tras fijación definitiva tampoco invalida dibujo inmóvil")
