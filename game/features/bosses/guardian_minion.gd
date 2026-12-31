class_name GuardianMinion
extends CharacterBody2D
## Enemigo local del guardián: sus pies y su único soporte vulnerable siguen el atlas.
## El torso no es una pared, no recibe proyectiles y no contiene premios de campaña.
signal finished(stomped: bool)
signal changed_pose(stage: String)

const SENSOR := preload("res://game/features/bosses/guardian_minion_stomp.gd")
const HERO := preload("res://game/features/player/diego.gd")
const ART_PATH := "res://game/assets/textures/characters/guardian_reinforcements_v3/"
const ART_SCALE := 0.39
const WORLD_MASK := 1 | 4
const SPEED := [153.0,126.0,145.0,216.0,132.0,122.0,190.0,111.0]
const PUSH := [595.0,450.0,470.0,280.0,680.0,430.0,635.0,295.0]
const PASS := [1.50,1.66,1.52,1.55,1.72,1.94,1.34,1.82]
const NAMES := ["Brotecaz","Cáscaro","Escarabote","Bolín","Prismín","Raizón","Nubillo","Escorín"]
enum Step { MOUTH, EMERGE, NOTICE, FOLLOW, PASSING, STOMPED, RETIRE }
var world := 1
var tier := 1
var hero: HERO
var origin := Vector2.ZERO
var step := Step.MOUTH
var elapsed := 0.0
var age := 0.0
var opening_warning := 1.8
var reduced := false
var direction := 1.0
var committed := 1.0
var accepted_hero_floor := false
var stomp_won := false
var grounded_frames := 0
var finished_once := false
var safe_landing := 0.0
var can_hurt := false
var rescue_point := Vector2.INF
var art := Node2D.new()
var sprite := Sprite2D.new()
var sensor := SENSOR.new()
var sensor_shape := RectangleShape2D.new()
var source: Texture2D
var folded_image:Texture2D
var poses: Array = []
var prior_feet := Vector2.INF
var prior_dorsal := Rect2()
var actual_dorsal := Rect2()
var last_frame := -1
var last_facing := 0.0
var wait_at_cliff := false
var planted:=0.0
var _last_reveal := -1.0
var lane_min := 0.0
var lane_max := 0.0
var _pose_phase := 0.0
var _reverse_facing := 0.0
var _mouth_image := Sprite2D.new()

## Preparar solo el bioma activo al entrar en la arena, no decodificar imágenes
## ni metadatos mientras Diego está aterrizando. Un paquete incompleto omite
## la llamada: nunca queda un adversario invisible que pueda hacer daño.
static func prepare_world_art(id: int) -> Dictionary:
	var atlas:=ART_PATH+"world_%02d.webp"%id
	var mouth:=ART_PATH+"boca_%02d.webp"%id
	var geo:=ART_PATH+"minion_geometry.json"
	if not ResourceLoader.exists(atlas) or not ResourceLoader.exists(mouth) or not FileAccess.file_exists(geo): return {}
	var sheet:=load(atlas) as Texture2D
	var port:=load(mouth) as Texture2D
	if sheet==null or port==null or sheet.get_size()!=Vector2(576,384) or port.get_size()!=Vector2(192,144): return {}
	var raw:Variant=JSON.parse_string(FileAccess.get_file_as_string(geo))
	if not raw is Dictionary: return {}
	var row:Variant=raw.get("world_%02d"%id,[])
	if not row is Array or row.size()!=6: return {}
	for line:Variant in row:
		if not line is Array or line.size()!=3: return {}
		if float(line[0])<0 or float(line[0])+4>=float(line[2]) or float(line[2])>192 or float(line[1])<2 or float(line[1])>=176: return {}
	var finish_path:=ART_PATH+"salida_%02d.webp"%id
	var folded:Texture2D
	if ResourceLoader.exists(finish_path): folded=load(finish_path)
	if folded!=null and folded.get_size()!=Vector2(192,192): folded=null
	return {"sheet":sheet,"port":port,"poses":row,"folded":folded}

