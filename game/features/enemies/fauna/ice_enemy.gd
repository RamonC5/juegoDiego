extends "res://game/features/enemies/fauna/reactive_biome_enemy.gd"
## Fauna propia de 4-1/2/3: perseguir sobre apoyo real sin tocar la pista,
## inercia o control de Diego. Las cinco anatomías conservan sus perfiles.
var _ice_course: IcePeaksRuns
var _ice_hop_cooldown := 0.0
var _ice_drop_end := Vector2.ZERO
var _ice_drop_blocked := false


func _ready() -> void:
	_ice_course=get_parent().get_node_or_null("IcePeaksRuns") as IcePeaksRuns
	super._ready()


func _reactive_speed() -> float:
	match kind:
		"patifilo": return 344.0
		"copalud": return 314.0
		"balumba": return 264.0 if _big_tactic == &"ventisca" else 290.0
		"estalino": return 370.0
		"venton": return 266.0
	return super._reactive_speed()


func reset_awareness() -> void:
	super.reset_awareness()
	_ice_hop_cooldown = 0.0
	_ice_drop_end = Vector2.ZERO
	_ice_drop_blocked = false


func _reactive_target_allowed(at: Vector2) -> bool:
	if not super._reactive_target_allowed(at):
		return false
	var course := _ice_course
	if not is_instance_valid(course):
		return true
	var local := course.stage.to_local(at)
	for snow in course.snow_bays:
		# La cota es la del pie o centro en su banco real, no toda
		# una columna invisible por encima de otra repisa navegable.
		if local.x >= snow.position.x-8.0 and local.x <= snow.end.x+8.0 				and local.y >= snow.position.y-80.0 and local.y <= snow.end.y+9.0:
			return false
	return true


func _reactive_body_span() -> Vector2:
	var span := super._reactive_body_span()
	var course := _ice_course
	if not is_instance_valid(course):
		return span
	# Los bancos son reservas reales de frenado, especialmente el lecho
	# de 4-1 y el nicho de carámbano 4-2 (sin farol). No ampliar la
	# persecución a través de una reserva que antes estaba fuera de A/B.
	for snow in course.snow_bays:
		if absf(_home.y-snow.position.y) > 160.0:
			continue
		if _home.x < snow.position.x:
			span.y = minf(span.y,maxf(_home.x,snow.position.x-_half_width-8.0))
		elif _home.x > snow.end.x:
			span.x = maxf(span.x,minf(_home.x,snow.end.x+_half_width+8.0))
	return span


func _reactive_move(delta: float) -> void:
	if is_flyer():
		# Estalino persigue por los lados con aceleración; el techo de
		# combate común impide ascender detrás del salto de Diego. El
		# picado aún baja y permite recuperar hasta su cota adquirida.
		super._reactive_move(delta)
		return
	var course := _ice_course
	var slippery := is_instance_valid(course) and course._region_at(course.stage.to_local(global_position))
	var acceleration := 1060.0 if slippery else 1450.0
	behaviour = Behaviour.CHASE
	_reactive_face(reactive_last_seen,action==Action.TELL)
	var speed := _reactive_speed()*(1.0 if reactive_seen else .68)
	var goal_x := _reactive_ground_goal(reactive_last_seen)
	match kind:
		"patifilo":
			# Resistencia lateral menor en hielo, pero los cantos reales
			# limitan el siguiente paso: no arrastrar al animal al vacío.
			acceleration = 980.0 if slippery else 1400.0
		"copalud":
			_ice_hop_cooldown = maxf(0.0, _ice_hop_cooldown-delta)
			var direction := signf(goal_x-global_position.x)
			# Brincos cortos y no saltos programados sobre la cornisa:
			# solo con apoyo y continuidad física delante.
			if is_on_floor() and absf(goal_x-global_position.x)>56.0 and _ice_hop_cooldown<=0.0 \
					and _reactive_ground_step(direction,34.0):
				velocity.y = -184.0
				_ice_hop_cooldown = 0.68
			acceleration = 1430.0
		"balumba":
			# Impulso de coraza: el mínimo al cazar sigue muy por encima
			# de su avance tranquilo. La talla grande frena algo antes.
			speed *= 0.85 + 0.15 * absf(sin(clock*4.4))
			acceleration = 880.0 if _big_tactic == &"ventisca" else 1100.0
		"venton":
			acceleration = 1180.0
	_reactive_ground_steer(goal_x,speed,delta,acceleration)


func _reactive_ground_step(face: float,advance: float) -> bool:
	if kind!="copalud" or is_on_floor() or action==Action.STRIKE or absf(face)<.001:
		return super._reactive_ground_step(face,advance)
	# Las patas en el brinco corto conservan velocidad horizontal,
	# siempre que el mismo suelo continúe unos píxeles por delante.
	reactive_domain=_reactive_body_span()
	var next_x:=position.x+face*advance
	if next_x<reactive_domain.x or next_x>reactive_domain.y:
		return false
	var next:=global_position+Vector2(face*advance,0)
	if not _can_approach_sanctuary(next):
		return false
	var probe:=next+Vector2(face*(_half_width+8.0),-12.0)
	var query:=PhysicsRayQueryParameters2D.create(probe,probe+Vector2(0,65.0),TERRAIN_MASK)
	query.exclude=[get_rid()]
	var floor_hit:=get_world_2d().direct_space_state.intersect_ray(query)
	return not floor_hit.is_empty() and Vector2(floor_hit.normal).y<-.55


