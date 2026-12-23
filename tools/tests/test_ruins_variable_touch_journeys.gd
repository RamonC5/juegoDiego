extends "res://tools/tests/test_ruins_touch_journeys.gd"
## El gesto clásico conserva siempre la altura completa: para medir
## realmente salto variable se usa la otra disposición oficial (cruceta
## táctil directa), con salto completo DESACTIVADO. Mantener el dedo y
## soltarlo son contactos de pantalla, no llamadas de salto a Diego.
## RUINAS_TOUCH_MIRROR=1 intercambia los lados, RUINAS_ALTERNATE=1 elige
## el itinerario bajo. RUINAS_DIRECT_COMPACT=1 ensaya 640×360.
## Todo el combate y el guardado siguen activos.

var _pad_unit := 0.0
var _axis_sign := 0
var _down_applied := false
var _axis_calls := 0
var _axis_changes := 0
var _jump_finger := false
var _jump_point := Vector2.ZERO
var _jump_count := 0
var _jump_ticks := 0
var _hold_goal := 24
var _next_hold := 24
var _short_releases := 0
var _long_releases := 0
var _min_hold := 999
var _max_hold := 0
var _held_in_game := true
var _sample := false
var _sample_air := false
var _sample_origin := 0.0
var _sample_minimum := 0.0
var _sample_hold := 24
var _sample_short_peak := 0.0
var _sample_long_peak := 0.0
var _sample_short := 0
var _sample_long := 0
var _crystal_short := false


func _viewport_size() -> Vector2i:
	return Vector2i(640,360) if OS.get_environment("RUINAS_DIRECT_COMPACT")=="1" else super._viewport_size()

func _minimum_touch_events() -> int:
	return 100


func _configure_controls() -> void:
	await super._configure_controls()
	main.settings.classic_touch = false
	main.settings.full_jump = false
	main._apply_settings()
	main.touch.refresh()
	await process_frame
	_move_at = main.touch.control_rect(&"pad").get_center()
	_pad_unit = main.touch.control_rect(&"pad").size.x / 3.0
	_jump_at = main.touch.control_rect(&"jump").get_center()
	_axis_sign = 0
	_down_applied = false
	_axis_calls = 0
	_axis_changes = 0
	_jump_finger = false
	_jump_count = 0
	_jump_ticks = 0
	_next_hold = 24
	_hold_goal = 24
	_short_releases = 0
	_long_releases = 0
	_min_hold = 999
	_max_hold = 0
	_held_in_game = true
	_sample = false
	_sample_short_peak = 0.0
	_sample_long_peak = 0.0
	_sample_short = 0
	_sample_long = 0
	_crystal_short = false
	hero.jumped.connect(_begin_height_sample)
	check(hero.controls.direct_touch_scheme and not hero.controls.full_jump and _pad_unit>0.0,
		"Cruceta directa y botón separado de salto variable auténticos")


func _input_axis(value: float) -> void:
	_axis_calls += 1
	_last_axis = value
	var direction := 0 if absf(value)<0.13 else int(signf(value))
	if direction == _axis_sign and _want_down == _down_applied and _finger:
		return
	if not _finger and direction == 0 and not _want_down:
		return
	if not _finger:
		_touch(10,_move_at,true)
		_finger = true
	_axis_sign = direction
	_down_applied = _want_down
	_axis_changes += 1
	_drag(_move_at+Vector2(float(direction)*_pad_unit*.87, _pad_unit*.87 if _want_down else 0.0))


func _input_clear() -> void:
	_release_jump()
	super._input_clear()
	_axis_sign = 0
	_down_applied = false


func _guide(x: float, _limit := 1.0) -> void:
	# La cruceta directa no ofrece eje analógico. La neutralización del
	# pulgar usa deceleración real de suelo/aire, con margen de 6px.
	var acceleration := hero.tuning.braking*1.28 if hero.is_on_floor() else hero.tuning.air_acceleration*.50
	var drift := hero.velocity.x*absf(hero.velocity.x)/(2.0*acceleration)
	var error := x-hero.position.x-drift
	_input_axis(0.0 if absf(error)<=6.0 else signf(error))


func _input_jump() -> void:
	# El segundo salto siempre exige una nueva huella tras la suelta.
	_release_jump()
	_hold_goal = _next_hold
	_next_hold = 24
	var offsets := [Vector2(7,-4),Vector2(-12,6),Vector2(5,9),Vector2(-8,-9)]
	_jump_point = _jump_at+offsets[_jump_count%offsets.size()]
	_jump_count += 1
	_jump_ticks = 0
	_touch(11,_jump_point,true)
	_jump_finger = true


func _release_jump() -> void:
	if not _jump_finger:
		return
	_touch(11,_jump_point,false)
	_jump_finger = false
	if _jump_ticks > 0:
		_min_hold = mini(_min_hold,_jump_ticks)
		_max_hold = maxi(_max_hold,_jump_ticks)
		_short_releases += int(_jump_ticks<=9)
		_long_releases += int(_jump_ticks>=18)


