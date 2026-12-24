extends "res://tools/tests/test_coral_catalogue_combat.gd"
## V9 reemplaza las X de los corredores V8, no las aserciones de
## combate V5. Selecciona una plaza realmente libre del medio nuevo;
## los encuentros conservan su IA, colisión, estado y reloj.
var mode: StringName=&""
var vertical_axis:=Vector2.ZERO
var selected_ferry:ForestMovingPlatform

func _await_tell()->bool:
	var found:=await super._await_tell()
	if found:
		var old:=maxf(.58,float(actor.design.windup))
		if actor.encounter_role==&"practica": old=maxf(.90,old+.16)
		elif actor.encounter_role==&"cruce": old=maxf(.82,old+.07)
		_check(absf(actor.duration-old-.10)<.001, "%s: margen V8 acuático de 100ms en TELL real"%actor.kind)
		print("CORAL CARGA V8 ",actor.kind," V9=",old," V8=",actor.duration)
	return found


func _offset(spec:Array,a:BiomeEnemy)->Vector2:
	var side:float=Vector2(spec[3]).x
	var offset:=Vector2(side*maxf(a._half_width+55.0,95.0),0)
	match mode:
		&"offensive":
			offset=Vector2(side*(a._half_width+53.0),0)
			if a.kind in ["pinzamarea","erifaro"]:
				offset.y=-40.0 if a._height<80.0 else -44.0
		&"pursuit":
			if a.kind=="brincamar":offset.y=-90.0
			elif a.kind in ["pinzamarea","erifaro"]:offset.y=-38.0
			elif a.kind=="rayaleta":offset.y=-55.0
		&"defence":
			offset.x=side*maxf(a._half_width+54.0,94.0)
			if a.kind=="brincamar":offset.y=-90.0
			elif a.kind=="erifaro":offset.y=-38.0
			elif a.kind=="rayaleta":offset.y=-55.0
		&"vertical":
			offset.x=side*110.0
			offset.y=-92.0 if a.kind=="brincamar" else 45.0
	return offset

func _wet_free(w:CoralWater,foot:Vector2)->bool:
	return w.covers_x(foot.x-22.0) and w.covers_x(foot.x+22.0) and foot.y>=w.surface_y()+96.0 and foot.y<=w.floor_y_at(foot.x)-7.0 and _free(foot)

func _ferry(a:BiomeEnemy)->ForestMovingPlatform:
	var w:CoralWater=a.get("water")
	if not is_instance_valid(w):
		return null
	for ferry:ForestMovingPlatform in stage.moving_platforms:
		var first:=ferry.definition.start_position
		var second:=ferry.definition.end_position
		if absf(first.y-w.surface_y())<14.0 and absf(second.y-w.surface_y())<14.0 and \
				a._home.x > minf(first.x,second.x)+30.0 and a._home.x < maxf(first.x,second.x)-30.0:
			return ferry
	return null

