extends "res://tools/tests/test_ruins_tactical_routes.gd"
## V5 prueba las escenas reales a física 30/60, mando al 100%, sin
## ajustar relojes, velocidades, daño, posiciones de enemigos ni sus planes.
var dt := 1.0/60.0
var _thumb := Vector2.ZERO


func _run() -> void:
	root.size = Vector2i(640,360) if OS.has_environment("SUPER_DIEGO_VOLCAN_REACTIVE_COMPACT") else Vector2i(1280,720)
	root.content_scale_size = root.size
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="): Engine.physics_ticks_per_second = int(arg.trim_prefix("--ticks="))
	dt = 1.0/float(Engine.physics_ticks_per_second)
	var scratch := "user://volcan-reactive-v5-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes",false)
	for phase in [1,2,3]:
		await _open(progress,scratch,phase)
		var fixtures := [[0,1.0,100.0],[1,1.0,100.0],[5,1.0,135.0]] if phase==1 else ([[6,1.0,105.0],[1,-1.0,110.0]] if phase==2 else [[2,1.0,95.0]])
		for item in fixtures:
			for run in [false,true]:
				await _while_preparing(stage.enemies[int(item[0])],float(item[1]),float(item[2]),run)
		if phase==1:
			await _long_follow(stage.enemies[0])
			await _reverse(stage.enemies[1])
			await _bank(stage.enemies[4])
			await _projectile(stage.enemies[0])
			await _full_touch(stage.enemies[1])
		elif phase==2:
			await _tongue(stage.enemies[6])
		elif phase==3:
			await _bridge_guard()
		await _close_room()
	for suffix in ["",".bak",".tmp",".collection",".collection.bak",".collection.tmp"]:
		DirAccess.remove_absolute(scratch+suffix)
	await CLEAN.flush(self)
	print("VOLCÁN V5 · PERSECUCIÓN A VELOCIDAD REAL: %d comprobaciones, %d fallos" % [checks,failures])
	quit(0 if failures==0 else 1)


func _open(progress:LevelProgress,scratch:String,phase:int)->void:
	main=(load(ForestAdventureCatalog.scene_for("world_08_level_%02d"%phase,progress)) as PackedScene).instantiate()
	main.collection_progress=CollectionProgress.new(scratch+".collection")
	root.add_child(main)
	current_scene=main
	stage=main.stage
	hero=stage.player
	await _step(8)


func _seen(actor:BiomeEnemy)->bool:
	return bool(actor.get("reactive_seen")) if "reactive_seen" in actor else false


func _wait_live(actor:BiomeEnemy)->bool:
	for i in ceili(4.5/dt):
		await _step(1)
		if actor.action==BiomeEnemy.Action.TELL:return true
		if hero.dead or hero.health<3 or not actor.active:break
	return false


func _while_preparing(actor:BiomeEnemy,side:float,distance:float,run:bool)->void:
	await _isolated_start(actor,side*distance)
	if actor.is_flyer():
		hero.respawn(Vector2(actor._home.x+side*distance,600),3)
		hero.invulnerability=0.0
		await _step(6)
	hero.controls.automatic_run=run
	var label := "%s #%d %s" % [actor.kind,actor.spawn_index,"carrera" if run else "marcha"]
	if not _check(await _wait_live(actor),label+": gesto corporal en escena real"):return
	var before:=actor.position.x
	var h0:=hero.position.x
	var previous:=before
	var speed:=0.0
	var hero_speed:=0.0
	var travel:=0.0
	var visible:=0.0
	var safe_before_strike:=hero.health==3 and actor._trace.is_empty() and not actor._struck
	hero.controls.set_virtual_axis(side)
	for i in ceili(.60/dt):
		await _step(1)
		if not is_instance_valid(actor) or actor.action!=BiomeEnemy.Action.TELL:break
		# V6 puede comprometer el ataque antes de 0,60 s. Medir solo
		# las muestras en TELL; la traza en STRIKE es legítima.
		safe_before_strike=safe_before_strike and hero.health==3 and actor._trace.is_empty() and not actor._struck
		if _seen(actor):
			visible+=dt
			var dx:=side*(actor.position.x-previous)
			travel+=maxf(0.0,dx)
			speed=maxf(speed,dx/dt)
		hero_speed=maxf(hero_speed,side*hero.velocity.x)
		previous=actor.position.x
	hero.controls.clear_virtual()
	print("MEDIDA ",label," criatura=",side*(actor.position.x-before)," hero=",side*(hero.position.x-h0)," TELL=",travel," vmax=",speed," vHero=",hero_speed," vista=",visible)
	_check(side*(hero.position.x-h0)>50.0 and hero_speed>=(270.0 if run else 185.0) 		and travel>42.0 and speed>205.0 and speed>float(actor.design.speed)*1.6 and visible>.20,
		label+": persecución observada DURANTE preparación con mando a fondo")
	_check(safe_before_strike,label+": sin daño anticipado ni traza predictiva durante TELL")


