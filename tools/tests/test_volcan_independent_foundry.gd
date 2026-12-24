extends SceneTree
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var checks:=0
var failures:=0
var rate:=60
var compact:=false
var hero:DiegoPlayer
var stage:ForestStage
var route_id:=""
var territory:=Rect2()
var tracked:={}
var wrong_lane:=0
var samples:=0

func _initialize():run.call_deferred()
func check(ok:bool,msg:String)->void:
	checks+=1
	failures+=int(not ok)
	if not ok:print("FALLO ",msg)

func step()->void:
	await physics_frame
	if territory.has_point(hero.position):
		samples+=1
		for e in stage.enemies:
			if not is_instance_valid(e) or not e.active or e.fork_route_id==&"":continue
			if str(e.fork_route_id)==route_id:
				if e.can_see_player() or e.action in [BiomeEnemy.Action.TELL,BiomeEnemy.Action.STRIKE]:tracked[e.spawn_index]=true
			elif e.can_see_player():wrong_lane+=1

func guide(x:float)->void:
	var dx:=x-(hero.position.x+hero.velocity.x*0.14)
	hero.controls.set_virtual_axis(clampf(dx/32.0,-1.0,1.0))

func approach(x:float,y:float)->bool:
	for i in rate*5:
		if hero.dead:return false
		guide(x)
		if hero.is_on_floor() and absf(hero.position.y-y)<4.0 and absf(hero.position.x-x)<12:
			return true
		if hero.is_on_floor():
			for e in stage.enemies:
				if not is_instance_valid(e) or not e.active or str(e.fork_route_id)!=route_id:continue
				var d:Vector2=e.position-hero.position
				if absf(d.y)<95 and absf(d.x)<125 and signf(d.x)==signf(x-hero.position.x):
					hero.controls.request_tap_jump()
					break
		await step()
	print("No approach ",hero.position," want ",Vector2(x,y)," salud ",hero.health)
	return false

func hop(target:Vector2)->bool:
	hero.controls.request_tap_jump()
	var air:=false
	var extra:=false
	for i in rate*4:
		if hero.dead:return false
		guide(target.x)
		await step()
		if not hero.is_on_floor():
			air=true
			if not extra and hero.jumps_used==1 and hero.velocity.y>-90.0 and (hero.position.y>target.y-30 or absf(hero.position.x-target.x)>110):
				hero.controls.request_tap_jump()
				extra=true
		elif air:
			if absf(hero.position.y-target.y)<5 and absf(hero.position.x-target.x)<120:
				return await approach(target.x,target.y)
			if absf(hero.position.x-target.x)<120 and hero.position.y<target.y-50:
				continue
			print("No salto ",hero.position," want ",target," HP ",hero.health)
			return false
	return false

func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):rate=int(arg.trim_prefix("--ticks="))
		if arg=="--compact":compact=true
	Engine.physics_ticks_per_second=rate
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	for phase in [1,2,3]:
		for branch in [0,1]:
			var game=load("res://game/boot/campaign/world_08/level_%02d.tscn"%phase).instantiate()
			game.collection_progress=CollectionProgress.new("user://volcan-v2-test-%d"%Time.get_ticks_usec())
			root.add_child(game)
			current_scene=game
			stage=game.stage
			hero=game.player
			hero.controls.full_jump=true
			hero.controls.automatic_run=true
			var fork:Dictionary=stage.get_meta(&"campaign_fork_routes_v2")[0]
			var route:Dictionary=fork.routes[branch]
			route_id="%s/%s"%[fork.id,route.id]
			territory=route.territory
			tracked={}
			wrong_lane=0
			samples=0
			check(stage.enemies.filter(func(e):return str(e.fork_route_id)==route_id).size()>=2,route_id+" encuentros propios")
			hero.respawn(fork.start-Vector2(0,2))
			for tick in 8:await step()
			var ok:=true
			if branch==0:
				for pt:Vector2 in route.waypoints:
					if not await approach(pt.x,pt.y):
						ok=false
						break
			else:
				var boxes:Array[Rect2]=[]
				boxes.assign(route.supports)
				boxes.sort_custom(func(a:Rect2,b:Rect2):return a.position.x<b.position.x)
				var last:=Rect2(fork.start-Vector2(100,0),Vector2(120,50))
				for box in boxes:
					var launch:=minf(last.end.x-24.0,box.position.x-32.0)
					if launch>hero.position.x+20 and not await approach(launch,last.position.y):
						ok=false
						break
					var t:=Vector2(box.position.x+minf(65.0,box.size.x*0.5),box.position.y)
					if not await hop(t):
						ok=false
						break
					last=box
				if ok:
					ok=await hop(fork.merge)
			print("V2 VOLCAN %s cruce=%s salud=%d muestras=%d vistos=%s rival=%d pies=%s"%[route_id,ok,hero.health,samples,tracked.keys(),wrong_lane,hero.position])
			check(ok and not hero.dead,route_id+" reencuentro físico")
			check(not tracked.is_empty(),route_id+" encuentro vivo")
			check(wrong_lane==0,route_id+" otro brazo no puede percibir")
			hero.controls.clear_virtual()
			await AUDIO.flush(self)
			current_scene=null
			game.queue_free()
			await process_frame
	print("VOLCAN V2: %d comprobaciones, %d fallos"%[checks,failures])
	quit(0 if failures==0 else 1)