func _valid_station(spec:Array,a:BiomeEnemy)->bool:
	var water:CoralWater=a.get("water")
	var habitat:String=stage.get_meta(&"coral_v9_enemy_habitats",{}).get(a.spawn_index,"")
	if mode==&"breach":
		if habitat!="rompiente":
			return false
		selected_ferry=_ferry(a)
		return is_instance_valid(selected_ferry)
	if mode in [&"land",&"roll"]:
		if habitat!="superficie" or a.is_flyer():
			return false
		var forward:=Vector2(spec[3]).x
		if mode==&"roll":
			var support_ray:=PhysicsRayQueryParameters2D.create(a.global_position-Vector2(0,12),a.global_position+Vector2(0,65),1)
			var support:=stage.get_world_2d().direct_space_state.intersect_ray(support_ray)
			if support.is_empty() or absf(Vector2(support.normal).x)<sin(deg_to_rad(10.0)) or signf(Vector2(support.normal).x)!=forward:
				return false
		var distances:Array=[90.0,82.0,100.0] if mode==&"roll" else [160.0,140.0,120.0,100.0]
		for distance:float in distances:
			var x:=a.global_position.x+forward*distance
			var ray:=PhysicsRayQueryParameters2D.create(Vector2(x,a.global_position.y-120.0),Vector2(x,a.global_position.y+100.0),1)
			var floor:=stage.get_world_2d().direct_space_state.intersect_ray(ray)
			if floor.is_empty():continue
			var foot:=Vector2(floor.position)-Vector2(0,2.0)
			if absf(foot.y-a.global_position.y)>67.0 or not _free(foot) or not a._clear(a._source(),foot-Vector2(0,49)):
				continue
			if stage.water_at(foot.x)==null:
				a.set_meta(&"v9_test_station",foot)
				return true
		return false
	if not is_instance_valid(water):
		return false
	if mode==&"entry":
		var side:=float(spec[3].x)
		var bank:=water.global_position.x if side>0.0 else water.global_position.x+water.width
		return habitat=="rompiente" and not water.sealed and absf(a._home.x-bank)>=246.0 and _free(Vector2(bank-side*55.0,596.0))
	if habitat!="buceo" or not water.sealed:
		return false
	if mode==&"patrol":
		for dx:float in [-990.0,990.0,-880.0,880.0,-770.0,770.0]:
			var foot:=a._source()+Vector2(dx,10.0)
			if _wet_free(water,foot):
				return true
		return false
	var foot:=a._source()+Vector2(0,49)+_offset(spec,a)
	if not _wet_free(water,foot) or not a._clear(a._source(),foot-Vector2(0,49)):
		return false
	if mode==&"pursuit":
		var direction:=Vector2(spec[3]).x
		var next:=foot+Vector2(direction*145.0,0.0)
		if not _wet_free(water,next) or not stage._combat_clear(foot-Vector2(0,49),next-Vector2(0,49)):
			return false
		if not a.is_flyer():
			var floor_ray:=PhysicsRayQueryParameters2D.create(a.global_position+Vector2(direction*74,-45),a.global_position+Vector2(direction*74,58),1)
			var floor:=stage.get_world_2d().direct_space_state.intersect_ray(floor_ray)
			if floor.is_empty() or Vector2(floor.normal).y>-.84:
				return false
	if mode==&"vertical":
		var next:=foot+vertical_axis*175.0
		return _wet_free(water,next) and stage._combat_clear(foot-Vector2(0,49),next-Vector2(0,49))
	return true

func _open(spec:Array,only_actor:=true)->bool:
	var path:=ForestAdventureCatalog.scene_for("world_02_level_%02d"%spec[0],LevelProgress.new(scratch+".p"))
	m=(load(path) as PackedScene).instantiate()
	m.collection_progress=CollectionProgress.new(scratch+".c")
	root.add_child(m)
	current_scene=m
	stage=m.stage
	hero=m.player
	await _ticks(4)
	selected_ferry=null
	var want_giant:=bool(spec[2])
	var original:Vector2=spec[3]
	var sides: Array = [original.x] if mode==&"entry" else [original.x,-original.x]
	for side:float in sides:
		if is_instance_valid(actor):break
		spec[3]=Vector2(side,0)
		for a in stage.enemies:
			if a.kind!=spec[1] or (a._height>=100.0)!=want_giant:
				continue
			if mode not in [&"breach",&"entry"] and not a.entrance_ready:
				continue # no eliminar la aparición; se prueba otra plaza activa.
			actor=a
			if _valid_station(spec,a):
				break
			actor=null
	if not _check(is_instance_valid(actor),str(spec.slice(0,3))+" plaza V9 libre para "+str(mode)):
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

