class_name GuardianReinforcements
extends Node2D
## El director arbitra una pasada en la recuperación de un golpe real. No
## declara una apertura, no inflige impactos al rival y no congela su física.
signal call_started(species: String)
signal helper_entered(helper: CharacterBody2D)
signal call_finished(was_stomped: bool)
const MINION := preload("res://game/features/bosses/guardian_minion.gd")
const HERO := preload("res://game/features/player/diego.gd")
const GATE := &"guardian_summoning_v3"
const BUDGET := [[1],[1,2],[1,2,4]]
const PATTERN := ["sweep","claw","strike","slide","pillars","tail","wave","pillars"]
var arena: Node2D
var boss: Node2D
var hero: HERO
var world := 1
var tier := 1
var points: Array = []
var _visuals:Dictionary={}
var rescue_position := Vector2.INF
var supplies:=PackedVector2Array()
var lips := Vector2(32,1248)
var last_hp := 0
var used := {}
var phase := 0 # 0 libre, 1 espera a HURT, 2 llamada, 3 ayudante, 4 retirada inofensiva
var clock := 0.0
var since_hit := 0.0
var lockout := 0.0
var spot := Vector2.INF
var active: MINION
var lives_this_attempt := 0
var last_side := 0
var _point_cooldown := 0.0

func setup(stage: Node2D, guardian: Node2D, player: HERO, id: Variant, candidates: Array) -> void:
	arena=stage
	boss=guardian
	hero=player
	world=clampi(str(id).right(2).to_int() if id is String or id is StringName else int(id),1,8)
	tier=clampi(int(boss.get("adventure_tier")),1,3)
	points=candidates.duplicate()
	_visuals=MINION.prepare_world_art(world)
	if _visuals.is_empty():
		push_warning("Se omite el ayudante de mundo %d: atlas, boca o dorso incompletos."%world)
	for child in stage.get_children():
		if child is ThrowableObject: supplies.append(child._spawn_position)
	if "v3_lips" in stage and stage.get("v3_lips") is Vector2: lips=stage.get("v3_lips")
	if "v3_rescue_position" in stage and stage.get("v3_rescue_position") is Vector2: rescue_position=stage.get("v3_rescue_position")
	last_hp=int(boss.get("health"))
	process_mode=Node.PROCESS_MODE_PAUSABLE
	# Tras el jefe, antes del ayudante: la llamada visual no puede ser pisada
	# por el dibujo HURT del mismo fotograma. La física del escenario prosigue.
	process_physics_priority=18
	boss.connect("health_changed",_health_changed)
	boss.connect("defeated",_on_victory)
	set_physics_process(true)

func _health_changed(now: int, maximum: int) -> void:
	if now<=0:
		last_hp=now
		_cancel()
		return
	if now==maximum or now>last_hp:
		_cancel()
		tier=clampi(int(boss.get("adventure_tier")),1,3)
		used.clear()
		lives_this_attempt=0
		last_side=0
		lockout=0.0
	elif now<last_hp:
		var hit := maximum-now
		if hit in BUDGET[tier-1] and not used.has(hit):
			used[hit]=true
			if not _visuals.is_empty() and phase==0 and not is_instance_valid(active) and lockout<=0.0 and is_instance_valid(hero) and not hero.dead:
				phase=1
				since_hit=0.0
				clock=0.0
				_point_cooldown=0.0
	last_hp=now

func _on_victory() -> void: _cancel()
func on_guardian_rescue() -> void:
	_cancel()
	lockout=1.5

func _clear_gate() -> void:
	if is_instance_valid(boss) and boss.has_meta(GATE): boss.remove_meta(GATE)

func _cancel() -> void:
	phase=0
	clock=0.0
	since_hit=0.0
	_clear_gate()
	var old := active
	active=null
	if is_instance_valid(old):
		old.cancel()

func _exit_tree() -> void:
	phase=0
	_clear_gate()

