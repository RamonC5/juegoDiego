extends "res://tools/tests/test_swamp_route_with_fauna.gd"
## Dos expediciones largas de cada aventura, todos los cuerpos y ataques
## activos. Solo colocación inicial en la ribera común de cada ensayo.
## Navegación con el mismo eje y pulsaciones de Salto: sin mover héroe,
## enemigos o mecanismos por código durante el trayecto.
var _own_seen: Dictionary = {}
var _own_strikes: Dictionary = {}
var _foreign_seen: Dictionary = {}
var _foreign_strikes: Dictionary = {}
var _route_id: StringName
var _route_rect := Rect2()
var _sampling := false
var _ground_contacts := 0
var _rate := 60
var _capture_dir := OS.get_environment("PANTANO_V2_CAPTURE_DIR")
var _captured := false
var _capture_x := 0.0


func step(count: int) -> void:
	for i in count:
		await physics_frame
		if not _sampling or not is_instance_valid(hero):
			continue
		var feet := hero.global_position
		if not _capture_dir.is_empty() and not _captured and absf(feet.x-_capture_x)<65.0:
			_captured=true
			await process_frame
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			if image!=null and not image.is_empty():
				DirAccess.make_dir_recursive_absolute(_capture_dir)
				image.save_png(_capture_dir.path_join(str(_route_id).replace("/","-")+".png"))
		if not _route_rect.has_point(feet) or not _route_rect.has_point(feet-Vector2(0,49)):
			continue
		for enemy in stage.enemies:
			if not is_instance_valid(enemy) or not enemy.active or enemy.fork_route_id == &"":
				continue
			var reactive := enemy as BiomeEnemy
			if reactive == null:
				continue
			var own := enemy.fork_route_id == _route_id
			if bool(reactive.get("reactive_seen")):
				(_own_seen if own else _foreign_seen)[enemy.spawn_index] = true
			if reactive.action in [BiomeEnemy.Action.TELL,BiomeEnemy.Action.STRIKE]:
				(_own_strikes if own else _foreign_strikes)[enemy.spawn_index] = true


func _run() -> void:
	_rate = int(OS.get_environment("PANTANO_V2_HZ")) if not OS.get_environment("PANTANO_V2_HZ").is_empty() else 60
	Engine.physics_ticks_per_second = _rate
	var compact := OS.get_environment("PANTANO_V2_COMPACT") == "1"
	root.size = Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size = root.size
	var filter := int(OS.get_environment("PANTANO_V2_PHASE"))
	for phase in [1,2,3]:
		if filter!=0 and filter!=phase:
			continue
		for option in [0,1]:
			var option_filter := OS.get_environment("PANTANO_V2_ROUTE")
			if not option_filter.is_empty() and int(option_filter)!=option:
				continue
			var path := "user://swamp-long-v2-%d-%d-%d" % [phase,option,Time.get_ticks_usec()]
			var entry := ForestAdventureCatalog.scene_for("world_06_level_%02d"%phase,LevelProgress.new(path))
			main=load(entry).instantiate()
			main.collection_progress=CollectionProgress.new(path+".collection")
			root.add_child(main)
			current_scene=main
			stage=main.stage
			hero=main.player
			hero.controls.automatic_run=true
			hero.controls.full_jump=true
			await step(20)
			var fork_node:=stage.get_meta(&"swamp_long_fork",null) as Node2D
			if not check(is_instance_valid(fork_node),"6-%d V2 en escena real"%phase):
				break
			var fork: Dictionary=fork_node.plan
			var route:Dictionary=fork.routes[option]
			_route_rect=route.territory
			_route_id=StringName("%s/%s"%[fork.id,route.id])
			var caption:="6-%d %s"%[phase,route.id]
			var assigned := stage.enemies.filter(func(e): return e.fork_route_id==_route_id)
			check(assigned.size()>=2 and stage.enemies.all(func(e): return e.is_physics_processing()) and hero.collision_mask&4!=0,
				caption+" enemigos propios (%d), colisión y daño habilitados"%assigned.size())
			check(stage.level_keys.size()==3 and stage.checkpoint_positions().size()==2 and stage.campaign_secret!=null and not stage.exit_door.is_open,
				caption+" tres llaves, dos faroles, secreto y portón común")
			hero.respawn(fork.start)
			await step(18)
			_own_seen.clear();_own_strikes.clear();_foreign_seen.clear();_foreign_strikes.clear()
			_capture_x=(fork.start.x+fork.merge.x)*0.5
			_captured=false
			_sampling=true
			_ground_contacts=0
			_jumps_avoiding=0
			_route_pause_done=true
			_track_damage()
			var life:=hero.health
			var passed:=await _upper(fork_node) if option==0 else await _river(fork_node,phase)
			_sampling=false
			check(passed and not hero.dead and hero.position.distance_to(fork.merge)<48.0,caption+" llega físicamente a la ribera común")
			check(_own_seen.size()>0 and _own_strikes.size()>0,caption+" percepción y ataque de la fauna de SU ruta")
			check(_foreign_seen.is_empty() and _foreign_strikes.is_empty(),caption+" ninguna persecución o ataque desde la otra rama en el corredor")
			check(not hero.dead and hero.health>0 and stage.collected_keys.is_empty() and not stage.exit_door.is_open,
				caption+" supervivencia con daño real, sin conceder misiones")
			print("TRAMO V2 %s: salud %d→%d, propios=%s ataques=%s ajenos=%s ataques ajenos=%s apoyos=%d x=%.0f\n"%[caption,life,hero.health,_own_seen.keys(),_own_strikes.keys(),_foreign_seen.keys(),_foreign_strikes.keys(),_ground_contacts,hero.position.x])
			hero.controls.clear_virtual()
			if paused: paused=false
			await CLEANUP.flush(self)
			main.process_mode=Node.PROCESS_MODE_DISABLED
			current_scene=null
			main.queue_free()
			await process_frame
			await step(4)
	print("PANTANO V2 FAUNA %dHz %s: %d comprobaciones, %d fallos"%[_rate,"compacto" if compact else "normal",checks,failures])
	quit(int(failures>0))