func _ground_case(phase:int,kind:String)->void:
	mode=&"land"
	var spec:=[phase,kind,false,Vector2.RIGHT]
	if not await _open(spec):
		await _close()
		return
	var station:Vector2=actor.get_meta(&"v9_test_station")
	hero.respawn(station)
	await _ticks(4)
	actor.set_physics_process(true)
	var seen:=false
	var preparing:=false
	var committed:=false
	var fixed:=true
	var picked:=Vector2.ZERO
	var distance:=0.0
	var last:=actor.global_position
	for i in ceili(rate*4.0):
		await _ticks(1)
		seen=seen or bool(actor.get("reactive_seen"))
		preparing=preparing or actor.action==BiomeEnemy.Action.TELL
		distance+=last.distance_to(actor.global_position)
		last=actor.global_position
		if actor.action==BiomeEnemy.Action.STRIKE:
			if not committed:
				committed=true
				picked=actor.aimed_at
				hero.controls.request_tap_jump()
			else:fixed=fixed and actor.aimed_at==picked
		if committed and actor.action==BiomeEnemy.Action.RECOVER:break
		if hero.dead:break
	_check(hero.swim_water==null and seen and preparing and committed and fixed and distance>20.0,kind+" · ve, persigue y ataca sobre suelo seco")
	_check(not hero.dead,kind+" · conserva salida/jump real")
	print("CORAL_V9_LAND ",phase," ",kind," home=",actor._home," station=",station," seen=",seen," tell=",preparing," strike=",committed," fijo=",fixed," path=",distance," corazones=",hero.health)
	await _close()

func _slope_roll()->void:
	mode=&"roll"
	if not await _open([2,"erifaro",false,Vector2.RIGHT]):
		await _close()
		return
	var station:Vector2=actor.get_meta(&"v9_test_station")
	hero.respawn(station)
	await _ticks(4)
	actor.set_physics_process(true)
	var rolled:=false
	var first:=Vector2.ZERO
	var travel:=0.0
	var physical:=true
	for i in ceili(rate*4.0):
		await _ticks(1)
		if actor.action==BiomeEnemy.Action.STRIKE and not is_zero_approx(float(actor.get("_roll_face"))):
			if not rolled:
				rolled=true
				first=actor.global_position
				hero.controls.request_tap_jump()
			travel=maxf(travel,absf(actor.global_position.x-first.x))
			var shape:=RectangleShape2D.new()
			var collider:=actor.get_child(0) as CollisionShape2D
			shape.size=(collider.shape as RectangleShape2D).size-Vector2(3.0,3.0)
			var query:=PhysicsShapeQueryParameters2D.new()
			query.shape=shape
			query.transform=collider.global_transform
			query.collision_mask=1
			query.exclude=[actor.get_rid()]
			physical=physical and stage.get_world_2d().direct_space_state.intersect_shape(query,1).is_empty()
		if rolled and actor.action==BiomeEnemy.Action.RECOVER:break
		if hero.dead:break
	_check(rolled and travel>3.0 and travel<82.0 and physical and not hero.dead,"Erifaro V9 · rodada comprometida por la pendiente, freno y apoyo reales")
	print("CORAL_V9_ROLL home=",actor._home," station=",station," roll=",rolled," distancia=",travel," físico=",physical," vida=",hero.health)
	await _close()


