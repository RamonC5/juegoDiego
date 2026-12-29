extends CampaignBoss
## Las tres pruebas usan apoyos físicos. Los dibujos solo leen el estado.
const PAINT := preload("res://game/core/components/painted_fx.gd")
const STONE := preload("res://game/features/levels/biomes/mechanism_material.gd")
const GROUND := preload("res://game/features/bosses/early_guardian_ground.gd")
const ICE_ART := preload("res://game/features/levels/biomes/ice_surface_art.gd")
const LIGHT := Color("ffe6a4")
const INK := Color("292035df")
const FROST := Color("bde6f3")
const MIRRORS := [Vector2(350,338),Vector2(651,300)]
const SEAL := Vector2(518,192)
const SUN_LEDGE := Rect2(456,518,121,34)
const ICE_LEDGE := Rect2(403,509,164,40)
const ICE_REGION := Rect2(361,582,328,72)
const ECHO_REFUGES := [Rect2(390,494,61,24), Rect2(599,478,61,24)]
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
var terrain: GROUND
var _mirror_angles: Array[float] = [0.0,0.0]
var _echo_variant := 0
var _pillar_origin := 0


func prepare_arena(arena: CampaignStage) -> void:
	terrain = GROUND.new()
	terrain.configure(_art_id)
	arena.add_child(terrain)
	var names: Array
	match _art_id:
		"escaral":
			arena._add_platform(SUN_LEDGE,false)
			names = ["mirror","pedal"]
		"ventisquin":
			arena._add_platform(ICE_LEDGE,false)
			names = ["snow","flag"]
		"amatista":
			for refuge: Rect2 in ECHO_REFUGES:
				arena._add_platform(refuge,false)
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
	_mirror_angles.fill(0.0)
	_echo_variant = 0
	_pillar_origin = 0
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
				_pillar_origin = posmod(attempt-1,ECHO_PADS.size())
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


func actor_cue() -> String:
	# La cueva escucha y responde sin amagar un ataque inexistente.
	if _art_id == "amatista" and state == State.WARNING:
		if attack == "answer":
			return "idle"
		if attack == "listen":
			return "idle"
	return super.actor_cue()


func _ground_height(x: float) -> float:
	return terrain.surface(x).x if is_instance_valid(terrain) else 600.0


func _ice_actor_follow(x: float) -> void:
	actor.position = Vector2(x-global_position.x,_ground_height(x)-global_position.y)


func _step(delta: float) -> void:
	var ground := hero.is_on_floor()
	_landed = ground and not _last_ground
	_last_ground = ground
	_press_time = maxf(0,_press_time-delta)
	if _art_id == "escaral":
		for i in 2:
			var target := 1.0 if orientation[i] > 0 else 0.0
			_mirror_angles[i] = target if reduced_motion else move_toward(_mirror_angles[i],target,delta*3.25)
	elif _art_id == "ventisquin":
		var slope := terrain.surface(hero.position.x) if is_instance_valid(terrain) else Vector2(600,0)
		hero.ice_rink_active = ground and ICE_REGION.has_point(hero.position) \
			and absf(hero.position.y-slope.x) <= 8.0 and not hero.celebrating
		if hero.ice_rink_active and slope.y*hero.velocity.x > 0.0:
			# La gravedad sobre la pendiente añade impulso; no empuja al
			# jugador en el aire ni le roba el control en la nieve.
			var impulse := absf(slope.y)*hero.tuning.gravity*delta*0.68
			var speed := absf(hero.velocity.x)
			hero.velocity.x = signf(hero.velocity.x)*maxf(speed,minf(550.0,speed+impulse))
		if state == State.INTRO:
			_ice_actor_follow(global_position.x-740*smoothstep(0.0,2.8,elapsed))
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
	_ice_actor_follow(traveling_x)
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
			_ice_actor_follow(traveling_x)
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
			_ice_actor_follow(traveling_x)
			if elapsed > 1.6:
				_start_slide()


func travel_end_x() -> float:
	return 986 if phase == 1 else 315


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
		# Cambiar la frase al reintentar, sin azar por fotograma. El
		# primer intento enseña dos notas y la fase final añade una.
		var variants: Array = [[0,1],[1,2],[2,0],[1,0],[2,1],[0,2]] if phase == 1 else \
			[[2,0,1],[1,2,0],[0,2,1],[1,0,2],[2,1,0],[0,1,2]]
		_echo_variant = posmod(attempt-1 + (0 if phase == 1 or focal_x < 600.0 else 1),variants.size())
		sequence.assign(variants[_echo_variant])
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
	var shape := hero.body_collision.shape as CapsuleShape2D
	var middle := hero.body_collision.global_position
	var radius := shape.radius
	var extent := maxf(0.0,shape.height*0.5-radius)
	for area in attack_boxes():
		# Distancia mínima entre el segmento central de la cápsula
		# (agachada/erguida real) y el rectángulo del golpe.
		if _capsule_intersects_rect(middle,radius,extent,area):
			_take_hit()
			return


