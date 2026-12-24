extends "res://tools/tests/test_sky_live_route_v5.gd"
## Cada opción parte de la misma isla, fauna viva, sin reinstalar al héroe
## entre el despegue y la recepción. Los pasos se miden por controlador.
var tracked := {}
var wrong_lane := 0
var route_id := ""
var territory := Rect2()
var sample_count := 0

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="): tick_rate=int(arg.trim_prefix("--ticks="))
		if arg=="--compact": compact=true
	Engine.physics_ticks_per_second=tick_rate
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	for p in [1,2,3]:
		for branch in [0,1]:
			game=load("res://game/boot/campaign/world_07/level_%02d.tscn"%p).instantiate()
			game.collection_progress=CollectionProgress.new("user://sky-v2-test-%d"%Time.get_ticks_usec())
			root.add_child(game)
			current_scene=game
			stage=game.stage
			hero=game.player
			flight=stage.flight
			hero.controls.full_jump=true
			hero.controls.automatic_run=true
			var fork:Dictionary=stage.get_meta(&"campaign_fork_routes_v2")[0]
			var route:Dictionary=fork.routes[branch]
			route_id="%s/%s"%[fork.id,route.id]
			territory=route.territory
			tracked={}
			wrong_lane=0
			sample_count=0
			var own=stage.enemies.filter(func(e):return str(e.fork_route_id)==route_id)
			_check(own.size()>=2,"%s dos encuentros propios (%d)"%[route_id,own.size()])
			_check(not (fork.routes[0].territory as Rect2).intersects(fork.routes[1].territory),route_id+" territorios disjuntos")
			var index:int=[3,4,3][p-1]
			var health:=hero.health
			hero.respawn(fork.start-Vector2(12,2))
			prior_health=hero.health
			await _step(8)
			var ok:=false
			if branch==0:
				crossing_low=true
				ok=await _lower(fork,route)
				crossing_low=false
			else:
				ok=await _fly(index)
			print("V2 CIELO %s cruce=%s salud=%d->%d muestras=%d vistos=%s rival=%d pies=%s"%[route_id,ok,health,hero.health,sample_count,tracked.keys(),wrong_lane,hero.position])
			_check(ok and not hero.dead,route_id+" reencuentro físico")
			_check(not tracked.is_empty(),route_id+" encuentro vivo detectado")
			_check(wrong_lane==0,route_id+" adversario no percibe desde otra ruta")
			hero.controls.clear_virtual()
			await AUDIO.flush(self)
			current_scene=null
			game.queue_free()
			await process_frame
	print("CIELO V2: %d comprobaciones, %d fallos"%[checks,failures])
	quit(0 if failures==0 else 1)

func _step(count:int)->void:
	for i in count:
		await physics_frame
		if not is_instance_valid(hero) or not is_instance_valid(stage):continue
		if not territory.has_point(hero.position):continue
		sample_count+=1
		for e in stage.enemies:
			if not is_instance_valid(e) or not e.active or e.fork_route_id==&"":continue
			if str(e.fork_route_id)==route_id:
				if e.can_see_player() or e.action in [BiomeEnemy.Action.TELL,BiomeEnemy.Action.STRIKE]:
					tracked[e.spawn_index]=true
			elif e.can_see_player():
				wrong_lane+=1

func _lower(fork:Dictionary,route:Dictionary)->bool:
	var beds:Array=route.supports
	var previous:=Rect2(fork.start-Vector2(140,0),Vector2(174,100))
	for deck:Rect2 in beds:
		if absf(previous.end.x-deck.position.x)<2.0 and absf(previous.position.y-deck.position.y)<3.0:
			if not await _walk_on_safe(deck.position.x+58.0,deck):
				return false
		else:
			if not await _walk_on_safe(previous.end.x-40,previous):
				return false
			if not await _jump_to_deck(deck,Vector2(deck.position.x+58,deck.position.y)):
				return false
		previous=deck
	if not await _walk_on_safe(previous.end.x-32,previous):
		return false
	return await _jump_to_deck(Rect2(fork.merge-Vector2(34,0),Vector2(200,100)),fork.merge)

func _walk_on_safe(aim:float,bed:Rect2)->bool:
	for i in tick_rate*6:
		if hero.dead or flight.opened:return false
		_guide(aim)
		if hero.is_on_floor():
			if absf(hero.position.y-bed.position.y)<4 and absf(hero.position.x-aim)<12:
				return true
			for e in stage.enemies:
				if not is_instance_valid(e) or not e.active or str(e.fork_route_id)!=route_id:continue
				var diff:Vector2=e.position-hero.position
				if absf(diff.y)<90 and absf(diff.x)<130 and signf(diff.x)==signf(aim-hero.position.x):
					hero.controls.request_tap_jump()
					break
		await _step(1)
	print("V2 bajo no anduvo ",hero.position," objetivo ",aim," apoyo ",bed)
	return false

func _jump_to_deck(deck:Rect2,target:Vector2)->bool:
	hero.controls.request_tap_jump()
	var launch_y:=hero.position.y
	var airborne:=false
	var extra:=false
	for i in tick_rate*4:
		if hero.dead or flight.opened:return false
		_guide(target.x)
		await _step(1)
		if not hero.is_on_floor():
			airborne=true
			if not extra and target.y<launch_y-90.0 and hero.jumps_used==1 and hero.velocity.y>-30.0 and (hero.position.y>target.y-20 or absf(hero.position.x-target.x)>85):
				hero.controls.request_tap_jump()
				extra=true
		elif airborne and absf(hero.position.y-deck.position.y)<4 and hero.position.x>deck.position.x-18 and hero.position.x<deck.end.x+18:
			return await _walk_on_safe(target.x,deck)
	print("V2 bajo no aterrizó ",hero.position," destino ",deck)
	return false
