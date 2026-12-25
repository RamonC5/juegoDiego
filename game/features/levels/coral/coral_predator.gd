extends Node2D
## Encuentros originales de Costa; nodo local al corredor de agua.
## V5: persecución física, compromiso al emitir y combate anatómico.
const PALETTES := preload("res://game/features/enemies/fauna/enemy_palette.gd")
const SKIN_SHADER := preload("res://game/features/levels/coral/coral_predator_palette.gdshader")
const ART := preload("res://game/features/levels/coral/coral_predator_art.gd")
const ROCK := preload("res://game/assets/textures/environments/costa_de_coral/penasco_v002.webp")
const RANGE := {"sword": 440.0, "eel": 295.0, "jelly": 265.0, "shark": 480.0}
const TELL := {"sword": 0.88, "eel": 0.76, "jelly": 0.92, "shark": 0.64}
const STRIKE := {"sword": 0.78, "eel": 0.48, "jelly": 0.55, "shark": 3.8}
const PACE := {"sword": 285.0, "eel": 0.0, "jelly": 85.0, "shark": 275.0}
const PATROL := {"sword": 85.0, "eel": 0.0, "jelly": 30.0, "shark": 105.0}
const DISCHARGE := 125.0
const CENTER := Vector2(0,49)
const MEMORY := 0.95
const SCAN := 0.10
var kind: String
var home: Vector2
var limits: Vector2
var reef: Vector2
var water: CoralWater
var state := "idle"
var elapsed := 0.0
var duration := 1.0
var clock := 0.0
var target: Vector2
var direction := Vector2.LEFT
var broken := false
var defeated := false
var seen := false
var memory := 0.0
var last_seen := Vector2.ZERO
var _last_seen_velocity := Vector2.ZERO
var swim_velocity := Vector2.ZERO
var strike_count := 0
var _reaction := 0.0
var _scan_left := 0.0
var _repel_time := 0.0
var _crash_time := 0.0
var _crash_span := 1.0
var _flash_time := 0.0
var _strike_origin := Vector2.ZERO
var _strike_distance := 0.0
var _strike_direction := Vector2.LEFT
var _previous_center := Vector2.INF
var _returning := false
var _body_shape := CapsuleShape2D.new()
var _skin_layer: Node2D


func setup(spec: Dictionary) -> void:
	kind = spec.kind
	home = spec.home
	limits = spec.limits
	water = spec.water
	reef = spec.get("reef", Vector2.INF)
	global_position = home
	z_index = 1
	var body := _body_dimensions()
	_body_shape.radius = body.z
	_body_shape.height = (body.y - body.x) + 2.0 * body.z
	target = home
	_skin_layer = Node2D.new()
	_skin_layer.name = "PredatorRaster"
	var skin_material := ShaderMaterial.new()
	skin_material.shader = SKIN_SHADER
	PALETTES.apply(skin_material, "coral_" + kind)
	_skin_layer.material = skin_material
	_skin_layer.draw.connect(_draw_skin)
	add_child(_skin_layer)


func reset_route(at: Vector2) -> void:
	if home.x >= at.x:
		defeated = false
		broken = false
	_crash_time = 0.0
	_reset()


func _reset() -> void:
	# La reposición explícita por farol sí restaura la plaza. Perder de
	# vista a Diego durante una partida nunca llama a esta función.
	global_position = home
	swim_velocity = Vector2.ZERO
	direction = Vector2.LEFT
	target = home
	seen = false
	memory = 0.0
	_last_seen_velocity = Vector2.ZERO
	_scan_left = 0.0
	_reaction = 0.0
	_repel_time = 0.0
	_flash_time = 0.0
	_returning = false
	_previous_center = Vector2.INF
	_enter("idle", 1.0)


func _enter(next: String, seconds: float) -> void:
	state = next
	duration = seconds
	elapsed = 0.0
	queue_redraw()


func _visible_at(point: Vector2) -> bool:
	if get_viewport().get_camera_2d() == null:
		return true
	return get_viewport_rect().grow(-14.0).has_point(get_canvas_transform() * point)