func setup(id: int, degree: int, player: HERO, floor_at: Vector2, safe_lane: Vector2,
		warning: float, reduced_motion: bool, respawn: Vector2 = Vector2.INF, art_data: Dictionary = {}) -> void:
	world = clampi(id,1,8)
	tier = clampi(degree,1,3)
	hero = player
	origin = floor_at
	global_position = floor_at
	lane_min = safe_lane.x
	lane_max = safe_lane.y
	opening_warning = warning
	rescue_point = respawn
	reduced = reduced_motion
	direction = 1.0 if hero.global_position.x >= floor_at.x else -1.0
	committed = direction
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = 24
	floor_snap_length = 11.0
	collision_layer = 0
	collision_mask = WORLD_MASK
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(30,26)
	shape.shape = rect
	shape.position.y = -13
	add_child(shape)
	add_child(art)
	art.add_child(sprite)
	sprite.centered = false
	sprite.region_enabled = true
	sprite.offset = Vector2(-96,-176)
	sprite.scale = Vector2.ONE * ART_SCALE
	var visuals:=art_data if not art_data.is_empty() else prepare_world_art(world)
	if visuals.is_empty():
		finished_once=true
		set_physics_process(false)
		queue_free()
		return
	source=visuals.sheet
	folded_image=visuals.folded
	sprite.texture=source
	poses=visuals.poses
	_mouth_image.texture=visuals.port
	sensor.name = "Dorso"
	sensor.body = self
	sensor.collision_layer = 64
	sensor.collision_mask = 0
	sensor.monitoring = false
	sensor.top_tolerance = 0.0
	var pad := CollisionShape2D.new()
	pad.shape = sensor_shape
	sensor.add_child(pad)
	add_child(sensor)
	# Boca: rasgo material del entorno que abre antes de emerger. El cuerpo
	# aparece recortado desde el suelo, no teletransportado ni encogido.
	_mouth_image.centered = false
	_mouth_image.offset = Vector2(-96,-120)
	_mouth_image.scale = Vector2(ART_SCALE * direction, ART_SCALE)
	_mouth_image.z_index = -1
	add_child(_mouth_image)
	z_index = 5
	prior_feet = hero.global_position
	_pose(2, 0.0)
	actual_dorsal = dorsal()
	prior_dorsal = actual_dorsal
	set_physics_process(true)

func dorsal() -> Rect2:
	var frame := maxi(0,last_frame)
	if poses.size()!=6: return Rect2(global_position,Vector2.ZERO)
	var d: Array = poses[frame]
	var x1 := (float(d[0]) - 96.0)*ART_SCALE*direction
	var x2 := (float(d[2]) - 96.0)*ART_SCALE*direction
	var y := (float(d[1]) - 176.0)*ART_SCALE
	return Rect2(global_position + Vector2(minf(x1,x2),y), Vector2(absf(x1-x2),0))

func _pose(index: int, revealed: float = 1.0) -> void:
	var basis_changed := index != last_frame or direction != last_facing
	last_frame = index
	last_facing = direction
	art.scale.x = direction
	# region_rect and hframes cannot both index the texture. Use a single
	# explicit source rectangle so the emergence edge stays at the ground.
	var cut := clampf(176.0*(1.0-revealed),0.0,175.0)
	if basis_changed or not is_equal_approx(revealed,_last_reveal):
		sprite.region_rect = Rect2((index % 3)*192, floori(index/3.0)*192, 192, 192-cut)
		sprite.position.y = cut*ART_SCALE
		_last_reveal = revealed
	sprite.visible = revealed > 0.02 and source != null
	if basis_changed:
		var line := dorsal()
		sensor_shape.size = Vector2(maxf(2.0,line.size.x),10)
		sensor.position = line.get_center()-global_position
		sensor.half_width = line.size.x*0.5
	sensor.enabled = step in [Step.NOTICE,Step.FOLLOW,Step.PASSING]

