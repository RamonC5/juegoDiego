extends "res://game/features/enemies/fauna/reactive_biome_enemy.gd"
## Variantes locales que conservan las cinco especies y sus sprites.
## La misma ficha de Brincamar distingue una balsa abierta de una emboscada
## en profundidad; nunca salta desde una cueva sellada hacia el aire.

var water: CoralWater
var deep_ambush: bool
var swimming_ray: bool
var _lane_start: Vector2
var _lane_end: Vector2
var _bank_pitch: float
var _pulse_radius := 0.0
var _bubble_live := false
var _relief_ground := false
var _roll_face := 0.0
var _roll_origin := 0.0
var _roll_finished := false
var _roll_visual_angle := 0.0
# V9: una rompiente tiene columna de salida propia, aunque su volumen
# forme parte de un océano profundo. El cuerpo nunca sale bajo una roca.
var _v9_breach_limits := Vector2.INF
var _v9_ground := false
var _breach_shift := 0.0
var _breach_rise := 0.0


func _ready() -> void:
	var scene := get_parent() as Node2D
	if scene.has_meta(&"coral_v9_dive_spans"):
		_v9_ground = kind in ["pinzamarea","erifaro"]
		var gaps: Dictionary = scene.get_meta(&"coral_v9_breach_limits",{})
		if kind=="brincamar":
			_v9_breach_limits=gaps.get(spawn_index,Vector2.INF)
	var body_height := float(design.height)
	var center := global_position - Vector2(0, body_height * 0.55)
	for volume: CoralWater in scene.get("dive_waters"):
		if volume.covers_x(center.x) and center.y >= volume.surface_y() + 6.0 and center.y < volume.floor_y_at(center.x):
			if water == null or volume.surface_y() > water.surface_y():
				water = volume
	if is_instance_valid(water):
		deep_ambush = kind == "brincamar" and not _v9_breach_limits.is_finite() and (water.sealed or global_position.y - water.surface_y() > 137.0)
		swimming_ray = kind == "rayaleta"
		design = design.duplicate()
		if deep_ambush:
			design["windup"] = 0.84
			design["reach"] = 178.0
			design["recovery"] = 2.15
			design["warning"] = "Las aletas se repliegan y nacen burbujas sobre el cuerpo."
			design["counter"] = "Nada hacia un lado y cruza al regresar al fondo."
		elif swimming_ray:
			design["habitat"] = "water"
			design["attack"] = "torpedo"
			design["windup"] = 0.86
			design["reach"] = 196.0
			design["speed"] = 122.0
			design["warning"] = "La raya inclina las aletas y recoge las puntas antes de acelerar."
			design["counter"] = "Cambia de profundidad al salir la carga; alcanza su flanco al remontar."
		elif kind == "pinzamarea":
			design["counter"] = "Nada por encima de la pinza abierta o da marcha atrás."
		elif kind == "erifaro":
			design["counter"] = "Rodea el erizo por arriba y espera a que vuelva a esconder las púas."
		if not is_flyer() and not _v9_ground:
			# Seguir agarrado a la misma repisa, sin caminar fuera de su agua.
			var margin := ground_edge_margin()
			var lane := Vector2(water.global_position.x + margin, water.global_position.x + water.width - margin)
			movement_bounds = Vector2(maxf(movement_bounds.x, lane.x), minf(movement_bounds.y, lane.y))
			patrol = Vector2(maxf(patrol.x, lane.x), minf(patrol.y, lane.y))
	super._ready()
	# Sólo las nuevas pendientes de las aventuras de Coral: conservar
	# el contacto de las patas al bajar escalones inclinados. Los
	# animales sumergidos no usan agarre ni ajuste de cuerpo a suelo.
	_relief_ground = not is_flyer() and get_parent().has_meta(&"coral_relief_chapters")
	if _relief_ground:
		floor_snap_length = 18.0


func flight_position(seconds: float) -> Vector2:
	if _v9_breach_limits.is_finite() and is_instance_valid(water):
		# Nace debajo del calado del bote (posición segura). Después se
		# acerca a la lámina con la natación real para poder verse en
		# pantalla pequeña antes de emerger. El objetivo nunca sustituye
		# el movimiento ni cancela la colisión del cuerpo.
		var point:=super.flight_position(seconds)
		var surface:=water.surface_y()
		var lifted:=smoothstep(0.0,0.82,seconds)*35.0
		point.y=maxf(surface+_height+26.0,point.y-lifted)
		return point
	if not swimming_ray:
		return super.flight_position(seconds)
	# La raya nada de banco a banco con una onda vertical más amplia que
	# el antiguo planeo seco. Se mantiene en su carril y el ataque fija su rumbo.
	var half := clampf((patrol.y - patrol.x) * 0.5, 0.0, 136.0)
	var phase := seconds * 1.24 + float(spawn_index % 8) * 0.43
	return _home + Vector2(sin(phase) * half * 0.88,
		sin(phase * 0.78) * 23.0 + cos(phase * 0.42) * 10.0)


