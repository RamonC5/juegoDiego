extends "res://tools/tests/test_swamp_reactive_pursuit.gd"
## Nenúflig de la plaza publicada: inicia con los pies sobre el suelo,
## no escribe estados, posición ni velocidad de ningún enemigo.
func _flight() -> void:
	var spec: Array=SWAMP_CASES[1]
	var label:="Nenúflig 6-2"
	if not await _start(spec,true):
		await _end()
		return
	if not await _place(spec[3],label):
		await _end()
		return
	var acquired:=false
	var initial:=Vector2.ZERO
	for i in ceili(rate*4.0):
		await _ticks(1)
		if _seen():
			acquired=true
			initial=enemy.global_position
			break
	if not _check(acquired,label+" · adquisición por visión real"):
		await _end()
		return
	var top:=initial.y
	var displacement:=0.0
	var live_samples:=0
	var jump_top:=hero.global_position.y
	var floor_y:=jump_top
	var apex_reachable:=false
	var second:=false
	var stomped:=false
	var min_gap_above:=INF
	var above_samples:=0
	# Esperar la ventana natural de suelta sin inmovilizar al actor. El
	# perseguidor corre 350 px/s frente a los 330 de Diego: perseguirlo
	# desde el principio de un salto no es interceptación táctica.
	var window:=false
	for i in ceili(rate*2.0):
		await _ticks(1)
		if _seen() or float(enemy.get("reactive_memory"))>0.0:
			live_samples+=1
			top=minf(top,enemy.global_position.y)
			displacement=maxf(displacement,absf(enemy.global_position.x-initial.x))
		if enemy.action==BiomeEnemy.Action.TELL:
			window=true
			break
	if not _check(window,label+" · ventana de preparación natural para interceptar"):
		await _end()
		return
	var start_jump:=Engine.get_physics_frames()
	_jump()
	for i in ceili(rate*2.0):
		var gap:=enemy.global_position.x-hero.global_position.x
		_axis(signf(gap)*minf(1.0,absf(gap)/36.0) if absf(gap)>7.0 else 0.0)
		await _ticks(1)
		if not second and not hero.is_on_floor() and hero.velocity.y > -100.0 and i>ceili(rate*.20):
			_jump()
			second=true
		jump_top=minf(jump_top,hero.global_position.y)
		if _seen() or float(enemy.get("reactive_memory"))>0.0:
			live_samples+=1
			top=minf(top,enemy.global_position.y)
			displacement=maxf(displacement,absf(enemy.global_position.x-initial.x))
			if hero.global_position.y<=enemy.global_position.y-enemy._stomp_height+enemy._stomp.top_tolerance:
				above_samples+=1
				min_gap_above=minf(min_gap_above,absf(hero.global_position.x-enemy.global_position.x))
				apex_reachable=apex_reachable or min_gap_above<=enemy._stomp.half_width+10.0
		if not enemy.active:
			stomped=true
			break
		if hero.dead:break
	_release()
	_check((second and floor_y-jump_top>140.0) or stomped,label+" · salto doble físico o pisotón consumado antes")
	_check(live_samples>=ceili(rate*.20) and top>=initial.y-2.0,label+" · no gana altura con visión/memoria")
	_check(displacement>8.0,label+" · conserva avance lateral")
	_check(apex_reachable and stomped and hero.health==3,label+" · sensor superior alcanzado y pisotón consumado sin perder vidas")
	print("PANTANO_VUELO inicio=",initial," y_mín=",top," salto=",floor_y-jump_top," desplazamiento=",displacement," muestras=",live_samples," alcanzó=",apex_reachable," derrotado=",stomped," vida=",hero.health," mín_dx_arriba=",min_gap_above," muestras_arriba=",above_samples," ticks=",Engine.get_physics_frames()-start_jump)
	await _end()

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	root.size=Vector2i(640,360) if args.has("--compacto") else Vector2i(1280,720)
	root.content_scale_size=root.size
	tactile=args.has("--tactil") or args.has("--espejo")
	mirror=args.has("--espejo")
	for arg in args:
		if arg.begins_with("--fps="):rate=float(arg.trim_prefix("--fps="))
	Engine.physics_ticks_per_second=int(rate)
	scratch="user://swamp-air-combat-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	await _flight()
	await CLEANUP.flush(self)
	print("PANTANO TECHO: %d comprobaciones, %d fallos · %.0f"%[checks,failures,rate])
	quit(int(failures>0))
