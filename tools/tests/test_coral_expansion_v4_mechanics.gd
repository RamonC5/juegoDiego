extends SceneTree
## Diagnóstico físico focal de la mecánica nueva; las posiciones iniciales
## controladas no se confunden con la ruta completa del selector.
const CLEAN:=preload("res://tools/tests/audio_cleanup.gd")
var checks:=0
var failures:=0
var rate:=60

func _initialize()->void:_run.call_deferred()

func _check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1
	print(("OK " if ok else "FALLO ")+label)

func _ticks(n:int)->void:
	for i in n:
		await physics_frame
		await process_frame

func _run()->void:
	for a:String in OS.get_cmdline_user_args():
		if a.begins_with("--ticks="):rate=int(a.trim_prefix("--ticks="))
	Engine.physics_ticks_per_second=rate
	var compact:=OS.get_cmdline_user_args().has("--compact")
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	for phase in [1,2,3]:
		var scene:Node2D=(load("res://game/boot/coral_level_%02d.tscn"%phase) as PackedScene).instantiate()
		var save:="user://coral-expansion-mechanic-%d-%d"%[OS.get_process_id(),phase]
		scene.progress=LevelProgress.new(save)
		scene.collection_progress=CollectionProgress.new(save+".c")
		root.add_child(scene);current_scene=scene
		scene.settings.left_handed=compact;scene._apply_settings()
		await _ticks(5)
		var stage:CoralStage=scene.stage
		var hero:DiegoPlayer=scene.player
		var decks:=get_nodes_in_group(&"coral_expansion_weighted").filter(func(n):return stage.is_ancestor_of(n))
		var flows:=get_nodes_in_group(&"coral_expansion_current").filter(func(n):return stage.is_ancestor_of(n))
		_check(decks.size()>=2,"2-%d dos cubiertas físicas nuevas"%phase)
		_check(not stage.get_meta(&"campaign_expansion_v4",{}).is_empty(),"2-%d contrato de la ampliación"%phase)
		if decks.size()>=2:
			var deck:ForestMovingPlatform=decks[0]
			var other:ForestMovingPlatform=deck.get("companion") as ForestMovingPlatform
			var initial:=deck.global_position.y
			var other_initial:=other.global_position.y if is_instance_valid(other) else 0.0
			hero.respawn(deck.global_position-Vector2(0,8))
			hero.controls.clear_virtual()
			await _ticks(roundi(rate*.90))
			var shift:=deck.global_position.y-initial
			var linked:=other.global_position.y-other_initial if is_instance_valid(other) else 0.0
			_check(deck.carries(hero) and int(deck.get("load_samples"))>0 and shift>=8.0,
				"2-%d el contacto de pie cambia la cubierta %.2fpx"%[phase,shift])
			_check(absf(hero.global_position.y-deck.global_position.y)<12 and not hero.controls.swimming,
				"2-%d traslado real de Diego sobre soporte emergido"%phase)
			if not bool(deck.get("floats")):
				_check(linked< -35.0 and absf(shift+linked)<=2.0,"2-%d contrapesos responden en oposición %.2f / %.2f"%[phase,shift,linked])
			else:_check(deck.global_position.y<=CoralWater.BEACH_SURFACE and shift<=18.0,"2-%d casco no vuela ni se hunde sin transición"%phase)
			var before:=deck.global_position
			paused=true
			await _ticks(maxi(3,roundi(rate*.25)))
			_check(before.distance_to(deck.global_position)<.1,"2-%d la pausa congela el apoyo"%phase)
			paused=false
			hero.controls.request_tap_jump()
			await _ticks(roundi(rate*.45))
			_check(hero.global_position.y<before.y-48.0 and deck.global_position.y<before.y-4.0,
				"2-%d salto real libera carga y recupera apoyo"%phase)
			hero.controls.clear_virtual()
		_check(flows.size()>=1,"2-%d corriente pulsada nueva"%phase)
		if not flows.is_empty():
			var current:Node2D=flows[0]
			var water:CoralWater=current.get("water")
			var bands:Array=current.get("ranges")
			var band:Vector4=bands[0]
			var p:=Vector2.INF
			var room:Dictionary=water.get_meta(&"coral_expansion_relief",{})
			for f:float in [.65,.55,.72,.42,.80]:
				for depth:float in [410,280,540,160,490]:
					var trial:=Vector2(water.position.x+lerpf(band.x,band.y,f),water.surface_y()+depth)
					if stage._relief_item_clear(room,trial-Vector2(0,49),58):
						p=trial;break
				if p.is_finite():break
			_check(p.is_finite(),"2-%d origen focal de nado libre"%phase)
			if not p.is_finite():
				await CLEAN.retire_scene(self,scene)
				continue
			# Inicio controlado en claro acuático, nunca sostener coordenadas
			# después de comenzar; la velocidad es respuesta del motor.
			hero.respawn(p)
			hero.controls.set_virtual_swim_direction(Vector2.ZERO)
			var least:=INF;var greatest:=-INF
			var moving:=0;var valid:=0;var dry:=0
			for i in range(roundi(rate*6.2)):
				await _ticks(1)
				var force:=water.current_at(p.y,p.x)
				least=minf(least,force);greatest=maxf(greatest,force)
				if hero.swim_water==water:
					valid+=1
					if absf(hero.velocity.x)>8.0:moving+=1
					if hero.global_position.y<water.surface_y()-.5:dry+=1
			_check(greatest-least>48.0 and int(current.get("cycles"))>0,"2-%d marea modifica el campo físico %.1f..%.1f"%[phase,least,greatest])
			_check(valid>rate and moving>rate*.5 and dry==0,"2-%d deriva real bajo agua, no desplazamiento de posición ni nado seco"%phase)
		var ext:Dictionary=stage.get_meta(&"campaign_expansion_v4")
		if phase==2:
			var lift:ForestMovingPlatform=null
			for candidate:ForestMovingPlatform in stage.moving_platforms:
				if candidate.definition.start_position.x>float(ext.start) and String(candidate.definition.platform_id).begins_with("coral_v9_lift"):
					lift=candidate;break
			_check(is_instance_valid(lift),"2-2 polipasto nuevo presente y físico")
			if is_instance_valid(lift):
				hero.respawn(lift.global_position-Vector2(0,8));hero.controls.clear_virtual()
				var high:=INF;var low:=-INF;var contacts:=0
				for t in range(roundi(rate*6.2)):
					await _ticks(1)
					if lift.carries(hero):
						contacts+=1;high=minf(high,hero.global_position.y);low=maxf(low,hero.global_position.y)
				_check(contacts>rate and low-high>65.0 and not hero.dead,
					"2-2 polipasto transporta al pasajero realmente %.2fpx"%[low-high])
		if phase in [1,3]:
			var machine:Node2D=null
			for child:Node in stage.get_children():
				if child is Node2D and child.global_position.x>float(ext.start) and String(child.name).begins_with("CostaV9_"+("wash" if phase==1 else "spout")):
					machine=child;break
			_check(is_instance_valid(machine),"2-%d rompiente/surgencia nueva y física"%phase)
			if is_instance_valid(machine):
				if phase==1:
					machine.reset_route(Vector2.ZERO)
					hero.respawn(machine.global_position-Vector2(0,35));hero.controls.clear_virtual()
					await _ticks(roundi(rate*.45))
					var origin:=hero.global_position
					await _ticks(roundi(rate*2.55))
					_check(int(machine.get("wave_hits"))==1 and hero.global_position.x-origin.x>2 and not hero.dead,"2-1 la cresta empuja por contacto")
				else:
					var water:CoralWater=machine.get("medium")
					machine.reset_route(Vector2.ZERO);machine.set("clock",1.1)
					hero.respawn(machine.global_position-Vector2(0,36))
					hero.controls.clear_virtual()
					await _ticks(6)
					var origin_y:=hero.global_position.y
					var force:=0.0;var highest:=origin_y
					for i in range(roundi(rate*.85)):
						hero.controls.set_virtual_swim_direction(Vector2(clampf((machine.global_position.x-hero.global_position.x)/28.0,-.5,.5),0))
						await _ticks(1)
						if hero.swim_water==water:
							force=minf(force,water.vertical_current_at(hero.global_position.x,hero.global_position.y))
							highest=minf(highest,hero.global_position.y)
					_check(force< -34.0 and highest<origin_y-20.0 and not hero.dead,"2-3 surgencia mueve el nadador %.2fpx/s"%force)
		await CLEAN.retire_scene(self,scene)
	await CLEAN.flush(self)
	print("CORAL V4 MECÁNICAS %d/%d, fallos=%d · %d Hz"%[checks-failures,checks,failures,rate])
	quit(1 if failures>0 else 0)
