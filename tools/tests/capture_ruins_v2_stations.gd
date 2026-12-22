extends "res://tools/tests/test_ruins_touch_journeys.gd"
## Inspección real de estaciones de arena y maquinaria profunda. Los
## contactos clásicos activan los mecanismos, se conservan fauna,
## máscaras, daño, guardado aislado y relojes físicos. Se reubica
## únicamente al comienzo de cada estación, nunca sobre la bandeja.
var _out: String
var _dim:=Vector2i(1280,720)
var _reduced_capture:=false
var _images:=0
var _focus:=""


func _run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var args:=OS.get_cmdline_user_args()
	_out="user://ruinas-v2-estaciones" if args.is_empty() else args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	_focus=OS.get_environment("RUINAS_ART_STATIONS_FOCUS")
	var phase_filter:=int(OS.get_environment("RUINAS_ART_STATIONS_PHASE"))
	var compact_filter:=OS.get_environment("RUINAS_ART_STATIONS_COMPACT")
	live=true
	for dim in [Vector2i(1280,720),Vector2i(640,360)]:
		if compact_filter=="1" and dim.x!=640 or compact_filter=="0" and dim.x==640:
			continue
		_dim=dim
		_reduced_capture=dim.x==640
		root.size=dim
		root.content_scale_size=dim
		for phase in [2,3]:
			if phase_filter in [2,3] and phase!=phase_filter:
				continue
			var scratch:="user://ruins-stations-%d-%d-%d"%[OS.get_process_id(),dim.x,phase]
			main=(load("res://game/boot/campaign/world_03/level_%02d.tscn"%phase) as PackedScene).instantiate()
			main.collection_progress=CollectionProgress.new(scratch+".collection")
			root.add_child(main)
			current_scene=main
			main.progress=LevelProgress.new(scratch)
			stage=main.stage
			hero=main.player
			await _configure_controls()
			_observe=true
			_masks_intact=true
			_max_immunity=0.0
			await step(420)
			if phase==2:
				if _focus!="legacy":
					await _sand_station()
				if _focus not in ["chamber","principal"]:
					await _legacy_sand_station()
			else:
				if _focus!="legacy":
					await _weight_station()
				if _focus not in ["chamber","principal"]:
					await _legacy_weight_station()
			_input_clear()
			check(_masks_intact and _only_touch and _max_immunity<=hero.tuning.invulnerability_seconds+0.01,
				"Mandos táctiles y máscaras reales durante la inspección")
			_observe=false
			await _close_scene()
			for suffix in ["",".bak",".tmp",".collection",".collection.bak",".collection.tmp"]:
				if FileAccess.file_exists(scratch+suffix):
					DirAccess.remove_absolute(scratch+suffix)
	print("ESTACIONES RUINAS GL: ",_images," capturas, ",checks," comprobaciones, ",failures," fallos.")
	quit(0 if failures==0 else 1)


func _configure_controls()->void:
	await super._configure_controls()
	main.settings.left_handed=_reduced_capture
	main.settings.menu_reduced_motion=_reduced_capture
	main._apply_settings()
	main.touch.refresh()
	await process_frame
	_move_at=Vector2(float(_dim.x)*(0.75 if _reduced_capture else 0.25),float(_dim.y)*0.58)
	var jump_rect:Rect2=main.touch.control_rect(&"jump")
	var action_rect:Rect2=main.touch.control_rect(&"action")
	_jump_at=jump_rect.get_center()
	# El log heredado muestra sólo RUINAS_TOUCH_MIRROR; esta sonda
	# configura directamente los ajustes reales de la escena.
	var halves_ok:=_move_at.x>_dim.x*0.5 and _jump_at.x<_dim.x*0.5 if _reduced_capture else _move_at.x<_dim.x*0.5 and _jump_at.x>_dim.x*0.5
	var action_side_ok:=action_rect.get_center().x<_dim.x*0.5 if _reduced_capture else action_rect.get_center().x>_dim.x*0.5
	check(main.settings.left_handed==_reduced_capture and main.settings.menu_reduced_motion==_reduced_capture and halves_ok
		and action_side_ok and action_rect.has_area() and jump_rect.has_area()
		and not action_rect.intersects(jump_rect),"Movimiento, acción y salto separados y reducción configurada según ventana")
	print("AJUSTES ESTACIÓN ",_dim," espejo_real=",main.settings.left_handed," reducido=",main.settings.menu_reduced_motion,
		" movimiento=",_move_at," salto=",_jump_at," acción=",action_rect.get_center())


