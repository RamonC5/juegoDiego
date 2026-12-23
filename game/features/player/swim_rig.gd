extends Node2D
## Malla 2D puramente visual, articulada sobre el primer fotograma de Diego.
## Las coordenadas de las piezas y articulaciones están en píxeles de la hoja
## original: conservar UV reutiliza las texturas y el material del vestuario.

const ATLAS: Texture2D = preload("res://game/assets/textures/characters/diego/idle_v001.png")
const HAND_ATLAS: Texture2D = preload("res://game/assets/textures/characters/diego/jump_v001.png")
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
const NECK := Vector2(347, 231)
const HEAD := [Vector3(219, 447, 25), Vector3(218, 449, 74),
	Vector3(220, 447, 130), Vector3(227, 442, 174), Vector3(233, 425, 203),
	Vector3(240, 396, 222), Vector3(240, 399, 239)]
const BODY := [Vector2(240, 239), Vector2(324, 239), Vector2(330, 228),
	Vector2(374, 228), Vector2(399, 239),
	Vector2(412, 276), Vector2(423, 372), Vector2(404, 395), Vector2(386, 416),
	Vector2(358, 425), Vector2(307, 407), Vector2(295, 377), Vector2(303, 332),
	Vector2(307, 302), Vector2(307, 272), Vector2(285, 252), Vector2(240, 260)]
# Recorrido de la palma, respecto al hombro. Adelante es -Y. Entrada y
# alcance, agarre y tracción hacia cadera por debajo, recobro por otro arco.
const HAND_PATH := [Vector2(-13, -143), Vector2(-4, -145), Vector2(34, -107),
	Vector2(58, -45), Vector2(47, 49), Vector2(11, 138), Vector2(-49, 118),
	Vector2(-96, 61), Vector2(-91, -43), Vector2(-51, -116)]
const CARRY_REACH := Vector2(112, 16)
# Palma extendida de la pose aprobada de aterrizaje. La unión vive en
# la misma muñeca y queda cubierta por 2–3 px de antebrazo.
const OPEN_SOCKET := Vector2(1085, 1108)
const OPEN_HAND := [Vector2(1067, 1107), Vector2(1091, 1096), Vector2(1118, 1111),
	Vector2(1164, 1128), Vector2(1160, 1152), Vector2(1072, 1150)]
# Cada fila es el extremo izquierdo y derecho de una sección de la silueta.
# Las tiras se solapan con el torso, no con la otra extremidad.
const FOREARM_END := Vector3(247, 301, 412)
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

var _arms: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _legs: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _carrying: bool
var _paraglider_gripping := false
var _key_gripping := false
var _scull: float
var _head_pitch: float
var _wind := Vector2.ZERO
var _body_width: float = 1.0
var _source_gear: Material
var _water_light := Color.WHITE
var _far_light := Color.WHITE
var grip_position: Vector2
var wrist_positions := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var ankle_positions := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var shoulder_positions := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var palm_positions := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var hip_positions := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var elbow_positions := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var knee_positions := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])


func _apply_gear(gear: Material) -> void:
	if gear != _source_gear:
		_source_gear = gear
		material = gear.duplicate() if gear != null else null
		if material is ShaderMaterial:
			(material as ShaderMaterial).set_shader_parameter("use_raster_light", true)


func show_paraglider_pose(cycle: float, lean: float, gear: Material, reduced: bool = false) -> void:
	_apply_gear(gear)
	_wind = Vector2.ZERO if reduced else Vector2(sin(cycle * 2.0) * 7.0 - 5.0, sin(cycle * 2.0 - 0.6) * 8.0)
	if reduced:
		cycle = 0.0
	_carrying = false
	_paraglider_gripping = true
	_key_gripping = false
	_water_light = Color.WHITE
	_far_light = Color("dce5ef")
	_body_width = 0.94
	_scull = sin(cycle) * 1.8
	# El piloto levanta la mirada y mantiene las manos en los mandos,
	# con pequeños movimientos asimétricos de freno y de las piernas.
	_head_pitch = -0.57 + sin(cycle * 0.91) * 0.035
	_arms[0] = _arm_angles(Vector2(-101.0 + lean * 14.0, -44.0 + sin(cycle) * 2.4), -0.18)
	_arms[1] = _arm_angles(Vector2(102.0 + lean * 14.0, -19.0 + sin(cycle + 0.8) * 2.4), 0.08)
	_legs[0] = Vector3(-0.49 + sin(cycle - 0.55) * 0.05, 0.19, 0.40)
	_legs[1] = Vector3(-0.05 + sin(cycle - 1.35) * 0.05, 0.26, 0.44)
	_measure()
	visible = true
	queue_redraw()


