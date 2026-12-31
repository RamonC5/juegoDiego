extends CampaignBoss
## Tres problemas espaciales, no recetas: esquivar la salida, saltar la carga o devolver el eco.
## El relieve y las plataformas de la remasterización son colisiones reales, no decorado.
const PAINT := preload("res://game/core/components/painted_fx.gd")
const STONE := preload("res://game/features/levels/biomes/mechanism_material.gd")
const GROUND := preload("res://game/features/bosses/early_guardian_ground.gd")
const ROUTES := preload("res://game/features/bosses/early_guardian_routes.gd")
const MIRRORS := [Vector2(350,338),Vector2(651,300)]
const SEAL := Vector2(518,192)
const SUN_LEDGE := Rect2(456,518,121,34)
const ICE_LEDGE := Rect2(403,509,164,40)
const ICE_REGION := Rect2(361,582,328,72)
const ECHO_REFUGES := [Rect2(390,494,61,24), Rect2(599,478,61,24)]
const ECHO_PADS := [310.0,522.0,723.0]

var _hit := false
var _props: Dictionary[String,Texture2D] = {}
var terrain: GROUND
var routes: ROUTES
var _mirror_angles: Array[float] = [0.0,0.0]


func prepare_arena(arena: CampaignStage) -> void:
	terrain = GROUND.new()
	terrain.configure(_art_id)
	arena.add_child(terrain)
	routes = ROUTES.new()
	routes.configure(_art_id,terrain)
	arena.add_child(routes)
	routes.select_grade(adventure_tier)
	var names: Array
	match _art_id:
		"escaral":
			arena._add_platform(SUN_LEDGE,false)
			names = ["mirror","pedal"]
		"ventisquin":
			arena._add_platform(ICE_LEDGE,false)
			names = ["flag"]
		"amatista":
			for refuge: Rect2 in ECHO_REFUGES:
				arena._add_platform(refuge,false)
			names = ["diamond"]
	for key in names:
		var path := "res://game/assets/textures/guardians/%s.png" % key
		if ResourceLoader.exists(path):
			_props[key] = load(path)
	process_physics_priority = -7
	var overlay := preload("res://game/features/bosses/early_guardian_overlay.gd").new()
	overlay.boss = self
	add_child(overlay)


const ICE_LEFT := GROUND.ICE_LEFT
const ICE_RIGHT := GROUND.ICE_RIGHT
const ECHO_STOP := 272.0
var _turn := 0
var _age := 0.0
var _from_x := 986.0
var _goal_x := 986.0
var _gem := Vector2.ZERO
var _cast_origin := Vector2.ZERO
var _returning := false
var _echo_returned_by_hero := false
var _previous_feet := Vector2.ZERO
var _landing_age := -1.0
var _crash_time := 0.0
var _variant := 0
var _passes_left := 0
var _pass_index := 0
var _echo_stop := ECHO_STOP


func _reset_arena() -> void:
	if is_instance_valid(routes):
		routes.reset()
		routes.select_grade(adventure_tier)
	global_position = Vector2(986,600)
	actor.position = Vector2.ZERO
	actor.rotation = 0.0
	actor.scale = Vector2.ONE
	actor.show()
	if is_instance_valid(hero):
		hero.ice_rink_active = false
	_mirror_angles.fill(0.0)
	_age = 0.0
	_turn = 0
	_variant = 0
	_crash_time = 0.0
	_hit = false
	_returning = false
	_gem = Vector2.ZERO


func _phase_start() -> void:
	_turn += 1
	_pass_index = 0
	# La primera oportunidad enseña sin cadenas. Las siguientes añaden acciones visibles,
	# no segundos inmóviles; los reintentos difíciles vuelven a una sola pasada.
	_passes_left = 0 if _turn == 1 else (1 if adventure_tier==1 or _turn<=3 else 2)
	if attempt >= 3 or misses >= 2:
		_passes_left = 0
	_begin_pass()