func _clip(start: Vector2, end: Vector2) -> Vector2:
	if start.is_equal_approx(end):
		return end
	var ray := PhysicsRayQueryParameters2D.create(start, end, 1)
	ray.hit_from_inside = true
	var obstacle := get_world_2d().direct_space_state.intersect_ray(ray)
	if obstacle.is_empty():
		return end
	return Vector2(obstacle.position).move_toward(start, 2.0)


func _clear(start: Vector2, end: Vector2) -> bool:
	return _clip(start,end).is_equal_approx(end)


func _in_window() -> bool:
	# Puertas del pecio: las dos emboscadas conservan reloj alterno.
	if kind in ["eel", "jelly"]:
		return fposmod(clock + (2.5 if kind == "jelly" else 0.0), 5.0) < 0.95
	return true


func _body_dimensions() -> Vector3:
	# Tramo de cápsula en eje del arte y radio, sin sumar la silueta
	# transparente de aletas. Medusa usa su eje vertical.
	match kind:
		"sword": return Vector3(-28.0,24.0,15.0)
		"eel": return Vector3(-28.0,30.0,16.0)
		"jelly": return Vector3(-19.0,18.0,23.0)
		"shark": return Vector3(-40.0,40.0,25.0)
	return Vector3(-18.0,18.0,16.0)


func _axis(face: Vector2) -> Vector2:
	return Vector2.DOWN if kind == "jelly" else face.normalized()


func _body_spine(at: Vector2, face: Vector2) -> PackedVector2Array:
	var body := _body_dimensions()
	var axis := _axis(face)
	return PackedVector2Array([at + axis*body.x, at + axis*body.y])


func _shape_query(at: Vector2, face: Vector2) -> PhysicsShapeQueryParameters2D:
	var spine := _body_spine(at,face)
	var axis := _axis(face)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _body_shape
	query.transform = Transform2D(axis.angle() - PI*0.5,(spine[0]+spine[1])*0.5)
	query.collision_mask = 1
	query.collide_with_areas = false
	query.margin = 1.0
	return query


func _pose_fits(at: Vector2, face: Vector2) -> bool:
	return get_world_2d().direct_space_state.intersect_shape(_shape_query(at,face),1).is_empty()


func _domain(at: Vector2, face: Vector2) -> Vector2:
	var body := _body_dimensions()
	var axis := _axis(face)
	var overhang := Vector2(maxf(absf(axis.x*body.x),absf(axis.x*body.y)),
		maxf(absf(axis.y*body.x),absf(axis.y*body.y))) + Vector2.ONE*(body.z+3.0)
	var left := maxf(limits.x,water.global_position.x+overhang.x)
	var right := minf(limits.y,water.global_position.x+water.width-overhang.x)
	var x := clampf(at.x,left,maxf(left,right))
	var top:=maxf(water.play_surface_y(x),maxf(water.play_surface_y(x-overhang.x),water.play_surface_y(x+overhang.x)))+overhang.y
	var bottom:=minf(water.floor_y_at(x),minf(water.floor_y_at(x-overhang.x),water.floor_y_at(x+overhang.x)))-overhang.y
	return Vector2(x,clampf(at.y,top,maxf(top,bottom)))


func _shelter_motion(at: Vector2) -> bool:
	var stage := get_parent() as CoralStage
	if stage == null:
		return true
	for nook in stage.shelters:
		var before := (global_position-nook).abs()
		var after := (at-nook).abs()
		if after.x < 78.0 and after.y < 65.0 and after.length_squared() < before.length_squared():
			return false
	return true


func _turn_to(goal: Vector2, delta: float, rate: float = 4.7) -> void:
	if kind == "jelly" or goal.length_squared() < 4.0:
		return
	var angle := rotate_toward(direction.angle(),goal.angle(),rate*delta)
	var next := Vector2.from_angle(angle)
	# Comprobar el cuerpo al cambiar el ángulo; no meter la cabeza en
	# un mamparo para poder girar a través de él.
	if _pose_fits(global_position,next) or not _pose_fits(global_position,direction):
		direction = next


