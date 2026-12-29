extends CampaignBoss
## Las tres pruebas usan apoyos físicos. Los dibujos solo leen el estado.
const PAINT := preload("res://game/core/components/painted_fx.gd")
const STONE := preload("res://game/features/levels/biomes/mechanism_material.gd")
const LIGHT := Color("ffe6a4")
const INK := Color("292035df")
const FROST := Color("bde6f3")
const MIRRORS := [Vector2(350,338),Vector2(651,300)]
const SEAL := Vector2(518,192)
const SUN_LEDGE := Rect2(456,518,121,34)
const ICE_LEDGE := Rect2(403,509,164,40)
const ICE_REGION := Rect2(361,582,328,26)
const RIGHT_BANK := Rect2(689,582,184,26)
const LEFT_BANK := Rect2(194,582,167,26)
const ECHO_BEAT := 60.0 / 156.0
const ECHO_PADS := [310.0,522.0,723.0]
const NOTES := ["arco","rombo","estrella"]
const FIGURES := ["arch","diamond","star"]

var orientation: Array[int] = [0,0]
var ray := PackedVector2Array()
var sequence: Array[int] = []
var answered := 0
var slide := 0.0
var braked := false
var _last_ground := false
var _landed := false
var _hit := false
var _jumped := false
var _perched := false
var _last_note := -1
var _last_press := -1
var _press_time := 0.0
var _props: Dictionary[String,Texture2D] = {}


func prepare_arena(arena: CampaignBossStage) -> void:
	var names: Array
	match _art_id:
		"escaral":
			arena._add_platform(SUN_LEDGE,false)
			names = ["mirror","pedal"]
		"ventisquin":
			arena._add_platform(ICE_LEDGE,false)
			names = ["snow","flag"]
		"amatista":
			names = FIGURES
	for key in names:
		var path := "res://game/assets/textures/guardians/%s.png" % key
		if ResourceLoader.exists(path):
			_props[key] = load(path)
	process_physics_priority = -7


func _reset_arena() -> void:
	if _art_id == "ventisquin":
		position.x = 986
		actor.scale.x = 1
	if is_instance_valid(hero):
		hero.ice_rink_active = false
	orientation.fill(0)
	ray.clear()
	sequence.clear()
	answered = 0
	slide = 0
	braked = false
	_last_ground = false
	_hit = false
	_jumped = false
	_perched = false
	_last_note = -1
	_last_press = -1
	_press_time = 0


func _phase_start() -> void:
	secondary = phase == 2
	match _art_id:
		"escaral":
			orientation.fill(0)
			_sun_warning()
		"ventisquin":
			if phase == 1:
				_start_slide()
			else:
				actor.scale.x = 1
				_warn_move("gust","Resguárdate en la nieve de la derecha")
		"amatista":
			answered = 0
			sequence.clear()
			if phase == 1:
				_warn_move("pillars","Busca un hueco fuera de las tres columnas")
			else:
				focal_x = hero.position.x
				_warn_move("dive","Escapa de la sombra del picado")


func _warn_move(pattern: String, message: String) -> void:
	attack = pattern
	hint = message
	_hit = false
	_enter(State.WARNING)


func _retry_shot() -> void:
	focal_x = hero.position.x
	_warn_move("retry","Esquiva la marca y vuelve a lanzar")


func _step(delta: float) -> void:
	var ground := hero.is_on_floor()
	_landed = ground and not _last_ground
	_last_ground = ground
	_press_time = maxf(0,_press_time-delta)
	if _art_id == "ventisquin":
		hero.ice_rink_active = ground and ICE_REGION.has_point(hero.position) and not hero.celebrating
		if state == State.INTRO:
			actor.position.x = -740*smoothstep(0.0,2.8,elapsed)
	if state not in [State.WARNING,State.ATTACK]:
		return
	if attack == "retry":
		if state == State.WARNING and elapsed >= warning_seconds():
			_enter(State.ATTACK)
		if state == State.ATTACK:
			_damage()
			if elapsed >= 0.35:
				_solve()
		return
	match _art_id:
		"escaral": _solar_step(delta)
		"ventisquin": _ice_step(delta)
		"amatista": _echo_step()