func _begin_pass() -> void:
	routes.begin(_turn,_pass_index,adventure_tier,attempt>1 or misses>=2)
	_variant = mini(adventure_tier-1, posmod(_turn-1, adventure_tier))
	_age = 0.0
	_crash_time = 0.0
	_hit = false
	_returning = false
	_echo_returned_by_hero = false
	_previous_feet = hero.global_position
	actor.rotation = 0.0
	actor.show()
	_from_x = global_position.x
	secondary = _variant > 0
	match _art_id:
		"escaral":
			attack = "strike" if _variant != 2 else "wave"
			# Se fija la duna antes del aviso. Nunca sigue los cambios de sentido.
			focal_x = clampf(hero.global_position.x,280.0,1000.0)
			# No sepultar al jefe bajo la repisa, que es refugio de verdad.
			if focal_x >= SUN_LEDGE.position.x-66.0 and focal_x <= SUN_LEDGE.end.x+66.0:
				focal_x = SUN_LEDGE.position.x-76.0 if focal_x<SUN_LEDGE.get_center().x else SUN_LEDGE.end.x+76.0
			focal_x = routes.sand_emergence(focal_x)
			_goal_x = focal_x
			actor.scale.x = 1.0 if focal_x <= global_position.x else -1.0
			hint = "Apártate de la duna que se mueve. Cuando asome, salta sobre el caparazón o lanza."
		"ventisquin":
			attack = "charge" if _variant!=2 else "slide"
			_goal_x = ICE_LEFT if _from_x > (ICE_LEFT+ICE_RIGHT)/2.0 else ICE_RIGHT
			focal_x = _goal_x
			actor.scale.x = 1.0 if _goal_x < _from_x else -1.0
			hint = "Salta al patinador o deja que pase por debajo. Se atasca en el banco de nieve."
		"amatista":
			attack = "pillars"
			_echo_stop = ECHO_STOP if _pass_index%2==0 else 1090.0
			_goal_x = clampf(hero.global_position.x+245.0,702.0,964.0) if _pass_index%2==0 else clampf(hero.global_position.x-130.0,575.0,795.0)
			if routes.crystal_landing()>0.0: _goal_x = routes.crystal_landing()
			actor.scale.x = 1.0 if _echo_stop < _goal_x else -1.0
			_landing_age = -1.0
			_gem = global_position + Vector2(-18.0,-78.0)
			focal_x = _echo_stop
			hint = "Salta sobre el eco o deja que rebote en la geoda. Cuando vuelva, Amatista bajará."
	_enter(State.WARNING)


func _retry_shot() -> void:
	# La siguiente oportunidad no aumenta ni encadena rondas por haber fallado.
	_pass_index = 0
	_passes_left = 0
	_begin_pass()


func _ground_height(x: float) -> float:
	return terrain.surface(x).x if is_instance_valid(terrain) else 600.0


func _surface_follow(x: float, lift: float=0.0) -> void:
	global_position = Vector2(x, _ground_height(x)-lift)
	traveling_x = x


func travel_end_x() -> float:
	return _goal_x


func _step(delta: float) -> void:
	if is_instance_valid(routes):
		routes.update_surface(delta,state,elapsed/warning_seconds(),hero,_gem,not _returning,reduced_motion)
	_crash_time = maxf(0.0,_crash_time-delta)
	if _art_id == "ventisquin":
		_ice_floor(delta)
	if state in [State.WAITING,State.INTRO]:
		return
	if state == State.DEFEATED:
		# La última voltereta/derrumbe/giro es una pose escénica sin caja de daño.
		var tumble := sin(PI*clampf(elapsed/0.85,0,1))
		if not reduced_motion:
			match _art_id:
				"escaral": actor.rotation = -0.22*tumble
				"ventisquin": actor.rotation = 0.25*tumble
				"amatista": actor.rotation = -0.18*tumble
		return
	if state == State.HURT:
		if not reduced_motion:
			actor.rotation = sin(PI*clampf(elapsed/0.32,0,1))*0.09*actor.scale.x
		return
	if state == State.OPEN:
		return
	if state == State.WARNING:
		_warn_pose()
		if elapsed >= warning_seconds():
			_age = 0.0
			_cast_origin = _gem
			_enter(State.ATTACK)
		return
	if state != State.ATTACK:
		return
	var last_age := _age
	_age += delta / maxf(1.0,assistance())
	match _art_id:
		"escaral": _sand_step()
		"ventisquin": _skate_step()
		"amatista": _echo_step(_age-last_age)
	_previous_feet = hero.global_position