func _surface_case(phase:int)->void:
	mode=&"breach"
	if not await _open([phase,"brincamar",false,Vector2.RIGHT]):
		await _close()
		return
	var w:CoralWater=actor.get("water")
	var ferry:=selected_ferry
	# El transporte recorre su trayecto de verdad. Colocar sólo a Diego
	# en cubierta para aislar el encuentro, no fijar la IA ni reloj del pez.
	for i in ceili(rate*12.0):
		if absf(ferry.global_position.x-actor.global_position.x)<112.0:
			break
		await _ticks(1)
	hero.respawn(ferry.global_position-Vector2(0,2))
	actor.set_physics_process(true)
	var saw_deck:=false
	var tell:=false
	var strike:=false
	var recovery:=false
	var locked:=Vector2.ZERO
	var fixed:=true
	var peak:=INF
	var retreat_ticks:=0
	var returned:=false
	var defeated_before:=stage.defeated_enemies
	# En compacto la cámara puede ver al pez al regreso de la barca.
	# Medir un ciclo completo de ida y vuelta natural, no un corte
	# arbitrario a los siete segundos que deje el ataque a la mitad.
	for tick in ceili(rate*14.5):
		await _ticks(1)
		saw_deck=saw_deck or ferry.carries(hero)
		tell=tell or actor.action==BiomeEnemy.Action.TELL
		if actor.action==BiomeEnemy.Action.STRIKE:
			if not strike:
				strike=true
				locked=actor.aimed_at
				_input_jump()
				var side:=signf(hero.global_position.x-actor.global_position.x)
				if is_zero_approx(side):side=1.0
				hero.controls.set_virtual_axis(side)
				retreat_ticks=ceili(rate*.35)
			else:
				fixed=fixed and actor.aimed_at==locked
			peak=minf(peak,actor.global_position.y)
		if retreat_ticks>0:
			retreat_ticks-=1
			if retreat_ticks==0:hero.controls.set_virtual_axis(0.0)
		if strike and actor.action==BiomeEnemy.Action.RECOVER:
			recovery=true
			returned=returned or actor._source().y>w.surface_y()+5.0
			if returned:break
		if strike and not actor.active:
			break # derrota auténtica por recepción/ataque de Diego
		if hero.dead:break
	var stomp:=not actor.active and stage.defeated_enemies>defeated_before
	_check(saw_deck and tell and strike and fixed and peak<w.surface_y()-10.0 and (returned or stomp), "2-%d · Brincamar sale sobre cubierta real y regresa o es pisado"%phase)
	_check(not hero.dead,"2-%d · Diego puede esquivar con salto"%phase)
	print("CORAL_V9_BREACH ",phase," home=",actor._home," ferry=",ferry.definition.platform_id," agua=",w.surface_y()," apice=",peak," carried=",saw_deck," tell=",tell," strike=",strike," recovery=",recovery," vuelve=",returned," pisado=",stomp," health=",hero.health," fixed=",fixed)
	await _close()

func _sword_case()->void:
	var path:=ForestAdventureCatalog.scene_for("world_02_level_01",LevelProgress.new(scratch+".p"))
	m=(load(path) as PackedScene).instantiate()
	m.collection_progress=CollectionProgress.new(scratch+".c")
	root.add_child(m)
	current_scene=m
	stage=m.stage
	hero=m.player
	await _ticks(4)
	var sword
	var station:=Vector2.INF
	var retreat:=Vector2.INF
	for hunter in stage.hunters:
		if hunter.kind!="sword" or hunter.limits.y-hunter.limits.x<500.0:continue
		for side:float in [1.0,-1.0]:
			var foot:Vector2=hunter.home+Vector2(side*180.0,49)
			var next:Vector2=foot+Vector2(side*110,0)
			var escape:=next-Vector2(0,170)
			# Todas las estaciones se consultan en tierra/agua sólida real.
			var query:=PhysicsShapeQueryParameters2D.new()
			query.shape=hero.body_collision.shape
			query.collision_mask=1
			query.exclude=[hero.get_rid()]
			var clear:=true
			for at:Vector2 in [foot,next,escape]:
				query.transform=Transform2D(0.0,at+hero.body_collision.position)
				clear=clear and hunter.water.water_column_contains(at-Vector2(0,49),1.0) and stage.get_world_2d().direct_space_state.intersect_shape(query,1).is_empty()
			if clear and stage._combat_clear(hunter.home,next-Vector2(0,49)) and stage._combat_clear(next-Vector2(0,49),escape-Vector2(0,49)):
				sword=hunter
				station=foot
				retreat=next
				break
		if station.is_finite():break
	if not _check(is_instance_valid(sword),"espada V9 con corredor libre y escape vertical"):
		await _close()
		return
	for h in stage.hunters:
		if h!=sword:h.defeated=true
	for a in stage.enemies:
		a.active=false
		a.set_physics_process(false)
		a.collision_layer=0
		a._contact.monitoring=false
	hero.respawn(station)
	await _ticks(4)
	var told:=false
	var committed:=false
	var fixed:=true
	var target:=Vector2.ZERO
	var direction:=Vector2.ZERO
	var clear:=true
	var origin:Vector2=sword.global_position
	var advance:=0.0
	for tick in ceili(rate*5.0):
		var destination:=retreat-Vector2(0,170) if committed else (retreat if told else station)
		hero.controls.set_virtual_swim_direction(((destination-hero.global_position)/38.0).limit_length())
		await _ticks(1)
		told=told or sword.state=="warn"
		if sword.state=="attack":
			if not committed:
				committed=true
				target=sword.target
				direction=sword.direction
			else:
				fixed=fixed and sword.target.is_equal_approx(target) and sword.direction.is_equal_approx(direction)
		advance=maxf(advance,sword.global_position.distance_to(origin))
		clear=clear and sword._pose_fits(sword.global_position,sword.direction)
		if committed and sword.state=="recover":break
		if hero.dead:break
	_check(told and committed and fixed and advance>40.0 and clear,"espada V9 · caza y estocada real fijada al soltar, sin penetración")
	_check(hero.health==3 and not hero.dead,"espada V9 · esquiva física en otra profundidad")
	print("CORAL_V9_SWORD home=",origin," station=",station," avance=",advance," tell=",told," golpe=",committed," fijo=",fixed," claro=",clear," vida=",hero.health)
	await _close()

