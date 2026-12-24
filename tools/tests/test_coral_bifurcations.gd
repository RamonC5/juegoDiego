extends "res://tools/tests/test_coral_v9_route.gd"
## Cruces focales desde la misma orilla real. Este test no simula una
## partida terminada: respawn inicial diagnóstico y después sólo entradas.
## --ticks=30/60 --compact --live (fauna normal, sin aislamiento).
var compact := false
var live := false
var touch := false
var rate := 60
var dry_ticks := 0
var wet_ticks := 0
var bad_water := 0
var support_penetrations:=0
var samples:=0
var deepest := 0.0
var observe := false
var observed_route:Dictionary={}
var own_id:StringName=&""
var opposite_id:StringName=&""
var enemy_seen:Dictionary={}
var opposite_samples:=0
var opposite_allowed:=0
var territory_steps:=0
var surface_navigation := false
var last_evade := -99.0


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="): rate=int(arg.trim_prefix("--ticks="))
		if arg=="--compact": compact=true
		if arg=="--live": live=true
		if arg=="--touch": touch=true
	Engine.physics_ticks_per_second=rate
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	var path := "user://coral-forks-%s" % Time.get_ticks_usec()
	var progress:=LevelProgress.new(path)
	for number in range(1,4):
		var id: String="world_02_level_%02d"%number
		var scene: String=ForestAdventureCatalog.scene_for(id,progress)
		_check(scene=="res://game/boot/coral_level_%02d.tscn"%number,id+" escena pública")
		await _open(number,progress,path)
		game.settings.menu_reduced_motion=compact
		game.settings.left_handed=compact
		game.settings.classic_touch=true
		game.settings.legacy_touch_zones=false
		game._apply_settings()
		hero.controls.full_jump=true
		hero.controls.automatic_run=true
		_body_query.shape=_body_shrunk
		_body_query.collision_mask=1
		_body_query.exclude=[hero.get_rid()]
		if not live:
			_isolate_fauna()
		var forks: Array=stage.get_meta(&"campaign_forks_v1",[])
		_check(forks.size()==2,id+" dos bifurcaciones físicas declaradas")
		_check(stage.level_keys.size()==3 and stage.checkpoint_positions().size()==2,id+" misión sin duplicación")
		for fork: Dictionary in forks:
			var routes:Array=fork.routes
			_check(not Rect2(routes[0].territory).intersects(routes[1].territory),"%s territorios disjuntos"%fork.id)
			var sep:Node2D=fork.supports[0]
			var box:=_bounds(sep)
			var barrier_hits:=0
			for k in range(1,16):
				var x:=lerpf(box.x,box.y,float(k)/16.0)
				var ignored:Array[RID]=[hero.get_rid()]
				for attempt in 8:
					var ray:=PhysicsRayQueryParameters2D.create(Vector2(x,665),Vector2(x,120),1,ignored)
					var hit:=stage.get_world_2d().direct_space_state.intersect_ray(ray)
					if hit.is_empty():break
					if hit.collider==sep:barrier_hits+=1;break
					ignored.append(hit.rid)
			_check(barrier_hits==15,"%s separación sólida continua (%d/15 rayos desde el mar)"%[fork.id,barrier_hits])
			var enclosed:=0
			for item in stage.collectibles+stage.fragments+stage.object_stations:
				enclosed+=int(Geometry2D.is_point_in_polygon(item.position,fork.separator))
			_check(enclosed==0,"%s ninguna llave de recompensa u objeto dentro del separador"%fork.id)
			var before: Vector2=fork.start
			hero.respawn(before-Vector2(0,4))
			await _ticks(8)
			var hp: int=hero.health
			var keys: Array=stage.collected_keys.duplicate()
			var lamps: int=stage.active_checkpoint_index
			observe=true
			_reset_cross()
			_select_route(fork,0)
			surface_navigation=true
			last_evade=-99.0
			var high:=await _high(fork)
			surface_navigation=false
			observe=false
			_check(high and wet_ticks==0 and not hero.dead and hero.health>(0 if live else hp-1),"%s superficie: contactos reales, salida seca, %d ticks nado"%[fork.id,wet_ticks])
			print("CORAL RUTA ",number," ",fork.id," superficie sec=",dry_ticks/float(rate)," llegada=",hero.global_position," salud=",hero.health)
			_check(support_penetrations==0,"%s superficie: %d muestras, sin penetrar sólidos nuevos"%[fork.id,samples])
			_check(stage.collected_keys==keys and stage.active_checkpoint_index==lamps,"%s misión intacta en superficie"%fork.id)
			_check(opposite_allowed==0 and opposite_samples>0 and territory_steps>=rate,"%s superficie: exclusión de fauna submarina %d muestras, %d ticks de hábitat"%[fork.id,opposite_samples,territory_steps])
			if live:_check(not enemy_seen.is_empty(),"%s superficie: encuentro propio observado %s"%[fork.id,enemy_seen])
			hero.respawn(before-Vector2(0,4))
			await _ticks(8)
			observe=true
			_reset_cross()
			_select_route(fork,1)
			var low:=await _low(fork)
			observe=false
			_check(low and wet_ticks>=rate and deepest>=140.0 and bad_water==0 and not hero.dead,"%s buceo real, profundidad %0.1f, %d ticks húmedos, %d secos inválidos"%[fork.id,deepest,wet_ticks,bad_water])
			print("CORAL RUTA ",number," ",fork.id," buceo sec=",wet_ticks/float(rate)," sec seco=",dry_ticks/float(rate)," llegada=",hero.global_position," salud=",hero.health)
			_check(support_penetrations==0,"%s buceo: %d muestras, sin penetrar sólidos nuevos"%[fork.id,samples])
			_check(stage.collected_keys==keys and stage.active_checkpoint_index==lamps,"%s misión intacta tras buceo"%fork.id)
			_check(opposite_allowed==0 and opposite_samples>0 and territory_steps>=rate,"%s buceo: exclusión de guardias secos %d muestras, %d ticks de hábitat"%[fork.id,opposite_samples,territory_steps])
			if live:_check(not enemy_seen.is_empty(),"%s buceo: encuentro propio observado %s"%[fork.id,enemy_seen])
		await _close()
		if compact and touch:
			# Comprobación táctil de interfaz/física en instancia nueva y
			# aislada, no confundir el bloqueo de mando con una pinza viva
			# que persiguió al jugador durante el cruce previo.
			await _open(number,progress,path)
			_isolate_fauna()
			print("CORAL TÁCTIL ",id," diagnóstico independiente sin fauna")
			await _compact_touch_real(number,id)
			await _close()
	await AUDIO_CLEANUP.flush(self)
	print("CORAL BIFURCACIONES ",rate," Hz compacto=",compact," fauna_viva=",live," ",checks," comprobaciones, ",failures," fallos")
	quit(int(failures>0))


