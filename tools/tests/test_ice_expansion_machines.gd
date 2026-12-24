extends SceneTree
## Bancos físicos por mecanismo. Se prepara el punto de entrada pero
## después cada apoyo, rotura, viento y golpe lo resuelven los cuerpos.
var checks:=0
var failures:=0
var stage:ForestStage
var hero:DiegoPlayer
var main:Node
var tick:=60

func _initialize()->void:
	call_deferred("_run")

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)

func step(n:int)->void:
	for i in n:
		await physics_frame
		await process_frame

func _run()->void:
	tick=30 if OS.get_cmdline_user_args().has("--30") else 60
	Engine.physics_ticks_per_second=tick
	root.size=Vector2i(640,360) if OS.get_cmdline_user_args().has("--compact") else Vector2i(1280,720)
	root.content_scale_size=root.size
	for p in [1,2,3]:
		main=load("res://game/boot/campaign/world_04/level_%02d.tscn"%p).instantiate()
		root.add_child(main)
		current_scene=main
		stage=main.stage
		hero=main.player
		# Aísla la plaza del mecanismo (ruta viva se mide aparte).
		for e in stage.enemies:
			e.set_physics_process(false)
			e.collision_layer=0
			e._contact.monitoring=false
		var course:Node=stage.get_node("CordilleraAmpliadaV4")
		if p==1:
			await _boost(course.events.filter(func(e):return e.kind=="boost")[0])
			await _boost_touch(course.events.filter(func(e):return e.kind=="boost")[1])
			await _balance(course.machines.filter(func(m):return m.mode=="balance")[0])
			await _sled(course.machines.filter(func(m):return m.mode=="sled")[0])
			await _plug(course.machines.filter(func(m):return m.mode=="plug")[0])
			await _wind(course.weather.filter(func(m):return m.mode=="favor")[0])
			await _wind(course.weather.filter(func(m):return m.mode=="opp")[0])
			await _plate(course.weather.filter(func(m):return m.mode=="plate")[0])
		elif p==2:
			await _plug(course.machines.filter(func(m):return m.mode=="plug")[0])
		else:
			await _fragile(course.machines.filter(func(m):return m.mode=="fragile")[0])
			await _plate(course.weather.filter(func(m):return m.mode=="avalanche")[0])
		await preload("res://tools/tests/audio_cleanup.gd").retire_scene(self,main)
	print("EXPANSION MACHINES ",checks-failures,"/",checks)
	quit(0 if failures==0 else 1)

func _balance(m:Node)->void:
	var one:Vector2=m.plates[0].global_position
	var two:Vector2=m.plates[1].global_position
	hero.respawn(one-Vector2(0,6))
	await step(roundi(tick*.60))
	check(m.contact_observed and m.moved and m.plates[0].global_position.y>one.y+20 and m.plates[1].global_position.y<two.y-20,
		"Contrapeso: peso observado por contacto real, bandejas recorren sentidos opuestos")
	check(hero.is_on_floor() and absf(hero.position.y-m.plates[0].global_position.y)<12,"Contrapeso: Diego permanece en la bandeja física")

func _sled(m:Node)->void:
	var at:Vector2=m.plates[0].global_position
	hero.respawn(at-Vector2(0,6))
	await step(roundi(tick*1.6))
	check(m.contact_observed and m.sled_departed and m.moved and hero.position.x>at.x+140,
		"Trineo: arranca por contacto y transporta a Diego entre muelles")
	check(hero.is_on_floor() and absf(hero.position.y-m.plates[0].global_position.y)<10,"El vehículo y el apoyo coinciden")

func _plug(m:Node)->void:
	var at:Vector2=m.plug.global_position+Vector2(0,170)
	hero.respawn(at)
	await step(5)
	var before:Vector2=m.plates[0].position
	hero.controls.request_tap_jump()
	await step(roundi(tick*.85))
	check(m.released and m.release_kind=="salto" and not m.plug.visible,"Golpe con cabeza elimina el tapón físico")
	check(m.plates[0].position.y>before.y+100 and m.plug.collision_layer==0,"Liberación baja el apoyo y retira colisión")

