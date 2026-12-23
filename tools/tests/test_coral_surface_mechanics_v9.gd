extends "res://tools/tests/test_forest_route.gd"
## Focos de física de Costa V9 en las escenas reales. Se colocan las
## posiciones iniciales de cada maniobra y se aísla fauna; después se
## usa el cuerpo/mandos reales sin trucar la física. La ruta viva se
## comprueba por separado.
const CLEANUP:=preload("res://tools/tests/audio_cleanup.gd")
var rate:=60
var compact:=false
var scratch:="user://coral-surface-v9-%d" % Time.get_ticks_usec()


func _run()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fps="):
			rate=int(arg.trim_prefix("--fps="))
		if arg=="--compact":
			compact=true
	Engine.physics_ticks_per_second=rate
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	for number in range(1,4):
		main=(load("res://game/boot/coral_level_%02d.tscn" % number) as PackedScene).instantiate()
		main.collection_progress=CollectionProgress.new(scratch+".collection")
		root.add_child(main)
		current_scene=main
		stage=main.stage
		hero=main.player
		await step(6)
		for enemy in stage.enemies:
			enemy.active=false
			enemy.set_physics_process(false)
			enemy.collision_layer=0
			enemy._contact.monitoring=false
			enemy._stomp.collision_layer=0
		for predator in stage.hunters:
			predator.defeated=true
		hero.controls.full_jump=true
		main.settings.menu_reduced_motion=compact
		main._apply_settings()
		var mechanics: Array=stage.get_meta(&"coral_v9_surface_mechanisms",[])
		var boats: Array=get_nodes_in_group(&"coral_v9_transport").filter(func(t):return t.floats)
		var lifts: Array=get_nodes_in_group(&"coral_v9_transport").filter(func(t):
			return not t.floats and not t.visual_only and absf(t.definition.start_position.x-t.definition.end_position.x)<10.0 and absf(t.definition.start_position.y-t.definition.end_position.y)>100.0)
		check(not boats.is_empty(),"2-%d barca física V9 instalada" % number)
		if not boats.is_empty():
			await _boat(boats[0],number)
		if number==2:
			check(not lifts.is_empty(),"2-2 cabrestante físico V9 instalado")
			if not lifts.is_empty():
				await _lift(lifts[0])
		if number in [1,3]:
			var washes:=mechanics.filter(func(m):return m.kind==&"wash")
			var spouts:=mechanics.filter(func(m):return m.kind==&"spout")
			var landings:=mechanics.filter(func(m):return m.kind==&"landing")
			check(washes.size()>=2 and washes.any(func(w):return is_instance_valid(w.wave_target)),"2-%d olas sobre plataformas de superficie reales" % number)
			check(spouts.size()==1 and landings.size()==2,"2-%d surgencia y dos recepciones de cascada" % number)
			if not washes.is_empty():
				await _wave(washes[0],number)
			if spouts.size()==1 and landings.size()==2:
				await _spout(spouts[0],landings,number)
		for water: CoralWater in stage.dive_waters:
			if not is_equal_approx(water.surface_y(),CoralWater.BEACH_SURFACE):
				failures+=1
		check(hero.health==3 and not hero.dead,"2-%d recorrido focal sin daño" % number)
		await CLEANUP.retire_scene(self,main)
		main=null
		stage=null
		hero=null
	await CLEANUP.flush(self)
	print("CORAL V9 MECANISMOS ",rate," Hz compact=",compact,": ",checks," comprobaciones, ",failures," fallos")
	quit(int(failures>0))


func _ray(a: Vector2,b: Vector2)->Dictionary:
	var query:=PhysicsRayQueryParameters2D.create(a,b,1,[hero.get_rid()])
	return stage.get_world_2d().direct_space_state.intersect_ray(query)