func _reverse(actor:BiomeEnemy)->void:
	await _isolated_start(actor,120.0)
	hero.controls.automatic_run=true
	if not _check(await _wait_live(actor),"inversión: prepara mirando derecha"):return
	var right:=actor._direction>0.0
	var crossed:=false
	var left:=0.0
	var last:=actor.position.x
	hero.controls.set_virtual_axis(-1.0)
	for i in ceili(2.6/dt):
		if i==roundi(.1/dt):hero.controls.set_virtual_action(&"jump",true)
		await _step(1)
		if i==roundi(.34/dt):hero.controls.set_virtual_action(&"jump",false)
		if i==roundi(.56/dt):hero.controls.set_virtual_action(&"jump",true)
		if i==roundi(1.05/dt):hero.controls.set_virtual_action(&"jump",false)
		if hero.dead or hero.health<3 or not is_instance_valid(actor) or not actor.active:break
		if hero.position.x<actor.position.x-70:crossed=true
		if crossed and _seen(actor) and actor._direction<0.0:
			left+=maxf(0.0,last-actor.position.x)
		last=actor.position.x
		if left>75.0:break
	hero.controls.clear_virtual()
	_check(right and crossed and left>45.0 and hero.health==3,"inversión: esquiva real, perseguidor gira y avanza %.1f px a izquierda" % left)


func _long_follow(actor:BiomeEnemy)->void:
	await _isolated_start(actor,250.0)
	hero.controls.automatic_run=false
	hero.controls.set_virtual_axis(1.0)
	var max_dist:=0.0
	var consecutive:=0.0
	var longest:=0.0
	var h0:=hero.position.x
	var blocked:=false
	var memory:=false
	var stable:=true
	var old_seen:=Vector2.ZERO
	var strike_when_blocked:=-1
	for i in ceili(4.0/dt):
		await _step(1)
		if hero.dead or not is_instance_valid(actor) or not actor.active:break
		if _seen(actor):
			consecutive+=dt
			longest=maxf(longest,consecutive)
			max_dist=maxf(max_dist,actor.position.x-actor._home.x)
		else:
			consecutive=0.0
			if not actor.call("_clear",actor.call("_source"),actor.call("_player_center")) and "reactive_last_seen" in actor:
				if not blocked:
					blocked=true
					old_seen=actor.get("reactive_last_seen")
					strike_when_blocked=actor.strike_count
				stable=stable and actor.get("reactive_last_seen")==old_seen and actor.strike_count==strike_when_blocked
				memory=memory or float(actor.get("reactive_memory"))>0.0
	hero.controls.clear_virtual()
	_check(max_dist>580.0 and longest>2.2 and hero.position.x-h0>500.0 and hero.health==3,
		"caza continua más allá de A/B y antiguo leash: %.1f px desde hogar, %.2fs visión, Diego %.1f px" % [max_dist,longest,hero.position.x-h0])
	_check(blocked and memory and stable,"pérdida: roca real bajo plataforma x3580 bloquea visión, memoria fija y no hay nueva salida ofensiva")


