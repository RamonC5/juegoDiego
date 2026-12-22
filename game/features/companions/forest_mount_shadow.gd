extends Node2D
## Sombra ambiental de Ramón, no pertenece al rig ni a la física de Diego.
## Se calcula después de que se muevan el jugador, la montura y los apoyos.

const GROUND_MASK := 1
const MAX_DROP := 260.0
const FOOT_RADIUS := 43.0
const EDGE_STEP := 12.0
const SURFACE_TOLERANCE := 3.0
const SURFACE_OFFSET := 2.0

var _strength := 0.0
var _radius := FOOT_RADIUS
var _left := -FOOT_RADIUS
var _right := FOOT_RADIUS
var _slope := 0.0
var _ray := PhysicsRayQueryParameters2D.new()


func _ready() -> void:
	process_physics_priority = get_parent().process_physics_priority + 1
	# No heredar la traslación vertical ni el giro de la montura. No dibujar
	# sobre el rig de Ramón (la montura tiene z_index=1).
	top_level = true
	z_as_relative = false
	z_index = 0
	_ray.collision_mask = GROUND_MASK
	_ray.collide_with_areas = false
	hide()


func _physics_process(_delta: float) -> void:
	var feet: Vector2 = get_parent().global_position
	var space := get_world_2d().direct_space_state
	var anchor := _surface(space, feet, feet.x)
	if anchor.is_empty():
		# Si pisa el borde con solo media huella, recortar la proyección a
		# esa orilla en vez de trasladarla al aire o apagarla de golpe.
		for distance in [FOOT_RADIUS * 0.5, FOOT_RADIUS * 0.88]:
			var left := _surface(space, feet, feet.x - distance)
			var right := _surface(space, feet, feet.x + distance)
			anchor = left if right.is_empty() or (not left.is_empty() and left.position.y <= right.position.y) else right
			if not anchor.is_empty():
				break
	if anchor.is_empty():
		hide()
		return
	var normal: Vector2 = anchor.normal
	var slope := -normal.x / normal.y
	var surface: Vector2 = anchor.position
	var center := Vector2(feet.x, surface.y + slope * (feet.x - surface.x))
	var drop := maxf(0.0, center.y - feet.y)
	var strength := 1.0 - smoothstep(18.0, MAX_DROP, drop)
	var radius := FOOT_RADIUS * lerpf(1.0, 0.66, smoothstep(2.0, MAX_DROP, drop))
	if strength <= 0.008 or absf(surface.x - center.x) >= radius:
		hide()
		return
	var left := _edge(space, feet, anchor, slope, center.x - radius) - center.x
	var right := _edge(space, feet, anchor, slope, center.x + radius) - center.x
	if right - left < 1.0:
		hide()
		return
	global_position = center + Vector2(0, SURFACE_OFFSET)
	# El suelo llano conserva exactamente el dibujo de un paso al siguiente:
	# no reconstruir los polígonos salvo si cambian la altura o el recorte.
	if not visible or not is_equal_approx(strength, _strength) or not is_equal_approx(radius, _radius) \
			or not is_equal_approx(left, _left) or not is_equal_approx(right, _right) or not is_equal_approx(slope, _slope):
		_strength = strength
		_radius = radius
		_left = left
		_right = right
		_slope = slope
		queue_redraw()
	show()


func _surface(space: PhysicsDirectSpaceState2D, feet: Vector2, x: float) -> Dictionary:
	# El origen son los pies físicos, no la cabeza. No sombrear la cara
	# inferior de una plataforma unilateral que se está atravesando.
	_ray.from = Vector2(x, feet.y - 2.0)
	_ray.to = Vector2(x, feet.y + MAX_DROP)
	var hit := space.intersect_ray(_ray)
	if not hit.is_empty() and hit.normal.y < -0.65:
		return hit
	return {}


func _on_plane(hit: Dictionary, anchor: Dictionary, slope: float) -> bool:
	if hit.is_empty():
		return false
	var origin: Vector2 = anchor.position
	var sample: Vector2 = hit.position
	return absf(sample.y - origin.y - slope * (sample.x - origin.x)) <= SURFACE_TOLERANCE


func _edge(space: PhysicsDirectSpaceState2D, feet: Vector2, anchor: Dictionary,
		slope: float, limit: float) -> float:
	var from_x: float = anchor.position.x
	var finish := _surface(space, feet, limit)
	# En el mismo collider y misma forma convexa de terreno, bastan sus
	# extremos. Entre tablas distintas comprobamos todo el corto intervalo.
	if _on_plane(finish, anchor, slope) and finish.rid == anchor.rid and finish.shape == anchor.shape:
		return limit
	var steps := maxi(1, ceili(absf(limit - from_x) / EDGE_STEP))
	var inside := from_x
	for step in range(1, steps + 1):
		var sample := lerpf(from_x, limit, float(step) / steps)
		if _on_plane(_surface(space, feet, sample), anchor, slope):
			inside = sample
			continue
		# Afinar el extremo visible sin extender la sombra sobre el vacío.
		var outside := sample
		for iteration in 5:
			var middle := (inside + outside) * 0.5
			if _on_plane(_surface(space, feet, middle), anchor, slope):
				inside = middle
			else:
				outside = middle
		return inside
	return limit


func _draw() -> void:
	# Dos capas del color original, comprimidas sobre la cara del apoyo.
	# Las cotas del polígono se cortan en x; nunca cubre un barranco.
	_ellipse(_radius, Color("16263364"))
	_ellipse(_radius * 33.0 / FOOT_RADIUS, Color("1d222a48"))


func _ellipse(radius: float, color: Color) -> void:
	var start := maxf(-radius, _left)
	var end := minf(radius, _right)
	if end - start < 0.5 or _strength <= 0.008:
		return
	color.a *= _strength
	var polygon := PackedVector2Array()
	for side in [-1.0, 1.0]:
		for i in 17:
			var amount := float(i) / 16.0
			var x := lerpf(start, end, amount if side < 0.0 else 1.0 - amount)
			var thickness := radius * 0.17 * sqrt(maxf(0.0, 1.0 - pow(x / radius, 2.0)))
			var point := Vector2(x, _slope * x + side * thickness)
			if not polygon.is_empty() and (point.is_equal_approx(polygon[-1]) or point.is_equal_approx(polygon[0])):
				continue
			polygon.append(point)
	draw_colored_polygon(polygon, color)
