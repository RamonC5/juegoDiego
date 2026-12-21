extends Node2D
## Dos respiraderos con válvulas de derivación. Cada cierre abre un paso
## físico y deja a Tuti detrás de Diego, nunca atrapada por la corriente.

const MATERIAL := preload("res://game/features/levels/biomes/mechanism_material.gd")
const PAINT := preload("res://game/features/player/painted_light.gd")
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
	var last := _close[opened - 1] if opened > 0 else 0.0
	for i in opened:
		_close[i] = move_toward(_close[i], 1.0, delta * 3.8)
	var new_frame := floori(_clock * 18.0)
	var turning := opened > 0 and last != _close[opened - 1]
	if _near != had_near or turning or (not reduced and opened < VALVES.size() and new_frame != _frame):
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
		if focus:
			PAINT.glow(self, wheel, Vector2.ONE * 57, Color("fff3a2aa"))
		draw_set_transform(wheel, _close[i] * 1.21)
		MATERIAL.prop(self, MATERIAL.VALVE, Vector2.ZERO, 67, Color("a6c2b9") if i < opened else Color.WHITE)
		draw_set_transform(Vector2.ZERO)
		if i < opened:
			var check := PackedVector2Array([wheel + Vector2(-11, 0), wheel + Vector2(-3, 8), wheel + Vector2(12, -9)])
			draw_polyline(check, Color("12352b"), 8, true)
			draw_polyline(check, Color("cbffe4"), 4, true)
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
			PAINT.glow(self, vent - Vector2(0, HEIGHT / 2.0), Vector2(26, HEIGHT * 0.58),
				Color(1.0, 0.82, 0.54, 0.36 * pressure))
			for j in 9:
				var p := fmod((0.31 if _reduced else _clock * 0.39) + j / 9.0, 1.0)
				var drift := 0.0 if _reduced else sin(p * 8.0 + j) * 8.0
				var puff := vent + Vector2(drift, -p * HEIGHT)
				var fade := smoothstep(0.0, 0.10, p) * (1.0 - smoothstep(0.74, 1.0, p))
				MATERIAL.steam(self, puff, Vector2.ONE * (53.0 + 30.0 * p), fade * 0.88 * pressure)
		if _run and i == opened:
			for j in 3:
				var arrow := wheel + Vector2(float(j-1) * 11.0, -37)
				draw_polyline(PackedVector2Array([arrow + Vector2(-3,-4), arrow, arrow + Vector2(3,-4)]),
					Color("fff2cb"), 2.0, true)
