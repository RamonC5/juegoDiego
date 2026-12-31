extends CorazanBoss
## Encuentro infantil de la Costa. La pinza persigue a quien nada; el
## último tramo queda comprometido hacia un arrecife. Solo la perla
## expuesta acepta daño, con la brazada de Diego o un lanzamiento real.
const LIGHT := preload("res://game/features/player/painted_light.gd")
const REEF_ART := preload("res://game/assets/textures/environments/costa_de_coral/refugios_v003.webp")
const BREAK_LEFT := Vector2(335, 531)
const BREAK_RIGHT := Vector2(1132, 531)
const PEARL_RADIUS := 31.0
const BODY_HALF := Vector2(52.0, 29.0)
var adventure_tier := 3
var retries := 0
var used_stroke := -1
var caught_on_reef := false
var _understood := false
var _reef_left := true
var _heading := -1.0
var _launch := Vector2.ZERO
var _reef_stop := Vector2.ZERO
var _retreat_from := Vector2.ZERO
var _victory_sent := false
var _drift_misses := 0
var _pending_wave := false
var _last_planned_health := 0

func configure_tier(tier: int) -> void:
	adventure_tier = clampi(tier, 1, 3)
	maximum_health = 2 + adventure_tier
	warning_seconds = [1.8, 1.5, 1.2][adventure_tier-1]
	opening_seconds = [4.0, 3.5, 3.0][adventure_tier-1]
	if state == State.WAITING or state == State.INTRO:
		health = maximum_health
		health_changed.emit(health, maximum_health)

func reset_encounter() -> void:
	var played := state not in [State.WAITING, State.DEFEATED, State.RELEASE]
	if played:
		retries += 1
	_understood = false
	_drift_misses = 0
	_victory_sent = false
	_pending_wave = false
	_last_planned_health = 0
	caught_on_reef = false
	used_stroke = -1
	actor.scale = Vector2.ONE
	actor.rotation = 0.0
	configure_tier(adventure_tier)
	super.reset_encounter()
	_surface_attack = false

func actor_cue() -> String:
	match state:
		State.RETURN: return "idle"
		State.SUCTION: return "intro"
		State.RELEASE, State.DEFEATED: return "defeated"
	return CUES[state]

func help_steps() -> int:
	# Los fallos no se borran con un temporizador mientras el niño explora.
	return mini(3, retries + floori(_drift_misses * 0.5))

func _warning_time() -> float:
	return warning_seconds * (1.0 + 0.16 * help_steps())

func opening_time() -> float:
	return opening_seconds + help_steps() * 0.95

func _charge_time() -> float:
	return [1.75, 1.53, 1.36][adventure_tier-1] * (1.0 + 0.13 * help_steps())

func _enter(next: State) -> void:
	state = next
	elapsed = 0.0
	collision_layer = 64 if next == State.OPEN else 0
	_attack_hit = false
	if next == State.OPEN:
		rhythm.begin_opening()
		_bell_audio.play()
		cue_played.emit("success")

	if next == State.CLAW_WARNING or next == State.BELL_WARNING:
		cue_played.emit("warn")
		_bell_audio.play()
	if next == State.RETURN:
		caught_on_reef = false
		_retreat_from = global_position
		# La curva de retirada termina al otro lado del pequeño arrecife,
		# no vuelve a elegir destino si Diego se mueve durante el aviso.
		# La primera carga enseña el arrecife cercano. Tras acertar,
		# ofrece otra travesía real; tras perder la apertura no la aleja.
		if health == maximum_health or help_steps() >= 2:
			_reef_left = hero.global_position.x < 735.0
		elif _last_planned_health != health:
			_reef_left = not _reef_left
		_last_planned_health = health
		_heading = -1.0 if _reef_left else 1.0
		# Pies del monstruo. Su pinza extendida termina sobre la mata.
		_reef_stop = Vector2(BREAK_LEFT.x + 64.0 if _reef_left else BREAK_RIGHT.x-65.0, 595.0)
		_launch = Vector2(930.0 if _reef_left else 493.0, 569.0)
		_pending_wave = adventure_tier > 1 and health < maximum_health and (maximum_health-health) % 2 == 1 and help_steps() < 2
	if next == State.CLAW_WARNING:
		# La altura se anuncia junto al arrecife: el último tramo se hunde
		# como máximo medio cuerpo, jamás persigue a Diego sin avisar.
		var target := _hero_hurt_center().y if hero.swim_water == pool else 489.0
		lane_y = clampf(target, 505.0, 555.0)
		_launch.y = lane_y + 58.0
		_alarm_start = global_position
		actor.scale.x = 1.0 if _reef_left else -1.0
	if next == State.BELL_WARNING:
		_wave_from_right = _reef_left
		lane_y = clampf(_hero_hurt_center().y, 502.0, 542.0)
		wave_x = 1028.0 if _reef_left else 403.0
	if next == State.CLAW:
		global_position = _launch
	if next == State.RELEASE:
		hero.celebrate()
		cue_played.emit("victory")
	state_changed.emit(next)
	queue_redraw()

