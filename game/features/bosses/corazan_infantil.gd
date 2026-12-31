extends CorazanBoss
## Bajamar: un combate terrestre. La carrera, el impacto con piedra y
## la trayectoria de la perla se resuelven en el espacio físico del juego.
const LIGHT := preload("res://game/features/player/painted_light.gd")
const CROWN := preload("res://game/features/bosses/corazan_pearl_stomp.gd")
const SHELL := preload("res://game/assets/textures/environments/costa_de_coral/concha_v002.webp")
const TIP_LENGTH := 62.0
const FLOOR_Y := 600.0
const LEFT_ANCHOR := 286.0
const RIGHT_ANCHOR := 1088.0
var adventure_tier := 3
var retries := 0
var caught_on_bollard := false
var last_bollard := -1
var last_contact := Vector2.INF
var _heading := -1.0
var _launch := Vector2.ZERO
var _retreat_x := 792.0
var _victory_sent := false
var _drift_misses := 0
var _pending_wave := false
var _last_planned_health := 0
var _start_bank := 1
var _crown: StompTarget
var _wave_blocked := false
var _return_shell := false
var _ring_x := 0.0
var last_open_source: StringName = &""
var _live_bollard := -1
var _charge_limit := 0.0
var _tracking_locked := false

func _ready() -> void:
	super._ready()
	_crown = CROWN.new()
	_crown.name = "PerlaPisoton"
	_crown.collision_layer = 64
	_crown.collision_mask = 0
	_crown.monitoring = false
	_crown.enabled = false
	_crown.half_width = 32
	_crown.top_tolerance = 4
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(68,58)
	collider.shape = shape
	_crown.add_child(collider)
	add_child(_crown)
	_crown.stomped.connect(func(who: Node2D):
		if who == hero and state == State.OPEN and caught_on_bollard and not hero.dead:
			_child_hit(&"pisoton"))

func configure_tier(tier: int) -> void:
	adventure_tier = clampi(tier,1,3)
	maximum_health = 2+adventure_tier
	warning_seconds = [1.8,1.5,1.2][adventure_tier-1]
	opening_seconds = [4.0,3.5,3.0][adventure_tier-1]
	if state in [State.WAITING,State.INTRO]:
		health = maximum_health
		health_changed.emit(health,maximum_health)

func reset_encounter() -> void:
	if state not in [State.WAITING,State.DEFEATED,State.RELEASE]: retries += 1
	_drift_misses = 0
	_victory_sent = false
	_pending_wave = false
	_last_planned_health = 0
	_start_bank = 1
	_live_bollard = -1
	caught_on_bollard = false
	last_bollard = -1
	last_contact = Vector2.INF
	last_open_source = &""
	actor.scale = Vector2.ONE
	actor.rotation = 0.0
	configure_tier(adventure_tier)
	super.reset_encounter()
	_surface_attack = true

func actor_cue() -> String:
	match state:
		State.RETURN: return "idle"
		State.RELEASE, State.DEFEATED: return "defeated"
	return CUES[state]

func help_steps() -> int:
	return mini(3,retries + floori(_drift_misses*0.5))

func _warning_time() -> float:
	return warning_seconds*(1.0 + .16*help_steps())

func opening_time() -> float:
	return opening_seconds+.95*help_steps()

func wave_speed() -> float:
	return (244.0 if _return_shell else 305.0 if adventure_tier==2 else 354.0)/(1.0+.12*help_steps())

