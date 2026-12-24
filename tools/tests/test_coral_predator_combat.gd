extends SceneTree
## V5 de los cuatro encuentros de ruta, con mando real y Salto/Brazada.
## No hace daño directo ni mueve enemigos, no cambia máscaras ni relojes.
## Se repone a Diego al acceso de cada banco y se aísla solo locomoción
## de fauna ordinaria; la ruta completa con fauna activa se prueba aparte.
const HUNTER:=preload("res://game/features/levels/coral/coral_predator.gd")
const CLEAN:=preload("res://tools/tests/audio_cleanup.gd")
var stage:CoralStage
var hero:DiegoPlayer
var game:Node2D
var dt:=1.0/60.0
var checks:=0
var failures:=0
var scratch:=""
var progress:LevelProgress


func _initialize()->void:
	_run.call_deferred()


func _check(ok:bool,label:String)->bool:
	checks+=1
	failures+=int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO",label])
	return ok


func _tick()->void:
	await physics_frame


func _center()->Vector2:
	return hero.global_position-HUNTER.CENTER


func _drive(point:Vector2,speed:float=1.0)->void:
	hero.controls.set_virtual_swim_direction(((point-_center())/40.0).limit_length()*speed)


func _run()->void:
	root.size=Vector2i(640,360) if OS.has_environment("SUPER_DIEGO_CORAL_PREDATOR_COMPACT") else Vector2i(1280,720)
	root.content_scale_size=root.size
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):Engine.physics_ticks_per_second=int(arg.trim_prefix("--ticks="))
	dt=1.0/float(Engine.physics_ticks_per_second)
	scratch="user://predator-v5-combat-%d" % OS.get_process_id()
	progress=LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes",false)
	for fixture in [[1,"sword"],[2,"eel"],[2,"jelly"],[3,"shark"]]:
		var hunter:=await _open(int(fixture[0]),str(fixture[1]))
		if is_instance_valid(hunter):
			await _combat(hunter)
		await _close_room()
	var hunting_shark:=await _open(3,"shark")
	await _sustained(hunting_shark)
	await _close_room()
	var jelly:=await _open(2,"jelly")
	await _defended(jelly)
	await _close_room()
	for escape in [false,true]:
		var rearming_shark:=await _open(3,"shark")
		await _shark_rearm(rearming_shark,escape)
		await _close_room()
	var shark:=await _open(3,"shark")
	await _reef(shark)
	await _close_room()
	for suffix in ["",".bak",".tmp",".collection",".collection.bak",".collection.tmp"]:
		DirAccess.remove_absolute(scratch+suffix)
	await CLEAN.flush(self)
	print("CORAL · DEPREDADORES COMBATE V5: %d comprobaciones, %d fallos" % [checks,failures])
	quit(int(failures>0))


func _open(phase:int,kind:String)->HUNTER:
	game=(load(ForestAdventureCatalog.scene_for("world_02_level_%02d"%phase,progress)) as PackedScene).instantiate()
	game.collection_progress=CollectionProgress.new(scratch+".collection")
	root.add_child(game)
	current_scene=game
	stage=game.stage
	hero=game.player
	for i in 8:
		await _tick()
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
	for hunter in stage.hunters:
		if hunter.kind==kind:
			return hunter
	_check(false,"plaza "+kind+" en escena real")
	return null


func _close_room()->void:
	hero.controls.clear_virtual()
	await CLEAN.retire_scene(self,game)


func _arrive(hunter:HUNTER,offset:Vector2)->Vector2:
	hero.respawn(hunter.home+offset+HUNTER.CENTER,3)
	hero.invulnerability=0.0
	for i in ceili(0.17/dt):
		await _tick()
	_check(hero.swim_water==hunter.water and hero.coral_combat_enabled and hero.health==3,
		hunter.kind+": llega al canal real con controles de nado")
	return hunter.home+offset


