extends Node2D
## Decoración y actuador del cierre. La colisión del suelo/puente vive
## explícitamente en CampaignEnding, no en las siluetas de los sprites.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const MARKER := preload("res://game/features/levels/mechanisms/biome_marker_art.gd")
const VIEW := preload("res://game/assets/textures/entrance/adventure_scenes_v001.png")
# Roca y lava del mismo encuadre pintado de Volcán, no una caja naranja.
const MAGMA_CROP := Rect2(529,1458,478,76)
const BASALT_CELL := Rect2(514,193,507,93)
var gate_ratio := 0.0:
	set(value):
		gate_ratio = clampf(value, 0.0, 1.0)
		queue_redraw()
var marker: Texture2D
const FLOOR := 581.0


func _ready() -> void:
	marker = MARKER.texture_for("world_08", false)
	queue_redraw()


func _draw() -> void:
	var magma := Rect2(637, FLOOR + 16.0, 532, 228)
	draw_texture_rect_region(VIEW, magma, MAGMA_CROP, Color("ffc19d"), false, true)
	for bank: Rect2 in [Rect2(-80, FLOOR, 770, 98), Rect2(1124, FLOOR, 612, 98)]:
		_draw_basalt(bank)
	for pillar_x in [697.0,841.0,975.0,1115.0]:
		draw_line(Vector2(pillar_x, FLOOR + 34), Vector2(pillar_x, FLOOR - 52), Color("392622"), 10, true)
		draw_line(Vector2(pillar_x, FLOOR + 34), Vector2(pillar_x, FLOOR - 52), Color("7e5b42"), 5, true)
	var rail := PackedVector2Array([Vector2(697,FLOOR-41),Vector2(767,FLOOR-30),Vector2(841,FLOOR-39),
		Vector2(912,FLOOR-30),Vector2(975,FLOOR-39),Vector2(1045,FLOOR-30),Vector2(1115,FLOOR-41)])
	draw_polyline(rail, Color("372821"), 6, true)
	draw_polyline(rail, Color("b18a57"), 3, true)
	for index in range(11):
		var x := 683.0 + index * 41.0
		ART.slab(self, Rect2(x, FLOOR, minf(39.0,1130.0-x), 14), ART.MANGROVE, Color("d3a579"))
		draw_circle(Vector2(x + 5.0, FLOOR + 4.0), 2.0, Color("777068"), true, -1.0, true)
	draw_line(Vector2(682,FLOOR + 16),Vector2(1130,FLOOR + 16),Color("503830"),5,true)
	_draw_gate()
	if marker != null:
		draw_texture_rect(marker, Rect2(1210,FLOOR-156,122,158), false, Color("ffe6bc"))


func _draw_basalt(bank: Rect2) -> void:
	var start := bank.position.x
	while start < bank.end.x:
		var col := floori(start / BASALT_CELL.size.x)
		var u := clampf(start - col * BASALT_CELL.size.x, 0.0, BASALT_CELL.size.x)
		var width := minf(BASALT_CELL.size.x - u, bank.end.x - start)
		if width < 0.01:
			break
		var art := Rect2(BASALT_CELL.position.x + u, BASALT_CELL.position.y, width, BASALT_CELL.size.y)
		draw_texture_rect_region(ART.TERRAIN, Rect2(start, bank.position.y, width, bank.size.y),
			art, Color("f6ddce"), false, true)
		start += width


func _draw_gate() -> void:
	# Los extremos del travesaño quedan apoyados en la roca, no flotan.
	for x in [532.0, 617.0]:
		ART.slab(self, Rect2(x,FLOOR-179,28,185), ART.OBSIDIAN, Color("d2a780"))
	ART.slab(self, Rect2(524,FLOOR-198,129,28), ART.OBSIDIAN, Color("d9b685"))
	var leaf_bottom := FLOOR - gate_ratio * 154.0
	# Recorte geométrico: los barrotes suben por detrás del travesaño.
	if leaf_bottom > FLOOR - 171.0:
		for x in range(560,618,13):
			ART.slab(self, Rect2(float(x),FLOOR-171,6,leaf_bottom-(FLOOR-171)), ART.IRON, Color("d6af7f"))
		ART.slab(self, Rect2(555,leaf_bottom-8.0,65,8), ART.IRON, Color("d0ab71"))
	var pulley := Vector2(605,FLOOR-183)
	_rivet(pulley, 5)
	draw_line(pulley, Vector2(658,FLOOR-57.0 - gate_ratio * 37.0), Color("a97d50"), 3, true)
	_rivet(Vector2(658,FLOOR-57.0 - gate_ratio * 37.0), 5)


func _rivet(at: Vector2, radius: float) -> void:
	ART.rivet(self, at, radius, Color("d8ad70"))