func show_pose(cycle: float, effort: float, carrying: bool, gear: Material,
		immersion: float = 0.0, reduced: bool = false) -> void:
	# La ropa conserva sus máscaras originales; la luz se mezcla después.
	# Solo se duplica al cambiar equipo, no en cada cuadro.
	_apply_gear(gear)
	_paraglider_gripping = false
	_key_gripping = false
	_water_light = Color.WHITE.lerp(Color(0.86, 0.96, 1.0), immersion)
	_far_light = _water_light.lerp(Color(0.77, 0.86, 0.94), 0.47)
	_carrying = carrying
	var glide := smoothstep(0.025, 0.37, effort)
	var power := smoothstep(0.22, 0.94, effort)
	_wind = Vector2.ZERO if reduced else Vector2(sin(cycle - 0.27) * 4.5, sin(cycle - 0.82) * 7.0 - 4.0) * (0.65 + power)
	# El cuello tiene apoyo propio. La cara no es la foto de pie girada con
	# el torso: levanta la mirada en el planeo y estabiliza el recobro.
	_head_pitch = lerpf(-0.09, -0.61, glide) + sin(cycle) * power * 0.022
	_body_width = 1.0 - glide * (0.067 if carrying else 0.13)
	_body_width += sin(cycle + 0.5) * power * (0.008 if carrying else 0.042)
	_scull = sin(cycle * 2.0) * (1.0 - glide) * 2.2
	for side in 2:
		var arm_phase := fposmod(cycle / TAU + side * 0.5, 1.0)
		var pulse := cycle * 2.0 + side * PI
		# La pausa adopta primero un planeo alineado; solo se abre a una
		# pequeña remada al perder impulso del todo. Los brazos se alternan.
		var scull := Vector2(-65.0 - 9.0 * sin(cycle + side * PI), 77.0)
		var streamline := Vector2(-23, -136) if side == 0 else Vector2(-36, -121)
		var palm := scull.lerp(streamline, glide).lerp(_stroke_path(arm_phase), power)
		var wrist_pitch := (sin(arm_phase * TAU - 0.55) * 0.24 - 0.04) * power
		_arms[side] = _arm_angles(palm, wrist_pitch)
		# Las dos caderas permanecen alineadas con el torso. La rodilla
		# sigue a la cadera y el pie termina un batido corto, no una tijera.
		var hip := (-0.38 if side == 0 else 0.05) * glide
		hip += sin(pulse) * lerpf(0.070, 0.171, power)
		var bend := (0.19 if side == 0 else 0.04) * glide
		bend += lerpf(0.105, 0.30, power) * smoothstep(-0.08, 0.98, sin(pulse - 0.62))
		var ankle := lerpf(0.16, 0.80, glide) + sin(pulse - 1.12) * 0.15
		_legs[side] = Vector3(hip, bend, ankle)
	if carrying:
		_arms[0] = _arm_angles(CARRY_REACH)
	_measure()
	visible = true
	queue_redraw()