func _isolate_fauna()->void:
	for enemy in stage.enemies:
		enemy.active=false
		enemy.set_physics_process(false)
		enemy.collision_layer=0
		enemy._contact.monitoring=false
		enemy._stomp.collision_layer=0
	for predator in stage.hunters:
		predator.defeated=true


func _select_route(fork:Dictionary,index:int)->void:
	observed_route=fork.routes[index]
	own_id=StringName("%s/%s"%[fork.id,observed_route.id])
	opposite_id=StringName("%s/%s"%[fork.id,fork.routes[1-index].id])


func _reset_cross() -> void:
	dry_ticks=0
	wet_ticks=0
	bad_water=0
	deepest=0.0
	support_penetrations=0
	samples=0
	enemy_seen.clear()
	opposite_samples=0
	opposite_allowed=0
	territory_steps=0


func _step(frames:int)->void:
	for i in frames:
		if observe and is_instance_valid(hero):
			if not observed_route.is_empty() and Rect2(observed_route.territory).has_point(stage.to_local(hero.global_position)):
				territory_steps+=1
				for foe in stage.enemies:
					if not is_instance_valid(foe):continue
					if foe.fork_route_id==opposite_id:
						opposite_samples+=1
						opposite_allowed+=int(foe.fork_target_allowed(hero.global_position))
					elif foe.fork_route_id==own_id and foe.active and foe.entrance_ready and foe.global_position.distance_to(hero.global_position)<310:
						if foe.reactive_seen or foe.action in [BiomeEnemy.Action.TELL,BiomeEnemy.Action.STRIKE]:
							enemy_seen[foe.spawn_index]=str(foe.kind)
				if hero.controls.swimming:
					for hunter in stage.hunters:
						if not hunter.defeated and hunter.water==hero.swim_water and hunter.global_position.distance_to(hero.global_position)<350 and hunter.state in ["warn","attack"]:
							enemy_seen[str(hunter.kind)+"-encuentro"]=str(hunter.kind)
			if hero.controls.swimming and is_instance_valid(hero.swim_water):
				wet_ticks+=1
				var depth:float=hero.global_position.y-hero.swim_water.surface_y()
				deepest=maxf(deepest,depth)
				bad_water+=int(depth<-0.75)
			else: dry_ticks+=1
			var capsule:=hero.body_collision.shape as CapsuleShape2D
			_body_shrunk.radius=maxf(1.0,capsule.radius-2.0)
			_body_shrunk.height=maxf(_body_shrunk.radius*2.0,capsule.height-4.0)
			_body_query.transform=hero.body_collision.global_transform
			for hit in hero.get_world_2d().direct_space_state.intersect_shape(_body_query,16):
				var body:=hit.collider as CollisionObject2D
				if is_instance_valid(body) and body.is_in_group(&"coral_fork_support"):
					var owner:=body.shape_owner_get_owner(body.shape_find_owner(int(hit.shape)))
					if not bool(owner.get("one_way_collision")):
						support_penetrations+=1
						if support_penetrations<4:print("CORAL soporte penetración ",body.name," ",hero.global_position)
						break
			samples+=1
		if surface_navigation:
			await physics_frame
		else:
			await super._step(1)