func _wind(w:Node)->void:
	var at:Vector2=w.global_position+Vector2(w.area.size.x*.5,w.floor_y)
	hero.respawn(at)
	await step(roundi(tick*.2))
	var force:float=w.wind_at(hero.global_position)
	check(force>100 if w.mode=="favor" else force< -100,"Brisa física por contacto %s, fuerza %.1f"%[w.mode,force])
	check(is_zero_approx(w.wind_at(at-Vector2(w.area.size.x,0))),"Viento no fuera del volumen")

func _plate(w:Node)->void:
	var at:Vector2=w.global_position+Vector2(w.area.size.x*.25,w.floor_y)
	hero.respawn(at)
	# Dejar cámara y pie en zona visible; el aviso empieza por presencia.
	await step(roundi(tick*2.7))
	print("WEATHER ",w.mode," state=",w.state," activated=",w.activated," struck=",w.struck," y=",hero.position," hp=",hero.health)
	check(w.activated,"Aviso visual real %s por aproximación"%w.mode)
	check(w.struck and hero.health==2,"La masa visible alcanza a Diego inmóvil y quita un corazón (%s)"%w.mode)

func _fragile(m:Node)->void:
	var at:Vector2=m.plates[0].global_position
	hero.respawn(at-Vector2(0,6))
	await step(roundi(tick*1.9))
	check(m.contact_observed and m.broke[0] and m.plates[0].collision_layer==0,"Costra: fractura por peso suelta el cuerpo real")
	check(not hero.dead and hero.is_on_floor() and hero.position.y>at.y+70,"La recepción inferior física rescata de la costra")

func _boost(e:Dictionary)->void:
	var bank:Rect2=e.banks[0]
	hero.respawn(Vector2(bank.position.x+20,bank.position.y))
	await step(5)
	hero.controls.automatic_run=true
	hero.controls.full_jump=true
	hero.controls.set_virtual_axis(1)
	var pressed:=false
	var peak:=0.0
	for i in tick*3:
		hero.controls.set_virtual_axis(1)
		if not pressed and hero.is_on_floor() and hero.position.x>e.left.x-70:
			hero.controls.request_tap_jump()
			pressed=true
		await step(1)
		peak=maxf(absf(hero.velocity.x),peak)
		if hero.position.x>e.right.x+15 and hero.is_on_floor():break
	print("BOOST at=",hero.position," left=",e.left," right=",e.right," pressed=",pressed," velocity=",hero.velocity)
	check(pressed and peak>=600.0,"Impulso de labio: pulsación real y velocidad %.1f px/s"%peak)
	check(hero.position.x>e.right.x and not hero.dead,"Recepción física del salto impulsado")

func _boost_touch(e:Dictionary)->void:
	var bank:Rect2=e.banks[0]
	hero.respawn(Vector2(bank.position.x+20,bank.position.y))
	await step(5)
	var compact:=root.size.x<1000
	main.settings.left_handed=compact
	main.settings.classic_touch=true
	main.settings.legacy_touch_zones=false
	main.settings.show_touch=true
	main.touch.refresh()
	hero.controls.automatic_run=true
	hero.controls.full_jump=true
	var origin:=Vector2(root.size.x*(.72 if compact else .26),root.size.y*.49)
	var point:=origin+Vector2(main.touch._travel*1.2,0)
	_touch(7,origin,true)
	var drag:=InputEventScreenDrag.new()
	drag.index=7
	drag.position=point
	root.push_input(drag,true)
	var jumped:=false
	var peak:=0.0
	for i in tick*4:
		if not jumped and hero.is_on_floor() and hero.position.x>e.left.x-70:
			var button:Vector2=main.touch.control_rect(&"jump").get_center()
			_touch(8,button,true)
			_touch(8,button,false)
			jumped=true
		await step(1)
		peak=maxf(absf(hero.velocity.x),peak)
		if hero.position.x>e.right.x+15 and hero.is_on_floor():break
	_touch(7,point,false)
	check(jumped and peak>=600 and hero.position.x>e.right.x and not hero.dead,
		"Salto impulsado por gesto táctil clásico real (%s): %.1f px/s"%["espejado" if compact else "normal",peak])
	main.settings.left_handed=false
	main.touch.refresh()

func _touch(index:int,at:Vector2,pressed:bool)->void:
	var event:=InputEventScreenTouch.new()
	event.index=index
	event.position=at
	event.pressed=pressed
	root.push_input(event,true)
