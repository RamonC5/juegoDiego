extends Node2D
## Un solo torno con dos losas contrapesadas. La posición de las losas no cambia
## el suelo del camino principal; la luz señala el ramal antes de moverlo.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const DECK := preload("res://game/features/levels/biomes/mineral_route_deck.gd")
const SAND := Color("f0c28d")
const SUN := Color("ffedb9")
const PEDAL := Vector2(-68, 600)
const SOURCE := Vector2(-53, 482)
const AXLE_Y := 282.0

var stage: ForestStage
var high_route := false
var lift := 0.0
var left: AnimatableBody2D
var right: AnimatableBody2D
var left_top: Vector2
var right_top: Vector2
var balcony: Rect2
var _seen := false
var _charged := false
var _draw_state := -1.0


func _ready() -> void:
	name = "SolarCounterweights"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = -10
	z_index = -2
	var level := stage.DEFINITION.level_number
	left_top = Vector2(266 - (level - 1) * 5, 345 - (level - 1) * 10)
	right_top = Vector2(437 + (level - 1) * 10, 468 + (level - 1) * 9)
	balcony = Rect2(426 + (level - 1) * 22, 213 - (level - 1) * 13, 184, 27)
	# Repisa baja para observar y salir con normalidad, antes del torno.
	_ledge(Rect2(7, 528, 146, 25))
	_ledge(balcony)
	left = _deck(Vector2(left_top.x, 504.0), 134.0 - (level - 1) * 7.0)
	right = _deck(right_top, 143.0)
	stage.set_meta("route_feature_preview", position + Vector2(287, 600))
	stage.set_meta("route_choice_bounds", Rect2(position.x - 117.0, balcony.position.y, balcony.end.x + 117.0, 600 - balcony.position.y))
	var sites: Dictionary = stage.get_meta("route_feature_pickups", {})
	sites[to_global(balcony.position + Vector2(52.0, -49.0))] = "escalones"
	sites[to_global(balcony.position + Vector2(133.0, -49.0))] = "junto al espejo"
	stage.set_meta("route_feature_pickups", sites)
	stage.biome_respawned.connect(_on_respawn)


func _ledge(rect: Rect2) -> void:
	var spot := Rect2(position + rect.position, rect.size)
	stage._add_platform(spot, false)
	var deck := stage.get_child(-1) as ForestPlatform
	deck.add_to_group("route_choice_support")
	# La repisa fija de observación precede a las piezas móviles en la ruta.
	stage.move_child(deck, get_index())


func _deck(at: Vector2, width: float) -> AnimatableBody2D:
	var deck := DECK.new()
	deck.width = width
	deck.position = at
	add_child(deck)
	return deck


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		return
	var at := to_local(hero.global_position)
	if absf(at.x - PEDAL.x) < 198.0 and absf(at.y - PEDAL.y) < 210.0 and not _seen:
		_seen = true
		stage.hint_requested.emit("Salta sobre el pedal para girar el espejo. La luz cambia de carril y sube la otra losa.")
	if absf(at.x - PEDAL.x) <= 43.0:
		if not hero.is_on_floor():
			if at.y < PEDAL.y - 28.0:
				_charged = true
		elif absf(at.y - PEDAL.y) <= 5.0 and _charged:
			_charged = false
			high_route = not high_route
			queue_redraw()
		else:
			_charged = false
	else:
		_charged = false
	var next := move_toward(lift, float(high_route), delta / 1.18)
	if is_equal_approx(lift, next):
		return
	lift = next
	_move_pair(false)