## Impulso de delfín: recoger, empujar agua, estirarse por articulación
## (jamás escalar miembros), volver al ciclo de nado. Se calcula encima
## del ciclo normal; los hombros y palmas se miden al final para la física.
func blend_impulse_pose(phase: int, progress: float, outcome: StringName,
		carrying: bool, reduced: bool) -> void:
	# El comienzo conserva el arco de entrada de la brazada anterior.
	var tucked := 1.0
	var extension := 0.0
	var blend := 1.0
	match phase:
		1: # preparación: rodillas recogen, manos al pecho.
			blend = smoothstep(0.0, 0.7, progress)
		2: # impulso: ambos brazos salen y las piernas terminan la patada.
			extension = smoothstep(0.0, 0.38, progress)
			tucked = 1.0 - extension
		3: # salida/reposición, una defensa recoge las extremidades.
			extension = 0.0 if outcome in [&"repelled", &"blocked"] else 1.0 - smoothstep(0.0, 0.4, progress)
			tucked = (1.0 - extension) * 0.65
			blend = 1.0 - smoothstep(0.0, 0.72, progress)
	if reduced:
		# La postura sigue mostrando intención/impacto sin ondulación
		# decorativa, ni sacudidas ni cambios de escala.
		_wind = Vector2.ZERO
	var near_goal := Vector2(-47, 42).lerp(Vector2(-20, -145), extension)
	var far_goal := Vector2(-36, 28).lerp(Vector2(-15, -140), extension)
	_arms[1] = _blend_arm(_arms[1], _arm_angles(far_goal, -0.16 * tucked), blend)
	if not carrying:
		_arms[0] = _blend_arm(_arms[0], _arm_angles(near_goal, -0.20 * tucked), blend)
	# Flexión encadenada de cadera/rodilla/tobillo, con ligera
	# asincronía. Las piezas permanecen unidas a sus puntos reales.
	for side in 2:
		var hip := (-0.55 if side == 0 else -0.32) * tucked
		var knee := (0.90 if side == 0 else 0.70) * tucked + 0.04 * extension
		var ankle := -0.33 * tucked + 0.58 * extension
		_legs[side] = _legs[side].lerp(Vector3(hip, knee, ankle), blend)
	_body_width = lerpf(_body_width, 1.0, blend)
	_head_pitch = lerpf(_head_pitch, -0.32 - 0.27 * extension, blend)
	_scull = lerpf(_scull, 0.0, blend)
	_measure()
	queue_redraw()


func _blend_arm(from: Vector3, to: Vector3, weight: float) -> Vector3:
	# Los ángulos de hombro/muñeca se interpolan por el arco corto;
	# la flexión anatómica de codo mantiene su sentido.
	return Vector3(lerp_angle(from.x, to.x, weight), lerpf(from.y, to.y, weight),
		lerp_angle(from.z, to.z, weight))


## Gesto del cierre con la misma malla pintada, hombro y longitud de brazos.
## La mano libre alcanza la llave; la otra conserva físicamente el objeto.
func show_exit_key_pose(local_hand_target: Vector2, gear: Material, carrying: bool,
		mounted: bool, swimming: bool, cycle: float, movement: float, reduced: bool) -> void:
	_apply_gear(gear)
	_carrying = carrying
	_paraglider_gripping = false
	_key_gripping = true
	_body_width = 1.0
	_scull = 0.0
	_wind = Vector2.ZERO
	_head_pitch = 0.07
	_water_light = Color(0.91, 0.97, 1.0) if swimming else Color.WHITE
	_far_light = _water_light.lerp(Color("dbdce3"), 0.32)
	# Invertir exactamente la transformación del brazo lejano. No
	# alargar el antebrazo ni ajustar el collider para llegar al cierre.
	var source_target := local_hand_target / SCALE + BASE - FAR_SHOULDER_OFFSET
	source_target.x = 2.0 * SHOULDER.x - source_target.x
	_arms[1] = _arm_angles(source_target - SHOULDER)
	# Recoger el bulto contra la cadera opuesta, fuera de la llave.
	# Ambos siguen ligados a sus palmas; no ocultar ni soltar el objeto.
	var carry_side := CARRY_REACH.lerp(Vector2(-94, 62), smoothstep(0.0, 0.30, cycle / TAU))
	_arms[0] = _arm_angles(carry_side if carrying else Vector2(10, 136))
	var pace := 0.0 if reduced else movement
	for side in 2:
		var step := sin(cycle + side * PI) * pace
		if mounted:
			_legs[side] = Vector3(-0.15 if side == 0 else 0.11, 0.54, -0.10)
		elif swimming:
			_legs[side] = Vector3(step * 0.12, 0.13 + step * 0.09, 0.19)
		else:
			_legs[side] = Vector3(step * 0.21, absf(step) * 0.12, -step * 0.08)
	_measure()
	visible = true
	queue_redraw()