func _warn(hunter:HUNTER,at:Vector2)->bool:
	for i in ceili(7.0/dt):
		_drive(at)
		await _tick()
		if hunter.state=="warn":
			_check(absf(hunter.duration-float(HUNTER.TELL[hunter.kind])-.10)<.001, hunter.kind+": aviso V8 de 100ms en estado real")
			return true
		if hero.dead or hero.health<3:return false
	return false


func _pure_probe(hunter:HUNTER)->void:
	var before:=hunter.global_position
	var initial_state:=hunter.state
	var initial_life:=hunter.defeated
	var a:=before-Vector2(95,0)
	var b:=before+Vector2(95,0)
	var hit:=hunter.swim_attack_contact(hero,a,b,10.0)
	var miss:=hunter.swim_attack_contact(hero,a-Vector2(0,120),b-Vector2(0,120),10.0)
	_check(not hit.is_empty() and float(hit.get("distance",INF))<95.0 and miss.is_empty() 			and hunter.global_position==before and hunter.state==initial_state and hunter.defeated==initial_life,
		hunter.kind+": probe de forma y primer contacto, puro, no aura ni mutación")


func _combat(hunter:HUNTER)->void:
	var kind:=hunter.kind
	var start:=await _arrive(hunter,Vector2(-105,0) if kind!="shark" else Vector2(130,-65))
	_pure_probe(hunter)
	if not _check(await _warn(hunter,start),kind+": gesto de preparación natural"):return
	var tell0:=hunter.global_position
	var previous:=tell0
	var tell_travel:=0.0
	var max_speed:=0.0
	var committed:=false
	var fixed:=true
	var locked:=Vector2.ZERO
	var facing:=Vector2.ZERO
	var dodge_hold:=Vector2.INF
	var dodge:=Vector2(-0.45,-0.89) if kind=="eel" else (Vector2.UP if kind=="shark" else Vector2.DOWN)
	if kind=="eel":
		while hunter.state=="warn" and hunter.elapsed<hunter.duration-0.24:
			_drive(start)
			await _tick()
	if kind=="shark":
		# La cota inicial evita dirigir la primera pasada hacia la
		# roca; el objetivo de este ensayo es repeler y no quebrarla.
		while hunter.state=="warn":
			_drive(start)
			await _tick()
			tell_travel+=previous.distance_to(hunter.global_position)
			previous=hunter.global_position
	hero.controls.set_virtual_swim_direction(dodge)
	for i in ceili(5.0/dt):
		await _tick()
		if hunter.state=="warn":
			var dx:=hunter.global_position.distance_to(previous)
			tell_travel+=dx
			max_speed=maxf(max_speed,dx/dt)
		previous=hunter.global_position
		if hunter.state=="attack":
			if not committed:
				committed=true
				locked=hunter.target
				facing=hunter.direction
			else:
				fixed=fixed and locked==hunter.target and facing.is_equal_approx(hunter.direction)
		if hunter.state=="recover" or hunter.broken or hero.health<3:break
		if kind=="eel" and hunter.state=="attack" and hunter.elapsed>.18:
			hero.controls.set_virtual_swim_direction(dodge*.25)
		elif kind=="shark" and hunter.state=="attack" and hunter.elapsed>0.64:
			if not dodge_hold.is_finite():
				dodge_hold=_center()
			_drive(dodge_hold)
	_check(committed and fixed and hunter.state=="recover" and hero.health==3 and not hunter.broken,
		kind+": esquiva por profundidad, rumbo fijo desde emisión y ningún daño")
	if kind=="sword":
		_check(tell_travel>35.0 and max_speed>float(hunter.PATROL[kind])*1.6,kind+": sigue físicamente a Diego durante preparación %.1f px, velocidad %.1f" % [tell_travel,max_speed])
	elif kind=="eel":
		_check(hunter.global_position.distance_to(hunter.home)<=38.5,
			kind+": permanece unido al hueco mientras muerde")
	elif kind=="jelly":
		_check(hunter.global_position.distance_to(hunter.home)<57.0,
			kind+": campana conserva boca propia y no ocupa la salida vecina")
	if hero.health<3 or hunter.broken:return
	var fired:=false
	var aim:=Vector2.ZERO
	var result:= &""
	var serial:=hero.swim_combat_serial
	for i in ceili(3.2/dt):
		var gap:=hunter.global_position-_center()
		var front:=(-gap).normalized().dot(hunter.direction)>.45
		var goal:=hunter.global_position
		if kind in ["sword","shark"] and front:
			var tangent:=hunter.direction.orthogonal()
			if tangent.dot(-gap)<0:tangent=-tangent
			goal+=tangent*100.0-hunter.direction*15.0
		_drive(goal)
		if not fired and gap.length()<118.0 and hunter.state=="recover" and (kind not in ["sword","shark"] or not front):
			aim=gap.normalized()
			hero.controls.set_virtual_swim_direction(aim)
			hero.controls.set_virtual_action(&"jump",true)
			fired=true
		await _tick()
		if fired:
			hero.controls.set_virtual_action(&"jump",false)
			if hero.swim_combat_outcome!=&"":
				result=hero.swim_combat_outcome
				break
		if hero.health<3 or hunter.broken:break
	var expected:= &"repelled" if kind=="shark" else &"defeated"
	print("COMBATE ",kind," resultado=",result," aim=",aim," salud=",hero.health," origen=",hunter.home," actor=",hunter.global_position)
	_check(fired and hero.swim_combat_serial==serial+1 and result==expected and hero.health==3,
		kind+": Salto/Brazada real al flanco en recuperación "+str(expected))
	if kind=="shark":
		_check(not hunter.defeated and not hunter.broken and hunter._repel_time>0.0,
			"shark: repelido, no eliminado ni roca abierta")
	else:
		_check(hunter.defeated and not hunter.broken,
			kind+": derrota única en ventana física")


