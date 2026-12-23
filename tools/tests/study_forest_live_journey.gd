extends "res://tools/tests/test_forest_campaign_acceptance.gd"
## ESTUDIO EXPERIMENTAL, no suite de aceptación.
## El mismo itinerario físico de aceptación, con toda la fauna y daño activos.
## El conductor todavía puede fallar en copas/estaciones de 1-1 y 1-3.
## No incluir como puerta verde en CI hasta validar de inicio a meta.
## Conductor por los controles virtuales públicos de juego; no coloca al héroe,
## no altera máscaras, vida ni inmunidad, no derrota enemigos por código.
## Los faroles se activan al pasar; la prueba heredada independiente ensaya
## además muerte y reintento desde cada farol. No es una partida humana.

var _live_hits := 0
var _live_jumps := 0
var _live_throws := 0
var _last_hp := 3
var _last_jump_x := -INF
var _live_lamps := {}
var _last_evasion := 0.0

func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var scratch := "user://forest-live-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
	var only := int(OS.get_environment("FOREST_LIVE_PHASE"))
	for number in range(1,4):
		if only != 0 and number != only:
			continue
		await _live_adventure(number,scratch)
	if only == 0:
		check(_finished_phases == 3,"Tres aventuras con fauna y daño activos")
		if _finished_phases == 3:
			await _guard(scratch)
	for suffix in [".progress",".progress.new",".collection",".collection.new",".collection.bak",".collection.tmp"]:
		DirAccess.remove_absolute(scratch+suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("TRAVESÍA FAUNA BOSQUE: %d comprobaciones, %d fallos, %d aventuras." % [checks,failures,_finished_phases])
	quit(int(failures>0))

func _live_adventure(number:int,scratch:String) -> bool:
	var id := "world_01_level_%02d" % number
	var progress:=LevelProgress.new(scratch+".progress")
	var path:=ForestAdventureCatalog.scene_for(id,progress)
	if not check(ResourceLoader.exists(path,"PackedScene"),id+" abre el catálogo real"):
		return false
	main=load(path).instantiate()
	main.collection_progress=CollectionProgress.new(scratch+".collection")
	root.add_child(main)
	current_scene=main
	stage=main.stage
	hero=main.player
	main.progress=progress
	_live_hits=0
	_live_jumps=0
	_live_throws=0
	_last_hp=hero.health
	_last_jump_x=-INF
	_last_evasion=0.0
	_live_lamps.clear()
	_timed_pause=false
	stage.checkpoint_reached.connect(func(): _live_lamps[stage.active_checkpoint_index]=hero.health)
	await step(8)
	check(hero.health==hero.maximum_health and hero.invulnerability<0.2 and hero.collision_mask!=1, id+" partida con salud, daño y colisiones originales")
	check(stage.enemies.any(func(enemy):return enemy.is_physics_processing() and enemy.collision_layer!=0),id+" fauna existente activa según sus entradas naturales")
	var status:= await _traverse(number)
	var persisted:=LevelProgress.new(progress.path)
	check(_timed_pause,id+" pausa real en salto")
	check(_live_lamps.size()==2,id+" dos faroles atravesados")
	check(status and stage.completed and stage.collected_keys.size()==3 and not hero.dead,id+" meta y tres llaves sin modificar salud ni colisiones")
	check(persisted.is_completed(id),id+" victoria persistente")
	if status and stage.completed:
		_finished_phases+=1
	print("VIVO %s tiempo %.2f s, salud %d, golpes %d, saltos de evasión %d, lanzamientos %d, llaves %s, faroles %s, pos %s" % [id,stage.seconds,hero.health,_live_hits,_live_jumps,_live_throws,stage.collected_keys,_live_lamps,hero.position])
	await preload("res://tools/tests/audio_cleanup.gd").retire_scene(self,main)
	paused=false
	await process_frame
	return status

func _retry_live() -> bool:
	if not hero.dead:return false
	# No muerte provocada ni salud asignada: pulsar el botón del juego al
	# aparecer el menú, respetando llaves y retorno al último farol real.
	var before:=stage.collected_keys.duplicate()
	var checkpoint:=stage.active_checkpoint_index
	var point:=stage.respawn_position
	for t in 150:
		if paused:break
		await step(1)
	if not paused:return false
	main._resume_button.pressed.emit()
	await step(3)
	var ok:=not hero.dead and hero.position.distance_to(point)<5.0 and stage.collected_keys==before and stage.active_checkpoint_index==checkpoint
	check(ok,"Retorno real tras derrota a farol %d, llaves persistentes" % checkpoint)
	return ok

func _traverse(number:int)->bool:
	if number==1:
		for i in 2:
			var success:=false
			for attempt in 4:
				if stage.activated_mechanisms.has(stage.DEFINITION.bridges[i].mechanism_id) or await throw_station(stage.DEFINITION.bridges[i]):
					success=true;break
				if hero.dead and not await _retry_live():break
			if not check(success,"1-1 abre puente %d con lanzamiento real"%(i+1)):return false
	var crossing_legs:Array={1:[5],2:[2,9,13],3:[3,7,10]}[number]
	var key_legs:Array=[3,6,9] if number==1 else [3,8,14]
	var idx:=0
	var retries:=0
	var total_retries:=0
	while idx<stage.root_gates.size():
		var gate:ForestRootGate=stage.root_gates[idx]
		var leg:=int(str(gate.definition.gate_id).get_slice("_",1 if number==1 else 2))
		if await _live_leg(number,gate,leg,crossing_legs,key_legs):
			idx+=1;retries=0;continue
		retries+=1
		total_retries+=1
		if retries>4 or total_retries>6:return false
		if hero.dead:
			if not await _retry_live():return false
			if number==1 and stage.active_checkpoint_index<0:
				for initial in 2:
					if not stage.activated_mechanisms.has(stage.DEFINITION.bridges[initial].mechanism_id) and not await throw_station(stage.DEFINITION.bridges[initial]):return false
			# Retomar el primer tramo que no quedó consolidado por el farol.
			idx=0
			while idx<stage.root_gates.size() and stage.root_gates[idx].position.x<hero.position.x-70:
				idx+=1
		else:
			await step(25)
	return check(await walk_to(stage.DEFINITION.goal.x-20.0) and stage.completed and not hero.dead,"1-%d llega realmente a la salida"%number)

func _live_leg(number:int,gate:ForestRootGate,leg:int,crossing_legs:Array,key_legs:Array)->bool:
	var natural:=gate.has_meta(&"forest_rhythm_passage")
	if not natural and not gate.is_open:
		if not await throw_station(gate.definition.stations[0]):
			print("TRAMO FALLO primera estación ",leg," ",hero.position);return false
	if crossing_legs.has(leg):
		var vi:=crossing_legs.find(leg)
		var crossing:ForestVineCrossing=stage.vine_crossings[vi]
		if hero.position.x<crossing.global_position.x+ForestVineCrossing.RAVINE_RIGHT+55:
			if not await cross_vine_ravine(vi,false,false):
				print("TRAMO FALLO lianas ",leg," ",hero.position);return false
	var search_start:=gate.definition.stations[0].pine_position.x if number==1 else stage.route_pacing.project(leg*4800.0)
	for bridge in stage.bridges:
		if bridge.state==RootBridge.State.CLOSED and bridge.definition.pine_position.x>search_start and bridge.definition.pine_position.x<gate.position.x:
			var via_vine:bool=natural and gate.get("tension_bridge")==bridge
			var opened:bool=await pull_natural_bridge(gate,bridge) if via_vine else await throw_station(bridge.definition)
			if not opened:
				print("TRAMO FALLO puente ",leg," ",hero.position);return false
	if natural and not await cross_natural_pass(gate):
		print("TRAMO FALLO paso natural ",leg," ",hero.position);return false
	if not natural and gate.definition.stations.size()>1 and not gate.is_open:
		if not await throw_station(gate.definition.stations[1]):
			print("TRAMO FALLO segunda estación ",leg," ",hero.position);return false
	if not gate.is_open or not await walk_to(gate.position.x+(105.0 if number==1 else 110.0)):
		print("TRAMO FALLO cruce ",leg," ",hero.position);return false
	if key_legs.has(leg):
		var slot:=key_legs.find(leg)
		if not stage.level_keys[slot].taken:
			if not await reach_canopy_key(slot):
				print("TRAMO FALLO llave ",slot," ",hero.position);return false
		if not check(stage.level_keys[slot].taken,"1-%d llave %d real"%[number,slot+1]):return false
	print("TRAMO VIVO ",number,"/",leg," hp=",hero.health," posición=",hero.position)
	return true

func step(count:int) -> void:
	for i in count:
		await physics_frame
		if is_instance_valid(hero) and hero.health<_last_hp:
			_live_hits+=_last_hp-hero.health
			print("GOLPE NATURAL pos=",hero.position," salud=",hero.health," foes=",stage.enemies.filter(func(e):return is_instance_valid(e) and absf(e.position.x-hero.position.x)<470).map(func(e):return [e.kind,e.position,e.action,e._attacks.size()]))
		if is_instance_valid(hero):
			_last_hp=hero.health

func walk_to(x:float,max_frames:int=2200) -> bool:
	hero.controls.automatic_run=true
	hero.controls.full_jump=true
	for frame in max_frames:
		if stage.completed:return true
		if hero.dead:return false
		if is_instance_valid(stage.secret_grove) and hero.position.y>stage.secret_grove.position.y+170 and stage.secret_grove.contains_underworld(hero.global_position):
			if not await _return_from_grove():return false
		var diff:=x-hero.position.x
		if absf(diff)<7.0:
			hero.controls.clear_virtual()
			await step(10)
			return not hero.dead
		var direction:=signf(diff)
		hero.controls.set_virtual_axis(direction if absf(diff)>60.0 else clampf((diff-hero.velocity.x*absf(hero.velocity.x)/2200.0)/18.0,-1.0,1.0))
		# Una criatura en la repisa elevada puede rozar la cabeza del
		# jugador de pie: usar el agachado clásico evita empujar su cuerpo.
		var overhead:=false
		if hero.is_on_floor():
			for foe in stage.enemies:
				if is_instance_valid(foe) and foe.active and absf(foe.position.x-hero.position.x)<105.0 and foe.position.y<hero.position.y-58.0 and foe.position.y>hero.position.y-120.0:
					overhead=true;break
		hero.controls.set_virtual_action(&"crouch",overhead)
		if hero.is_on_floor():
			hero.controls.set_virtual_action(&"jump",false)
			var jump:=hero.position.y>565.0 and _near_gap(direction,62.0)
			for node in stage.get_meta(&"main_rhythm_sites",[]):
				var sill:=node as ForestPlatform
				if sill==null or not sill.is_ground:continue
				var edge:=sill.position.x if direction>0 else sill.position.x+sill.dimensions.x
				var ahead:=(edge-hero.position.x)*direction
				if ahead>0 and ahead<62 and hero.position.y-sill.position.y>14:jump=true
			for sec in stage.DEFINITION.ground_sections:
				var distance:float=(sec.end.x-hero.position.x) if direction>0 else (hero.position.x-sec.position.x)
				if distance>0 and distance<58 and absf(hero.position.y-sec.position.y)<3:jump=true
			# Visible threat in front; leap before touching actual body. No
			# use of the enemy's future RNG or player invulnerability state.
			if not overhead and absf(diff)>42 and stage.seconds-_last_evasion>0.42 and not _near_gap(direction,230.0):
				for enemy in stage.enemies:
					if not is_instance_valid(enemy) or not enemy.active:continue
					var ahead:float=(enemy.global_position.x-hero.global_position.x)*direction
					if ahead<12 or ahead>170+enemy._half_width:continue
					var vertical:=absf(enemy.global_position.y-hero.global_position.y)
					if vertical>72 and (vertical>112 or enemy.is_flyer() or ahead>88):continue
					if not _clear_jump():continue
					# Reservar herramientas de dianas: esquivar sin malgastar
					# una piña que Diego ya lleva al siguiente mecanismo.
					jump=true
					_live_jumps+=1
					_last_evasion=stage.seconds
					_last_jump_x=hero.position.x
					break
			if jump:
				hero.controls.set_virtual_action(&"crouch",false)
				hero.controls.set_virtual_action(&"jump",true)
		elif hero.jumps_used==1 and hero.velocity.y> -55 and _near_gap(direction,115.0) and absf(hero.position.y-600.0)<180.0:
			hero.controls.request_tap_jump()
		elif stage.seconds-_last_evasion<0.8 and hero.jumps_used==1 and hero.velocity.y>25 and absf(hero.position.x-_last_jump_x)<180 and absf(diff)>120 and not _near_gap(direction,360.0):
			# Segundo salto solo durante una evasión en movimiento y en
			# posición con aire libre; conserva la física y el límite real.
			if _clear_jump():hero.controls.request_tap_jump()
		if OS.get_environment("FOREST_LIVE_TRACE") == "1" and hero.position.x>10800 and hero.position.x<12000 and frame%5==0:
			print("TRACE x=",hero.position," vel=",hero.velocity," jumps=",hero.jumps_used," floor=",hero.is_on_floor()," near=",_near_gap(direction,230.0)," hold=",hero.controls.held(&"jump")," jump_clear=",_clear_jump()," local foes=",stage.enemies.filter(func(e):return is_instance_valid(e) and absf(e.global_position.x-hero.global_position.x)<200).map(func(e):return [e.kind,e.position,e.active,e.action]))
		await step(1)
		hero.controls.set_virtual_action(&"grab_throw",false)
	hero.controls.clear_virtual()
	return false

func throw_station(station: RootBridgeDefinition) -> bool:
	if stage.activated_mechanisms.has(station.mechanism_id):return true
	for attempt in 3:
		if hero.dead:return false
		if await reach_station(station):
			await _clear_station_threats(station)
			if hero.dead:return false
			if await super.throw_station(station):return true
		print("ESTACIÓN falló ",station.mechanism_id," intento ",attempt," en ",hero.position," estación ",station.pine_position," suelo ",hero.is_on_floor()," hp ",hero.health)
		if hero.dead:return false
		if stage.activated_mechanisms.has(station.mechanism_id):return true
		# Un malvado puede interrumpir una acción de lanzamiento. Apartarse
		# físicamente y volver a tomar la herramienta; no abrir por código.
		var retreat:=station.pine_position.x-150.0
		if absf(hero.position.x-retreat)>35.0:
			await walk_to(retreat,450)
		await step(24)
	return false

func _clear_station_threats(station: RootBridgeDefinition) -> void:
	for attempt in 2:
		if hero.dead or not hero.is_on_floor():return
		var enemy:BiomeEnemy
		var nearest:=INF
		for foe in stage.enemies:
			if not is_instance_valid(foe) or not foe is BiomeEnemy or not foe.active:continue
			var gap:=foe.global_position-hero.global_position
			if absf(gap.x)>145.0 or absf(gap.y)>90.0:continue
			if absf(gap.x)<nearest:
				enemy=foe;nearest=absf(gap.x)
		if not is_instance_valid(enemy):return
		# Si amenaza desde el mismo apoyo, lanzar la piña real contra él
		# y esperar su retorno natural a la estación. Nunca activar por código.
		if absf(enemy.position.y-hero.position.y)<35 and nearest>48 and is_instance_valid(stage._mechanism_ammo.get(station.mechanism_id)):
			var ammo:ThrowableObject=stage._mechanism_ammo.get(station.mechanism_id)
			if ammo.can_be_picked_up() and hero.global_position.distance_to(ammo.global_position)<105:
				hero.controls.clear_virtual()
				hero.controls.set_virtual_action(&"grab_throw",true);await step(1)
				hero.controls.set_virtual_action(&"grab_throw",false);await step(26)
				if is_instance_valid(hero.held_object) and is_instance_valid(enemy) and enemy.active:
					var face:=signf(enemy.position.x-hero.position.x)
					hero.controls.set_virtual_axis(face);await step(2)
					hero.controls.clear_virtual();await step(4)
					hero.controls.set_virtual_action(&"grab_throw",true);await step(1)
					hero.controls.set_virtual_action(&"grab_throw",false)
					_live_throws+=1
					await step(40)
					if not is_instance_valid(enemy) or not enemy.active:
						print("LANZAMIENTO REAL contra fauna cerca de ",station.mechanism_id)
						for wait_ammo in 330:
							if hero.dead or ammo.can_be_picked_up():break
							await step(1)
						await reach_station(station)
						return
		if not is_instance_valid(enemy) or not enemy.active:return
		if not _clear_jump():return
		hero.controls.clear_virtual()
		hero.controls.request_tap_jump()
		var lifted:=false
		var doubled:=false
		for tick in 115:
			if hero.dead:return
			if not is_instance_valid(enemy) or not enemy.active:break
			var want:=enemy.global_position.x
			var brake:=hero.velocity.x*absf(hero.velocity.x)/2200.0
			hero.controls.set_virtual_axis(clampf((want-hero.position.x-brake)/25.0,-1.0,1.0))
			await step(1)
			if not hero.is_on_floor():lifted=true
			if lifted and hero.is_on_floor():break
			if not doubled and hero.jumps_used==1 and hero.velocity.y> -70.0 and hero.position.y>enemy.position.y-enemy._height-15.0:
				hero.controls.request_tap_jump();doubled=true
		hero.controls.clear_virtual()
		for t in 80:
			if hero.is_on_floor() or hero.dead:break
			await step(1)
		if not is_instance_valid(enemy) or not enemy.active:
			print("PISOTÓN REAL cerca de ",station.mechanism_id)
			await reach_station(station)
			return

func jump_to(x:float,floor_y:float)->bool:
	if await super.jump_to(x,floor_y):return true
	# Cambiar la fase de llegada por fauna viva puede alterar el primer
	# salto. Repetir físicamente desde el apoyo en el que termina Diego.
	for attempt in 3:
		if hero.dead:return false
		if hero.is_on_floor() and absf(hero.position.y-floor_y)<4 and absf(hero.position.x-x)<36:return true
		for wait_tick in 90:
			if hero.is_on_floor():break
			await step(1)
		if not hero.is_on_floor():continue
		hero.controls.clear_virtual()
		hero.controls.request_tap_jump()
		var airborne:=false
		var second:=false
		for tick in 115:
			var braking:=hero.velocity.x*absf(hero.velocity.x)/2200.0
			hero.controls.set_virtual_axis(clampf((x-hero.position.x-braking)/24.0,-1.0,1.0))
			await step(1)
			if hero.dead:return false
			if not hero.is_on_floor():airborne=true
			if airborne and hero.is_on_floor():
				if absf(hero.position.y-floor_y)<4 and absf(hero.position.x-x)<44:
					hero.controls.clear_virtual()
					await step(3)
					return not hero.dead
				break
			if not second and hero.jumps_used==1 and hero.velocity.y> -85 and hero.position.y>floor_y-35:
				hero.controls.request_tap_jump();second=true
		hero.controls.clear_virtual()
	return false

func _return_from_grove() -> bool:
	# La ruta viva puede caer al secreto por la protección inferior. En vez
	# de recolocar a Diego se toma el ascensor real y vuelve al mismo camino.
	var grove:=stage.secret_grove
	var lift:=grove.lift
	var at:=lift.global_position.x+50.0
	for tick in 800:
		if hero.dead:return false
		var diff:=at-hero.position.x
		hero.controls.set_virtual_axis(clampf(diff/28.0,-1.0,1.0))
		if absf(diff)<15.0 and hero.is_on_floor():break
		await step(1)
	hero.controls.clear_virtual()
	for tick in 1000:
		if hero.dead:return false
		if hero.global_position.y<=grove.global_position.y+10.0 and rides_floor(lift):
			hero.controls.clear_virtual()
			print("RECUPERACIÓN FÍSICA ascensor de la gruta pos=",hero.position)
			return true
		var diff:=at-hero.position.x
		hero.controls.set_virtual_axis(clampf(diff/25.0,-1.0,1.0))
		if hero.is_on_floor() and lift.position.y>400.0 and not rides_floor(lift):hero.controls.request_tap_jump()
		await step(1)
	hero.controls.clear_virtual()
	return false

func _near_gap(direction:float,distance:float)->bool:
	var x:=hero.position.x
	if hero.position.y>680.0:return false
	for sec in stage.DEFINITION.ground_sections:
		var edge:float=sec.end.x if direction>0 else sec.position.x
		var gap_ahead:float=(edge-x)*direction
		if gap_ahead< -38 or gap_ahead>distance:continue
		if not stage.DEFINITION.ground_sections.any(func(other):return other.has_point(Vector2(edge+direction*15,601.0))):
			return true
	return false

func _clear_jump()->bool:
	var p:=hero.global_position
	var q:=PhysicsRayQueryParameters2D.create(p-Vector2(0,55),p-Vector2(0,130),1,[hero.get_rid()])
	var hit:=hero.get_world_2d().direct_space_state.intersect_ray(q)
	for attempt in 4:
		if hit.is_empty():return true
		var shelf:=hit.get("collider") as ForestPlatform
		if shelf==null or shelf.is_ground:return false
		var except:=q.exclude
		except.append(shelf.get_rid());q.exclude=except
		hit=hero.get_world_2d().direct_space_state.intersect_ray(q)
	return hit.is_empty()

func cross_vine_ravine(crossing_index:int=0,reposition:bool=true,protect_from_fauna:bool=true)->bool:
	var crossing:ForestVineCrossing=stage.vine_crossings[crossing_index]
	var label:="cross%d"%crossing_index
	var first:ForestSwingingVine=crossing.vines[0]
	var approach:=crossing.global_position.x+ForestVineCrossing.FIRST_VINE_X-85.0
	if not await ground_to(approach): return false
	var grabbed:=false
	for frame in 360:
		var target_x:=minf(first.grip_global_position().x,crossing.global_position.x+1800.0)
		var d:=target_x-hero.global_position.x
		hero.controls.set_virtual_axis(signf(d) if absf(d)>10.0 else 0.0)
		if hero.is_on_floor() and frame%15==0:
			hero.controls.request_tap_jump()
		await step(1)
		if hero.attached_vine==first:
			grabbed=true
			break
		if hero.dead:return false
	if not grabbed: print("FAIL INIT ",label);return false
	hero.controls.set_virtual_axis(1.0)
	for index in range(1,crossing.vines.size()):
		var current:ForestSwingingVine=crossing.vines[index-1]
		var following:ForestSwingingVine=crossing.vines[index]
		var launched:=false
		for f in 480:
			if hero.attached_vine!=current:break
			if hero._vine_jump_lock<=0.0 and hero._vine_attach_offset.length()<2.0 and _rope_intercept(current,following):
				hero.controls.request_tap_jump()
				await step(1)
				launched=true
				break
			await step(1)
		if not launched: print("FAIL LAUNCH ",label," index=",index," p=",hero.global_position);return false
		var caught:=false
		for f in 145:
			await step(1)
			if hero.attached_vine==following:
				caught=true
				break
			if hero.dead:break
		if not caught: print("FAIL TRANSFER ",label," index=",index," p=",hero.global_position," knot=",following.grip_global_position());return false
		hero.controls.set_virtual_axis(1.0)
		await step(14)
	# Trepar físicamente la última cuerda antes de saltar permite superar
	# el labio alto de algunas orillas. Usa la maniobra normal del juego.
	var final_vine:ForestSwingingVine=crossing.vines.back()
	hero.controls.set_virtual_action(&"climb_up",true)
	for f in 140:
		if hero.vine_climb_distance>=160.0 or hero.attached_vine!=final_vine:break
		await step(1)
	hero.controls.set_virtual_action(&"climb_up",false)
	print("FINAL PRE ",label," p=",hero.global_position," climb=",hero.vine_climb_distance," attached=",hero.attached_vine==final_vine)
	if hero.attached_vine!=final_vine:return false
	for f in 480:
		if final_vine.grip_velocity.x>80 and final_vine.angle>.18:break
		await step(1)
	var shore:=crossing.global_position.x+ForestVineCrossing.RAVINE_RIGHT+60.0
	hero.controls.request_tap_jump()
	await step(1)
	var extra:=false
	for f in 220:
		await step(1)
		if hero.is_on_floor() and hero.global_position.x>shore:
			if _terrain_supported():
				hero.controls.clear_virtual()
				return true
			# Un pisotón real puede dar un rebote sobre la criatura;
			# esperamos suelo, no lo contamos como final adelantado.
			hero.controls.set_virtual_axis(0.0)
		if hero.dead:break
		if not extra and not hero.is_on_floor() and hero.jumps_used==1 and hero.global_position.x<shore+90.0 and (hero.velocity.y>100.0 or (f>10 and absf(hero.velocity.x)<50.0)):
			hero.controls.request_tap_jump()
			extra=true
			print("DOUBLE ",label," p=",hero.global_position," v=",hero.velocity)

	hero.controls.clear_virtual()
	print("FAIL FINAL ",label," p=",hero.global_position," v=",hero.velocity," hp=",hero.health)
	return false


func reach_station(station: RootBridgeDefinition) -> bool:
	if hero.is_on_floor() and station.pine_position.y + 26.0 < 590.0:
		var crest:=Rect2()
		for rect in stage.DEFINITION.raised_platforms:
			if absf(rect.position.y-station.pine_position.y-26.0)<2.0 and rect.position.x<station.pine_position.x and rect.end.x>station.pine_position.x:
				crest=rect;break
		if crest.has_area():
			var chain:Array[Rect2]=[crest]
			while chain[0].position.y<485.0:
				var previous:=Rect2()
				for rect in stage.DEFINITION.raised_platforms:
					if absf(rect.position.y-chain[0].position.y-85.0)<2.0 and absf(rect.end.x-chain[0].position.x+20.0)<2.0:
						previous=rect;break
				if not previous.has_area():break
				chain.push_front(previous)
			for i in chain.size():
				var rect:=chain[i]
				if absf(hero.position.y-rect.position.y)<4.0 and hero.position.x>=rect.position.x and hero.position.x<=rect.end.x:
					for j in range(i+1,chain.size()):
						if not await walk_to(chain[j-1].end.x-25.0) or not await jump_to(chain[j].position.x+85.0,chain[j].position.y):return false
					return await walk_to(station.pine_position.x)
	return await super.reach_station(station)

func _terrain_supported() -> bool:
	if not hero.is_on_floor():return false
	for i in hero.get_slide_collision_count():
		var collision:=hero.get_slide_collision(i)
		var floor_body:=collision.get_collider() as CollisionObject2D
		if floor_body!=null and (floor_body.collision_layer & 1)!=0 and collision.get_normal().dot(Vector2.UP)>.60:return true
	return false