func _bank(actor:BiomeEnemy)->void:
	await _isolated_start(actor,200.0)
	hero.controls.automatic_run=true
	# Viajamos a la orilla del banco real 13980 y saltamos. Sin apoyo,
	# Forjillo no debe caer detrás de Diego; si lo pierde no fija otro objetivo.
	for i in ceili(.45/dt):await _step(1)
	var acquired:=_seen(actor)
	hero.controls.set_virtual_axis(1.0)
	var max_x:=actor.position.x
	var floor_count:=0
	var lost:=false
	for i in ceili(2.0/dt):
		if i==roundi(.42/dt):hero.controls.set_virtual_action(&"jump",true)
		if i==roundi(.73/dt):hero.controls.set_virtual_action(&"jump",false)
		if i==roundi(.95/dt):hero.controls.set_virtual_action(&"jump",true)
		if i==roundi(1.35/dt):hero.controls.set_virtual_action(&"jump",false)
		await _step(1)
		max_x=maxf(max_x,actor.position.x)
		floor_count+=int(actor.is_on_floor())
		lost=lost or not _seen(actor)
		if hero.dead or hero.health<3:break
	hero.controls.clear_virtual()
	_check(acquired and max_x>actor._home.x+100.0 and max_x+actor._half_width<13985.0 and floor_count>15,
		"orilla real: Forjillo avanza a %.1f sin pisar lava (cota banco 13980)" % max_x)
	_check(lost,"orilla: pérdida legítima al salir de vista/medio, sin nadar ni perseguir por magma")


func _projectile(actor:BiomeEnemy)->void:
	await _isolated_start(actor,100.0)
	if not _check(await _wait_live(actor),"escoria: preparación antes de soltar"):return
	var count:=actor.strike_count
	var velocity0:=Vector2.ZERO
	var previous:=Vector2.ZERO
	var sampled:=0
	var aim:=Vector2.ZERO
	var ballistic:=true
	for i in ceili(2.5/dt):
		await _step(1)
		if not actor._attacks.is_empty():
			var shot:Dictionary=actor._attacks[0]
			if sampled==0:
				velocity0=shot.velocity
				aim=actor.aimed_at
				hero.controls.set_virtual_axis(-1.0)
				hero.controls.set_virtual_action(&"jump",true)
			else:
				var v:Vector2=shot.velocity
				ballistic=ballistic and absf(v.x-velocity0.x)<.01 					and (Vector2(shot.point)-previous-v*dt).length()<.09 and actor.aimed_at==aim
			previous=shot.point
			sampled+=1
		elif sampled>0:break
		if hero.dead:break
	hero.controls.clear_virtual()
	_check(sampled>=8 and ballistic and actor.strike_count==count+1,"escoria: %d muestras, compromiso único, velocidad horizontal constante y gravedad sin homing" % sampled)


func _touch(at:Vector2,down:bool)->void:
	var event:=InputEventScreenTouch.new()
	event.index=0
	event.position=at
	event.pressed=down
	root.push_input(event,true)


func _full_touch(actor:BiomeEnemy)->void:
	stage.respawn_player()
	await _step(6)
	for enemy in stage.enemies:
		if not is_instance_valid(enemy):continue
		enemy.set_physics_process(true)
		enemy.collision_layer=4 if enemy.entrance_ready else 0
		enemy._contact.monitoring=true
		enemy._stomp.enabled=enemy.entrance_ready
	hero.respawn(Vector2(actor._home.x+100,600),3)
	hero.invulnerability=0
	hero.controls.automatic_run=true
	await _step(8)
	if not _check(await _wait_live(actor),"censo entero: Carbonujo prepara en ruta real"):return
	var pad:HeroTouchControls=main.touch
	_thumb=pad._play_area.position+pad._play_area.size*Vector2(.25,.72)
	for excluded in pad.excluded_controls:
		if is_instance_valid(excluded) and excluded.is_visible_in_tree() and excluded.get_global_rect().has_point(_thumb):
			_thumb.y+=42.0
	_touch(_thumb,true)
	var drag:=InputEventScreenDrag.new()
	drag.index=0
	drag.position=_thumb+Vector2(pad._axis_offset(1.0,pad.WALK_RESPONSE),0)
	root.push_input(drag,true)
	var x0:=actor.position.x
	var h0:=hero.position.x
	for i in ceili(.48/dt):await _step(1)
	_touch(drag.position,false)
	await _step(1)
	var count:=0
	for enemy in stage.enemies:
		count+=int(is_instance_valid(enemy) and enemy.is_physics_processing())
	_check(count==stage.enemies.size() and actor.position.x-x0>55.0 and hero.position.x-h0>75.0 and hero.health==3,
		"censo entero %d, toque real arrastre al 100%%: criatura %.1f / Diego %.1f px" % [count,actor.position.x-x0,hero.position.x-h0])