func _enter(next: State) -> void:
	state = next
	elapsed = 0.0
	_attack_hit = false
	collision_layer = 64 if next==State.OPEN else 0
	if _crown: _crown.enabled = next == State.OPEN
	match next:
		State.RETURN:
			caught_on_bollard = false
			_return_shell = false
			# Tras golpear en ★★★ cambia la ribera desde la que parte, no se
			# teletransporta ni se endurece el patrón tras perder la apertura.
			if health==maximum_health:
				_start_bank = 1
				_live_bollard = -1
			elif adventure_tier==3 and health!=_last_planned_health and help_steps()<2 and last_bollard>=0:
				_live_bollard = 1-last_bollard
				_start_bank = -1 if _live_bollard==1 else 1
			elif adventure_tier<3 or help_steps()>=2:
				_live_bollard = -1
				_start_bank = 1 if hero.global_position.x<690.0 else -1
			_last_planned_health = health
			_retreat_x = 946.0 if _start_bank==1 else 430.0
			if adventure_tier==3 and health<maximum_health and help_steps()<2:
				# En dominio no se limita a girar junto al noray anterior
				# (eso hacía la tercera vuelta más corta que la segunda).
				# Rodea la explanada, pisa el banco central y libra ambos
				# lados mientras Diego elige la piedra o el tiro interior.
				_retreat_x = 770.0 if _start_bank==1 else 625.0
			_pending_wave = adventure_tier>1 and health<maximum_health and (adventure_tier==3 or (maximum_health-health)%2==1) and help_steps()<2
			_tracking_locked = false
		State.BELL_WARNING:
			if not _return_shell:
				_heading = -1.0 if hero.global_position.x<global_position.x else 1.0
				wave_x = global_position.x+_heading*58.0
			else:
				# El frente de arena sí se deshace por completo. Una concha
				# queda apoyada en la argolla que tocó: tiembla antes de rodar
				# de regreso. Nunca atraviesa ese noray ni nace tras él.
				wave_x = _ring_x + _heading*3.0
			actor.scale.x = -_heading
			_wave_blocked = false
			lane_y = FLOOR_Y-19.0
			cue_played.emit("warn")
			_bell_audio.play()
		State.CLAW_WARNING:
			_tracking_locked = false
			_heading = -float(_start_bank)
			_track_from_ground()
			cue_played.emit("warn")
			_bell_audio.play()
		State.CLAW:
			_launch = global_position
			_tracking_locked = true
			_charge_limit = 1160.0 if _heading>0 else 210.0
			# La garra que acaba de soltarse de la maroma no puede enganchar
			# dos veces el mismo soporte en dominio. Si Diego se queda tras el
			# noray anterior, se amaga y frena en tierra ANTES de la piedra.
			# La otra cara queda disponible, la pinza no atraviesa ningún sólido.
			if _live_bollard>=0 and (_live_bollard==1)!=(_heading>0):
				_charge_limit= minf(_launch.x+116.,952.) if _heading>0 else maxf(_launch.x-116.,420.)
		State.OPEN:
			rhythm.begin_opening()
			cue_played.emit("success")
			_bell_audio.play()
		State.RELEASE:
			hero.celebrate()
			cue_played.emit("victory")
	state_changed.emit(next)
	queue_redraw()

func try_activate_valve(_at: Vector2) -> bool: return false

func objective_hint() -> String:
	return "Haz que la pinza choque con una piedra de amarre. Pisa la perla o lánzale una concha."

func skip_sequence() -> void:
	if state == State.INTRO: _enter(State.RETURN)
	elif state == State.RELEASE and not _victory_sent:
		_victory_sent = true
		_enter(State.DEFEATED)
		defeated.emit()

func v3_resume_after_fall() -> void:
	if health<=0 or state in [State.WAITING,State.RELEASE,State.DEFEATED]: return
	# El regreso a salvo no reinicia daño conseguido, dificultad ni botín.
	_pending_wave = false
	_enter(State.RETURN)

func warning_bounds() -> Rect2:
	if state in [State.CLAW_WARNING,State.BELL_WARNING]:
		var edge := RIGHT_ANCHOR if _heading>0 else LEFT_ANCHOR
		return Rect2(minf(global_position.x,edge),FLOOR_Y-61,absf(edge-global_position.x),61)
	return Rect2()

func attack_bounds() -> Rect2:
	if state == State.CLAW:
		var point := claw_tip()
		return Rect2(point-Vector2(17,17),Vector2(34,34))
	if state == State.WAVE: return Rect2(wave_x-15,FLOOR_Y-35,30,35)
	return Rect2()

func claw_tip() -> Vector2:
	return global_position+Vector2(_heading*TIP_LENGTH,-48.0)

func _track_from_ground() -> void:
	if not is_instance_valid(hero): return
	var diff := hero.global_position.x-global_position.x
	if absf(diff)>20.0: _heading = signf(diff)
	actor.scale.x = -_heading

func _stone_hit(previous: Vector2, next: Vector2) -> Dictionary:
	if previous.is_equal_approx(next): return {}
	var ray:=PhysicsRayQueryParameters2D.create(previous,next,1)
	var hit:=get_world_2d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or not hit.collider.has_meta(&"coral_bollard"): return {}
	return hit

