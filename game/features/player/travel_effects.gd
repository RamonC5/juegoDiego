extends RefCounted
## Marcas en espacio de mundo. Una cola corta por jugador, sin nodos ni temporizadores.
const PAINT := preload("res://game/features/player/painted_light.gd")
const CAP := 18

class Mark:
	var origin: Vector2
	var drift: Vector2
	var lifetime: float
	var tint: Color
	var radius: float
	var sparkle: bool
	var gravity: float
	var age := 0.0

var _marks: Array[Mark] = []
var _stride := 0.0


func clear() -> void:
	_marks.clear()
	_stride = 0.0


func _emit(at: Vector2, drift: Vector2, lifetime: float, tint: Color,
		radius: float, sparkle: bool, gravity: float) -> void:
	if _marks.size() == CAP:
		_marks.pop_front()
	var mark := Mark.new()
	mark.origin = at
	mark.drift = drift
	mark.lifetime = lifetime
	mark.tint = tint
	mark.radius = radius
	mark.sparkle = sparkle
	mark.gravity = gravity
	_marks.append(mark)


func advance(delta: float, feet: Vector2, speed: float, wet: bool, ice: bool) -> void:
	for i in range(_marks.size() - 1, -1, -1):
		var mark := _marks[i]
		mark.age += delta
		if mark.age >= mark.lifetime:
			_marks.remove_at(i)
	if absf(speed) < 225.0:
		_stride = 0.0
		return
	_stride += absf(speed) * delta
	if _stride >= 61.0:
		_stride = fmod(_stride, 61.0)
		_puff(feet, -signf(speed), wet, ice)


func _puff(feet: Vector2, side: float, wet: bool, ice: bool) -> void:
	var tint := Color("a8e8ff") if wet or ice else Color("f6d69d")
	for i in 3:
		var at := feet + Vector2(side * (10 + 4 * i), -3)
		var drift := Vector2(side * (40 + 34 * i), -52 - 15 * i)
		_emit(at, drift, 0.28 - 0.035 * i, tint, 11 - 2 * i, ice and i == 2, 270.0 if wet else 80.0)


func landing(feet: Vector2, wet: bool, ice: bool) -> void:
	_puff(feet, -1.0, wet, ice)
	_puff(feet, 1.0, wet, ice)


func reward(at: Vector2, tint: Color, major: bool) -> void:
	var count := 9 if major else 5
	for i in count:
		var ray := Vector2.UP.rotated(TAU * i / count)
		var speed := 132.0 if major else 84.0
		_emit(at + ray * 7.0, ray * speed + Vector2.UP * 92.0,
			0.53 if major else 0.35, tint if i % 2 == 0 else Color("fff7dd"), 9 + i % 3, true, 250.0)


func paint(canvas: Node2D) -> void:
	for mark in _marks:
		var t := mark.age / mark.lifetime
		var point := canvas.to_local(mark.origin + mark.drift * mark.age
			+ Vector2.DOWN * (0.5 * mark.gravity * mark.age * mark.age))
		var opacity := 1.0 - smoothstep(0.13, 1.0, t)
		if mark.sparkle:
			PAINT.glint(canvas, point, mark.radius * (1.0 - t * 0.65), Color(mark.tint, opacity))
		else:
			var size := Vector2(1.35, 1.0) * mark.radius * (0.6 + 0.7 * t)
			PAINT.glow(canvas, point, size, Color(mark.tint, opacity * 0.54))
			PAINT.glow(canvas, point - size * 0.23, size * 0.58, Color(1, 1, 1, opacity * 0.51))