func _jump_to(at:Vector2, tolerance:=45.0, need_body:Node2D=null) -> bool:
	if not await _settle(): return false
	for attempt in 3:
		if hero.is_on_floor() and absf(hero.position.y-at.y)<7.0 and absf(hero.position.x-at.x)<tolerance:
			return need_body==null or rides_floor(need_body)
		var airborne:=false
		var doubled:=false
		hero.controls.request_tap_jump()
		for tick in _rate*3:
			_guide(at.x)
			await step(1)
			if hero.dead: return false
			airborne=airborne or not hero.is_on_floor()
			if airborne and hero.is_on_floor() and tick>5: break
			if airborne and not doubled and hero.velocity.y>-38 and hero.jumps_used<2 \
					and (absf(at.x-hero.position.x)>78 or hero.position.y>at.y+3.0):
				hero.controls.request_tap_jump()
				doubled=true
		hero.controls.clear_virtual()
	if hero.is_on_floor() and absf(hero.position.y-at.y)<7.0 and absf(hero.position.x-at.x)<tolerance:
		return need_body==null or rides_floor(need_body)
	print("SALTO V2 falló: ",hero.position," -> ",at)
	return false


func _upper(node:Node2D) -> bool:
	for i in 5:
		var r:Rect2=node.stair_rects[i]
		var at:=node.position+Vector2(r.get_center().x,r.position.y)
		if not await _jump_to(at,40.0,node.stair_bodies[i]): return false
		_ground_contacts+=1
	for i in node.core_rects.size():
		var r:Rect2=node.core_rects[i]
		var inlet:=node.position+Vector2(r.position.x+54.0,r.position.y)
		if not await _jump_to(inlet,50.0,node.core_bodies[i]): return false
		_ground_contacts+=1
		# Caminar por la terraza (no saltar de entrada a salida de forma
		# ficticia): el controlador lee cuerpos visibles y puede esquivarlos.
		var end:=node.position.x+r.end.x-48.0
		if not await _navigate(end,_rate*10):
			print("Terraza V2 bloqueada ",i," ",hero.position," -> ",end)
			return false
		if i+1<node.core_rects.size():
			var next_rect:Rect2=node.core_rects[i+1]
			var foot:=node.position+Vector2(next_rect.position.x+54.0,next_rect.position.y)
			var screen:=stage.get_global_transform_with_canvas()*foot
			var size:=root.get_visible_rect().size
			check(Rect2(Vector2(8,main._top_panel.size.y),size-Vector2(16,main._top_panel.size.y+9)).has_point(screen),
				"%s próximo rellano visible %s"%[_route_id,screen])
		if i==0 and node.phase==1 and OS.get_environment("PANTANO_V2_VINES")=="1":
			if not await _swing_in_crown(node): return false
	for i in range(9,4,-1):
		var r:Rect2=node.stair_rects[i]
		var at:=node.position+Vector2(r.get_center().x,r.position.y)
		if not await _jump_to(at,45.0,node.stair_bodies[i]): return false
		_ground_contacts+=1
	return await _jump_to(node.plan.merge,48.0)


func _river(node:Node2D,phase:int) -> bool:
	var c:RootSwamp=node.channel
	# En vista amplia del último tramo vemos antes la ribera y la plaza
	# del Cascarisco; preparar el embarque en suelo firme y con margen.
	# En compacto el propio embarque espera y llama al tronco, sin una
	# segunda parada innecesaria ante la criatura que persigue.
	if phase==3 and root.get_visible_rect().size.x>=1000.0:
		if not await _navigate(c.near_bank.x-146.0,_rate*20): return false
		await step(maxi(3,roundi(float(_rate)*0.12)))
	if not await _cross_root(c,phase): return false
	return await _navigate(node.plan.merge.x,_rate*18)


func _swing_in_crown(node:Node2D) -> bool:
	var vine:ForestSwingingVine=node.vines[0]
	hero.controls.set_virtual_action(&"climb_up",true)
	hero.controls.request_tap_jump()
	for i in _rate*3:
		_guide(vine.grip_global_position().x)
		await step(1)
		if hero.dead or hero.attached_vine==vine: break
	hero.controls.set_virtual_action(&"climb_up",false)
	if not check(hero.attached_vine==vine,"6-1 la liana propia agarra por contacto de manos"):
		return false
	hero.controls.set_virtual_axis(1.0)
	await step(roundi(float(_rate)*0.46))
	hero.controls.request_tap_jump()
	var trench:Rect2=node.core_rects[1]
	for i in _rate*3:
		_guide(node.position.x+trench.get_center().x)
		await step(1)
		if hero.dead or (i>12 and hero.is_on_floor() and hero.attached_vine==null): break
	hero.controls.clear_virtual()
	return check(not hero.dead and hero.is_on_floor() and not is_instance_valid(hero.attached_vine) and hero.position.y<300.0,
		"6-1 suelta la liana y recupera apoyo dentro del dosel, nunca en el cauce inferior")