func _entrance_depth_matches() -> bool:
	# Los peces de las balsas también pueden avisar al pasar por arriba.
	# La fauna de arrecife solo sale si Diego está dentro del mismo volumen.
	return super._entrance_depth_matches() and (not _needs_same_water() or player.swim_water == water)


func _needs_same_water() -> bool:
	return not _v9_ground and is_instance_valid(water) and (kind != "brincamar" or deep_ambush)


func _inside_sanctuary(at: Vector2) -> bool:
	var coast := get_parent() as CoralStage
	return super._inside_sanctuary(at) or (coast != null and coast.sheltered(at - Vector2(0, 49)))


func _physics_process(delta:float) -> void:
	if _v9_ground and active and is_instance_valid(player) and absf(player.global_position.x-global_position.x)<=SIMULATION_RANGE:
		# La pinza de la orilla conserva el medio de su centro actual.
		# Puede salir del agua andando por la pendiente soportada, no
		# persigue en el aire ni se teletransporta a otro volumen.
		var coast := get_parent() as CoralStage
		var candidate: CoralWater = coast.water_at(global_position.x) if coast != null else null
		water = candidate if candidate != null and candidate.water_column_contains(_source(),1.0) else null
	# En una repisa húmeda la fauna móvil puede rodear a Diego por
	# arriba. Antes sus cuerpos sólidos consultaban sólo terreno: si
	# el nadador avanzaba hasta solapar la cápsula desde arriba, Godot
	# no hallaba separación posible entre ambos y el lecho. La oposición
	# es recíproca exclusivamente dentro del mismo medio V9. No se toca
	# la máscara de Diego, los sensores, daño, velocidad ni tiempos.
	if kind in ["erifaro","rayaleta","brincamar","pinzamarea"] and get_parent().has_meta(&"campaign_forks_v1"):
		var shared_water := is_instance_valid(player) and is_instance_valid(water) and player.swim_water==water
		if get_collision_mask_value(2)!=shared_water:
			set_collision_mask_value(2,shared_water)
	if _surface_hunter() and active and entrance_ready:
		# La cubierta queda entre el pie y la aleta mientras el pez aún
		# está sumergido. Un pisotón solo existe tras aparecer de verdad.
		_stomp.enabled = player.swim_water==water or global_position.y < water.surface_y()-18.0
	super._physics_process(delta)
	if _surface_hunter() and active and entrance_ready:
		_stomp.enabled = player.swim_water==water or global_position.y < water.surface_y()-18.0


func _surface_hunter() -> bool:
	return is_instance_valid(water) and kind == "brincamar" and not deep_ambush


func _reactive_target_allowed(at: Vector2) -> bool:
	if not super._reactive_target_allowed(at):
		return false
	if _v9_ground:
		# En la rompiente hay continuidad de patas y de visión.
		# Un crustáceo del fondo sólo combate en su agua; uno de
		# superficie sólo alcanza el primer calado físicamente visible.
		var target_water := player.swim_water
		if target_water == water:
			return true
		if is_instance_valid(water) and target_water == null:
			return _source().y <= water.surface_y()+105.0 and absf(at.y-global_position.y)<128.0
		if water == null and is_instance_valid(target_water):
			return at.y <= target_water.surface_y()+112.0 \
				and absf(global_position.y-target_water.surface_y()) < 112.0 \
				and (target_water.covers_x(global_position.x-90.0) or target_water.covers_x(global_position.x+90.0))
		return false
	if not is_instance_valid(water):
		return player.swim_water == null
	if player.swim_water == water:
		return true
	# El pez de superficie conserva la oportunidad de saltar junto al
	# tronco sobre su canal. No adquiere a Diego en tierra firme.
	return _surface_hunter() and water.covers_x(at.x) and at.y >= water.surface_y() - 150.0 and at.y <= water.surface_y() + 14.0


func _reactive_line_of_sight(from: Vector2, to: Vector2) -> bool:
	return _clear(from,to,_surface_hunter() and to.y < from.y)