func _minimum_touch_events()->int:
	# La sala histórica de arena sólo exige tocar, arrastrar y soltar.
	return 2 if _focus=="legacy" else 5


func _pause_optics(_room:Node2D)->bool:
	return true


func _until_art(predicate:Callable,frames:int)->bool:
	for i in frames:
		if predicate.call():
			return true
		if hero.dead:
			break
		await step(1)
	return bool(predicate.call())


func _snap(name:String,valid:bool)->void:
	if not check(valid and not hero.dead and hero.health==hero.maximum_health
		and hero.collision_mask==5 and hero.foot_sensor.collision_mask==64 and is_zero_approx(hero.invulnerability),name+" / escena viva"):
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var filename:="%dx%d-%s-%s.png"%[_dim.x,_dim.y,"reducido" if _reduced_capture else "normal",name]
	if root.get_texture().get_image().save_png(_out.path_join(filename))!=OK:
		failures+=1
	else:
		_images+=1
		print("CAPTURA ",filename," pies=",hero.position," salud=",hero.health,
			" draws_trama=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			" textureMiB=",Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0)


func _arrive_x(x:float)->bool:
	var precise:=await _travel_to(x,360)
	# No exigir una coordenada artificial de ±6 px que el pulgar
	# en 1280 puede rebasar sin perder el verdadero apoyo/pedal.
	return (precise or absf(hero.position.x-x)<=19.0) and hero.is_on_floor()


func _sand_station()->void:
	var room:Node2D=stage.get_meta(&"ruins_sand_decision")
	hero.respawn(room.position+Vector2(-105,585))
	await step(20)
	var niche:Vector2=room.position+room.control_points()[0]
	if not check(await _arrive_x(niche.x) and await jump_to(niche.x,niche.y),"Nicho real de observación"):
		return
	var clock:float=room._clock
	var sand_time:float=room.sand_elapsed
	var warn := await _until_art(func():return room.is_blocked(0) and not room.is_blocked(1) and not room.falling and room.warning_remaining>0.72,850)
	await _snap("3-2-nicho-aviso",warn and hero.is_on_floor() and absf(hero.position.y-niche.y)<5.0)
	_set_down(true)
	await step(21)
	_set_down(false)
	await _until_art(func():return room.selected_route==0 and room.beam_paths.any(func(segment:Dictionary):return segment.kind==&"sand" and not segment.preview),65)
	await _snap("3-2-reflejo-enterrado",room.selected_route==0 and not room.receiver_lit and room.beam_paths.any(func(segment:Dictionary):return segment.kind==&"sand" and not segment.preview))
	if _focus=="chamber":
		return
	var poured:=await _until_art(func():return room.falling and room.sand_cover[1]>0.20 and room.sand_cover[1]<0.82,780)
	await _snap("3-2-arena-en-caida",poured)
	var opened:=await _until_art(func():return room.passage==1 and room._upper.disabled,900)
	if not check(opened,"El reflector elegido queda libre y abre realmente la galería"):
		return
	await _snap("3-2-arco-abierto",room.receiver_lit and room._upper.disabled)
	var tray:Variant=room._sand_trays[0]
	if not check(await _jump_to_moving(tray,-45.0),"Salto de nicho a primera bandeja física"):
		return
	var low:=await _until_art(func():return absf(tray.position.y-535.0)<1.9 and _on_moving(tray),830)
	await _snap("3-2-bandeja-baja-con-Diego",low and _on_moving(tray))
	print("Bandeja baja y=",tray.position.y," apoyo=",hero.position.y-room.position.y)
	var high:=await _until_art(func():return absf(tray.position.y-503.0)<1.9 and _on_moving(tray),830)
	await _snap("3-2-bandeja-alta-con-Diego",high and _on_moving(tray))
	print("Bandeja alta y=",tray.position.y," apoyo=",hero.position.y-room.position.y)
	if await _jump_to_moving(room._sand_trays[1],-20.0):
		await _snap("3-2-segunda-bandeja-fisica",_on_moving(room._sand_trays[1]))
	else:
		check(false,"Salto real a segunda bandeja")
	check(room.sand_elapsed>sand_time and (not _reduced_capture or is_equal_approx(room._clock,clock)),
		"El movimiento reducido congela polvo, no el ciclo físico de arena")


func _legacy_sand_station()->void:
	var rooms:Array=stage.get_meta(&"pyramid_sand_rooms",[])
	var room:Node2D=rooms[-1]
	if int(room.variant)!=2:
		check(false,"Falta estación histórica de descarga")
		return
	var lever:Vector2=room.position+room.control_points()[0]
	hero.respawn(lever-Vector2(0,20))
	await step(27)
	_set_down(true)
	var started:=await _until_art(func():return room._started,90)
	_set_down(false)
	if not check(started,"Palanca real activa descarga"):
		return
	var active:=await _until_art(func():return room._fill>0.15 and room._fill<0.7,140)
	await _snap("3-2-tolvas-y-dunas-en-llenado",active)
	if not check(await _until_art(func():return room._upper.disabled,650),"Dunas terminan de abrir galería alta"):
		return
	var warned:=await _until_art(func():return room.pulse_warning and room.pulse_bank>=0,430)
	await _snap("3-2-rejilla-aviso-de-duna",warned)
	var bank:int=room.pulse_bank
	var before:float=room._dune_parts[bank].position.y
	var changed:=await _until_art(func():return room.pulse_changing and absf(room._dune_parts[bank].position.y-before)>8.0,170)
	await _snap("3-2-duna-desciende-de-verdad",changed)
	print("Descenso físico duna ",bank," y=",before,"→",room._dune_parts[bank].position.y)


func _weight_station()->void:
	var room:Node2D=stage.get_meta(&"ruins_weight_ascent")
	hero.respawn(room.position+Vector2(-105,585))
	await step(20)
	var controls:Array=room.control_points()
	for i in [0,1]:
		var station:Vector2=room.position+controls[i]
		if not check(await _arrive_x(station.x),"Alcanzar reflector "+str(i)):
			return
		for turns in 4:
			if room.orientation(i)==room.required_orientation(i):
				break
			if not await _crouch_turn(room):
				return
	var target:Vector2=room.position+controls[2]
	if not check(await _arrive_x(target.x),"Alcanzar contrapeso"):
		return
	var clock:float=room._clock
	_set_down(true)
	var partial:=await _until_art(func():return room.lift_fraction>0.4 and room.lift_fraction<0.75,120)
	await _snap("3-3-contrapeso-baja-lente-sube",partial and room.weight_held and not room.locked)
	if _focus=="chamber":
		_set_down(false)
		_input_clear()
		return
	var f:float=room.lift_fraction
	_set_down(false)
	_input_clear()
	var lowered:=await _until_art(func():return room.lift_fraction<0.02,130)
	await _snap("3-3-soltar-peso-retorna",lowered and not room.locked and f>0.2)
	_set_down(true)
	var locked:=await _until_art(func():return room.locked and room._upper.disabled,350)
	_set_down(false)
	_input_clear()
	await _snap("3-3-dos-haces-enclavados",locked and room.receiver_hits==[true,true])
	if not check(await _jump_to_moving(room._counterweight),"Salto real al peldaño opuesto"):
		return
	await _snap("3-3-Diego-sobre-contrapeso-real",_on_moving(room._counterweight))
	if not check(await jump_to(room.position.x+470.0,378.0),"Salto hacia galería alta"):
		return
	await _snap("3-3-llegada-al-receptor-alto",hero.is_on_floor() and room.locked)
	check(not _reduced_capture or is_equal_approx(clock,room._clock),"Movimiento reducido no congela peso/lente")


func _legacy_weight_station()->void:
	var rooms:Array=stage.get_meta(&"pyramid_sand_rooms",[])
	var room:Node2D=rooms[-1]
	if int(room.variant)==0:
		check(false,"Falta segunda estación histórica de cestas")
		return
	var controls:Array=room.control_points()
	var point:Vector2=room.position+controls[0]
	hero.respawn(point-Vector2(0,20))
	await step(27)
	_set_down(true)
	var partial:=await _until_art(func():return room._left_charge>0.3 and room._left_charge<0.85,120)
	await _snap("3-3-cesta-primer-peso-en-carga",partial)
	if not check(await _until_art(func():return room._first_latched,180),"Primer torno fijado"):
		_set_down(false)
		return
	_set_down(false)
	_input_clear()
	if not check(await _jump_to_moving(room._left,19.0,true),"Diego salta al primer apoyo fijado"):
		return
	await _snap("3-3-segundo-pedal-sobre-losa-real",_on_moving(room._left))
	_set_down(true)
	var right:=await _until_art(func():return room._right_charge>0.35 and room._right_charge<0.8,130)
	await _snap("3-3-cestas-segundo-torno-en-carga",right and _on_moving(room._left))
	var opened:=await _until_art(func():return room._upper.disabled and room._second_latched,270)
	_set_down(false)
	_input_clear()
	await _snap("3-3-cestas-apoyos-enclavados",opened and room._first_latched)
