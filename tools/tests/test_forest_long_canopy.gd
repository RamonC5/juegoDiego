extends SceneTree
## Dos corredores largos independientes. Escenas reales, contacto y tacto.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var game: Node2D
var hero: DiegoPlayer
var stage: ForestStage
var move_at: Vector2
var tap_at: Vector2
var axis := 0.0
var checks := 0
var failures := 0
var ticks := 60
var compact := false
var live := true
var lane_id: StringName
var opposite_id: StringName
var observed_strikes := 0
var wrong_strikes := 0
var hidden_detection := 0
var active_foes: Dictionary = {}
var covered: Rect2
var distance_live := 0.0
var last_x := 0.0
var tracking := false
var own_detections:=0
var scratch := "user://bosque-forks-%d" % Time.get_ticks_usec()

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])

func _tick(count: int = 1) -> void:
	for i in count:
		await physics_frame
		if tracking:
			_track()

func _track() -> void:
	if covered.has_point(hero.position):
		distance_live += maxf(hero.position.x - last_x,0.0)
	last_x=hero.position.x
	for e: ForestEnemy in stage.enemies:
		if not is_instance_valid(e) or not e is BiomeEnemy:
			continue
		var foe:=e as BiomeEnemy
		var n:=foe.strike_count
		if foe.fork_route_id==lane_id:
			observed_strikes+=maxi(0,n-int(active_foes.get(foe.spawn_index,0)))
			if covered.has_point(hero.position) and foe.forest_seen: own_detections+=1
		elif foe.fork_route_id==opposite_id:
			if covered.has_point(hero.position): wrong_strikes+=maxi(0,n-int(active_foes.get(foe.spawn_index,0)))
			if covered.has_point(hero.position) and foe.forest_seen:
				hidden_detection+=1
		active_foes[foe.spawn_index]=n

