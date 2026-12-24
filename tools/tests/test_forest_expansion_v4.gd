extends "res://tools/tests/test_forest_long_canopy.gd"
## V4: escenas de aventura reales y mandos clásicos. La colocación sólo
## prepara una prueba; el desplazamiento sobre cada vano utiliza la física.
var mode_test:="traverse"
var travel_ticks:=0
var count_contacts:=0
var seen_modes:Dictionary={}
var transport:=true
var boarded_guides:=0
var seen_fauna:Dictionary={}
var striking_fauna:Dictionary={}

func _step(count:int=1)->void:
	await _tick(count)
	travel_ticks+=count
	if live:
		for foe:ForestEnemy in stage.enemies:
			if not is_instance_valid(foe) or not foe is BiomeEnemy or not foe.has_meta(&"campaign_expansion_v4"):continue
			if foe.forest_seen:seen_fauna[foe.spawn_index]=true
			if foe.strike_count>0:striking_fauna[foe.spawn_index]=foe.strike_count

func _feet(body:Node2D)->Vector2:
	if body is ForestPlatform:return body.position+Vector2(body.dimensions.x*.5,0)
	return body.position

func _ground(at:Vector2)->ForestPlatform:
	for body in stage.get_children():
		if body is ForestPlatform and body.is_ground and absf(body.position.y-at.y)<2 and 			at.x>body.position.x and at.x<body.position.x+body.dimensions.x:
			return body
	return null

func _walk(at:Vector2,roots:Array)->bool:
	for i in range(ticks*16):
		_approach(at.x)
		if hero.is_on_floor():
			for r:Rect2 in roots:
				var dx:=r.position.x-hero.position.x
				if dx>0 and dx<95 and absf(hero.position.y-r.end.y)<20:
					_jump()
			if live:
				for foe:ForestEnemy in stage.enemies:
					if not is_instance_valid(foe) or not foe.active:continue
					var d:=foe.position-hero.position
					if d.x>0 and d.x<125 and absf(d.y)<108: _jump()
		await _step()
		if hero.dead:return false
		if hero.is_on_floor() and absf(hero.position.x-at.x)<16 and absf(hero.position.y-at.y)<9:
			_move(0)
			return true
	_move(0)
	print("  marcha incompleta: ",at," pies ",hero.position," salud=",hero.health)
	return false

func _jump_to(body:Node2D,at:Vector2=Vector2.INF,single:bool=false)->bool:
	# La referencia dinámica cambia de posición de forma real durante el
	# salto; la corrección sigue su centro, no una trayectoria pregrabada.
	var origin:=hero.position
	var dynamic:=at==Vector2.INF
	var extra:=false
	var highest:=origin.y
	for i in range(ticks*5):
		var destination:=_feet(body) if dynamic else at
		_approach(destination.x)
		if _on_support(body) and absf(hero.position.x-destination.x)<60:
			count_contacts+=1
			if body.has_meta(&"forest_expansion_mode"):
				seen_modes[body.get_meta(&"forest_expansion_mode")]=true
			_move(0)
			return true
		if hero.is_on_floor() and (i==0 or i%maxi(1,ticks/10)==0):
			_jump()
			extra=false
		elif not single and not extra and hero.jumps_used==1 and hero.velocity.y>-190 and 			(hero.position.y>destination.y-35 or absf(hero.position.x-destination.x)>74):
			_jump()
			extra=true
		await _step()
		highest=minf(highest,hero.position.y)
		if hero.dead or hero.position.y>hero.fall_limit_y-18:return false
	_move(0)
	print("  salto incompleto: ",body.name," desde ",origin," hacia ",_feet(body) if dynamic else at,
		"; pies ",hero.position," min_y ",highest," salud=",hero.health)
	return false

func _cross(gap:Dictionary,roots:Array)->bool:
	var left:Vector2=gap.left
	var right:Vector2=gap.right
	if not await _walk(left+Vector2(-32,0),roots):return false
	if transport and gap.mode=="guia":
		return await _ride_guide(gap)
	for body:Node2D in gap.supports:
		if not await _jump_to(body):return false
	# A pie siempre existe apoyo; los troncos y lianas se prueban además
	# en ensayos focales sobre su contacto real.
	var at:=right+Vector2(56,0)
	var bank:=_ground(at)
	if not is_instance_valid(bank):
		print("  banco de recepción ausente ",at)
		return false
	return await _jump_to(bank,at)

