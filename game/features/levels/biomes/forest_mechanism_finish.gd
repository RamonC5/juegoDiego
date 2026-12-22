extends RefCounted
## Acabados ilustrados de Bosque. Los llamadores son dueños del apoyo y del estado;
## nunca se colocan colisiones desde una textura.

const LIMB := preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/canopy_limb_v003.webp")
const ANCHOR := preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/canopy_anchor_v003.webp")
const BRACE := preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/canopy_brace_v003.webp")
const KNOT := preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/canopy_knot_v003.webp")
const RIM := 0.27
const TENSION_VINE := preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/swinging_vine_v001.png")


static func forest_stage_of(node: Node) -> Node:
	# Las clases base también sirven a Cristal, Pantano y Ruinas. Solo
	# la escena del Bosque (incluidos los atajos hijos) recibe este acabado.
	var parent := node.get_parent()
	while parent != null:
		if parent.has_method("checkpoint_positions"):
			var data = parent.get("DEFINITION")
			return parent if data != null and data.world_id == "world_01" else null
		parent = parent.get_parent()
	return null


static func reduced_motion(node: Node) -> bool:
	var stage := forest_stage_of(node)
	if stage == null:
		return false
	var settings = stage.get_parent().get("settings")
	return settings != null and settings.menu_reduced_motion


static func stamp(canvas: CanvasItem, texture: Texture2D, top_left: Vector2, width: float,
	tint: Color = Color.WHITE) -> void:
	var size := texture.get_size() * (width / texture.get_width())
	canvas.draw_texture_rect(texture, Rect2(top_left, size), false, tint)


static func hanging_anchor(parent: Node2D, at: Vector2, width: float, side: float = 1.0,
	tint: Color = Color.WHITE) -> void:
	# La horquilla de la ilustración toca el giro del péndulo. El extremo
	# grueso se prolonga en el árbol, no en la horizontal del cielo.
	var branch := Sprite2D.new()
	branch.name = "HorquillaDeLaLiana"
	branch.texture = ANCHOR
	branch.centered = false
	branch.offset = -ANCHOR.get_size() * Vector2(0.13, 0.13)
	branch.position = at
	branch.scale = Vector2(side, 1.0) * width / ANCHOR.get_width()
	branch.modulate = tint
	branch.z_index = -3
	parent.add_child(branch)
	var binding := Sprite2D.new()
	binding.name = "FibraDelAnclaje"
	binding.texture = KNOT
	binding.position = at + Vector2(0, -6.0)
	binding.scale = Vector2.ONE * (34.0 / KNOT.get_width())
	binding.z_index = -1
	parent.add_child(binding)


static func branch_ribbon(canvas: CanvasItem, at: Rect2, a: float, b: float, ya: float, yb: float,
	tint: Color = Color.WHITE) -> void:
	var p := Vector2(lerpf(at.position.x, at.end.x, a), at.position.y + ya)
	var q := Vector2(lerpf(at.position.x, at.end.x, b), at.position.y + yb)
	var depth := Vector2(0.0, at.size.y)
	canvas.draw_polygon(PackedVector2Array([p, q, q + depth, p + depth]),
		PackedColorArray([tint, tint, tint, tint]),
		PackedVector2Array([Vector2(a, 0), Vector2(b, 0), Vector2(b, 1), Vector2(a, 1)]), LIMB)


static func woven_tether(canvas: CanvasItem, from: Vector2, bend: Vector2, to: Vector2,
	width: float, tint: Color, batch: bool = false) -> void:
	const STEPS := 8
	var normal := (to - from).orthogonal().normalized() * width * 0.5
	if batch and normal.length_squared() > 0.01:
		# Los amarres nuevos pueden aparecer juntos delante del jugador.
		# Conservar los ocho segmentos/UV de su silueta, pero agrupar
		# exactamente los mismos triángulos en un único dibujo. No
		# volver a triangular la cinta curva ni interpolar UV entre
		# segmentos que no eran vecinos.
		var points := PackedVector2Array()
		var uvs := PackedVector2Array()
		var indices := PackedInt32Array()
		for step in range(STEPS + 1):
			var t := float(step) / STEPS
			var at := from.lerp(bend, t).lerp(bend.lerp(to, t), t)
			points.append(at - normal)
			points.append(at + normal)
			uvs.append(Vector2(0.30, t))
			uvs.append(Vector2(0.70, t))
			if step > 0:
				var i := (step - 1) * 2
				indices.append_array(PackedInt32Array([i, i + 1, i + 3, i, i + 3, i + 2]))
		var colors := PackedColorArray()
		colors.resize(points.size())
		colors.fill(tint)
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points,
			colors, uvs, PackedInt32Array(), PackedFloat32Array(), TENSION_VINE.get_rid())
		return
	var p := from
	for step in range(1, STEPS + 1):
		var a := float(step - 1) / STEPS
		var b := float(step) / STEPS
		var q := from.lerp(bend, b).lerp(bend.lerp(to, b), b)
		# UV continuo incluso en la curva: se evita la apariencia de bisagras.
		canvas.draw_polygon(PackedVector2Array([p - normal, p + normal, q + normal, q - normal]),
			PackedColorArray([tint, tint, tint, tint]),
			PackedVector2Array([Vector2(0.30, a), Vector2(0.70, a),
				Vector2(0.70, b), Vector2(0.30, b)]), TENSION_VINE)
		p = q