func step(count: int) -> void:
	for frame in count:
		await super.step(1)
		if not is_instance_valid(hero):
			_sample = false
			_jump_finger = false
			continue
		if _jump_finger:
			_held_in_game = _held_in_game and hero.controls.touch_variable_jump_held and hero.controls.held(&"jump")
			_jump_ticks += 1
			if _sample:
				_sample_hold = _jump_ticks
			if _jump_ticks >= _hold_goal:
				_release_jump()
		if _sample:
			_sample_air = _sample_air or not hero.is_on_floor()
			_sample_minimum = minf(_sample_minimum, hero.position.y)
			if _sample_air and hero.is_on_floor():
				_finish_height_sample()


func _begin_height_sample() -> void:
	# No adjudicar altura parcial del primer impulso a un doble salto.
	_sample = hero.jumps_used == 1
	_sample_air = false
	_sample_origin = hero.position.y
	_sample_minimum = _sample_origin
	_sample_hold = _jump_ticks if _jump_finger else 0


func _finish_height_sample() -> void:
	_sample = false
	var peak := _sample_origin-_sample_minimum
	if _sample_hold <= 9:
		_sample_short += 1
		_sample_short_peak = maxf(_sample_short_peak,peak)
	elif _sample_hold >= 18:
		_sample_long += 1
		_sample_long_peak = maxf(_sample_long_peak,peak)


func _floor_rect() -> Rect2:
	for i in hero.get_slide_collision_count():
		var hit := hero.get_slide_collision(i)
		if hit.get_normal().dot(Vector2.UP) <= 0.6:
			continue
		var support := hit.get_collider()
		if support is ForestPlatform:
			return Rect2(stage.to_local(support.global_position),support.dimensions)
	return Rect2()


func jump_to(x: float, floor_y: float) -> bool:
	if not await _settle():
		return false
	for attempt in 3:
		if hero.is_on_floor() and absf(hero.position.y-floor_y)<5.0 and absf(hero.position.x-x)<32.0:
			return true
		var rise := hero.position.y-floor_y
		var horizontal := absf(x-hero.position.x)
		var direction := signf(x-hero.position.x)
		var support := _floor_rect()
		# En la cruceta, correr se obtiene por pasos reales en firme;
		# no despegar quieto desde mitad de una losa estrecha si hay que
		# llegar a otra. Reservar un margen real antes de su borde.
		if horizontal>145.0 and support.has_area() and direction!=0.0:
			var takeoff := hero.position.x+direction*minf(92.0,horizontal-95.0)
			takeoff = clampf(takeoff,support.position.x+28.0,support.end.x-28.0)
			if (takeoff-hero.position.x)*direction>18.0:
				_input_axis(direction)
				for tick in 60:
					if (takeoff-hero.position.x)*direction<=3.0 or hero.dead or not hero.is_on_floor():
						break
					await step(1)
				if hero.dead:
					return false
				horizontal = absf(x-hero.position.x)
		var low_landing := rise<=0.0 and horizontal<=120.0
		_next_hold = 8 if low_landing or (rise<=48.0 and horizontal<=95.0) else (16 if rise<=92.0 and horizontal<=145.0 else 24)
		# El salto de hueco conserva la carrera y se mantiene hasta el
		# ápice. Soltar antes sólo en saltos cortos con apoyo cercano.
		if (absf(hero.velocity.x)>180.0 and not low_landing) or not hero.is_on_floor():
			_next_hold=24
		_input_jump()
		var airborne := false
		for tick in 145:
			_guide(x)
			await step(1)
			if hero.dead:
				break
			airborne = airborne or not hero.is_on_floor()
			if airborne and hero.is_on_floor() and tick>5:
				break
		_input_clear()
		if hero.is_on_floor() and absf(hero.position.y-floor_y)<5.0 and absf(hero.position.x-x)<32.0:
			return true
		if hero.dead or not hero.is_on_floor():
			break
	print("SALTO VARIABLE: destino ",Vector2(x,floor_y)," pie=",hero.position)
	return false