func _sustained(hunter:HUNTER)->void:
	var start:=await _arrive(hunter,Vector2(170,-45))
	if not _check(await _warn(hunter,start),"shark: adquiere a Diego en la zanja antes de preparar"):return
	var before:=hunter.global_position
	var h0:=_center()
	var last:=before
	var distance:=0.0
	var max_speed:=0.0
	var visible_seconds:=0.0
	hero.controls.set_virtual_swim_direction(Vector2.UP)
	for i in ceili(0.60/dt):
		await _tick()
		if hunter.state!="warn" or hero.health<3:break
		if hunter.seen:
			distance+=maxf(0.0,last.y-hunter.global_position.y)
			max_speed=maxf(max_speed,(last.y-hunter.global_position.y)/dt)
			visible_seconds+=dt
		last=hunter.global_position
	print("TIBURON caza TELL ",distance," velo=",max_speed," hero=",h0.y-_center().y," vista=",visible_seconds)
	_check(distance>22.0 and max_speed>140.0 and h0.y-_center().y>60.0 and visible_seconds>0.20 and hero.health==3,
		"shark: persigue físicamente hacia arriba durante preparación, no solo gira")
	var lost:=false
	var stable:=true
	var remembered:=Vector2.ZERO
	var attack_when_lost:=-1
	var left_water:=false
	for i in ceili(4.0/dt):
		await _tick()
		if not hunter.seen and (hero.swim_water!=hunter.water or _center().y<=hunter.water.play_surface_y(_center().x)+46.0):
			if not lost:
				lost=true
				remembered=hunter.last_seen
				attack_when_lost=hunter.strike_count
			stable=stable and hunter.last_seen==remembered and hunter.strike_count==attack_when_lost
		if hero.swim_water!=hunter.water:
			left_water=true
			break
		# La brazada neutra permite la salida habitual al llegar arriba.
		if i==roundi(2.6/dt):
			hero.controls.set_virtual_swim_direction(Vector2.ZERO)
			hero.controls.set_virtual_action(&"jump",true)
		if i==roundi(3.0/dt):
			hero.controls.set_virtual_action(&"jump",false)
		if hero.health<3:break
	hero.controls.clear_virtual()
	_check(lost and stable and not hunter.seen and hero.health==3,
		"shark: subir al límite de agua pierde visión real, sin nuevo golpe (salida completa %s)" % str(left_water))


