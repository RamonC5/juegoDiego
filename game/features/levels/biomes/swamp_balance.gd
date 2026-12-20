extends Node2D
## Rampa de raíces sobre un gozne. La pendiente se decide por el peso;
## en 6-3, un barril en el cesto mantiene el extremo derecho abajo.
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const HALF := 160.0
const LEVER_Y := 488.0
const LEVER_X := 398.0
const BASKET := Vector2(652, 542)
const THROW_PAD := 406.0
const BARK := Color("75563d")
const ROPE := Color("c9a477")

class Basket extends StaticBody2D:
	var mechanism: Node2D

	func receive_thrown_hit(object: ThrowableObject) -> void:
		if object == mechanism.ammo and object.can_cause_thrown_damage():
			mechanism._seat_ammo.call_deferred(object)


var stage: ForestStage
var number: int
var lever: AnimatableBody2D
var basket: Basket
var socket: Marker2D
var ammo: ThrowableObject
var upper: ForestPlatform
var upper_collider: CollisionShape2D
var lever_x := LEVER_X
var angle := 0.0
var stop_angle: float
var locked := false
var warned := false
var _load := 0.0
var _bridge_open := 0.0


static func install(target: ForestStage, x: float) -> bool:
	var n := target.DEFINITION.level_number
	# La copa de la última liana oscila sobre la alternativa histórica de 6-1.
	# Enseñar el balancín ya en la siguiente bancada, sin capturar el salto.
	if n == 1:
		x += 1000.0
	var width: float = [768.0, 855.0, 857.0][n - 1]
	# No trasladar el recorrido ni interceptar el suelo si cambia la autoría.
	if not target.DEFINITION.ground_sections.any(func(bank: Rect2) -> bool:
			return is_equal_approx(bank.position.y, 600.0) and bank.position.x <= x - 25.0 and bank.end.x >= x + width + 25.0):
		return false
	var choice := new()
	choice.name = "MangroveBalance"
	choice.stage = target
	choice.number = n
	choice.position.x = x
	# El primer apoyo es estable y se puede descubrir con un salto simple.
	target._add_platform(Rect2(x + 54, 524, 173, 28), false)
	target.get_child(-1).add_to_group("route_choice_support")
	target.add_child(choice)
	target.set_meta(&"route_choice_bounds", Rect2(x, 190, width, 410))
	target.set_meta(&"route_feature_preview", Vector2(x + 390, 600))
	var points: Dictionary = target.get_meta(&"route_feature_pickups", {})
	match n:
		1: points[Vector2(x + 639, 405)] = "rampa de raíces"
		2: points[Vector2(x + 245, 337)] = "raíz alta"
		3:
			points[Vector2(x + 233, 254)] = "contrapeso de manglar"
			points[Vector2(x + 140, 246)] = "contrapeso de manglar"
	target.set_meta(&"route_feature_pickups", points)
	return true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = -14
	z_index = -1
	stop_angle = [0.26, 0.34, 0.38][number - 1]
	# 6-1 deja libre el arco del Nenúflig: el tronco termina antes de su
	# patrulla y el desembarco queda bajo su vuelo, incluso en los extremos.
	if number == 1:
		lever_x = 308.0
	var slab := AnimatableBody2D.new()
	slab.position = Vector2(lever_x, LEVER_Y)
	slab.collision_layer = 1
	slab.collision_mask = 0
	slab.sync_to_physics = true
	var fixture := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(HALF * 2.0, 23)
	fixture.shape = shape
	fixture.position.y = 11.5
	fixture.one_way_collision = true
	fixture.one_way_collision_margin = 8.0
	slab.add_child(fixture)
	add_child(slab)
	slab.add_to_group("route_choice_support")
	lever = slab
	if number == 1:
		_add_ledge(Rect2(562, 532, 203, 30))
	elif number == 2:
		_add_ledge(Rect2(115, 377, 180, 27))
		_add_ledge(Rect2(636, 453, 205, 28))
	else:
		# La cesta baja, el cabo se tensa y abate la pasarela alta.
		upper = _add_ledge(Rect2(108, 300, 207, 27))
		upper_collider = upper.get_child(0) as CollisionShape2D
		upper_collider.disabled = true
		upper.hide()
		_add_ledge(Rect2(713, 444, 132, 27))
		_install_basket()
	stage.biome_respawned.connect(_reset_after)
	queue_redraw()