func try_activate_valve(_at: Vector2) -> bool:
	# Ya no intercepta Acción; el niño puede recoger/lanzar bajo el agua.
	return false

func objective_hint() -> String:
	return "Esquiva la pinza y da una brazada hacia la perla abierta."

func skip_sequence() -> void:
	if state == State.INTRO:
		_enter(State.RETURN)
	elif state == State.RELEASE and not _victory_sent:
		_victory_sent = true
		_enter(State.DEFEATED)
		defeated.emit()

func warning_bounds() -> Rect2:
	if state == State.CLAW_WARNING:
		var y_end := _reef_stop.y-58.0
		return Rect2(minf(_launch.x,_reef_stop.x)-BODY_HALF.x,minf(lane_y,y_end)-BODY_HALF.y,
			absf(_launch.x-_reef_stop.x)+BODY_HALF.x*2.0,absf(lane_y-y_end)+BODY_HALF.y*2.0)
	if state == State.BELL_WARNING:
		return Rect2(360,lane_y-23.0,746,46)
	return Rect2()

func attack_bounds() -> Rect2:
	if state == State.CLAW:
		var center := global_position + Vector2(_heading*5.0,-58.0)
		return Rect2(center-BODY_HALF,BODY_HALF*2.0)
	if state == State.WAVE:
		return Rect2(wave_x-18.0,lane_y-23.0,36.0,46.0)
	return Rect2()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(hero) or hero.dead or state in [State.WAITING,State.DEFEATED]:
		return
	elapsed += delta
	actor.position = Vector2.ZERO
	actor.rotation = 0.0
	match state:
		State.INTRO:
			if retries > 0 or elapsed >= 1.0: skip_sequence()
		State.RETURN:
			# Retirada visible, persecución con trayecto curvo y sin daño
			# al cruzar el cuerpo de Diego. Es tiempo jugable para recoger.
			var drift: float = [2.4, 2.6, 2.8][adventure_tier-1] + 0.50 * help_steps()
			var u := clampf(elapsed / drift, 0.0, 1.0)
			var mid := _retreat_from.lerp(_launch, 0.62)
			mid.y = clampf(hero.position.y-36.0, 491.0, 565.0)
			global_position = _retreat_from.bezier_interpolate(mid+Vector2(0,-32),mid,_launch,smoothstep(0,1,u))
			if u >= 1.0:
				_enter(State.SUCTION)
		State.SUCTION:
			# La campana sopla un tren de burbujas hacia la siguiente
			# mata. La corriente se puede montar o abandonar en altura.
			var ferry_time: float = [2.2, 2.45, 3.8][adventure_tier-1]
			var t := minf(1.0,elapsed/ferry_time)
			if not reduced_motion:
				actor.position = Vector2(-_heading*5.0*sin(t*PI),-5.0*sin(t*TAU))
			if t >= 1.0:
				_enter(State.BELL_WARNING if _pending_wave else State.CLAW_WARNING)
		State.BELL_WARNING:
			if elapsed >= _warning_time():
				_enter(State.WAVE)
		State.WAVE:
			var start_x := wave_x
			wave_x = move_toward(wave_x, 350.0 if _reef_left else 1118.0, delta * wave_speed())
			var front := Rect2(minf(start_x,wave_x)-18.0,lane_y-23.0,absf(wave_x-start_x)+36.0,46.0)
			if not _attack_hit and _touches_hero(front) and not is_in_breakwater_lee(_hero_hurt_center()):
				_guarded_damage(front.get_center())
			if (wave_x <= 350.0 if _reef_left else wave_x >= 1118.0):
				_pending_wave = false
				_enter(State.CLAW_WARNING)
		State.CLAW_WARNING:
			global_position = _alarm_start.lerp(_launch,smoothstep(0.0, _warning_time()*0.7,elapsed))
			if elapsed >= _warning_time():
				_enter(State.CLAW)
		State.CLAW:
			var u := clampf(elapsed/_charge_time(),0.0,1.0)
			var prev := global_position
			global_position = _launch.lerp(_reef_stop, smoothstep(0,1,u))
			# Área barrida, no salta al nadador entre pasos a 30 Hz.
			var sweep := attack_bounds().merge(Rect2(prev+Vector2(_heading*5.0,-58)-BODY_HALF,BODY_HALF*2.0))
			if not _attack_hit and _touches_hero(sweep):
				_guarded_damage(global_position)
			# La propia punta de la pinza choca con la cara sólida de la
			# roca. El barrido evita atravesarla a 30 Hz; la joya queda
			# del lado accesible. No se usa un cronómetro como colisión.
			var tip_offset := Vector2(_heading*47.0,-48.0)
			var ray := PhysicsRayQueryParameters2D.create(prev+tip_offset,global_position+tip_offset,1)
			var hit := get_world_2d().direct_space_state.intersect_ray(ray)
			if not hit.is_empty():
				var contact: Vector2 = hit.position
				var reef: Rect2 = breakwaters[0 if _reef_left else 1]
				if reef.grow(1.0).has_point(contact):
					global_position = contact-tip_offset
					caught_on_reef = true
					_enter(State.OPEN)
			# Un montaje personalizado sin roca no bloquea la partida
			# ni expone la joya en mitad del agua: replantea la carga.
			if u >= 1.0 and state == State.CLAW:
				cycle += 1
				_enter(State.RETURN)
		State.OPEN:
			# Abrirse, enganchar la pinza, soltar la campana y marearse.
			if not reduced_motion:
				actor.rotation = _heading*(0.095 + 0.044*sin(elapsed*5.5)*exp(-elapsed*0.9))
			if elapsed >= opening_time():
				_drift_misses += 1
				cycle += 1
				_enter(State.RETURN)
		State.HURT:
			if not reduced_motion:
				actor.position.y = -10.0 * sin(minf(elapsed/0.64,1.0)*PI)
			if elapsed >= 0.70:
				if health <= 0:
					_enter(State.RELEASE)
				else:
					phase = maximum_health - health + 1
					cycle += 1
					_enter(State.RETURN)
		State.RELEASE:
			# La concha bascula de lado, amaga con levantarse y cae de
			# nuevo. No gira el escenario ni modifica controles/colisión.
			if not reduced_motion:
				actor.rotation = _heading * (smoothstep(0.05,0.65,elapsed)*0.46 - 0.16*exp(-pow((elapsed-1.10)/0.19,2)))
			if elapsed >= 1.9: skip_sequence()
	_weak.position = actor.transform * actor.weak_point_local()

	var pat := "wave" if state in [State.BELL_WARNING, State.WAVE] else "claw"
	actor.perform(actor_cue(),mini(phase,3),elapsed,reduced_motion,pat=="wave",pat,_warning_time())
	queue_redraw()

