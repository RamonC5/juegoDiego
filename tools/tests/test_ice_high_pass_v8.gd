extends "res://tools/tests/test_forest_route.gd"
## Paso de montaña con fauna real; entrada diagnóstica en el encuentro,
## y desde ahí ninguna recolocación ni invulnerabilidad de prueba.
var _rate := 60
var _compact := false
var _mirror := false
var _profile := "user://ice-high-mountain-%d" % Time.get_ticks_usec()
var _seen: Dictionary = {}
var _encounters: Dictionary = {}
var _isolated := false
var _hazard_triggered := false
var _fracture_triggered := false
var _fracture_completed := false

func _run() -> void:
	for option in OS.get_cmdline_user_args():
		if option in ["--ticks=30","--ticks=60"]:
			Engine.physics_ticks_per_second=int(option.trim_prefix("--ticks="))
		elif option=="--compact":
			_compact=true
		elif option=="--mirror":
			_mirror=true
		elif option=="--geometry":
			_isolated=true
	_rate=Engine.physics_ticks_per_second
	root.size=Vector2i(640,360) if _compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	for p in [1,2,3]:
		for branch in ["valle","cresta"]:
			main=load("res://game/boot/campaign/world_04/level_%02d.tscn" % p).instantiate()
			main.collection_progress=CollectionProgress.new(_profile)
			root.add_child(main)
			current_scene=main
			stage=main.stage
			hero=main.player
			main.settings.classic_touch=true
			main.settings.legacy_touch_zones=false
			main.settings.left_handed=_mirror
			main.settings.show_touch=true
			main._apply_settings()
			main.touch.refresh()
			hero.controls.full_jump=true
			hero.controls.automatic_run=true
			var run:=stage.get_node("IcePeaksRuns") as IcePeaksRuns
			var mountain=run.high_pass
			if _isolated:
				hero.collision_mask=1
				hero.foot_sensor.collision_mask=0
				for e in stage.enemies:
					e.set_physics_process(false)
					e.collision_layer=0
					e._contact.monitoring=false
			await step(6)
			var metadata: Array=stage.get_meta(&"campaign_fork_routes_v2",[])
			check(metadata.size()==1 and metadata[0].routes.size()==2 and
				not mountain.lower_territory.intersects(mountain.upper_territory),"%d/%s dos corredores disjuntos" % [p,branch])
			var territory_count: Dictionary={}
			for e in stage.enemies:
				if not e.fork_route_id.is_empty():
					territory_count[e.fork_route_id]=int(territory_count.get(e.fork_route_id,0))+1
			var low_id:=StringName("%s/valle" % mountain.route_id)
			var high_id:=StringName("%s/cresta" % mountain.route_id)
			check(int(territory_count.get(low_id,0))>=2 and int(territory_count.get(high_id,0))>=2,
				"%d/%s fauna propia %s" % [p,branch,territory_count])
			hero.respawn(mountain.start)
			await step(6)
			_seen.clear()
			_encounters.clear()
			_hazard_triggered=false
			_fracture_triggered=false
			_fracture_completed=false
			var origin_hp:=hero.health
			var done: bool
			if branch=="valle":
				done=await _valley(run,mountain)
			else:
				done=await _summit(mountain)
			var route_id:=low_id if branch=="valle" else high_id
			var rival:=high_id if branch=="valle" else low_id
			print("TRAZADA ",p," ",branch," final=",hero.position," salud=",origin_hp,"→",hero.health,
				" encuentros=",_encounters," alertas=",_seen)
			check(done and not hero.dead and hero.health>0,"%d/%s reencuentro físico con vida" % [p,branch])
			if not _isolated:
				check(_encounters.get(route_id,{}).size()>=2 and _seen.has(route_id) and not _seen.has(rival),
					"%d/%s encuentra dos nativos propios, reacción y sin alerta cruzada" % [p,branch])
			if p==2:
				check(_hazard_triggered==(branch=="cresta"),"%d/%s la aguja independiente responde solo arriba" % [p,branch])
			if p==3:
				check(_fracture_triggered==(branch=="cresta") and (_fracture_completed if branch=="cresta" else not _fracture_completed),
					"%d/%s la cornisa independiente responde solo al peso arriba" % [p,branch])
				if branch=="cresta":
					await _rescue_probe(mountain)
			check(run.snow_bays.size()==4 and stage.level_keys.size()==3 and stage.checkpoint_positions().size()==2
				and stage.collectibles.size()+stage.fragments.size()<=100,"%d/%s misión original" % [p,branch])
			hero.controls.clear_virtual()
			await preload("res://tools/tests/audio_cleanup.gd").flush(self)
			current_scene=null
			main.queue_free()
			await step(4)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	for suffix in ["",".bak",".tmp"]:
		DirAccess.remove_absolute(_profile+suffix)
	print("PASO ALTO DE HIELO: %d/%d; fallos=%d (%d Hz compacto=%s espejo=%s geometría=%s)" %
		[checks-failures,checks,failures,_rate,_compact,_mirror,_isolated])
	quit(int(failures!=0))