func _ticks(frames:int)->void:
	for i in frames:await _step(1)


func _ry(x:float, y:float)->Dictionary:
	return hero.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x,y-20),Vector2(x,y+30),1,[hero.get_rid()]))


func _bounds(node:Node2D) -> Vector2:
	if node is ForestMovingPlatform:
		return Vector2(node.position.x-node.definition.width*0.5,node.position.x+node.definition.width*0.5)
	var polygon:PackedVector2Array=node.get_meta(&"relief_polygon")
	var span:=Vector2(INF,-INF)
	for p in polygon: span=Vector2(minf(span.x,p.x),maxf(span.y,p.x))
	return span


func _standing_on(node:Node2D)->bool:
	if not hero.is_on_floor():return false
	for i in hero.get_slide_collision_count():
		var contact:KinematicCollision2D=hero.get_slide_collision(i)
		if contact.get_collider()==node and contact.get_normal().y<-.55:return true
	return false


func _walk_x(x:float)->bool:
	for i in rate*8:
		if hero.dead or hero.controls.swimming:return false
		var dx:=x-hero.global_position.x
		if absf(dx)<9 and hero.is_on_floor():return true
		var dir:=signf(dx)
		if live and hero.is_on_floor():
			for foe in stage.enemies:
				if not is_instance_valid(foe) or not foe.active or not foe.entrance_ready:
					continue
				var d: Vector2=foe.global_position-hero.global_position
				if d.x*dir>0.0 and absf(d.x)<150.0 and absf(d.y)<120.0 and _visible_foe(foe.global_position):
					if absf(dx)<76.0:
						return true # adelantar la salida del salto, no esperar el ataque
					if stage.seconds-last_evade>0.52:
						hero.controls.request_tap_jump()
						last_evade=stage.seconds
					break
		hero.controls.set_virtual_axis(clampf((dx-hero.velocity.x*absf(hero.velocity.x)/3600.0)/26.0,-1,1))
		await _ticks(1)
	return false


func _jump_support(node:Node2D, next:Vector2)->bool:
	var launched:=false
	var second:=false
	hero.controls.request_tap_jump()
	for i in rate*3:
		if hero.dead or hero.controls.swimming:break
		var target:Vector2=next
		if is_instance_valid(node):
			var bounds:=_bounds(node)
			target.x=bounds.x+minf(67.0,(bounds.y-bounds.x)*0.43)
		var dx:=target.x-hero.global_position.x
		hero.controls.set_virtual_axis(clampf((dx-hero.velocity.x*absf(hero.velocity.x)/3600.0)/28.0,-1,1))
		await _ticks(1)
		if not hero.is_on_floor():launched=true
		if launched and hero.is_on_floor():
			if is_instance_valid(node):return _standing_on(node)
			return absf(target.y-hero.global_position.y)<25 and absf(dx)<105
		if not second and launched and hero.velocity.y>40.0 and (dx>45.0 or hero.global_position.y>target.y-18):
			hero.controls.request_tap_jump()
			second=true
	hero.controls.clear_virtual()
	return false