func _boat(boat: Node2D,number: int)->void:
	boat.reset_cycle()
	boat.elapsed=boat.definition.stop_seconds+boat.definition.travel_seconds*0.25
	await step(3)
	hero.respawn(boat.position+Vector2(42,-28))
	await step(roundi(rate*0.34))
	var start_x: float=boat.position.x
	var max_dx := 0.0
	var max_tilt:=0.0
	var max_normal_error:=0.0
	var max_heave:=0.0
	var contacts:=0
	var normal_samples:=0
	for tick in roundi(rate*2.0):
		await step(1)
		max_dx=maxf(max_dx,absf(boat.position.x-start_x))
		max_tilt=maxf(max_tilt,absf(boat.rotation))
		max_heave=maxf(max_heave,absf(boat.position.y-boat.definition.start_position.y))
		if boat.carries(hero):
			contacts+=1
		if tick%5==0:
			var surface: Vector2=boat.to_global(Vector2.ZERO)
			var hit:=_ray(surface-Vector2(0,32),surface+Vector2(0,35))
			if not hit.is_empty() and hit.collider==boat:
				normal_samples+=1
				max_normal_error=maxf(max_normal_error,absf(hit.position.y-surface.y))
	print("BOAT 2-",number," displacement=",max_dx," tilt=",rad_to_deg(max_tilt)," heave=",max_heave," contact_frames=",contacts," ray=",normal_samples," error=",max_normal_error)
	check(max_dx>100.0 and contacts>=roundi(rate*0.60),"2-%d el casco transporta al jugador por contacto" % number)
	check(max_tilt>0.015 and max_tilt<=0.080 and max_heave>2.0,"2-%d cabeceo e inclinación reales, limitados" % number)
	check(normal_samples>4 and max_normal_error<5.0,"2-%d dibujo y colisión viajan juntos" % number)
	var at: Vector2=boat.position
	var t: float=boat.heave_clock
	main._toggle_pause()
	await step(roundi(rate*0.3))
	check(boat.position.is_equal_approx(at) and is_equal_approx(boat.heave_clock,t),"2-%d pausar congela oleaje y casco" % number)
	main._resume()
	await step(3)
	# El farol recupera a Diego en tierra ANTES de reiniciar la barca;
	# no se mide trim con un pasajero aún apoyado al siguiente tick.
	hero.respawn(stage.respawn_position)
	boat.reset_cycle()
	await step(2)
	check(absf(boat.rotation)<0.001 and absf(boat.trim)<0.1 and boat.position.distance_to(boat.definition.start_position)<3.0,"2-%d reset repone la barca" % number)


func _lift(lift: Node2D)->void:
	lift.reset_cycle()
	lift.elapsed=lift.definition.stop_seconds*0.2
	await step(3)
	hero.respawn(lift.position-Vector2(0,28))
	await step(roundi(rate*0.43))
	var start_y:float=lift.position.y
	var max_y:=0.0
	var contacts:=0
	for i in roundi(rate*(lift.definition.travel_seconds+0.9)):
		await step(1)
		if lift.carries(hero):
			contacts+=1
			max_y=maxf(max_y,absf(lift.position.y-start_y))
	print("LIFT ",lift.definition.platform_id," travel with passenger=",max_y," frames ",contacts)
	check(contacts>rate*0.7 and max_y>80.0,"2-2 cabrestante anclado eleva físicamente a Diego")
	check(is_instance_valid(lift._rig) and lift._rig.get_child_count()>=3,"2-2 mástil, polea y apoyo del ascensor existen")