func _ground_advance(x: float, delta: float, speed: float) -> void:
	var moved:=move_toward(global_position.x,x,delta*speed)
	# El apoyo del cuerpo NO se simula con una animación en el aire.
	var ray:=PhysicsRayQueryParameters2D.create(Vector2(moved,FLOOR_Y-11),Vector2(moved,FLOOR_Y+21),1)
	var support:=get_world_2d().direct_space_state.intersect_ray(ray)
	if not support.is_empty():
		global_position = Vector2(moved,support.position.y)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(hero) or hero.dead or state in [State.WAITING,State.DEFEATED]: return
	elapsed += delta
	actor.position = Vector2.ZERO
	actor.rotation = 0.0
	match state:
		State.INTRO:
			if retries>0 or elapsed>=1.05: skip_sequence()
		State.RETURN:
			var diff:=_retreat_x-global_position.x
			if absf(diff)>2.0: actor.scale.x = -signf(diff)
			_ground_advance(_retreat_x,delta,135.0 if adventure_tier==1 else 163.0)
			if absf(_retreat_x-global_position.x)<1.0 and elapsed>=.65:
				_enter(State.BELL_WARNING if _pending_wave else State.CLAW_WARNING)
		State.BELL_WARNING:
			if elapsed>=_warning_time(): _enter(State.WAVE)
		State.WAVE:
			var before:=Vector2(wave_x,FLOOR_Y-17)
			var after:=before+Vector2(_heading*wave_speed()*delta,0)
			var hit:=_stone_hit(before,after)
			if not hit.is_empty():
				after = hit.position
				_wave_blocked = true
			wave_x = after.x
			var front := Rect2(minf(before.x,after.x)-11,FLOOR_Y-30,absf(after.x-before.x)+22,30)
			if not _attack_hit and _touches_hero(front) and _uncovered_by_rock(after): _guarded_damage(after)
			if _wave_blocked and adventure_tier==3 and not _return_shell and help_steps()<2:
				_ring_x = after.x
				_return_shell = true
				_heading = -_heading
				_enter(State.BELL_WARNING)
			elif _wave_blocked or wave_x<10 or wave_x>1270 or elapsed>=4.6:
				_pending_wave = false
				_return_shell = false
				_enter(State.CLAW_WARNING)
		State.CLAW_WARNING:
			# Sigue X durante la preparación, pero la última fracción ya
			# anuncia un solo sentido. No hay marcador ni guía de trayectoria.
			if elapsed<_warning_time()*.78: _track_from_ground()
			else: _tracking_locked=true
			if not reduced_motion:
				actor.position.x = -_heading*3.0*sin(minf(1,elapsed/_warning_time())*PI)
			if elapsed>=_warning_time(): _enter(State.CLAW)
		State.CLAW:
			var previous:=claw_tip()
			var speed:float=[294.0,335.0,370.0][adventure_tier-1]/(1.+.08*help_steps())
			var limit:=_charge_limit
			var next_x:=move_toward(global_position.x,limit,speed*delta)
			var next_tip:=Vector2(next_x+_heading*TIP_LENGTH,previous.y)
			var hit:=_stone_hit(previous,next_tip)
			if not hit.is_empty():
				next_x = hit.position.x-_heading*TIP_LENGTH
			_ground_advance(next_x,delta,speed)
			var tip := claw_tip()
			var sweep:=Rect2(Vector2(minf(previous.x,tip.x)-14,tip.y-17),Vector2(absf(previous.x-tip.x)+28,34))
			if not _attack_hit and _touches_hero(sweep) and _uncovered_by_rock(tip): _guarded_damage(tip)
			if not hit.is_empty() and absf(tip.x-hit.position.x)<1.0:
				caught_on_bollard = true
				last_contact = hit.position
				last_bollard = int(hit.collider.get_meta(&"coral_bollard"))
				_enter(State.OPEN)
			elif absf(next_x-limit)<1.0 or elapsed>3.7:
				# Seguir sin atascar la pinza NO abre la joya.
				_drift_misses += 1
				cycle += 1
				_enter(State.RETURN)
		State.OPEN:
			if not reduced_motion:
				actor.rotation = _heading*(.053+.028*sin(elapsed*6.0)*exp(-elapsed*1.6))
			if elapsed>=opening_time():
				_drift_misses+=1
				cycle+=1
				_enter(State.RETURN)
		State.HURT:
			if not reduced_motion: actor.position.y=-4.5*sin(minf(elapsed/.6,1)*PI)
			if elapsed>=.73 and not has_meta(&"guardian_summoning_v3"):
				if health<=0: _enter(State.RELEASE)
				else:
					phase=maximum_health-health+1
					cycle+=1
					_enter(State.RETURN)
		State.RELEASE:
			if not reduced_motion: actor.rotation = _heading*.27*smoothstep(.15,.83,elapsed)
			if elapsed>=1.9: skip_sequence()
	var pat:="wave" if state in [State.BELL_WARNING,State.WAVE] else "claw"
	actor.perform(actor_cue(),mini(phase,3),elapsed,reduced_motion,pat=="wave",pat,_warning_time())
	_weak.position=actor.transform*actor.weak_point_local()
	_crown.position=_weak.position-Vector2(0,14)
	_crown.enabled=state==State.OPEN
	queue_redraw()

