extends "res://tools/tests/test_coral_v9_fauna.gd"
## V9 reemplaza las X y el orden fijo de predadores del antiguo océano.
## Repite protección, pausa, ventanas alternas y roca desde los cuerpos
## efectivos de la escena. El recorrido completo con censo activo verifica
## las tres llaves, faroles y portón; aquí no se desplaza a la criatura.
const HUNTER:=preload("res://game/features/levels/coral/coral_predator.gd")
var stage:CoralStage
var hero:DiegoPlayer
var game:Node

func _center()->Vector2:
	return hero.global_position-HUNTER.CENTER

func _free(center:Vector2,w:CoralWater)->bool:
	if not is_instance_valid(w) or center.y<w.surface_y()+65.0 or center.y+49.0>w.floor_y_at(center.x)-3.0 or not w.covers_x(center.x-26.0) or not w.covers_x(center.x+26.0):
		return false
	var q:=PhysicsShapeQueryParameters2D.new()
	q.shape=hero.body_collision.shape
	q.transform=Transform2D(0.0,center+HUNTER.CENTER+hero.body_collision.position)
	q.collision_mask=1
	q.exclude=[hero.get_rid()]
	return stage.get_world_2d().direct_space_state.intersect_shape(q,1).is_empty()

func _isolate(h:Node=null)->void:
	for enemy in stage.enemies:
		enemy.active=false
		enemy.set_physics_process(false)
		enemy.collision_layer=0
		enemy._stomp.collision_layer=0
		enemy._contact.monitoring=false
	for predator in stage.hunters:
		if predator!=h:predator.defeated=true

func _drive(center:Vector2)->void:
	hero.controls.set_virtual_swim_direction(((center-_center())/40.0).limit_length())

func _arrive(at:Vector2,w:CoralWater)->bool:
	hero.respawn(at+HUNTER.CENTER,3)
	hero.invulnerability=0.0
	for i in ceili(rate*.18):
		_drive(at)
		await _ticks(1)
	return hero.swim_water==w and hero.health==3

func _until(h:Node,wanted:String,at:Vector2,seconds:float=7.0)->bool:
	for i in ceili(rate*seconds):
		_drive(at)
		await _ticks(1)
		if h.state==wanted:return true
		if hero.dead:break
	return false

func _shelters()->void:
	var total:=0
	var saw_attack:=false
	for nook:Vector2 in stage.shelters:
		var w:=stage.water_at(nook.x)
		_check(stage.sheltered(nook) and stage.enemies[0]._inside_sanctuary(nook+HUNTER.CENTER),"refugio protegido para ambas familias")
		if not _free(nook,w):continue
		total+=1
		var entered:=await _arrive(nook,w)
		var shielded:=true
		for i in ceili(rate*2.7):
			_drive(nook)
			await _ticks(1)
			shielded=shielded and stage.sheltered(_center()) and hero.health==3
			for hunter in stage.hunters:
				if hunter.water==w and hunter.state in ["warn","attack"]:
					saw_attack=true
		_check(entered and shielded,"refugio real, permanece nadando sin daño")
	_check(total==stage.shelters.size(),"todos los refugios admiten cápsula real")
	print("CORAL_V9_REFUGIOS fase=",stage.DEFINITION.level_number," utilizables=",total," ataque_observado=",saw_attack)
	hero.controls.clear_virtual()

func _sword_offscreen()->void:
	var sword
	var station:=Vector2.INF
	for h in stage.hunters:
		if h.kind!="sword":continue
		for side:float in [-1,1]:
			var at:Vector2=h.home+Vector2(side*150.0,0)
			if _free(at,h.water) and h._clear(h.home,at) and not stage.sheltered(at):
				sword=h
				station=at
				break
		if station.is_finite():break
	_check(is_instance_valid(sword),"espada tiene estación sin pared")
	if not is_instance_valid(sword):return
	# La pausa y el encuadre se verifican antes de cualquier daño.
	_isolate(sword)
	_check(await _arrive(station,sword.water),"espada y jugador dentro del mismo canal")
	var told:=await _until(sword,"warn",station)
	_check(told,"espada prepara en escena")
	if not told:return
	var time:float=sword.elapsed
	var at:Vector2=sword.global_position
	paused=true
	for i in 4:await process_frame
	_check(sword.elapsed==time and sword.global_position==at and hero.health==3,"pausa congela gesto y cuerpo")
	paused=false
	var released:=await _until(sword,"attack",station)
	_check(released,"estocada real fijada al soltar")
	if not released:return
	var camera:Camera2D=game._camera
	var old:=camera.offset
	camera.offset=Vector2(1800,0)
	var out:=false
	for i in ceili(rate*2.5):
		_drive(station)
		await _ticks(1)
		out=out or not sword._visible_at(sword.global_position)
		if sword.state=="recover":break
	camera.offset=old
	_check(out and sword.state=="recover" and hero.health==3,"ataque fuera del encuadre nunca daña")
	print("CORAL_V9_OFFSCREEN home=",sword.home," fuera=",out," vida=",hero.health)