func _change(next: Step, note: String) -> void:
	step = next
	elapsed = 0.0
	changed_pose.emit(note)

func _ray(a: Vector2,b: Vector2) -> Dictionary:
	if not is_inside_tree() or a.distance_squared_to(b)<0.001: return {}
	var query := PhysicsRayQueryParameters2D.create(a,b,WORLD_MASK,[get_rid(),hero.get_rid()])
	query.hit_from_inside = true
	return get_world_2d().direct_space_state.intersect_ray(query)

func _clear_sight() -> bool:
	return is_instance_valid(hero) and not hero.dead and absf(hero.global_position.x-global_position.x)<685.0 and absf(hero.global_position.y-global_position.y)<205.0 and _ray(global_position + Vector2(0,-29),hero.global_position+Vector2(0,-34)).is_empty()

func _can_step(dir: float, dx: float) -> bool:
	var x := global_position.x + dir*(19.0+absf(dx))
	if x < lane_min or x > lane_max: return false
	var p := Vector2(x,global_position.y)
	var floor_hit := _ray(p + Vector2.UP*17,p+Vector2.DOWN*25)
	if floor_hit.is_empty() or Vector2(floor_hit.normal).y > -0.58: return false
	var y:=float(Vector2(floor_hit.position).y)
	# Quepa la cápsula al caer: nunca avanzar al interior de un túnel
	# que admite las patas pequeñas pero niega la única forma de vencerlo.
	for side in [-16.,16.]:
		if not _ray(Vector2(x+side,y-150),Vector2(x+side,y-20)).is_empty(): return false
	return _ray(global_position+Vector2(0,-18),Vector2(x,global_position.y-18)).is_empty()

