extends Node2D
## Pista física entre dos orillas, con un labio de salto en cada sentido.
## Solo el contacto de pie recibe aceleración de pendiente o impulso.
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")

var stage: ForestStage
var paths: Array[PackedVector2Array] = []
var jump_gaps: Array[Vector2] = []
var _surface: StaticBody2D
var _briefed := false
var _phase := 0


func configure(left: float, right: float, phase: int, central: Rect2) -> void:
	_phase = phase
	position = Vector2(left, 600.0)
	var span := right - left
	if central.has_area():
		# La repisa ya era parte del itinerario y conserva su posición y premios.
		var mid_l := central.position.x - left
		var mid_r := central.end.x - left
		var left_lip := mid_l - 242.0
		var right_lip := mid_r + 242.0
		paths.append(_left_profile(left_lip, 43.0, -10.0))
		paths.append(_right_profile(right_lip, span, 43.0, -10.0))
		jump_gaps.append(Vector2(left_lip, mid_l))
		jump_gaps.append(Vector2(mid_r, right_lip))
	else:
		var air := 226.0 + 34.0 * float(phase - 1)
		var left_lip := (span - air) * 0.5
		var right_lip := (span + air) * 0.5
		paths.append(_left_profile(left_lip, 36.0 + 7.0 * phase, -10.0))
		paths.append(_right_profile(right_lip, span, 36.0 + 7.0 * phase, -9.0))
		jump_gaps.append(Vector2(left_lip, right_lip))


func _left_profile(lip: float, drop: float, exit_y: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-2, -1), Vector2(lip * 0.15, drop * 0.20),
		Vector2(lip * 0.36, drop * 0.80), Vector2(lip * 0.55, drop),
		Vector2(lip * 0.70, drop * 0.80), Vector2(lip * 0.87, drop * 0.21),
		Vector2(lip, exit_y)])


func _right_profile(lip: float, span: float, drop: float, entry_y: float) -> PackedVector2Array:
	var length := span - lip
	return PackedVector2Array([Vector2(lip, entry_y), Vector2(lip + length * 0.13, drop * 0.21),
		Vector2(lip + length * 0.30, drop * 0.78), Vector2(lip + length * 0.47, drop),
		Vector2(lip + length * 0.64, drop * 0.78), Vector2(lip + length * 0.86, drop * 0.18), Vector2(span + 2.0, -1.0)])


func _ready() -> void:
	z_index = -1
	_surface = StaticBody2D.new()
	_surface.collision_layer = 1
	_surface.collision_mask = 0
	add_child(_surface)
	for path in paths:
		for i in range(path.size() - 1):
			var edge := SegmentShape2D.new()
			edge.a = path[i]
			edge.b = path[i + 1]
			var collider := CollisionShape2D.new()
			collider.shape = edge
			collider.one_way_collision = true
			collider.one_way_collision_margin = 8.0
			_surface.add_child(collider)
	queue_redraw()


func touched(feet: Vector2) -> Vector2:
	var here := to_local(feet)
	for path in paths:
		for i in range(path.size() - 1):
			var a := path[i]
			var b := path[i + 1]
			if here.x >= a.x - 0.1 and here.x <= b.x + 0.1:
				var grade := (b.y - a.y) / (b.x - a.x)
				var surface := a.y + (here.x - a.x) * grade
				if absf(here.y - surface) < 10.0:
					return Vector2(surface, grade)
	return Vector2.INF


func push_downhill(hero: DiegoPlayer, grade: float, delta: float) -> void:
	if grade * hero.velocity.x <= 0.0:
		return
	var current := absf(hero.velocity.x)
	var cap := 525.0 if _phase <= 2 else 465.0
	var gain := 1.16 if _phase <= 2 else 0.90
	var speed := maxf(current, minf(cap, current + absf(grade) * hero.tuning.gravity * gain * delta))
	hero.velocity.x = signf(hero.velocity.x) * speed


func boost_jump(hero: DiegoPlayer) -> void:
	if not hero.is_on_floor() or hero.jumps_used != 1 or hero.crouching:
		return
	var here := to_local(hero.global_position)
	var toward := signf(hero.velocity.x)
	for gap in jump_gaps:
		var lip := gap.x if toward > 0 else gap.y
		var distance := (lip - here.x) * toward
		if distance < -10.0 or distance > 115.0 or absf(hero.velocity.x) < 130.0:
			continue
		var riding := touched(hero.global_position) != Vector2.INF
		# También la repisa central puede ser una salida; el propio pie ha de
		# estar en esta garganta, no en una plataforma que pasa por encima.
		var on_middle := jump_gaps.size() == 2 and here.x >= jump_gaps[0].y - 3.0 			and here.x <= jump_gaps[1].x + 3.0 and absf(here.y + 98.0) < 6.0
		if not riding and not on_middle:
			continue
		var earned := smoothstep(285.0, 500.0, absf(hero.velocity.x)) if _phase <= 2 else 0.0
		hero.velocity.x = maxf(absf(hero.velocity.x), 620.0 + earned * 64.0) * toward
		hero.velocity.y = minf(hero.velocity.y, -825.0 - earned * 24.0)
		return


func hint_at(feet: Vector2) -> void:
	if _briefed or feet.x < position.x - 300.0 or feet.x > position.x + 10.0:
		return
	_briefed = true
	stage.hint_requested.emit("La bajada da impulso. Salta donde acaban los surcos de la curva; en la repisa intermedia vuelve a saltar." 		if jump_gaps.size() > 1 else "Deslízate por la curva y salta junto a los surcos blancos para cruzar la grieta.")


func _draw() -> void:
	for path in paths:
		for i in range(path.size() - 1):
			var a := path[i]
			var b := path[i + 1]
			var face := PackedVector2Array([a, b, b + Vector2(0, 24), a.lerp(b, 0.49) + Vector2(0, 41), a + Vector2(0, 27)])
			var rect := Rect2(a.x, minf(a.y, b.y), b.x - a.x, absf(a.y - b.y) + 43.0)
			ART.facet(self, face, rect, ART.GLACIER, Color("d7fafd"), Color("528bac"))
			draw_line(a + Vector2(0, 3.1), b + Vector2(0, 3.1), Color("25475e"), 4.5, true)
			draw_line(a + Vector2(0, 0.45), b + Vector2(0, 0.45), Color("c5eeff"), 2.35, true)
		for edge in [0, path.size() - 2]:
			var a := path[edge]
			var b := path[edge + 1]
			for i in range(3):
				var at := a.lerp(b, 0.20 + i * 0.25)
				var offset := Vector2(7.0, (b.y - a.y) * 0.10)
				draw_line(at + Vector2(0.0, 6.0), at + offset + Vector2(0.0, 9.0), Color("f5ffff"), 2.0, true)
