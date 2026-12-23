extends "res://tools/tests/test_crystal_revision_adversarial.gd"
## Contrapruebas de una placa alta sin contacto, un receptor atravesado en
## el aire, retorno antes del aviso de separación, pausa durante ascenso y
## retención del dibujo en reposo. El viaje y el resto de aserciones se
## heredan de la prueba independiente. El modo reducido cambia únicamente
## la opción original del juego, nunca la simulación del mecanismo.
var reduced_enabled:=OS.get_environment("CRISTAL_QA_REDUCIDO")=="1"

func _draw_window(node: CanvasItem, seconds: float) -> Dictionary:
	var draws: Array[int]=[0]
	var callback:=func(): draws[0]+=1
	node.draw.connect(callback)
	var started:=stage.seconds
	while stage.seconds-started<seconds:
		await physics_frame
		await process_frame
	node.draw.disconnect(callback)
	return {"rendered":draws[0],"elapsed":stage.seconds-started}

func _geode(phase: int) -> void:
	if reduced_enabled:
		game.settings.menu_reduced_motion=true
		game._apply_settings()
		game.touch.refresh()
		await _tick(4)
		_check(game.settings.menu_reduced_motion,"opción de movimiento reducido real")
	var room:=stage.get_node("CrystalResonance") as CrystalCaves
	label="5-%d geoda contraprueba"%phase
	if phase>1:
		for note in range(3):
			var pad:Vector2=room.pad_point(note)
			if pad.y>=0.0:
				continue
			# Quedarse exactamente en X del símbolo, por debajo de su
			# plataforma. Ni la proximidad ni el dibujo cuentan como nota.
			var before:=room.progress
			await _setup(room.to_global(Vector2(pad.x,0)),60)
			_check(hero.is_on_floor() and absf(hero.position.y-room.global_position.y)<4 and room.progress==before and room._touch!=note and room.pulse_count==0,
				"pasar por debajo de placa %d no resuelve el eco"%note)
			_check(not room.open and not room.key.taken,"bajo la placa no se cede la llave")
	await super._geode(phase)
	if room.open:
		await _tick(90)
		var initial:=room.get_child_count(true)
		var idle:=await _draw_window(room,3.0)
		print("CRISTAL RETENCION geoda 5-",phase," ",idle)
		_check(room.pulse_count==0 and room.wave_age<0 and room.get_child_count(true)==initial and int(idle.rendered)<=1,
			"geoda abierta y quieta, tres segundos sin reconstruir comandos")

func _jump_deck(collider: CollisionShape2D) -> bool:
	# Las geodas de sincronía no son RootBridge. Sólo examinar el
	# receptor del segundo eco de TERRACES/FORK que aún está en fase 1.
	var possible:=collider.get_parent().get_parent()
	if possible is ECHO:
		var echo:=possible as ECHO
		if echo.crossing!=ECHO.Crossing.WAVE and echo.pulse_count==1 and collider==echo.decks[echo.reception_index()] and hero.is_on_floor():
			# El salto normal pasa dentro de las abscisas de recepción
			# antes de tocar su canto. Observar el estado en ese instante.
			hero.controls.clear_virtual()
			await _tick(2)
			hero.controls.request_tap_jump()
			var seen:=false
			var legitimate:=true
			var acquired:=false
			for tick in 154:
				if hero.dead:
					break
				var bounds:=_top(collider)
				_steer(bounds.get_center().x)
				await _tick()
				if not hero.is_on_floor() and hero.position.x>bounds.position.x+8 and hero.position.x<bounds.end.x-8:
					seen=true
					legitimate=legitimate and echo.pulse_count==1 and not echo.pinned
				if _rides(collider):
					acquired=true
					break
				if hero.is_on_floor() and tick>20:
					break
			hero.controls.clear_virtual()
			await _tick(3)
			_check(seen and legitimate,"receptor en X durante vuelo: no fija nada sin pie en collider")
			if acquired and _rides(collider):
				_check(echo.pulse_count==2 and echo.pinned,"sólo el nuevo contacto de suelo sincroniza la segunda onda")
				return true
	return await super._jump_deck(collider)