func _physics_process(dt: float) -> void:
	if finished_once: return
	if not is_instance_valid(hero) or hero.dead or hero.celebrating:
		cancel()
		return
	age += dt
	elapsed += dt
	safe_landing=maxf(0.0,safe_landing-dt)
	if hero.is_on_floor() and not accepted_hero_floor: safe_landing=.20
	accepted_hero_floor=hero.is_on_floor()
	prior_dorsal = actual_dorsal
	_mouth_image.position = origin-global_position
	var speed := 0.0
	var move_direction:=committed
	var phase := 2
	match step:
		Step.MOUTH:
			_pose(2,0.0)
			if elapsed >= 0.27: _change(Step.EMERGE,"asoma")
		Step.EMERGE:
			_pose(0,clampf(elapsed/0.48,0.0,1.0))
			if elapsed >= 0.48 and grounded_frames>=2: _change(Step.NOTICE,"avisa")
		Step.NOTICE:
			_mouth_image.hide()
			# Solo antes de comprometer la pasada puede girar sobre sus apoyos.
			if _clear_sight() and absf(hero.global_position.x-global_position.x)>12.0:
				direction = signf(hero.global_position.x-global_position.x)
			_pose(2)
			if elapsed>=0.48 and age>=opening_warning and is_on_floor():
				_change(Step.FOLLOW,"sigue")
		Step.FOLLOW:
			# Adquisición en movimiento, no un autómata A↔B. Reorientarse
			# sobre los pies al ver a Diego pasar por el otro lado; terminado
			# el gesto, la carga/derrape se compromete y admite esquiva.
			if _clear_sight():
				var dx:=hero.global_position.x-global_position.x
				if absf(dx)>16.0:
					_reverse_facing=maxf(_reverse_facing-dt,0.)
					var facing:=signf(dx)
					if facing!=direction and _reverse_facing<=0:
						direction=facing
						wait_at_cliff=false
						_reverse_facing=.11
					move_direction=direction
					speed=float(SPEED[world-1])*(.55 if world==2 else .48)
					_pose_phase+=absf(velocity.x)*dt
			_pose(floori(_pose_phase/12.0)%2)
			if elapsed>=(.46 if world!=4 else .34):
				committed=direction
				wait_at_cliff=false
				_change(Step.PASSING,"pasada")
		Step.PASSING:
			var stride := elapsed
			match world:
				1: speed = SPEED[0]*(0.78+0.22*sin(stride*16.0))
				2: speed = SPEED[1]*(0.82+0.18*cos(stride*19.0))
				3: speed = SPEED[2]*clampf(stride*3.1,0.20,1.0)
				4: speed = SPEED[3]*(1.0 if stride<1.10 else 0.60)
				5: speed = SPEED[4]*(1.0 if fmod(stride,0.82)<0.54 else 0.0)
				6: speed = SPEED[5]*(0.42+0.58*pow(absf(sin(stride*5.2)),1.5))
				7: speed = SPEED[6]*(0.60 if stride<0.24 else 1.0)
				8: speed = SPEED[7]*(0.64+0.36*clampf(stride/0.72,0.0,1.0))
			if wait_at_cliff:
				# Al alcanzar el canto, detener los pies y mantener el lomo
				# expuesto. No desaparecer bajo la suela ya descendente.
				planted+=dt
				speed=0.0
				can_hurt=false
				_pose(2)
			if (elapsed>=float(PASS[world-1]) and (not wait_at_cliff or planted>=.58)) or planted>=.85:
				_change(Step.RETIRE,"retira")
				speed=0.0
			elif not wait_at_cliff:
				can_hurt = true
				_pose_phase += absf(velocity.x)*dt
				phase = 3 if stride<0.23 or (world==4 and stride>0.42) else (floori(_pose_phase / (14.0 if world in [2,6] else 20.0)) % 2)
				_pose(phase)
		Step.STOMPED,Step.RETIRE:
			can_hurt = false
			_pose(4 if step==Step.STOMPED else 5)
			if step==Step.STOMPED and elapsed>=.22 and folded_image!=null:
				# Tras la recepción del pisotón aparece la silueta recogida
				# propia de su especie: bellota, concha, lana, basalto…
				sprite.texture=folded_image
				sprite.region_rect=Rect2(0,0,192,192)
			# Salida física inofensiva, no un sólido que sigue ocupando el paso.
			# Bolín conserva un poco de deslizamiento; Cáscaro sale de lado.
			if grounded_frames>0 and elapsed<0.52:
				if world==4: speed=42.0*(1.-elapsed/.52)
				elif world==2: move_direction=-committed; speed=31.0
				elif world==1 and not reduced:
					speed=23.0
					sprite.rotation=sin(elapsed*8.0)*.10
			if elapsed>0.34 and not reduced:
				sprite.modulate.a = clampf((0.72-elapsed)/0.38,0,1)
			if elapsed>=0.73:
				_finish()
				return
	# La trayectoria siempre conserva una salida; el frenado no es una embestida.
	if speed>0 and not _can_step(move_direction,velocity.x*dt): wait_at_cliff = true; speed=0.0
	if step!=Step.PASSING or wait_at_cliff: can_hurt=false
	var target_v := speed*move_direction
	velocity.x = move_toward(velocity.x,target_v,float(PUSH[world-1])*dt)
	if wait_at_cliff: velocity.x=0.0
	velocity.y = minf(velocity.y+1660.0*dt,980.0)
	move_and_slide()
	grounded_frames = grounded_frames+1 if is_on_floor() else 0
	actual_dorsal = dorsal()
	if global_position.y>origin.y+92.0 or age>=7.85:
		_finish()
		return
	# La lista de solapes del sensor de pies puede estar a un fotograma
	# de distancia. Este barrido ve también las caídas rápidas a 30 Hz.
	if not is_inf(prior_feet.x) and try_stomp(hero,prior_feet,(hero.global_position.y-prior_feet.y)/dt):
		hero.velocity.y = -hero.tuning.stomp_bounce
		hero.jumps_used = 1
		hero._bounce_airborne = true
		hero._air_jump_pose = 0.0
		hero._jump_cut_allowed = false
		hero._coyote = 0.0
		hero.bounced.emit()
	elif can_hurt and step==Step.PASSING and safe_landing<=0 and grounded_frames>0 and _side_contact():
		# Una pasada no puede cobrar varios corazones; retirada tras contacto.
		if hero.take_damage(global_position):
			_change(Step.RETIRE,"retira")
			can_hurt = false
			sensor.enabled=false
	prior_feet = hero.global_position

