extends Node2D
## Una caída por aproximación: la edad del nivel no decide si golpea.
## El mismo hielo que se ve caer ocupa el volumen de impacto; los restos
## se apagan o quedan apoyados en la pista como rampa física.
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const WARNING_TIME := 0.62
const DECISION_VARIANT := 2
const DECISION_SNOW := Rect2(-290.0, 0.0, 150.0, 12.0)
const QUICK_PASS_SPEED := 278.0
const DROP_TIME := 0.39
const IMPACT_TIME := 0.42
const RESET_DISTANCE := 790.0
const FALL_HEIGHT := 280.0
const LENGTH := 104.0
const UPPER_RUN := Rect2(121.0, -117.0, 208.0, 22.0)
const RAMP := [Vector2(-87, 0), Vector2(-33, -10), Vector2(17, -34), Vector2(42, -26), Vector2(85, 0)]
enum State {HANGING, WARNING, FALLING, IMPACT, REST}

var stage: ForestStage
var keep_ramp := false
var lead := 0.32
var variant := 0
var state := State.HANGING
var elapsed := 0.0
var _root: StaticBody2D
var _struck := false
var _debris_live := false
var _is_briefing := false
var _rider: DiegoPlayer
var _debris_briefed := false
var _decision_briefed := false
var _vaulted_from_ramp := false


func configure(target: ForestStage, at: float, ramp: bool, number: int) -> void:
	stage = target
	position = Vector2(at, 600.0)
	keep_ramp = ramp
	variant = number
	_is_briefing = number == 0
	lead = 0.36 if _is_briefing else (0.33 if number % 2 == 0 else 0.31)


func _ready() -> void:
	z_index = 1
	process_physics_priority = -4
	if keep_ramp:
		_root = StaticBody2D.new()
		_root.name = "RestosDeHielo"
		_root.collision_layer = 0
		_root.collision_mask = 0
		add_child(_root)
		for index in range(RAMP.size() - 1):
			var segment := SegmentShape2D.new()
			segment.a = RAMP[index]
			segment.b = RAMP[index + 1]
			var edge := CollisionShape2D.new()
			edge.shape = segment
			edge.one_way_collision = true
			edge.one_way_collision_margin = 8.0
			_root.add_child(edge)
		if variant == 0:
			# El balcón es un estrato natural pegado al lado de salida.
			# No convierte el desvío en requisito: la pista pasa debajo.
			var balcony := StaticBody2D.new()
			balcony.name = "BalconNatural"
			balcony.collision_layer = 1
			balcony.collision_mask = 0
			add_child(balcony)
			var shape := RectangleShape2D.new()
			shape.size = UPPER_RUN.size
			var slab := CollisionShape2D.new()
			slab.shape = shape
			slab.position = UPPER_RUN.get_center()
			slab.one_way_collision = true
			balcony.add_child(slab)
	stage.biome_respawned.connect(reset_for_respawn)
	queue_redraw()


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or hero.celebrating:
		return
	if keep_ramp and _rider != hero:
		_rider = hero
		hero.jumped.connect(_on_ramp_jump)
	var feet := to_local(hero.global_position)
	var distance := absf(feet.x)
	if _vaulted_from_ramp and hero.is_on_floor():
		if variant == 0 and feet.x >= UPPER_RUN.position.x and feet.x <= UPPER_RUN.end.x \
				and absf(feet.y - UPPER_RUN.position.y) <= 7.0:
			var mastery := stage.get_node_or_null("Dominio")
			if mastery != null:
				mastery.call("mark_segment", &"balcon_tras_desprendimiento")
		# El mismo fotograma del salto conserva is_on_floor hasta mover el cuerpo.
		if absf(feet.x) > 85.0:
			_vaulted_from_ramp = false
	if distance > RESET_DISTANCE:
		if state != State.HANGING:
			_reset()
		return
	if state == State.HANGING:
		if variant == DECISION_VARIANT and feet.x < 0.0 and absf(feet.y) <= 70.0:
			_offer_decision(hero, feet)
			return
		var approach := -signf(feet.x) * hero.velocity.x
		var reference := hero.tuning.run_speed if hero.controls.automatic_run or hero.controls.held(&"run") else hero.tuning.walk_speed
		var desired := lerpf(128.0, reference * 1.08, absf(hero.controls.horizontal()))
		var travel := maxf(approach, desired)
		# Anticipar el sprint que acaba de iniciar: usar solo la velocidad
		# instantánea acortaba el aviso cuando aún se estaba acelerando.
		var horizon := minf(595.0, travel * (WARNING_TIME + DROP_TIME) + maxf(103.0, travel * lead))
		if approach > 83.0 and absf(feet.y) < 198.0 and distance > 205.0 and distance < horizon:
			_transition(State.WARNING)
			if _is_briefing:
				_is_briefing = false
				stage.hint_requested.emit("La gruta de carámbanos · Mira la sombra. Cuando el hielo toque el suelo, salta por encima de las esquirlas.")
		return
	if state == State.WARNING and not _impact_visible():
		return
	if state == State.REST:
		if keep_ramp and not _debris_live and (absf(feet.x) > 109.0 or feet.y < -41.0):
			_debris_live = true
			_root.set_deferred("collision_layer", 1)
			if not _debris_briefed and variant == 0:
				_debris_briefed = true
				stage.hint_requested.emit("La esquirla ha formado un peralte: puedes saltar de su cresta hacia el balcón o seguir por la pista baja.")
			queue_redraw()
		return
	var previous := elapsed
	elapsed += delta
	match state:
		State.WARNING:
			if elapsed >= WARNING_TIME:
				_transition(State.FALLING)
		State.FALLING:
			var previous_tip := _tip(previous)
			var tip := _tip(elapsed)
			# Unión de ambas posiciones: ni un impulso lateral ni un frame
			# lento hacen que el personaje atraviese la caída sin contacto.
			_strike(hero, feet, Rect2(-20.0, previous_tip - LENGTH, 40.0, tip - previous_tip + LENGTH))
			if elapsed >= DROP_TIME:
				_transition(State.IMPACT)
		State.IMPACT:
			_strike(hero, feet, Rect2(-39.0, -26.0, 78.0, 29.0))
			if elapsed >= IMPACT_TIME:
				_transition(State.REST)
	queue_redraw()