func _warn_pose() -> void:
	var p := smoothstep(0.0,warning_seconds(),elapsed)
	match _art_id:
		"escaral":
			_mirror_angles[0] = p if focal_x<530 else 0.0
			_mirror_angles[1] = p if focal_x>=530 else 0.0
		"ventisquin":
			if not reduced_motion:
				actor.rotation = 0.09*p*signf(_goal_x-_from_x)
		"amatista":
			_surface_follow(lerpf(_from_x,_goal_x,p),52.0*p)
			_gem = global_position + Vector2(-28.0*actor.scale.x,-83)


func _burrow_seconds() -> float:
	return (1.28 if _variant < 2 else 1.52)+[0.35,0.46,0.60][adventure_tier-1]


func _sand_step() -> void:
	# 1: escarba; 2: una joroba viaja bajo la capa de arena; 3: brota y se hunde.
	var burrow_time := _burrow_seconds()
	var erupt_time := 1.46 if _variant == 1 else 1.18
	var after := _age-burrow_time
	if _age < 0.30:
		actor.visible = _age <= 0.24
		actor.position.y = smoothstep(0,0.28,_age)*34.0
	elif after < 0.0:
		actor.hide()
		var track := smoothstep(0.28,burrow_time,_age)
		var behind := minf(110.0,1005.0-_from_x) if _goal_x < 640.0 else -minf(110.0,_from_x-205.0)
		# Incluso si vuelve a la misma duna se ve el rodeo subterráneo antes de salir.
		_surface_follow(lerpf(_from_x,_goal_x,track)+behind*sin(PI*track))
	else:
		actor.show()
		var t := clampf(after/erupt_time,0.0,1.0)
		actor.position.y = 32.0*(1.0-smoothstep(0.0,0.15,t))
		_surface_follow(_goal_x,sin(PI*t)*(110.0 if _variant==1 else 68.0))
		if not reduced_motion:
			actor.rotation = -0.17*sin(TAU*t)*actor.scale.x
		_damage()
		if t >= 1.0:
			_finish_pass()


func _ice_floor(delta: float) -> void:
	var slope := terrain.surface(hero.position.x) if is_instance_valid(terrain) else Vector2(600,0)
	hero.ice_rink_active = hero.is_on_floor() and ICE_REGION.has_point(hero.position) \
		and absf(hero.position.y-slope.x) <= 8.0 and not routes.snow_grip(hero.position.x) and not hero.celebrating
	if hero.ice_rink_active and slope.y*hero.velocity.x > 0.0:
		var impulse := absf(slope.y)*hero.tuning.gravity*delta*0.68
		var speed := absf(hero.velocity.x)
		hero.velocity.x = signf(hero.velocity.x)*maxf(speed,minf(550.0,speed+impulse))


func _skate_step() -> void:
	var ride := absf(_goal_x-_from_x)/(215.0+float(_variant)*31.0)
	var t := clampf(_age/ride,0.0,1.0)
	# Patina con inercia y entra deprisa en el montón. El último tramo no se frena visualmente antes del choque.
	var x := lerpf(_from_x,_goal_x,0.24*t*t+0.76*t)
	if _variant == 1:
		# Pequeño bote sobre la cubeta, anunciado por el gesto de los patines.
		_surface_follow(x,22.0*sin(PI*t))
	else:
		_surface_follow(x)
	if not reduced_motion:
		actor.rotation = (0.055+sin(PI*t)*0.065)*signf(_goal_x-_from_x)
	_damage()
	if t >= 1.0:
		_finish_pass()


