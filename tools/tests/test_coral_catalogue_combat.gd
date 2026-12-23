extends SceneTree
## Fauna real de catálogo W2. Se aíslan otras amenazas en cada banco,
## sin tocar la salud, estado, máscara, posición ni reloj de la criatura
## examinada. Diego entra al agua y pulsa el mismo Salto/Brazada del juego.
const CLEANUP:=preload("res://tools/tests/audio_cleanup.gd")
const CASES:=[
	[1,"pinzamarea",4870.0,Vector2(-1,0)],
	[1,"brincamar",22486.0,Vector2(-1,0)], # V8: 22525 → 22486 (misma plaza reubicada al agua libre)
	[1,"rayaleta",25487.36,Vector2(-1,0)],
	[2,"erifaro",18220.0,Vector2(-1,0)],
	[3,"tintapop",15646.0,Vector2(1,0)], # V8: 15474 → 15646 (anclaje de relieve; acceso por derecha)
	[2,"pinzamarea",11259.0,Vector2(1,0)], # V8: 10220 → 11259 (apoyo físico, talla original; acceso por derecha)
]
var rate:=60.0
var checks:=0
var failures:=0
var m:Node2D
var stage:CoralStage
var hero:DiegoPlayer
var actor:BiomeEnemy
var scratch:=""
var compact:=false
var tactile:=false
var thumb_down:=false
var thumb:=Vector2.ZERO


func _initialize()->void:
	_run.call_deferred()


func _check(condition:bool,label:String)->bool:
	checks+=1
	failures+=int(not condition)
	print("%s %s"%["OK" if condition else "FALLO",label])
	return condition


func _ticks(n:int)->void:
	for i in n:
		await physics_frame
		await process_frame


func _seconds(sec:float)->void:
	await _ticks(ceili(rate*sec))


