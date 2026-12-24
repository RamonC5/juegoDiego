extends "res://tools/tests/test_ruins_touch_journeys.gd"
## Sonda focal continua del añadido V4 desde orilla antigua a portón.
## RUINAS_SUITE=1|2|3, RUINAS_EXPANSION_LIVE=1, RUINAS_ROOF_COMPACT=1,
## SUPER_DIEGO_TEST_HZ=30|60. Sin teletransporte durante el recorrido.
var ticks:=0
var _active_rock:Node2D
var _capture_dir:=""
var _shots:Dictionary={}
var _last_life:=3
var _camera_bad:=0
var _supports:=0

func _viewport_size()->Vector2i:
	return Vector2i(640,360) if OS.get_environment("RUINAS_ROOF_COMPACT")=="1" else Vector2i(1280,720)

func _configure_controls()->void:
	await super._configure_controls()
	var view:=get_root().content_scale_size
	_move_at=Vector2(view.x*(.75 if OS.get_environment("RUINAS_TOUCH_MIRROR")=="1" else .25),view.y*.69)

func _input_axis(value:float)->void:
	_last_axis=value
	if _finger:
		_touch(10,_move_at,false)
		_finger=false
	if absf(value)<.13 and not _want_down:return
	_touch(10,_move_at,true)
	_finger=true
	var vertical:=Vector2(0,80) if _want_down else Vector2.ZERO
	if _want_down:_drag(_move_at+vertical)
	if absf(value)>=.13:
		var pixels:float=signf(value)*(main.touch._dead_zone+pow(absf(value),1.0/.82)*(main.touch._travel-main.touch._dead_zone))
		_drag(_move_at+vertical+Vector2(pixels,0))

func step(count:int)->void:
	await super.step(count)
	ticks+=count
	if _observe and is_instance_valid(hero) and not hero.dead:
		var feet:=hero.get_global_transform_with_canvas()*Vector2.ZERO
		var head:=hero.get_global_transform_with_canvas()*Vector2(0,-95)
		var hud_end:float=main._top_panel.position.y+main._top_panel.size.y
		if feet.y>root.size.y+3.0 or head.y<hud_end-6.0 or feet.x< -3.0 or feet.x>root.size.x+3.0:
			_camera_bad+=count
	if _observe and is_instance_valid(hero) and hero.health!=_last_life:
		var near:Array=[]
		for foe:ForestEnemy in stage.enemies:
			if is_instance_valid(foe) and foe.active and absf(foe.position.x-hero.position.x)<320:
				near.append([foe.kind,foe.position,foe.get("action")])
		print("GOLPE V4 ",_last_life,"→",hero.health," pie=",hero.position," fauna=",near," roca=",_active_rock.rock_x if is_instance_valid(_active_rock) else -1)
		_last_life=hero.health

