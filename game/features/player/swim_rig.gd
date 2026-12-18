extends Node2D
## Malla 2D puramente visual, articulada sobre el primer fotograma de Diego.
## Las coordenadas de las piezas y articulaciones están en píxeles de la hoja
## original: conservar UV reutiliza las texturas y el material del vestuario.

const ATLAS: Texture2D = preload("res://game/assets/textures/characters/diego/idle_v001.png")
const BASE := Vector2(347, 624)
const SCALE := 0.192
const SHOULDER := Vector2(289, 276)
const ELBOW := Vector2(275, 351)
const WRIST := Vector2(275, 410)
const FIST := Vector2(281, 424)
const FAR_SHOULDER_OFFSET := Vector2(90, 2)
const NEAR_HIP := Vector2(327, 408)
const FAR_HIP := Vector2(375, 414)
const NEAR_KNEE := Vector2(290, 485)
const FAR_KNEE := Vector2(375, 487)
const NEAR_ANKLE := Vector2(276, 552)
const FAR_ANKLE := Vector2(372, 548)
const BODY := [Vector2(224, 29), Vector2(446, 29), Vector2(445, 222), Vector2(388, 232),
	Vector2(412, 276), Vector2(423, 372), Vector2(404, 395), Vector2(386, 416),
	Vector2(358, 425), Vector2(307, 407), Vector2(295, 377), Vector2(303, 332),
	Vector2(307, 302), Vector2(307, 272), Vector2(285, 252), Vector2(240, 260), Vector2(224, 209)]
# Cada fila es el extremo izquierdo y derecho de una sección de la silueta.
# Las tiras se solapan con el torso, no con la otra extremidad.
const ARM := [Vector3(247, 308, 242), Vector3(247, 312, 271), Vector3(247, 319, 302),
	Vector3(252, 303, 320), Vector3(248, 297, 347), Vector3(249, 297, 363),
	Vector3(248, 293, 387), Vector3(241, 302, 405), Vector3(247, 310, 428),
	Vector3(253, 307, 448)]
const NEAR_LEG := [Vector3(305, 362, 404), Vector3(311, 354, 427), Vector3(282, 351, 453),
	Vector3(265, 348, 477), Vector3(252, 339, 496), Vector3(242, 324, 517),
	Vector3(234, 320, 540), Vector3(230, 339, 565), Vector3(223, 355, 592),
	Vector3(220, 355, 626)]
const FAR_LEG := [Vector3(340, 403, 410), Vector3(339, 408, 433), Vector3(342, 414, 461),
	Vector3(345, 417, 484), Vector3(346, 411, 510), Vector3(343, 416, 532),
	Vector3(342, 441, 560), Vector3(340, 475, 585), Vector3(341, 475, 618)]
const GRIP := Vector2(405, 292)

var _arms: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _legs: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _scull: float
var grip_position: Vector2
var wrist_positions := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var ankle_positions := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var elbow_positions := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var knee_positions := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])


func show_pose(cycle: float, effort: float, carrying: bool, gear: Material) -> void:
	material = gear
	# Recuperación corta con codo flexionado, alcance largo y empuje más lento.
	# La brazada contralateral va a medio ciclo y las patadas a doble ritmo.
	_scull = sin(cycle) * (1.0 - effort) * 2.4
	for side in 2:
		var phase := fposmod(cycle / TAU + side * 0.5, 1.0)
		var pulse := cycle * 2.0 + side * PI
		var pull := smoothstep(0.0, 0.54, phase)
		var recover := smoothstep(0.54, 1.0, phase)
		var reach := lerpf(2.68, 0.27, pull) + 2.41 * recover
		var bend := 0.10 + sin(pull * PI) * 1.0 + sin(recover * PI) * 0.91
		_arms[side] = Vector3(lerpf(0.82 + sin(cycle + side * PI) * 0.30,
			reach, effort), lerpf(0.62, bend, effort), 0.11 * sin(cycle + side * PI))
		_legs[side] = Vector3(sin(pulse) * lerpf(0.15, 0.36, effort),
			lerpf(0.12, 0.52, effort) * (0.53 + 0.47 * cos(pulse - 0.87)),
			0.19 * sin(pulse - 1.31))
	if carrying:
		_arms[0] = _holding_angles()
	_measure()
	visible = true
	queue_redraw()


