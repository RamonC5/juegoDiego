extends ForestRootGate
## Cierra con facetas minerales: no usa la textura ni el árbol visual de raíces.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")



func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	position = definition.position
	collision_layer = 1
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(76, 1280)
	_shape.shape = shape
	_shape.position = Vector2(0, -640)
	add_child(_shape)
	# ForestRootGate concentra el guardado y animación de retirada en esta raíz.
	_roots = Node2D.new()
	_roots.name = "CrystalWithdrawal"
	_roots.draw.connect(_draw_facet_column)
	add_child(_roots)
	queue_redraw()


func _draw_facet_column() -> void:
	for shard in 12:
		var y := 8.0 - shard * 112.0
		var hue := [Color("bb9aca"), Color("d8bceb"), Color("b7b2e0")][shard % 3] as Color
		var axis := -8.0 + sin(float(shard) * 2.8) * 8.0
		var face := PackedVector2Array([Vector2(-37, y - 10), Vector2(-32, y - 111),
			Vector2(axis, y - 137), Vector2(38, y - 109), Vector2(30, y), Vector2(axis + 4, y - 21)])
		var bounds := Rect2(-38, y - 138, 76, 138)
		ART.facet(_roots, face, bounds, ART.AMETHYST, hue, hue.darkened(0.35))
		ART.facet(_roots, PackedVector2Array([face[2], face[3], face[4], face[5]]),
			bounds, ART.AMETHYST, Color(0.75, 0.83, 1.0, 0.75), Color(0.37, 0.33, 0.58, 0.85))
		_roots.draw_line(face[2], face[5], Color(0.93, 0.80, 1.0, 0.47), 1.9, true)
		_roots.draw_line(face[2], face[3], Color(0.88, 0.95, 1.0, 0.63), 2.4, true)


func _draw() -> void:
	for i in definition.stations.size():
		var x := float(i) * 27.0 - float(definition.stations.size() - 1) * 13.5
		var tint := Color("d7fcf5") if activated.has(definition.stations[i].mechanism_id) else Color("756594")
		draw_colored_polygon(PackedVector2Array([Vector2(x, -47), Vector2(x + 13, -31), Vector2(x, -16), Vector2(x - 13, -31)]), tint)