func _offer_decision(hero: DiegoPlayer, feet: Vector2) -> void:
	if not _decision_briefed and feet.x > DECISION_SNOW.position.x - 110.0:
		_decision_briefed = true
		stage.hint_requested.emit("Refugio de nieve · Suelta el mando y espera a que caiga el carámbano. Con carrera firme, cruza sin parar.")
	if not hero.is_on_floor() or not _impact_visible():
		return
	var in_snow := feet.x >= DECISION_SNOW.position.x and feet.x <= DECISION_SNOW.end.x and absf(feet.y) <= 6.0
	var wants_run := hero.controls.automatic_run or hero.controls.held(&"run")
	var choosing_wait := in_snow and (absf(hero.controls.horizontal()) < 0.28 		or (not wants_run and hero.velocity.x < QUICK_PASS_SPEED))
	# A quick left-to-right run is past the shadow before the ice reaches
	# head height. A late release remains recoverable with the normal jump.
	var starting_crossing := feet.x < -72.0 and feet.x > -194.0 and hero.velocity.x > 62.0
	if choosing_wait or starting_crossing:
		_transition(State.WARNING)


func _impact_visible() -> bool:
	# Ask the camera displaying this canvas, not an arbitrary distance
	# from Diego. A late camera pan or a menu cannot cause an unseen hit.
	return get_viewport_rect().grow(5.0).has_point(get_global_transform_with_canvas() * Vector2(0.0, -15.0))


func _strike(hero: DiegoPlayer, feet: Vector2, danger: Rect2) -> void:
	if _struck or not _impact_visible():
		return
	# Tronco y pies de la cápsula; el espray decorativo no golpea.
	var profile := Rect2(feet - Vector2(13.0, 64.0 if hero.crouching else 90.0),
		Vector2(26.0, 60.0 if hero.crouching else 86.0))
	if danger.intersects(profile) and hero.take_damage(global_position):
		_struck = true