func _floor_point(pos: Vector2) -> Vector2:
	if pos.x<=lips.x+24 or pos.x>=lips.y-24: return Vector2.INF
	var q:=PhysicsRayQueryParameters2D.create(pos+Vector2.UP*38,pos+Vector2.DOWN*52,MINION.WORLD_MASK,[hero.get_rid()])
	var hit:=get_world_2d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or Vector2(hit.normal).y > -0.65: return Vector2.INF
	var collider:Node=hit.collider
	if collider is AnimatableBody2D or collider is RigidBody2D or collider.has_meta(&"volcan_tilt_surface"):
		return Vector2.INF
	var p:=Vector2(hit.position)
	# Comprobar ambos pies. No crear un ayudante sobre el labio, en una
	# pieza basculante ni sobre dotación móvil aunque el rayo central toque.
	for dx in [-17.0,17.0]:
		q.from=p+Vector2(dx,-14); q.to=p+Vector2(dx,19)
		var side:=get_world_2d().direct_space_state.intersect_ray(q)
		if side.is_empty() or Vector2(side.normal).y > -0.60 or absf(Vector2(side.position).y-p.y)>15:
			return Vector2.INF
	# Reservar la ALTURA de Diego más el dorso: un techo bajo puede dejar
	# pasar al escarabajo pero impide absolutamente el pisotón del niño.
	for dx in [-18.0,0.0,18.0]:
		q.from=p+Vector2(dx,-150); q.to=p+Vector2(dx,-21)
		q.hit_from_inside=true
		if not get_world_2d().direct_space_state.intersect_ray(q).is_empty(): return Vector2.INF
	return p

func _spot_valid(p: Vector2) -> bool:
	if not p.is_finite(): return false
	var feet:=hero.global_position
	if not feet.is_finite() or feet.y>p.y+64.0 or feet.x<lips.x or feet.x>lips.y: return false
	if absf(p.x-feet.x)<105.0: return false
	# Reserva el aterrizaje al alcance de la caída actual, no solo el pie
	# ya dibujado. A la inversa, andar al nivel del suelo no reserva todo el mapa.
	if not hero.is_on_floor():
		var g:=1660.0
		var disc:=hero.velocity.y*hero.velocity.y+2.0*g*(p.y-feet.y)
		if disc>=0:
			var t:=clampf((-hero.velocity.y+sqrt(disc))/g,0,0.65)
			var landing:=feet.x+hero.velocity.x*t
			if absf(landing-p.x)<78.0: return false
	if rescue_position.is_finite() and p.distance_to(rescue_position)<65.0: return false
	# La altura importa: en un vuelo alto las garras no son el encuentro
	# sobre la misma plataforma, pero nunca use su propio cierre como boca.
	for station in supplies:
		if absf(station.x-p.x)<39.0 and absf(station.y-(p.y-28))<68.0: return false
	var actor:=boss.get("actor") as Node2D
	if is_instance_valid(actor) and actor.has_method("visual_bounds_local"):
		# Manglón, Alisol y Calderón llevan al actor hasta la nueva isla/orilla;
		# la raíz de la máquina de estados permanece inmóvil en la antigua.
		var bounds:Rect2=actor.global_transform*Rect2(actor.call("visual_bounds_local"))
		if bounds.grow(12.0).intersects(Rect2(p+Vector2(-24,-47),Vector2(48,48))): return false
	elif p.distance_to(boss.global_position)<79.: return false
	return true

func _choose_spot() -> Vector2:
	var best:=Vector2.INF
	var score:=-1e9
	for candidate in points:
		var p:=_floor_point(Vector2(candidate))
		if not _spot_valid(p): continue
		var dist:=absf(p.x-hero.global_position.x)
		# La boca debe quedar dentro del encuadre ÚTIL de la cámara; no confundir
		# el tamaño del raster físico con coordenadas de mundo (zoom/4:3).
		var screen_pt:=get_viewport().get_canvas_transform()*p
		var view:=get_viewport().get_visible_rect().grow(-12)
		if not view.has_point(screen_pt): continue
		var side:=signi(roundi(p.x-hero.global_position.x))
		var value:=-absf(dist-(250.0+25.0*_assistance()))+ (28.0 if side!=last_side else 0.0)
		if value>score:
			score=value
			best=p
	return best