func _sample() -> void:
	var mountain = stage.get_node("IcePeaksRuns").high_pass
	if is_instance_valid(mountain.hazard):
		_hazard_triggered = _hazard_triggered or mountain.hazard.state != 0
	_fracture_triggered = _fracture_triggered or mountain.crack_time >= 0
	_fracture_completed = _fracture_completed or mountain.broken
	for e in stage.enemies:
		if not is_instance_valid(e) or e.fork_route_id.is_empty() or not e.active:
			continue
		var gap: Vector2=e.global_position-hero.global_position
		if absf(gap.x)<300.0 and absf(gap.y)<170.0:
			var residents:Dictionary = _encounters.get(e.fork_route_id,{})
			residents[e.spawn_index]=true
			_encounters[e.fork_route_id]=residents
		if e.get("reactive_seen") or e.get("reactive_memory")>0:
			_seen[e.fork_route_id]=true


func _tick() -> void:
	await step(1)
	_sample()


func _enemy_ahead(distance:float=135.0) -> bool:
	for e in stage.enemies:
		if not is_instance_valid(e) or not e.active or not e.entrance_ready:
			continue
		var gap:Vector2=e.global_position-hero.global_position
		if gap.x>-18 and gap.x<distance and gap.y>=-60 and gap.y<45:
			return true
		for shot:Dictionary in e._attacks:
			var d:Vector2=shot.point-(hero.global_position-Vector2(0,44))
			if absf(d.x)<110 and absf(d.y)<50 and d.x*float(shot.velocity.x)<0:
				return true
	return false


func _valley(run:IcePeaksRuns,mountain:Node2D) -> bool:
	hero.controls.set_virtual_axis(1.0)
	var contact_high:=false
	var last_jump:float=-10.0
	for i in range(_rate*24):
		var now:=float(i)/_rate
		hero.controls.set_virtual_axis(1.0)
		var ice_jump := false
		for alcove in run.alcoves:
			var distance:float=alcove.position.x-hero.position.x
			# Leer la caída visible, como lo hace un jugador: moderar la
			# carrera ante temblor/caída y saltar las esquirlas asentadas.
			if distance>100.0 and distance<500.0 and alcove.state in [alcove.State.WARNING,alcove.State.FALLING]:
				hero.controls.set_virtual_axis(.18)
			if distance>30.0 and distance<105.0 and alcove.state==alcove.State.IMPACT:
				ice_jump=true
		if hero.is_on_floor():
			var needed:=ice_jump
			for descent in run.descents:
				for gap:Vector2 in descent.jump_gaps:
					var d:float=descent.position.x+gap.x-hero.position.x
					if d>-8 and d<64:
						needed=true
			if (needed or (_enemy_ahead() and now-last_jump>.85)):
				hero.controls.request_tap_jump()
				last_jump=now
		await _tick()
		contact_high=contact_high or mountain.upper_territory.has_point(hero.position)
		if hero.dead:
			break
		if hero.position.x>=mountain.merge.x and hero.is_on_floor() and absf(hero.position.y-600)<5:
			return not contact_high
	return false