func _reactive_body_span() -> Vector2:
	var span := super._reactive_body_span()
	if _v9_ground:
		return span # el suelo real, no el límite X del medio, decide la marcha.
	if _v9_breach_limits.is_finite():
		return Vector2(maxf(span.x,_v9_breach_limits.x),
			maxf(maxf(span.x,_v9_breach_limits.x),minf(span.y,_v9_breach_limits.y)))
	if not is_instance_valid(water):
		return span
	var parent := get_parent() as Node2D
	# Los canales abiertos tienen un corredor en cada orilla para
	# zambullirse ANTES de poder usar el impulso ofensivo. Conservar
	# el hogar original (queda dentro de los tres corredores de balsa)
	# y evitar que el pez físicamente cierre el calado de entrada.
	var margin := _half_width + 9.0
	var left_margin:=margin
	var right_margin:=margin
	if _surface_hunter():
		# La pendiente sólida del extremo también necesita paso
		# lateral antes de bajar; conservar el hogar de autoría aunque
		# esté algo más cerca de la primera orilla.
		left_margin=maxf(margin,minf(250.0,_home_global.x-water.global_position.x))
		right_margin=maxf(margin,minf(250.0,water.global_position.x+water.width-_home_global.x))
	var left := parent.to_local(Vector2(water.global_position.x + left_margin, global_position.y)).x
	var right := parent.to_local(Vector2(water.global_position.x + water.width - right_margin, global_position.y)).x
	return Vector2(maxf(span.x,left), maxf(maxf(span.x,left),minf(span.y,right)))


func _reactive_speed() -> float:
	match kind:
		"brincamar": return 295.0
		"rayaleta": return 300.0
		"pinzamarea": return 170.0 if _height >= 80.0 else 205.0
		"erifaro": return 180.0
		"tintapop": return 0.0
	return super._reactive_speed()


func _reactive_spacing() -> float:
	match kind:
		"rayaleta": return maxf(_half_width + 45.0, float(design.reach) * .55)
		"brincamar": return maxf(_half_width + 35.0, 68.0)
		"pinzamarea": return maxf(_half_width + 36.0, float(design.reach) * .5)
		"erifaro": return _half_width + 30.0
	return super._reactive_spacing()


func _can_approach_sanctuary(at: Vector2) -> bool:
	if not super._can_approach_sanctuary(at):
		return false
	var stage := get_parent() as CoralStage
	if stage != null:
		var old:=global_position-Vector2(0,_height*.5)
		var next:=at-Vector2(0,_height*.5)
		for point:Vector2 in stage.shelters:
			var offset:Vector2=(point-next).abs()
			if offset.x<=78.0+_half_width and offset.y<=65.0+_height*.4 and point.distance_to(next)<point.distance_to(old):
				return false
	return true


func _reactive_air_goal(target: Vector2) -> Vector2:
	if not is_instance_valid(water):
		return super._reactive_air_goal(target)
	var parent := get_parent() as Node2D
	if kind == "tintapop":
		return _home
	if deep_ambush:
		# Busca una cota por debajo del torso y reajusta el ascenso
		# durante toda la preparación, sin revelar el carril.
		var side := signf(target.x-global_position.x)
		if is_zero_approx(side): side=_direction
		return parent.to_local(_water_position(Vector2(target.x-side*52.0,target.y+49.0)))
	if _surface_hunter() and player.swim_water != water:
		return parent.to_local(_water_position(Vector2(target.x-signf(target.x-global_position.x)*62.0,water.surface_y()+_height+14.0)))
	var target_center := target - Vector2(0,44.0)
	var offset := target_center-_source()
	var spacing := _reactive_spacing()
	var goal := global_position + offset - offset.normalized()*spacing
	if swimming_ray:
		# La caza no es una pared horizontal: las aletas buscan una
		# cota de ataque por encima o por debajo del torso. La raya
		# aproxima lateralmente, pero deja un carril libre para Diego;
		# solo la carga comprometida recorre después esa diagonal.
		var vertical:=signf(_home_global.y-_height*.53-target_center.y)
		if is_zero_approx(vertical):vertical=-1.0
		var lateral:=signf(target_center.x-global_position.x)
		if absf(target_center.x-global_position.x)<10.0:lateral=_direction
		goal.x=target_center.x-lateral*maxf(96.0,spacing*.85)
		goal.y=target_center.y+_height*.53+vertical*(85.0 if vertical>0.0 else 105.0)
	return parent.to_local(_water_position(goal))


