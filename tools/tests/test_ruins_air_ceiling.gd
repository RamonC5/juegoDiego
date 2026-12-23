extends "res://tools/tests/test_ruins_tactical_routes.gd"
## V7: escenas reales, salto normal y componente X del perseguidor.
## No altera la cota, reloj, posición o ataque de la criatura.

func _run() -> void:
	root.size = Vector2i(640, 360) if OS.has_environment("SUPER_DIEGO_RUINS_AIR_COMPACT") else Vector2i(1280,720)
	root.content_scale_size = root.size
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			Engine.physics_ticks_per_second = int(arg.trim_prefix("--ticks="))
	var scratch := "user://ruins-air-v7-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	for phase in [1,2,3]:
		await _open(progress,scratch,phase)
		var fixtures := [[9,140.0]] if phase==1 else ([[6,140.0],[5,-135.0]] if phase==2 else [[12,140.0]])
		for sample in fixtures:
			await _jump_trial(stage.enemies[int(sample[0])] as BiomeEnemy,float(sample[1]),phase)
		if phase==2:
			await _dive_trial(stage.enemies[5])
		await _reach_trial(stage.enemies[9 if phase==1 else (6 if phase==2 else 12)],phase)
		await _close_room()
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch+suffix)
	await CLEAN.flush(self)
	print("RUINAS V7 · COTA FÍSICA: %d comprobaciones, %d fallos"%[checks,failures])
	quit(0 if failures==0 else 1)


func _jump_trial(actor:BiomeEnemy, offset:float, phase:int)->void:
	await _isolated_start(actor,offset)
	if phase==1 and actor.kind=="tablizo" and actor._home.y>400.0:
		hero.respawn(Vector2(actor._home.x+offset,520.0),3)
		hero.invulnerability=0.0
		await _step(6)
	if phase==3 and actor.kind=="tablizo":
		# Recepción fija histórica del guardia 3-3, no su losa móvil.
		var landing := Vector2(39502,615)
		hero.respawn(landing,3)
		hero.invulnerability=0.0
		offset=signf(landing.x-actor._home.x)*140.0
		await _step(6)
	var dt:=1.0/float(Engine.physics_ticks_per_second)
	var name := "%d:%d %s"%[phase,actor.spawn_index,str(actor.design.name)]
	for i in ceili(2.5/dt):
		if actor.get("ruins_seen") and hero.is_on_floor(): break
		await _step(1)
		if hero.dead or hero.health<3: break
	if not _check(str(actor.design.habitat)=="air" and actor.get("ruins_seen") and hero.is_on_floor() and hero.health==3,name+": avistamiento natural con Diego en apoyo real"):return
	var start := actor.position
	var ceiling_value:Variant = actor.get("_ruins_air_ceiling_y")
	var ceiling:=float(ceiling_value) if ceiling_value!=null else start.y
	var initial_y:=hero.position.y
	var minimum_hero_y:=initial_y
	var min_y:=start.y
	var upward:=0.0
	var seen_seconds:=0.0
	var movement_x:=0.0
	var prior:=start
	hero.controls.set_virtual_axis(signf(offset))
	hero.controls.set_virtual_action(&"jump",true)
	for i in ceili(0.67/dt):
		if i==roundi(0.24/dt):hero.controls.set_virtual_action(&"jump",false)
		await _step(1)
		if not is_instance_valid(actor) or hero.dead:break
		minimum_hero_y=minf(minimum_hero_y,hero.position.y)
		min_y=minf(min_y,actor.position.y)
		if actor.get("ruins_seen"):
			seen_seconds+=dt
			movement_x+=absf(actor.position.x-prior.x)
			if actor.action in [BiomeEnemy.Action.ROAM,BiomeEnemy.Action.TELL,BiomeEnemy.Action.STRIKE]:
				upward+=maxf(0.0,prior.y-actor.position.y)
		prior=actor.position
	hero.controls.clear_virtual()
	_check(initial_y-minimum_hero_y>40.0 and seen_seconds>=0.15,name+": salto de %.2fpx, avistamiento %.3fs"%[initial_y-minimum_hero_y,seen_seconds])
	_check(min_y>=ceiling-1.2 and upward<=1.2,name+": no asciende al saltar Diego; cota %.2f mín %.2f ascenso %.2f"%[ceiling,min_y,upward])
	_check(movement_x>10.0,name+": sigue moviéndose lateralmente %.2fpx con la cota limitada"%movement_x)


