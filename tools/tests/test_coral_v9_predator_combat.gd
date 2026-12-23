extends "res://tools/tests/test_coral_predator_combat.gd"
## Repite los contratos V5 de cuatro especies (incluido repeler tiburón,
## defender medusa, rearme y romper roca), eligiendo sólo estaciones
## físicamente navegables en los nuevos recorridos V9.
var bank_mode:=&"combat"
var sustained_offsets:Dictionary={}

func _free(center:Vector2,w:CoralWater)->bool:
	if not w.covers_x(center.x-24.0) or not w.covers_x(center.x+24.0) or center.y<w.surface_y()+65.0 or center.y+49.0>w.floor_y_at(center.x)-3.0:
		return false
	var q:=PhysicsShapeQueryParameters2D.new()
	q.shape=hero.body_collision.shape
	q.transform=Transform2D(0.0,center+HUNTER.CENTER+hero.body_collision.position)
	q.collision_mask=1
	q.exclude=[hero.get_rid()]
	return stage.get_world_2d().direct_space_state.intersect_shape(q,1).is_empty()

func _fit(h:HUNTER,at:Vector2,face:Vector2)->bool:
	return h._pose_fits(at,face) and h._domain(at,face).distance_to(at)<3.0

# Para la caza vertical de un tiburón, elegir el lado con columna
# libre en vez de pedir que salga de una garganta contra su pared.
func _sustain_score(h:HUNTER)->float:
	var best:=-INF
	for side:float in [1.0,-1.0]:
		var offset:=Vector2(side*204.0,-55.0)
		var start:=h.home+offset
		if not _free(start,h.water) or not _free(start+Vector2(0,-205.0),h.water) or not stage._combat_clear(h.home,start) or not stage._combat_clear(start,start+Vector2(0,-205.0)) or stage.sheltered(start):
			continue
		var room:=true
		for fraction:float in [.2,.4,.6,.8,1.0]:
			var shift:=Vector2(side*70.0,-160.0)*fraction
			room=room and _fit(h,h.home+shift,shift.normalized())
		if not room:continue
		var lateral:=h.limits.y-h.home.x if side>0.0 else h.home.x-h.limits.x
		var value:=h.home.y-h.water.surface_y()+lateral*.85
		if value>best:
			best=value
			sustained_offsets[h.get_instance_id()]=offset
	return best


func _fixture_score(h:HUNTER)->float:
	if bank_mode==&"sustained":
		return _sustain_score(h)
	var offset:=Vector2(-105,0)
	var escape:=Vector2.ZERO
	var actor_move:=Vector2.ZERO
	match bank_mode:
		&"combat":
			if h.kind=="shark":
				offset=Vector2(130,-65)
				escape=Vector2(0,-158)
				actor_move=Vector2(35,-90)
			elif h.kind=="sword":
				escape=Vector2(0,150)
				actor_move=Vector2(-72,85)
			elif h.kind=="eel":escape=Vector2(-46,-100)
			else:escape=Vector2(0,140)
		&"sustained":
			offset=Vector2(170,-45)
			escape=Vector2(0,-205)
			actor_move=Vector2(45,-128)
		&"rearm":
			offset=Vector2(108,0)
		&"defence":
			offset=Vector2(-102,0)
		&"reef":
			var heading:Vector2=(h.reef-h.home).normalized()
			offset=heading*165.0
			var far:Vector2=h.reef+heading*81.0
			if not _free(far,h.water) or not stage._combat_clear(h.home,far):return -INF
			if not _free(far+Vector2(0,-152.0),h.water) and not _free(far+Vector2(0,152.0),h.water):return -INF
	var start:=h.home+offset
	if not _free(start,h.water) or not stage._combat_clear(h.home,start) or stage.sheltered(start):
		return -INF
	if not escape.is_zero_approx() and (not _free(start+escape,h.water) or not stage._combat_clear(start,start+escape)):
		return -INF
	if not actor_move.is_zero_approx() and not _fit(h,h.home+actor_move,actor_move.normalized()):
		return -INF
	return 100.0 if bank_mode in [&"reef",&"rearm",&"defence"] or h.kind in ["eel","jelly"] else minf(h.home.y-h.water.surface_y(),h.water.floor_y_at(h.home.x)-h.home.y)

func _open(phase:int,kind:String)->HUNTER:
	game=(load(ForestAdventureCatalog.scene_for("world_02_level_%02d"%phase,progress)) as PackedScene).instantiate()
	game.collection_progress=CollectionProgress.new(scratch+".collection")
	root.add_child(game)
	current_scene=game
	stage=game.stage
	hero=game.player
	for i in 8:
		await _tick()
	var selected:HUNTER
	var score:=-INF
	for h in stage.hunters:
		if h.kind!=kind:continue
		var candidate:=_fixture_score(h)
		if candidate>score:
			score=candidate
			selected=h
	if not is_instance_valid(selected):
		_check(false,"plaza "+kind+" con acceso y salida físicos V9 para "+str(bank_mode))
		return null
	for e in stage.enemies:
		e.set_physics_process(false)
		e.active=false
		e.collision_layer=0
		e._contact.monitoring=false
	for h in stage.hunters:
		if h!=selected:h.defeated=true
	print("PREDATOR_V9_FIXTURE ",bank_mode," ",kind," home=",selected.home," limites=",selected.limits)
	return selected