func _ride_guide(gap:Dictionary)->bool:
	var guide:Node2D=gap.movers[0]
	var right:Vector2=gap.right
	# Esperamos un transporte que se aproxima a una recepción física;
	# el tiempo no se impone: la condición de embarque es la distancia.
	if not gap.supports.is_empty():
		if not await _jump_to(gap.supports[0]):return false
	for i in range(ticks*22):
		if absf(guide.position.x-hero.position.x)<105 and guide.position.y-hero.position.y>-164:
			break
		await _step()
	if not await _jump_to(guide):return false
	var distance:=0.0
	var from:=hero.position.x
	for i in range(ticks*26):
		if not guide.carries(hero):
			print("  guía perdió contacto ",hero.position," salud=",hero.health)
			if not live:return false
			# Recibir un golpe no convierte el transporte en jaula. Usar
			# las raíces estáticas que permiten continuar sin otro respawn.
			var candidates:Array=gap.supports
			var target:Node2D
			var distance_to:=INF
			for b:Node2D in candidates:
				var p:=_feet(b)
				if p.x<hero.position.x-160:continue
				if absf(p.x-hero.position.x)<distance_to:
					distance_to=absf(p.x-hero.position.x)
					target=b
			if not is_instance_valid(target):return false
			if not await _jump_to(target):return false
			for b:Node2D in candidates:
				if _feet(b).x>hero.position.x+70 and not await _jump_to(b):return false
			var safe:=right+Vector2(56,0)
			return await _jump_to(_ground(safe),safe)
		distance=maxf(distance,absf(hero.position.x-from))
		if guide.position.x>right.x-172:
			break
		await _step()
	_check(distance>80,"tronco guiado: transporte físico en ruta %.1f px"%distance)
	boarded_guides+=1
	var at:=right+Vector2(56,0)
	return await _jump_to(_ground(at),at)

func _traverse(m:Dictionary,phase:int)->void:
	# Comenzar antes de la antigua puerta y verificar que no sigue
	# bloqueando ni completando el intento. No dar llaves por código.
	await _place(m.old_goal-Vector2(205,0))
	_check(await _walk(Vector2(float(m.start)+60,600),[]),"1-%d: se atraviesa la antigua meta física"%phase)
	_check(not stage.completed and stage.collected_keys.is_empty(),"1-%d: la meta anterior no concede victoria"%phase)
	travel_ticks=0
	count_contacts=0
	seen_modes.clear()
	seen_fauna.clear()
	striking_fauna.clear()
	boarded_guides=0
	for chapter:Dictionary in m.chapters:
		var before:=travel_ticks
		var reached:=true
		for gap:Dictionary in chapter.tests:
			if not await _cross(gap,chapter.roots):
				reached=false
				break
		# Algunos límites están en juntas contiguas de suelo. Apoyar el
		# pie en el banco antes de cruzar al capítulo siguiente.
		if reached:
			var end:Vector2=chapter.end
			if chapter==m.chapters.back():end.x=minf(end.x,m.goal.x-175)
			reached=await _walk(end-Vector2(28,0),chapter.roots)
		_check(reached,"%s: %.2f segundos activos; pies %s; salud %d"%[chapter.id,float(travel_ticks-before)/ticks,hero.position,hero.health])
		if not reached:
			break
	print("  TIEMPO V4 1-%d: %.3f s; contactos %d; modos dinámicos tocados %s; salud=%d"%( [phase,float(travel_ticks)/ticks,count_contacts,seen_modes.keys(),hero.health]))
	print("  guías utilizadas ",boarded_guides)
	if live:print("  fauna nueva: ",seen_fauna.size()," percepciones, ",striking_fauna.size()," atacantes, ",stage.defeated_enemies," derrotados")
	_check(hero.position.x>m.goal.x-250 and not hero.dead,"1-%d: recorrido añadido continuo hasta antes del portón"%phase)
	# El presupuesto se reporta explícitamente; ruta geométrica con
	# fauna aislada no demuestra primera partida ni combate humano.
	if transport and not live:
		_check(float(travel_ticks)/ticks>=105 and float(travel_ticks)/ticks<=135,"1-%d: 105–135 s de recorrido activo"%phase)

func _find(m:Dictionary,kind:String)->Dictionary:
	for chapter:Dictionary in m.chapters:
		for gap:Dictionary in chapter.tests:
			for mover:Node2D in gap.movers:
				if mover.mode==kind:return {"mover":mover,"gap":gap}
	return {}