func _stroke_path(phase: float) -> Vector2:
	# Spline periódica: misma velocidad a los dos lados de cada clave y
	# de la vuelta de fase. La mano no vuelve por donde empujó el agua.
	var count := HAND_PATH.size()
	var segment := phase * count
	var id := floori(segment)
	var t := segment - id
	var a: Vector2 = HAND_PATH[posmod(id - 1, count)]
	var b: Vector2 = HAND_PATH[id % count]
	var c: Vector2 = HAND_PATH[(id + 1) % count]
	var d: Vector2 = HAND_PATH[(id + 2) % count]
	return b.cubic_interpolate(c, a, d, t)


func _arm_angles(reach: Vector2, wrist_pitch := 0.0) -> Vector3:
	# Cinemática inversa de dos segmentos: nunca estirar o dislocar el
	# hombro para alcanzar una clave. El recobro flexiona el mismo codo.
	var upper := (ELBOW - SHOULDER).length()
	var lower := (FIST - ELBOW).length()
	var distance := minf(reach.length(), upper + lower - 1.0)
	var bend := acos(clampf((distance * distance - upper * upper - lower * lower) /
		(2.0 * upper * lower), -1.0, 1.0))
	var base_upper := (ELBOW - SHOULDER).angle()
	var base_lower := (FIST - ELBOW).angle()
	var shoulder_angle := reach.angle() - atan2(lower * sin(bend), upper + lower * cos(bend)) - base_upper
	return Vector3(shoulder_angle, bend + base_upper - base_lower, wrist_pitch)


func _measure() -> void:
	for side in 2:
		var far := side == 1
		var hip := FAR_HIP if far else NEAR_HIP
		var knee := FAR_KNEE if far else NEAR_KNEE
		var ankle := FAR_ANKLE if far else NEAR_ANKLE
		var elbow := SHOULDER + (ELBOW - SHOULDER).rotated(_arms[side].x)
		shoulder_positions[side] = _local(_orient_arm(SHOULDER, far))
		elbow_positions[side] = _local(_orient_arm(elbow, far))
		wrist_positions[side] = _local(_orient_arm(_skin(WRIST, SHOULDER, ELBOW, WRIST, _arms[side]), far))
		palm_positions[side] = _local(_orient_arm(_skin(FIST, SHOULDER, ELBOW, WRIST, _arms[side]), far))
		hip_positions[side] = _local(hip)
		knee_positions[side] = _local(hip + (knee - hip).rotated(_legs[side].x))
		ankle_positions[side] = _local(_skin(ankle, hip, knee, ankle, _legs[side]))
	grip_position = palm_positions[0]


func _orient_arm(at: Vector2, far: bool) -> Vector2:
	# La brazada lejana sale por el otro hombro del cuerpo, queda detrás
	# del torso y recobra por su lado. No dibujar dos brazos en el mismo plano.
	if not far:
		return at
	return Vector2(2.0 * SHOULDER.x - at.x, at.y) + FAR_SHOULDER_OFFSET


func _local(at: Vector2) -> Vector2:
	var delta := at - BASE
	delta.x *= _body_width
	delta.y += _scull
	return delta * SCALE


func _head_local(at: Vector2) -> Vector2:
	# Rostro rígido y cuello bajo el pañuelo: no estirar gafas ni ojos
	# para compensar el giro y no deformar las tiras de la silueta.
	var hair := 1.0 - smoothstep(26.0, 100.0, at.y)
	return _local(NECK + (at - NECK + Vector2(_wind.x, _wind.y * 0.35) * hair).rotated(_head_pitch))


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
	_draw_arm(_arms[1], true, _paraglider_gripping or _key_gripping)
	_strip(FAR_LEG, FAR_HIP, FAR_KNEE, FAR_ANKLE, _legs[1], false, true)
	_strip(NEAR_LEG, NEAR_HIP, NEAR_KNEE, NEAR_ANKLE, _legs[0])
	_face(HEAD)
	_torso(BODY)
	if _paraglider_gripping:
		_draw_harness()
	_draw_arm(_arms[0], false, _carrying or _paraglider_gripping)