func _add_ledge(rect: Rect2) -> ForestPlatform:
	# Los apoyos son hijos directos del nivel: el distribuidor de colección
	# ya reconoce el suelo físico y puede descartar puntos dentro de él.
	rect.position += position
	stage._add_platform(rect, false)
	var ledge := stage.get_child(-1) as ForestPlatform
	ledge.add_to_group("route_choice_support")
	return ledge


func _install_basket() -> void:
	basket = Basket.new()
	basket.mechanism = self
	basket.position = BASKET
	# El borde captura objetos lanzados, no al jugador que corre por abajo.
	basket.collision_layer = 64
	basket.collision_mask = 0
	var fixture := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(59, 42)
	fixture.shape = shape
	fixture.position.y = 10.0
	basket.add_child(fixture)
	add_child(basket)
	socket = Marker2D.new()
	socket.position = BASKET + Vector2(4, 10)
	add_child(socket)
	ammo = ThrowableObject.new()
	ammo.definition = ThrowableCatalog.DEFINITIONS[0]
	ammo.position = position + Vector2(THROW_PAD, 574)
	ammo.respawn_delay = 3.2
	ammo.recovery_bounds = Rect2(position.x - 330.0, 230.0, 1490, 670)
	stage.add_child(ammo)
	# No insertar en object_stations: se indexa por los recursos de autoría.
	# La señal de reaparición restaura este puesto junto a su mecanismo.


func _seat_ammo(object: ThrowableObject) -> void:
	if locked or not is_instance_valid(object) or not object.can_be_picked_up():
		return
	object.pick_up(socket)
	locked = true
	basket.collision_layer = 0
	stage.hint_requested.emit("¡El cesto pesa! La cuerda mantiene baja la punta derecha. Sube al tronco y vuelve por él hacia la pasarela alta.")
	queue_redraw()


func _on_lever(hero: DiegoPlayer) -> bool:
	if not hero.is_on_floor():
		return false
	for i in hero.get_slide_collision_count():
		if hero.get_slide_collision(i).get_collider() == lever:
			return true
	return false


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		return
	var near := absf(hero.position.x - (position.x + lever_x)) < 860.0
	if not near and is_zero_approx(angle):
		return
	var feet := to_local(hero.global_position)
	if not warned and near and feet.x > -95 and feet.x < 860.0:
		warned = true
		var lesson: String = [
			"TRONCO BASCULANTE · Pisa un extremo: el otro se levanta. Puedes seguir por el suelo.",
			"TRONCO BASCULANTE · Carga el extremo derecho y cruza al izquierdo antes de que baje. La repisa alta queda a tu izquierda.",
			"CESTA DE CONTRAPESO · Recoge el barril en la estera y lánzalo al cesto. Así la pasarela alta quedará fijada.",
		][number - 1]
		stage.hint_requested.emit(lesson)
	var bias := clampf((feet.x - lever_x) / (HALF * 0.59), -1.0, 1.0) if _on_lever(hero) else 0.0
	# En la segunda aventura se dispone de un instante para remontar a
	# pie desde el extremo que se hunde. Sin carga el gozne vuelve al centro.
	var old := angle
	var old_bridge := _bridge_open
	_bridge_open = move_toward(_bridge_open, 1.0 if locked else 0.0, delta * 2.8)
	if is_instance_valid(upper_collider) and old_bridge < 1.0 and _bridge_open >= 1.0:
		upper_collider.set_deferred(&"disabled", false)
	if locked:
		_load = 1.0
		angle = move_toward(angle, stop_angle, delta * 1.65)
	elif number == 2 and (bias > 0.55 or _load > 0.0):
		_load = 1.50 if bias > 0.55 else move_toward(_load, 0.0, delta)
		angle = move_toward(angle, stop_angle, delta * 1.55)
	else:
		angle = move_toward(angle, bias * stop_angle, delta * 1.55)
	# El cuerpo de animación se rota en física: pies y dibujo comparten el
	# mismo apoyo. No reparentar al jugador, ni sumar velocidad manualmente.
	if not is_equal_approx(angle, old):
		lever.rotation = angle
	if not is_equal_approx(angle, old) or not is_equal_approx(_bridge_open, old_bridge):
		queue_redraw()