func _sun_warning() -> void:
	_warn_move("strike","Aterriza sobre el pedal del sol" if phase == 1 else "Salta sobre ambos pedales para unir el sol")
	_trace()


func _trace() -> void:
	ray = PackedVector2Array([global_position+Vector2(-30,-74),MIRRORS[0]])
	if orientation[0] == 0:
		ray.append(Vector2(190,596))
	elif phase == 1:
		ray.append(SEAL)
	else:
		ray.append(MIRRORS[1])
		ray.append(SEAL if orientation[1] == 1 else Vector2(818,596))


func _on_ray() -> bool:
	var middle := hero.body_collision.global_position
	var shape := hero.body_collision.shape as CapsuleShape2D
	var extent := shape.height * 0.5 - shape.radius
	for i in range(1,ray.size()):
		var near := Geometry2D.get_closest_points_between_segments(middle-Vector2(0,extent),middle+Vector2(0,extent),ray[i-1],ray[i])
		if near[0].distance_to(near[1]) <= shape.radius+4.5:
			return true
	return false


func _solar_step(delta: float) -> void:
	if attack == "strike":
		if state == State.WARNING:
			if _landed and hero.position.y > 588:
				for i in phase:
					if absf(hero.position.x-MIRRORS[i].x) < 56:
						orientation[i] = 1-orientation[i]
						_press(i)
						_trace()
						elapsed = 0
						if orientation[i]:
							_success()
						else:
							_miss()
			if ray[-1] == SEAL:
				hint = "¡Alineado! Sal del recorrido del haz"
			elif phase == 2:
				hint = "Gira el espejo izquierdo" if orientation[0] == 0 else "Gira el espejo derecho"
			if elapsed >= warning_seconds()+1.4*assistance():
				_enter(State.ATTACK)
			return
		if not _hit and _on_ray():
			_take_hit()
		if elapsed >= 0.46:
			if ray[-1] != SEAL or _hit:
				_miss()
				_sun_warning()
			elif phase == 2:
				_solve()
			else:
				_success()
				_wave()
	else:
		if state == State.WARNING:
			if hero.is_on_floor() and hero.position.y < 530:
				_perched = true
				hint = "Salta desde la repisa cuando llegue la ráfaga"
			if elapsed >= warning_seconds()+1.2:
				_enter(State.ATTACK)
			return
		traveling_x -= delta*370
		_damage()
		if _perched and not hero.is_on_floor() and hero.velocity.y < 0:
			_jumped = true
		if traveling_x < 100:
			if _jumped and not _hit:
				_solve()
			else:
				_miss()
				_wave()


func _wave() -> void:
	traveling_x = 944
	_perched = false
	_jumped = false
	secondary = true
	_warn_move("wave","Sube de un salto a la repisa central")


func _start_slide() -> void:
	slide = 0
	braked = false
	_jumped = false
	_perched = false
	traveling_x = 246 if phase == 1 else 986
	actor.position.x = traveling_x-global_position.x
	actor.scale.x = -1 if phase == 1 else 1
	secondary = false
	_warn_move("slide","Cruza el hielo hacia la nieve derecha" if phase == 1 else "Toma impulso hacia la nieve izquierda")