func _touch(index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	root.push_input(event, true)

func _jump() -> void:
	_touch(1, tap_at, true)
	_touch(1, tap_at, false)

func _move(value: float) -> void:
	var desired := signf(value)
	if desired == axis:
		return
	if axis != 0:
		_touch(0, move_at, false)
	axis = desired
	if axis == 0:
		return
	_touch(0, move_at, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = move_at + Vector2(axis * float(game.touch._travel), 0)
	root.push_input(drag, true)

func _approach(x: float) -> void:
	var v := hero.velocity.x
	var brake := 2400.0 if hero.is_on_floor() else 1100.0
	var projected := hero.position.x + v * absf(v) / (2.0 * brake)
	var dx := x - projected
	_move(0.0 if absf(dx) < 12.0 else signf(dx))

func _on_support(support: Node2D) -> bool:
	if not hero.is_on_floor():
		return false
	for i in hero.get_slide_collision_count():
		var hit := hero.get_slide_collision(i)
		if hit.get_collider() == support and hit.get_normal().y < -0.75:
			return true
	return false

func _place(start: Vector2) -> void:
	_move(0)
	hero.respawn(start - Vector2(0, 3.0))
	# No se amplía invulnerabilidad: en live se respetan daño y fauna activos.
	await _tick(8)

func _visible_body() -> bool:
	var frame := root.get_visible_rect()
	var transform := hero.get_canvas_transform()
	return frame.grow(-1.0).has_point(transform*hero.global_position) and frame.grow(-1.0).has_point(transform*(hero.global_position-Vector2(0,98)))

func _settle(at:Vector2,support:Node2D) -> bool:
	var stable:=0
	for i in range(ticks*2):
		_approach(at.x)
		await _tick()
		if hero.dead: return false
		if _on_support(support) and absf(hero.position.x-at.x)<55:
			stable+=1
			if stable>=ceili(float(ticks)*.13):
				_move(0)
				return true
		else: stable=0
	_move(0)
	return false

func _hop(at:Vector2,support:Node2D) -> bool:
	# Mantén la horizontal; un segundo salto se pulsa por separación y
	# desnivel realmente observados, no por una coordenada impuesta.
	if hero.is_on_floor(): _jump()
	var extra:=false
	var best:=hero.position.y
	var before:=hero.position
	for i in range(ticks*(6 if live else 4)):
		_approach(at.x)
		await _tick()
		if hero.dead or hero.position.x < before.x-450: return false
		best=minf(best,hero.position.y)
		if _on_support(support):
			_move(0)
			return true
		if not extra and hero.jumps_used==1 and hero.velocity.y > -190.0 \
				and (hero.position.y>at.y-28 or absf(hero.position.x-at.x)>92):
			_jump()
			extra=true
		if i>ticks/2 and hero.is_on_floor():
			if not live: break
			# Si el combate obliga a aterrizar en la rama anterior, no se
			# teletransporta ni se vuelve a crear al enemigo: reintentar el salto.
			if hero.position.y>at.y+280: break
			if hero.velocity.y>=0 and i%maxi(1,ticks/10)==0:
				_jump()
				extra=false
	print("No alcanzó ",support.name," desde ",before," a ",at," ; pies=",hero.position," min_y=",best," salud=",hero.health)
	_move(0)
	return false

func _near_threat() -> bool:
	if not live: return false
	for enemy:ForestEnemy in stage.enemies:
		if not is_instance_valid(enemy) or enemy.fork_route_id!=lane_id: continue
		var relative:Vector2=enemy.position-hero.position
		if absf(relative.y)<95 and relative.x>-55 and relative.x<145: return true
	return false

func _run_to_merge(fork:Dictionary,low:bool) -> bool:
	var before:=hero.position
	for i in range(ticks*35):
		if hero.position.x < fork.merge.x-150:
			_move(1)
		else:
			_approach(fork.merge.x)
		if hero.is_on_floor():
			var jump_now:bool=_near_threat() and hero.position.x<fork.merge.x-110
			if low:
				for root_body:ForestPlatform in fork.roots:
					var dx:=root_body.position.x-hero.position.x
					if dx>0 and dx<120 and hero.position.y>=root_body.position.y-10:
						jump_now=true
			if jump_now: _jump()
		await _tick()
		if hero.dead or hero.position.x < before.x-500: return false
		if absf(hero.position.x-fork.merge.x)<24 and hero.is_on_floor() and absf(hero.position.y-600)<8:
			_move(0)
			return true
	_move(0)
	print("No alcanzó reunión ",fork.merge,"; pies ",hero.position," salud ",hero.health)
	return false

func _scene(phase:int) -> void:
	var progress:=LevelProgress.new(scratch)
	var path:=ForestAdventureCatalog.scene_for("world_01_level_%02d"%phase,progress)
	game=(load(path) as PackedScene).instantiate()
	game.collection_progress=CollectionProgress.new(scratch+".c")
	root.add_child(game)
	current_scene=game
	stage=game.stage; hero=game.player
	hero.health_changed.connect(func(hp:int):
		if tracking: print("  salud ",hp," en ",hero.position))
	game.settings.classic_touch=true
	game.settings.legacy_touch_zones=true
	game.settings.left_handed=compact
	game.settings.menu_reduced_motion=compact
	game._apply_settings()
	hero.controls.automatic_run=true
	hero.controls.full_jump=true
	await _tick(8)
	var area:Vector2=game.touch.size
	move_at=Vector2(area.x*(.25 if compact else .75),area.y*.66)
	tap_at=Vector2(area.x*(.80 if compact else .20),area.y*.66)
	if not live:
		for enemy:ForestEnemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer=0
			enemy._stomp.collision_layer=0
			enemy._contact.set_deferred("monitoring",false)

# Prueba de combate independiente del viaje. Se coloca al personaje UNA
# vez en un apoyo real de la ruta para presentar una oportunidad de ataque,
# sin máscaras, réplicas ni inmunidad artificial. El resto del ataque es real.
func _test_attack(route:Dictionary,phase:int,lane:int)->bool:
	var spec:Dictionary=route.encounters[0] if lane==0 or phase!=3 else route.encounters[1]
	var selected:BiomeEnemy
	var closest:=INF
	for enemy:ForestEnemy in stage.enemies:
		if enemy is BiomeEnemy and enemy.kind==spec.kind and enemy.fork_route_id==lane_id:
			var d:=enemy.position.distance_squared_to(spec.position)
			if d<closest:
				closest=d; selected=enemy
	if selected==null:return false
	var spawn:Vector2=spec.position+Vector2(85.0,0)
	if lane==1:
		spawn.x+=40.0
	await _place(spawn)
	var start_hp:=hero.health
	var initial_strikes:=selected.strike_count
	var own_hit:=false
	for i in range(ticks*6):
		await _tick()
		if selected.strike_count>initial_strikes and hero.health<start_hp:
			own_hit=true;break
		if hero.dead:break
	var foreign:=0
	for enemy:ForestEnemy in stage.enemies:
		if enemy is BiomeEnemy and enemy.fork_route_id==opposite_id:
			foreign+=(enemy as BiomeEnemy).strike_count
	print("  contacto de combate ",selected.kind," ataques=",selected.strike_count-initial_strikes," salud=",start_hp,"→",hero.health," ataques opuestos=",foreign)
	return own_hit and foreign==0

func _run() -> void:
	var only_phase:=0
	var combat:=false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="): ticks=int(arg.trim_prefix("--ticks="))
		elif arg=="--compact": compact=true
		elif arg=="--isolated": live=false
		elif arg=="--combat": combat=true
		elif arg.begins_with("--phase="): only_phase=int(arg.trim_prefix("--phase="))
	Engine.physics_ticks_per_second=ticks
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	for phase in [1,2,3]:
		if only_phase!=0 and only_phase!=phase:continue
		for lane in [0,1]:
			await _scene(phase)
			var forks:Array=stage.get_meta(&"campaign_fork_routes_v2",[])
			_check(forks.size()==1,"%d: sector largo"%phase)
			if forks.is_empty():quit(2);return
			var fork:Dictionary=forks[0]
			var route:Dictionary=fork.routes[lane]
			lane_id=StringName("%s/%s"%[fork.id,route.id])
			opposite_id=StringName("%s/%s"%[fork.id,fork.routes[1-lane].id])
			covered=route.territory
			var families:Dictionary={}; var count:=0;var other_count:=0
			for foe:ForestEnemy in stage.enemies:
				families[foe.kind]=true
				if foe.fork_route_id==lane_id:count+=1
				elif foe.fork_route_id==opposite_id:other_count+=1
			_check(families.size()==phase+2 and count>=2 and other_count>=2,"%s: familias=%d, fauna territorial %d/%d"%[lane_id,families.size(),count,other_count])
			_check(stage.level_keys.size()==3 and stage.checkpoint_positions().size()==2 and stage.collectibles.size()+stage.fragments.size()==[74,80,86][phase-1],str(lane_id)+": misión y colección")
			if combat:
				_check(await _test_attack(route,phase,lane),str(lane_id)+": ataque real y pérdida de salud, otra vía inactiva")
				await AUDIO.flush(self)
				game.queue_free(); await process_frame; await physics_frame
				continue
			await _place(fork.start)
			_check(hero.is_on_floor(),str(lane_id)+": inicio compartido")
			observed_strikes=0;wrong_strikes=0;hidden_detection=0;own_detections=0;distance_live=0;active_foes.clear();last_x=hero.position.x;tracking=true
			var okay:=true; var contacts:=0
			if lane==0:
				for i in fork.supports.size():
					if i>0 and fork.supports[i-1] is ForestPlatform and (fork.supports[i-1] as ForestPlatform).dimensions.x>400:
						var wide:ForestPlatform=fork.supports[i-1]
						var launch_x:=wide.position.x+wide.dimensions.x-78.0
						for j in range(ticks*3):
							_approach(launch_x)
							if live and hero.is_on_floor() and _near_threat(): _jump()
							await _tick()
							if absf(hero.position.x-launch_x)<37 and _on_support(wide):break
						_move(0)
					var target:Vector2=route.waypoints[i]
					if live and fork.supports[i] is ForestPlatform:
						var deck:ForestPlatform=fork.supports[i]
						# No aterrizar obligatoriamente sobre el centro ocupado de
						# la rama. El borde libre permite decidir si saltar al foe.
						for enemy:ForestEnemy in stage.enemies:
							if is_instance_valid(enemy) and enemy.fork_route_id==lane_id and absf(enemy.position.y-target.y)<85 and absf(enemy.position.x-target.x)<deck.dimensions.x*.5:
								target.x=deck.position.x+(112 if deck.dimensions.x>=300 and deck.dimensions.x<400 else 54)
								break
					if not await _hop(target,fork.supports[i]):
						okay=false;break
					contacts+=1
					if live:
						await _tick(2)
					elif not await _settle(target,fork.supports[i]):
						print("No se asentó ",fork.supports[i].name," ",hero.position," salud ",hero.health)
						okay=false;break
				_check(okay and contacts==fork.supports.size(),"%s: %d/%d apoyos físicos"%[lane_id,contacts,fork.supports.size()])
			if okay: okay=await _run_to_merge(fork,lane==1)
			tracking=false
			_check(okay and hero.health>0,"%s: reunión real, salud=%d"%[lane_id,hero.health])
			_check(distance_live>covered.size.x*.65,"%s: recorrido propio %.0fpx de %.0f"%[lane_id,distance_live,covered.size.x])
			if live:
				_check(own_detections>0 and wrong_strikes==0 and hidden_detection==0,"%s: detección propia=%d, ataques propios=%d, opuestos=%d, detecciones cruzadas=%d"%[lane_id,own_detections,observed_strikes,wrong_strikes,hidden_detection])
			_move(0)
			await AUDIO.flush(self)
			game.queue_free(); await process_frame; await physics_frame
	print("BOSQUE DOS AVENTURAS %d Hz compacto=%s fauna=%s: %d comprobaciones, %d fallos"%[ticks,compact,live,checks,failures])
	await AUDIO.flush(self)
	quit(int(failures!=0))
