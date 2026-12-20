extends Node2D
## Dos respiraderos con válvulas de derivación. Cada cierre abre un paso
## físico y deja a Tuti detrás de Diego, nunca atrapada por la corriente.

const MATERIAL := preload("res://game/features/levels/biomes/mechanism_material.gd")
const FLOOR := 581.0
const VALVES := [820.0, 1216.0]
const JETS := [940.0, 1337.0]
const REACH := 78.0
const HEIGHT := 392.0
var host: Node
var opened := 0
var _bars: Array[StaticBody2D] = []
var _close: Array[float] = [0.0, 0.0]
var _run := false
var _clock := 0.0
var _frame := -1
var _near := false
var _reduced := false


func _ready() -> void:
	z_index = 2
	for x: float in JETS:
		_bars.append(host._solid(Rect2(x - 15.0, FLOOR - HEIGHT, 30.0, HEIGHT)))


func begin() -> void:
	_run = true
	queue_redraw()


func recovery_x() -> float:
	return 702.0 if opened == 0 else JETS[opened - 1] + 68.0


func safe_tuti_end() -> float:
	return JETS[opened] - 42.0 if opened < JETS.size() else 1860.0


func step(delta: float, hero: DiegoPlayer, reduced: bool) -> void:
	if not _run:
		return
	_clock += delta
	_reduced = reduced
	var had_near := _near
	_near = opened < VALVES.size() and absf(hero.position.x - VALVES[opened]) <= REACH \
		and absf(hero.position.y - FLOOR) <= 68.0 and hero.controls.enabled
	if _near and hero.controls.consume(&"grab_throw"):
		_bars[opened].set_deferred("collision_layer", 0)
		opened += 1
		_near = false
	for i in opened:
		_close[i] = move_toward(_close[i], 1.0, delta * 3.8)
	var new_frame := floori(_clock * 18.0)
	if new_frame != _frame and (not reduced or _close[0] < 1.0 or (_close[1] > 0.0 and _close[1] < 1.0)):
		queue_redraw()
	elif _near != had_near:
		queue_redraw()
	_frame = new_frame


func _draw() -> void:
	for i in VALVES.size():
		var wheel := Vector2(VALVES[i], FLOOR - 61)
		var vent := Vector2(JETS[i], FLOOR)
		MATERIAL.slab(self, Rect2(wheel.x - 12, wheel.y, 26, 62), MATERIAL.OBSIDIAN, Color("ca9477"))
		draw_polyline(PackedVector2Array([wheel, Vector2(wheel.x, FLOOR + 21), Vector2(vent.x, FLOOR + 21), vent]),
			Color("412b20"), 12.0, true)
		draw_line(Vector2(wheel.x, FLOOR + 20), Vector2(vent.x, FLOOR + 20), Color("a96d44"), 6, true)
		var focus := _near and i == opened
		var bronze := Color("ffe6a1") if focus else (Color("90c3a7") if i < opened else Color("c48961"))
		draw_circle(wheel, 28.0, Color("392420"), true, -1.0, true)
		draw_arc(wheel, 24.0, 0, TAU, 28, bronze, 4.0, true)
		for spoke in 4:
			var at := TAU * spoke / 4.0 + _close[i] * 1.07
			draw_line(wheel, wheel + Vector2.from_angle(at) * 21.0, bronze.darkened(0.13), 4, true)
		MATERIAL.rivet(self, wheel, 6, bronze)
		MATERIAL.slab(self, Rect2(vent.x - 37, FLOOR - 8, 74, 20), MATERIAL.IRON, Color("c69c7d"))
		var pressure := 1.0 - _close[i]
		var rise := 0.5 if _reduced else (0.5 + 0.5 * sin(_clock * 4.4 + i * 1.8))
		# La veta se abre bajo el respiradero, no bajo la zona de espera.
		# Los pernos de acero sostienen la losa una vez desviado el vapor.
		var fracture := PackedVector2Array([vent + Vector2(-48, 7), vent + Vector2(-19, 3),
			vent + Vector2(-26, 13), vent + Vector2(1, 10), vent + Vector2(8, 24),
			vent + Vector2(19, 12), vent + Vector2(31, 16), vent + Vector2(47, 7)])
		draw_polyline(fracture, Color("351f1c"), 4.0, true)
		if pressure > 0.02 and _run:
			draw_polyline(fracture, Color(0.99,0.42,0.18,(0.28 + rise*0.42)*pressure), 1.6, true)
		if pressure > 0.02:
			var plume := Vector2(vent.x - 8.0, FLOOR - HEIGHT * (0.89 + 0.11 * rise))
			var shape := PackedVector2Array([vent + Vector2(-17, 0), plume + Vector2(-22, 0),
				plume + Vector2(30, 0), vent + Vector2(17, 0)])
			draw_colored_polygon(shape, Color(0.91,0.72,0.52,0.22 * pressure))
			for j in 6:
				var p := fmod((0.31 if _reduced else _clock * 0.39) + j / 6.0, 1.0)
				var drift := 0.0 if _reduced else sin(p * 8.0 + j) * 11.0
				draw_circle(vent + Vector2(drift, -p * HEIGHT), 11 + p * 19,
					Color(1.0,0.83,0.59,(1.0-p) * 0.40 * pressure), true, -1.0, true)
		if _run and i == opened:
			for j in 3:
				var arrow := wheel + Vector2(float(j-1) * 11.0, -37)
				draw_polyline(PackedVector2Array([arrow + Vector2(-3,-4), arrow, arrow + Vector2(3,-4)]),
					Color("fff2cb"), 2.0, true)