func _ice_step(delta: float) -> void:
	var p := hero.position
	var direction := 1.0 if phase == 1 else -1.0
	var bank := RIGHT_BANK if phase == 1 else LEFT_BANK
	match attack:
		"gust":
			if state == State.WARNING and elapsed >= warning_seconds()+1:
				_enter(State.ATTACK)
			if state == State.ATTACK:
				_damage()
				if elapsed > 0.85:
					if _hit or not RIGHT_BANK.has_point(p):
						_miss()
						_phase_start()
					else:
						_success()
						_start_slide()
		"slide":
			if hero.ice_rink_active:
				if hero.velocity.x * direction > 100:
					slide += hero.velocity.x * direction * delta
				elif hero.velocity.x * direction < -35:
					slide = 0
			elif bank.has_point(p) and hero.is_on_floor() and slide > 118:
				hint = "Frena en la nieve" if phase == 1 else "Invierte el sentido sobre la nieve"
				if (phase == 1 and absf(hero.velocity.x) < 60) or (phase == 2 and hero.velocity.x > 10):
					braked = true
					_success()
					_warn_move("charge","¡Salta desde la nieve!" if phase == 1 else "¡Salta a la repisa central!")
			elif p.y > 585 and (p.x < 190 or p.x > 875):
				if slide > 0:
					_miss()
					slide = 0
				hint = "Frena en la nieve antes de la bandera"
				if (p.x < 190 and hero.velocity.x <= 0) or (p.x > 875 and hero.velocity.x >= 0):
					hero.velocity.x = 110 if p.x < 190 else -110
		"charge":
			if not hero.is_on_floor() and hero.velocity.y < 0 and not _jumped:
				_jumped = bank.grow(18).has_point(Vector2(p.x,600))
			if _jumped and hero.is_on_floor() and ICE_LEDGE.grow(6).has_point(p):
				_perched = true
			if state == State.WARNING:
				if elapsed >= warning_seconds():
					_enter(State.ATTACK)
				return
			traveling_x = move_toward(traveling_x,travel_end_x(),550*delta)
			actor.position.x = traveling_x-global_position.x
			_damage()
			if traveling_x == travel_end_x():
				if _jumped and not _hit and (phase == 1 or _perched):
					hero.ice_rink_active = false
					if phase == 2:
						position.x = traveling_x
					_solve()
				else:
					_miss()
					_warn_move("return","Repite la carrera desde la nieve opuesta")
		"return":
			traveling_x = move_toward(traveling_x,246 if phase == 1 else 986,delta*486)
			actor.position.x = traveling_x-global_position.x
			if elapsed > 1.6:
				_start_slide()


func travel_end_x() -> float:
	return 986 if phase == 1 else 246


func _echo_step() -> void:
	if attack == "answer":
		if not _landed or hero.position.y < 580:
			return
		for i in 3:
			if absf(ECHO_PADS[i]-hero.position.x) < 60:
				_press(i)
				if sequence[answered] == i:
					answered += 1
					_success()
					if answered == sequence.size():
						_solve()
						return
				else:
					_miss()
				hint = "Repite las figuras · %d de %d" % [answered+1,sequence.size()]
				if misses > 0:
					hint += " · " + NOTES[sequence[answered]]
		return
	if attack == "listen":
		var note := floori(elapsed/ECHO_BEAT)
		if note < sequence.size() and note != _last_note:
			_last_note = note
			cue_played.emit(FIGURES[sequence[note]])
		if elapsed >= sequence.size()*ECHO_BEAT+0.6:
			attack = "answer"
			hint = "Repite las figuras · 1 de %d" % sequence.size()
		return
	if state == State.WARNING:
		if elapsed >= warning_seconds()+0.45:
			_enter(State.ATTACK)
		return
	if attack == "dive":
		var t := smoothstep(0.0,0.62,elapsed)*(1.0-smoothstep(0.95,1.18,elapsed))
		actor.position = Vector2((focal_x-global_position.x)*t,-sin(PI*t)*166)
	_damage()
	if elapsed >= 1.18:
		actor.position = Vector2.ZERO
		if _hit:
			_miss()
			_phase_start()
			return
		_success()
		_last_note = -1
		sequence.assign([0,1] if phase == 1 else [2,0,1])
		_warn_move("listen","Recuerda las figuras de la bóveda")


func _press(index: int) -> void:
	_last_press = index
	_press_time = 0.36


func _take_hit() -> void:
	_hit = true
	hero.take_damage(Vector2(focal_x,600))