func _echo_step(dt: float) -> void:
	# Una sola geoda móvil, con sombra sobre el relieve. El eco reflejado pierde el daño a Diego.
	if _landing_age >= 0.0:
		_landing_age += dt
		var amount := clampf(_landing_age/0.46,0.0,1.0)
		_surface_follow(_goal_x,52.0*(1.0-amount*amount))
		if not reduced_motion:
			actor.rotation = sin(PI*amount)*0.20
		if amount >= 1.0:
			_finish_pass()
		return
	var speed := 232.0+float(_variant)*31.0
	var last_gem := _gem
	var x := move_toward(_gem.x,_goal_x if _returning else _echo_stop,dt*speed*(1.60 if _returning else 1.0))
	var arc := absf(sin(PI*(x-_echo_stop)/225.0))
	var track_y := _ground_height(x)-24.0-arc*(39.0 if _variant==0 else 62.0)
	var release := smoothstep(0.0,0.44,_age)
	_gem = Vector2(x,lerpf(_cast_origin.y-16.0*sin(PI*release),track_y,release))
	if not _returning:
		var top := _gem.y-14.0
		var last_top := last_gem.y-14.0
		if hero.velocity.y > 36.0 and not hero.is_on_floor() \
				and absf(hero.global_position.x-x) < 33.0 \
				and _previous_feet.y <= last_top+8.0 and hero.global_position.y >= top-3.0:
			_returning = true
			_echo_returned_by_hero = true
			hero.velocity.y = -hero.tuning.stomp_bounce
			cue_played.emit("success")
		else:
			_damage()
		if absf(x-_echo_stop) <= 0.1 and not _returning:
			_returning = true
			cue_played.emit("diamond")
	if _returning and absf(x-_goal_x)<=0.1:
		# El rebote físico llega al emisor y lo baja al suelo; esperar no le resta vida.
		attack = "dive"
		_landing_age = 0.0
		cue_played.emit("diamond")


func _finish_pass() -> void:
	if _passes_left <= 0 or (_art_id=="amatista" and _echo_returned_by_hero):
		_grounded_open(_goal_x)
		return
	_passes_left -= 1
	_pass_index += 1
	_surface_follow(_goal_x)
	actor.position = Vector2.ZERO
	# Un aviso entero antes de invertir la dirección o elegir otra duna.
	_begin_pass()


func _grounded_open(x: float) -> void:
	_surface_follow(x)
	actor.show()
	actor.position = Vector2.ZERO
	actor.rotation = 0.0
	_crash_time = 0.55
	_solve()
	if _art_id == "escaral" and state == State.OPEN:
		actor.position.y = 12.0
		_try_vulnerable_contact()


func _damage() -> void:
	if _hit or not is_instance_valid(hero.body_collision):
		return
	var shape := hero.body_collision.shape as CapsuleShape2D
	if shape == null:
		return
	var middle := hero.body_collision.global_position
	for area in attack_boxes():
		if _capsule_intersects_rect(middle,shape.radius,maxf(shape.height*0.5-shape.radius,0.0),area):
			_hit = true
			hero.take_damage(global_position)
			return


static func _capsule_intersects_rect(middle: Vector2, radius: float, extent: float, area: Rect2) -> bool:
	var dx := maxf(maxf(area.position.x-middle.x,middle.x-area.end.x),0.0)
	var dy := maxf(maxf(area.position.y-(middle.y+extent),(middle.y-extent)-area.end.y),0.0)
	return Vector2(dx,dy).length_squared() <= radius*radius


func attack_boxes() -> Array[Rect2]:
	var result: Array[Rect2] = []
	if state != State.ATTACK:
		return result
	match _art_id:
		"escaral":
			var start := _burrow_seconds()
			if _age >= start+0.06 and _age < start+(1.28 if _variant==1 else 1.01):
				result.append(Rect2(global_position+Vector2(-38,-73),Vector2(76,67)))
		"ventisquin": result.append(Rect2(global_position+Vector2(-42,-76),Vector2(84,74)))
		"amatista":
			if not _returning:
				result.append(Rect2(_gem-Vector2(13,13),Vector2(26,26)))
	return result


