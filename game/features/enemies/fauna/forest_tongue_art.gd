extends RefCounted
## La lengua de Lengüín se pinta sobre la misma polilínea y sección que
## utiliza el controlador para el barrido. Sin una segunda curva decorativa
## ni un círculo más allá de la punta anunciada.
const PAINT: Texture2D = preload("res://game/assets/textures/remaster/tell01_02.webp")
# Muestra opaca del material rosa original dentro de la boca, no una textura
# ajena a la remasterización. La arista más oscura y la luz de arriba dan
# sección orgánica legible incluso en gris y a escala compacta.
const PAINT_MIN := Vector2(338.5, 149.5)
const PAINT_MAX := Vector2(345.5, 152.5)
const ACROSS := [-1.0, -0.75, -0.32, 0.12, 0.62, 1.0]
const SHADES := [Color("732b37"), Color("d18a88"), Color("fff3db"),
	Color("efbbb2"), Color("b26b6b"), Color("782a35")]


## Diámetro en la raíz y sección redondeada al final. También se consulta
## desde física: el extremo geométrico corresponde al último punto exacto.
static func radius_at(progress: float, root_width: float) -> float:
	var t := clampf(progress, 0.0, 1.0)
	return 0.5 * root_width * (1.0 - 0.32 * smoothstep(0.0, 0.82, t)) \
		* sqrt(maxf(0.0, 1.0 - pow(clampf((t - 0.93) / 0.07, 0.0, 1.0), 2)))


## Muestras sobre los segmentos que recibe física; nunca se interpola una
## curva ajena. Mantiene los vértices del trayecto y el extremo exacto.
static func _samples(path: PackedVector2Array) -> Dictionary:
	var points := PackedVector2Array()
	var progress := PackedFloat32Array()
	if path.size() < 2:
		return {"points": points, "progress": progress}
	var length := 0.0
	for i in range(1, path.size()):
		length += path[i - 1].distance_to(path[i])
	if length < 0.35:
		return {"points": points, "progress": progress}
	points.append(path[0])
	progress.append(0.0)
	var walked := 0.0
	for i in range(1, path.size()):
		var span := path[i - 1].distance_to(path[i])
		if span < 0.00001:
			continue
		var count := maxi(1, ceili(span / 5.0))
		# La parte que redondea la punta necesita detalle incluso cuando
		# la lengua está casi recogida.
		var steps: Array[float] = []
		for n in range(1, count + 1):
			steps.append(float(n) / count)
		for t in [0.93, 0.95, 0.975, 0.99]:
			var f: float = (t * length - walked) / span
			if f > 0.00001 and f < 0.99999:
				steps.append(f)
		steps.sort()
		var last := 0.0
		for f in steps:
			if f - last < 0.000001:
				continue
			points.append(path[i - 1].lerp(path[i], f))
			progress.append(clampf((walked + span * f) / length, 0.0, 1.0))
			last = f
		walked += span
	points[points.size() - 1] = path[path.size() - 1]
	progress[progress.size() - 1] = 1.0
	return {"points": points, "progress": progress}