func _damage() -> void:
	if _hit:
		return
	var body := Rect2(hero.position-Vector2(16,83),Vector2(32,83))
	for area in attack_boxes():
		if area.intersects(body):
			_take_hit()
			return


func attack_boxes() -> Array[Rect2]:
	var result: Array[Rect2] = []
	if state not in [State.WARNING,State.ATTACK]:
		return result
	match attack:
		"wave": result.append(Rect2(traveling_x-34,558,68,42))
		"charge": result.append(Rect2(traveling_x-40,530,80,68))
		"gust": result.append(Rect2(54,474,618,126))
		"retry": result.append(Rect2(focal_x-64,489,128,111))
		"dive":
			if state == State.WARNING or (elapsed >= 0.57 and elapsed < 0.96):
				result.append(Rect2(focal_x-65,495,130,105))
		"pillars":
			for i in 3:
				if state == State.WARNING or floori(elapsed/ECHO_BEAT) == i:
					result.append(Rect2(ECHO_PADS[i]-56,455,112,145))
	return result


func _prop(key: String, at: Vector2, dimensions: Vector2, angle := 0.0, tint := Color.WHITE) -> void:
	if not _props.has(key):
		return
	draw_set_transform(to_local(at),angle)
	draw_texture_rect(_props[key],Rect2(-dimensions*0.5,dimensions),false,tint)
	draw_set_transform(Vector2.ZERO)


func _guide(from: Vector2, to: Vector2, color: Color, live := false) -> void:
	var a := to_local(from)
	var b := to_local(to)
	if live:
		draw_line(a,b,Color(color,0.24),22,true)
		draw_line(a,b,color,9,true)
		draw_line(a,b,Color.WHITE,3,true)
		return
	var unit := a.direction_to(b)
	for i in range(0,int(a.distance_to(b)),30):
		var p := a+unit*i
		var q := p+unit*minf(16,p.distance_to(b))
		draw_line(p,q,INK,6,true)
		draw_line(p,q,color,2.8,true)
		if i % 90 == 0:
			var u := q-unit*7
			draw_polyline(PackedVector2Array([u+unit.orthogonal()*6,q,u-unit.orthogonal()*6]),color,3,true)


func _draw() -> void:
	match _art_id:
		"escaral": _draw_sun()
		"ventisquin": _draw_track()
		"amatista": _draw_echo()
	if state not in [State.WARNING,State.ATTACK]:
		return
	for bounds in attack_boxes():
		var a := bounds.position
		var b := bounds.end
		if attack == "charge" or attack == "wave":
			if state == State.WARNING:
				_guide(Vector2(traveling_x,561),Vector2(travel_end_x() if attack == "charge" else 115.0,561),LIGHT)
			else:
				PAINT.stamp(self,PAINT.SHARDS if attack == "charge" else PAINT.FIRE,to_local(bounds.get_center()),74.0)
			continue
		draw_line(to_local(Vector2(a.x,b.y-5)),to_local(b-Vector2(0,5)),INK,10,true)
		draw_line(to_local(Vector2(a.x,b.y-5)),to_local(b-Vector2(0,5)),LIGHT,4,true)
		var count := ceili(bounds.size.x/90)
		for i in count:
			var x := lerpf(a.x,b.x,(i+0.5)/count)
			if state == State.WARNING:
				_guide(Vector2(x,b.y-12),Vector2(x,a.y),FROST if attack == "gust" else LIGHT)
			elif attack != "dive":
				PAINT.stamp(self,PAINT.SNOW if attack == "gust" else PAINT.SHARDS,
					to_local(Vector2(x,(a.y+b.y)*0.5)),bounds.size.y,_color)