func _tip(at: float) -> float:
	var t := clampf(at / DROP_TIME, 0.0, 1.0)
	return -FALL_HEIGHT * (1.0 - t * t)


func _transition(next: State) -> void:
	state = next
	elapsed = 0.0
	queue_redraw()


func reset_for_respawn(_at: Vector2) -> void:
	_reset()


func _reset() -> void:
	_debris_live = false
	_vaulted_from_ramp = false
	_struck = false
	if is_instance_valid(_root):
		_root.set_deferred("collision_layer", 0)
	_transition(State.HANGING)


func _on_ramp_jump() -> void:
	if not _debris_live or not is_instance_valid(_rider) or _rider.jumps_used != 1 or not _rider.is_on_floor():
		return
	var here := to_local(_rider.global_position)
	var direction := signf(_rider.velocity.x)
	if absf(_rider.velocity.x) < 144.0 or absf(here.x - 12.0) > 39.0 or here.y > -11.0:
		return
	for index in _rider.get_slide_collision_count():
		if _rider.get_slide_collision(index).get_collider() == _root:
			var impulse := minf(560.0, absf(_rider.velocity.x) + 188.0)
			_rider.velocity.x = direction * impulse
			_rider.velocity.y = minf(_rider.velocity.y, -754.0)
			_vaulted_from_ramp = true
			return


func supports(feet: Vector2) -> bool:
	var at := to_local(feet)
	if variant == 0 and at.x >= UPPER_RUN.position.x and at.x <= UPPER_RUN.end.x \
			and absf(at.y - UPPER_RUN.position.y) <= 7.0:
		return true
	if not _debris_live:
		return false
	for i in range(RAMP.size() - 1):
		var left: Vector2 = RAMP[i]
		var right: Vector2 = RAMP[i + 1]
		if at.x >= left.x and at.x <= right.x:
			return absf(at.y - lerpf(left.y, right.y, inverse_lerp(left.x, right.x, at.x))) <= 8.0
	return false


