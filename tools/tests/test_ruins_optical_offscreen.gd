extends "res://tools/tests/test_ruins_optical_stress.gd"
## El reloj ornamental de las salas y galerías se retiene al salir
## de su recinto visual. Estado, rayos de juego y cuerpos continúan
## por tick. No forzar transformaciones de cámara ni relojes.
const ROOM := preload("res://game/features/levels/biomes/solar_optical_room.gd")
const BOUNDS := Rect2(-72.0,40.0,704.0,640.0)
var _compact := false

func _run() -> void:
	_compact = OS.get_environment("RUINAS_OPTICS_COMPACT") == "1"
	root.size = Vector2i(640,360) if _compact else Vector2i(1200,540)
	root.content_scale_size = root.size
	_profile = "user://ruinas-optics-offscreen-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
	for phase in [1,2,3]:
		await _open(phase)
		_keyboard=false
		_mirror=_compact
		main.settings.left_handed=_mirror
		main.settings.menu_reduced_motion=false
		main._apply_settings()
		main.touch.refresh()
		_touch_origin=Vector2(root.size.x*(.75 if _mirror else .25),root.size.y*.75)
		if phase==1:
			var room: Node2D = stage.get_meta(&"pyramid_mirrors")[0]
			await _room_run(room,&"_light_clock",-815.0,-420.0,"Galería 3-1")
		elif phase==2:
			var room: Node2D = stage.get_meta(&"ruins_sand_decision")
			await _room_run(room,&"_clock",-930.0,-500.0,"Óptica de arena 3-2")
			await _offscreen_sand_physics(room)
		else:
			var room: Node2D = stage.get_meta(&"ruins_weight_ascent")
			await _room_run(room,&"_clock",1325.0,850.0,"Óptica de pesos 3-3")
		await _close()
	for n in [1,2,3]:
		for suffix in ["", ".tmp", ".bak"]:
			DirAccess.remove_absolute(_profile+"-%d.collection"%n+suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("RUINAS · ORNAMENTO ÓPTICO FUERA DE CUADRO: %d comprobaciones, %d fallos"%[checks,failures])
	quit(0 if failures==0 else 1)


func _seen(room: Node2D) -> bool:
	return (room.get_global_transform_with_canvas()*BOUNDS).intersects(room.get_viewport_rect())


func _go(goal: float) -> void:
	var direction := signf(goal-hero.position.x)
	_gesture(direction*.91)
	await _until(func(): return (goal-hero.position.x)*direction<8.0,5.0)
	_stop()
	await step(12)


func _observe(room: Node2D,clock_key: StringName,duration: float) -> Dictionary:
	var counter := [0]
	var hook := func():counter[0]+=1
	room.draw.connect(hook)
	var before: float=room.get(clock_key)
	var prior := hash(room.get("beam_paths"))
	var time := stage.seconds
	await _wait(duration)
	room.draw.disconnect(hook)
	return {"clock":float(room.get(clock_key))-before,"draws":counter[0],"same_paths":prior==hash(room.get("beam_paths")),"seconds":stage.seconds-time}


func _room_run(room: Node2D,clock_key: StringName,off: float,on: float,title: String) -> void:
	if not check(is_instance_valid(room),title+": sala real disponible"):
		return
	await _place(room.to_global(Vector2(off,600)))
	await _wait(.23)
	var static_off := await _observe(room,clock_key,3.0)
	print("OPTIC OUT ",title," pie ",hero.position," local ",room.to_local(hero.position)," visible ",_seen(room)," ",static_off)
	check(not _seen(room) and hero.is_on_floor() and hero.health==3 and int(static_off.draws)==0 and absf(float(static_off.clock))<.001 and bool(static_off.same_paths),
		title+": fuera de cuadro pero dentro de distancia física conserva dibujo estático 3s")
	await _go(room.position.x+on)
	if not check(absf(hero.position.x-room.position.x-on)<38.0 and _seen(room) and hero.health==3 and hero.is_on_floor(),title+": entrar a campo visible por recorrido real"):
		return
	await _wait(.16)
	var active := await _observe(room,clock_key,.65)
	print("OPTIC IN ",title," ",active)
	check(float(active.clock)>.58 and int(active.draws)>=7 and _seen(room),title+": al aparecer vuelve a animar las motas en el mismo sitio")
	main.settings.menu_reduced_motion=true
	main._apply_settings()
	await _wait(.12)
	var reduced := await _observe(room,clock_key,.65)
	check(absf(float(reduced.clock))<.001 and int(reduced.draws)<=1 and _seen(room) and hero.health==3,
		title+": visible en reducido queda retenido sin ornamentación")
	main.settings.menu_reduced_motion=false
	main._apply_settings()
	# La galería tiene límite de procesamiento -830; frenar 15px
	# antes del punto de preparación mantiene todo el retorno dentro
	# de ese radio también con el paso de presentación a30.
	var return_target := off+15.0 if clock_key==&"_light_clock" else off
	await _go(room.position.x+return_target)
	await _wait(.25)
	var out_again := await _observe(room,clock_key,.8)
	print("OPTIC OUT AGAIN ",title," pie ",hero.position," visible ",_seen(room)," ",out_again)
	check(not _seen(room) and hero.is_on_floor() and hero.health==3 and int(out_again.draws)==0 and absf(float(out_again.clock))<.001
		and room.to_local(hero.position).x>=(-830.0 if clock_key==&"_light_clock" else -990.0) and room.to_local(hero.position).x<=1370.0,
		title+": salir en sentido inverso vuelve a retener sin cambiar apoyos")


func _offscreen_sand_physics(room: Node2D) -> void:
	await _go(room.position.x-250.0)
	if not check(room.sand_started and hero.health==3,"Arena inicia su ciclo a pie, antes de retirarse"):
		return
	await _go(room.position.x-930.0)
	await _wait(.15)
	var initial: float=room.sand_elapsed
	var clock: float=room._clock
	var before: Vector2=room._sand_trays[0].position
	var signature: int=room._draw_state
	if not check(not _seen(room) and hero.is_on_floor() and absf(room.to_local(hero.position).x)<990.0,
		"Arena vuelve fuera de cuadro sin salir de su alcance físico"):
		return
	check(await _until(func(): return room._sand_trays[0].position.distance_to(before)>4.0,7.0) and room.sand_elapsed>initial+.05 and room._clock==clock and room._draw_state!=signature and hero.health==3,
		"El derrame de arena modifica un apoyo real fuera de cuadro sin avanzar su reloj ornamental")
	check(await _pause_unchanged(func(): return [room.sand_elapsed,room._sand_trays[0].position,room._clock,room.beam_paths.duplicate(true)]),
		"Pausa fuera de cuadro conserva física y ornamento; no depende del viewport")

	var cycle_before: float=room.sand_elapsed
	await _go(room.position.x-500.0)
	await _wait(.25)
	check(_seen(room) and room.sand_started and room.sand_elapsed>cycle_before+.1 and room._clock>clock and hero.health==3,
		"Volver a ver la cámara activa retoma motas y mantiene el ciclo real ya comenzado")