func _reactive_air_steer(goal: Vector2, speed: float, delta: float, accel: float = 1200.0) -> void:
	if not is_instance_valid(water):
		super._reactive_air_steer(goal,speed,delta,accel)
		return
	if kind == "tintapop":
		velocity = Vector2.ZERO # Tentáculos anclados al sustrato.
		return
	var parent := get_parent() as Node2D
	var target := parent.to_local(_water_position(parent.to_global(goal)))
	reactive_domain = _reactive_body_span()
	target.x=clampf(target.x,reactive_domain.x,reactive_domain.y)
	var gap:=target-position
	# Natación relativa al agua. Compensa parcialmente la corriente cerca
	# del objetivo, conserva arrastre al perseguir y no proyecta el pez
	# fuera del volumen. Usar velocidad real después de cada colisión.
	var current:=Vector2(water.current_at(_source().y,_source().x),water.vertical_current_at(_source().x,_source().y))
	var desired:=gap.normalized()*minf(speed,sqrt(2.0*accel*gap.length()))+current*minf(1.0,gap.length()/90.0)
	velocity=velocity.move_toward(desired,accel*delta)
	var next:=position+velocity*delta
	var bounded:=parent.to_local(_water_position(parent.to_global(next)))
	# Si venimos de un salto aéreo, volver al agua paso a paso. Nunca
	# proyectar de golpe el cuerpo desde la cubierta a la lámina.
	var here:=parent.to_local(_water_position(global_position))
	for axis in 2:
		if absf(here[axis]-position[axis])<.01:
			next[axis]=bounded[axis]
		elif absf(next[axis]-here[axis])>absf(position[axis]-here[axis]):
			next[axis]=position[axis]
	next.x=clampf(next.x,reactive_domain.x,reactive_domain.y)
	# Un talud puede exigir una corrección en Y mayor que el paso
	# actual: nunca convertir ese límite en una proyección instantánea.
	var motion:=(next-position).limit_length(velocity.length()*delta)
	var before:=global_position
	if _can_approach_sanctuary(global_position+motion):
		move_and_collide(motion)
	velocity=(global_position-before)/maxf(delta,.001)


func _reactive_ground_step(face:float,advance:float)->bool:
	if not _relief_ground:return super._reactive_ground_step(face,advance)
	if absf(face)<.001:return true
	var span:=_reactive_body_span()
	var target_x:=position.x+face*advance
	if target_x<span.x or target_x>span.y:return false
	if not _can_approach_sanctuary(global_position+Vector2(face*advance,0)):return false
	if not is_on_floor():return false
	var ahead:=_half_width+advance+8.0
	var reach:=maxf(20.0,ahead*tan(deg_to_rad(33.0))+8.0)
	var query:=PhysicsRayQueryParameters2D.create(global_position+Vector2(face*ahead,-reach),global_position+Vector2(face*ahead,reach),TERRAIN_MASK)
	query.exclude=[get_rid()]
	var hit:=get_world_2d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and Vector2(hit.normal).y<=-cos(deg_to_rad(33.0)) \
		and absf(Vector2(hit.position).y-global_position.y)<=reach-3.0


func _can_step(face:float,advance:float)->bool:
	if not _relief_ground:return super._can_step(face,advance)
	if action==Action.ROAM and behaviour==Behaviour.PATROL and reactive_memory<=0.0:
		var bounds:=_ground_bounds()
		if position.x+face*advance<bounds.x or position.x+face*advance>bounds.y:return false
	return _reactive_ground_step(face,advance)


func _reactive_move(delta: float) -> void:
	if kind == "tintapop":
		behaviour=Behaviour.CHASE
		_reactive_face(reactive_last_seen,action==Action.TELL)
		velocity=Vector2.ZERO
		return
	super._reactive_move(delta)


func _local_turn_available() -> bool:
	var coast:=get_parent() as CoralStage
	return (coast==null or coast.coral_combat_turn_available(self,false)) and super._local_turn_available()


func _reactive_conflict() -> bool:
	var coast:=get_parent() as CoralStage
	return (coast!=null and not coast.coral_combat_turn_available(self,true)) or super._reactive_conflict()


func _eligible() -> bool:
	if not is_instance_valid(player) or not reactive_seen or _reactive_reaction_left > 0.0 or not _reactive_can_prepare() or not _reactive_target_allowed(player.global_position):
		return false
	var difference := _player_center() - _source()
	if deep_ambush and player.swim_water == water:
		return absf(difference.x) < 98.0 and difference.y < -34.0 and difference.y > -184.0 and _clear(_source(), _player_center())
	if swimming_ray:
		return difference.length() <= float(design.reach) and difference.length() >= 48.0 and _clear(_source(), _player_center())
	return super._eligible()