func _draw_harness() -> void:
	var strap := PackedVector2Array([_local(Vector2(322, 281)), _local(Vector2(351, 340)), _local(Vector2(385, 383))])
	draw_polyline(strap, Color("654a42"), 2.5, true)
	draw_polyline(strap, Color("af8874"), 0.8, true)


func _draw_arm(angles: Vector3, far: bool, holding: bool) -> void:
	if holding:
		_strip(ARM, SHOULDER, ELBOW, WRIST, angles, far)
		return
	var forearm := ARM.slice(0, 8)
	forearm.append(FOREARM_END)
	_strip(forearm, SHOULDER, ELBOW, WRIST, angles, far)
	var shape := PackedVector2Array()
	var uv := PackedVector2Array()
	var at := _skin(WRIST, SHOULDER, ELBOW, WRIST, angles)
	for point: Vector2 in OPEN_HAND:
		var offset := (point - OPEN_SOCKET).rotated(0.94 + angles.x + angles.y + angles.z) * 0.88
		shape.append(_local(_orient_arm(at + offset, far)))
		uv.append(point / HAND_ATLAS.get_size())
	draw_polygon(shape, PackedColorArray([_far_light if far else _water_light]), uv, HAND_ATLAS)


func _face(rows: Array) -> void:
	for index in range(rows.size() - 1):
		var top: Vector3 = rows[index]
		var bottom: Vector3 = rows[index + 1]
		var points := [Vector2(top.x, top.z), Vector2(top.y, top.z),
			Vector2(bottom.y, bottom.z), Vector2(bottom.x, bottom.z)]
		var shape := PackedVector2Array()
		var uv := PackedVector2Array()
		for point: Vector2 in points:
			shape.append(_head_local(point))
			uv.append(point / ATLAS.get_size())
		draw_polygon(shape, PackedColorArray([_water_light]), uv, ATLAS)


func _torso(points: Array) -> void:
	var shape := PackedVector2Array()
	var uv := PackedVector2Array()
	for point: Vector2 in points:
		# La cola del pañuelo da un segundo golpe después de la coronilla.
		var tip := (1.0 - smoothstep(240.0, 283.0, point.x)) * smoothstep(239.0, 260.0, point.y)
		shape.append(_local(point + _wind * tip))
		uv.append(point / ATLAS.get_size())
	draw_polygon(shape, PackedColorArray([_water_light]), uv, ATLAS)


func _strip(rows: Array, first: Vector2, second: Vector2, third: Vector2,
		angles: Vector3, far := false, behind := false) -> void:
	for index in range(rows.size() - 1):
		var top: Vector3 = rows[index]
		var bottom: Vector3 = rows[index + 1]
		var a := Vector2(top.x, top.z)
		var b := Vector2(top.y, top.z)
		var c := Vector2(bottom.y, bottom.z)
		var d := Vector2(bottom.x, bottom.z)
		_triangle([a, b, d], first, second, third, angles, far, behind)
		_triangle([b, c, d], first, second, third, angles, far, behind)


func _triangle(points: Array, first: Vector2, second: Vector2, third: Vector2,
		angles: Vector3, far: bool, behind: bool) -> void:
	var shape := PackedVector2Array()
	var uv := PackedVector2Array()
	for point: Vector2 in points:
		shape.append(_local(_orient_arm(_skin(point, first, second, third, angles), far)))
		uv.append(point / ATLAS.get_size())
	# Un pliegue puede hacer colineal una cara durante una sola brazada.
	if absf((shape[1] - shape[0]).cross(shape[2] - shape[0])) < 0.01:
		return
	draw_polygon(shape, PackedColorArray([_far_light if far or behind else _water_light]), uv, ATLAS)