func _reset_after(at: Vector2) -> void:
	if at.x >= position.x + 850.0:
		return
	_load = 0.0
	_bridge_open = 0.0
	angle = 0.0
	lever.rotation = 0.0
	lever.reset_physics_interpolation()
	if locked:
		ammo.release(1.0, Vector2.ZERO, false)
		ammo.reset_to_spawn()
		locked = false
		basket.set_deferred(&"collision_layer", 64)
		upper_collider.set_deferred(&"disabled", true)
		upper.hide()
	if is_instance_valid(ammo):
		ammo.reset_to_spawn()
	queue_redraw()


func _draw() -> void:
	var pivot := Vector2(lever_x, LEVER_Y)
	var hinge := PackedVector2Array([pivot + Vector2(-60, 110), pivot + Vector2(-16, 5),
		pivot + Vector2(16, 5), pivot + Vector2(50, 110)])
	ART.facet(self, hinge, Rect2(pivot + Vector2(-61, 4), Vector2(112, 108)), ART.MANGROVE, Color("c1a787"), Color("75624a"))
	for side in [-1, 1]:
		var rootline := PackedVector2Array([pivot + Vector2(side * 28, 76), pivot + Vector2(side * 52, 97),
			pivot + Vector2(side * 85, 111)])
		draw_polyline(rootline, Color("594633"), 9, true)
		draw_polyline(rootline, Color("a28557"), 3, true)
	draw_set_transform(pivot, angle)
	var face := PackedVector2Array([Vector2(-HALF, 0), Vector2(HALF, 0),
		Vector2(HALF - 11, 24), Vector2(36, 31), Vector2(-70, 26), Vector2(-HALF + 13, 19)])
	ART.facet(self, face, Rect2(-HALF, 0, HALF * 2, 31), ART.MANGROVE, Color("e1c49a"), Color("80654f"))
	ART.physical_edge(self, Vector2(-HALF + 7, 0), Vector2(HALF - 8, 0), Color("52632e"), Color("c5dc73"))
	# Herrajes en espiga indican qué extremo presionar; el izquierdo queda libre en la segunda ruta.
	for side: int in [-1, 1]:
		var binding := Vector2(side * 125, 10)
		var cord := PackedVector2Array([binding + Vector2(-8, -9), binding + Vector2(8, 12)])
		draw_polyline(cord, BARK.darkened(0.52), 5.0, true)
		draw_polyline(cord, ROPE.lightened(0.38), 2.4, true)
		if number == 3 or (side < 0 and number == 2):
			continue
		var mark := Vector2(side * 89, 11)
		var cut := PackedVector2Array([mark + Vector2(-11, -3), mark + Vector2(0, 5), mark + Vector2(11, -3)])
		draw_polyline(cut, Color("351e21"), 6.0, true)
		draw_polyline(cut, Color("ffe6a0"), 3.3, true)
	for x in [-134.0, -117.0, 117.0, 134.0]:
		draw_line(Vector2(x - 3, -1), Vector2(x + 4, 23), ROPE, 3.1, true)
	for x in [-145.0, -62.0, 62.0, 145.0]:
		ART.rivet(self, Vector2(x, 14), 3.1, BARK)
	draw_set_transform(Vector2.ZERO)
	ART.rivet(self, pivot + Vector2(0, 15), 9, Color("b18c5a"))
	if number == 3:
		_draw_basket(pivot)