func _hit_point(from: Vector2, to: Vector2, radius: float, source: Vector2) -> bool:
	if _needs_same_water() and (not is_instance_valid(player) or player.swim_water != water):
		return false
	if _surface_hunter() and player.swim_water != water and source.y > water.surface_y()+4.0:
		return false
	return super._hit_point(from, to, radius, source)


func _check_contact() -> void:
	if not is_instance_valid(player) or not _reactive_target_allowed(player.global_position) or not _clear(_source(),_player_center()):
		return
	if _surface_hunter() and player.swim_water!=water and _source().y>water.surface_y()+4.0:
		return
	super._check_contact()


func reset_awareness()->void:
	_roll_face=0.0
	_roll_finished=false
	_roll_visual_angle=0.0
	_breach_shift=0.0
	_breach_rise=0.0
	if _relief_ground:_bank_pitch=0.0
	super.reset_awareness()


func _begin_tell() -> void:
	_roll_face=0.0
	_roll_finished=false
	_breach_shift=0.0
	_breach_rise=0.0
	super._begin_tell()
	# Coral no se aceleró en V6. Un décimo adicional da margen al
	# nadador sin ralentizar al depredador ni cambiar el impulso.
	var stage := get_parent() as CoralStage
	if stage != null and stage._authored_campaign and stage.DEFINITION.level_number in [1,2,3]:
		duration += 0.10
		remaining = duration
	_lane_start=Vector2.ZERO
	_lane_end=Vector2.ZERO
	if design.attack=="claw":
		_locked_lateral_origin=Vector2.ZERO
		_locked_lateral_tip=Vector2.ZERO


func _reactive_commit_plan() -> bool:
	if not super._reactive_commit_plan():
		return false
	if _relief_ground and kind=="erifaro" and is_on_floor():
		var normal:=get_floor_normal()
		var downhill:=signf(normal.x)
		if absf(normal.x)>=sin(deg_to_rad(10.0)) and absf(normal.x)<=sin(deg_to_rad(33.0)) \
				and (aimed_at.x-global_position.x)*downhill>12.0 and _reactive_ground_step(downhill,18.0):
			_roll_face=downhill
			_roll_origin=global_position.x
			_roll_finished=false
	if _v9_breach_limits.is_finite():
		return _plan_open_breach()
	if not deep_ambush and not swimming_ray:
		return true
	_lane_start = _source()
	var aim := aimed_at - _lane_start
	if deep_ambush:
		aim = Vector2(clampf(aim.x, -58.0, 58.0), -clampf(-aim.y + 21.0, 65.0, 186.0))
	else:
		aim = aim.limit_length(float(design.reach))
	var source_offset := _lane_start - global_position
	var destination := _water_position(_lane_start + aim - source_offset) + source_offset
	_lane_end = _clip(_lane_start, destination)
	return _lane_end.distance_to(_lane_start) >= 28.0


# Elegir un arco realmente libre para el cuerpo, con la última posición
# vista al soltar. El trayecto no se vuelve a calcular durante el salto.
func _plan_open_breach() -> bool:
	var start := global_position
	var gap := _reactive_body_span()
	var drift := clampf((aimed_at.x-start.x)*1.8,gap.x-position.x,gap.y-position.x)
	drift=clampf(drift,-145.0,145.0)
	var rise := clampf(_source().y-aimed_at.y+22.0,105.0,230.0)
	# Si un tablón corta la diagonal, el pez sólo puede emerger de su
	# abertura. Nunca atraviesa el tablón ni lo convierte en falso piso.
	for shift:float in [drift,drift*.5,0.0]:
		var previous := start
		var clear := true
		# Planificar la subida que realmente ofrece la amenaza. Un
		# bote unilateral puede estar bajo el pez *después* de la
		# cúspide; el descenso se resuelve por contacto y regreso por
		# el costado, no cancela una salida válida mirando un cuerpo
		# móvil como si fuera el techo permanente de una cueva.
		for i in range(1,6):
			var u := float(i)*.1
			var target := start + Vector2(shift*u,-sin(PI*u)*rise)
			var at := global_transform
			at.origin=previous
			if test_move(at,target-previous):
				clear=false
				break
			previous=target
		if clear:
			_breach_shift=shift
			_breach_rise=rise
			return true
	return false