func _move_physical(motion: Vector2, allow_reef: bool = false, committed: bool = false) -> float:
	var before := global_position
	if motion.length_squared() < 0.00001:
		return 1.0
	var bounded := _domain(before+motion,direction)-before
	# Un dominio puede estrecharse al girar. Solo volver desde fuera a
	# velocidad real, nunca corregir una coordenada instantáneamente.
	if committed:
		# La carga termina al alcanzar un borde; no se desliza por él
		# en un rumbo distinto al comprometido.
		var part := 1.0
		if absf(motion.x) > 0.0001:
			part = minf(part,clampf(bounded.x/motion.x,0.0,1.0))
		if absf(motion.y) > 0.0001:
			part = minf(part,clampf(bounded.y/motion.y,0.0,1.0))
		motion *= part
	else:
		motion = bounded.limit_length(motion.length())
	if not _shelter_motion(before+motion):
		return 0.0
	# El arrecife quebradizo forma parte del encuentro de ruta, no se
	# abre al aproximarse ni al recibir una brazada. Solo en carga.
	if kind == "shark" and reef.is_finite() and not broken and not allow_reef:
		var near := Geometry2D.get_closest_point_to_segment(reef,before,before+motion)
		if near.distance_to(reef) < 78.0 and (before+motion).distance_to(reef)<before.distance_to(reef):
			return 0.0
	var query := _shape_query(before,direction)
	query.motion = motion
	var fraction := get_world_2d().direct_space_state.cast_motion(query)
	var safe_fraction := float(fraction[0]) if fraction.size()>0 else 0.0
	# La línea del centro preserva también las paredes unilaterales
	# que el molde estático de la escena pueda tratar como plataformas.
	var end := _clip(before,before+motion*safe_fraction)
	global_position = end
	if motion.dot(end-before) <= 0.0:
		return 0.0
	return clampf(before.distance_to(end)/maxf(0.001,motion.length()),0.0,1.0)


func _steer(goal: Vector2, speed: float, delta: float, observed_velocity:Vector2=Vector2.ZERO) -> void:
	var offset := goal-global_position
	var heading := offset.normalized()
	# Compensar la marcha real que acaba de observar. Sin esperar a
	# que crezca un gran error de separación durante la preparación.
	var feedback := maxf(0.0,observed_velocity.dot(heading))*0.72 if offset.length()>5.0 else 0.0
	var desired := heading*minf(speed,offset.length()*4.6+feedback)
	var current := Vector2(water.current_at(global_position.y,global_position.x),
		water.vertical_current_at(global_position.x,global_position.y)) * (0.50 if kind != "eel" else 0.0)
	swim_velocity = swim_velocity.move_toward(desired + current,1050.0*delta)
	var before := global_position
	_move_physical(swim_velocity*delta)
	swim_velocity = (global_position-before)/maxf(delta,0.001)


func _observe(hero: DiegoPlayer, center: Vector2, safe: bool) -> bool:
	if not is_instance_valid(hero) or hero.swim_water != water or hero.dead or hero.celebrating \
			or center.y <= water.play_surface_y(center.x)+46.0 or (safe and kind=="shark"):
		return false
	var tracked := seen or memory>0.0
	if not tracked and (not _visible_at(global_position) or not _visible_at(center)):
		return false
	if global_position.distance_to(center)>float(RANGE[kind])+(180.0 if tracked else 0.0):
		return false
	return _clear(global_position,center)


func _scan(delta: float, hero: DiegoPlayer, center: Vector2, safe: bool) -> void:
	memory=maxf(0.0,memory-delta)
	_reaction=maxf(0.0,_reaction-delta)
	_scan_left-=delta
	if _scan_left > 0.00001:
		return
	_scan_left=maxf(0.0,_scan_left+SCAN)
	if _observe(hero,center,safe):
		if not seen and memory<=0.0:
			_reaction=0.16
		seen=true
		memory=MEMORY
		last_seen=center
		_last_seen_velocity=hero.velocity
		_returning=true
	else:
		seen=false


