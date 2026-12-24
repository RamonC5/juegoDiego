extends "res://game/features/player/swim_rig.gd"
## W7: visual articulation of the *same painted Diego*. The existing SwimRig
## remains unchanged in Coral, legacy gliding and Alisol. The load sockets
## and brakes are derived from the exact mesh vertices, not world physics.
const FABRIC := preload("res://game/features/levels/biomes/mechanism_material.gd")
const SEAT_SHADE := Color("51463d")
const WEBBING := Color("866444")
const WEBBING_LIGHT := Color("d5b889")
const BUCKLE := Color("c4a26e")
var load_positions := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])


func show_flight_pose(cycle: float, brake: float, extension: float, lift: float,
		gear: Material, reduced: bool) -> void:
	_apply_gear(gear)
	_wind = Vector2.ZERO if reduced else Vector2(-4.0 + sin(cycle * 1.75) * 4.0,
		-2.0 + sin(cycle * 2.0 - 0.6) * (4.0 + lift * 2.0))
	if reduced:
		cycle = 0.0
	_carrying = false
	_paraglider_gripping = true
	_key_gripping = false
	_water_light = Color.WHITE
	_far_light = Color("dce5ef")
	_body_width = 1.0
	_scull = sin(cycle) * 1.6
	# The eyes stay on the horizon as the torso reclines. Independent
	# brake hands move downward on the inside of a turn.
	_head_pitch = 0.36 + sin(cycle * 0.91) * 0.025
	var near_drop := maxf(-brake, 0.0) * 35.0
	var far_drop := maxf(brake, 0.0) * 35.0
	_arms[0] = _arm_angles(Vector2(-85.0, -89.0 + near_drop + sin(cycle) * 2.0), -0.07)
	_arms[1] = _arm_angles(Vector2(-111.0, -66.0 + far_drop + sin(cycle + 0.6) * 2.0), 0.06)
	# Femur rotates from the actual hip; bent knees and forward feet,
	# no swimming cycle, no scale or alteration of collision.
	for side in 2:
		var f := 0.04 * sin(cycle + side * 0.65)
		var hip := lerpf(-0.15, -1.10 if side == 0 else -1.26, extension)
		var bend := lerpf(0.18, 0.88 if side == 0 else 0.72, extension)
		_legs[side] = Vector3(hip + f, bend, lerpf(0.1, -0.23, extension))
	_measure()
	# The two strap attachment points lie on either side of the hip belt.
	# These same points are used by the wing to terminate the risers.
	load_positions[0] = _local(Vector2(312.0, 389.0))
	load_positions[1] = _local(Vector2(396.0, 389.0))
	show()
	queue_redraw()


func load_socket(index: int) -> Vector2:
	return load_positions[clampi(index, 0, 1)]


func _draw() -> void:
	# Rear textile seat under the hips; existing illustrated canvas material
	# is mapped across the sling. It does not replace the required new wing.
	var left := load_positions[0]
	var right := load_positions[1]
	var back := _local(Vector2(284.0, 369.0))
	var base := _local(Vector2(299.0, 440.0))
	var under := _local(Vector2(389.0, 453.0))
	var fore := _local(Vector2(416.0, 416.0))
	var seat := PackedVector2Array([back, left, right, fore, under, base])
	var area := Rect2(back, Vector2.ZERO)
	for point in seat:
		area = area.expand(point)
	FABRIC.facet(self, seat, area, FABRIC.SAILCLOTH, Color("ab8c6e"), SEAT_SHADE)
	draw_polyline(PackedVector2Array([back, base, under, fore]), SEAT_SHADE, 2.5, true)
	_draw_arm(_arms[1], true, true)
	_strip(FAR_LEG, FAR_HIP, FAR_KNEE, FAR_ANKLE, _legs[1], false, true)
	_strip(NEAR_LEG, NEAR_HIP, NEAR_KNEE, NEAR_ANKLE, _legs[0])
	_face(HEAD)
	_torso(BODY)
	# Front webbing is rig overlay, not a reskinned piece of clothing.
	_webbing(PackedVector2Array([_local(Vector2(321.0, 281.0)), _local(Vector2(338.0, 342.0)), left]), 3.2)
	_webbing(PackedVector2Array([_local(Vector2(393.0, 280.0)), _local(Vector2(389.0, 344.0)), right]), 3.2)
	_webbing(PackedVector2Array([left, _local(Vector2(355.0, 398.0)), right]), 4.4)
	for side in 2:
		var hip := hip_positions[side]
		var knee := knee_positions[side]
		var across := (knee - hip).normalized().orthogonal() * 4.5
		var loop := hip.lerp(knee, 0.23)
		_webbing(PackedVector2Array([loop - across, loop + across]), 3.6)
		var at := load_positions[side]
		draw_arc(at, 2.9, 0.0, TAU, 12, SEAT_SHADE, 2.0, true)
		draw_arc(at, 2.9, -2.9, 1.35, 10, BUCKLE, 1.3, true)
	_draw_arm(_arms[0], false, true)


func _webbing(points: PackedVector2Array, width: float) -> void:
	draw_polyline(points, SEAT_SHADE, width + 1.2, true)
	draw_polyline(points, WEBBING, width, true)
	draw_polyline(points, WEBBING_LIGHT, 0.8, true)
