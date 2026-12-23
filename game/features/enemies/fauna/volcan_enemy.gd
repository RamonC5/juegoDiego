extends "res://game/features/enemies/fauna/reactive_biome_enemy.gd"
## V5 Volcán. No altera los mecanismos, el censo, la masa ni los presupuestos.
const WAVE_PATH := preload("res://game/features/enemies/fauna/ruins_attack_path.gd")
var _tongue_fraction := 0.0


func _reactive_speed() -> float:
	match kind:
		"carbonujo": return 250.0 if _big_tactic == &"rodar" else 285.0
		"forjillo": return 300.0
		"magmalandra": return 350.0
		"cenizal": return 380.0
		"obsidionte": return 235.0 if _big_tactic == &"contrapeso" else 270.0
	return super._reactive_speed()


func _bridge() -> Node2D:
	if _big_tactic != &"contrapeso":
		return null
	var stage := get_parent()
	if not is_instance_valid(stage) or int(stage.get_meta(&"volcan_bridge_enemy_index", -1)) != spawn_index:
		return null
	for bridge in stage.get_meta(&"obsidian_tilting_bridges", []):
		var route = bridge.get_meta(&"volcan_route", null)
		if is_instance_valid(route) and route.enemy_index == spawn_index and route.bridges[0] == bridge:
			return bridge
	return null


func _reactive_body_span() -> Vector2:
	var span := super._reactive_body_span()
	var bridge := _bridge()
	if is_instance_valid(bridge) and is_instance_valid(bridge.deck_body):
		var inset := minf(113.0, float(bridge.span) * 0.5 - _half_width - 12.0)
		var a: Vector2 = bridge.surface_point(-inset)
		var b: Vector2 = bridge.surface_point(inset)
		# La cota real se mueve con el tablero, no con la patrulla original.
		span.x = maxf(span.x, position.x + minf(a.x,b.x) - global_position.x)
		span.y = minf(span.y, position.x + maxf(a.x,b.x) - global_position.x)
	return Vector2(span.x, maxf(span.x, span.y))


func _in_lava(at: Vector2) -> bool:
	var stage := get_parent() as CampaignStage
	if stage == null or not is_instance_valid(stage.volcano_lava):
		return false
	var lava := stage.volcano_lava
	var local_at := stage.to_local(at)
	for pool in lava.pools:
		if local_at.x > float(pool.left) and local_at.x < float(pool.right) 				and local_at.y >= float(lava.surface(pool)) - 4.0:
			return true
	return false


func _reactive_target_allowed(at: Vector2) -> bool:
	if not super._reactive_target_allowed(at) or _in_lava(at):
		return false
	var bridge := _bridge()
	if is_instance_valid(bridge) and is_instance_valid(bridge.deck_body):
		# La repisa fría de rescate no pertenece al dominio del guardián.
		if bridge.deck_body.to_local(at).y > 52.0:
			return false
	return true


func _reactive_ground_step(face: float, advance: float) -> bool:
	if absf(face) <= 0.0001:
		return true
	var next := global_position + Vector2(face * (advance + _half_width + 8.0), 0.0)
	if _in_lava(next):
		return false
	var bridge := _bridge()
	if not is_instance_valid(bridge):
		return super._reactive_ground_step(face, advance)
	if not is_instance_valid(bridge.deck_body) or bridge.deck_body.collision_layer == 0 			or not bridge._supported(self):
		return false
	reactive_domain = _reactive_body_span()
	var x := position.x + face * advance
	if x < reactive_domain.x or x > reactive_domain.y:
		if absf(x - clampf(x,reactive_domain.x,reactive_domain.y)) >= 				absf(position.x-clampf(position.x,reactive_domain.x,reactive_domain.y)):
			return false
	return _can_approach_sanctuary(next)


func _reactive_can_prepare() -> bool:
	var bridge := _bridge()
	if is_instance_valid(bridge) and (bridge.deck_body.collision_layer == 0 or not bridge._supported(self)):
		return false
	return super._reactive_can_prepare()


func _reactive_air_goal(target: Vector2) -> Vector2:
	var goal := super._reactive_air_goal(target)
	if kind == "cenizal":
		# Las chispas se lanzan desde una cota que un salto normal puede
		# alcanzar. No perseguir el salto hacia arriba ni elidir la lava.
		goal.y = position.y + target.y - global_position.y - 68.0
	# Cenizal vuela sobre el cauce y no se hunde en él por seguir a Diego.
	var stage := get_parent() as CampaignStage
	if stage != null and is_instance_valid(stage.volcano_lava):
		var local_at := stage.to_local(global_position + goal - position)
		for pool in stage.volcano_lava.pools:
			if local_at.x > float(pool.left) and local_at.x < float(pool.right):
				goal.y = minf(goal.y, position.y + stage.to_global(Vector2(0,float(stage.volcano_lava.surface(pool))-62.0)).y-global_position.y)
				break
	return _reactive_cap_air_goal(goal)


func _reactive_cap_air_motion(motion: Vector2) -> Vector2:
	motion = super._reactive_cap_air_motion(motion)
	if kind != "cenizal" or reactive_memory <= 0.0:
		return motion
	var stage := get_parent() as CampaignStage
	if stage == null or not is_instance_valid(stage.volcano_lava):
		return motion
	var local_now := stage.to_local(global_position)
	for pool in stage.volcano_lava.pools:
		var left := float(pool.left) - _half_width
		var right := float(pool.right) + _half_width
		var safe_y := float(stage.volcano_lava.surface(pool)) - 62.0
		var next := local_now + motion
		if next.x < left or next.x > right:
			continue
		# Revisar el siguiente desplazamiento físico (no sólo el destino
		# final de la caza). Si no puede elevarse, espera antes de la lava.
		if local_now.y > safe_y:
			if local_now.x <= left:
				motion.x = minf(motion.x, left - local_now.x)
			elif local_now.x >= right:
				motion.x = maxf(motion.x, right - local_now.x)
			else:
				motion.y = minf(motion.y, 0.0)
		else:
			motion.y = minf(motion.y, safe_y - local_now.y)
	return motion