func _spacing() -> float:
	match kind:
		"sword": return 162.0
		"shark": return 183.0
		"jelly": return 100.0
	return 70.0


func _follow(delta: float, factor: float = 1.0) -> void:
	var to_target := last_seen-global_position
	_turn_to(to_target,delta,3.8 if kind=="shark" else 5.2)
	if kind=="eel":
		# Centinela: la cabeza rota en torno al mismo hueco, no nada
		# por el corredor ni sale del anclaje durante la preparación.
		_steer(home,85.0,delta)
		return
	var aim := last_seen-to_target.normalized()*_spacing()
	if kind=="jelly":
		if state=="warn":
			swim_velocity=swim_velocity.move_toward(Vector2.ZERO,650.0*delta)
			_move_physical(swim_velocity*delta)
			return
		# Oscila cerca de la boca del pecio, no ocupa la salida vecina.
		aim=home+(aim-home).limit_length(48.0)
	_steer(aim,float(PACE[kind])*factor*(1.0 if seen else 0.68),delta,
		_last_seen_velocity if seen and kind in ["sword","shark"] else Vector2.ZERO)


func _idle_move(delta: float) -> void:
	if _returning:
		_turn_to(home-global_position,delta)
		_steer(home,float(PATROL[kind])+35.0,delta)
		if global_position.distance_to(home)<7.0:
			_returning=false
		return
	if kind=="eel":
		return
	var patrol_goal := home + Vector2(sin(clock*0.8)*42.0,cos(clock*1.1)*12.0)
	_turn_to(patrol_goal-global_position,delta,2.4)
	_steer(patrol_goal,float(PATROL[kind]),delta)


func _turn_available(committing:bool=false)->bool:
	var stage:=get_parent()
	if stage.has_method("coral_combat_turn_available") and not bool(stage.call("coral_combat_turn_available",self,committing)):
		return false
	if not stage.has_meta(&"coral_v9_dive_spans"):
		return true
	# Dos ataques especiales no se solapan sobre el mismo niño en una
	# boca estrecha. Conservan visión, caza y velocidad; sólo esperan
	# turno al comprometer un golpe. Primar aviso que empezó antes.
	var coast:=stage as CoralStage
	if coast==null or not is_instance_valid(coast.player):
		return true
	var center:=coast.player.global_position-CENTER
	for other in coast.hunters:
		if other==self or not is_instance_valid(other) or other.water!=water or other.defeated or other.broken:
			continue
		if other.global_position.distance_to(center)>maxf(float(RANGE[other.kind]),320.0)+40.0:
			continue
		if other.state=="attack":
			return false
		if other.state=="warn" and (not committing or other.clock-other.elapsed<clock-elapsed-.005 \
				or (absf(other.clock-other.elapsed-(clock-elapsed))<=.005 and coast.hunters.find(other)<coast.hunters.find(self))):
			return false
	return true


func _prepare_ready(center: Vector2) -> bool:
	var distance := global_position.distance_to(center)
	if not _visible_at(global_position) or not _visible_at(center) or not _turn_available():
		return false
	match kind:
		"eel": return distance <= 148.0 and _in_window()
		"jelly": return distance <= 155.0 and _in_window()
		"sword": return distance <= 315.0
		"shark": return distance <= 365.0
	return false


func _warn(center: Vector2) -> void:
	last_seen=center
	target=center
	var coast := get_parent() as CoralStage
	var margin := 0.10 if coast != null and coast._authored_campaign and coast.DEFINITION.level_number in [1,2,3] else 0.0
	_enter("warn",float(TELL[kind])+margin)