static func _capsule_intersects_rect(middle: Vector2, radius: float, extent: float, area: Rect2) -> bool:
	var dx := maxf(maxf(area.position.x-middle.x,middle.x-area.end.x),0.0)
	var dy := maxf(maxf(area.position.y-(middle.y+extent),(middle.y-extent)-area.end.y),0.0)
	return Vector2(dx,dy).length_squared() <= radius*radius


func attack_boxes() -> Array[Rect2]:
	var result: Array[Rect2] = []
	if state not in [State.WARNING,State.ATTACK]:
		return result
	match attack:
		"wave": result.append(Rect2(traveling_x-34,_ground_height(traveling_x)-42,68,42))
		"charge": result.append(Rect2(traveling_x-40,_ground_height(traveling_x)-70,80,68))
		"gust": result.append(Rect2(54,474,618,126))
		"retry": result.append(Rect2(focal_x-64,489,128,111))
		"dive":
			if state == State.WARNING or (elapsed >= 0.57 and elapsed < 0.96):
				result.append(Rect2(focal_x-65,495,130,105))
		"pillars":
			for i in 3:
				var pulse := floori(elapsed/ECHO_BEAT)
				if state == State.WARNING or (pulse < ECHO_PADS.size() and posmod(pulse+_pillar_origin,ECHO_PADS.size()) == i):
					result.append(Rect2(ECHO_PADS[i]-56,455,112,145))
	return result


func _prop(key: String, at: Vector2, dimensions: Vector2, angle := 0.0, tint := Color.WHITE) -> void:
	if not _props.has(key):
		return
	var source_size := _props[key].get_size()
	var fitted := source_size*minf(dimensions.x/source_size.x,dimensions.y/source_size.y)
	draw_set_transform(to_local(at),angle)
	draw_texture_rect(_props[key],Rect2(-fitted*0.5,fitted),false,tint)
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
				var exit_x := travel_end_x() if attack == "charge" else 115.0
				_guide_surface(traveling_x,exit_x,LIGHT)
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
		_draw_mirror_assembly(i,1.0 if demo else _mirror_angles[i],press)
		_draw_pedal(mirror.x,press)
		# La incidencia es el punto exacto en que los segmentos del haz
		# encuentran la superficie: nunca una chispa que flote junto a ella.
		PAINT.stamp(self,PAINT.STAR,to_local(mirror),15.0 if reduced_motion else 15.0+2.0*sin(elapsed*3))
		if misses >= 2 and not turned:
			PAINT.stamp(self,PAINT.RING,to_local(Vector2(mirror.x,577)),110)
	_draw_solar_seal()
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
		_prop("flag",Vector2(center-64,568),Vector2(66,64))
	# El cuerpo físico de hielo pinta el valle; las orillas de nieve
	# tienen borde firme y las marcas de frenado siguen el apoyo real.
	for bank in [LEFT_BANK,RIGHT_BANK]:
		ICE_ART.powder(self,Rect2(to_local(Vector2(bank.position.x,600)),Vector2(bank.size.x,23)))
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
		# El resonador se empotra en su losa enrasada. La proyección
		# superior de cada figura indica el eco, no una plataforma.
		STONE.slab(self,Rect2(to_local(pos+Vector2(-60,27+(3 if pressed else 0))),Vector2(120,18)),STONE.AMETHYST,Color("cc98e6"))
		STONE.slab(self,Rect2(to_local(pos+Vector2(-13,15)),Vector2(26,12)),STONE.IRON,Color("b89bcd"))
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


func _mirror_rotation(index: int, turned: bool) -> float:
	var middle: Vector2 = MIRRORS[index]
	var origin: Vector2 = global_position+Vector2(-30,-74) if index == 0 else MIRRORS[0]
	var destination: Vector2
	if index == 0:
		destination = (SEAL if phase == 1 else MIRRORS[1]) if turned else Vector2(190,596)
	else:
		destination = SEAL if turned else Vector2(818,596)
	# El eje del disco biseca físicamente los rayos incidente/reflejado.
	# La elipse pintada se inclinaba 0,59 radianes en su origen.
	var normal := ((middle-origin).normalized()-(destination-middle).normalized()).normalized()
	return fposmod(normal.orthogonal().angle()-0.59+PI*0.5,PI)-PI*0.5


func _guide_surface(x0: float, x1: float, color: Color) -> void:
	var segments := maxi(1,ceili(absf(x1-x0)/58.0))
	for i in segments:
		var a := lerpf(x0,x1,float(i)/segments)
		var b := lerpf(x0,x1,float(i+1)/segments)
		_guide(Vector2(a,_ground_height(a)-39.0),Vector2(b,_ground_height(b)-39.0),color)