func _high(fork:Dictionary)->bool:
	var ridge:Node2D=fork.supports[0]
	var water:CoralWater=fork.water
	var bounds:=_bounds(ridge)
	var first:=Vector2(bounds.x+64,520)
	if not await _walk_x(water.position.x+24) or not await _jump_support(ridge,first):
		print("ALTO primera recepción fallida ",fork.id," pie=",hero.global_position)
		return false
	# V2: avance continuo por el perfil y sus cambios bruscos de altura.
	# No conducir a los vértices verticales a ciegas: mirar el apoyo que
	# viene, saltar obstáculos reales y recorrer los rellanos con fauna.
	var goal:=bounds.y-48.0
	var last_jump:=-99.0
	var last_progress:float=stage.seconds
	var progress:=hero.global_position.x
	var contact_steps:=0
	var contact_sectors:Dictionary={}
	var jumps:=0
	for tick in rate*45:
		if hero.dead or hero.controls.swimming:break
		var p:Vector2=hero.global_position
		var dx:=goal-p.x
		if dx<10.0 and absf(dx)<20.0 and hero.is_on_floor():
			if not await _jump_support(null,fork.merge):
				print("ALTO salida fallida ",fork.id," pie=",hero.global_position);return false
			_check(contact_sectors.size()>=2 and jumps>=1,"%s salto de entrada + %d saltos internos + salto salida, %d contactos de cresta en %d sectores"%[fork.id,jumps,contact_steps,contact_sectors.size()])
			return not hero.controls.swimming and hero.is_on_floor() and hero.global_position.distance_to(fork.merge)<115
		if p.x>progress+4:
			progress=p.x;last_progress=stage.seconds
		var direction:=signf(dx)
		hero.controls.set_virtual_axis(clampf((dx-hero.velocity.x*absf(hero.velocity.x)/3600.0)/28.0,-1,1))
		if hero.is_on_floor():
			if _standing_on(ridge):
				contact_steps+=1
				contact_sectors[clampi(floori(inverse_lerp(bounds.x,bounds.y,p.x)*3.0),0,2)]=true
			# Terreno futuro y enemigos visibles; un salto basta para el
			# escalón bajo, doble salto disponible para los dos más altos.
			var ahead:=p+Vector2(direction*105,0)
			var hit:=hero.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(ahead-Vector2(0,200),ahead+Vector2(0,95),1,[hero.get_rid()]))
			var need:bool=hero.is_on_wall() or (not hit.is_empty() and hit.position.y<p.y-48.0) or stage.seconds-last_progress>0.42
			if live:
				for foe in stage.enemies:
					if is_instance_valid(foe) and foe.active and foe.entrance_ready:
						var d:Vector2=foe.global_position-p
						if d.x*direction>0 and absf(d.x)<145 and absf(d.y)<100 and _visible_foe(foe.global_position):need=true;break
			if need and stage.seconds-last_jump>0.23 and absf(dx)>42:
				hero.controls.request_tap_jump();last_jump=stage.seconds;jumps+=1
		elif hero.jumps_used<2 and hero.velocity.y>35 and hero.is_on_wall() and stage.seconds-last_jump>.18:
			hero.controls.request_tap_jump();last_jump=stage.seconds;jumps+=1
		await _ticks(1)
		if stage.seconds-last_progress>5 and hero.is_on_floor():break
	print("ALTO atasco V2 ",fork.id," pie=",hero.global_position," goal=",goal," jumps=",jumps)
	return false


func _low(fork:Dictionary)->bool:
	var points:Array=fork.paths.buceo
	for i in range(1,points.size()-1):
		var mode:=&"dive" if i==1 else &"swim"
		var success:=await _move_to(points[i],mode)
		if not success and live and is_instance_valid(hero.swim_water) and not hero.dead:
			# Si el conductor de esquiva decide retroceder repetidamente,
			# optar por HUIR hacia la salida como haría un jugador. No se
			# toca enemigo, invulnerabilidad, posición, ni máscaras.
			_manual_recess=true
			success=await _move_to(points[i],mode)
			_manual_recess=false
		if not success:
			print("BAJO bloqueo ",fork.id," punto=",points[i]);return false
	return await _move_to(fork.merge,&"land") and not hero.controls.swimming and hero.is_on_floor()