func _run_strike(delta:float)->void:
	if kind!="erifaro" or is_zero_approx(_roll_face):
		super._run_strike(delta)
		return
	var u:=clampf(1.0-remaining/duration,0.0,1.0)
	# Un rodar corto, comprometido al soltar las púas; ni seguimiento
	# durante la carga ni movimiento después del final del apoyo.
	if not _roll_finished and absf(global_position.x-_roll_origin)<70.0 and u<.66 and is_on_floor() and _reactive_ground_step(_roll_face,8.0):
		_advance_ground_movement(delta,_roll_face*165.0)
	else:
		_roll_finished=true
		velocity.x=0.0
		_hold(delta)
	_pulse("spikes",u)


func _recover()->void:
	_roll_face=0.0
	_roll_finished=false
	super._recover()


func _body_strike(attack: String, u: float, delta: float) -> void:
	if _v9_breach_limits.is_finite():
		var before := _source()
		var target := (get_parent() as Node2D).to_local(takeoff+Vector2(_breach_shift*u,-sin(PI*u)*_breach_rise))
		_travel_air(target,670.0,delta)
		if not _struck:
			_struck=_hit_point(before,_source(),maxf(25.0,_half_width+13.0),_source())
		return
	if not deep_ambush and not swimming_ray:
		super._body_strike(attack, u, delta)
		return
	var before := _source()
	var fraction := sin(u * PI) if deep_ambush else smoothstep(0.0, 1.0, u)
	var target := (get_parent() as Node2D).to_local(takeoff + (_lane_end - _lane_start) * fraction)
	_travel_air(target, 620.0, delta)
	if not _struck:
		_struck = _hit_point(before, _source(), maxf(24.0, _half_width + 9.0), _source())


func _water_position(at: Vector2) -> Vector2:
	var left := water.global_position.x + _half_width + 9.0
	var right := water.global_position.x + water.width - _half_width - 9.0
	var x := clampf(at.x,left,maxf(left,right))
	var top := maxf(water.play_surface_y(x),maxf(water.play_surface_y(x-_half_width),water.play_surface_y(x+_half_width))) + _height + 7.0
	var bottom := minf(water.floor_y_at(x),minf(water.floor_y_at(x-_half_width),water.floor_y_at(x+_half_width))) - 8.0
	return Vector2(x, clampf(at.y, top, maxf(top, bottom)))


func _travel_air(goal: Vector2, speed: float, delta: float) -> void:
	if not is_instance_valid(water):
		super._travel_air(goal, speed, delta)
		return
	var parent := get_parent() as Node2D
	var next:=goal
	if not (_surface_hunter() and action==Action.STRIKE):
		next=parent.to_local(_water_position(parent.to_global(goal)))
	if _surface_hunter():
		var span:=_reactive_body_span()
		next.x=clampf(next.x,span.x,span.y)
	super._travel_air(next,speed,delta)


func _reactive_recovery_motion(delta: float) -> void:
	if _surface_hunter() and global_position.y < water.surface_y()+_height+8.0:
		# El salto comprometido termina bajo la superficie, no atraviesa
		# la cubierta ni sigue persiguiendo por el aire.
		var bounds:=_reactive_body_span()
		var candidate:=clampf(position.x,bounds.x,bounds.y)
		var goal_y:=_home.y
		var stage:=get_parent() as CoralStage
		for ferry in stage.moving_platforms:
			if not ferry.is_ferry or absf(ferry.global_position.y-water.surface_y())>18.0:
				continue
			var extent:=ferry.definition.width*.5+_half_width+12.0
			if absf(global_position.x-ferry.global_position.x)<extent and global_position.y<water.surface_y()+5.0:
				var side:=signf(global_position.x-ferry.global_position.x)
				if is_zero_approx(side):side=_direction
				candidate=clampf(ferry.position.x+side*(extent+10.0),bounds.x,bounds.y)
				if absf(candidate-ferry.position.x)<extent:
					candidate=clampf(ferry.position.x-side*(extent+10.0),bounds.x,bounds.y)
				goal_y=position.y
				break
		# Si la cubierta corta el descenso, desplazarse por el costado
		# a su altura; después ya puede bajar. No golpear en RECOVER
		# desde debajo de la balsa.
		if goal_y==position.y:
			var before:=global_position
			var motion:=Vector2(clampf(candidate-position.x,-205.0*delta,205.0*delta),0.0)
			if _can_approach_sanctuary(global_position+motion):move_and_collide(motion)
			velocity=(global_position-before)/maxf(delta,.001)
		else:
			_reactive_air_steer(Vector2(candidate,goal_y),205.0,delta)
		remaining=maxf(remaining,.3)
		return
	if (deep_ambush or swimming_ray) and _reactive_recovery_age<.55 and reactive_memory>0.0:
		# La cola/aletas recuperan el gesto tras la carga: siguen al
		# último objetivo a velocidad superior a patrulla, pero dejando
		# una oportunidad real para el impulso del niño tras la esquiva.
		behaviour=Behaviour.CHASE
		_reactive_face(reactive_last_seen)
		_reactive_air_steer(_reactive_air_goal(reactive_last_feet),_reactive_speed()*.68,delta,850.0)
		return
	super._reactive_recovery_motion(delta)