## Malla pequeña de sección variable, sin nodos ni atlas duplicados. El
## contorno no supera radio_at; el centro no se desvía del barrido físico.
static func build_geometry(path: PackedVector2Array, root_width: float, color: Color) -> Dictionary:
	var samples := _samples(path)
	var samples_x: PackedVector2Array = samples.points
	var samples_t: PackedFloat32Array = samples.progress
	var vertices := PackedVector2Array()
	var indices := PackedInt32Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	if root_width <= 0.0 or samples_x.size() < 2:
		return {"vertices": vertices, "indices": indices, "colors": colors, "uvs": uvs,
			"centres": samples_x, "progress": samples_t}
	var texture_size := PAINT.get_size()
	var across_count := ACROSS.size()
	var inherited := color.lerp(Color.WHITE, 0.80)
	inherited.a = color.a
	for row in samples_x.size():
		var t := samples_t[row]
		var backward := samples_x[row] - samples_x[maxi(0, row - 1)]
		var forward := samples_x[mini(samples_x.size() - 1, row + 1)] - samples_x[row]
		var tangent := (backward.normalized() + forward.normalized()).normalized()
		if tangent.is_zero_approx():
			tangent = forward.normalized() if not forward.is_zero_approx() else backward.normalized()
		var normal := tangent.orthogonal()
		# El mismo lado iluminado hacia arriba tanto a derecha como a izquierda.
		if normal.y < 0.0:
			normal = -normal
		var radius := radius_at(t, root_width)
		# Un poco de sombra húmeda al nacer del hueco; conserva la luz
		# original y evita un corte de color en la comisura.
		var root_light := lerpf(0.68, 1.0, smoothstep(0.0, 0.18, t))
		if row == samples_x.size() - 1:
			vertices.append(samples_x[row])
			colors.append(SHADES[2] * inherited)
			uvs.append(Vector2(PAINT_MAX.x, PAINT_MIN.y + 1.3) / texture_size)
			var base := (row - 1) * across_count
			for j in range(across_count - 1):
				indices.append_array(PackedInt32Array([base + j, base + j + 1, vertices.size() - 1]))
			continue
		for j in across_count:
			var v: float = ACROSS[j]
			vertices.append(samples_x[row] + normal * radius * v)
			var shade: Color = SHADES[j] * inherited
			shade = Color(shade.r * root_light, shade.g * root_light, shade.b * root_light, shade.a)
			colors.append(shade)
			uvs.append(Vector2(lerpf(PAINT_MIN.x, PAINT_MAX.x, t),
				lerpf(PAINT_MIN.y, PAINT_MAX.y, (v + 1.0) * 0.5)) / texture_size)
		if row > 0:
			var a := (row - 1) * across_count
			var b := row * across_count
			for j in range(across_count - 1):
				indices.append_array(PackedInt32Array([a + j, a + j + 1, b + j,
					a + j + 1, b + j + 1, b + j]))
	return {"vertices": vertices, "indices": indices, "colors": colors, "uvs": uvs,
		"centres": samples_x, "progress": samples_t}


static func draw_strike(canvas: CanvasItem, path: PackedVector2Array, root_width: float, color: Color) -> void:
	var mesh := build_geometry(path, root_width, color)
	if mesh.indices.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), mesh.indices,
		mesh.vertices, mesh.colors, mesh.uvs, PackedInt32Array(), PackedFloat32Array(), PAINT.get_rid())


## Aviso espacial: guiones claros, contrastados y discretos, con el final
## abierto. No parece aún una lengua dañina y no depende del color.
static func draw_warning(canvas: CanvasItem, path: PackedVector2Array, root_width: float,
		progress: float, color: Color) -> void:
	if path.size() < 2:
		return
	var pairs := PackedVector2Array()
	var elapsed := 0.0
	var dash := maxf(8.0, root_width * 0.82)
	var period := dash * 1.9
	for i in range(1, path.size()):
		var a := path[i - 1]
		var delta := path[i] - a
		var length := delta.length()
		var d := 0.0
		while d < length - 0.001:
			var offset := fposmod(elapsed + d, period)
			var next := minf(length, d + (dash - offset if offset < dash else period - offset))
			if next <= d + 0.00001:
				d += 0.0001
				continue
			if offset < dash:
				pairs.append(a + delta * (d / length))
				pairs.append(a + delta * (next / length))
			d = next
		elapsed += length
	if not pairs.is_empty():
		var alpha := lerpf(0.60, 0.90, clampf(progress, 0.0, 1.0))
		var highlight := color.lerp(Color("fff3d4"), 0.72)
		highlight.a = alpha
		canvas.draw_multiline(pairs, Color(0.12, 0.08, 0.10, alpha), 3.8, true)
		canvas.draw_multiline(pairs, highlight, 1.85, true)
		var direction := (path[path.size() - 1] - path[path.size() - 2]).normalized()
		var tip := path[path.size() - 1]
		var wing := direction.orthogonal()
		var chevron := PackedVector2Array([tip - direction * 7.0 - wing * 3.0, tip,
			tip - direction * 7.0 + wing * 3.0])
		canvas.draw_polyline(chevron, Color(0.12, 0.08, 0.10, alpha), 3.8, true)
		canvas.draw_polyline(chevron, highlight, 1.85, true)
