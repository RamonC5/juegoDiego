extends Node2D
## Una caída por aproximación: la edad del nivel no decide si golpea.
## El mismo hielo que se ve caer ocupa el volumen de impacto; los restos
## se apagan o quedan apoyados en la pista como rampa física.
const SURFACE := preload("res://game/features/levels/biomes/ice_surface_art.gd")
const CAVE := preload("res://game/assets/textures/environments/cumbres_de_hielo/gruta_glaciar_v002.webp")
const ICE := preload("res://game/assets/textures/environments/cumbres_de_hielo/carambano_v002.webp")
const ICE_WIDTH := 60.0
const ICE_TIP_FRACTION := 0.48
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
	# Fondo propio, sin muros superpuestos al recorrido. Se dibuja una vez;
	# la estalactita, y no toda la masa del glaciar, cambia al procesar.
	var ceiling := Sprite2D.new()
	ceiling.name = "EstratoGlaciarPintado"
	ceiling.z_index = -2
	ceiling.centered = false
	ceiling.texture = CAVE
	var mass := 572.0 + 44.0 * float(variant % 3)
	# Este estrato nace dentro del macizo del refugio, no flotando delante.
	var is_refuge := variant == DECISION_VARIANT
	var width := mass + (72.0 if is_refuge else 0.0)
	var vertical := mass + (128.0 if is_refuge else 0.0)
	ceiling.position = Vector2(-width * 0.54, -377.0 - vertical * 0.163)
	ceiling.scale = Vector2(width, vertical) / CAVE.get_width()
	if variant % 2:
		ceiling.flip_h = true
		ceiling.position.x = -width * 0.46
	add_child(ceiling)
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
		if approach > 83.0 and absf(feet.y) < 198.0 and distance > 205.0 and distance < horizon and _impact_visible():
			_transition(State.WARNING)
			if _is_briefing:
				_is_briefing = false
				stage.hint_requested.emit("La gruta de carámbanos · Mira la sombra. Cuando el hielo toque el suelo, salta por encima de las esquirlas.")
		return
	if state == State.WARNING and not _impact_visible():
		# Nunca reanudar un aviso al que solo le quede una fracción de segundo.
		if elapsed > 0.0:
			elapsed = 0.0
			queue_redraw()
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
			# Tres secciones inscriben su silueta, no la caja transparente
			# del sprite. Cada una barre su propio desplazamiento.
			var drop := tip - previous_tip
			_strike(hero, feet, Rect2(-21.0, previous_tip - 101.0, 40.0, drop + 26.0))
			_strike(hero, feet, Rect2(-12.0, previous_tip - 75.0, 21.0, drop + 40.0))
			_strike(hero, feet, Rect2(-5.0, previous_tip - 35.0, 9.0, drop + 35.0))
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
	var overlap := danger.intersection(profile)
	if not overlap.has_area() or not get_viewport_rect().has_point(
		get_global_transform_with_canvas() * overlap.get_center()):
		return
	if hero.take_damage(global_position):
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
	if state in [State.WARNING, State.FALLING, State.IMPACT]:
		_draw_impact_warning()
	if state in [State.HANGING, State.WARNING, State.FALLING]:
		var tip := _tip(elapsed if state == State.FALLING else 0.0)
		var tension := clampf(elapsed / WARNING_TIME, 0.0, 1.0) if state == State.WARNING else 0.0
		var sway := sin(tension * TAU * 2.2) * tension * 2.9
		draw_texture_rect(ICE, Rect2(sway - ICE_WIDTH * ICE_TIP_FRACTION, tip - LENGTH, ICE_WIDTH, LENGTH), false)
		if state == State.WARNING:
			var root_crack := PackedVector2Array([Vector2(-30, -397), Vector2(-17, -389),
				Vector2(-10, -393), Vector2(-3, -383), Vector2(9, -391), Vector2(26, -396)])
			draw_polyline(root_crack, Color("152839"), 7.0, true)
			draw_polyline(root_crack, Color("edf7eb"), 2.6 + tension * 1.5, true)
			for i in 5:
				var p := fmod(tension * 3.1 + float(i) * 0.227, 1.0)
				var drop := Vector2(sway + sin(float(i) * 2.5) * (2.0 + p * 13.0), -278.0 + p * p * 229.0)
				var alpha := 1.0 - p * 0.46
				draw_line(drop - Vector2(0, 4.0 + p * 7.0), drop, Color(0.13, 0.25, 0.38, alpha), 6.4, true)
				draw_line(drop - Vector2(0, 3.0 + p * 5.0), drop, Color(0.88, 0.97, 1.0, alpha), 3.2, true)
		elif state == State.FALLING:
			for side: int in [-1, 1]:
				var x := float(side) * 31.0
				draw_line(Vector2(x, tip - 75.0), Vector2(x - side * 4.0, tip - 42.0), Color("e6f4facd"), 2.2, true)
	if state == State.IMPACT:
		var t := clampf(elapsed / IMPACT_TIME, 0.0, 1.0)
		for i in 7:
			var h := float(i - 3)
			var p := Vector2(h * (6.0 + t * 9.0), -t * (1.0 - t) * (144.0 - absf(h) * 14.0))
			SURFACE.chip(self, p, 6.0 + float(i % 3) * 2.9, h * 0.5 + t * 2.5, 1.0 - t * 0.79)
	if variant == 0:
		SURFACE.ledge(self, UPPER_RUN, 3.0)
	if state == State.REST and _debris_live:
		SURFACE.glacier(self, PackedVector2Array(RAMP), PackedFloat32Array([10, 25, 44, 37, 10]), 5.0)


func _draw_impact_warning() -> void:
	# Sombra direccional de la punta, legible aun en escala de grises.
	# La mancha se concentra, no crece por fuera del corredor que impacta.
	var progress := clampf(elapsed / WARNING_TIME, 0.0, 1.0) if state == State.WARNING else 1.0
	var width := lerpf(48.0, 39.0, progress)
	var shadow := PackedVector2Array()
	for i in 28:
		var angle := TAU * float(i) / 28.0
		shadow.append(Vector2(cos(angle) * width, 3.8 + sin(angle) * 9.0))
	draw_colored_polygon(shadow, Color("182838ec"))
	if state == State.WARNING:
		# La línea de agua se abre a ras de pista y junta las gotas con
		# su sombra; no parece un pico o una plataforma sobre el suelo.
		var size := lerpf(9.0, 23.0, progress)
		var splash := PackedVector2Array()
		for i in range(-4, 5):
			var k := float(i) * 0.25
			splash.append(Vector2(k * size, 3.0 + 5.0 * cos(k * PI * 0.5)))
		draw_polyline(splash, Color("e9f4f3"), 3.0, true)
	for side: int in [-1, 1]:
		var inner := Vector2(float(side) * width * 0.67, -3.0)
		var outer := Vector2(float(side) * width * 0.95, 4.0)
		draw_line(inner, outer, Color("f6ead2"), 3.1, true)