func _reactive_can_prepare() -> bool:
	if kind=="copalud" and _ice_hop_cooldown>0.0:
		return _reactive_visible(_source()) and _reactive_visible(_player_center())
	return super._reactive_can_prepare()


func _reactive_air_goal(target: Vector2) -> Vector2:
	if kind != "estalino":
		return super._reactive_air_goal(target)
	# El descenso necesita margen lateral y altura si existe; el motor
	# común limita esta propuesta al techo fijado al adquirir visión.
	# Si Diego salta y queda por encima, no se emite el tiro imposible.
	var dx := target.x-global_position.x
	var side := signf(dx) if absf(dx)>18.0 else _direction
	return position+target-global_position-Vector2(side*48.0,156.0-_height*.53)


func _reactive_commit_plan() -> bool:
	if not super._reactive_commit_plan():
		return false
	match kind:
		"patifilo":
			var origin := _ice_throw_origin()
			# Ráfaga recta, no aire que atraviese superficies ni una
			# flecha dibujada hacia la posición prevista del jugador.
			return absf(aimed_at.y-origin.y)<=45.0 and _clear(origin,aimed_at)
		"copalud", "balumba":
			return _clear(_ice_throw_origin(),aimed_at)
		"estalino":
			var origin := _source()
			var gap := aimed_at-origin
			# El plano de su picado se decide al despegar, no cuando
			# empieza el gesto. Una cota mínima permite escapar.
			if gap.y<70.0 or gap.y>190.0 or absf(gap.x)>float(design.reach)+16.0:
				return false
			_ice_drop_end = aimed_at + Vector2(0,_height*.53)
			_ice_drop_end.x = global_position.x+clampf(_ice_drop_end.x-global_position.x,-92.0,92.0)
			_ice_drop_blocked = false
			return _clear(origin,_ice_drop_end-Vector2(0,_height*.53)) \
				and _reactive_target_allowed(_ice_drop_end)
		"venton":
			return is_on_floor() and absf(aimed_at.y-(global_position.y-28.0))<=55.0
	return true


func _ice_throw_origin() -> Vector2:
	# Los tres efectos nacen delante de la anatomía renderizada, no de
	# un objetivo antiguo o del centro de la pantalla.
	match kind:
		"patifilo": return global_position+Vector2(_turn*_half_width*.82,-_height*.61)
		"copalud": return global_position+Vector2(_turn*_half_width*.73,-_height*.39)
		"balumba": return global_position+Vector2(_turn*_half_width*.83,-_height*.52)
	return _source()+Vector2(_turn*15.0,-4.0)


func _throw(attack: String) -> void:
	var origin := _ice_throw_origin()
	var aim := aimed_at-origin
	match attack:
		"gust":
			_add_projectile(origin,Vector2(_turn*200.0,0),0.0,1.02,16.0)
		"volley":
			var vector := Vector2(_turn,clampf(aim.y/(absf(aim.x)+35.0),-.5,.5)).normalized()
			for angle in [-.15,.15]:
				_add_projectile(origin,vector.rotated(angle)*243.0,100.0,.92,9.0)
		"shards":
			# Abanico no teledirigido: sólo ajusta el ángulo central al
			# punto observado durante TELL. El gigante aventa a ras de
			# pista, con más alcance (perfil de talla) y margen de salto.
			var slope := clampf(aim.y/(absf(aim.x)+35.0),-.35,.35)
			if _big_tactic == &"ventisca":
				slope = clampf(slope,-.10,.10)
			for offset in [-.39,0.0,.39]:
				var lifetime := .92 if _big_tactic == &"ventisca" else .80
				_add_projectile(origin,Vector2(_turn*225.0,(slope+offset)*225.0),0.0,lifetime,8.0)
		_: super._throw(attack)


func _body_strike(attack: String,u: float,delta: float) -> void:
	if kind!="estalino" or attack!="drop":
		super._body_strike(attack,u,delta)
		return
	if _ice_drop_blocked:
		velocity=Vector2.ZERO
		return
	var before := _source()
	var next := takeoff.lerp(_ice_drop_end,u)
	var movement := next-global_position
	# Barrido de cuerpo real: si una plataforma corta su descenso,
	# detener allí; no insistir en atravesarla en el siguiente paso.
	if not _reactive_target_allowed(next) or not _can_approach_sanctuary(next):
		_ice_drop_blocked=true
		velocity=Vector2.ZERO
		return
	velocity=movement/maxf(.001,delta)
	if move_and_collide(movement)!=null:
		_ice_drop_blocked=true
	if not _struck:
		_struck=_hit_point(before,_source(),maxf(25.0,_half_width+13.0),_source())


func _pulse(attack: String,u: float) -> void:
	if kind!="venton" or attack!="slam":
		super._pulse(attack,u)
		return
	if not is_on_floor():
		_trace.clear()
		return
	# El puñetazo viaja por el canto que soporta los pies, también
	# en un descenso. El dibujo nace de los mismos segmentos del golpe.
	var normal:=get_floor_normal()
	var tangent:=Vector2(-normal.y,normal.x)
	var origin:=global_position+normal*28.0
	var radius:=float(design.reach)*smoothstep(0.0,0.70,u)
	var from:=_clip(origin,origin-tangent*radius)
	var to:=_clip(origin,origin+tangent*radius)
	_trace=PackedVector2Array([to_local(from),to_local(origin),to_local(to)])
	if not _struck and u>.17:
		_struck=_hit_point(from,to,25.0,origin)
