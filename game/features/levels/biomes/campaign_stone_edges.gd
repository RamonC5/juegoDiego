extends RefCounted
## Remates visuales sobre el atlas existente: no contienen formas ni estado.

const MATERIAL := preload("res://game/features/levels/biomes/mechanism_material.gd")
# Cada recorte evita los dos símbolos grandes de la celda de Ruinas.
const PLAIN := [Rect2(111, 28, 62, 58), Rect2(304, 30, 48, 60), Rect2(465, 19, 44, 71)]

static func sandstone(canvas: Node2D, points: PackedVector2Array, area: Rect2,
		seed: float, light: Color, shade: Color) -> void:
	var source: Rect2 = PLAIN[posmod(floori(seed * 97.0), PLAIN.size())]
	var scale := MATERIAL.TERRAIN.get_size() / Vector2(1024, 288)
	MATERIAL._textured(canvas, points, area, MATERIAL.TERRAIN,
		Rect2(source.position * scale, source.size * scale), light, shade)


static func draw(tile: ForestPlatform, world: String) -> void:
	var size := tile.dimensions
	if size.x < 10.0 or size.y < 8.0:
		return
	var solar := world == "world_03"
	# La nueva cornisa pintada tiene su canto propio; no superponer
	# una segunda franja ni una arista extra sobre la cota.
	if solar and tile._ruins_surface != null:
		return
	var edge := Color("bd9976") if solar else Color("9b86b7")
	var crevice := Color("68434e") if solar else Color("453352")
	var shade := Color("4330428c") if solar else Color("312443a8")
	var edge_depth := minf(14.0, size.y * 0.32)
	var bevel := minf(7.0, size.x * 0.09) if not tile.is_ground else 0.0
	var band := PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0),
		Vector2(size.x - bevel, edge_depth), Vector2(bevel, edge_depth)])
	tile.draw_polygon(band, PackedColorArray([Color(edge, 0.68), Color(edge, 0.68), shade, shade]))
	tile.draw_line(Vector2(0, 0.7), Vector2(size.x, 0.7), edge, 2.0, true)
	var step := 164.0 if solar else 123.0
	var first := fposmod(-tile.position.x, step)
	for index in range(ceili(size.x / step) + 1):
		var x := first + float(index) * step
		if x < 11.0 or x > size.x - 11.0:
			continue
		var depth := minf(edge_depth + 5.0, size.y - 2.0)
		var lower_x := x - (2.0 if solar else 8.0)
		tile.draw_line(Vector2(x, 2), Vector2(lower_x, depth), Color(crevice, 0.73), 1.65, true)
		tile.draw_line(Vector2(x + 2.5, 3), Vector2(lower_x + 2.5, depth - 3),
			Color(edge, 0.48), 1.0, true)