func _guarded_damage(source: Vector2) -> void:
	# Un golpe por maniobra; el cuerpo no pinza en la recuperación.
	_attack_hit = true
	if hero.take_damage(source):
		hero.invulnerability = maxf(hero.invulnerability,1.55)
		_drift_misses += 1

func wave_speed() -> float:
	return (305.0 if adventure_tier == 2 else 354.0) / (1.0+0.12*help_steps())

func receive_thrown_hit(object: ThrowableObject) -> void:
	if state != State.OPEN or not is_instance_valid(hero) or hero.dead or not is_instance_valid(object):
		return
	var half := (_weak.shape as RectangleShape2D).size * 0.5
	if ((object.global_position-pearl_position()).abs()-half).max(Vector2.ZERO).length() > object.definition.collision_radius+1.5:
		return
	if rhythm.accept_throw(object,1):
		_child_hit()

func receive_swim_stroke(swimmer: DiegoPlayer, origin: Vector2, tip: Vector2, radius: float, _aim: Vector2) -> StringName:
	if swimmer != hero or not is_instance_valid(swimmer) or swimmer.dead or not swimmer.controls.enabled or swimmer.swim_water != pool:
		return &""
	if swimmer.swim_combat_phase != DiegoPlayer.SwimCombatPhase.ACTIVE or swimmer.swim_combat_serial == used_stroke:
		return &""
	var pearl := pearl_position()
	var closest := Geometry2D.get_closest_point_to_segment(pearl,origin,tip) if not origin.is_equal_approx(tip) else tip
	var reach := PEARL_RADIUS + radius + 4.0*help_steps()
	if state != State.OPEN or closest.distance_squared_to(pearl) > reach*reach:
		return &""
	# La entrada de la mano puede rozar la roca; comprueba el tramo
	# completo hasta la perla y no permite atravesar la mampostería.
	if not closest.is_equal_approx(pearl):
		var query := PhysicsRayQueryParameters2D.create(closest,pearl,1)
		query.hit_from_inside = true
		if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
			return &""
	used_stroke = swimmer.swim_combat_serial
	swimmer.note_swim_combat_contact(pearl)
	_child_hit()
	return &"defeated" if health <= 0 else &"hit"

func _child_hit() -> void:
	if state != State.OPEN: return
	health -= 1
	_understood = true
	cue_played.emit("success")
	health_changed.emit(health,maximum_health)
	_enter(State.HURT)