func _defended(hunter:HUNTER)->void:
	var start:=await _arrive(hunter,Vector2(-102,0))
	if not _check(await _warn(hunter,start),"medusa: prepara campana"):return
	var aim:=_center().direction_to(hunter.global_position)
	hero.controls.set_virtual_swim_direction(aim)
	hero.controls.set_virtual_action(&"jump",true)
	for i in ceili(.55/dt):
		await _tick()
		hero.controls.set_virtual_action(&"jump",false)
		if hero.swim_combat_outcome!=&"":break
	_check(hero.swim_combat_outcome==&"blocked" and not hunter.defeated and not hunter.broken and hero.health==3,
		"medusa: contra la campana que se contrae, el golpe rebota sin derrotar ni daño anticipado")


func _shark_rearm(hunter:HUNTER,escape:bool)->void:
	var at:=await _arrive(hunter,Vector2(108,0))
	for i in ceili(7.0/dt):
		_drive(at)
		await _tick()
		if hero.health<3:break
	var label:="salida" if escape else "insistir"
	if not _check(hero.health==2 and hunter.state=="recover" and not hunter.broken,
			"shark "+label+": primer daño real de la carga"):return
	var since:=0.0
	var strike_time:=INF
	var previous:=hunter.global_position
	var travel:=0.0
	var initial_strikes:=hunter.strike_count
	var lost:=false
	for i in ceili(6.7/dt):
		since+=dt
		if escape:
			hero.controls.set_virtual_swim_direction(Vector2.UP)
		else:
			_drive(at)
		await _tick()
		if hunter.state=="recover" and hunter.seen:
			travel+=previous.distance_to(hunter.global_position)
		previous=hunter.global_position
		if hunter.strike_count>initial_strikes and not is_finite(strike_time):
			strike_time=since
		if hero.swim_water!=hunter.water or _center().y<hunter.water.play_surface_y(_center().x)+46.0:
			lost=true
		if hero.health<2 or hunter.broken or hero.dead:
			break
	hero.controls.clear_virtual()
	print("REARME shark ",label," hp=",hero.health," t=",since," próximo=",strike_time," locomoción=",travel," pierde vista=",lost)
	if escape:
		_check(hero.health==2 and lost and hunter.strike_count==initial_strikes and not hunter.broken,
			"shark salida: nadar normalmente conserva el corazón restante sin segundo golpe")
	else:
		_check(hero.health==1 and strike_time>=3.55 and since>=3.55 and not hunter.broken,
			"shark insistir: si permanece expuesto puede recibir segundo daño, pero no antes de la ventana")
		_check(travel>30.0,"shark: durante el rearme posterior al impacto continúa locomoción física (%.1f px)"%travel)


func _reef(hunter:HUNTER)->void:
	var past:=hunter.reef+(hunter.reef-hunter.home).normalized()*81.0
	var start:=await _arrive(hunter,past-hunter.home)
	if not _check(await _warn(hunter,start),"arrecife: atraer al tiburón por el agua real"):return
	var broken_before:=hunter.broken
	var active:=false
	for i in ceili(5.0/dt):
		_drive(start)
		await _tick()
		active=active or hunter.state=="attack"
		if hunter.broken or hero.health<3:break
	_check(not broken_before and active and hunter.broken and not hunter.defeated and hero.health==3,
		"arrecife: la carga física todavía rompe la roca sin ataque de Diego")
