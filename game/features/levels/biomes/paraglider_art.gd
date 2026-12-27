extends RefCounted
## Diez celdas de tela del mismo atlas de las velas del Cielo. El borde
## ancho y arqueado y los suspentes convergentes sustituyen la cometa rígida.
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const RIBS := 10
const INK := Color("754b51")
const CORD := Color("805f60")
const IVORY := Color("fff3d4")
const CORAL := Color("dd765c")
const ROSE := Color("ae5252")


static func draw(canvas: Node2D, bank: float, age: float, grip_a: Vector2, grip_b: Vector2) -> void:
	var hands := Vector2(minf(grip_a.x, grip_b.x), maxf(grip_a.x, grip_b.x))
	var left_grip := grip_a if grip_a.x <= grip_b.x else grip_b
	var right_grip := grip_b if grip_a.x <= grip_b.x else grip_a
	var center := (grip_a + grip_b) * 0.5 + Vector2(18.0 * bank, -112.0)
	var leading := PackedVector2Array()
	var trailing := PackedVector2Array()
	for i in RIBS + 1:
		var u := 2.0 * float(i) / RIBS - 1.0
		var flex := u * u
		var tip := flex * sin(age * 3.2 + u * 2.1) * 2.25
		var x := u * 103.0
		var front := -16.0 + 34.0 * flex + x * 0.125 * bank + tip
		var chord := 5.0 + 29.0 * (1.0 - pow(absf(u), 1.75))
		leading.append(center + Vector2(x, front))
		trailing.append(center + Vector2(x * 0.985, front + chord))
	# Los suspentes quedan detrás del borde de ataque, en tensión hasta
	# las manos reales del rig, ordenadas por el lado visible de la vela.
	for side in 2:
		var grip := left_grip if side == 0 else right_grip
		var yoke := grip + Vector2(-9.0 if side == 0 else 9.0, -31.0)
		var anchors := [0, 2, 4] if side == 0 else [6, 8, 10]
		for index: int in anchors:
			canvas.draw_line(trailing[index], yoke, Color("f6ddbc"), 1.25, true)
			canvas.draw_line(trailing[index] + Vector2(0.65, 0.0), yoke, CORD, 0.75, true)
		canvas.draw_line(yoke, grip, CORD, 2.1 if hands.y - hands.x > 3.0 else 1.6, true)
		canvas.draw_circle(grip, 2.0, INK, true, -1.0, true)
	for i in RIBS:
		var front_a := leading[i]
		var front_b := leading[i + 1]
		var back_a := trailing[i]
		var back_b := trailing[i + 1]
		var band := PackedVector2Array([front_a, front_b, back_b, back_a])
		var box := Rect2(front_a.min(front_b), front_a.max(front_b).max(back_a).max(back_b) - front_a.min(front_b))
		var colored := i in [0, 1, 4, 5, 8, 9]
		ART.facet(canvas, band, box, ART.SAILCLOTH,
			CORAL if colored else IVORY, ROSE if colored else Color("d0a785"))
		canvas.draw_line(front_a, back_a, Color("825a5078"), 1.05, true)
		canvas.draw_line(front_a.lerp(back_a, 0.15), front_b.lerp(back_b, 0.17), Color("fff0d7b4"), 1.55, true)
	canvas.draw_polyline(leading, INK, 2.25, true)
	canvas.draw_polyline(trailing, INK, 2.35, true)
	canvas.draw_line(leading[0], trailing[0], INK, 2.25, true)
	canvas.draw_line(leading[-1], trailing[-1], INK, 2.25, true)


## V8: original inflated ram-air canopy, texture with ten measured cloth
## anchoring columns. Deformation is only flexible bank/inflation of the
## physical sail: no character resize and no changes to the pilot physics.
const RAM_AIR := preload("res://game/assets/textures/environments/islas_del_cielo/paraglider_ram_air_v001.webp")
const CLOTH_TOP := [0.21875, 0.11068, 0.04948, 0.02474, 0.00911, 0.00391, 0.00911, 0.02734, 0.05729, 0.10938, 0.21615]
const CLOTH_BOTTOM := [0.25260, 0.20964, 0.18620, 0.17318, 0.16667, 0.16536, 0.16667, 0.17448, 0.18750, 0.21224, 0.25391]
const CLOTH_U := [0.00521, 0.10417, 0.20313, 0.30208, 0.40104, 0.5, 0.59766, 0.69661, 0.79557, 0.89453, 0.99349]