func _draw() -> void:
	if state in [State.WAITING,State.DEFEATED]: return
	for i in 2:
		var at := to_local(BREAK_LEFT if i == 0 else BREAK_RIGHT)
		var caught := (i == 0) == _reef_left and state in [State.OPEN,State.HURT]
		var flex := 0.0 if reduced_motion or not caught else _heading*0.13*sin(elapsed*9.0)*exp(-elapsed*2.0)
		draw_set_transform(at,flex)
		var anchor := Vector2(95,240) if i == 0 else Vector2(157,240)
		var w := 81.0
		draw_texture_rect_region(REEF_ART,Rect2(-anchor*(w/256.0),Vector2(w,w)),Rect2(0,256*i,256,256),Color("e5ffff"),false,true)
		draw_set_transform(Vector2.ZERO,0)
	if state in [State.RETURN, State.SUCTION]:
		var root_at := BREAK_LEFT if _reef_left else BREAK_RIGHT
		var reef_at := to_local(root_at + Vector2(0,-29))
		# La mata que atrapará la pinza respira antes de la embestida;
		# la corriente no usa flechas ni instrucciones escritas.
		for i in 4:
			var u := float(i)/4.0 if reduced_motion else fposmod(elapsed*0.49+i/4.0,1.0)
			PAINT.stamp(self,PAINT.BUBBLE,reef_at+Vector2(sin(u*TAU)*10.0,-u*48.0),lerpf(18,9,u),Color("e2fffb"))
		if state == State.SUCTION:
			for i in 16:
				var u := (float(i)+0.4)/16.0 if reduced_motion else fposmod(elapsed*0.25+i/16.0,1.0)
				var at := to_local(_launch.lerp(_reef_stop,u)+Vector2(0,-77+sin(u*TAU*3.0)*13.0))
				PAINT.stamp(self,PAINT.BUBBLE,at,lerpf(26,12,u),Color("b8f3f0c4"))
	if state in [State.CLAW_WARNING,State.BELL_WARNING]:
		var start := _launch + Vector2(0,-58)
		var end := _reef_stop + Vector2(0,-58)
		if state == State.BELL_WARNING:
			start = Vector2(wave_x,lane_y)
			end = Vector2(350.0 if _reef_left else 1118.0,lane_y)
		# Las dos hileras de burbujas anticipan el cauce y se afinan
		# hacia el arrecife, sin el rectángulo de depuración anterior.
		for i in 10:
			var u := (float(i)+0.5)/10.0
			var at := to_local(start.lerp(end,u))
			for side in [-1,1]:
				var y: float = (BODY_HALF.y if state==State.CLAW_WARNING else 23.0)*side
				PAINT.stamp(self,PAINT.BUBBLE,at+Vector2(0,y),lerpf(17,9,u),Color(0.8,0.98,1,0.85))
	elif state == State.WAVE:
		_draw_pressure(to_local(Vector2(wave_x,lane_y)),_heading)
	elif state == State.CLAW and not reduced_motion:
		for i in 5:
			PAINT.stamp(self,PAINT.BUBBLE,Vector2(-_heading*(60+i*15),-59+sin(elapsed*4+i)*18.0),19-i*2.5,Color("b1edf0a1"))
	if state == State.OPEN:
		var p := to_local(pearl_position())
		var strength := 1.0 if reduced_motion else 0.77+0.23*sin(elapsed*4.8)
		LIGHT.glow(self,p,Vector2(48,43)*strength,Color("ffeea577"))
		PAINT.stamp(self,PAINT.SPARKS,p-Vector2(0,4),58.0,Color("fff3b7"))
		for i in 3:
			var a := i*TAU/3.0 + (0.0 if reduced_motion else elapsed*2.4)
			var at := Vector2(cos(a)*26,-118+sin(a)*6.0)
			PAINT.stamp(self,PAINT.STAR,at,15.0,Color("fff1a7"))
		if (not _understood or help_steps() >= 2) and is_instance_valid(hero):
			var from := to_local(_hero_hurt_center())
			var gap := p-from
			if gap.length()>58.0:
				var guide := gap.limit_length(110.0)
				for i in 3:
					var f := (i+0.35)/3.2 if reduced_motion else fposmod((i/3.0)+elapsed*0.75,1.0)
					PAINT.stamp(self,PAINT.BUBBLE,p-guide+f*guide,lerpf(9,19,f),Color("fff7de"))
	if state in [State.HURT,State.RELEASE]:
		var p := to_local(pearl_position())
		var v := 1.0 if reduced_motion else clampf(elapsed/0.7,0,1)
		for i in 7:
			var n:=Vector2.from_angle(i*TAU/7.0)
			PAINT.stamp(self,PAINT.BUBBLE,p+n*(25.0+38.0*v),16.0-6*v,Color(1,1,1,0.8-0.42*v))