func _run()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fps="):rate=float(arg.trim_prefix("--fps="))
		if arg=="--compacto":compact=true
		if arg=="--tactil":tactile=true
	Engine.physics_ticks_per_second=int(rate)
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	scratch="user://coral-v9-fauna-motion-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	var args:=OS.get_cmdline_user_args()
	var only_surface:=args.has("--surface")
	var only_catalogue:=args.has("--catalogue")
	if args.has("--roll"):
		await _slope_roll()
		await CLEANUP.flush(self)
		print("CORAL V9 ROLL: %d comprobaciones, %d fallos · %.0f Hz"%[checks,failures,rate])
		quit(int(failures>0 or checks==0))
		return
	if args.has("--vertical"):
		mode=&"vertical"
		vertical_axis=Vector2.DOWN
		await _vertical_escape([3,"rayaleta",false,Vector2.LEFT],vertical_axis)
		await CLEANUP.flush(self)
		print("CORAL V9 VERTICAL: %d comprobaciones, %d fallos · %.0f Hz"%[checks,failures,rate])
		quit(int(failures>0 or checks==0))
		return
	if not only_catalogue:
		for phase in [1,2,3]:
			await _surface_case(phase)
		await _ground_case(1,"pinzamarea")
		await _ground_case(2,"erifaro")
		await _slope_roll()
		await _sword_case()
	if not only_surface:
		var cases:=[
			[1,"pinzamarea",false,Vector2.LEFT],
			[1,"brincamar",false,Vector2.LEFT],
			[1,"rayaleta",false,Vector2.LEFT],
			[2,"erifaro",false,Vector2.LEFT],
			[3,"tintapop",false,Vector2.RIGHT],
			[2,"pinzamarea",true,Vector2.RIGHT],
		]
		for spec:Array in cases:
			mode=&"offensive"
			await _offensive(spec.duplicate())
			mode=&"pursuit"
			await _pursuit(spec.duplicate())
		for index in [1,2,3]:
			mode=&"defence"
			await _active_defence(cases[index].duplicate())
		mode=&"vertical"
		vertical_axis=Vector2.UP
		await _vertical_escape(cases[1].duplicate(),vertical_axis)
		vertical_axis=Vector2.DOWN
		await _vertical_escape([3,"rayaleta",false,Vector2.LEFT],vertical_axis)
		for spec:Array in cases:
			mode=&"patrol"
			await _patrol_sample(spec.duplicate())
		# La llegada a una poza se mantiene accesible antes del golpe
		# de impulso. Dos bordes de prueba naturales en el nuevo mundo.
		for phase in [1,2,3]:
			mode=&"entry"
			var side:=1.0 if phase!=3 else -1.0
			await _dive_entry([phase,"brincamar",false,Vector2(side,0)],side)
	await CLEANUP.flush(self)
	print("CORAL V9 FAUNA MOVIMIENTO: %d comprobaciones, %d fallos · %.0f Hz"%[checks,failures,rate])
	quit(int(failures>0 or checks==0))