func _up_held(down:bool)->void:
	_move(0)
	_touch(0,move_at,down)
	if down:
		var drag:=InputEventScreenDrag.new()
		drag.index=0
		drag.position=move_at-Vector2(0,float(game.touch._travel)*1.5)
		root.push_input(drag,true)

func _test_vine(m:Dictionary,phase:int)->void:
	var vine:ForestSwingingVine
	var gap:Dictionary
	for chapter:Dictionary in m.chapters:
		for site:Dictionary in chapter.tests:
			if not site.vines.is_empty():
				vine=site.vines[0]
				gap=site
				break
		if is_instance_valid(vine):break
	if not is_instance_valid(vine):_check(false,"liana ausente");return
	# Desde el fondo real, un salto doble y la acción Arriba por arrastre
	# alcanzan el nudo. No se asigna attached_vine ni se elimina el suelo.
	await _place(Vector2(vine.position.x,820))
	_up_held(true)
	_jump()
	for i in range(ticks*4):
		await _step()
		if hero.attached_vine==vine:break
		if hero.jumps_used==1 and hero.velocity.y>-150 and not hero.is_on_floor():_jump()
		elif hero.is_on_floor() and i%maxi(1,ticks/10)==0:_jump()
	_check(hero.attached_vine==vine,"1-%d: Arriba y salto alcanzan la liana desde fondo físico"%phase)
	_up_held(false)
	if hero.attached_vine!=vine:return
	var start:=hero.position
	var drift:=0.0
	for i in ticks:
		await _step()
		drift=maxf(drift,hero.position.distance_to(start))
	_check(hero.attached_vine==vine and drift>35.0,"liana: desplazamiento real %.1f px con Diego agarrado"%drift)
	_move(1)
	_jump()
	for i in ticks*3:
		await _step()
		if hero.is_on_floor():break
	_move(0)
	_check(not is_instance_valid(hero.attached_vine) and hero.is_on_floor() and not hero.dead,"liana: suelta y aterriza voluntariamente")

func _test_mount(m:Dictionary)->void:
	var mount:=stage.forest_ride_mount
	if not is_instance_valid(mount):_check(false,"Ramón ausente");return
	var gap:Dictionary=m.chapters[0].tests[0]
	var bank:=Vector2(gap.left.x-220,600)
	# Preparación en un claro como el respawn nativo; a partir de aquí
	# Acción, aproximación, salto y reversión sin recolocar pasajero.
	await _place(bank)
	mount.reset_for_respawn(bank)
	_touch(2,move_at,true)
	_touch(2,move_at,false)
	await _step(8)
	_check(mount.rider==hero,"Ramón: se monta con Acción real en claro nuevo")
	if mount.rider!=hero:return
	var crossed:=await _cross(gap,[])
	_check(crossed and mount.rider==hero,"Ramón: cruza primer vano sin desmontar")
	var right:Vector2=gap.right
	# Probar retorno al banco anterior con el mismo salto original.
	var at:Vector2=gap.left-Vector2(55,0)
	var returned:=await _jump_to(_ground(at),at)
	_check(returned and mount.rider==hero and not hero.dead,"Ramón: salto inverso y mismo apoyo en regreso")

