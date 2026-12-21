extends Node2D
## Decoración y actuador del cierre. La colisión del suelo/puente vive
## explícitamente en CampaignEnding, no en las siluetas de los sprites.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const LEDGE := preload("res://game/features/levels/painted_ledge.gd")
const PAINT := preload("res://game/features/player/painted_light.gd")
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
	var magma := Rect2(637, FLOOR + 16.0, 1024, 228)
	draw_texture_rect_region(VIEW, magma, MAGMA_CROP, Color("ffc19d"), false, true)
	for bank: Rect2 in [Rect2(-80, FLOOR, 770, 98), Rect2(1630, FLOOR, 610, 98)]:
		_draw_basalt(bank)
		LEDGE.paint(self, 8, bank.position, bank.size.x, 39)
	for pillar_x in range(697, 1630, 103):
		draw_line(Vector2(pillar_x, FLOOR + 34), Vector2(pillar_x, FLOOR - 52), Color("392622"), 10, true)
		draw_line(Vector2(pillar_x, FLOOR + 34), Vector2(pillar_x, FLOOR - 52), Color("7e5b42"), 5, true)
	var rail := PackedVector2Array()
	for i in range(10):
		rail.append(Vector2(697.0 + i * 103.0, FLOOR - 38.0 + (7.0 if i % 2 else -3.0)))
	draw_polyline(rail, Color("372821"), 6, true)
	draw_polyline(rail, Color("b18a57"), 3, true)
	for point in rail:
		ART.prop(self, ART.ROPE_KNOT, point, 25.0)
	LEDGE.paint(self, 6, Vector2(684, FLOOR), 947.0, 28, Color("ffdfbc"))
	_draw_gate()
	if marker != null:
		PAINT.glow(self, Vector2(1801, FLOOR - 125), Vector2(112, 132), Color("ffbc754a"))
		draw_texture_rect(marker, Rect2(1740,FLOOR-156,122,158), false, Color("ffe6bc"))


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
	var handle := Vector2(658, FLOOR - 57.0 - gate_ratio * 37.0)
	draw_line(pulley, handle, Color("452f23"), 6, true)
	draw_line(pulley, handle, Color("e2ad69"), 3, true)
	ART.prop(self, ART.PULLEY, pulley, 51)
	ART.prop(self, ART.ROPE_KNOT, handle, 26)
	draw_set_transform(Vector2(550, FLOOR - 184), -gate_ratio * 1.3)
	ART.prop(self, ART.GEAR, Vector2.ZERO, 46)
	draw_set_transform(Vector2.ZERO)