func _fork(phase: int) -> void:
	if phase==1:
		# Una parada de emergencia en mitad de la sincronía: entrar en
		# la segunda geoda, retroceder antes del aviso, volver, observar
		# pausa de un cuerpo que se mueve. Después se reensaya el desvío
		# completo con la prueba madre desde apoyo firme.
		label="5-1 geodas aborto de transporte"
		var fork:Node2D=stage.get_node("CrystalEchoFork")
		var before:=fork.get_child_count(true)
		await _setup(fork.to_global(Vector2(81,600)),15)
		var first:=_body_shape(fork.first)
		var second:=_body_shape(fork.second)
		if _check(await _jump_floor(fork.to_global(fork.pad_points[0])) and await _wait_fork(fork,func():return fork.pulse_count==1,120),"primera recepción real del abortaje"):
			await _tick(60)
			if _check(await _jump_deck(first) and await _wait_fork(fork,func():return fork.alignment>=0.999 and _rides(first),250),"se encajan dos apoyos sin cambiar física"):
				if _check(await _walk(fork.second.global_position.x+34) and _rides(second) and fork.warning_active,"aviso comienza cuando los pies sobrepasan el centro de recepción"):
					var before_warning:float=fork.warning_seconds
					# Retraer el paso antes del compromiso: caminar apenas
					# al otro lado de la marca grabada, sin salir del apoyo.
					var back:=await _walk(fork.second.global_position.x-27)
					_check(back and _rides(second) and not fork.warning_active and is_equal_approx(fork.alignment,1.0),"retroceder cancela aviso y no separa las geodas")
					var stayed:=true
					for tick in 90:
						stayed=stayed and _rides(second) and is_equal_approx(fork.alignment,1.0)
						await _tick()
					_check(stayed and hero.health>=1,"puede detenerse más de un aviso completo sobre la geoda sin ser movido")
					if _check(await _walk(fork.second.global_position.x+34) and _rides(second) and fork.warning_active and fork.warning_seconds+0.12>=before_warning,"volver a la marca ofrece un plazo nuevo"):
						var start:Vector2=fork.second.global_position
						if _check(await _wait_fork(fork,func():return fork.second.global_position.distance_to(start)>6 and _rides(second),160),"comienza ascenso con pasajero real"):
							var both: Array=[fork.first.global_position,fork.second.global_position,fork.alignment,fork.pulse_count,hero.global_position]
							paused=true
							await _tick(60)
							_check(both==[fork.first.global_position,fork.second.global_position,fork.alignment,fork.pulse_count,hero.global_position],"pausa en plena entrega inmoviliza mecanismos y pasajero")
							paused=false
							await _tick(10)
							_check(fork.second.global_position!=both[1] and _rides(second),"reanudar continúa físicamente con el pasajero")
		stage.respawn_player()
		await _tick(25)
		_check(fork.pulse_count==0 and not fork.warning_active and fork.get_child_count(true)==before,"reaparición real limpia el transporte parcial y sus ondas")
	await super._fork(phase)
	# Al volver fuera de cámara se retiran ambos pulsos y la ornamentación
	# no debería reconstruirse durante los tres segundos de reposo.
	var released:Node2D=stage.get_node("CrystalEchoFork")
	await _setup(stage.DEFINITION.spawn,20)
	var idle:=await _draw_window(released,3.0)
	print("CRISTAL RETENCION fork 5-",phase," ",idle)
	_check(released.pulse_count==0 and int(idle.rendered)<=1,"desvío fuera de cámara sin pulso ni redibujado en tres segundos")

func _bridge(echo:ECHO,number:int)->void:
	await super._bridge(echo,number)
	if echo.wave_age<0:
		var idle:=await _draw_window(echo,3.0)
		print("CRISTAL RETENCION bridge ",echo.definition.mechanism_id," ",idle)
		_check(echo.pulse_count==0 and int(idle.rendered)<=1,"puente en reposo sin invalidación de ornamento en tres segundos")
