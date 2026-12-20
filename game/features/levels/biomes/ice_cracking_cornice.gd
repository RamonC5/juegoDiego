extends Node2D
## La costra alta es un atajo frágil, el canal inferior queda abierto.
## Caer con la cornisa no pierde una vida: el fondo tiene peldaños de hielo
## de salida a ambos lados, compatibles con el salto normal.
const LEDGE := preload("res://game/features/levels/painted_ledge.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const BREAK_TIME := 0.59
const REARM_DISTANCE := 760.0
enum State {FIRM, CRACKING, FALLING, EMPTY}

var stage: ForestStage
var high := Rect2()
var ledges: Array[Rect2] = []
var state := State.FIRM
var elapsed := 0.0
var _deck: AnimatableBody2D
var _recovery: StaticBody2D
var _introduced := false
var _rider: DiegoPlayer


func configure(target: ForestStage, at: Vector2, gap: Vector2) -> void:
	stage = target
	var center := (gap.x + gap.y) * 0.5
	position = at + Vector2(center, 0)
	var span := gap.y - gap.x
	high = Rect2(-span * 0.54, -139.0, span * 1.08, 23.0)
	# El escalón central recoge el derrumbe y a Diego; los laterales llevan
	# a las caras bajas de la misma garganta sin convertirlas en nieve.
	ledges = [
		Rect2(-span * 0.70, 89.0, span * 0.49, 28.0),
		Rect2(-span * 0.29, 151.0, span * 0.58, 38.0),
		Rect2(span * 0.21, 94.0, span * 0.49, 29.0),
	]


func _ready() -> void:
	z_index = -1
	process_physics_priority = -3
	_recovery = StaticBody2D.new()
	_recovery.name = "PeldañosDeHielo"
	_recovery.collision_layer = 1
	_recovery.collision_mask = 0
	add_child(_recovery)
	for ledge: Rect2 in ledges:
		_add_support(_recovery, ledge)
	_deck = AnimatableBody2D.new()
	_deck.name = "CornisaQuebradiza"
	_deck.sync_to_physics = false
	_deck.collision_layer = 1
	_deck.collision_mask = 0
	add_child(_deck)
	_add_support(_deck, high)
	stage.biome_respawned.connect(reset_for_respawn)
	queue_redraw()


func _add_support(body: PhysicsBody2D, area: Rect2) -> void:
	var collider := CollisionShape2D.new()
	var slab := RectangleShape2D.new()
	slab.size = Vector2(area.size.x, minf(area.size.y, 14.0))
	collider.position = area.position + slab.size * 0.5
	collider.shape = slab
	collider.one_way_collision = true
	collider.one_way_collision_margin = 9.0
	body.add_child(collider)


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or hero.celebrating:
		return
	if _rider != hero:
		_rider = hero
		hero.jumped.connect(_on_cornice_jump)
	var feet := to_local(hero.global_position)
	if absf(feet.x) > REARM_DISTANCE:
		if state != State.FIRM:
			_reset()
		return
	if not _introduced and absf(feet.x) < 405.0 and feet.y >= high.position.y - 120.0:
		_introduced = true
		stage.hint_requested.emit("La arista del hielo · Salta antes para tomar la cornisa agrietada. Cruza cuando cruje, o sigue por la curva inferior; los peldaños amortiguan la caída.")
	if state == State.FIRM and hero.is_on_floor() and _top_contact(feet):
		state = State.CRACKING
		elapsed = 0.0
		queue_redraw()
		return
	if state != State.CRACKING and state != State.FALLING:
		return
	elapsed += delta
	if state == State.CRACKING and elapsed >= BREAK_TIME:
		state = State.FALLING
		elapsed = 0.0
	if state == State.FALLING:
		# La colisión baja con la losa. Al romper, el escalón inferior
		# ya existía y recibe a quien no saltó a tiempo.
		_deck.position.y = minf(265.0, 500.0 * elapsed * elapsed)
		if _deck.position.y >= 260.0:
			_deck.set_deferred("collision_layer", 0)
			state = State.EMPTY
	queue_redraw()


func _on_cornice_jump() -> void:
	if state != State.CRACKING or not is_instance_valid(_rider) or _rider.jumps_used != 1 \
			or not _rider.is_on_floor():
		return
	var here := to_local(_rider.global_position)
	var direction := signf(_rider.velocity.x)
	# Cualquiera de las dos orillas es salida. Los peldaños inferiores
	# siguen siendo el camino si el salto llega tarde.
	if not _top_contact(here) or absf(_rider.velocity.x) < 160.0 or direction * here.x < 0.0:
		return
	for i in _rider.get_slide_collision_count():
		if _rider.get_slide_collision(i).get_collider() == _deck:
			_rider.velocity.x = direction * minf(630.0, absf(_rider.velocity.x) + 140.0 + 74.0 * elapsed / BREAK_TIME)
			_rider.velocity.y = minf(_rider.velocity.y, -735.0)
			var mastery := stage.get_node_or_null("Dominio")
			if mastery != null:
				mastery.call("mark_segment", StringName("salida_%s" % name))
			return


func _top_contact(at: Vector2) -> bool:
	return at.x >= high.position.x and at.x <= high.end.x 		and absf(at.y - high.position.y - _deck.position.y) <= 8.0


func supports(feet: Vector2) -> bool:
	var at := to_local(feet)
	if state != State.EMPTY and _top_contact(at):
		return true
	for ledge in ledges:
		if at.x >= ledge.position.x and at.x <= ledge.end.x and absf(at.y - ledge.position.y) <= 8.0:
			return true
	return false


func reset_for_respawn(_at: Vector2) -> void:
	_reset()


func _reset() -> void:
	state = State.FIRM
	elapsed = 0.0
	_deck.position = Vector2.ZERO
	_deck.set_deferred("collision_layer", 1)
	queue_redraw()


func _draw() -> void:
	for ledge: Rect2 in ledges:
		_draw_slab(ledge, false)
	if state == State.EMPTY:
		var center := ledges[1]
		for i in 4:
			var x := center.position.x + (i + 1) * center.size.x / 5.0
			var y := center.position.y
			draw_colored_polygon(PackedVector2Array([Vector2(x - 9, y), Vector2(x, y - 10 - (i % 2) * 7),
				Vector2(x + 13, y)]), Color("a1d9e7"))
		return
	var slab := Rect2(high.position + _deck.position, high.size)
	_draw_slab(slab, true)
	var pulse := clampf(elapsed / BREAK_TIME, 0.0, 1.0) if state == State.CRACKING else float(state == State.FALLING)
	var top := slab.position.y
	var shadow := Color("24475f")
	var tint := Color("a1bcce").lerp(Color("fff4db"), pulse)
	for i in 3:
		var x := slab.position.x + slab.size.x * (0.26 + 0.24 * float(i))
		var zig := PackedVector2Array([Vector2(x - 8, top + 1), Vector2(x + 2, top + 8),
			Vector2(x - 1, top + 14), Vector2(x + 8, top + 22)])
		draw_polyline(zig, shadow, 4.2 + pulse * 3.1, true)
		draw_polyline(zig, tint, 1.5 + pulse, true)
		if state == State.CRACKING:
			var fork := PackedVector2Array([Vector2(x + 2, top + 8), Vector2(x + 16, top + 11),
				Vector2(x + 20, top + 15), Vector2(x + 26 + pulse * 7.0, top + 16)])
			draw_polyline(fork, shadow, 4.4, true)
			draw_polyline(fork, tint, 1.9, true)
		if state == State.CRACKING:
			for j in 3:
				var f := fmod(pulse * 2.10 + float(j) * 0.34 + float(i) * 0.13, 1.0)
				draw_circle(Vector2(x - 4 + float(j) * 4, top + slab.size.y + f * 43.0),
					1.8 + (j % 2), Color(0.9, 0.98, 1.0, 1.0 - f), true, -1.0, true)


func _draw_slab(rect: Rect2, brittle: bool) -> void:
	var a := rect.position
	var b := Vector2(rect.end.x, a.y)
	var depth := rect.size.y
	var face := PackedVector2Array([a, b, b + Vector2(-7, depth * 0.41),
		a.lerp(b, 0.68) + Vector2(0, depth * 0.84), a.lerp(b, 0.43) + Vector2(0, depth),
		a.lerp(b, 0.17) + Vector2(0, depth * 0.78), a + Vector2(8, depth * 0.53)])
	ART.facet(self, face, rect, ART.GLACIER, Color("d8f6f7") if brittle else Color("94d9ee"), Color("506e9b"))
	LEDGE.paint(self, 4, a, rect.size.x, minf(depth, 43), Color.WHITE if brittle else Color("c9e6f4"))
	draw_line(a + Vector2(0, 3.0), b + Vector2(0, 3.0), Color("274a65"), 4.4, true)
	draw_line(a + Vector2(0, 0.4), b + Vector2(0, 0.4),
		Color("faedce") if brittle else Color("b2e8fb"), 2.4, true)
