extends "res://tools/tests/test_ruins_optical_stress.gd"
## Geometría retenida de haces y cadencia de la entrada de Ruinas.
## Una piedra AnimatableBody2D de capa 1 se desplaza sobre el haz en
## una escena real. Se mide la trayectoria enviada en la señal draw,
## no una variable de victoria, sin activar ningún receptor a mano.
const ROOM := preload("res://game/features/levels/biomes/solar_optical_room.gd")
var _compact := false
var _observation: Dictionary = {}

func _run() -> void:
	_compact = OS.get_environment("RUINAS_OPTICS_COMPACT") == "1"
	root.size = Vector2i(640,360) if _compact else (Vector2i(1280,720) if OS.get_environment("RUINAS_OPTICS_WIDE")=="1" else Vector2i(1200,540))
	root.content_scale_size = root.size
	_profile = "user://ruinas-optics-retention-" + str(OS.get_process_id()) + "-" + str(Time.get_ticks_usec())
	for phase in [1,2,3]:
		await _open(phase)
		_keyboard = false
		_mirror = _compact
		main.settings.left_handed = _mirror
		main.settings.menu_reduced_motion = true
		main._apply_settings()
		main.touch.refresh()
		_touch_origin = Vector2(root.size.x*(0.75 if _mirror else 0.25),root.size.y*.75)
		var station := stage.get_node_or_null("SunRuinsStation") as SunRuinsStation
		var src := station.source_center() if phase==1 else station.relay_source(0)
		var mirror := station.mirror_center() if phase==1 else station.relay_mirror(0)
		await _blocker_case(station,src,mirror,Vector2(mirror.x-145,600),"Entrada 3-%d"%phase)
		if phase==1:
			var gallery: Node2D = stage.get_meta(&"pyramid_mirrors")[0]
			await _blocker_case(gallery,gallery._source_at(0),gallery.mirror_positions()[0],Vector2(12,600),"Galería 3-1")
			await _idle_station(station)
		elif phase==2:
			await _idle_relay_station(station)
			var room: Node2D = stage.get_meta(&"ruins_sand_decision")
			await _blocker_case(room,ROOM.SAND_SOURCE,ROOM.SELECTOR,Vector2(20,600),"Arena óptica 3-2")
		else:
			await _idle_relay_station(station)
			var room: Node2D = stage.get_meta(&"ruins_weight_ascent")
			await _blocker_case(room,ROOM.WEIGHT_SOURCE_LOW,room.mirror_positions()[0],Vector2(15,600),"Peso óptico 3-3")
		await _close()
	for n in [1,2,3]:
		for suffix in ["", ".tmp", ".bak"]:
			DirAccess.remove_absolute(_profile + "-%d.collection" % n + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("RUINAS · HACES RETENIDOS: %d comprobaciones, %d fallos" % [checks,failures])
	quit(0 if failures==0 else 1)


func _flags(node: Node2D) -> Array:
	var snapshot := []
	for key in [&"receiver_lit",&"receiver_hits",&"relay_hits",&"preview_active",&"preview_clear",&"preview_control",&"preview_slot",&"preview_mirror",&"preview_route",&"is_open",&"passage"]:
		if String(key) in node:
			var value: Variant = node.get(key)
			snapshot.append(value.duplicate() if value is Array else value)
	return snapshot


func _ray(node: Node2D, a: Vector2, b: Vector2) -> Dictionary:
	var query := PhysicsRayQueryParameters2D.create(node.to_global(a),node.to_global(b),1)
	query.collide_with_areas = false
	query.hit_from_inside = true
	return node.get_world_2d().direct_space_state.intersect_ray(query)


func _sample(node: Node2D, a: Vector2, b: Vector2, body: PhysicsBody2D) -> Dictionary:
	var trace: Dictionary = node.get("beam_paths")[0]
	var hit := _ray(node,a,b)
	return {"physics": not hit.is_empty() and hit.collider==body,
		"exact": not hit.is_empty() and node.to_local(hit.position).distance_to(Vector2(trace.to)) < .80,
		"point":trace.to,"kind":trace.kind,"hit":trace.hit,"flags":_flags(node)}


func _blocker_case(node: Node2D, a: Vector2, b: Vector2, feet: Vector2, title: String) -> void:
	await _place(node.to_global(feet))
	await _wait(.14)
	var calls := [0]
	var drawn := [Vector2.INF]
	var draw_event := func():
		calls[0] += 1
		var paths: Array = node.get("beam_paths")
		if not paths.is_empty():
			drawn[0] = paths[0].to
	node.draw.connect(draw_event)
	var blocker := AnimatableBody2D.new()
	blocker.collision_layer = 1
	blocker.collision_mask = 0
	blocker.position = a.lerp(b,.25)
	var form := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(14,14)
	form.shape = shape
	blocker.add_child(form)
	node.add_child(blocker)
	await _wait(.21)
	var first := _sample(node,a,b,blocker)
	var draw_a: Vector2 = drawn[0]
	var before: int = calls[0]
	blocker.position = a.lerp(b,.72)
	await step(4)
	var second := _sample(node,a,b,blocker)
	var draw_b: Vector2 = drawn[0]
	var draw_delta: int = calls[0]-before
	print("BEAM ",title," física ",first," -> ",second," draw ",draw_a," -> ",draw_b," invalidaciones ",draw_delta)
	check(bool(first.physics) and bool(second.physics) and bool(first.exact) and bool(second.exact) and first.kind==&"stone" and second.kind==&"stone" and int(first.hit)<0 and int(second.hit)<0 and Vector2(first.point).distance_to(Vector2(second.point))>25.0,
		title+": dos contactos distintos de piedra animable, medidos por raycast físico")
	check(first.flags==second.flags and hero.health==3,title+": receptor y estados de control no cambian al desplazar la piedra")
	check(draw_delta>0 and draw_b.distance_to(Vector2(second.point))<.8 and draw_b.distance_to(draw_a)>25.0,
		title+": dibujo reducido se invalida con el nuevo extremo real, sin dejar tramo obsoleto")
	# Una vez que el rayo está obstruido, los siguientes movimientos
	# se consultan sin el intervalo de reposo.
	blocker.position = a.lerp(b,.42)
	await step(2)
	var third := _sample(node,a,b,blocker)
	check(bool(third.physics) and bool(third.exact) and Vector2(third.point).distance_to(Vector2(second.point))>12.0,
		title+": cambiar otra vez de cota bloqueada actualiza consulta física en dos frames")
	if node is SunRuinsStation:
		var samples_before: int = node._trace_samples
		await _wait(.23)
		var samples: int = node._trace_samples-samples_before
		check(samples>=12,title+": piedra detectada evalúa cada tick, no cada 100ms (%d consultas)"%samples)
	node.draw.disconnect(draw_event)
	blocker.queue_free()
	await _wait(.16)


func _visual_clip(station: SunRuinsStation, mover: ForestMovingPlatform, a: Vector2, b: Vector2) -> Vector2:
	# El AnimatableBody2D sincronizado entrega la transformación
	# VISIBLE del apoyo; la consulta del servidor hecha tras completar
	# un frame puede ver ya el siguiente transform físico. Probar el
	# rectángulo de la CollisionShape en el mismo encuadre que el haz.
	var shape := mover.support.shape as RectangleShape2D
	if shape==null:
		return Vector2.INF
	var rect := (station.global_transform.affine_inverse() * mover.support.global_transform) * Rect2(-shape.size*.5,shape.size)
	if rect.has_point(a):
		return a
	var corners := [rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]
	var nearest := Vector2.INF
	for i in 4:
		var hit: Variant = Geometry2D.segment_intersects_segment(a,b,corners[i],corners[(i+1)%4])
		if hit is Vector2 and (not nearest.is_finite() or a.distance_to(hit)<a.distance_to(nearest)):
			nearest=hit
	return nearest


func _collect_interval(station: SunRuinsStation,duration: float, watched: ForestMovingPlatform = null) -> Vector2i:
	var draws := [0]
	var listener := func(): draws[0] += 1
	station.draw.connect(listener)
	var before: int = station._trace_samples
	var quiet_time := 0.0
	var quiet_reads := 0
	var quiet_draws := 0
	var active_time := 0.0
	var active_reads := 0
	var transitions := 0
	var natural_hits := 0
	var natural_motion := 0.0
	var max_visual_error := 0.0
	var max_server_lead := 0.0
	var penetrations := 0
	var previous_endpoint := Vector2.INF
	var watched_min := INF
	var watched_max := -INF
	var watched_hits := 0
	var watched_up := false
	var watched_down := false
	var start := stage.seconds
	while stage.seconds-start<duration:
		var tick_start := stage.seconds
		var old_reads: int = station._trace_samples
		var old_draws: int = draws[0]
		var old_signature: int = station._beam_signature
		var previous_active: bool = station._beam_has_stone or station._transport_busy
		var prior_y := watched.position.y if is_instance_valid(watched) else 0.0
		await step(1)
		var movement := watched.position.y-prior_y if is_instance_valid(watched) else 0.0
		if is_instance_valid(watched):
			watched_min=minf(watched_min,watched.position.y)
			watched_max=maxf(watched_max,watched.position.y)
		var active: bool = station._beam_has_stone or station._transport_busy
		var elapsed := stage.seconds-tick_start
		if active and previous_active:
			active_time += elapsed
			active_reads += station._trace_samples-old_reads
		elif not active and not previous_active:
			quiet_time += elapsed
			quiet_reads += station._trace_samples-old_reads
			if station._beam_signature==old_signature:
				quiet_draws += draws[0]-old_draws
		else:
			transitions += 1
		# Comprobar todos los tramos contra cada losa candidata real,
		# también ANTES del primer corte, para impedir un rayo cacheado
		# que atraviese la cara visible al acercarse la plataforma.
		for path in station.beam_paths:
			var a := Vector2(path.from)
			var b := Vector2(path.to)
			var extended := b+(b-a).normalized()*2.0
			for mover in station._near_transports:
				var contact := _visual_clip(station,mover,a,extended)
				if not contact.is_finite():
					continue
				if a.distance_to(contact)+.8<a.distance_to(b):
					penetrations += 1
				if path.kind==&"stone" and contact.distance_to(b)<.8:
					natural_hits += 1
					if mover==watched:
						watched_hits += 1
						watched_up = watched_up or movement<-.01
						watched_down = watched_down or movement>.01
					max_visual_error = maxf(max_visual_error,contact.distance_to(b))
					if previous_endpoint.is_finite():
						natural_motion=maxf(natural_motion,previous_endpoint.distance_to(b))
					previous_endpoint=b
					if a.distance_to(extended)>.1:
						var hit := _ray(station,a,extended)
						if not hit.is_empty() and hit.collider==mover:
							max_server_lead=maxf(max_server_lead,station.to_local(hit.position).distance_to(b))
	station.draw.disconnect(listener)
	_observation={"quiet_time":quiet_time,"quiet_reads":quiet_reads,"quiet_draws":quiet_draws,"active_time":active_time,
		"active_reads":active_reads,"transitions":transitions,"natural_hits":natural_hits,"max_visual_error":max_visual_error,
		"penetrations":penetrations,"natural_motion":natural_motion,"server_next_tick_lead":max_server_lead,
		"watched_min":watched_min,"watched_max":watched_max,"watched_hits":watched_hits,"watched_up":watched_up,"watched_down":watched_down}
	return Vector2i(station._trace_samples-before,draws[0])


func _idle_station(station: SunRuinsStation) -> void:
	# Activar la entrada con los dos giros y tiempo físico completos.
	await _place(station.to_global(station.control_points()[0]))
	await _press(.34)
	await _wait(.65)
	await _press(.34)
	if not check(await _until(func(): return station._light_hold>=.23 and not station.is_open,.9),
		"Los dos giros reales dirigen luz y comienza recepción física antes de enclavar"):
		return
	# Interrumpir casi al final una recepción real: el cuerpo llega
	# entre las consultas de la hipotética pauta de reposo. No se toca
	# el acumulador, el índice de orientación, la puerta ni la vida.
	var blocker := AnimatableBody2D.new()
	blocker.collision_layer = 1
	blocker.collision_mask = 0
	blocker.position = station.mirror_center().lerp(station.receiver_center(),.55)
	var form := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(16,16)
	form.shape = shape
	blocker.add_child(form)
	var charge_before := station._light_hold
	var samples_before := station._trace_samples
	station.add_child(blocker)
	await step(3)
	var cut := _ray(station,station.mirror_center(),station.receiver_center())
	check(not cut.is_empty() and cut.collider==blocker and station._light_hold==0.0 and not station.receiver_lit and not station.is_open,
		"Interrumpir recepción %.2fs con piedra real reinicia la estabilidad sin falsa victoria"%charge_before)
	await _wait(.60)
	check(station._trace_samples-samples_before>=34 and station._light_hold==0.0 and not station.is_open and not station._barrier.disabled,
		"Mientras la apertura sería posible pero está impedida, sigue consultando cada tick y la barrera permanece")
	blocker.queue_free()
	if not check(await _until(func(): return station.is_open and station._barrier.disabled,3.8),"Quitada la piedra, el nuevo intervalo estable abre la entrada física"):
		return
	main.settings.menu_reduced_motion = false
	main._apply_settings()
	await _place(station.to_global(Vector2(-420,600)))
	await _wait(.2)
	var visible := await _collect_interval(station,3.0)
	print("TRACE visible resuelto /3s ",visible)
	check(visible.x>=25 and visible.x<=33 and visible.y>=22 and visible.y<=33,
		"Entrada resuelta visible: consulta de reposo y motas a ~10Hz, sin carga")
	main.settings.menu_reduced_motion = true
	main._apply_settings()
	await _wait(.14)
	var reduced := await _collect_interval(station,3.0)
	print("TRACE visible reducido /3s ",reduced)
	check(reduced.x>=25 and reduced.x<=33 and reduced.y<=1,
		"Resolución visible reducida retiene dibujo estático y sondea cambios a 10Hz")
	main.settings.menu_reduced_motion = false
	main._apply_settings()
	await _place(station.to_global(Vector2(-1250,600)))
	await _wait(.20)
	var hidden := await _collect_interval(station,3.0)
	print("TRACE fuera de cuadro /3s ",hidden," pie ",hero.position)
	check(hidden.x==0 and hidden.y==0 and station.is_open and station._barrier.disabled,
		"Entrada resuelta fuera de cuadro y aún dentro del radio histórico no consulta ni reconstruye")
	await _place(station.to_global(Vector2(-420,600)))
	await _wait(.16)
	check(station.receiver_lit and not station.beam_paths.is_empty() and station.is_open,
		"Vuelve a mostrar rayos físicamente comprobados al regresar sin perder puerta")


func _relay_readable(station: SunRuinsStation, index: int) -> void:
	# Antes de pulsar, Diego está realmente de pie sobre el disco.
	# Medir los tres rasters enteros, no sólo sus centros ópticos, y
	# la cápsula que usa el protagonista. El cuello del espejo asoma
	# hasta radio46; la placa original conserva sus 76px y rotación.
	var source := station.relay_source(index)
	var mirror := station.relay_mirror(index)
	var receiver := station.relay_receiver(index)
	var angle := station.relay_angles[index]
	var mirror_rect := (Transform2D(angle+PI*.5,mirror) * Rect2(-38,-38,76,76)).expand(mirror + Vector2.from_angle(angle)*46.0)
	var screen := station.get_global_transform_with_canvas()
	var mirror_screen := screen*mirror_rect
	var shape := hero.body_collision.shape as CapsuleShape2D
	var hero_screen := hero.body_collision.get_global_transform_with_canvas()*Rect2(-shape.radius,-shape.height*.5,shape.radius*2.0,shape.height)
	var separation := hero_screen.position.y-mirror_screen.end.y
	# Incluso la circunferencia circunscrita de toda la placa cuadrada
	# (38√2 ≈ 53.74) se conserva por encima de la cápsula de pie en
	# TODOS los ángulos intermedios del giro; cuello radio46 incluido.
	var rotational_screen := screen*Rect2(mirror-Vector2(54,54),Vector2(108,108))
	var rotation_clearance := hero_screen.position.y-rotational_screen.end.y
	var glyphs: Array[Rect2]=[screen*Rect2(source-Vector2(28,28),Vector2(56,56)),mirror_screen,
		screen*Rect2(receiver-Vector2(27,27),Vector2(54,54))]
	var visible := root.get_visible_rect().grow(-4.0)
	var hud: Rect2=main._top_panel.get_global_rect()
	var toast: Rect2=main._reward_toast.get_global_rect() if main._reward_toast.visible else Rect2()
	var story: Rect2=main._story_trail.notice_rect() if is_instance_valid(main._story_trail) else Rect2()
	var all_visible := glyphs.all(func(rect: Rect2):return visible.encloses(rect) and not hud.intersects(rect) and (not toast.has_area() or not toast.intersects(rect)) and (not story.has_area() or not story.intersects(rect)))
	var pedal := screen*station.control_points()[index]
	print("RELÉ LECTURA 3-",stage.DEFINITION.level_number,"/",index+1," separación espejo-cápsula pantalla ",separation," reserva todo giro ",rotation_clearance," rasters ",glyphs," HUD ",hud," aviso ",story)
	check(all_visible and visible.has_point(pedal) and hero.is_on_floor(),"Relé 3-%d %d: emisor, espejo y receptor íntegros fuera de HUD/aviso en %s"%[stage.DEFINITION.level_number,index+1,str(root.size)])
	check(not mirror_screen.intersects(hero_screen) and separation>0.0 and rotation_clearance>0.0,
		"Relé 3-%d %d: placa entera por encima de la cápsula de Diego de pie, sin ocultar el símbolo"%[stage.DEFINITION.level_number,index+1])


func _idle_relay_station(station: SunRuinsStation) -> void:
	# Cada control se prepara en su apoyo real, luego sólo recibe el
	# gesto abajo. La ruta continua de relés se prueba en otra suite.
	for i in station.discs.size():
		await _place(station.to_global(station.control_points()[i]))
		_relay_readable(station,i)
		await _press(.38)
		if not check(await _until(func(): return station.aligned==i+1,1.8),
			"Relé 3-%d %d recibe luz tras un gesto deliberado"%[stage.DEFINITION.level_number,i+1]):
			return
	if not check(await _until(func(): return station._barrier.disabled,1.3) and station.is_open,"Relés resueltos físicamente para medir reposo"):
		return
	# Preparar una posición visible de suelo sin pedal al pie.
	main.settings.menu_reduced_motion = true
	main._apply_settings()
	var first := station.control_points()[0]
	await _place(station.to_global(first-Vector2(145,0)))
	await _wait(.18)
	# En 3-2 la losa vertical puede cortar el haz de forma natural.
	# No escoger tres segundos que quizá eviten su viaje por simple
	# fase inicial: observar un ciclo real completo (subida Y bajada).
	var watched: ForestMovingPlatform
	var interval := 3.0
	if stage.DEFINITION.level_number==2:
		for mover in station._near_transports:
			if mover.definition.platform_id==&"ruinas_02_00_1":
				watched=mover
				break
		if not check(is_instance_valid(watched),"Relé 3-2 conserva losa solar original que puede cruzar la luz"):
			return
		interval=2.0*(watched.definition.stop_seconds+watched.definition.travel_seconds)+.12
	var visible := await _collect_interval(station,interval,watched)
	print("TRACE relés3-",stage.DEFINITION.level_number," visible reducido /",interval,"s ",visible," observación ",_observation)
	var quiet_time: float = _observation.quiet_time
	var active_time: float = _observation.active_time
	var boundaries: int = _observation.transitions
	check(quiet_time>1.0 and absf(float(_observation.quiet_reads)-quiet_time*10.0)<=boundaries+3
		and int(_observation.quiet_draws)<=1 and station.is_open,
		"Relés enclavados quietos sondean a 10Hz y retienen el dibujo reducido")
	check(float(_observation.active_reads)>=active_time*58.0-boundaries-2 and float(_observation.active_reads)<=active_time*62.0+boundaries+2 and int(_observation.penetrations)==0 and float(_observation.max_visual_error)<.8
		and (int(_observation.natural_hits)==0 or (visible.y>0 and float(_observation.natural_motion)>0.0))
		and station.is_open and station._barrier.disabled,
		"Si una losa de la escena se acerca/corta luz, consulta por tick y conserva puerta; no se exige reposo ficticio")
	if is_instance_valid(watched):
		var top := minf(watched.definition.start_position.y,watched.definition.end_position.y)
		var bottom := maxf(watched.definition.start_position.y,watched.definition.end_position.y)
		check(float(_observation.watched_min)<=top+2.0 and float(_observation.watched_max)>=bottom-2.0
			and int(_observation.watched_hits)>0 and bool(_observation.watched_up) and bool(_observation.watched_down)
			and int(_observation.penetrations)==0 and float(_observation.max_visual_error)<.8,
			"La misma losa recorre ambas cotas reales y corta el haz al subir y bajar en un ciclo, sin penetración")
	# Seguir dentro del antiguo rango de 1600px, pero fuera de cámara.
	# Buscar un suelo real evitando cualquier columna próxima.
	var off := Vector2.ZERO
	for candidate in [1350.0,1420.0,1500.0]:
		var world_x := station.global_position.x+float(candidate)
		if stage.DEFINITION.ground_sections.any(func(rect: Rect2): return absf(rect.position.y-600.0)<1.0 and world_x>rect.position.x+22.0 and world_x<rect.end.x-22.0):
			off=station.to_global(Vector2(float(candidate),600))
			break
	if not check(off!=Vector2.ZERO,"Existe suelo firme fuera de cámara dentro del radio previo de relés"):
		return
	main.settings.menu_reduced_motion = false
	main._apply_settings()
	await _place(off)
	await _wait(.20)
	var hidden := await _collect_interval(station,3.0)
	print("TRACE relés3-",stage.DEFINITION.level_number," fuera de cuadro /3s ",hidden," pie ",hero.position)
	check(hidden.x==0 and hidden.y==0 and station.is_open and station._barrier.disabled and hero.health==3,
		"Relés resueltos invisibles no consultan ni redibujan sin perder apertura")
	main.settings.menu_reduced_motion = true
	main._apply_settings()