func _commit(center: Vector2) -> bool:
	if not _turn_available(true):
		return false
	# La última observación decide lado/cota. Tras la salida no se
	# acepta otro objetivo ni se reorienta el cuerpo hacia Diego.
	var aim := global_position.direction_to(center)
	if kind=="jelly":
		aim=direction
	else:
		if aim.is_zero_approx() or direction.dot(aim)<0.80:
			return false
		aim=direction
	_strike_origin=global_position
	_strike_direction=aim
	_strike_distance=0.0
	swim_velocity=Vector2.ZERO
	var reach:=455.0 if kind=="sword" else (38.0 if kind=="eel" else 288.0*float(STRIKE[kind]))
	target=global_position+aim*reach
	strike_count+=1
	_enter("attack",STRIKE[kind])
	return true


func _recover(seconds: float) -> void:
	_enter("recover",seconds)
	swim_velocity=Vector2.ZERO


func advance(delta: float, hero: DiegoPlayer, safe: bool, time: float) -> void:
	clock=time
	if _crash_time>0.0 or _flash_time>0.0:
		_crash_time=maxf(0.0,_crash_time-delta)
		_flash_time=maxf(0.0,_flash_time-delta)
		queue_redraw()
	if defeated or broken:
		return
	var center:=hero.global_position-CENTER
	if center.distance_to(home)>1150.0 and center.distance_to(global_position)>1150.0:
		seen=false
		memory=0.0
		_previous_center=Vector2.INF
		if state!="idle":
			_enter("idle",1.0)
		if global_position.distance_to(home)>7.0:
			_returning=true
			_idle_move(delta)
		return
	queue_redraw()
	var wet:=hero.swim_water==water and center.y>water.play_surface_y(center.x)+46.0
	var available:=wet and not hero.dead and not hero.celebrating and (kind!="shark" or not safe)
	if not available:
		seen=false
		memory=0.0
		_previous_center=Vector2.INF
		if state in ["warn","attack"]:
			_recover(1.4)
	else:
		_scan(delta,hero,center,safe)
		if not safe and _stomped(hero,center):
			_defeat()
			hero.velocity.y=-265.0
			return
		_previous_center=center
	elapsed+=delta
	match state:
		"idle":
			if memory>0.0:
				_follow(delta)
			else:
				_idle_move(delta)
			if seen and _reaction<=0.0 and _prepare_ready(center):
				_warn(center)
		"warn":
			if not seen:
				_recover(1.0)
				return
			target=last_seen
			_follow(delta)
			if elapsed>=duration:
				# No trasladar la emboscada del pecio a la ventana
				# siguiente si el turno ha sido ocupado por otra especie.
				if kind in ["eel","jelly"] and fposmod(clock+(2.5 if kind=="jelly" else 0.0),5.0)>2.5-float(STRIKE[kind]):
					_recover(0.65)
					return
				if not _observe(hero,center,safe):
					_recover(1.0)
				elif _visible_at(global_position) and _visible_at(center) and global_position.distance_to(center)<=float(RANGE[kind]):
					if not _commit(center):
						# Un giro físico incompleto demora unos instantes, no
						# congela la natación ni gira la carga ya emitida.
						elapsed=duration-0.10
				else:
					elapsed=duration-0.12
		"attack":
			var before:=global_position
			_move_attack(center,delta)
			if state!="attack":
				return
			if not safe and available and _attack_touches(hero,before,center):
				if hero.take_damage(global_position):
					# La caza sostenida no debe transformar el impacto
					# de una carga larga en otro golpe durante la misma
					# maniobra de escape. El tiburón sigue nadando y es
					# vulnerable; solo se demora su próxima salida.
					_recover(3.55 if kind=="shark" else 2.1)
					return
			if elapsed>=duration:
				_recover(1.8)
		"recover":
			if _repel_time>0.0:
				_repel_time=maxf(0.0,_repel_time-delta)
				_move_physical(swim_velocity*delta)
				swim_velocity=swim_velocity.move_toward(Vector2.ZERO,900.0*delta)
			elif kind=="eel":
				_steer(home,125.0,delta)
			elif elapsed>0.60 and memory>0.0:
				_follow(delta,0.70)
			elif elapsed>0.60 and memory<=0.0:
				_idle_move(delta)
			if elapsed>=duration:
				_enter("idle",1.0)