func _sustained(hunter:HUNTER)->void:
	var start:=await _arrive(hunter,sustained_offsets.get(hunter.get_instance_id(),Vector2(204.0,-55.0)))
	if not _check(await _warn(hunter,start),"shark: adquiere a Diego en la zanja antes de preparar"):return
	var before:=hunter.global_position
	var h0:=_center()
	var last:=before
	var distance:=0.0
	var max_speed:=0.0
	var vertical_peak:=0.0
	var visible_seconds:=0.0
	hero.controls.set_virtual_swim_direction(Vector2.UP)
	for i in ceili(0.60/dt):
		await _tick()
		if hunter.state!="warn" or hero.health<3:break
		if hunter.seen:
			distance+=maxf(0.0,last.y-hunter.global_position.y)
			# En la ensenada V9 el perseguidor cambia también X. Medir su
			# velocidad física vectorial y, por separado, la subida Y.
			# No confundir componente vertical con velocidad de caza.
			vertical_peak=maxf(vertical_peak,(last.y-hunter.global_position.y)/dt)
			max_speed=maxf(max_speed,last.distance_to(hunter.global_position)/dt)
			visible_seconds+=dt
		last=hunter.global_position
	print("TIBURON V9 caza TELL ",distance," velo=",max_speed," vertical=",vertical_peak," hero=",h0.y-_center().y," vista=",visible_seconds)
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


# Prueba el mismo desenlace V5, ahora adquiere al depredador dentro de
# cámara compacta antes de cebar la carga hacia su formación.
func _reef(hunter:HUNTER)->void:
	var heading:Vector2=(hunter.reef-hunter.home).normalized()
	var past:Vector2=hunter.reef+heading*81.0
	var near:Vector2=await _arrive(hunter,heading*165.0)
	var escape:=past+Vector2(0,-152.0)
	if not _free(escape,hunter.water):
		escape=past+Vector2(0,152.0)
	if not _check(await _warn(hunter,near),"arrecife: atraer al tiburón por el agua real y visible"):return
	var broken_before:=hunter.broken
	var active:=false
	for i in ceili(5.0/dt):
		_drive(escape if active else past)
		await _tick()
		active=active or hunter.state=="attack"
		if hunter.broken or hero.health<3:break
	_check(not broken_before and active and hunter.broken and not hunter.defeated and hero.health==3,
		"arrecife: la carga física todavía rompe la roca sin ataque de Diego")


func _run()->void:
	root.size=Vector2i(640,360) if OS.has_environment("SUPER_DIEGO_CORAL_PREDATOR_COMPACT") else Vector2i(1280,720)
	root.content_scale_size=root.size
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):Engine.physics_ticks_per_second=int(arg.trim_prefix("--ticks="))
	dt=1.0/float(Engine.physics_ticks_per_second)
	scratch="user://predator-v9-combat-%d" % OS.get_process_id()
	progress=LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes",false)
	if OS.get_cmdline_user_args().has("--reef"):
		bank_mode=&"reef"
		var focused:=await _open(3,"shark")
		if is_instance_valid(focused):await _reef(focused)
		await _close_room()
		await CLEAN.flush(self)
		print("CORAL V9 REEF: %d comprobaciones, %d fallos" % [checks,failures])
		quit(int(failures>0 or checks==0))
		return
	bank_mode=&"combat"
	for fixture in [[1,"sword"],[2,"eel"],[2,"jelly"],[3,"shark"]]:
		var hunter:=await _open(int(fixture[0]),str(fixture[1]))
		if is_instance_valid(hunter):
			await _combat(hunter)
		await _close_room()
	bank_mode=&"sustained"
	var hunting_shark:=await _open(3,"shark")
	if is_instance_valid(hunting_shark):await _sustained(hunting_shark)
	await _close_room()
	bank_mode=&"defence"
	var jelly:=await _open(2,"jelly")
	if is_instance_valid(jelly):await _defended(jelly)
	await _close_room()
	bank_mode=&"rearm"
	for escape in [false,true]:
		var rearming_shark:=await _open(3,"shark")
		if is_instance_valid(rearming_shark):await _shark_rearm(rearming_shark,escape)
		await _close_room()
	bank_mode=&"reef"
	var shark:=await _open(3,"shark")
	if is_instance_valid(shark):await _reef(shark)
	await _close_room()
	for suffix in ["",".bak",".tmp",".collection",".collection.bak",".collection.tmp"]:
		DirAccess.remove_absolute(scratch+suffix)
	await CLEAN.flush(self)
	print("CORAL · DEPREDADORES COMBATE V9: %d comprobaciones, %d fallos" % [checks,failures])
	quit(int(failures>0 or checks==0))