func _draw() -> void:
	var roof_left := -181.0 - (variant % 3) * 13.0
	var roof_right := 185.0 + (variant % 2) * 23.0
	# El glaciar nace fuera de cámara. Una hilera plana y aislada parecía
	# una plataforma flotante, no el techo que sostiene los carámbanos.
	var ceiling := PackedVector2Array([Vector2(roof_left - 34, -814), Vector2(roof_right + 46, -814),
		Vector2(roof_right + 28, -643), Vector2(roof_right - 11, -568),
		Vector2(roof_right - 36, -493), Vector2(roof_right - 24, -436),
		Vector2(99, -421), Vector2(66, -409), Vector2(29, -415), Vector2(-8, -389),
		Vector2(-56, -412), Vector2(-95, -408), Vector2(roof_left + 24, -441),
		Vector2(roof_left + 39, -507), Vector2(roof_left + 8, -581), Vector2(roof_left - 10, -676)])
	ART.facet(self, ceiling, Rect2(roof_left - 35, -815, roof_right - roof_left + 82, 427.0),
		ART.GLACIER, Color("566d8c"), Color("a4d5e7"))
	var vein := PackedVector2Array([Vector2(-61, -657), Vector2(-31, -593),
		Vector2(-46, -552), Vector2(-13, -510), Vector2(17, -477),
		Vector2(5, -438), Vector2(-8, -389)])
	draw_polyline(vein, Color("5e91b0a8"), 3.2, true)
	draw_polyline(vein, Color("c2dfe59c"), 1.15, true)
	draw_polyline(PackedVector2Array([Vector2(roof_left + 25, -442), Vector2(-95, -408),
		Vector2(-56, -412), Vector2(-8, -389), Vector2(29, -415), Vector2(66, -409),
		Vector2(roof_right - 24, -436)]), Color("cde9f2"), 2.0, true)
	_draw_icicle(Vector2(-96, -411), 13.0, 36.0, Color("9acad5"))
	_draw_icicle(Vector2(82, -415), 17.0, 45.0, Color("a3d8e6"))
	_draw_icicle(Vector2(115, -424), 7.0, 22.0, Color("b0d7e3"))
	if state == State.HANGING or state == State.WARNING or state == State.FALLING:
		var tip := _tip(elapsed if state == State.FALLING else 0.0)
		var tension := clampf(elapsed / WARNING_TIME, 0.0, 1.0) if state == State.WARNING else 0.0
		var wiggle := sin(tension * TAU * 2.2) * tension * 3.2 if state == State.WARNING else 0.0
		_draw_icicle(Vector2(wiggle, tip - LENGTH), 28.0, LENGTH, Color("b1e6f4"))
		if state == State.WARNING:
			var fracture := PackedVector2Array([Vector2(-32, -411), Vector2(-21, -402), Vector2(-23, -393),
				Vector2(-15, -381), Vector2(-5, -388), Vector2(5, -372), Vector2(21, -385), Vector2(28, -388)])
			draw_polyline(fracture, Color("102b43d9"), 8.0, true)
			draw_polyline(fracture, Color("ffe6a3"), 3.1 + 1.25 * tension, true)
			draw_line(Vector2(-21, -402), Vector2(-41, -423), Color("ffe8c9"), 2.6, true)
			draw_line(Vector2(-5, -388), Vector2(2, -408), Color("ffe8c9"), 2.5, true)
			for i in 7:
				var p := fmod(tension * 3.4 + float(i) * 0.193, 1.0)
				var drop := Vector2(wiggle + sin(float(i) * 2.4) * (1.3 + p * 13.0), -277 + p * p * 220.0)
				var ink := Color(0.66, 0.88, 1.0, 1.0 - p * 0.74)
				draw_line(drop - Vector2(0, 2.3 + p * 6.0), drop, ink, 2.6, true)
				draw_circle(drop, 1.5 + float(i % 3) * 0.37, Color(0.91, 0.98, 1.0, ink.a), true, -1.0, true)
	if variant == DECISION_VARIANT:
		# A small stone overhang is outside the impact/patrol volume. It
		# marks the optional stopping bay without adding a wall or input.
		var brow := PackedVector2Array([Vector2(-414, -626), Vector2(-251, -608), Vector2(-154, -534),
			Vector2(-186, -439), Vector2(-214, -351), Vector2(-200, -274), Vector2(-147, -194),
			Vector2(-168, -158), Vector2(-235, -148), Vector2(-311, -139), Vector2(-342, -152),
			Vector2(-355, -177), Vector2(-366, -289), Vector2(-394, -404)])
		ART.facet(self, brow, Rect2(-414, -626, 269, 487), ART.GLACIER, Color("82a8c3"), Color("344967"))
		draw_polyline(PackedVector2Array([Vector2(-359, -539), Vector2(-337, -438), Vector2(-313, -380),
			Vector2(-304, -276), Vector2(-274, -223), Vector2(-266, -179), Vector2(-253, -151)]),
			Color("b3d3e48c"), 2.4, true)
		draw_polyline(PackedVector2Array([Vector2(-362, -287), Vector2(-343, -268), Vector2(-349, -215),
			Vector2(-341, -184), Vector2(-315, -158), Vector2(-289, -143)]), Color("597b9aa8"), 2.0, true)
		draw_polyline(PackedVector2Array([Vector2(-342, -152), Vector2(-311, -139), Vector2(-235, -148),
			Vector2(-168, -158)]), Color("a6cde0a8"), 2.0, true)
	if state in [State.WARNING, State.FALLING, State.IMPACT]:
		_draw_impact_warning()
	if state == State.FALLING:
		var tip := _tip(elapsed)
		# Dos estelas cortas siguen la punta real; no ocupan el hueco
		# entero como un peligro ficticio ni alteran su barrido de impacto.
		for side in [-1, 1]:
			var edge := float(side) * 23.0
			draw_line(Vector2(edge, tip - 62.0), Vector2(edge - side * 4.0, tip - 11.0),
				Color("daf5ffc0"), 2.2, true)
	if state == State.IMPACT:
		var t := clampf(elapsed / IMPACT_TIME, 0.0, 1.0)
		for i in 9:
			var h := float(i - 4)
			var p := Vector2(h * (5.0 + t * 9.0), -t * (1.0 - t) * (100.0 - absf(h) * 9.0))
			_draw_icicle(p, 3.0 + float(i % 3) * 1.4, 9.0 + float(i % 4) * 3.0, Color(0.7, 0.89, 0.98, 1.0 - t * 0.6))
	if variant == 0:
		var a := UPPER_RUN.position
		var b := Vector2(UPPER_RUN.end.x, a.y)
		var rock := PackedVector2Array([a, b, b + Vector2(-24, 15), a.lerp(b, 0.63) + Vector2(0, 29),
			a.lerp(b, 0.30) + Vector2(0, 34), a + Vector2(11, 12)])
		ART.facet(self, rock, UPPER_RUN.grow(15), ART.GLACIER, Color("a4dded"), Color("526d96"))
		draw_line(a, b, Color("c7f5ff"), 2.0, true)
	if state == State.REST and _debris_live:
		var heap := PackedVector2Array(RAMP)
		heap.append(Vector2(-87, 9))
		ART.facet(self, heap, Rect2(-88, -36, 174, 45), ART.GLACIER, Color("def9ff"), Color("6fabc6"))
		draw_polyline(PackedVector2Array(RAMP), Color("c7f5ff"), 2.1, true)