func _move_pair(resetting: bool) -> void:
	var eased := smoothstep(0.0, 1.0, lift)
	var a := Vector2(left_top.x, lerpf(504.0, left_top.y, eased))
	var b := Vector2(right_top.x, lerpf(right_top.y, 555.0, eased))
	if resetting:
		# Recolocar piezas al reiniciar; no impartir a Diego velocidad acumulada.
		left.sync_to_physics = false
		right.sync_to_physics = false
	left.position = a
	right.position = b
	if resetting:
		left.reset_physics_interpolation()
		right.reset_physics_interpolation()
		left.sync_to_physics = true
		right.sync_to_physics = true
	var render_step := snappedf(lift, 0.035)
	if not is_equal_approx(_draw_state, render_step):
		_draw_state = render_step
		queue_redraw()


func _on_respawn(at: Vector2) -> void:
	_charged = false
	if at.x <= position.x + PEDAL.x:
		_seen = false
		high_route = false
		lift = 0.0
		_move_pair(true)


func _draw() -> void:
	# La obra está sujeta al suelo y sus cuerdas van a los dos contrapesos
	# reales; el rayo jamás apunta a una decoración sin función.
	var a := Vector2(left_top.x, AXLE_Y + 4)
	var b := Vector2(right_top.x, AXLE_Y + 4)
	var eased := smoothstep(0.0, 1.0, lift)
	var end_a := Vector2(left_top.x, lerpf(504.0, left_top.y, eased))
	var end_b := Vector2(right_top.x, lerpf(right_top.y, 555.0, eased))
	var cross := Rect2(a.x - 24, AXLE_Y - 15, b.x - a.x + 48, 29)
	var voussoir := cross.size.x / 3.0
	for i in 3:
		var block := Rect2(cross.position + Vector2(i * voussoir, 0), Vector2(voussoir - 1.0, cross.size.y))
		_stone(block, 0.11 + 0.16 * i, Color("e6c6a9"))
	for axle: Vector2 in [a, b]:
		var plinth := Rect2(axle.x - 23, 578, 46, 22)
		_stone(plinth, 0.17, Color("dfc5a5"))
		for row in 6:
			var y := axle.y + 13.0 + row * 46.5
			var width := 28.0 + row * 1.8
			var pier := Rect2(axle.x - width * 0.5, y, width, minf(45.0, 582.0 - y))
			_stone(pier, 0.10 + 0.12 * (row % 3), Color("e2be97"))
		for y: float in [401.0, 520.0]:
			ART.slab(self, Rect2(axle.x - 20, y, 40, 8), ART.BRONZE, Color("c29b73"))
	for i in 2:
		var axle: Vector2 = a if i == 0 else b
		var hanging: Vector2 = end_a if i == 0 else end_b
		var pin := axle + Vector2(0, 4)
		var cord := PackedVector2Array([pin + Vector2(-5, 1), hanging + Vector2(-25, 4),
			hanging + Vector2(25, 4), pin + Vector2(5, 1)])
		draw_line(cord[0], cord[1], Color("624939"), 5.0, true)
		draw_line(cord[2], cord[3], Color("624939"), 5.0, true)
		draw_line(cord[0] - Vector2(1, 0), cord[1] - Vector2(1, 0), Color("dcb687"), 1.5, true)
		draw_line(cord[2] + Vector2(1, 0), cord[3] + Vector2(1, 0), Color("dcb687"), 1.5, true)
		for tooth in 8:
			var ray := Vector2.from_angle(float(tooth) * TAU / 8.0 + eased * PI)
			draw_line(axle + ray * 14, axle + ray * 21, Color("643835"), 7.0, true)
			draw_line(axle + ray * 15, axle + ray * 20, SAND, 4.2, true)
		ART.rivet(self, axle, 16, SAND.darkened(0.19))
		draw_arc(axle, 11, ease(lift, 0.62) * TAU, ease(lift, 0.62) * TAU + PI * 0.85, 16, SUN, 2.0, true)
	var beam_to := a if high_route else b
	draw_line(SOURCE, beam_to, Color(1.0, 0.72, 0.30, 0.23), 17.0, true)
	draw_line(SOURCE, beam_to, SUN, 2.8, true)
	ART.rivet(self, beam_to, 8.5, Color("fbc36b"))
	var shaft := Rect2(SOURCE.x - 8, SOURCE.y + 8, 17, 107)
	_stone(shaft, 0.47, Color("a9886e"))
	ART.slab(self, Rect2(SOURCE + Vector2(-14, 14), Vector2(28, 12)), ART.BRONZE, SAND)
	ART.slab(self, Rect2(SOURCE + Vector2(-15, 91), Vector2(30, 13)), ART.BRONZE, SAND)
	var host: Node = stage.get_parent() if is_instance_valid(stage) else null
	var reduced: bool = is_instance_valid(host) and "settings" in host and is_instance_valid(host.settings) and host.settings.menu_reduced_motion
	_profile_mirror(float(high_route) if reduced else eased)
	var press := 0.0 if reduced else 4.0 * eased * (1.0 - eased)
	var tread := Rect2(PEDAL - Vector2(45, 10 - press * 3.0), Vector2(90, 8))
	ART.slab(self, tread, ART.BRONZE, SAND)
	draw_line(tread.position + Vector2(6, 1), Vector2(tread.end.x - 6, tread.position.y + 1), SUN, 2.6, true)
	for x in [-32, 32]:
		ART.rivet(self, tread.get_center() + Vector2(x, 0), 3.0, SAND)
	var foot := tread.get_center()
	var notch := PackedVector2Array([foot + Vector2(-11, -9), foot, foot + Vector2(11, -9)])
	draw_polyline(notch, Color("4a2325"), 6.0, true)
	draw_polyline(notch, SUN, 3.0, true)