func _draw_mirror_assembly(index: int, turn: float, pressed: bool) -> void:
	var mirror: Vector2 = MIRRORS[index]
	# El pilar detrás del recorrido une el espejo con el pedal. El eje
	# jamás gira con la peana; un contrapeso sube al abatir el pedal.
	var x := mirror.x
	var trunnion := mirror + Vector2(0,39)
	var foot := Vector2(x,595)
	var stone_top := trunnion.y+11.0
	# Sillares pequeños mantienen la escala de la piedra del templo.
	# Cada junta está pintada en el pilar, no es un travesaño pisable.
	var rows := maxi(1,ceili((foot.y-stone_top)/32.0))
	for row in rows:
		var t0 := float(row)/rows
		var t1 := float(row+1)/rows
		var ya := lerpf(stone_top,foot.y,t0)
		var yb := lerpf(stone_top,foot.y,t1)
		var wa := lerpf(18.0,28.0,t0)
		var wb := lerpf(18.0,28.0,t1)
		var bounds := Rect2(to_local(Vector2(x-wb,ya)),Vector2(2*wb,yb-ya))
		var block := PackedVector2Array([to_local(Vector2(x-wa,ya)),to_local(Vector2(x+wa,ya)),
			to_local(Vector2(x+wb,yb)),to_local(Vector2(x-wb,yb))])
		STONE.sandstone(self,block,bounds,0.13+float(row%3)*0.14,Color("e1c4a2"),Color("9c7d57"))
		draw_line(to_local(Vector2(x-wb+1,yb-1)),to_local(Vector2(x+wb-1,yb-1)),Color("6d4b37"),1.7,true)
	STONE.slab(self,Rect2(to_local(Vector2(x-24,stone_top)),Vector2(48,17)),STONE.BRONZE,Color("cdb19b"))
	STONE.slab(self,Rect2(to_local(foot-Vector2(34,12)),Vector2(68,12)),STONE.BRONZE,Color("a68d76"))
	var weight := Vector2(x+34,foot.y-65-43*turn-8*float(pressed))
	var pulley := trunnion+Vector2(29,13)
	# Cable en tensión y peso con materiales ya pintados por bioma.
	draw_line(to_local(pulley),to_local(weight),Color("3c2829"),5.5,true)
	draw_line(to_local(pulley),to_local(weight),Color("dfbc87"),2.1,true)
	STONE.prop(self,STONE.PULLEY,to_local(pulley),28,Color("c4ae8c"))
	STONE.prop(self,STONE.WEIGHT,to_local(weight+Vector2(0,12)),36,Color("cabb9d"))
	STONE.slab(self,Rect2(to_local(mirror+Vector2(-10,6)),Vector2(20,37)),STONE.BRONZE,Color("e1c18b"))
	if _props.has("mirror"):
		# Solo la cara pintada rota sobre su fulcro, con el centro
		# óptico exactamente en el punto de incidencia de _trace.
		draw_set_transform(to_local(mirror),lerp_angle(_mirror_rotation(index,false),_mirror_rotation(index,true),turn))
		draw_texture_rect_region(_props["mirror"],Rect2(-53,-47,106,108),Rect2(0,0,215,217))
		draw_set_transform(Vector2.ZERO)
	STONE.rivet(self,to_local(trunnion),7,Color("ad824d"))


func _draw_pedal(x: float, pressed: bool) -> void:
	# La placa está enrasada con el suelo y baja dentro de su bastidor.
	# El emblema pintado conserva la perspectiva original; no se aplasta
	# la ilustración del mecanismo para fingir una superficie.
	var tread := to_local(Vector2(x-53.0,600.0+3.0*float(pressed)))
	STONE.slab(self,Rect2(tread,Vector2(106.0,12.0)),STONE.BRONZE,Color("d4bb93"))
	draw_line(tread,tread+Vector2(106,0),Color("ffefbf"),2.4,true)
	_prop("pedal",Vector2(x,570),Vector2(56,48),0.0,Color("f1d7b6"))
	for corner in [-45.0,45.0]:
		STONE.rivet(self,to_local(Vector2(x+corner,609)),3.0,Color("b19a79"))


func _draw_solar_seal() -> void:
	# El sello es una placa ritual fijada al dintel del patio por tirantes.
	# Sus dos mitades comparten el eje al que llega el haz físico.
	var at := to_local(SEAL)
	for side in [-1.0,1.0]:
		var pin := at+Vector2(side*53,-24)
		draw_line(pin,pin-Vector2(0,60),Color("5c4436"),8.0,true)
		draw_line(pin+Vector2(-1,0),pin+Vector2(-1,-60),Color("d3bd8f"),2.2,true)
	var panel := Rect2(at-Vector2(72,28),Vector2(144,56))
	STONE.slab(self,panel,STONE.BRONZE,Color("876e50"))
	STONE.slab(self,panel.grow(-6),STONE.IRON,Color("b49a7e"))
	for x in [-62.0,62.0]:
		for y in [-18.0,18.0]:
			STONE.rivet(self,at+Vector2(x,y),3.0,Color("c49f63"))