func _prop(key: String, at: Vector2, dimensions: Vector2, angle := 0.0, tint := Color.WHITE) -> void:
	if not _props.has(key):
		return
	var source_size := _props[key].get_size()
	var fitted := source_size*minf(dimensions.x/source_size.x,dimensions.y/source_size.y)
	draw_set_transform(to_local(at),angle)
	draw_texture_rect(_props[key],Rect2(-fitted*0.5,fitted),false,tint)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	if not is_inside_tree() or _art_id.is_empty():
		return
	match _art_id:
		"escaral":
			_draw_solar_seal()
			for i in MIRRORS.size():
				_draw_mirror_assembly(i, _mirror_angles[i], false)
				_draw_pedal(MIRRORS[i].x,false)
			if state in [State.WARNING, State.ATTACK]:
				# El espejo señala la salida fija de la madriguera. La luz no quema.
				var mirror: Vector2 = MIRRORS[0 if focal_x < 530 else 1]
				var spot := Vector2(focal_x, _ground_height(focal_x)-4.0)
				draw_line(to_local(SEAL),to_local(mirror),Color(1.0,0.82,0.46,0.24),3.0,true)
				draw_line(to_local(mirror),to_local(spot),Color(1.0,0.83,0.47,0.32),3.0,true)
				PAINT.stamp(self,PAINT.DUST,to_local(spot),88.0+12.0*sin(minf(_age,1.0)*PI))
		"ventisquin":
			for x in [ICE_LEFT-36,ICE_RIGHT+36]:
				_prop("flag",Vector2(x,542),Vector2(55,74))
			if state == State.WARNING:
				for i in 4:
					var x := lerpf(_from_x,_goal_x,(float(i)+1.0)/5.0)
					var angle := 0.0 if _goal_x>_from_x else PI
					draw_set_transform(to_local(Vector2(x,_ground_height(x)-8)),angle)
					PAINT.stamp(self,PAINT.DASH,Vector2.ZERO,39,Color(0.82,0.95,1.0,0.75))
					draw_set_transform(Vector2.ZERO)
		"amatista":
			for i in ECHO_PADS.size():
				var x: float = ECHO_PADS[i]
				STONE.resonance(self,to_local(Vector2(x,_ground_height(x)+2)),i,Color("d9b8ff"),16.0,
						state==State.ATTACK and absf(_gem.x-x)<74.0, false)
			# Amortiguador fijo: la gema dibujada en este engaste es la que devuelve el eco.
			for stop in [ECHO_STOP,1090.0]:
				var anvil := Vector2(stop,_ground_height(stop))
				STONE.prop(self,STONE.QUARTZ,to_local(anvil-Vector2(0,20)),74.0)
			if state == State.WARNING or (state==State.ATTACK and attack!="dive"):
				var cell := 1 if _returning else 0
				_prop("diamond",_gem,Vector2.ONE*56.0,_age*(2.0 if not reduced_motion else 0.0))
				PAINT.stamp(self,PAINT.SPARKS,to_local(_gem+Vector2((-13 if cell else 13)*actor.scale.x,-3)),29.0,Color("b8f1ff"))


func _mirror_rotation(index: int, turned: bool) -> float:
	var middle: Vector2 = MIRRORS[index]
	var origin: Vector2 = SEAL
	var destination := Vector2(focal_x,_ground_height(focal_x)-4.0) if turned else Vector2(190.0 if index==0 else 818.0,596.0)
	# El eje del disco biseca físicamente los rayos incidente/reflejado.
	# La elipse pintada se inclinaba 0,59 radianes en su origen.
	var normal := ((middle-origin).normalized()-(destination-middle).normalized()).normalized()
	return fposmod(normal.orthogonal().angle()-0.59+PI*0.5,PI)-PI*0.5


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
	# El estandarte solar descansa en puntales que llegan hasta las columnas de espejo.
	var at := to_local(SEAL)
	for i in MIRRORS.size():
		var foot := to_local(MIRRORS[i]+Vector2(0,39))
		var pin := at+Vector2(-56.0 if i==0 else 56.0,22.0)
		draw_line(foot,pin,Color("674a3a"),8.0,true)
		draw_line(foot-Vector2(1,1),pin-Vector2(1,1),Color("cbaa7d"),2.5,true)
		STONE.rivet(self,pin,5.0,Color("dbba83"))
	var panel := Rect2(at-Vector2(72,28),Vector2(144,56))
	STONE.slab(self,panel,STONE.BRONZE,Color("876e50"))
	STONE.slab(self,panel.grow(-6),STONE.IRON,Color("b49a7e"))
	STONE.prop(self,STONE.SCARAB,at,52.0)
	for side in [-1,1]:
		for i in 2:
			var d := Vector2(side*(30+i*12),0)
			draw_line(at+d-Vector2(2,0),at+d+Vector2(2,0),Color("e1c18a"),2.0)
	for x in [-62.0,62.0]:
		for y in [-18.0,18.0]:
			STONE.rivet(self,at+Vector2(x,y),3.0,Color("c49f63"))