func _uncovered_by_rock(at: Vector2) -> bool:
	var body:=hero.body_collision.global_position
	if at.distance_squared_to(body)<1.0: return true
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(at,body,1)).is_empty()

func _guarded_damage(source: Vector2) -> void:
	_attack_hit=true
	if hero.take_damage(source):
		hero.invulnerability=maxf(hero.invulnerability,1.55)
		_drift_misses+=1

func receive_thrown_hit(object: ThrowableObject) -> void:
	if state!=State.OPEN or not caught_on_bollard or not is_instance_valid(hero) or hero.dead or not is_instance_valid(object): return
	var half:=(_weak.shape as RectangleShape2D).size*.5
	if ((object.global_position-pearl_position()).abs()-half).max(Vector2.ZERO).length()>object.definition.collision_radius+1.5: return
	if rhythm.accept_throw(object,1): _child_hit(&"lanzamiento")

func _child_hit(source: StringName) -> void:
	if state!=State.OPEN or not caught_on_bollard: return
	last_open_source=source
	health-=1
	cue_played.emit("success")
	health_changed.emit(health,maximum_health)
	_enter(State.HURT)

func _draw() -> void:
	if state in [State.WAITING,State.DEFEATED]: return
	if state in [State.RETURN,State.CLAW_WARNING,State.CLAW,State.BELL_WARNING]:
		# Arena seca y huellas: nada de las antiguas burbujas acuáticas.
		for i in 4:
			var u:=float(i)/4.0 if reduced_motion else fposmod(elapsed*1.28+i*.25,1.0)
			var off:=Vector2(-_heading*(13.0+37.0*u),-3.0-9.0*sin(u*PI))
			PAINT.stamp(self,PAINT.DUST,off,16+18*u,Color(.89,.71,.46,.74-.45*u))
	if state==State.BELL_WARNING and _return_shell:
		var wait:=to_local(Vector2(wave_x,FLOOR_Y-16))
		var lean:=0.0 if reduced_motion else sin(elapsed*13.0)*.12
		draw_set_transform(wait,lean)
		draw_texture_rect(SHELL,Rect2(-14,-14,28,26),false,Color("ffdc91"))
		draw_set_transform(Vector2.ZERO,0)
		PAINT.stamp(self,PAINT.SPARKS,wait+Vector2(0,-11),21,Color("ffe5a7"))
	elif state==State.BELL_WARNING:
		PAINT.stamp(self,PAINT.IMPACT,Vector2(_heading*56,-9),28,Color("f1e7ba"))
	elif state==State.WAVE and _return_shell:
		var roll:=to_local(Vector2(wave_x,FLOOR_Y-15))
		draw_set_transform(roll,0.0 if reduced_motion else elapsed*_heading*10.0)
		draw_texture_rect(SHELL,Rect2(-15,-14,30,28),false,Color("ffdc91"))
		draw_set_transform(Vector2.ZERO,0)
		PAINT.stamp(self,PAINT.DUST,roll+Vector2(-_heading*11,8),17,Color("e7bc87"))
	elif state==State.WAVE:
		for i in 6:
			var u:=float(i)/5.0
			var off:=to_local(Vector2(wave_x-_heading*(6+i*7),FLOOR_Y-9))
			var lift:=0.6 if reduced_motion else absf(sin(elapsed*8+i*1.9))
			off.y-=(1-u)*(8+13*lift)
			PAINT.stamp(self,PAINT.DUST,off+Vector2(0,5),25.0-u*8,Color("ebcc98"))
			draw_set_transform(off,(-.45+u*.85) if reduced_motion else elapsed*_heading*(1.6+u))
			draw_texture_rect(SHELL,Rect2(-7,-5,14-u*4,11-u*3),false,Color("ffedc1"))
			draw_set_transform(Vector2.ZERO,0)
	if state==State.OPEN:
		var p:=to_local(pearl_position())
		var strength:=1.0 if reduced_motion else .88+.12*sin(elapsed*4.8)
		LIGHT.glow(self,p,Vector2(45,39)*strength,Color("ffeabb82"))
		PAINT.stamp(self,PAINT.SPARKS,p,48,Color("fff0b3"))
		if elapsed<.29:
			PAINT.stamp(self,PAINT.IMPACT,to_local(last_contact),35,Color("fff4db"))
	if state in [State.HURT,State.RELEASE]:
		var p:=to_local(pearl_position())
		var u:=1.0 if reduced_motion else clampf(elapsed/.65,0,1)
		for j in 5:
			var n:=Vector2.from_angle(j*TAU/5)
			PAINT.stamp(self,PAINT.STAR,p+n*(18+24*u),12-5*u,Color(1,.96,.8,.82-.42*u))