func _different_physics(m:Dictionary,phase:int)->void:
	for kind in ["pulso","balance","presion","flexion","guia"]:
		var site:=_find(m,kind)
		_check(not site.is_empty(),"1-%d: mecanismo propio %s"%[phase,kind])
		if site.is_empty():continue
		var body:Node2D=site.mover
		body.reset_motion()
		# Única colocación diagnóstica, por encima de una colisión real.
		# Se deja caer de forma nativa y se registra el apoyo.
		var at:=body.position+Vector2(body.width*.29 if kind=="balance" else 0,-10)
		await _place(at)
		var loaded:=false
		for i in ticks:
			await _step()
			if body.carries(hero):
				loaded=true;break
		_check(loaded,"%s: contacto superior auténtico"%kind)
		var from:=body.position
		var rot:=body.rotation
		var partner_y:float=body.partner.position.y if is_instance_valid(body.partner) else 0.0
		var old_hero:=hero.position
		var max_delta:=0.0
		var max_angle:=0.0
		var pair_delta:=0.0
		var passenger_delta:=0.0
		var contact_ticks:=0
		for i in range(ceili(float(ticks)*1.5)):
			await _step()
			max_delta=maxf(max_delta,body.position.distance_to(from))
			max_angle=maxf(max_angle,absf(body.rotation-rot))
			if is_instance_valid(body.partner):pair_delta=maxf(pair_delta,partner_y-body.partner.position.y)
			passenger_delta=maxf(passenger_delta,hero.position.distance_to(old_hero))
			contact_ticks+=int(body.carries(hero))
		var moved:=max_angle>.035 if kind=="balance" else max_delta>22
		_check(moved and contact_ticks>ticks*.35,"%s: movimiento físico con pasajero %.1f px / %.3f rad, ticks de carga %d, pasajero %.1f"%( [kind,max_delta,max_angle,contact_ticks,passenger_delta]))
		if kind=="presion":_check(pair_delta>28.0,"presión: la compañera asciende %.1f px"%pair_delta)
		if kind=="guia":_check(passenger_delta>40.0,"guía: plataforma transporta el cuerpo de Diego")
		var pos:=body.position
		var angle:float=body.rotation
		game._open_menu("Pausa y controles",false)
		await _step(12)
		_check(body.position.distance_to(pos)<.1 and absf(body.rotation-angle)<.001,kind+": pausa congela apoyo")
		game._resume()
		_jump()
		await _step(ticks/4)
		_check(not body.carries(hero) and not hero.dead,kind+": salida voluntaria con Salto")
	# Recuperación de caída: desde suelo inferior, atravesar dos raíces
	# unilaterales y volver al banco sin teletransporte intermedio.
	var gap:Dictionary=m.chapters[1].tests[0]
	await _place(Vector2(gap.left.x+72,820))
	var recovered:=await _jump_to(gap.rescue[0],Vector2.INF,true)
	if recovered:recovered=await _jump_to(gap.rescue[2],Vector2.INF,true)
	var shore:Vector2=gap.left-Vector2(55,0)
	if recovered:recovered=await _jump_to(_ground(shore),shore)
	_check(recovered,"1-%d: rescate desde fondo físico a orilla izquierda"%phase)
	await _place(Vector2(gap.right.x-72,820))
	recovered=await _jump_to(gap.rescue[1],Vector2.INF,true)
	if recovered:recovered=await _jump_to(gap.rescue[3],Vector2.INF,true)
	shore=gap.right+Vector2(55,0)
	if recovered:recovered=await _jump_to(_ground(shore),shore)
	_check(recovered,"1-%d: rescate desde fondo físico a orilla derecha"%phase)
	await _test_vine(m,phase)
	if phase==2:await _test_mount(m)
	var motion:Node2D=_find(m,"flexion").mover
	var old_ids:=stage.collected_keys.duplicate()
	stage.respawn_player()
	await _step(3)
	_check(motion.position.distance_to(motion.rest_position)<.1 and is_zero_approx(motion.rotation) and stage.collected_keys==old_ids,
		"1-%d: respawn nativo rearma apoyo posterior y preserva llaves"%phase)