func _profile_mirror(eased: float) -> void:
	# La cuna de bronce sigue al torno. La salida del rayo marca el destino al instante.
	var angle := lerpf(0.88, 0.53, eased)
	draw_set_transform(SOURCE, angle)
	var frame := PackedVector2Array([Vector2(-31, -4), Vector2(-24, -10),
		Vector2(24, -10), Vector2(31, -4), Vector2(25, 8), Vector2(11, 12),
		Vector2(0, 17), Vector2(-11, 12), Vector2(-25, 8)])
	ART.facet(self, frame, Rect2(-31, -10, 62, 27), ART.BRONZE, Color("fff3bc"), Color("945036"))
	draw_polyline(frame, Color("562933"), 2.6, true)
	draw_line(frame[1], frame[2], SUN, 2.8, true)
	var pane := PackedVector2Array([Vector2(-24, -6), Vector2(24, -6), Vector2(18, 5), Vector2(-18, 5)])
	draw_polygon(pane, PackedColorArray([Color("f6fffe"), Color("77f1ff"), Color("24709b"), Color("5875b6")]))
	draw_line(pane[2], pane[3], Color("ffe790"), 1.8, true)
	var streak := lerpf(-12, 12, eased)
	for shift: float in [-5.0, 0.0]:
		draw_line(Vector2(streak + shift, 4), Vector2(streak + shift + 4, -5),
			Color("f5ffffe4"), 1.6 if shift < 0 else 4.2, true)
	for x in [-26, 26]:
		ART.rivet(self, Vector2(x, -1), 4.8, SAND)
	ART.rivet(self, Vector2(0, 10), 5.2, Color("52d9d4"))
	draw_set_transform(Vector2.ZERO)


func _stone(rect: Rect2, offset: float, tint: Color) -> void:
	var a := rect.position
	var b := rect.end
	var chip := minf(6, rect.size.x * 0.2)
	var corners := PackedVector2Array([a + Vector2(chip, 0), Vector2(b.x - chip, a.y),
		Vector2(b.x, a.y + chip), b - Vector2(0, chip), b - Vector2(chip, 0),
		Vector2(a.x + chip, b.y), Vector2(a.x, b.y - chip), a + Vector2(0, chip)])
	ART.sandstone(self, corners, rect, offset, tint.lightened(0.38), tint.darkened(0.33))