func _draw_basket(pivot: Vector2) -> void:
	var mast := BASKET + Vector2(0, -56)
	var outside := BASKET + Vector2(41, 58)
	ART.slab(self, Rect2(outside.x - 9, mast.y, 17, outside.y - mast.y), ART.MANGROVE, Color("a49772"))
	var cable := PackedVector2Array([pivot + Vector2(HALF * 0.78, 20).rotated(angle),
		mast + Vector2(-37, 0 if locked else 8), mast, BASKET])
	draw_polyline(cable, BARK, 4.0, true)
	draw_polyline(cable, ROPE, 1.9, true)
	ART.rivet(self, mast, 6, Color("d2b88c"))
	var shell := PackedVector2Array([BASKET + Vector2(-35, 3), BASKET + Vector2(36, 3),
		BASKET + Vector2(23, 36), BASKET + Vector2(-23, 36)])
	ART.facet(self, shell, Rect2(BASKET + Vector2(-35, 2), Vector2(71, 34)), ART.MANGROVE, Color("d4b68c"), Color("8c6441"))
	draw_line(shell[0], shell[1], ROPE, 4, true)
	for i in 7:
		var s := float(i + 1) / 8.0
		draw_line(shell[0].lerp(shell[1], s), shell[3].lerp(shell[2], s), ROPE.darkened(0.17), 1.4, true)
	for row in 3:
		var ratio := float(row + 1) * 0.24
		var start := shell[0].lerp(shell[3], ratio)
		var end := shell[1].lerp(shell[2], ratio)
		draw_line(start, end, BARK.darkened(0.36), 4, true)
		draw_line(start, end, ROPE.lightened(0.18), 1.8, true)
	if locked:
		var clasp := BASKET + Vector2(0, 18)
		ART.rivet(self, clasp, 10, ROPE)
		var check := PackedVector2Array([clasp + Vector2(-6, -1), clasp + Vector2(-1, 4), clasp + Vector2(7, -5)])
		draw_polyline(check, Color("2a2533"), 5, true)
		draw_polyline(check, Color("cdffb0"), 2.5, true)
	ART.slab(self, Rect2(THROW_PAD - 34, 593, 68, 7), ART.MANGROVE, Color("d6bd80"))
	var hinge := Vector2(108, 300)
	var pole := PackedVector2Array([hinge + Vector2(-9, -18), hinge + Vector2(9, -18),
		hinge + Vector2(24, 300), hinge + Vector2(-22, 300)])
	ART.facet(self, pole, Rect2(hinge + Vector2(-22, -18), Vector2(46, 318)), ART.MANGROVE,
		Color("ad9976"), Color("7d774b"))
	var pitch := lerpf(-1.23, 0.0, smoothstep(0.0, 1.0, _bridge_open))
	var top := hinge + Vector2(206, 3).rotated(pitch)
	var lifeline := PackedVector2Array([top, hinge + Vector2(-2, -23), Vector2(203, 530),
		pivot + Vector2(-22, 30)])
	draw_polyline(lifeline, BARK, 4.0, true)
	draw_polyline(lifeline, ROPE, 1.9, true)
	draw_set_transform(hinge, pitch)
	var gate := PackedVector2Array([Vector2.ZERO, Vector2(207, 0), Vector2(198, 20),
		Vector2(79, 28), Vector2(9, 20)])
	ART.facet(self, gate, Rect2(0, 0, 207, 28), ART.MANGROVE, Color("dbc296"), Color("896e54"))
	draw_line(Vector2(0, 0), Vector2(207, 0), Color("a6ab70"), 2.5, true)
	for x in [9.0, 49.0, 97.0, 146.0, 187.0]:
		draw_line(Vector2(x, 2), Vector2(x + 4, 17), Color("8a7554"), 2.1, true)
		ART.rivet(self, Vector2(x + 3, 10), 2.8, ROPE)
	draw_set_transform(Vector2.ZERO)
	ART.rivet(self, hinge + Vector2(2, 8), 6.7, ROPE)