func _draw_impact_warning() -> void:
	# La huella es una elipse proyectada sobre el piso, con barras de
	# lectura por forma. Su anchura interior coincide con las esquirlas.
	var progress := clampf(elapsed / WARNING_TIME, 0.0, 1.0) if state == State.WARNING else 1.0
	var width := lerpf(39.0, 49.0, progress)
	var shadow := PackedVector2Array()
	var rim := PackedVector2Array()
	for i in 25:
		var angle := TAU * float(i) / 24.0
		var point := Vector2(cos(angle) * width, -2.0 + sin(angle) * 10.5)
		shadow.append(point)
		rim.append(point)
	shadow.remove_at(shadow.size() - 1)
	draw_colored_polygon(shadow, Color("112946df"))
	draw_polyline(rim, Color("ffe39f"), 2.8, true)
	var slashes := PackedVector2Array()
	for i in [-2, -1, 0, 1, 2]:
		var x := float(i) * 13.6
		slashes.append(Vector2(x - 4.0, -6.5))
		slashes.append(Vector2(x + 3.5, 2.7))
	draw_multiline(slashes, Color(1.0, 0.93, 0.73, 0.74 + progress * 0.22), 2.35, true)
	if state == State.WARNING:
		for side in [-1, 1]:
			var x := float(side) * (width + 4.0)
			var corner := PackedVector2Array([Vector2(x + side * 17, -10),
				Vector2(x + side * 4, -10), Vector2(x, -6)])
			draw_polyline(corner, Color("13253e"), 5.4, true)
			draw_polyline(corner, Color("ffe6ae"), 2.3, true)


func _draw_icicle(at: Vector2, width: float, length: float, light: Color) -> void:
	var face := PackedVector2Array([at + Vector2(-width, -3), at + Vector2(width * 0.68, 0),
		at + Vector2(width * 0.34, length * 0.54), at + Vector2(width * 0.06, length),
		at + Vector2(-width * 0.48, length * 0.43)])
	ART.facet(self, face, Rect2(at.x - width, at.y - 5, width * 2.0, length + 8.0),
		ART.GLACIER, light, Color(0.68, 0.89, 1.0, light.a))
	draw_line(at + Vector2(-width * 0.22, 4), at + Vector2(width * 0.06, length * 0.90),
		Color(0.85, 0.98, 1.0, light.a * 0.72), 1.2, true)