func _pulse(attack:String,u:float) -> void:
	# La nube/púas tienen el mismo radio real que el pulso del motor.
	# La traza lateral se recorta en roca y no debe reducir por error
	# la defensa al otro lado del cuerpo.
	_pulse_radius=float(design.reach)*smoothstep(0.0,.70,u)
	super._pulse(attack,u)


func _update_attack_drawing() -> void:
	super._update_attack_drawing()
	var bubble := active and kind=="brincamar" and action==Action.TELL and _reactive_visible(_source(),16.0)
	if bubble or _bubble_live:
		queue_redraw()
	_bubble_live=bubble


func _draw() -> void:
	if active and action==Action.STRIKE and kind=="tintapop" and _pulse_radius>1.0:
		# Nube emitida de verdad, no un círculo de puntería. Usar los
		# motivos de tinta originales del atlas remaster, con un contorno
		# orgánico que no sobrepasa el radio físico desplegado.
		var center:=to_local(_source())
		var radius:=_pulse_radius
		var tint:=Color("2a1b47b8")
		var points:=PackedVector2Array()
		for i in 40:
			var theta:=TAU*float(i)/40.0
			var reach:=radius*(.93+.065*sin(theta*7.0+clock*2.0))
			points.append(center+Vector2.from_angle(theta)*reach)
		draw_colored_polygon(points,tint)
		var count:=6
		for i in count:
			var theta:=TAU*float(i)/count
			_draw_ammo(12,center+Vector2.from_angle(theta)*radius*.55,radius*.66,theta)
		_draw_ammo(12,center,radius*.8)
		return
	super._draw()
	if _bubble_live:
		# Solo agua que sale de las aletas: origen móvil, nunca destino.
		var origin:=to_local(_source())
		for i in 4:
			var phase:=float(i)*.21
			if not _visual.reduced_motion:phase=fposmod(phase+clock*1.6,1.0)
			var at:=origin+Vector2(-_direction*(_half_width*.45+i*4.2),-phase*24.0)
			var r:=2.8+phase*2.5
			draw_arc(at,r,0.0,TAU,12,Color("d4f5eaad"),1.4,true)
			draw_circle(at+Vector2(-r*.25,-r*.30),1.1,Color("effcffaa"))


func _animate(delta: float) -> void:
	super._animate(delta)
	if _relief_ground:
		if not entrance_ready:return
		var slope:=atan2(get_floor_normal().x,-get_floor_normal().y) if is_on_floor() else 0.0
		var gesture:=-.10*_turn*smoothstep(0.0,duration,duration-remaining) if action==Action.TELL else 0.0
		_bank_pitch=lerpf(_bank_pitch,clampf(slope,-.42,.42)+gesture,1.0-exp(-delta*9.0))
		if kind=="erifaro":
			# Rodar el raster alrededor del centro anatómico, no alrededor
			# del pie ni por un reloj independiente del desplazamiento.
			var turn:=(global_position.x-_roll_origin)/maxf(18.0,_height*.48) if action==Action.STRIKE and not is_zero_approx(_roll_face) else 0.0
			_roll_visual_angle=lerpf(_roll_visual_angle,turn,1.0-exp(-delta*15.0))
			var spin:=clampf(_roll_visual_angle,-.22,.22) if player.reduced_actor_motion else _roll_visual_angle
			var pivot:=Vector2(0.0,-_height*.52)
			_visual.position=_visual_home+pivot-pivot.rotated(spin)
			_visual.rotation=_bank_pitch+spin
		else:
			_visual.rotation=_bank_pitch
		return
	if not swimming_ray and not deep_ambush and not _v9_breach_limits.is_finite():
		return
	var motion := velocity
	if action == Action.TELL and reactive_seen:
		motion = reactive_last_seen - _source()
	elif action == Action.STRIKE and not _v9_breach_limits.is_finite():
		motion=_lane_end-_lane_start
	var face := _turn if action in [Action.TELL, Action.STRIKE] else _direction
	var max_pitch := 0.94 if deep_ambush or _v9_breach_limits.is_finite() else 0.53
	var pitch := clampf(atan2(motion.y, maxf(22.0, absf(motion.x))), -max_pitch, max_pitch) * face
	if motion.length_squared() < 36.0: pitch=0.0
	_bank_pitch = lerpf(_bank_pitch, pitch, 1.0 - exp(-delta * 9.0))
	_visual.rotation = _bank_pitch