func _route_edge_jump(from: Rect2, to: Rect2, target := INF) -> bool:
	# La cruceta directa necesita una carrera breve en el apoyo, no
	# caminar hasta su filo, detenerse y pedir un salto largo a su centro.
	# La recepción física se hace en el borde alcanzable y después se
	# camina al destino original. No cambia ninguna plataforma.
	var forward := from.get_center().x <= to.get_center().x
	var direction := 1.0 if forward else -1.0
	var takeoff := from.end.x-35.0 if forward else from.position.x+35.0
	if forward and to.position.y<from.position.y and to.position.x<from.end.x:
		takeoff = clampf(to.position.x-42.0,from.position.x+35.0,from.end.x-35.0)
	elif not forward and to.position.y<from.position.y and to.end.x>from.position.x:
		takeoff = clampf(to.end.x+42.0,from.position.x+35.0,from.end.x-35.0)
	var landing:float = to.position.x+minf(75.0,to.size.x*.5) if forward else to.end.x-minf(75.0,to.size.x*.5)
	if not is_inf(target):
		landing = target
	if live and _cautious and stage.DEFINITION.level_number==1 and absf(from.position.x-17080.0)<1.0 and absf(to.position.x-17580.0)<1.0:
		landing = 17640.0
	var near_edge := minf(landing,to.position.x+minf(55.0,to.size.x*.5)) if forward else maxf(landing,to.end.x-minf(55.0,to.size.x*.5))
	var approach := clampf(takeoff-direction*72.0,from.position.x+30.0,from.end.x-30.0)
	# Apoyos solapados: se mantiene el punto de despegue despejado de
	# la pared superior; no retrocedemos bajo una losa sólida.
	if to.position.y<from.position.y and from.intersects(Rect2(to.position.x,from.position.y,to.size.x,from.size.y)):
		approach = takeoff
	if not await _walk_on(approach,from.position.y) or not await jump_to(near_edge,to.position.y):
		return false
	return await _walk_on(landing,to.position.y)

func _side_crystal_jump() -> bool:
	# Este salto opcional nunca necesita la altura máxima: desde y446
	# se llega al cristal por una pulsación de 6 ticks, .10 s reales.
	_next_hold = 6
	var result := await super._side_crystal_jump()
	var site := _variation_site(&"contrafuerte")
	_crystal_short = result and stage.collectibles.any(func(item):return item.position==site.crystal_reward and item.taken)
	return check(_crystal_short,"Cristal del contrafuerte por salto variable de .10s real")


func _board_lower_quarry(ferry: ForestMovingPlatform) -> bool:
	# Con la cruceta de carrera progresiva, el primer contacto en el
	# extremo no es una buena posición para soltar el pulgar: la losa
	# parte a 240px/s. Caminar hasta una parte central del tablero real
	# y solo entonces viajar sin dirección. Si no hay apoyo, no se
	# declara éxito ni se desplaza a Diego con código.
	if not await _walk_on(16835.0,600.0):
		return false
	for tick in 850:
		if ferry.position.x<=ferry.definition.start_position.x+4.0:
			break
		await step(1)
	_input_axis(1.0)
	var contact := false
	for tick in 112:
		if hero.dead or hero.position.y>635.0:
			break
		if ferry.carries(hero):
			contact = true
			if absf(hero.position.x-ferry.position.x)<ferry.definition.width*.25:
				_input_clear()
				await step(3)
				if ferry.carries(hero):
					return true
				_input_axis(1.0)
		await step(1)
	_input_clear()
	print("Embarque directo cantera no consolidado · contacto=",contact," pie=",hero.position," cubierta=",ferry.position)
	return false

func _jump_to_moving(body: PhysicsBody2D, offset_x := 0.0, allow_double := false) -> bool:
	# Mismo requisito físico de contacto que el arnés de óptica, pero
	# anticipando la frenada digital de cruceta en lugar de eje continuo.
	if not is_instance_valid(body):
		return false
	for attempt in 4:
		if _on_moving(body):
			_input_clear()
			return true
		if not await _settle():
			return false
		_input_jump()
		var airborne := false
		for tick in 145:
			_guide(body.global_position.x+offset_x)
			await step(1)
			if _on_moving(body):
				_input_clear()
				return true
			if hero.dead:
				break
			airborne = airborne or not hero.is_on_floor()
			if allow_double and airborne and tick==16 and not hero.is_on_floor() and hero.jumps_used<2:
				_input_jump()
			if airborne and hero.is_on_floor() and tick>5:
				break
		_input_clear()
	print("Apoyo digital no alcanzado ",body.global_position," pie=",hero.position)
	return false


func _close_scene() -> void:
	if stage.DEFINITION.level_number in [1,2,3]:
		check(_held_in_game and _short_releases>0 and _long_releases>0 and _min_hold<=9 and _max_hold>=18,
			"El botón físico mantuvo y liberó saltos variable corto/largo")
		check(_sample_short>0 and _sample_long>0 and _sample_long_peak>_sample_short_peak+8.0,
			"La altura medida responde a duración del dedo, no solo etiqueta de ajuste")
		check(_axis_changes>0 and _axis_changes<_axis_calls and _only_touch,
			"Cruceta digital mantenida, sin vector virtual")
		print("VARIABLE RUINAS ",stage.DEFINITION.level_id," corto/largo=",_short_releases,"/",_long_releases,
			" hold ticks=",_min_hold,"..",_max_hold," ápice corto/largo=",_sample_short_peak,"/",_sample_long_peak,
			" muestras=",_sample_short,"/",_sample_long," ajustes cruceta=",_axis_changes,"/",_axis_calls)
	await super._close_scene()
