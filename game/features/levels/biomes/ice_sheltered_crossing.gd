extends Node2D
## 4-2: el salto del borde se mantiene; el nicho inferior abre otra salida real.
## La pieza colgante no daña: el peligro leído es quedarse antes de que asiente.

const SURFACE := preload("res://game/features/levels/biomes/ice_surface_art.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const LEDGE := preload("res://game/features/levels/painted_ledge.gd")
const CAVE := preload("res://game/assets/textures/environments/cumbres_de_hielo/gruta_glaciar_v002.webp")
const LEFT := 11900.0
const HOME := Vector2(473.0, -170.0)
const SEATED := Vector2(473.0, 77.0)
const LENGTH := 162.0
const WARNING := 0.57
const DROP_TIME := 0.33
const RESTS := [Rect2(246, 77, 231, 40), Rect2(629, 77, 82, 36),
	Rect2(278, 171, 552, 35), Rect2(668, 128, 77, 29)]
const EXIT := [Vector2(666, 77), Vector2(700, 75), Vector2(752, 49),
	Vector2(809, 18), Vector2(842, -1.5)]
enum State {HUNG, LOOSENING, FALLING, SEATED}

var stage: ForestStage
var state := State.HUNG
var elapsed := 0.0
var _rock: StaticBody2D
var _exit_ramp: StaticBody2D
var _bridge: StaticBody2D


func _ready() -> void:
	position = Vector2(LEFT, 600.0)
	# Behind the normal descent and behind the player/foreground. The
	# silhouette at the top explains where the ice piece rests initially.
	z_index = -1
	process_physics_priority = -4
	var brow := Sprite2D.new()
	brow.name = "BovedaDelNicho"
	brow.texture = CAVE
	brow.centered = false
	# El nacimiento izquierdo queda detrás del perfil de la orilla;
	# la punta alcanza la polea sin un pilar que parezca flotar.
	brow.position = Vector2(-61.0, -232.0)
	brow.scale = Vector2(0.425, 0.50)
	brow.self_modulate = Color("b4c1d3")
	brow.z_index = -1
	add_child(brow)
	var static_art := Node2D.new()
	static_art.name = "RocaYCanalPintados"
	static_art.draw.connect(_draw_bank.bind(static_art))
	add_child(static_art)
	_rock = StaticBody2D.new()
	_rock.name = "NichoYRescate"
	_rock.collision_mask = 0
	add_child(_rock)
	for bounds: Rect2 in RESTS:
		_attach_rect(_rock, bounds)
	_exit_ramp = StaticBody2D.new()
	_exit_ramp.name = "SalidaEnLaOtraOrilla"
	_exit_ramp.collision_mask = 0
	add_child(_exit_ramp)
	for i in range(EXIT.size() - 1):
		var edge := SegmentShape2D.new()
		edge.a = EXIT[i]
		edge.b = EXIT[i + 1]
		var shape := CollisionShape2D.new()
		shape.shape = edge
		shape.one_way_collision = true
		shape.one_way_collision_margin = 8.0
		_exit_ramp.add_child(shape)
	_bridge = StaticBody2D.new()
	_bridge.name = "PasarelaAsentada"
	_bridge.collision_layer = 0
	_bridge.collision_mask = 0
	add_child(_bridge)
	_attach_rect(_bridge, Rect2(SEATED, Vector2(LENGTH, 29.0)))
	stage.biome_respawned.connect(_reset_ahead)


func _attach_rect(body: StaticBody2D, area: Rect2) -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(area.size.x, minf(18.0, area.size.y))
	var floor := CollisionShape2D.new()
	floor.position = area.position + shape.size * 0.5
	floor.shape = shape
	floor.one_way_collision = true
	floor.one_way_collision_margin = 8.0
	body.add_child(floor)


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or hero.celebrating or state == State.SEATED:
		return
	if state == State.HUNG and hero.is_on_floor():
		var toe := to_local(hero.global_position)
		# Solo peso real en el nicho bajo el borde, no un salto alto
		# ni el temporizador general del nivel.
		if toe.x >= 271.0 and toe.x <= RESTS[0].end.x - 19.0 and absf(toe.y - RESTS[0].position.y) <= 5.0:
			for i in hero.get_slide_collision_count():
				var hit := hero.get_slide_collision(i)
				if hit.get_collider() == _rock and hit.get_normal().y < -0.7:
					state = State.LOOSENING
					elapsed = 0.0
					# El lienzo conserva dibujos hasta invalidarlo: mostrar el aviso
					# ya, sin animar partículas a cada paso ni esperar a la caída.
					queue_redraw()
					break
	match state:
		State.LOOSENING:
			elapsed += delta
			if elapsed >= WARNING:
				state = State.FALLING
				elapsed = 0.0
				queue_redraw()
		State.FALLING:
			elapsed += delta
			if elapsed >= DROP_TIME:
				elapsed = DROP_TIME
				state = State.SEATED
				_bridge.set_deferred("collision_layer", 1)
			queue_redraw()


func rough_at(world_feet: Vector2) -> bool:
	var at := to_local(world_feet)
	for site: Rect2 in RESTS:
		if at.x >= site.position.x and at.x <= site.end.x and absf(at.y - site.position.y) <= 5.0:
			return true
	return false


func supports(world_feet: Vector2) -> bool:
	var at := to_local(world_feet)
	if state == State.SEATED and at.x >= SEATED.x and at.x <= SEATED.x + LENGTH and absf(at.y - SEATED.y) <= 5.0:
		return true
	for i in range(EXIT.size() - 1):
		var a: Vector2 = EXIT[i]
		var b: Vector2 = EXIT[i + 1]
		if at.x >= a.x and at.x <= b.x:
			return absf(at.y - lerpf(a.y, b.y, inverse_lerp(a.x, b.x, at.x))) <= 6.0
	return false


func _reset_ahead(at: Vector2) -> void:
	if at.x > position.x + EXIT[-1].x:
		return
	state = State.HUNG
	elapsed = 0.0
	_bridge.set_deferred("collision_layer", 0)
	queue_redraw()


func _draw_bank(canvas: Node2D) -> void:
	for area: Rect2 in RESTS:
		LEDGE.paint(canvas, 4, area.position, area.size.x, area.size.y, Color("7a8799"))
		canvas.draw_line(area.position, Vector2(area.end.x, area.position.y), Color("c0bead"), 3.2, true)
	SURFACE.glacier(canvas, PackedVector2Array(EXIT), PackedFloat32Array([26, 34, 41, 28, 9.0]), 7.15, 0.79)
	for anchor: Vector2 in [SEATED - Vector2(3.0, -5.0), SEATED + Vector2(LENGTH - 2.0, 5.0)]:
		ART.prop(canvas, ART.ROPE_KNOT, anchor, 18.0, Color("8d8281"))


func _draw() -> void:
	var fraction := clampf(elapsed / DROP_TIME, 0.0, 1.0) if state == State.FALLING else (1.0 if state == State.SEATED else 0.0)
	var pivot := HOME.lerp(SEATED, fraction * fraction)
	# El cambio de silueta perdura durante todo el aviso y arranca la
	# caída desde la misma postura, también con movimiento reducido.
	var angle := -0.57 if state == State.HUNG else lerpf(-0.49, 0.0, smoothstep(0.0, 1.0, fraction))
	if state < State.FALLING:
		var cleat := HOME + Vector2(-72.0, -43.0)
		var brace := HOME + Vector2(119.0, 5.0).rotated(angle)
		# La placa consiste en un plano de apoyo, retenido por una
		# línea tensa desde un perno hundido en el techo del nicho.
		draw_line(cleat, brace, Color("253043"), 5.4, true)
		draw_line(cleat - Vector2(0, 0.9), brace - Vector2(0, 0.9), Color("bdd5da"), 2.45, true)
		ART.prop(self, ART.PULLEY, HOME - Vector2(6.0, 2.0), 30.0)
		ART.prop(self, ART.WINCH, cleat, 25.0, Color("bec3c5"))
	if state == State.LOOSENING:
		var strain := PackedVector2Array([HOME + Vector2(-37.0, -11.0), HOME + Vector2(-28.0, -1.0),
			HOME + Vector2(-20.0, -9.0), HOME + Vector2(-9.0, 6.0), HOME + Vector2(-1.0, 1.0),
			HOME + Vector2(9.0, 15.0)])
		draw_polyline(strain, Color("243044"), 7.0, true)
		draw_polyline(strain, Color("f6f1d8"), 3.3, true)
		# Dos escamas permanecen junto al perno durante todo el aviso.
		SURFACE.chip(self, HOME + Vector2(2.0, 23.0), 10.0, 0.22, 0.90)
		SURFACE.chip(self, HOME + Vector2(20.0, 31.0), 8.0, -0.28, 0.76)
	draw_set_transform(pivot, angle)
	SURFACE.ledge(self, Rect2(0.0, 0.0, LENGTH, 31.0), 2.0 + fraction)
	draw_set_transform(Vector2.ZERO)