func _draw_sun() -> void:
	var demo := state == State.INTRO and elapsed > 1.1
	for i in phase:
		var mirror: Vector2 = MIRRORS[i]
		var turned := orientation[i] > 0 or demo
		var press := (i == _last_press and _press_time > 0) or (demo and elapsed < 1.5)
		_prop("pedal",Vector2(mirror.x,593 if press else 585),Vector2(108,20 if press else 35))
		_prop("mirror",mirror+Vector2(0,18),Vector2(105,115),0.36 if turned else -0.36)
		var shift := 0.0 if reduced_motion else sin(elapsed*3)*16
		PAINT.stamp(self,PAINT.STAR,to_local(mirror+Vector2(shift,-4)),23)
		if misses >= 2 and not turned:
			PAINT.stamp(self,PAINT.RING,to_local(Vector2(mirror.x,577)),110)
	for i in 2:
		var lit := demo or (i < phase and orientation[i] == 1) or (phase == 1 and i == 1)
		STONE.prop(self,STONE.SCARAB,to_local(SEAL+Vector2((i*2-1)*(14 if lit else 42),0)),42,LIGHT if lit else Color("9396a4"))
	if state == State.INTRO:
		_guide(global_position+Vector2(-30,-74),MIRRORS[0],LIGHT)
		_guide(MIRRORS[0],SEAL if demo else Vector2(190,596),LIGHT)
	elif attack == "strike" and state in [State.WARNING,State.ATTACK,State.DEFEATED]:
		for i in range(1,ray.size()):
			_guide(ray[i-1],ray[i],LIGHT,state != State.WARNING)


func _draw_track() -> void:
	for bank in [LEFT_BANK,RIGHT_BANK]:
		var center: float = bank.get_center().x
		_prop("snow",Vector2(center,597),Vector2(195,44))
		_prop("flag",Vector2(center-64,554),Vector2(47,83))
	var rink := Rect2(to_local(Vector2(361,597)),Vector2(328,17))
	STONE.slab(self,rink,STONE.GLACIER,FROST)
	for i in 12:
		var pos := to_local(Vector2(385+i*25,598))
		draw_line(pos,pos+Vector2(-13,10),Color("589acb"),2,true)
	if state == State.INTRO or attack == "slide":
		var left := Vector2(258,558)
		var right := Vector2(771,558)
		_guide(left if phase == 1 else right,right if phase == 1 else left,FROST)
		if misses >= 2:
			PAINT.stamp(self,PAINT.RING,to_local(right if phase == 1 else left),92)
	if braked:
		PAINT.stamp(self,PAINT.SNOW,to_local(Vector2(755 if phase == 1 else 297,581)),96)


func _draw_echo() -> void:
	var intro := state == State.INTRO
	var current := floori(elapsed/ECHO_BEAT) if attack == "listen" else -1
	for i in 3:
		var pos := Vector2(ECHO_PADS[i],573)
		var pressed := _last_press == i and _press_time > 0
		var active := (intro and i == floori(elapsed)%3) or (current >= 0 and current < sequence.size() and sequence[current] == i)
		var pulse := 1.0 if active else sin(PI*_press_time/0.36) if pressed else 0.0
		var strength := pulse if not reduced_motion else 0.0
		STONE.slab(self,Rect2(to_local(pos+Vector2(-60,11+(6 if pressed else 0))),Vector2(120,18)),STONE.AMETHYST,Color("cc98e6"))
		if active or (misses >= 2 and attack == "answer" and answered < sequence.size() and sequence[answered] == i):
			PAINT.stamp(self,PAINT.RING,to_local(pos),96)
		_prop(FIGURES[i],pos-Vector2(0,16*strength if i == 0 else 0),
			Vector2.ONE*(44+14*strength if i == 2 else 44),0.7*strength if i == 1 else 0.0)
	for i in sequence.size():
		var point := Vector2(514+83*i,211)
		if i == answered or i == current:
			PAINT.stamp(self,PAINT.RING,to_local(point),78)
		_prop(FIGURES[sequence[i]],point,Vector2.ONE*53,0.0,Color.WHITE if i >= answered else Color("a3d8b8"))
		if i < answered:
			PAINT.stamp(self,PAINT.STAR,to_local(point+Vector2(18,18)),28)