func _run()->void:
	live=OS.get_environment("RUINAS_EXPANSION_LIVE")=="1"
	var hz:=int(OS.get_environment("SUPER_DIEGO_TEST_HZ"))
	Engine.physics_ticks_per_second=hz if hz in [30,60] else 60
	root.size=_viewport_size()
	root.content_scale_size=root.size
	_capture_dir=OS.get_environment("RUINAS_EXPANSION_CAPTURE")
	if not _capture_dir.is_empty():DirAccess.make_dir_recursive_absolute(_capture_dir)
	var requested:=int(OS.get_environment("RUINAS_SUITE"))
	for phase:int in ([requested] if requested in [1,2,3] else [1,2,3]):
		var scratch:="user://ruinas-expansion-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
		var id:="world_03_level_%02d"%phase
		main=(load(ForestAdventureCatalog.scene_for(id,LevelProgress.new(scratch))) as PackedScene).instantiate()
		main.collection_progress=CollectionProgress.new(scratch+".collection")
		root.add_child(main)
		current_scene=main
		main.progress=LevelProgress.new(scratch)
		stage=main.stage
		hero=main.player
		if not live:_isolate_fauna()
		await _configure_controls()
		await step(15)
		var e:Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
		var chapters:Array=stage.get_meta(&"ruins_expansion_challenges_v4",[])
		check(chapters.size()==7 and e.get("chapters",[]).size()==7,id+": siete capítulos físicos")
		check(stage.level_keys.size()==3 and stage.checkpoint_positions().size()==2 and stage.total_leaves+stage.total_crystals+stage.fragments.size()==[74,80,86][phase-1] and stage.has_meta(&"campaign_fork_routes_v2"),id+": invariantes de misión y V3")
		if e.is_empty() or chapters.is_empty():
			await CLEANUP.retire_scene(self,main)
			continue
		hero.respawn(Vector2(float(e.start)-70,585))
		await step(16)
		_observe=true
		_last_life=hero.health
		_camera_bad=0
		_supports=0
		if not await _walk(float(e.start)+30):
			check(false,id+": entrada desde orilla anterior")
			await CLEANUP.retire_scene(self,main)
			continue
		var start_tick:=ticks
		var ok:=true
		for chapter:Dictionary in chapters:
			var before:=ticks
			for site:Dictionary in chapter.obstacles:
				if not await _site(site):
					ok=false
					print("FALLO V4 ",site.id," modo=",site.mode," pie=",hero.position," salud=",hero.health)
					break
			if ok:
				var end_x:float=minf(float(chapter.end)-25.0,stage.DEFINITION.goal.x-265.0)
				ok=await _walk(end_x)
			print("CAPITULO V4 ",chapter.id," s=",float(ticks-before)/Engine.physics_ticks_per_second," pie=",hero.position," salud=",hero.health," OK=",ok)
			if not check(ok and not hero.dead,id+" "+str(chapter.id)+": continuidad física"):
				break
		var seconds:=float(ticks-start_tick)/Engine.physics_ticks_per_second
		print("RUTA V4 ",id," vivo=",live," hz=",Engine.physics_ticks_per_second," view=",root.size," segundos=",seconds," salud=",hero.health," fin=",hero.position," eventos=",_events," apoyos=",_supports," cámara_fuera=",_camera_bad," OK=",ok)
		check(ok and not hero.dead and hero.position.x>=stage.DEFINITION.goal.x-300 and hero.is_on_floor(),id+": banco del portón desde entrada sin recolocar")
		check(_supports>=10,id+": apoyos móviles reales en secuencia")
		if live:check(_only_touch and _masks_intact and _max_immunity<=hero.tuning.invulnerability_seconds+.02,id+": controles y daño intactos")
		_observe=false
		_input_clear()
		await CLEANUP.retire_scene(self,main)
	print("RUINAS EXPANSION: %d comprobaciones, %d fallos."%[checks,failures])
	quit(0 if failures==0 else 1)

func _walk(x:float,allow_jump:=true,limit_s:=17.0)->bool:
	var jam:=0
	for t in ceili(limit_s*Engine.physics_ticks_per_second):
		if hero.dead:return false
		var d:=x-hero.position.x
		if absf(d)<13.0 and absf(hero.velocity.x)<35.0:
			if hero.is_on_floor():
				_input_clear()
				return true
		_guide(x)
		if allow_jump and absf(d)>35.0:
			var dir:=signf(d)
			if hero.is_on_floor():
				var ray:=PhysicsRayQueryParameters2D.create(hero.global_position-Vector2(0,12),hero.global_position+Vector2(dir*minf(57.0,absf(d)),-12),1)
				var hit:=stage.get_world_2d().direct_space_state.intersect_ray(ray)
				if not hit.is_empty() or (hero.is_on_wall() and absf(hero.velocity.x)<45.0):
					_input_jump()
				elif _threat(dir):
					_input_jump()
				jam=jam+1 if absf(hero.velocity.x)<25.0 else 0
				if jam>Engine.physics_ticks_per_second/2:
					_input_jump()
					jam=0
			elif hero.jumps_used<2 and hero.velocity.y> -30.0 and _threat(dir):
				_input_jump()
		await step(1)
	_input_clear()
	print("WALK detenido ",hero.position," x=",x)
	return false

func _threat(dir:float)->bool:
	if is_instance_valid(_active_rock) and _active_rock.state==2:
		var at:Vector2=_active_rock.position+Vector2(_active_rock.rock_x,-34)
		var off:=at-hero.position
		if absf(off.x)<220 and absf(off.y)<110:
			return true
	if live:
		for foe:ForestEnemy in stage.enemies:
			if not is_instance_valid(foe) or not foe.active:
				continue
			var d:=foe.position-hero.position
			if foe.is_flyer():
				if d.x*dir> -65.0 and d.x*dir<225.0 and d.y> -150.0 and d.y<100.0:
					return true
			elif d.x*dir>12.0 and d.x*dir<174.0 and d.y> -45 and d.y<100:
				return true
	return false