func _tongue(actor:BiomeEnemy)->void:
	await _isolated_start(actor,105)
	if not _check(await _wait_live(actor),"lengua: preparación de Magmalandra"):return
	var samples:=0
	var root_error:=0.0
	var max_length:=0.0
	for i in ceili(2.0/dt):
		await _step(1)
		if actor.action==BiomeEnemy.Action.STRIKE and actor._trace.size()>=2:
			samples+=1
			var socket:=actor._visual.mouth_socket_world()
			root_error=maxf(root_error,actor.to_global(actor._trace[0]).distance_to(socket))
			max_length=maxf(max_length,actor._trace[0].distance_to(actor._trace[-1]))
		elif samples>0:break
	_check(samples>=5 and root_error<.1 and max_length>60.0 and max_length<=float(actor.design.reach)+1.0 and hero.health==2,
		"lengua: %d muestras, raíz anatómica %.2f px y longitud %.1f; quedarse inmóvil cuesta exactamente un corazón" % [samples,root_error,max_length])

	await _isolated_start(actor,105)
	if not _check(await _wait_live(actor),"lengua: intento de esquiva desde gesto natural"):return
	# El salto empieza tras el compromiso, no por una trayectoria fantasma.
	for i in ceili(2.0/dt):
		await _step(1)
		if actor.action==BiomeEnemy.Action.STRIKE:break
	var before:=hero.position.y
	hero.controls.set_virtual_action(&"jump",true)
	await _step(ceili(.30/dt))
	hero.controls.set_virtual_action(&"jump",false)
	_check(hero.health==3 and hero.position.y<before-40.0,"lengua: evasión por salto físico tras la salida, sin daño ni inmunidad artificial")


func _bridge_guard()->void:
	var actor:=stage.enemies[7] as BiomeEnemy
	actor.set_physics_process(true) # restaura tras ensayos aislados
	var bridges:Array=stage.get_meta(&"obsidian_tilting_bridges",[])
	var bridge:Node2D=bridges[0]
	var route:Node2D=bridge.get_meta(&"volcan_route")
	var crossing:Node2D=route.crossing
	hero.respawn(crossing.valve_position(1))
	await _step(6)
	hero.controls.set_virtual_action(&"crouch",true)
	await _step(ceili(1.2/dt))
	hero.controls.clear_virtual()
	_check(int(crossing.mode)==1 and crossing.settled(),"8-3: válvula real libera balancín")
	if not crossing.settled():return
	for other in stage.enemies:
		if other!=actor and is_instance_valid(other):other.set_physics_process(false)
	# Dejar que la válvula y el actor despierten con Diego sobre la
	# repisa de acceso, igual que durante una partida por la ruta alta.
	var shelves:Array=route.fixed_decks
	var approach:Rect2=shelves.front()
	hero.respawn(Vector2(approach.get_center().x,approach.position.y),3)
	var approached:=false
	for i in ceili(2.3/dt):
		await _step(1)
		if bridge._supported(actor):
			approached=true
			break
	_check(approached,"8-3: contacto físico del guardián tras restaurar el tablero")
	var lower:Rect2=bridge.get_meta(&"recovery_surface")
	hero.respawn(Vector2(lower.get_center().x,lower.position.y),3)
	hero.invulnerability=0.0
	var count:=actor.strike_count
	var touches:=0
	var bound:=true
	for i in ceili(1.6/dt):
		await _step(1)
		if bridge._supported(actor):
			touches+=1
			bound=bound and absf(bridge.deck_body.to_local(actor.global_position).x)<float(bridge.span)*.5
	_check(touches>8 and bound and actor.strike_count==count and not _seen(actor) and hero.health==3,
		"8-3: Obsidionte permanece sobre su tablero con rescate inferior protegido (%d contactos reales)" % touches)
