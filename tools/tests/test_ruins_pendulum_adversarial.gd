extends "res://tools/tests/test_ruins_optical_stress.gd"
## Contrapruebas de la pesa opcional y la bandeja contrapesada. Gestos reales,
## daño y contacto consultados por forma. Ningún reloj de mecanismo se escribe.
const TRAP := preload("res://game/features/levels/biomes/solar_pendulum_trap.gd")
const MATERIAL := preload("res://game/features/levels/biomes/mechanism_material.gd")
var trap: TRAP
var _compact := false
var _prize_ids: Array[String] = []

func _run() -> void:
	_compact = OS.get_environment("RUINAS_TRAP_COMPACT") == "1"
	root.size = Vector2i(640, 360) if _compact else Vector2i(1280,720)
	root.content_scale_size = root.size
	_profile = "user://ruinas-pesa-adversarial-" + str(OS.get_process_id()) + "-" + str(Time.get_ticks_usec())
	await _open(2)
	_mirror = _compact
	main.settings.left_handed = _mirror
	main._apply_settings()
	main.touch.refresh()
	_touch_origin = Vector2(root.size.x * (0.75 if _mirror else 0.25), root.size.y * 0.75)
	trap = stage.get_node_or_null("SolarPendulumTrap") as TRAP
	if not check(is_instance_valid(trap), "Pesa presente en escena de catálogo 3-2"):
		quit(1)
		return
	_check_raster()
	await _right_approach()
	await _retreat_and_return()
	await _swing_hidden()
	await _slow_rearm()
	await _last_heart()
	await _close()
	await _open(3)
	await _counterweight_clearance()
	await _close()
	for n in [2,3]:
		for suffix in ["", ".tmp", ".bak"]:
			DirAccess.remove_absolute(_profile + "-%d.collection" % n + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("RUINAS · PESA ADVERSARIA: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _real_contact() -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = trap._mass.shape
	query.transform = trap._mass.global_transform
	query.collision_mask = 2
	for hit in trap.get_world_2d().direct_space_state.intersect_shape(query, 5):
		if hit.collider == hero:
			return true
	return false


func _check_raster() -> void:
	var image := MATERIAL.PARTS.get_image()
	if image.is_compressed():
		image.decompress()
	var region := MATERIAL.part_region(MATERIAL.WEIGHT)
	var checked := 0
	var transparent := 0
	for y in 160:
		for x in 160:
			var local := (Vector2(x+0.5,y+0.5)-Vector2(80,80))*70.0/160.0
			if local.distance_to(TRAP.MASS_OFFSET) > TRAP.MASS_RADIUS:
				continue
			checked += 1
			if image.get_pixel(int(region.position.x)+x,int(region.position.y)+y).a < 0.5:
				transparent += 1
	check(checked > 4500 and transparent == 0,
		"Círculo de masa conservador: %d píxeles de alfa opaco, %d fuera" % [checked-transparent,transparent])


func _go_cross(goal: float) -> void:
	var direction := signf(goal-hero.position.x)
	_gesture(direction*0.91)
	await _until(func(): return (goal-hero.position.x)*direction < 8.0,4.0)
	_stop()
	await step(8)


func _resize_view(size: Vector2i) -> void:
	_stop()
	root.size = size
	root.content_scale_size = size
	# El cambio de lienzo cancela los contactos viejos (refresh de
	# HeroTouchControls). Esperar el layout normal como test_resize_compact,
	# y comenzar un nuevo dedo después, sin forzar refresh ni retener uno viejo.
	await step(9)
	_touch_origin = Vector2(root.size.x*(0.75 if _mirror else 0.25),root.size.y*0.75)


func _pivot_screen() -> Vector2:
	return trap.get_global_transform_with_canvas() * Vector2.ZERO


func _right_approach() -> void:
	# Entrar por el lado inverso desde suelo firme: un salto doble real
	# gana la altura de la repisa, sin elegir el punto de apoyo al aparecer.
	await _place(Vector2(40276,600))
	if not check(await _jump_real(Vector2(40197,446), true) and hero.is_on_floor() and hero.health == 3,
		"Desde derecha gana la repisa mediante dos saltos reales, sin golpe anticipado"):
		return
	var warned := trap.state == TRAP.State.WARNING or trap.state == TRAP.State.SWING
	check(warned or await _until(func(): return trap.state == TRAP.State.WARNING, 1.0),
		"El aviso se inicia también al llegar por derecha")
	if not check(await _until(func(): return trap.safe_to_cross(), 4.0) and hero.health == 3 and hero.is_on_floor(),
		"Esperar en el borde derecho durante toda la oscilación no daña"):
		return
	var prism: Node2D
	for item in stage.collectibles:
		if String(item.get_meta(&"route_pickup", "")) == "repisa del contrafuerte":
			prism = item
	var crystal: Node2D
	for item in stage.collectibles:
		if absf(item.position.x - 40185.0) < 3.0 and absf(item.position.y - 320.0) < 3.0:
			crystal = item
	check(is_instance_valid(prism) and is_instance_valid(crystal), "Premios de repisa y cristal existen en el contraste")
	if is_instance_valid(prism) and is_instance_valid(crystal):
		await _go_cross(prism.position.x-12.0)
		check(prism.taken and main.collection_progress.has_item(prism.persistent_id) and hero.health == 3, "Recoge el premio físicamente y lo guarda desde la derecha")
		# El doble salto de llegada ya puede alcanzar el cristal por
		# el lateral; si no ocurre, saltar desde la misma repisa.
		if not crystal.taken:
			_jump(true)
			await _wait(0.20)
			_jump(false)
		check(await _until(func(): return hero.is_on_floor(), 1.9) and crystal.taken and main.collection_progress.has_item(crystal.persistent_id) and hero.health == 3,
			"El cristal alto se toma por contacto y vuelve a la repisa sin gastar corazón")
		_prize_ids.assign([str(prism.persistent_id),str(crystal.persistent_id)])
	await _go_cross(39980.0)
	check(hero.position.x < 40005.0 and await _until(func(): return hero.is_on_floor() and absf(hero.position.y - 600.0) < 5.0,2.1)
		and hero.health == 3, "Abandona por la izquierda a suelo principal al terminar")


func _retreat_and_return() -> void:
	# Preparación en apoyo real del contrafuerte previo. El nuevo ciclo
	# se obtiene alejándose más que el radio de rearme antes de acercarse.
	await _place(Vector2(39300,600))
	await step(5)
	check(trap.state == TRAP.State.IDLE, "Fuera de distancia rearma antes de segundo encuentro")
	await _place(Vector2(39881,508))
	if not check(await _until(func(): return trap.state == TRAP.State.WARNING, 1.3),
		"La aproximación a pie alto activa aviso completo sin necesidad de subir a la pesa"):
		return
	var first_elapsed := trap.elapsed
	var nominal_view := root.size
	# Reducir la ventana real (por ejemplo un lienzo horizontal en
	# multiventana). No modificar la transformación de Camera2D a mano.
	await _resize_view(Vector2i(480,360))
	var lost := false
	var reset := false
	var max_progress_hidden := 0.0
	var min_ring_margin := INF
	var start := stage.seconds
	_gesture(-0.91)
	while stage.seconds-start < 2.4 and hero.position.x > TRAP.PIVOT.x - 625.0:
		await step(1)
		var margin: float = _pivot_screen().y - 24.0 * main._camera.zoom.y - (main._top_panel.position.y + main._top_panel.size.y)
		if trap.state == TRAP.State.WARNING and trap.elapsed > 0.0:
			min_ring_margin = minf(min_ring_margin, margin)
		if not trap._warning_visible():
			lost = true
			if trap.state == TRAP.State.WARNING:
				max_progress_hidden = maxf(max_progress_hidden, trap.elapsed)
				reset = reset or is_zero_approx(trap.elapsed)
		if hero.dead:
			break
	_stop()
	print("PESA pérdida encuadre=",lost," reset=",reset," avance oculto=",max_progress_hidden," margen HUD=",min_ring_margin," estado=",trap.state," pie=",hero.position," inicial=",first_elapsed)
	check(lost and reset and max_progress_hidden < 0.05 and hero.health == 3,
		"Al salir de cuadro hacia atrás no acumula tiempo invisible del aviso")
	check(min_ring_margin >= -1.0, "Mientras se cuenta el aviso, el anillo del eje no queda tapado por el HUD")
	# Retornar al terreno bajo a través del paso obligatorio. Si el
	# contrafuerte quedó por delante, volver a saltarlo sin daño.
	await _resize_view(nominal_view)
	await _go_cross(39700.0)
	check(absf(hero.position.x-39700.0)<34.0 and hero.health == 3, "Puede regresar al contrafuerte tras perder el aviso")
	await _jump_real(Vector2(39860,508),true)
	await _wait(0.1)
	check(hero.health == 3 and not hero.dead, "La vuelta física a la zona no castiga de forma instantánea")


func _swing_hidden() -> void:
	# Nuevo ensayo desde contrafuerte real y movimiento reducido. La
	# geometría no debe depender del pequeño temblor ornamental.
	await _place(Vector2(39300,600))
	main.settings.menu_reduced_motion = true
	main._apply_settings()
	await _place(Vector2(39881,508))
	var warning_ok := await _until(func(): return trap.state == TRAP.State.WARNING and trap.elapsed > 0.2,1.3)
	var still := warning_ok and trap._reduced and is_equal_approx(trap.angle,-TRAP.ANGLE)
	if not check(still and hero.health==3, "Movimiento reducido elimina sólo vibración del aviso, no su reloj"):
		return
	await _resize_view(Vector2i(480,360))
	if not check(await _until(func(): return trap.state == TRAP.State.SWING,3.8) and trap._warning_visible(),
		"Tras resize, el aviso completo precede la oscilación real"):
		return
	var angle_before := trap.angle
	var left_camera := false
	var swung := false
	var start := stage.seconds
	_gesture(-0.91)
	while stage.seconds-start<2.1 and hero.position.x>TRAP.PIVOT.x-560.0:
		await step(1)
		if trap.state==TRAP.State.SWING:
			left_camera = left_camera or not trap._warning_visible()
			swung = swung or absf(trap.angle-angle_before)>0.05
	_stop()
	check(left_camera and swung and trap.state==TRAP.State.REST and hero.health==3,
		"Salir de cámara durante el golpe no causa daño oculto; termina sin rearmarse al instante")
	var nominal_view := Vector2i(640,360) if _compact else Vector2i(1280,720)
	await _resize_view(nominal_view)
	main.settings.menu_reduced_motion = false
	main._apply_settings()
	await _go_cross(39700.0)
	check(trap.state==TRAP.State.REST and hero.health==3,"Al volver tras golpe fuera de vista permanece en reposo dentro del radio")


func _actual_parts_visible(head_at: Vector2) -> bool:
	# Comprobación independiente sobre las piezas que cambian de
	# dibujo: raster girado, eje/arco, cuerda y marca de reposo.
	var transform := trap.get_global_transform_with_canvas()
	var occupied := [Rect2(head_at-Vector2(43,43),Vector2(86,86)),
		Rect2(-30,-30,60,60), Rect2(-55,128,110,20),
		Rect2(Vector2(minf(0.0,head_at.x)-6,-6),Vector2(absf(head_at.x)+12,head_at.y+12))]
	return occupied.any(func(rect: Rect2): return (transform * rect).intersects(trap.get_viewport_rect()))


func _slow_rearm() -> void:
	# 1200×540 típico de móvil y 640×360 en espejo. Al correr con el
	# pulgar suave (o al agacharse y caminar), el vistazo se reduce.
	# La antigua regla 630px rearmaba con la pesa aún en el margen.
	var nominal := Vector2i(640,360) if _compact else Vector2i(1200,540)
	await _resize_view(nominal)
	await _place(Vector2(39300,600))
	await _place(Vector2(40196,446))
	if not check(await _until(func(): return trap.safe_to_cross(),4.4), "Un ciclo completo en el extremo derecho prepara un nuevo alejamiento"):
		return
	await _go_cross(40670.0 if _compact else 40580.0)
	_gesture(.23, _compact)
	var start := stage.seconds
	var saw_visible_beyond := false
	var reset := false
	var reset_visible := false
	var distance_when_reset := 0.0
	var min_seen_x := INF
	while stage.seconds-start<17.0 and hero.position.x<40910.0:
		var previous := trap.state
		var previous_head := trap._head.position
		await step(1)
		var distance := absf(hero.position.x-TRAP.PIVOT.x)
		var visible := _actual_parts_visible(previous_head)
		if distance>TRAP.REARM_DISTANCE and visible and trap.state==TRAP.State.REST:
			saw_visible_beyond = true
			min_seen_x = minf(min_seen_x,_pivot_screen().x)
		if previous==TRAP.State.REST and trap.state==TRAP.State.IDLE:
			reset = true
			reset_visible = visible or _actual_parts_visible(trap._head.position)
			distance_when_reset = distance
			break
	_stop()
	print("REARME LENTO ",nominal," visible tras radio=",saw_visible_beyond," mínimo eje x=",min_seen_x,
		" rearme a distancia=",distance_when_reset," visible durante rearme=",reset_visible," pie=",hero.position)
	check(saw_visible_beyond and hero.health==3,"Tras 630px el ciclo visible permanece en REST, no salta al otro ángulo")
	check(reset and not reset_visible and distance_when_reset>TRAP.REARM_DISTANCE and trap.angle==-TRAP.ANGLE,
		"Sólo rearma al quedar fuera todo el mecanismo; la marcha lenta no bloquea la recuperación")


func _last_heart() -> void:
	var checkpoint: Vector2 = stage.checkpoint_positions()[1]
	await _place(checkpoint)
	await step(10)
	check(stage.active_checkpoint_index == 1, "Contacto normal con segundo farol, antes del ensayo de derrota")
	# Fixture inicial de un corazón; después respeta la vulnerabilidad
	# y el reloj natural, sin tocar vida ni la física durante el ciclo.
	hero.respawn(Vector2(40110,446),1)
	await step(6)
	var saw_overlap := false
	var last_before := hero.health
	var valid_hit := false
	var start := stage.seconds
	while not hero.dead and stage.seconds - start < 5.0:
		var contact := _real_contact()
		var visible := trap._visible(trap._mass_center()) and trap._visible(trap.to_local(hero.global_position)-Vector2(0,44))
		var prev_state := trap.state
		await step(1)
		saw_overlap = saw_overlap or contact or _real_contact()
		if hero.health < last_before:
			valid_hit = visible and (contact or _real_contact()) and (prev_state == TRAP.State.SWING or trap.state == TRAP.State.SWING)
		last_before = hero.health
	await step(65)
	check(saw_overlap and valid_hit and hero.dead and paused and main._menu.visible,
		"Último corazón: sólo intersección real y visible durante SWING causa derrota y abre menú")
	if not hero.dead or not paused:
		return
	var resume_at: Vector2 = main._resume_button.get_global_rect().get_center()
	_touch(33,resume_at,true)
	_touch(33,resume_at,false)
	await step(10)
	check(not hero.dead and not paused and trap.state == TRAP.State.IDLE and hero.position.distance_to(checkpoint+Vector2(55,0)) < 8.0,
		"Volver al farol rearma la pesa sin daño residual ni reloj pendiente")
	var reload := CollectionProgress.new(main.collection_progress.path)
	check(_prize_ids.size()==2 and _prize_ids.all(func(id: String): return reload.has_item(id)),
		"Premio y cristal del desvío persisten después de derrota real y rearme")


func _weight_overlap(body: AnimatableBody2D) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = hero.body_collision.shape
	query.transform = hero.body_collision.global_transform
	query.collision_mask = 1
	for hit in body.get_world_2d().direct_space_state.intersect_shape(query,10):
		if hit.collider == body:
			return true
	return false


func _counterweight_clearance() -> void:
	var room: Node2D = stage.get_meta(&"ruins_weight_ascent",null)
	if not check(is_instance_valid(room), "Contrapeso doble disponible en 3-3"):
		return
	var weight: AnimatableBody2D = room.get("_counterweight")
	var lift: AnimatableBody2D = room.get("_lift")
	var pedal: Vector2 = room.to_global(room.call("control_points")[2])
	await _place(pedal)
	_gesture(0.0,true)
	if not check(await _until(func(): return float(room.get("lift_fraction")) > .999,2.7)
		and not bool(room.get("locked")) and hero.is_on_floor(), "Orientaciones erróneas dejan elevar ambas piezas sin fijación"):
		return
	check(absf(weight.position.y - 478.0) < .1 and absf(lift.position.y - 378.0) < .1,
		"La primera altura completa coincide con ambas colisiones físicas")
	_gesture(0.0,false)
	var clearance := INF
	var overlap := false
	var start := stage.seconds
	while stage.seconds-start < 1.8:
		await step(1)
		var rect: Rect2 = room.call("counterweight_rect")
		var capsule := hero.body_collision.shape as CapsuleShape2D
		clearance = minf(clearance,hero.position.y - capsule.height - (room.position.y+rect.end.y))
		overlap = overlap or _weight_overlap(weight)
	print("CONTRAPESO holgura mínima: ",clearance," overlap=",overlap," cota final=",weight.position.y)
	check(not overlap and clearance > 3.0 and absf(weight.position.y-415.0)<.1 and absf(lift.position.y-535.0)<.1
		and hero.health==3 and hero.is_on_floor() and not hero.crouching,
		"Al soltar bajo la bandeja puedes erguirte sin contacto y las dos losas regresan")
	# Otro ascenso fallido. Intentar salir de inmediato atravesando la
	# cara inferior unilateral, con un doble salto real. La puerta nunca
	# abre por saltar al eje ni por haber tocado una sola pieza.
	_gesture(0.0,true)
	await _until(func(): return float(room.get("lift_fraction")) > .999,2.7)
	_gesture(0.0,false)
	await _jump_real(room.to_global(Vector2(465,378)),true)
	print("CONTRAPESO salto tras liberar: ",hero.position-room.position," suelo=",hero.is_on_floor())
	check(hero.health == 3 and hero.is_on_floor() and not bool(room.get("locked")) and not (room.get("_upper") as CollisionShape2D).disabled,
		"Saltar desde un peso fallido no aplasta, ni evita por abajo el cierre")
	check(await _walk(room.position.x+70.0) and await _until(func(): return hero.is_on_floor() and absf(hero.position.y-600.0)<6.0,2.1)
		and hero.health==3,"Puede abandonar cualquier altura y volver al suelo de ambos mandos")

	# Ahora fijar correctamente los dos haces, tomar la vía breve y
	# comprobar dos alturas de contacto físico y el camino de vuelta.
	if not check(await _orient(room,0,int(room.call("required_orientation",0))) and await _orient(room,1,int(room.call("required_orientation",1)))
		and await _weight(room,func(): return bool(room.get("locked")),5.0), "Tras liberar mal puede rectificar ambas orientaciones y fijar las piezas"):
		return
	_gesture(0.0,false)
	await _wait(0.65)
	if not check(await _jump_real(room.to_global(Vector2(465,478))) and rides_floor(weight),
		"Un salto normal desde suelo toma el contrapeso fijado a y478 por contacto real"):
		return
	if not check(await _jump_real(room.to_global(Vector2(465,378))) and hero.is_on_floor() and absf(hero.position.y-378.0)<5.0,
		"Desde el apoyo inferior salta a la cresta física y378 sin aplastar ni atravesar muro"):
		return
	await _go_cross(room.position.x+360.0)
	check(rides_floor(lift) and absf(hero.position.y-378.0)<4.0,"Desde la cresta regresa a la lente fijada, ambas superficies a la misma altura")
	await _go_cross(room.position.x+80.0)
	check(await _until(func(): return hero.is_on_floor() and absf(hero.position.y-600.0)<6.0,2.1)
		and hero.health==3 and bool(room.get("locked")), "Vuelve al suelo en sentido contrario sin perder fijación ni corazón")