func _assistance() -> int:
	if boss.has_method("help_steps"): return int(boss.call("help_steps"))
	if boss.has_method("assistance"):
		var value:Variant=boss.call("assistance")
		if value is int: return clampi(value,0,3)
		return clampi(roundi((float(value)-1.0)*7.0),0,3)
	return 0

func _quiet() -> bool:
	if hero.dead or hero.celebrating or hero.controls.swimming: return false
	if str(boss.call("actor_cue"))!="hurt": return false
	if boss.has_method("attack_boxes") and not boss.call("attack_boxes").is_empty(): return false
	if arena.has_method("v3_summon_hazard_active") and arena.call("v3_summon_hazard_active"): return false
	return true

func _perform_call() -> void:
	var actor:Node=boss.get("actor")
	if not is_instance_valid(actor) or not actor.has_method("perform"): return
	# Es el propio cuerpo articulado el que percute: pinza, pala, aleta,
	# raíz, plumas o yunque. Escaral escarba dos veces, no un icono de alerta.
	var duration:=0.66 if world==3 else 0.52
	var beat:=fmod(clock,duration*0.50) if world==3 else clock
	var base:=duration*0.50 if world==3 else duration
	var warn:=beat<base*0.51
	var age:=beat if warn else beat-base*0.51
	actor.call("perform","warn" if warn else "attack",tier,age,bool(boss.get("reduced_motion")),false,PATTERN[world-1],base*0.51)

func _physics_process(dt: float) -> void:
	lockout=maxf(0.0,lockout-dt)
	if phase==0: return
	if not is_instance_valid(boss) or not is_instance_valid(hero) or hero.dead or hero.celebrating or int(boss.get("health"))<=0:
		_cancel()
		return
	since_hit+=dt
	clock+=dt
	if since_hit>7.93:
		_cancel()
		return
	if phase==1:
		if not _quiet():
			if since_hit>=0.58: _cancel()
			return
		# No teletransportar cuando el héroe pierde control o aterriza sobre la
		# boca; aplazar brevemente u omitir sin crear una cola futura.
		_point_cooldown-=dt
		if _point_cooldown<=0:
			_point_cooldown=0.095
			spot=_choose_spot()
		if spot.is_finite() and since_hit>=0.13+0.07*_assistance():
			boss.set_meta(GATE,true)
			phase=2
			clock=0.0
			call_started.emit(MINION.NAMES[world-1])
		elif since_hit>=0.72: _cancel()
		return
	if phase==4: return
	if not _quiet():
		_cancel()
		return
	if phase==2:
		_perform_call()
		if clock< (0.66 if world==3 else 0.52): return
		if not _spot_valid(spot):
			_cancel()
			return
		active=MINION.new()
		active.name=MINION.NAMES[world-1]
		add_child(active)
		active.setup(world,tier,hero,spot,Vector2(lips.x+26,lips.y-26),
			[1.8,1.5,1.2][tier-1]+_assistance()*0.16,bool(boss.get("reduced_motion")),rescue_position,_visuals)
		active.finished.connect(_minion_finished)
		last_side=signi(roundi(spot.x-hero.global_position.x))
		lives_this_attempt+=1
		phase=3
		clock=0.0
		helper_entered.emit(active)
	elif phase==3 and is_instance_valid(active):
		# ★ ve desaparecer al ayudante antes del aviso siguiente. En ★★ y
		# ★★★ se permite la recolocación del jefe durante la salida inofensiva.
		if tier>=2 and active.step in [MINION.Step.RETIRE,MINION.Step.STOMPED]:
			phase=4
			_clear_gate()
	elif phase==3:
		_cancel()

func _minion_finished(was_stomped: bool) -> void:
	active=null
	phase=0
	_clear_gate()
	call_finished.emit(was_stomped)
