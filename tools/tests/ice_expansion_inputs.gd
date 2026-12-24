extends RefCounted
## Conductor por entradas reales. Lee siluetas/alturas y estado visible
## de los mecanismos; no altera jugador, fauna, llaves ni portón.
var stage:ForestStage
var hero:DiegoPlayer
var tick:=60
var jump_cd:=0
var evade_cd:=0
var live:=true
var verbose:=false

func cross(tree:SceneTree,target:ForestStage,player:DiegoPlayer,combat:bool=true,trace:bool=false)->Dictionary:
	stage=target
	hero=player
	tick=Engine.physics_ticks_per_second
	live=combat
	verbose=trace
	var course:Node=stage.get_node("CordilleraAmpliadaV4")
	var meta:Dictionary=stage.get_meta("campaign_expansion_v4")
	var begin:float=stage.seconds
	var idx:=0
	var last_hp:=hero.health
	var last_x:=hero.position.x
	var stagnation:=0
	var floor_count:=0
	var last_print:=0
	var last_slot:=stage.active_checkpoint_index
	jump_cd=0
	evade_cd=0
	hero.controls.automatic_run=true
	hero.controls.full_jump=true
	for frame in range(tick*240):
		if hero.dead:break
		if hero.is_on_floor():floor_count+=1
		while idx<course.events.size() and hero.position.x>=course.events[idx].end.x-5:
			var done:Dictionary=course.events[idx]
			if verbose:print("CELL ",course.phase,"/",idx," ",done.kind," t=",stage.seconds-begin," hp=",hero.health," at=",hero.position)
			idx+=1
		if hero.position.x>meta.goal.x-175:break
		if hero.position.x>last_x+12:
			stagnation=0
			last_x=hero.position.x
		else:stagnation+=1
		hero.controls.set_virtual_axis(1)
		jump_cd=maxi(0,jump_cd-1)
		evade_cd=maxi(0,evade_cd-1)
		if idx<course.events.size():_cross_cell(course.events[idx])
		if stagnation>tick*2 and jump_cd==0:_jump()
		if verbose and frame-last_print>tick*10:
			last_print=frame
			print("PROGRESS ",course.phase,"/",idx," ",hero.position," vel=",hero.velocity," floor=",hero.is_on_floor()," jumps=",hero.jumps_used," stalled=",stagnation)
		await tree.physics_frame
		await tree.process_frame
		if hero.health!=last_hp:
			print("HIT ",course.phase,"/",idx," at=",hero.position," hp=",hero.health)
			last_hp=hero.health
		if stage.active_checkpoint_index!=last_slot:
			last_slot=stage.active_checkpoint_index
			if tree.has_method("_extension_checkpoint"):
				await tree.call("_extension_checkpoint",last_slot)
		if stagnation>tick*14:break
	hero.controls.clear_virtual()
	var elapsed:float=stage.seconds-begin
	var complete:bool=idx==course.events.size() and hero.position.x>meta.goal.x-175 and not hero.dead
	print("RESULT W4-",course.phase," t=",elapsed," at=",hero.position," cell=",idx," hp=",hero.health," floor=",floor_count,
		" machines=",course.machines.filter(func(m):return m.contact_observed).size(),"/",course.machines.size(),
		" plugs=",course.machines.filter(func(m):return m.released).size())
	return {"complete":complete,"elapsed":elapsed,"cells":idx,"floor":floor_count}

func _cross_cell(e:Dictionary)->void:
	var x:=hero.position.x
	var y:=hero.position.y
	var floor_now:=hero.is_on_floor()
	if e.has("left"):
		var a:Vector2=e.left
		var b:Vector2=e.right
		var m:Node=e.get("machine")
		if is_instance_valid(m) and m.mode=="sled" and m.carries(hero):
			if hero.position.x<b.x-90:
				hero.controls.set_virtual_axis(0)
				return
		if floor_now and x>=a.x-58 and x<b.x-20 and jump_cd==0:
			_jump()
			return
		if not floor_now and hero.jumps_used==1 and x>a.x-8 and x<b.x-14 and hero.velocity.y>-70 and jump_cd==0:
			_jump()
			return
		if is_instance_valid(m) and m.mode=="plug" and not m.released and floor_now and absf(x-(a.x-94))<42 and jump_cd==0:
			_jump();return
		if floor_now and x> b.x-65 and y>b.y+25 and jump_cd==0:
			_jump();return
	if live and floor_now and evade_cd==0 and jump_cd==0:
		for enemy in stage.enemies:
			if not is_instance_valid(enemy) or not enemy.active or not enemy.entrance_ready:continue
			var d:Vector2=enemy.global_position-hero.global_position
			if d.x>-20 and d.x<152 and d.y>=-60 and d.y<45:
				_jump()
				evade_cd=tick
				return
			for shot:Dictionary in enemy._attacks:
				var gap:Vector2=shot.point-(hero.global_position-Vector2(0,44))
				if absf(gap.x)<110 and absf(gap.y)<50 and gap.x*float(shot.velocity.x)<0:
					_jump();evade_cd=tick;return
	if e.has("hazard"):
		var h:Node=e.hazard
		if e.kind=="icicle":
			var d:float=h.global_position.x-x
			if d>95 and d<500 and h.state in [h.State.WARNING,h.State.FALLING,h.State.IMPACT]:
				hero.controls.set_virtual_axis(.18)
		elif e.kind in ["avalanche","plate"]:
			var d:float=h.global_position.x+h.center.x-x
			if d>0 and d<205 and h.state in [h.State.WARNING,h.State.MOVING] and floor_now and jump_cd==0:
				_jump()

func _jump()->void:
	hero.controls.request_tap_jump()
	jump_cd=maxi(1,int(tick*.18))