func _dive_trial(actor:BiomeEnemy)->void:
	await _isolated_start(actor,-90.0)
	if not _check(await _wait_tell(actor),"3-2 Briznón prepara otro picado real"):return
	var dt:=1.0/float(Engine.physics_ticks_per_second)
	var ceiling_value:Variant=actor.get("_ruins_air_ceiling_y")
	var ceiling:=float(ceiling_value) if ceiling_value!=null else actor.position.y
	var min_y:=actor.position.y
	var strike_min:=INF
	var strike_up:=0.0
	var previous:=actor.position
	var strike_samples:=0
	var strike_x:=0.0
	var actual_descent:=0.0
	var saw_recovery:=false
	for i in ceili(2.8/dt):
		await _step(1)
		if not is_instance_valid(actor) or hero.dead:break
		min_y=minf(min_y,actor.position.y)
		if actor.action==BiomeEnemy.Action.STRIKE:
			strike_samples+=1
			strike_min=minf(strike_min,actor.position.y)
			strike_up+=maxf(0.0,previous.y-actor.position.y)
			strike_x+=absf(actor.position.x-previous.x)
			actual_descent+=maxf(0.0,actor.position.y-previous.y)
		elif strike_samples>0 and actor.action==BiomeEnemy.Action.RECOVER:
			saw_recovery=true
		previous=actor.position
		if saw_recovery and actor.action!=BiomeEnemy.Action.RECOVER:break
	_check(strike_samples>=ceili(0.25/dt) and strike_x>35.0 and actual_descent>2.0 and saw_recovery,"3-2: picado comprometido y recuperación, %d muestras, X %.2fpx, descenso %.2fpx"%[strike_samples,strike_x,actual_descent])
	_check(strike_up<=1.2 and min_y>=ceiling-1.2,"3-2: picado no se eleva, tampoco recuperación sobre techo %.2f; ascenso %.2fpx mínimo %.2f"%[ceiling,strike_up,min_y])


func _reach_trial(actor:BiomeEnemy,phase:int)->void:
	await _isolated_start(actor,140.0)
	if phase==1 and actor._home.y>400.0:
		hero.respawn(Vector2(actor._home.x+140.0,520.0),3)
		hero.invulnerability=0.0
		await _step(6)
	if phase==3:
		hero.respawn(Vector2(39502,615),3)
		hero.invulnerability=0.0
		await _step(6)
	var dt:=1.0/float(Engine.physics_ticks_per_second)
	var initial_gap:=INF
	var gap:=INF
	var start_floor:=0.0
	for i in ceili(1.6/dt):
		await _step(1)
		if not actor.active or hero.dead or hero.health<3:break
		if actor.get("ruins_seen") and hero.is_on_floor():
			start_floor=hero.position.y
			gap=start_floor-(actor.position.y-actor._stomp_height)
			if not is_finite(initial_gap):initial_gap=gap
			if gap<185.0 and absf(hero.position.x-actor.position.x)<210.0:break
	if not _check(actor.active and hero.health==3 and is_finite(gap) and gap<185.0 and gap>15.0,
		"3-%d Tablizo: cabeza alcanzable por doble salto desde apoyo fijo real (inicial %.2fpx, actual %.2fpx)"%[phase,initial_gap,gap]):return
	var highest:=hero.position.y
	var closest_above:=INF
	var crosses_top:=false
	var touched:=false
	hero.controls.set_virtual_action(&"jump",true)
	for i in ceili(1.35/dt):
		if i==roundi(0.25/dt):hero.controls.set_virtual_action(&"jump",false)
		if i==roundi(0.30/dt):hero.controls.set_virtual_action(&"jump",true)
		if i==roundi(0.56/dt):hero.controls.set_virtual_action(&"jump",false)
		if not is_instance_valid(actor) or not actor.active:
			touched=true
			break
		if hero.dead:break
		var top:=actor.position.y-actor._stomp_height
		if hero.position.y<top-12.0:
			crosses_top=true
			hero.controls.set_virtual_axis(clampf((actor.position.x-hero.position.x)/45.0,-1.0,1.0))
			closest_above=minf(closest_above,absf(actor.position.x-hero.position.x))
		elif crosses_top:
			hero.controls.set_virtual_axis(clampf((actor.position.x-hero.position.x)/45.0,-1.0,1.0))
		elif absf(actor.position.x-hero.position.x)>95.0:
			# Acercarse durante la primera subida sin chocar por el lado.
			hero.controls.set_virtual_axis(clampf((actor.position.x-hero.position.x)/140.0,-0.65,0.65))
		else:
			hero.controls.set_virtual_axis(0.0)
		await _step(1)
		highest=minf(highest,hero.position.y)
	hero.controls.clear_virtual()
	_check(crosses_top and touched and hero.health==3,
		"3-%d Tablizo: doble salto físico alcanza su cabeza (altura %.2fpx, distancia horizontal %.2fpx, pisotón %s, vidas %d)"%[phase,start_floor-highest,closest_above,str(touched),hero.health])