func _screen(index:int,where:Vector2,pressed:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=index
	e.position=where
	e.pressed=pressed
	root.push_input(e,true)


func _input_direction(value:Vector2)->void:
	if not tactile:
		hero.controls.set_virtual_swim_direction(value)
		return
	if value.length_squared()<.001:
		if thumb_down:_screen(0,thumb,false)
		thumb_down=false
		return
	var pad:HeroTouchControls=m.touch
	if not thumb_down:
		var area:Rect2=pad._play_area
		for fy in [.70,.78,.59,.47,.37]:
			for fx in [.75,.70,.80,.66,.85] if compact else [.25,.30,.20,.34,.15]:
				thumb=area.position+area.size*Vector2(fx,fy)
				if pad.excluded_controls.any(func(control):return is_instance_valid(control) and control.is_visible_in_tree() and control.get_global_rect().has_point(thumb)):
					continue
				_screen(0,thumb,true)
				if pad._pointers.has(0):
					thumb_down=true
					break
				_screen(0,thumb,false)
			if thumb_down:break
	var e:=InputEventScreenDrag.new()
	e.index=0
	e.position=thumb+value*pad._travel*1.1
	root.push_input(e,true)


func _input_jump()->void:
	if tactile:
		var point:Vector2=m.touch.control_rect(&"jump").get_center()
		_screen(1,point,true)
		_screen(1,point,false)
	else:
		hero.controls.request_tap_jump()


func _release()->void:
	_input_direction(Vector2.ZERO)
	hero.controls.clear_virtual()


func _open(spec:Array,only_actor:=true)->bool:
	var path:=ForestAdventureCatalog.scene_for("world_02_level_%02d"%spec[0],LevelProgress.new(scratch+".p"))
	m=(load(path) as PackedScene).instantiate()
	m.collection_progress=CollectionProgress.new(scratch+".c")
	root.add_child(m)
	current_scene=m
	stage=m.stage
	hero=m.player
	for a in stage.enemies:
		if a.kind==spec[1] and absf(a._home.x-float(spec[2]))<2.0:
			actor=a
			break
	if not _check(is_instance_valid(actor),str(spec.slice(0,3))+" plaza real"):
		return false
	if only_actor:
		for a in stage.enemies:
			if a==actor:continue
			a.active=false
			a.set_physics_process(false)
			a.collision_layer=0
			a._stomp.collision_layer=0
			a._contact.monitoring=false
		for h in stage.hunters:
			h.defeated=true
	actor.set_physics_process(false)
	await _seconds(.15)
	if tactile:
		m.settings.show_touch=true
		m.settings.classic_touch=true
		m.settings.legacy_touch_zones=false
		m.settings.left_handed=compact
		m._apply_settings()
		m.touch.refresh()
	thumb_down=false
	return true


func _close()->void:
	if is_instance_valid(m):
		_release()
		await CLEANUP.retire_scene(self,m)
	m=null
	actor=null
	hero=null
	stage=null


func _free(at:Vector2)->bool:
	var query:=PhysicsShapeQueryParameters2D.new()
	query.shape=hero.body_collision.shape
	query.transform=Transform2D(0.0,at+hero.body_collision.position)
	query.collision_mask=1
	query.exclude=[hero.get_rid(),actor.get_rid()]
	return stage.get_world_2d().direct_space_state.intersect_shape(query,1).is_empty()


func _station(offset:Vector2,label:String)->bool:
	var water:CoralWater=actor.get("water")
	var foot:=actor._source()+Vector2(0,49)+offset
	if not _check(is_instance_valid(water) and water.sealed and _free(foot) and actor._clear(actor._source(),foot-Vector2(0,49)),
		label+" · posición libre y línea física despejada, no dentro de arrecife"):
		return false
	hero.respawn(foot)
	hero.controls.clear_virtual()
	await _seconds(.36)
	if not _check(hero.swim_water==water and hero.coral_combat_enabled and hero.health==3,
		label+" · entrada física en el mismo medio"):
		print("STATION ",label," hero=",hero.global_position," foot=",foot," water=",hero.swim_water)
		return false
	actor.set_physics_process(true)
	return true


func _offensive(spec:Array)->void:
	if not await _open(spec):
		await _close()
		return
	var label:="%s h%.0f"%[spec[1],actor._height]
	var offset:Vector2=spec[3]*(actor._half_width+53.0)
	# Ataque por encima del caparazón/espinas, no a través del fondo.
	if spec[1] in ["pinzamarea","erifaro"]:
		offset.y=-40.0 if actor._height<80.0 else -44.0
	if not await _station(offset,label):
		await _close()
		return
	var initial_count:=stage.defeated_enemies
	var aim:=hero.global_position-Vector2(0,49)
	aim=aim.direction_to(actor._source())
	_input_direction(aim)
	_input_jump()
	var serial:=hero.swim_combat_serial
	var outcome:=&""
	var max_speed:=0.0
	var max_distance:=0.0
	var start:=hero.global_position
	for i in ceili(rate*.8):
		await _ticks(1)
		max_speed=maxf(max_speed,hero.velocity.length())
		max_distance=maxf(max_distance,start.distance_to(hero.global_position))
		outcome=hero.swim_combat_outcome
		if outcome!=&"":break
		if hero.dead:break
	_release()
	_check(hero.swim_combat_serial==serial+1 and outcome==&"defeated" and stage.defeated_enemies==initial_count+1 and not hero.dead,
		label+" · Salto/Brazada direccional causa derrota única real")
	print("CORAL_OFFENSE ",label," outcome=",outcome," vel=",max_speed," distancia=",max_distance," vidas=",hero.health," pos=",hero.global_position," enemigo=",actor.global_position if is_instance_valid(actor) else Vector2.INF)
	await _close()


func _await_tell()->bool:
	for i in ceili(rate*3.0):
		await _ticks(1)
		if actor.action==BiomeEnemy.Action.TELL:return true
		if hero.dead or not actor.active:break
	return false


func _pursuit(spec:Array)->void:
	if not await _open(spec):
		await _close()
		return
	var label:="%s caza h%.0f"%[spec[1],actor._height]
	var offset:Vector2=spec[3]*maxf(actor._half_width+55.0,95.0)
	if spec[1]=="brincamar":offset.y=-90.0
	elif spec[1] in ["pinzamarea","erifaro"]:offset.y=-38.0
	elif spec[1]=="rayaleta":offset.y=-55.0
	if not await _station(offset,label) or not _check(await _await_tell(),label+" · comienza TELL con física"):
		print("TELL_FAIL ",label," e=",actor.global_position," p=",hero.global_position," state=",actor.action," visible=",actor.get("reactive_seen")," health=",hero.health)
		await _close()
		return
	var initial:=actor.global_position
	var last:=initial
	var start_target:=actor.aimed_at
	var side:=signf(offset.x)
	var advance:=0.0
	var speed:=0.0
	var hero_speed:=0.0
	var target_delta:=0.0
	var steps:=0
	_input_direction(Vector2(side,0))
	for i in ceili(rate*.62):
		await _ticks(1)
		hero_speed=maxf(hero_speed,absf(hero.velocity.x))
		if actor.action==BiomeEnemy.Action.TELL and bool(actor.get("reactive_seen")):
			advance+=maxf(0.0,(actor.global_position.x-last.x)*side)
			speed=maxf(speed,absf(actor.global_position.x-last.x)*rate)
			target_delta=maxf(target_delta,actor.aimed_at.distance_to(start_target))
			steps+=1
		last=actor.global_position
		if hero.dead or not actor.active:break
	_release()
	if actor.kind=="tintapop":
		_check(actor.global_position.distance_to(initial)<1.0 and target_delta>12.0 and steps>=ceili(rate*.15),label+" · anclado, gira y orienta sin deslizar")
	else:
		_check(advance>18.0 and speed>float(actor.design.speed)*1.25 and target_delta>18.0 and steps>=ceili(rate*.15),label+" · persecución efectiva en TELL")
	_check(hero_speed>=145.0 and not hero.dead,label+" · nado real de Diego a entrada completa")
	print("CORAL_PURSUIT ",label," avance=",advance," pico=",speed," héroe=",hero_speed," delta_objetivo=",target_delta," pasos=",steps," vidas=",hero.health," e=",initial,"->",actor.global_position)
	await _close()


func _active_defence(spec:Array)->void:
	if not await _open(spec):
		await _close()
		return
	var label:="%s defensa"%spec[1]
	var offset:Vector2=spec[3]*maxf(actor._half_width+54.0,94.0)
	if spec[1]=="brincamar":offset.y=-90.0
	elif spec[1]=="erifaro":offset.y=-38.0
	elif spec[1]=="rayaleta":offset.y=-55.0
	if not await _station(offset,label) or not _check(await _await_tell(),label+" · postura de carga activa"):
		await _close()
		return
	var initial_count:=stage.defeated_enemies
	var aim:Vector2=(hero.global_position-Vector2(0,49)).direction_to(actor._source())
	_input_direction(aim)
	_input_jump()
	var outcome:=&""
	var active_contact:=false
	for i in ceili(rate*.8):
		await _ticks(1)
		outcome=hero.swim_combat_outcome
		if outcome!=&"":
			active_contact=actor.action in [BiomeEnemy.Action.TELL,BiomeEnemy.Action.STRIKE]
			break
		if hero.dead or not actor.active:break
	_release()
	# Los peces móviles pueden esquivar el brazo durante la carga. Si
	# hay contacto se bloquea, si escapan de su alcance el golpe falla.
	# El erizo sí debe dar un contacto bloqueado por púas retraíbles.
	var valid := outcome==&"blocked" or (actor.kind!="erifaro" and outcome==&"miss")
	_check(valid and active_contact and actor.active and stage.defeated_enemies==initial_count and not hero.dead,
		label+" · defensa en carga o esquiva física sin derrota gratuita")
	print("CORAL_DEFENCE ",label," outcome=",outcome," active=",active_contact," actor=",actor.action if is_instance_valid(actor) else -1," hero=",hero.global_position," vidas=",hero.health)
	await _close()


func _vertical_escape(spec:Array,axis:Vector2)->void:
	if not await _open(spec):
		await _close()
		return
	var label:="%s nado vertical %s"%[spec[1],str(axis)]
	var offset:Vector2=spec[3]*110.0
	offset.y=-92.0 if spec[1]=="brincamar" else 45.0
	if not await _station(offset,label) or not _check(await _await_tell(),label+" · comienza preparación"):
		await _close()
		return
	var start:=hero.global_position
	var last:=actor.global_position
	var initial:=last
	var travelled:=0.0
	var max_speed:=0.0
	var observed:=0
	var physical_block:=false
	_input_direction(axis)
	for i in ceili(rate*.62):
		await _ticks(1)
		max_speed=maxf(max_speed,absf(hero.velocity.y))
		if bool(actor.get("reactive_seen")):
			observed+=1
			travelled+=maxf(0.0,(actor.global_position.y-last.y)*axis.y)
		for j in hero.get_slide_collision_count():
			if hero.get_slide_collision(j).get_collider()==actor:
				physical_block=true
		last=actor.global_position
		if hero.dead or not actor.active:break
	_release()
	var displacement:float=(hero.global_position.y-start.y)*axis.y
	_check(displacement>65.0 and max_speed>=160.0 and travelled>18.0 and observed>=ceili(rate*.18) and not physical_block and not hero.dead,
		label+" · nado completo sin cuerpo bloqueando y persecución ajusta profundidad")
	print("CORAL_VERTICAL ",label," jugador=",displacement," v=",max_speed," seguidor=",travelled," muestras=",observed," bloqueado=",physical_block," e=",initial,"->",actor.global_position)
	await _close()


func _dive_entry(spec:Array,side:float)->void:
	var label:="Brincamar canal abierto 2-%d entrada %s"%[spec[0],"izquierda" if side>0.0 else "derecha"]
	if not await _open(spec):
		await _close()
		return
	var water:CoralWater=actor.get("water")
	var bank:=water.global_position.x if side>0 else water.global_position.x+water.width
	var foot:=Vector2(bank-side*55.0,596.0)
	if not _check(not water.sealed and _free(foot),label+" · aproximación desde orilla real"):
		await _close()
		return
	hero.respawn(foot)
	await _seconds(.15)
	actor.set_physics_process(true)
	var began_wet:=false
	var passed:=false
	var trapped:=false
	var min_gap:=INF
	for tick in ceili(rate*4.0):
		if hero.swim_water==water:
			if not began_wet:
				# Al cambiar de medio, el control clásico reajusta su
				# origen. Soltar y volver a tomar el pulgar en agua,
				# tal como haría el jugador para orientar el descenso.
				_release()
				began_wet=true
			hero.controls.set_virtual_axis(0.0)
			var destination:=bank+side*(195.0 if side<0.0 else 110.0)
			var flow:=water.current_at(hero.global_position.y,hero.global_position.x)
			var steer:=clampf((destination-hero.global_position.x)*.022-flow/232.0,-.65,.65)
			_input_direction(Vector2(steer,.9).limit_length())
		else:
			hero.controls.set_virtual_axis(side)
			if tactile:_input_direction(Vector2(side,0.0))
		await _ticks(1)
		min_gap=minf(min_gap,absf(actor.global_position.x-bank))
		for j in hero.get_slide_collision_count():
			if hero.get_slide_collision(j).get_collider()==actor:
				trapped=trapped or (absf(hero.global_position.x-bank)<155.0 and hero.global_position.y-water.surface_y()<115.0)
		if began_wet and hero.global_position.y-water.surface_y()>125.0 and absf(hero.global_position.x-bank)>72.0:
			passed=true
			break
		if hero.dead:break
	_release()
	_check(passed and began_wet and not trapped and hero.health==3 and min_gap>=188.0,
		label+" · alcanza calado ofensivo por mandos, pez no cierra la orilla ni daña")
	print("CORAL_BANK ",label," pasó=",passed," margen=",min_gap," bloqueado=",trapped," pie=",hero.global_position," vidas=",hero.health)
	await _close()


func _patrol_sample(spec:Array)->void:
	var label:="%s patrulla"%spec[1]
	if not await _open(spec):
		await _close()
		return
	var water:CoralWater=actor.get("water")
	var foot:=Vector2.INF
	for distance in [770.0,880.0,990.0]:
		for side in [-1.0,1.0]:
			var sample:=actor._source()+Vector2(distance*side,10)
			if water.covers_x(sample.x) and _free(sample):
				foot=sample
				break
		if foot.is_finite():break
	if not _check(foot.is_finite(),label+" · probeta en medio físico lejos de percepción"):
		await _close()
		return
	hero.respawn(foot)
	await _seconds(.24)
	actor.set_physics_process(true)
	var last:=actor.global_position
	var path:=0.0
	var peak:=0.0
	var n:=0
	for tick in ceili(rate*.85):
		await _ticks(1)
		if actor.action==BiomeEnemy.Action.ROAM and not bool(actor.get("reactive_seen")):
			var ds:=actor.global_position.distance_to(last)
			path+=ds
			peak=maxf(peak,ds*rate)
			n+=1
		last=actor.global_position
	_check(n>=ceili(rate*.6) and (path>1.0 if actor.kind!="tintapop" else path<1.0),
		label+" · desplazamiento natural de patrulla sin objetivo (centinela anclado)")
	print("CORAL_PATROL ",spec[1]," h=",actor._height," avance=",path," vel=",peak," muestras=",n)
	await _close()


func _zanja() -> void:
	# La zanja 2-3 ofrece dos cotas visibles entre los techos. Probar
	# toda la fauna de la escena, una sola ubicación de partida en el
	# acceso, y ninguna edición de estado, máscara, salud o enemigo.
	var path:=ForestAdventureCatalog.scene_for("world_02_level_03",LevelProgress.new(scratch+".p"))
	m=(load(path) as PackedScene).instantiate()
	m.collection_progress=CollectionProgress.new(scratch+".c")
	root.add_child(m)
	current_scene=m
	stage=m.stage
	hero=m.player
	if tactile:
		m.settings.show_touch=true
		m.settings.classic_touch=true
		m.settings.legacy_touch_zones=false
		m.settings.left_handed=compact
		m._apply_settings()
		m.touch.refresh()
	thumb_down=false
	await _seconds(.16)
	hero.respawn(Vector2(35000,930),3)
	await _seconds(.20)
	var water:=hero.swim_water
	if not _check(is_instance_valid(water) and water.sealed and stage.enemies.all(func(e):return e.active and e.is_physics_processing()) and stage.hunters.all(func(h):return not h.defeated),
			"Zanja 2-3: todo censo activo, acceso físico y daño normal"):
		await _close()
		return
	var waypoints:=[Vector2(35320,930),Vector2(35525,1230),Vector2(35525,1615),Vector2(36022,1615)]
	var reached:=0
	var collisions:=0
	var last_block:=0
	var max_block:=0
	for goal in waypoints:
		var settled:=false
		for i in ceili(rate*13.0):
			var gap:Vector2=goal-hero.global_position
			if absf(gap.x)<18.0 and absf(gap.y)<23.0:
				settled=true
				break
			if hero.dead:break
			var drift:=Vector2(water.current_at(hero.global_position.y,hero.global_position.x),water.vertical_current_at(hero.global_position.x,hero.global_position.y))
			var desired:=Vector2(clampf(gap.x/65.0-drift.x/232.0,-1.0,1.0),clampf(gap.y/78.0-drift.y/218.0,-1.0,1.0)).limit_length()
			_input_direction(desired)
			await _ticks(1)
			var touching:=false
			for j in hero.get_slide_collision_count():
				if hero.get_slide_collision(j).get_collider() is BiomeEnemy:
					touching=true
			if touching:
				collisions+=1
				last_block+=1
				max_block=maxi(max_block,last_block)
			else:
				last_block=0
		if not settled:break
		reached+=1
	_release()
	_check(reached==4 and hero.health==3 and max_block < ceili(rate*.35) and not hero.dead and stage.defeated_enemies==0,
		"Zanja 2-3: bajar a la cota 1615, cruzar por debajo de tinta y techo, sin derrotas ni daño")
	print("CORAL_ZANJA puntos=",reached," pie=",hero.global_position," vidas=",hero.health," colisiones_enemigo=",collisions," contacto_max_seg=",float(max_block)/rate)
	await _close()


func _run()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fps="):rate=float(arg.trim_prefix("--fps="))
		if arg=="--compacto":compact=true
		if arg=="--tactil":tactile=true
	Engine.physics_ticks_per_second=int(rate)
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	scratch="user://coral-catalogue-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	if OS.get_cmdline_user_args().has("--solo-zanja"):
		await _zanja()
		await CLEANUP.flush(self)
		print("CATALOGO CORAL ZANJA: %d comprobaciones, %d fallos · %.0f Hz"%[checks,failures,rate])
		quit(int(failures>0))
		return
	if OS.get_cmdline_user_args().has("--solo-patrulla"):
		for spec in CASES:
			await _patrol_sample(spec)
		await CLEANUP.flush(self)
		print("CATALOGO CORAL PATRULLA: %d comprobaciones, %d fallos · %.0f Hz"%[checks,failures,rate])
		quit(int(failures>0))
		return
	if not OS.get_cmdline_user_args().has("--solo-defensa") and not OS.get_cmdline_user_args().has("--solo-vertical") and not OS.get_cmdline_user_args().has("--solo-orilla"):
		for spec in CASES:
			await _offensive(spec)
			await _pursuit(spec)
	if not OS.get_cmdline_user_args().has("--solo-vertical") and not OS.get_cmdline_user_args().has("--solo-orilla"):
		for index in [1,2,3]:
			await _active_defence(CASES[index])
	if not OS.get_cmdline_user_args().has("--solo-defensa") and not OS.get_cmdline_user_args().has("--solo-orilla"):
		await _vertical_escape(CASES[1],Vector2.UP)
		await _vertical_escape(CASES[2],Vector2.DOWN)
	if not OS.get_cmdline_user_args().has("--solo-defensa") and not OS.get_cmdline_user_args().has("--solo-vertical"):
		await _dive_entry([1,"brincamar",10180.0],1.0)
		await _dive_entry([2,"brincamar",15530.0],1.0)
		await _dive_entry([3,"brincamar",8220.0],-1.0)
	await CLEANUP.flush(self)
	print("CATALOGO CORAL V5: %d comprobaciones, %d fallos · %.0f Hz"%[checks,failures,rate])
	quit(int(failures>0))