func _summit(mountain:Node2D) -> bool:
	var contacts:=0
	var last_index:=-1
	var upper_time:=0.0
	for i in range(7):
		var path:PackedVector2Array=mountain.tracks[i]
		var first:=path[0]
		var end:=path[-1]
		var target:=first.lerp(end,.36 if i>=4 else .47)
		# Aterrizar en la primera mitad de cada bloque, con un recorrido
		# real por suelo hasta el borde del siguiente salto.
		target.y=_surface(path,target.x)
		if i>0:
			var previous:PackedVector2Array=mountain.tracks[i-1]
			var lip:=previous[-1].x-42.0
			hero.controls.set_virtual_axis(1.0)
			for k in range(_rate*6):
				if hero.dead:
					return false
				if hero.position.x>=lip and hero.is_on_floor():
					break
				if hero.is_on_floor() and _enemy_ahead(112.0) and hero.position.x<lip-140.0:
					hero.controls.request_tap_jump()
				await _tick()
		var reached:=await _jump(mountain,i,target)
		if not reached:
			print("NO ALCANZA ",mountain.route_id," estrato ",i," objetivo ",target," pos=",hero.position,
				" velocidad=",hero.velocity," saltos=",hero.jumps_used," suelo=",hero.is_on_floor())
			return false
		contacts+=1
		last_index=i
		if mountain.upper_territory.has_point(hero.position):
			upper_time+=1.0
	hero.controls.set_virtual_axis(1.0)
	var arrived:=false
	for k in range(_rate*12):
		await _tick()
		if hero.dead:
			break
		if hero.position.x>=mountain.merge.x and hero.is_on_floor() and absf(hero.position.y-600.0)<5:
			arrived=true
			break
	hero.controls.clear_virtual()
	check(contacts==7 and last_index==6 and upper_time>=3,mountain.route_id+" cuatro accesos y tres apoyos altos propios")
	return arrived


func _surface(path:PackedVector2Array,x:float) -> float:
	for j in range(path.size()-1):
		var a:=path[j]; var b:=path[j+1]
		if x>=a.x and x<=b.x:
			return lerpf(a.y,b.y,(x-a.x)/(b.x-a.x))
	return path[0].y


func _jump(mountain:Node2D,index:int,target:Vector2) -> bool:
	hero.controls.set_virtual_axis(1.0)
	hero.controls.request_tap_jump()
	var airborne:=false
	var second:=false
	for k in range(_rate*5):
		var diff:=target.x-hero.position.x
		hero.controls.set_virtual_axis(clampf(diff/48.0-hero.velocity.x/405.0,-1.0,1.0))
		if airborne and not second and hero.velocity.y>-85.0 and (diff>75.0 or hero.position.y>target.y-27.0):
			hero.controls.request_tap_jump()
			second=true
		await _tick()
		airborne=airborne or not hero.is_on_floor()
		if airborne and hero.is_on_floor() and mountain.contact_index(hero)==index:
			return true
		if hero.dead:
			break
		if airborne and hero.is_on_floor() and hero.position.y>target.y+130.0 and index>0:
			break
	return false


func _rescue_probe(mountain:Node2D) -> void:
	# Sonda adicional del fallo deliberado, fuera del recorrido de
	# principio a fin: se inicia encima de la costra real reconstruida.
	stage.respawn_player()
	await step(6)
	var path: PackedVector2Array=mountain.tracks[mountain.fragile_index]
	var center:=path[floori(float(path.size())*.5)]
	hero.respawn(center)
	hero.controls.clear_virtual()
	for i in range(_rate):
		await step(1)
		if mountain.crack_time>=0.0:
			break
	check(mountain.crack_time>=0 and not mountain.broken,mountain.route_id+" espera en cornisa arma su aviso")
	var previous:float=mountain.crack_time
	paused=true
	await step(8)
	check(is_equal_approx(previous,mountain.crack_time),mountain.route_id+" pausa conserva el aviso")
	paused=false
	var hp:=hero.health
	var caught:=false
	for i in range(_rate*4):
		await step(1)
		if mountain.broken and mountain.on_rescue(hero):
			caught=true
			break
	check(caught and hero.health==hp and mountain.upper_territory.has_point(hero.position),
		mountain.route_id+" caída recogida por apoyo propio dentro del corredor")
	hero.controls.set_virtual_axis(1.0)
	var joined:=false
	for i in range(_rate*8):
		await step(1)
		if hero.position.x>=mountain.merge.x and hero.is_on_floor() and absf(hero.position.y-600)<5.0:
			joined=true
			break
	hero.controls.clear_virtual()
	check(joined and hero.health==hp,mountain.route_id+" rescate conduce al mismo reencuentro")