# Contrato de impacto: cápsula barrida contra el cuerpo físico de esta
# criatura y contra su defensa desplegada real. No se muta estado en probe.
func _swim_attack_eligible(hero: DiegoPlayer) -> bool:
	return active and entrance_ready and not is_queued_for_deletion() and is_instance_valid(hero) and not hero.dead \
		and is_instance_valid(water) and hero.swim_water==water and _source().y>=water.play_surface_y(_source().x)+2.0 \
		and _reactive_visible(_source()) and _reactive_visible(_player_center()) \
		and not _inside_sanctuary(hero.global_position)


func _body_rect() -> Rect2:
	var shape:=get_child(0) as CollisionShape2D
	var box:=shape.shape as RectangleShape2D
	return shape.global_transform * Rect2(-box.size*.5,box.size)


func _point_in_body(point: Vector2, margin: float = 0.0) -> bool:
	return _body_rect().grow(margin).has_point(point)


func _physical_defence(point: Vector2) -> bool:
	if action != Action.STRIKE or _trace.size()<2:
		return false
	var attack:=str(design.attack)
	if attack == "claw":
		var a:=to_global(_trace[0])
		var b:=to_global(_trace[-1])
		return Geometry2D.get_closest_point_to_segment(point,a,b).distance_to(point)<=12.0
	if attack in ["ink","spikes"] and _trace.size()>=3:
		var center:=to_global(_trace[1])
		var radius:=_pulse_radius
		return center.distance_to(point) <= radius+.001 and _clear(_source(),point)
	return false


func _defence_point(at:Vector2, radius:float) -> Vector2:
	if action!=Action.STRIKE or _trace.size()<2:
		return Vector2.INF
	var attack:=str(design.attack)
	if attack=="claw":
		var closest:=Geometry2D.get_closest_point_to_segment(at,to_global(_trace[0]),to_global(_trace[-1]))
		if closest.distance_to(at)<=radius+12.0 and _clear(_source(),closest):
			return closest
	elif attack in ["ink","spikes"] and _trace.size()>=3:
		var center:=to_global(_trace[1])
		var r:=_pulse_radius
		var contact:=center+ (at-center).limit_length(r)
		if at.distance_to(contact)<=radius and _clear(_source(),contact):
			return contact
	return Vector2.INF


func swim_attack_contact(hero:DiegoPlayer, from:Vector2, to:Vector2, radius:float) -> Dictionary:
	if not _swim_attack_eligible(hero) or radius <= 0.0:
		return {}
	var rect:=_body_rect()
	# Muestras de 1 px: muy inferiores al radio del brazo que barre.
	# La distancia compara centros de barrido, no centros de enemigos.
	var travel:=from.distance_to(to)
	var samples:=maxi(1,ceili(travel))
	for i in range(samples+1):
		var at:=from.lerp(to,float(i)/float(samples))
		var defence:=_defence_point(at,radius)
		if defence.is_finite() and defence.y >= water.play_surface_y(defence.x):
			return {"point":defence,"distance":from.distance_to(at)}
		var contact:=Vector2(clampf(at.x,rect.position.x,rect.end.x),clampf(at.y,rect.position.y,rect.end.y))
		if at.distance_to(contact)<=radius and contact.y >= water.play_surface_y(contact.x):
			return {"point":contact,"distance":from.distance_to(at)}
	return {}


func receive_swim_attack(hero:DiegoPlayer, aim:Vector2, contact:Vector2) -> StringName:
	if not _swim_attack_eligible(hero) or aim.length_squared()<.2 or contact.y<water.play_surface_y(contact.x):
		return &""
	if _physical_defence(contact):
		return &"blocked"
	if not _point_in_body(contact,1.0):
		return &""
	var center:=_body_rect().get_center()
	var front := (contact.x-center.x)*_direction > _half_width*.16
	var above:=contact.y<center.y-_height*.12
	match kind:
		"brincamar","rayaleta":
			if action in [Action.TELL,Action.STRIKE]:
				return &"blocked"
		"pinzamarea":
			if action in [Action.TELL,Action.STRIKE] and front and not above:
				return &"blocked"
		"tintapop":
			if action==Action.STRIKE:
				return &"blocked"
		"erifaro":
			if action in [Action.TELL,Action.STRIKE]:
				return &"blocked"
	defeat(false)
	return &"defeated" if not active else &"hit"