func _wave(wave: Node2D,number:int)->void:
	wave.reset_route(Vector2.ZERO)
	hero.respawn(wave.global_position-Vector2(0,35))
	await step(roundi(rate*0.45))
	check(wave._on_support(hero),"2-%d Diego aterriza físicamente en la isleta lavada" % number)
	var origin:=hero.position
	var max_push:=0.0
	for i in roundi(rate*2.55):
		await step(1)
		max_push=maxf(max_push,hero.position.x-origin.x)
	print("WAVE 2-",number," hits=",wave.wave_hits," displacement=",max_push," at ",wave.global_position," deck=",wave.wave_target)
	check(wave.wave_hits==1 and max_push>2.0 and hero.health==3,"2-%d la cresta empuja por contacto una vez, sin daño oculto" % number)
	var now:float=wave.clock
	main._toggle_pause()
	await step(roundi(rate*0.32))
	check(is_equal_approx(wave.clock,now),"2-%d ola congelada al pausar" % number)
	main._resume()
	await step(2)
	# Dejar que llegue la misma ola desde un nuevo intento. El salto
	# empieza antes del alcance: durante la cresta no hay contacto.
	wave.reset_route(Vector2.ZERO)
	hero.respawn(wave.global_position-Vector2(0,32))
	await step(roundi(rate*0.45))
	var entered_air:=false
	var max_height:=0.0
	for i in roundi(rate*3.1):
		var p:float=wave.wave_phase()
		if p>1.26 and p<1.46 and not entered_air:
			hero.controls.set_virtual_action(&"jump",true)
		if p>1.46:
			hero.controls.set_virtual_action(&"jump",false)
		if p>1.84 and p<1.93:
			hero.controls.set_virtual_action(&"jump",true)
		if p>2.06:
			hero.controls.set_virtual_action(&"jump",false)
		await step(1)
		entered_air=entered_air or not hero.is_on_floor()
		max_height=maxf(max_height,wave.global_position.y-hero.global_position.y)
	hero.controls.clear_virtual()
	print("WAVE DODGE ",number," hits ",wave.wave_hits," max height ",max_height)
	check(entered_air and max_height>50.0 and wave.wave_hits==0,"2-%d el salto evita la ola real" % number)
	stage.biome_respawned.emit(origin)
	check(wave.wave_hits==0 and is_zero_approx(wave.clock),"2-%d señal real de recuperación reinicia la rompiente" % number)


func _spout(spout: Node2D,landings: Array,number: int)->void:
	spout.reset_route(Vector2.ZERO)
	spout.clock=1.1
	hero.respawn(spout.global_position-Vector2(0,36))
	await step(6)
	var start:=hero.global_position
	var max_lift:=0.0
	var best_force:=0.0
	for i in roundi(rate*0.85):
		hero.controls.set_virtual_swim_direction(Vector2(clampf((spout.global_position.x-hero.global_position.x)/28.0,-0.5,0.5),0))
		await step(1)
		best_force=minf(best_force,spout.medium.vertical_current_at(hero.global_position.x,hero.global_position.y))
		max_lift=maxf(max_lift,start.y-hero.position.y)
	hero.controls.clear_virtual()
	print("SPOUT ",number," displacement=",max_lift," vertical force=",best_force)
	check(hero.swim_water==spout.medium and best_force<-34 and max_lift>20.0,"2-%d el flujo de la surgencia acelera de verdad el ascenso" % number)
	# El agua sigue horizontal y las dos plataformas son cuerpos reales.
	for deck: Node2D in landings:
		var at:=deck.global_position
		var hit:=_ray(at-Vector2(0,60),at+Vector2(0,65))
		check(not hit.is_empty() and hit.collider==deck and absf(hit.position.y-at.y)<5.0,"2-%d cascada: recepción física coincide con arte" % number)
	hero.respawn(landings[0].global_position-Vector2(0,24))
	await step(roundi(rate*0.35))
	var target:Vector2=landings[1].global_position
	var landed:=false
	hero.controls.set_virtual_action(&"jump",true)
	for i in roundi(rate*1.35):
		hero.controls.set_virtual_axis(clampf((target.x-hero.position.x-hero.velocity.x*absf(hero.velocity.x)/4200.0)/26.0,-1.0,1.0))
		await step(1)
		if rides_floor(landings[1]):
			landed=true
			break
	hero.controls.clear_virtual()
	check(landed and hero.swim_water==null,"2-%d saltar desde la primera recepción hasta la terraza alta" % number)