func _stomped(hero: DiegoPlayer, center: Vector2) -> bool:
	# Conserva la maniobra histórica del pez espada, nunca el tiburón
	# estructural. El resto usa ahora el ataque de nado voluntario.
	var crown := global_position.y-35.0
	return kind=="sword" and state=="recover" and hero.velocity.y>105.0 \
		and absf(center.x-global_position.x)<38.0 and _previous_center.y<crown \
		and center.y>=crown and _clear(center,global_position)


func _move_attack(_center: Vector2, delta: float) -> void:
	if kind=="jelly":
		return
	direction=_strike_direction
	var speed:=455.0/float(STRIKE[kind])*lerpf(0.35,1.0,smoothstep(0.0,0.20,elapsed)) if kind=="sword" else (38.0/float(STRIKE[kind]) if kind=="eel" else 288.0)
	var motion:=direction*speed*delta
	if kind=="eel":
		# La forma visible sigue vinculada al mismo nicho.
		motion=(home+(global_position+motion-home).limit_length(38.0))-global_position
	var before:=global_position
	var fraction:=_move_physical(motion,kind=="shark",true)
	_strike_distance+=before.distance_to(global_position)
	if kind=="shark" and reef.is_finite() and not broken:
		var nearest:=Geometry2D.get_closest_point_to_segment(reef,before,global_position)
		if nearest.distance_to(reef)<73.0 and before.distance_to(global_position)>0.01:
			broken=true
			_crash_span=0.85
			_crash_time=_crash_span
			_recover(1.75)
			return
	if fraction<0.08 or _strike_distance >= (455.0 if kind=="sword" else 38.0 if kind=="eel" else 288.0*float(STRIKE[kind])):
		_recover(1.75)


func _attack_touches(_hero:DiegoPlayer,before:Vector2,center:Vector2)->bool:
	if not _visible_at(global_position) or not _visible_at(center):
		return false
	# El cuerpo de nado está pintado horizontal/diagonal mientras su
	# cápsula de mundo sigue vertical. Conservar el calibre de daño
	# original alrededor de su centro visible, sin sumar una altura
	# invisible de tierra al radio de estas amenazas.
	if kind=="jelly":
		return center.distance_to(global_position)<DISCHARGE and _clear(global_position,center)
	# Estocada y mordida nacen del morro pintado. La cola/lomo de
	# una morena recogida no es un área de daño que llene el hueco.
	var nose:=49.0 if kind=="sword" else (44.0 if kind=="eel" else 61.0)
	var root:=26.0 if kind!="shark" else 28.0
	var radius:=24.0 if kind=="sword" else (27.0 if kind=="eel" else 31.0)
	var near:=Geometry2D.get_closest_point_to_segment(center,before+direction*root,global_position+direction*nose)
	return center.distance_to(near)<radius and _clear(near,center)


func swim_attack_contact(hero:DiegoPlayer,from:Vector2,to:Vector2,radius:float)->Dictionary:
	# Probe de contacto barrido, puro. Un frente no se puede derrotar
	# a través de roca ni seleccionar por un círculo alrededor del héroe.
	if defeated or broken or not is_instance_valid(hero) or hero.swim_water!=water \
			or hero.dead or hero.celebrating or not _visible_at(global_position):
		return {}
	var spine:=_body_spine(global_position,direction)
	var body_radius:=_body_dimensions().z
	var pair:=Geometry2D.get_closest_points_between_segments(from,to,spine[0],spine[1])
	if pair[0].distance_to(pair[1])>radius+body_radius:
		return {}
	var high:=from.distance_to(pair[0])/maxf(0.001,from.distance_to(to))
	var low:=0.0
	# Distancia convexa a la espina: buscar el primer contacto, no
	# seleccionar el objetivo por su centro ni mutar la pose en el probe.
	for i in 12:
		var mid:=(low+high)*0.5
		var point:=from.lerp(to,mid)
		var nearest:=Geometry2D.get_closest_point_to_segment(point,spine[0],spine[1])
		if point.distance_to(nearest)<=radius+body_radius:
			high=mid
		else:
			low=mid
	var path_point:=from.lerp(to,high)
	var nearest:=Geometry2D.get_closest_point_to_segment(path_point,spine[0],spine[1])
	var contact:=nearest.move_toward(path_point,body_radius)
	if not _clear(path_point,contact):
		return {}
	return {"point":contact,"distance":from.distance_to(path_point)}