func try_stomp(who: Node2D, previous: Vector2, falling_speed: float) -> bool:
	if finished_once or not sensor.enabled or step not in [Step.NOTICE,Step.FOLLOW,Step.PASSING] or grounded_frames<1:
		return false
	if who!=hero or not is_instance_valid(hero) or hero.dead or hero.celebrating or hero.controls.swimming or hero.invulnerability>0.0:
		return false
	var feet := hero.global_position
	if falling_speed <= 0.0 or feet.y <= previous.y + 0.04: return false
	var line := dorsal()
	var before := prior_dorsal
	if before.size.x < 1.0: before=line
	var prior := previous.y-before.position.y
	var now := feet.y-line.position.y
	if prior>0.65 or now < -0.03 or now-prior<=0.05: return false
	var fraction := clampf(-prior/(now-prior),0.0,1.0)
	var contact := previous.lerp(feet,fraction)
	var left := lerpf(before.position.x,line.position.x,fraction)
	var right := lerpf(before.end.x,line.end.x,fraction)
	# La suela apoya un mínimo de tres píxeles, nunca la mano ni el torso.
	if contact.x+9.0<left or contact.x-9.0>right: return false
	var crossing := Vector2(clampf(contact.x,left,right),lerpf(before.position.y,line.position.y,fraction))
	if not _ray(previous-Vector2(0,1.2),crossing+Vector2(0,1.2)).is_empty(): return false
	if not _ray(Vector2(contact.x,previous.y)-Vector2(0,1),crossing+Vector2(0,1)).is_empty(): return false
	stomp_won = true
	sensor.enabled = false
	can_hurt = false
	velocity.x=0.0
	_change(Step.STOMPED,"pisado")
	_pose(4)
	return true

func _side_contact() -> bool:
	var line := dorsal()
	var delta_pos := hero.global_position-global_position
	if hero.global_position.x<lane_min+48 or hero.global_position.x>lane_max-48: return false
	if rescue_point.is_finite() and hero.global_position.distance_to(rescue_point)<63: return false
	if absf(delta_pos.x)>35.0 or hero.global_position.y<=line.position.y+2.5 or delta_pos.y>63.0: return false
	# Una cabeza que aún no ha aterrizado sobre el dorso no puede recibir
	# daño de costado en el mismo paso que un pisotón válido.
	# El retroceso real del héroe (230 px/s, 280 hacia arriba) no debe
	# arrojarlo sin salida a un hueco interior al tocar el costado.
	var push:=1.0 if hero.global_position.x>global_position.x else -1.0
	for dist in [37.0,76.0]:
		var next:=Vector2(hero.global_position.x+push*dist,global_position.y)
		var reception:=_ray(next+Vector2.UP*17,next+Vector2.DOWN*34)
		if reception.is_empty() or Vector2(reception.normal).y>-.55: return false
	return _ray(global_position+Vector2(0,-21),hero.global_position+Vector2(0,-24)).is_empty()

func retire() -> void:
	if step in [Step.STOMPED,Step.RETIRE] or finished_once: return
	can_hurt = false
	sensor.enabled = false
	_change(Step.RETIRE,"retira")

func cancel() -> void:
	can_hurt = false
	sensor.enabled = false
	_finish()

func _finish() -> void:
	if finished_once: return
	finished_once=true
	can_hurt=false
	sensor.enabled=false
	set_physics_process(false)
	finished.emit(stomp_won)
	queue_free()