func _test_fauna(m:Dictionary,phase:int)->void:
	# La primera escena sí se recorre sin quitar máscaras, cuerpos ni
	# conductas. A continuación una plaza distinta ofrece un ataque
	# positivo y otro ejemplar demuestra que puede esquivarse el golpe.
	await _place(Vector2(float(m.start)+60,600))
	seen_fauna.clear()
	striking_fauna.clear()
	var chapter:Dictionary=m.chapters[0]
	var crossed:=true
	for gap:Dictionary in chapter.tests:
		if not await _cross(gap,chapter.roots):
			crossed=false;break
	_check(crossed and not hero.dead,"1-%d: primera escena atravesada con fauna real; salud %d, vistos %d, atacantes %d"%[phase,hero.health,seen_fauna.size(),striking_fauna.size()])
	var selected:BiomeEnemy
	for foe:ForestEnemy in stage.enemies:
		if is_instance_valid(foe) and foe is BiomeEnemy and foe.kind=="lenguin" and foe.has_meta(&"campaign_expansion_v4") and foe.position.x>m.start+5000:
			selected=foe;break
	_check(is_instance_valid(selected),"1-%d: plaza terrestre nueva preparada"%phase)
	if not is_instance_valid(selected):return
	var enemy_start:=selected.position
	var rest:=Vector2(enemy_start.x-165,enemy_start.y)
	await _place(rest)
	var initial_hp:=hero.health
	var strike_start:=selected.strike_count
	var seen:=false
	var chase:=0.0
	for i in ticks*6:
		await _step()
		seen=seen or selected.forest_seen
		chase=maxf(chase,absf(enemy_start.x-selected.position.x))
		if hero.health<initial_hp and selected.strike_count>strike_start:break
	_check(seen and chase>12.0,"1-%d: adquisición real y persecución %.1f px"%[phase,chase])
	_check(selected.strike_count>strike_start and hero.health<initial_hp,"1-%d: golpe verdadero de Lengüín, vida %d→%d"%[phase,initial_hp,hero.health])
	# Segunda plaza, lejos de la anterior. Colocación diagnóstica una
	# sola vez y salto al ver el gesto; el enemigo conserva su ataque.
	var other:BiomeEnemy
	for foe:ForestEnemy in stage.enemies:
		if is_instance_valid(foe) and foe is BiomeEnemy and foe.kind=="lenguin" and foe.has_meta(&"campaign_expansion_v4") and foe.position.x>selected.position.x+1200:
			other=foe;break
	if not is_instance_valid(other):return
	var dodge_at:=Vector2.INF
	for dx in [other._direction*115.0,-other._direction*115.0,other._direction*155.0,-other._direction*155.0,-195.0,195.0]:
		var option:=other.position+Vector2(dx,0)
		if option.x<other.movement_bounds.x+12 or option.x>other.movement_bounds.y-12:
			continue
		if not other._forest_target_allowed(option):continue
		var ray:=PhysicsRayQueryParameters2D.create(other.position-Vector2(0,35),option-Vector2(0,44),1)
		if not other.get_world_2d().direct_space_state.intersect_ray(ray).is_empty():continue
		dodge_at=option;break
	_check(dodge_at.is_finite(),"1-%d: plaza de esquiva con visión y suelo libres"%phase)
	if not dodge_at.is_finite():return
	await _place(dodge_at)
	initial_hp=hero.health
	var dodge_strikes:=other.strike_count
	var jumped:=false
	var warned:=false
	var ended:=false
	for i in ticks*6:
		await _step()
		if other.action==BiomeEnemy.Action.TELL:
			warned=true
			if other.remaining<.18 and not jumped:
				_jump()
				jumped=true
		if jumped and other.action!=BiomeEnemy.Action.TELL and other.action!=BiomeEnemy.Action.STRIKE:
			ended=true
			break
		if hero.dead:break
	_check(warned and jumped and ended and hero.health==initial_hp,
		"1-%d: salto tras gesto, ataque ejecutado/cancelado=%d, vida %d→%d, gesto=%s salto=%s" %
		[phase,other.strike_count-dodge_strikes,initial_hp,hero.health,warned,jumped])

func _run()->void:
	var only_phase:=0
	live=false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):ticks=int(arg.trim_prefix("--ticks="))
		elif arg.begins_with("--phase="):only_phase=int(arg.trim_prefix("--phase="))
		elif arg=="--compact":compact=true
		elif arg=="--mechanics":mode_test="mechanics"
		elif arg=="--fauna":mode_test="fauna";live=true
		elif arg=="--fast":transport=false
		elif arg=="--live":live=true
	Engine.physics_ticks_per_second=ticks
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	for phase in [1,2,3]:
		if only_phase!=0 and only_phase!=phase:continue
		await _scene(phase)
		var m:Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
		if m.is_empty():_check(false,"Ampliación ausente");break
		var families:Dictionary={}
		var added:=0
		for foe:ForestEnemy in stage.enemies:
			families[foe.kind]=true
			added+=int(foe.has_meta(&"campaign_expansion_v4"))
		_check(m.chapters.size()==7 and families.size()==phase+2 and added>12,"1-%d: siete capítulos, %d familias, %d plazas añadidas"%[phase,families.size(),added])
		_check(stage.level_keys.size()==3 and stage.checkpoint_positions().size()==2 and stage.collectibles.size()+stage.fragments.size()==[74,80,86][phase-1],"1-%d: tres llaves, dos faroles, colección preservada"%phase)
		_check(is_instance_valid(stage.exit_door) and stage.exit_door.position.is_equal_approx(m.goal),"1-%d: puerta original movida a nuevo final"%phase)
		if mode_test=="mechanics":await _different_physics(m,phase)
		elif mode_test=="fauna":await _test_fauna(m,phase)
		else:await _traverse(m,phase)
		_move(0)
		await AUDIO.flush(self)
		game.queue_free();await process_frame;await physics_frame
	print("BOSQUE V4 %s %d Hz compacto=%s fauna viva=%s: %d comprobaciones, %d fallos"%[mode_test,ticks,compact,live,checks,failures])
	quit(int(failures!=0))