func _horizontal_origin() -> Vector2:
	if kind == "magmalandra":
		var mouth := _visual.mouth_socket_world()
		if mouth.is_finite():
			return mouth
	return super._horizontal_origin()


func _mouth_tongue(fraction: float) -> PackedVector2Array:
	var start := _horizontal_origin()
	var points := PackedVector2Array([to_local(start)])
	var previous := start
	var length := float(design.reach) * fraction
	for i in range(1,9):
		var t := float(i) / 8.0
		var goal := start + Vector2(_turn * length * t, sin(PI*t)*5.0*fraction)
		var end := _clip(previous, goal)
		points.append(to_local(end))
		if not end.is_equal_approx(goal):
			break
		previous = end
	return points


func _run_strike(delta: float) -> void:
	if kind != "magmalandra":
		super._run_strike(delta)
		return
	_hold(delta)
	var u := clampf(1.0 - remaining / duration, 0.0, 1.0)
	_tongue_fraction = smoothstep(0.0,0.28,u) * (1.0 - smoothstep(0.67,1.0,u))


func _animate(delta: float) -> void:
	super._animate(delta)
	if kind == "magmalandra" and action == Action.STRIKE:
		# El mismo socket final de animación para impacto y dibujo.
		_trace = _mouth_tongue(_tongue_fraction)
		var u := 1.0 - remaining / maxf(duration,0.001)
		if not _struck and u > 0.10 and u <= 0.67:
			var total := 0.0
			for i in range(1,_trace.size()):
				total += _trace[i-1].distance_to(_trace[i])
			var consumed := 0.0
			for i in range(1,_trace.size()):
				if _tongue_hit(to_global(_trace[i-1]),to_global(_trace[i]),consumed,total):
					_struck = true
					break
				consumed += _trace[i-1].distance_to(_trace[i])


func _tongue_hit(from: Vector2, to: Vector2, consumed: float, total: float) -> bool:
	# La lengua de Magmalandra nace casi a ras de suelo. Consultar solo
	# el centro alto de Diego haría que atravesara sus piernas sin tocarlo.
	if not is_instance_valid(player) or player.dead or player.celebrating \
			or not _reactive_target_allowed(player.global_position) \
			or not _reactive_visible(from,8.0) or not _reactive_visible(_player_center()):
		return false
	var capsule := player.body_collision.shape as CapsuleShape2D
	if capsule == null:
		return _hit_point(from,to,20.0,from)
	var spine := maxf(0.0,capsule.height*0.5-capsule.radius)
	var top := player.body_collision.global_transform * Vector2(0,-spine)
	var bottom := player.body_collision.global_transform * Vector2(0,spine)
	var pair := Geometry2D.get_closest_points_between_segments(from,to,top,bottom)
	var unit := clampf((consumed+from.distance_to(pair[0]))/maxf(total,0.01),0.0,1.0)
	var radius := FOREST_TONGUE_ART.radius_at(unit,12.0)
	return pair[0].distance_to(pair[1]) <= radius+capsule.radius \
		and _clear(pair[0],pair[1]) and player.take_damage(from)


func _throw(attack: String) -> void:
	if attack not in ["puff","shards"]:
		super._throw(attack)
		return
	var origin := _visual.throw_socket_world()
	if not origin.is_finite():
		origin = _source() + Vector2(_turn * 15.0,-4.0)
	var aim := aimed_at - origin
	if attack == "puff":
		var travel := clampf(absf(aim.x)/172.0,0.65,0.92)
		var vx := clampf(aim.x/travel,-172.0,172.0)
		var vy := clampf(aim.y/travel-230.0*travel,-210.0,-100.0)
		_add_projectile(origin,Vector2(vx,vy),460.0,1.07,15.0)
	else:
		var slope := clampf(aim.y/(absf(aim.x)+35.0),-0.58,0.58)
		for offset in [-0.39,0.0,0.39]:
			_add_projectile(origin,Vector2(_turn,slope+float(offset)).normalized()*225.0,0.0,0.8,8.0)


func _pulse(attack: String, u: float) -> void:
	if attack != "stomp":
		super._pulse(attack,u)
		return
	# La onda terrestre termina en el primer apoyo ausente.
	var origin := global_position - Vector2(0,28)
	var radius := float(design.reach)*smoothstep(0.0,0.70,u)
	var ends := PackedVector2Array()
	for side in [-1.0,1.0]:
		var edge := WAVE_PATH.lane(self,global_position,side,radius,0.0)-Vector2(0,28)
		ends.append(_clip(origin,edge))
	_trace = PackedVector2Array([to_local(ends[0]),to_local(origin),to_local(ends[1])])
	if not _struck and u > 0.17:
		_struck = _hit_point(ends[0],ends[1],19.0,origin)


func _draw() -> void:
	if kind == "magmalandra" and action == Action.STRIKE and _trace.size() >= 2:
		var tongue := _trace
		_trace = PackedVector2Array()
		super._draw()
		_trace = tongue
		FOREST_TONGUE_ART.draw_strike(self,_trace,12.0,design.color)
	else:
		super._draw()


func reset_awareness() -> void:
	super.reset_awareness()
	_tongue_fraction = 0.0