func _alternation()->void:
	var eel
	var jelly
	for hunter in stage.hunters:
		if hunter.kind=="eel" and not is_instance_valid(eel):eel=hunter
		if hunter.kind=="jelly" and not is_instance_valid(jelly):jelly=hunter
	_check(is_instance_valid(eel) and is_instance_valid(jelly),"morena y medusa presentes")
	if not is_instance_valid(eel) or not is_instance_valid(jelly):return
	var both:=false
	var e:=0
	var j:=0
	for i in ceili(rate*5.2):
		await _ticks(1)
		both=both or (eel._in_window() and jelly._in_window())
		e+=int(eel._in_window())
		j+=int(jelly._in_window())
	_check(not both and e>0 and j>0,"ventanas naturales alternan, sin modificar relojes")
	print("CORAL_V9_VENTANAS morena=",e," medusa=",j," solapa=",both)

func _reef()->void:
	var shark
	var station:=Vector2.INF
	var visible_station:=Vector2.INF
	var escape:=Vector2.INF
	for h in stage.hunters:
		if h.kind!="shark" or not h.reef.is_finite():continue
		var heading:Vector2=(h.reef-h.home).normalized()
		var beyond:Vector2=h.reef+heading*81.0
		var near:Vector2=h.home+heading*165.0
		for side:float in [-1,1]:
			var dodge:=beyond+Vector2(0,side*152.0)
			if _free(near,h.water) and _free(beyond,h.water) and _free(dodge,h.water) and h._clear(h.home,beyond) and h._clear(beyond,dodge) and not stage.sheltered(beyond):
				shark=h
				station=beyond
				visible_station=near
				escape=dodge
				break
		if station.is_finite():break
	_check(is_instance_valid(shark),"tiburón con formación rompible y carril libre detrás")
	if not is_instance_valid(shark):return
	_isolate(shark)
	# En compacto no puede adquirir inicialmente desde el extremo
	# opuesto de la roca. Acercarse en pantalla y atraerlo de verdad.
	_check(await _arrive(visible_station,shark.water),"reclamo visible de zanja accesible con brazada real")
	var told:=await _until(shark,"warn",visible_station)
	_check(told,"tiburón adquiere al jugador por visión real")
	var strike:=false
	if told:
		for i in ceili(rate*5.0):
			_drive(escape if strike else station)
			await _ticks(1)
			strike=strike or shark.state=="attack"
			if shark.broken or hero.health<3:break
	_check(strike and shark.broken and not shark.defeated and hero.health==3,"estocada de tiburón rompe arrecife, sin golpe gratuito")
	print("CORAL_V9_ARRECIFE home=",shark.home," reef=",shark.reef," estación=",station," ataque=",strike," rompe=",shark.broken," vida=",hero.health)

func _current_roundtrip()->void:
	var medium:CoralWater
	var left:=Vector2.INF
	var right:=Vector2.INF
	for w:CoralWater in stage.dive_waters:
		if w.sealed or absf(w.deep_current)<10.0:continue
		var x:=w.global_position.x+w.width*.5
		var y:=minf(w.floor_y_at(x-126.0),w.floor_y_at(x+126.0))-120.0
		var a:=Vector2(x-120,y)
		var b:=Vector2(x+120,y)
		if _free(a,w) and _free(b,w) and stage._combat_clear(a,b):
			medium=w
			left=a
			right=b
			break
	_check(is_instance_valid(medium),"canal de corriente real con dos estaciones libres")
	if not is_instance_valid(medium):return
	_isolate()
	_check(await _arrive(left,medium),"entra al canal")
	var adverse:=false
	for target:Vector2 in [right,left]:
		var reached:=false
		for i in ceili(rate*3.0):
			var heading:=signf(target.x-_center().x)
			adverse=adverse or medium.current_at(_center().y,_center().x)*heading<-5.0
			_drive(target)
			await _ticks(1)
			if _center().distance_to(target)<22.0:
				reached=true
				break
		_check(reached and hero.swim_water==medium and hero.health==3,"ida y vuelta de corriente, cápsula nadada")
	_check(adverse,"se atraviesa también contracorriente")
	hero.controls.clear_virtual()

func _run()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fps="):rate=float(arg.trim_prefix("--fps="))
	Engine.physics_ticks_per_second=int(rate)
	root.size=Vector2i(640,360) if OS.get_cmdline_user_args().has("--compacto") else Vector2i(1280,720)
	root.content_scale_size=root.size
	var scratch:="user://coral-v9-predator-contract-%d"%Time.get_ticks_usec()
	for phase in [1,2,3]:
		game=(load(ForestAdventureCatalog.scene_for("world_02_level_%02d"%phase,LevelProgress.new(scratch+".p"))) as PackedScene).instantiate()
		game.collection_progress=CollectionProgress.new(scratch+".c")
		root.add_child(game)
		current_scene=game
		await _ticks(4)
		stage=game.stage
		hero=game.player
		# Refugios se prueban con predadores reales activos y sin tocar
		# sus temporizadores; el censo ordinario conserva sus plazas,
		# pero se aísla para medir sólo la seguridad de las dos familias.
		for e in stage.enemies:
			e.set_physics_process(false)
			e.collision_layer=0
			e._contact.monitoring=false
		await _shelters()
		if phase==1:await _sword_offscreen()
		if phase==2:await _alternation()
		if phase==3:await _reef()
		await _current_roundtrip()
		await CLEANUP.retire_scene(self,game)
	await CLEANUP.flush(self)
	print("CORAL V9 PREDATOR CONTRACT: %d comprobaciones, %d fallos · %.0f"%[checks,failures,rate])
	quit(int(failures>0 or checks==0))