static func _cloth_point(u: float, v: float, bank: float, age: float, opening: float, center: Vector2) -> Vector2:
	var side := u * 2.0 - 1.0
	var x := side * 103.0 * lerpf(0.52, 1.0, opening)
	var flex := side * side * sin(age * 3.2 + side * 2.1) * 2.25 if not is_zero_approx(age) else 0.0
	return center + Vector2(x, -16.8 + v * 206.0 + x * 0.125 * bank + flex)


static func supported_foil(bank: float, age: float, deploy: float,
		load_a: Vector2, load_b: Vector2) -> Dictionary:
	var opening := smoothstep(0.0, 1.0, deploy)
	var center := (load_a + load_b) * 0.5 + Vector2(18.0 * bank, -lerpf(101.0, 125.0, opening))
	var leading := PackedVector2Array()
	var trailing := PackedVector2Array()
	var top := center
	for i in RIBS + 1:
		var point := _cloth_point(CLOTH_U[i], CLOTH_TOP[i], bank, age, opening, center)
		leading.append(point)
		trailing.append(_cloth_point(CLOTH_U[i], CLOTH_BOTTOM[i], bank, age, opening, center))
		if point.y < top.y:
			top = point
	return {"leading": leading, "trailing": trailing, "top": top, "center": center, "opening": opening}


## Actual two-riser and brake attachment path. Sorting by projected side keeps
## each pair of hand/socket indices together through mirrored poses.
static func rigged_paths(foil: Dictionary, load_a: Vector2, load_b: Vector2,
		grip_a: Vector2, grip_b: Vector2) -> Array[Dictionary]:
	var load := [load_a, load_b]
	var grips := [grip_a, grip_b]
	var order := [0, 1] if load_a.x <= load_b.x else [1, 0]
	var front: PackedVector2Array = foil.leading
	var back: PackedVector2Array = foil.trailing
	var paths: Array[Dictionary] = []
	for side in 2:
		var id: int = order[side]
		var socket: Vector2 = load[id]
		var grip: Vector2 = grips[id]
		var riser := socket + Vector2(-24.0 if side == 0 else 24.0, -57.0)
		var suspension := PackedVector2Array()
		for idx: int in ([0, 2, 4] if side == 0 else [6, 8, 10]):
			suspension.append(front[idx].lerp(back[idx], 0.33))
			suspension.append(front[idx].lerp(back[idx], 0.72))
		var brake := 1 if side == 0 else 9
		paths.append({"riser": riser, "load": socket, "grip": grip,
			"suspension": suspension, "brake_origin": back[brake]})
	return paths


static func draw_supported(canvas: Node2D, bank: float, age: float, deploy: float,
		load_a: Vector2, load_b: Vector2, grip_a: Vector2, grip_b: Vector2) -> void:
	var foil := supported_foil(bank, age, deploy, load_a, load_b)
	# The load is borne by two riser webbing groups. Separate brake cords
	# terminate at the fists. Cords render behind the pilot's opaque mesh.
	for path in rigged_paths(foil, load_a, load_b, grip_a, grip_b):
		var riser: Vector2 = path.riser
		var socket: Vector2 = path.load
		var grip: Vector2 = path.grip
		var threads := PackedVector2Array()
		for anchor: Vector2 in path.suspension:
			threads.append(anchor)
			threads.append(riser)
		canvas.draw_multiline(threads, Color("f6ddbc"), 1.25, true)
		canvas.draw_multiline(threads, CORD, 0.72, true)
		canvas.draw_line(riser, socket, INK, 2.9, true)
		canvas.draw_line(riser, socket, Color("dac29f"), 1.35, true)
		canvas.draw_line(path.brake_origin, grip, Color("c4a26e"), 1.25, true)
		# Small handle, fixed at the actual palm position.
		canvas.draw_arc(grip, 2.6, 0.3, TAU + 0.3, 10, INK, 1.3, true)
	# One shared original raster. Piecewise affine strips retain the whole
	# translucent outline, printed seams and intake mouths; the same bank
	# and tip flex transform the measured load and brake attachment points.
	var center: Vector2 = foil.center
	var opening: float = foil.opening
	var height: float = RAM_AIR.get_height() / float(RAM_AIR.get_width())
	for i in RIBS:
		var u0 := float(i) / RIBS
		var u1 := float(i + 1) / RIBS
		var box := PackedVector2Array([
			_cloth_point(u0, 0.0, bank, age, opening, center),
			_cloth_point(u1, 0.0, bank, age, opening, center),
			_cloth_point(u1, height, bank, age, opening, center),
			_cloth_point(u0, height, bank, age, opening, center),
		])
		canvas.draw_polygon(box, PackedColorArray([Color.WHITE]),
			PackedVector2Array([Vector2(u0,0), Vector2(u1,0), Vector2(u1,1), Vector2(u0,1)]), RAM_AIR)