func _site(site:Dictionary)->bool:
	var left:Vector2=site.left
	var right:Vector2=site.right
	if not await _walk(left.x-25.0):return false
	match str(site.mode):
		"G","S","T","E":
			var movers:Array=site.movers
			for mover:ForestMovingPlatform in movers:
				if not await _board(mover):
					print("EMBARQUE fallo ",mover.name," posición ",mover.position," pie ",hero.position)
					return false
				_supports+=1
				if mover.mode=="T":
					for attempt in 3:
						if not mover.carries(hero) and not await _board(mover):return false
						_input_clear()
						_set_down(true)
						for i in Engine.physics_ticks_per_second*5:
							await step(1)
							if mover.progress>.96:break
							if hero.dead or not mover.carries(hero):break
						_input_clear()
						if mover.progress>=.90 and mover.carries(hero):break
					if mover.progress<.90 or not mover.carries(hero):return false
					await _shot("torno",mover)
				elif mover.mode=="G":
					for i in Engine.physics_ticks_per_second*6:
						if mover.carries(hero) and mover.position.y<=right.y+62.0:break
						if hero.dead: return false
						await step(1)
					await _shot("pozo",mover)
				elif mover.mode=="S":
					# Dos frames de contacto bastan para observar inicio de peso;
					# no sumar una espera de demostración al cronómetro.
					await step(3)
			var last:ForestMovingPlatform=movers.back()
			for i in Engine.physics_ticks_per_second*6:
				if hero.dead:return false
				if hero.is_on_floor() and hero.position.y-right.y<113.0 and absf(hero.position.x-(right.x+35.0))<325.0:break
				if last.carries(hero):
					_guide(last.position.x+last.definition.width*.28)
				await step(1)
			_input_clear()
			return await _hop_static(Vector2(right.x+36.0,right.y))
		"P":
			var press:Node2D=site.press
			if not await _walk(press.position.x-108.0):return false
			if press.manual:_set_down(true)
			for i in Engine.physics_ticks_per_second*8:
				await step(1)
				if press.open_progress>=.70:break
			if press.open_progress<.65:return false
			_input_clear()
			return await _walk(right.x+28.0,false)
		"A":
			_set_down(true)
			var passed:=await _walk(right.x+25.0,false)
			_input_clear()
			return passed
		"R":
			_active_rock=site.rock
			var passed:=await _walk(right.x+25.0)
			_active_rock=null
			return passed
	return false

func _board(deck:ForestMovingPlatform)->bool:
	for attempt in 4:
		if hero.dead:return false
		if deck.carries(hero):
			_input_clear()
			return true
		# Esperar únicamente si las cotas reales son inalcanzables.
		_input_clear()
		for t in Engine.physics_ticks_per_second*6:
			var dx:=absf(deck.position.x-hero.position.x)-deck.definition.width*.36
			if hero.is_on_floor() and dx<270 and hero.position.y-deck.position.y<120:break
			if hero.dead:return false
			await step(1)
		if not hero.is_on_floor():continue
		var dir:=signf(deck.position.x-hero.position.x)
		var second:=false
		_input_jump()
		for t in Engine.physics_ticks_per_second*3:
			var x:=deck.position.x-dir*minf(49.0,deck.definition.width*.28)
			_guide(x)
			await step(1)
			if deck.carries(hero):
				_input_clear()
				return true
			if hero.dead:return false
			if not second and not hero.is_on_floor() and hero.jumps_used<2 and hero.velocity.y>=-15.0 and (hero.position.y>deck.position.y-10.0 or absf(hero.position.x-x)>65):
				_input_jump()
				second=true
			if hero.is_on_floor() and t>5:break
		_input_clear()
		if hero.position.y>680.0:
			# Volver desde el foso por sus propios pies hasta el alcance
			# lateral del cuerpo; no recolocar ni subir sin saltar.
			await _walk(deck.definition.start_position.x,false,5)
	return false

func _hop_static(goal:Vector2)->bool:
	for attempt in 3:
		if hero.dead:return false
		if hero.is_on_floor() and absf(hero.position.y-goal.y)<7 and absf(hero.position.x-goal.x)<60:
			return await _walk(goal.x)
		if not hero.is_on_floor():
			for i in Engine.physics_ticks_per_second*3:
				await step(1)
				if hero.is_on_floor():break
		if not hero.is_on_floor():return false
		_input_jump()
		var second:=false
		for i in Engine.physics_ticks_per_second*3:
			_guide(goal.x)
			await step(1)
			if hero.dead:return false
			if not second and not hero.is_on_floor() and hero.jumps_used<2 and hero.velocity.y>=-15 and (hero.position.y>goal.y-12 or absf(hero.position.x-goal.x)>67):
				_input_jump()
				second=true
			if hero.is_on_floor() and i>5:break
		_input_clear()
	return hero.is_on_floor() and absf(hero.position.y-goal.y)<7 and absf(hero.position.x-goal.x)<45

func _shot(kind:String,mover:ForestMovingPlatform)->void:
	if _capture_dir.is_empty() or DisplayServer.get_name()=="headless" or _shots.has(kind):return
	if not mover.carries(hero):return
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	image.save_png(_capture_dir+"/"+kind+".png")
	_shots[kind]=true