func _defeat()->void:
	defeated=true
	seen=false
	memory=0.0
	_crash_span=0.46
	_crash_time=_crash_span
	queue_redraw()


func receive_swim_attack(hero:DiegoPlayer,aim:Vector2,contact:Vector2)->StringName:
	if defeated or broken or not is_instance_valid(hero) or hero.swim_water!=water \
			or hero.dead or hero.celebrating or not _visible_at(global_position) \
			or not _clear(contact,global_position):
		return &""
	var recover:=state=="recover"
	var front:=(contact-global_position).dot(direction)>20.0 and aim.dot(direction)<-0.45
	var vulnerable:=recover and not front if kind in ["sword","shark"] else (
		recover and (elapsed<0.48 or global_position.distance_to(home)>8.0) if kind=="eel" else
		state in ["idle","recover"])
	_flash_time=0.22
	if not vulnerable:
		queue_redraw()
		return &"blocked"
	if kind=="shark":
		# El depredador estructural solo retrocede. No concede victoria
		# ni abre la roca hasta una colisión de su carga comprometida.
		swim_velocity=aim.normalized()*200.0
		_repel_time=0.40
		duration=maxf(duration,elapsed+0.72)
		queue_redraw()
		return &"repelled"
	_defeat()
	return &"defeated"


func _draw_skin() -> void:
	if defeated or broken:
		return
	var progress := minf(1.0, elapsed / duration)
	var face := -1.0 if direction.x < 0.0 else 1.0
	var pitch := atan2(direction.y, absf(direction.x)) * face if kind != "jelly" else 0.0
	_skin_layer.draw_set_transform(Vector2.ZERO, pitch, Vector2(face, 1.0))
	ART.paint(_skin_layer, kind, state, clock, progress)
	_skin_layer.draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	if is_instance_valid(_skin_layer):
		_skin_layer.queue_redraw()
	if reef.is_finite() and not broken:
		var rock:=to_local(reef)
		draw_texture_rect(ROCK,Rect2(rock-Vector2(45,54),Vector2(90,108)),false)
		var crack:=PackedVector2Array([rock+Vector2(-14,-38),rock+Vector2(6,-6),rock+Vector2(-5,1),rock+Vector2(15,35)])
		draw_polyline(crack,Color("153449"),7,true)
		draw_polyline(crack,Color("ffdfa3"),2,true)
	if defeated or broken:
		if _crash_time>0.0:
			var progress:=1.0-_crash_time/maxf(0.01,_crash_span)
			for i in 12:
				var p:=Vector2.from_angle(i*TAU/12)*progress*112.0
				draw_arc(p,3.0+i%4,0,TAU,12,Color(0.9,1,1,1.0-progress),2,true)
		return
	var progress:=minf(1.0,elapsed/duration)
	# Solo electricidad ya emitida, no indicador de puntería futuro.
	if kind=="jelly" and state=="attack":
		draw_circle(Vector2.ZERO,DISCHARGE,Color(0.75,0.93,1,0.13))
		for i in 9:
			var ray:=Vector2.from_angle(i*TAU/9+clock)
			draw_polyline(PackedVector2Array([ray*24,ray*67+ray.orthogonal()*11,ray*72,ray*DISCHARGE]),
				Color("deffff"),2,true)
	if _flash_time>0.0:
		# Burbujas cortas de golpe/defensa; ningún icono de detección.
		for i in 5:
			var p:=Vector2.from_angle(i*TAU/5)* (8.0+(0.22-_flash_time)*70.0)
			draw_arc(p,2.0,0.0,TAU,10,Color(0.9,1,1,_flash_time/0.22),1.5,true)