func _holding_angles() -> Vector3:
	# La mano que sostiene el objeto no sigue la brazada: hombro y codo se
	# ajustan al agarre anatómico, mientras el otro brazo y las piernas nadan.
	var delta := GRIP - SHOULDER
	var upper := (ELBOW - SHOULDER).length()
	var lower := (FIST - ELBOW).length()
	var bend := acos(clampf((delta.length_squared() - upper * upper - lower * lower) /
		(2.0 * upper * lower), -1.0, 1.0))
	var base_upper := (ELBOW - SHOULDER).angle()
	var base_lower := (FIST - ELBOW).angle()
	var shoulder_angle := delta.angle() - atan2(lower * sin(bend), upper + lower * cos(bend)) - base_upper
	return Vector3(shoulder_angle, bend + base_upper - base_lower, 0.0)


func _measure() -> void:
	for side in 2:
		var far := side == 1
		var offset := FAR_SHOULDER_OFFSET if far else Vector2.ZERO
		var hip := FAR_HIP if far else NEAR_HIP
		var knee := FAR_KNEE if far else NEAR_KNEE
		var ankle := FAR_ANKLE if far else NEAR_ANKLE
		elbow_positions[side] = _local(SHOULDER + (ELBOW - SHOULDER).rotated(_arms[side].x) + offset)
		wrist_positions[side] = _local(_skin(WRIST, SHOULDER, ELBOW, WRIST, _arms[side]) + offset)
		knee_positions[side] = _local(hip + (knee - hip).rotated(_legs[side].x))
		ankle_positions[side] = _local(_skin(ankle, hip, knee, ankle, _legs[side]))
	grip_position = _local(_skin(FIST, SHOULDER, ELBOW, WRIST, _arms[0]))


func _local(at: Vector2) -> Vector2:
	return (at - BASE + Vector2(0, _scull)) * SCALE


func _skin(at: Vector2, joint1: Vector2, joint2: Vector2, joint3: Vector2, angles: Vector3) -> Vector2:
	# Una banda continua de vértices reparte la flexión en cada articulación,
	# en lugar de dejar huecos uniendo dos sprites rígidos.
	var lower := joint2 + (at - joint2).rotated(angles.y)
	var foot := joint3 + (at - joint3).rotated(angles.z)
	foot = joint2 + (foot - joint2).rotated(angles.y)
	var blend := at.lerp(lower, smoothstep(joint2.y - 20.0, joint2.y + 20.0, at.y))
	blend = blend.lerp(foot, smoothstep(joint3.y - 16.0, joint3.y + 22.0, at.y))
	return joint1 + (blend - joint1).rotated(angles.x)


func _draw() -> void:
	_strip(ARM, SHOULDER, ELBOW, WRIST, _arms[1], FAR_SHOULDER_OFFSET)
	_strip(FAR_LEG, FAR_HIP, FAR_KNEE, FAR_ANKLE, _legs[1])
	_strip(NEAR_LEG, NEAR_HIP, NEAR_KNEE, NEAR_ANKLE, _legs[0])
	_face(BODY)
	_strip(ARM, SHOULDER, ELBOW, WRIST, _arms[0])


func _face(points: Array) -> void:
	var shape := PackedVector2Array()
	var uv := PackedVector2Array()
	for point: Vector2 in points:
		shape.append(_local(point))
		uv.append(point / ATLAS.get_size())
	draw_polygon(shape, PackedColorArray([Color.WHITE]), uv, ATLAS)


func _strip(rows: Array, first: Vector2, second: Vector2, third: Vector2,
		angles: Vector3, offset := Vector2.ZERO) -> void:
	for index in range(rows.size() - 1):
		var top: Vector3 = rows[index]
		var bottom: Vector3 = rows[index + 1]
		var a := Vector2(top.x, top.z)
		var b := Vector2(top.y, top.z)
		var c := Vector2(bottom.y, bottom.z)
		var d := Vector2(bottom.x, bottom.z)
		_triangle([a, b, d], first, second, third, angles, offset)
		_triangle([b, c, d], first, second, third, angles, offset)


func _triangle(points: Array, first: Vector2, second: Vector2, third: Vector2,
		angles: Vector3, offset: Vector2) -> void:
	var shape := PackedVector2Array()
	var uv := PackedVector2Array()
	for point: Vector2 in points:
		shape.append(_local(_skin(point, first, second, third, angles) + offset))
		uv.append(point / ATLAS.get_size())
	draw_polygon(shape, PackedColorArray([Color.WHITE]), uv, ATLAS)
