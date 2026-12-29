extends RefCounted
## Acabados del manglar usados SOLO por sus mecanismos. La física
## determina la posición de cada apoyo, superficie y amarre, nunca al revés.
## Materiales raster originales de 0.45 y dibujo retenido. Se agrupan las
## ondas pequeñas de cada superficie en una lista de triángulos.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const WATER_RASTER := "res://game/assets/textures/entrance/adventure_scenes_v001.png"
const REFLECTION_RECT := Rect2(695, 988, 180, 16)
# El mangle pintado de 0.45 conserva los pies del arco; la madera
# jugable dispone de un atlas propio, con carga local a este bioma.
const MANGROVE_SCENERY := "res://game/assets/textures/remaster/world6.webp"
const ROOT_CLUSTER_RECT := Rect2(10, 560, 266, 158)
const FLOATWOOD := "res://game/assets/textures/environments/pantano_de_raices/mechanisms/mangrove_floatwood_v003.webp"
const LOGS := [Rect2(4,4,297,300), Rect2(310,4,300,295)]
# Centros y radio mediano del borde de corteza, medidos en los dos recortes.
const WOOD_PITH := [Vector2(148,151.5), Vector2(150.7,147.4)]
const WOOD_RADIUS := [146.0,146.25]
const WET_ROOT := Rect2(4,308,384,126)
const WOVEN_MAT := Rect2(4,442,384,121)
const MUD_RASTER := "res://game/assets/textures/environments/campaign/biome_terrain_v001.webp"
const MUD_RECT := Rect2(518, 136, 500, 48)
const WET_DEEP := Color("244441")


static func channel_surface(x: float, length: float, dock_pull: float, lane_depth: float) -> float:
	var f := clampf((x - dock_pull) / maxf(1.0, length - 2.0 * dock_pull), 0.0, 1.0)
	return 27.0 + lane_depth * smoothstep(0.05, 0.31, f) * (1.0 - smoothstep(0.69, 0.95, f))


static func channel_water(canvas: CanvasItem, length: float, dock_pull: float,
	lane_depth: float, clock: float, current: float = 0.0) -> void:
	_water(canvas, length, 27.0, clock, current, dock_pull, lane_depth)



static func profile_surface(x: float, length: float, dock_pull: float,
	profile: PackedVector2Array) -> float:
	# La muestra la entrega el mecanismo físico; t representa progreso
	# entre amarres, Y su altura local real. Clampa fuera del trayecto.
	if profile.is_empty():
		return 27.0
	var f := clampf((x - dock_pull) / maxf(1.0, length - 2.0 * dock_pull), 0.0, 1.0)
	for i in range(1, profile.size()):
		if f < profile[i].x:
			var a := profile[i - 1]
			var b := profile[i]
			return lerpf(a.y, b.y, clampf((f - a.x) / maxf(0.0001, b.x - a.x), 0.0, 1.0))
	return profile[profile.size() - 1].y


static func water_profile(canvas: CanvasItem, length: float, dock_pull: float,
	profile: PackedVector2Array, clock: float, current: float = 0.0) -> void:
	_water(canvas, length, 27.0, clock, current, dock_pull, 0.0, profile)

static func water(canvas: CanvasItem, length: float, surface_y: float, clock: float, current: float = 0.0) -> void:
	_water(canvas, length, surface_y, clock, current, 0.0, 0.0)


static func _height(x: float, length: float, base: float, dock: float, lane: float,
	profile: PackedVector2Array) -> float:
	if not profile.is_empty():
		return profile_surface(x, length, dock, profile)
	return base if absf(lane) < 0.001 else base + channel_surface(x, length, dock, lane) - 27.0


static func _water(canvas: CanvasItem, length: float, base: float, clock: float, current: float,
	dock: float, lane: float, profile: PackedVector2Array = PackedVector2Array()) -> void:
	if length <= 1.0:
		return
	# El agua empieza exactamente donde empieza el volumen de agua.
	# La línea de superficie es una ondulación corta y tenue, no un borde
	# de terreno. El fango visible cuando baja se dibuja por separado.
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var uv := PackedVector2Array()
	var texture := _texture(canvas, WATER_RASTER, &"_wet_water_raster")
	var tex_size := texture.get_size()
	var tex_start := REFLECTION_RECT.position / tex_size
	var tex_end := REFLECTION_RECT.end / tex_size
	# Profile bands subdivide the transitions, not only the ends; both
	# the reflective surface and dark cast follow the same heights.
	const TILE := 382.0
	for k in 3:
		points = PackedVector2Array()
		colors = PackedColorArray()
		indices = PackedInt32Array()
		var x := 0.0
		while x < length - 0.05:
			var tile_index := floori(x / TILE + 0.00001)
			var local := x - tile_index * TILE
			var sample_step := minf(26.0 if absf(lane) > 0.01 or not profile.is_empty() else TILE, TILE - local)
			var step := minf(maxf(sample_step, 0.06), length - x)
			var y0 := _height(x, length, base, dock, lane, profile)
			var y1 := _height(x + step, length, base, dock, lane, profile)
			var top := 0.0 if k < 2 else 1.0
			var bottom := 520.0 if k == 0 else (72.0 if k == 1 else 81.0)
			var face := PackedVector2Array([Vector2(x, y0 + top), Vector2(x + step, y1 + top),
				Vector2(x + step, y1 + bottom), Vector2(x, y0 + bottom)])
			var paint := PackedColorArray([Color("476d62"), Color("486f64"), Color("253c35"), Color("203737")])
			if k == 1:
				paint = PackedColorArray([Color("c6d9d4e6"), Color("c6d9d4e6"), Color("90ad9fbe"), Color("90ad9fbe")])
				var u0 := lerpf(tex_start.x, tex_end.x, local / TILE)
				var u1 := lerpf(tex_start.x, tex_end.x, (local + step) / TILE)
				if tile_index % 2:
					u0 = lerpf(tex_end.x, tex_start.x, local / TILE)
					u1 = lerpf(tex_end.x, tex_start.x, (local + step) / TILE)
				uv.append_array(PackedVector2Array([Vector2(u0, tex_start.y), Vector2(u1, tex_start.y),
					Vector2(u1, tex_end.y), Vector2(u0, tex_end.y)]))
			elif k == 2:
				paint = PackedColorArray([Color("52766e10"), Color("52766e10"), Color("43675dff"), Color("41655bff")])
			_mesh_quad(points, colors, indices, face, paint)
			x += step
		if k == 1:
			RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors,
				uv, PackedInt32Array(), PackedFloat32Array(), texture.get_rid())
		else:
			RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors)
	var speed := clampf(current, -300.0, 300.0)
	var flow := signf(speed)
	var intensity := clampf(absf(speed) / 270.0, 0.0, 1.0)
	points = PackedVector2Array()
	colors = PackedColorArray()
	indices = PackedInt32Array()
	# Las rayas van a distinto ritmo según profundidad: flujo en el agua
	# real, no confeti. Son lóbulos cortos en vez de un riel.
	for row in 4:
		var spacing := 104.0 + row * 19.0
		# El reloj del adorno no depende de la velocidad instantánea:
		# si se congela por accesibilidad no salta la fase de una onda
		# al invertir el peso. La dirección se mantiene en su silueta.
		var drift := fposmod(clock * 10.0 * (1.0 - row * 0.14), spacing)
		var depth: float = [3.0, 15.0, 33.0, 57.0][row]
		for i in range(-1, ceili(length / spacing) + 1):
			var phase := i * 1.83 + row * 2.69
			var center := i * spacing + drift + row * 35.0
			var size := lerpf(24.0, 64.0, 0.5 + 0.5 * sin(phase)) + intensity * 14.0
			var from_x := clampf(center - size * 0.5, 0, length)
			var to_x := clampf(center + size * 0.5, 0, length)
			if to_x - from_x < 3.0:
				continue
			var height := maxf(1.4, depth + 2.6 * sin(phase + clock * 0.72))
			var mx := lerpf(from_x, to_x, 0.57 + flow * 0.1)
			var top := Vector2(mx, _height(mx, length, base, dock, lane, profile) + height + 1.2)
			var start := Vector2(from_x, _height(from_x, length, base, dock, lane, profile) + height)
			var end := Vector2(to_x, _height(to_x, length, base, dock, lane, profile) + height)
			var thickness := 1.5 + (1.0 - float(row) / 4.0) * (intensity + 0.35)
			var opacity := (0.47 - row * 0.078) * (0.68 + 0.32 * sin(clock * 0.9 + phase))
			var tint := Color(0.73, 0.90, 0.80, opacity)
			_taper(points, colors, indices, start, top, end, thickness, tint)
			if intensity > 0.52 and row == 0 and to_x - from_x > 18:
				_taper(points, colors, indices, start + Vector2(8, 4), top + Vector2(1, 4),
					end - Vector2(6, -4), 1.4, Color(tint, opacity * 0.52))
	if not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors)
	# Sombra capilar y vertical de cada orilla, no un nuevo apoyo.
	for side: int in [-1, 1]:
		var edge_x := 0.0 if side < 0 else length
		var inward := -side * minf(length * 0.25, 55.0)
		var edge := Vector2(edge_x, _height(edge_x, length, base, dock, lane, profile))
		var inner := Vector2(edge_x + inward, _height(edge_x + inward, length, base, dock, lane, profile))
		canvas.draw_polygon(PackedVector2Array([edge, inner, inner + Vector2(0, 130), edge + Vector2(0, 130)]),
			PackedColorArray([Color("243e3899"), Color("294c4000"), Color("294c4000"), Color("253a327f")]))


static func wake(canvas: CanvasItem, center: Vector2, deck_width: float, velocity: float, immersion: float, clock: float) -> void:
	# center = (centro cubierta X, coordenada superficie agua Y) en
	# el espacio local de la balsa. La estela no asciende con los pies.
	var intensity := clampf(absf(velocity) / 250.0, 0.0, 1.0)
	if intensity < 0.025:
		return
	var back := -signf(velocity)
	var origin := center + Vector2(back * (deck_width * 0.48), 0.0)
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var weight := clampf(immersion / 45.0, 0.0, 1.0)
	var span := 24.0 + intensity * 93.0
	for k in 5:
		var age := float(k) / 5.0
		var shift := fposmod(clock * 0.62, 1.0) * 7.2
		var start := origin + Vector2(back * (4.0 + age * 28.0 + shift), 2.0 + age * 3.5)
		var bend := start + Vector2(back * span * 0.38, 4.0 + age * 8.0)
		var end := start + Vector2(back * span, 4.0 + age * 14.0)
		# La estela se ensancha y deja de ser visible detrás. Proa activa
		# (más avance) dibuja más longitud, popa/centro al frenar menos.
		_taper(points, colors, indices, start, bend, end, 2.0 + intensity * (1.7 + weight),
			Color(0.80, 0.92, 0.76, (1.0 - age) * intensity * 0.68))
	var bow := center - Vector2(back * deck_width * 0.45, 0.0)
	_taper(points, colors, indices, bow + Vector2(-back * 3, 0), bow + Vector2(-back * 16, 2),
		bow + Vector2(-back * (26.0 + 13.0 * intensity), 10), 2.5,
		Color(0.85, 0.94, 0.79, 0.52 * intensity))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors)


static func raft_body(canvas: Node2D, half_width: float) -> void:
	# Balsa de tres troncos, no tablón plano. La cubierta superior nace
	# donde el cuerpo de ForestMovingPlatform tiene su apoyo (y=0).
	# Los cilindros inferiores son flotabilidad ilustrada, sin otro piso.
	var w := maxf(24.0, half_width)
	var ends := [0.0, 5.0, 13.0]
	var heights := [19.0, 17.0, 15.0]
	var lights := [Color("ceb58b"), Color("b1956b"), Color("8c8460")]
	var shadows := [Color("645344"), Color("55493a"), Color("414d3e")]
	for n in range(2, -1, -1):
		var y := 10.1 * n
		var pad: float = ends[n]
		var h: float = heights[n]
		var l := -w + pad
		var r := w - pad
		var bounds := Rect2(l, y, r - l, h)
		var hull := PackedVector2Array([Vector2(l, y if n == 0 else y + 3.2),
			Vector2(l + 10, y if n == 0 else y + 0.8), Vector2(r - 8, y + 0.5),
			Vector2(r - 1, y + 4.8), Vector2(r, y + h * 0.57), Vector2(r - 9, y + h - 1.2),
			Vector2(lerpf(l,r,0.64),y + h), Vector2(lerpf(l,r,0.16), y + h * 0.92),
			Vector2(l + 2.0, y + h * 0.72)])
		ART.facet(canvas, hull, bounds, ART.MANGROVE, lights[n], shadows[n])
		# Reflejos y testas encima de cada material, con un único comando
		# por tronco. Sin transformaciones ni círculos/polilíneas separados.
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		var indices := PackedInt32Array()
		var shine := PackedVector2Array([Vector2(l + 13, y + 3.0),
			Vector2(lerpf(l,r,0.28),y + 3.7), Vector2(lerpf(l,r,0.59),y + 2.8),
			Vector2(r - 15, y + 4.4)])
		_stroke(points, colors, indices, shine, 1.65, Color("f0cf9a70"))
		for side: float in [-1.0, 1.0]:
			var center := Vector2(side * (w - pad - 5.8), y + h * 0.52)
			var radius := h * 0.49
			var axis := Vector2(radius * 0.61, radius)
			_disk(points, colors, indices, center, axis, Color("544938"))
			_disk(points, colors, indices, center, axis * 0.81,
				Color("c1a477").lerp(Color("75765a"), n * 0.21))
			for ring: float in [0.36, 0.61]:
				var curve := PackedVector2Array()
				for step in range(14):
					var angle := lerpf(float(n) * 0.27, TAU * 0.91, float(step) / 13.0)
					curve.append(center + Vector2(-0.27,0.5) + Vector2.from_angle(angle) * axis * ring)
				_stroke(points, colors, indices, curve, 1.0, Color("746049"))
			_stroke(points, colors, indices, PackedVector2Array([center + Vector2(-0.61, -1),
				center + axis * Vector2(0.48, 0.54)]), 0.9, Color("715b43"))
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors)
	# Cinchas trenzadas y cuerda de unión en tres cuartos. Se curvan
	# alrededor del cilindro y acompañan su inclinación, nunca flotan.
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for i in 4:
		var x := lerpf(-w * 0.74, w * 0.74, float(i) / 3.0)
		var cord := PackedVector2Array([Vector2(x-3, 0), Vector2(x-7, 5),
			Vector2(x+2, 14), Vector2(x+5, 23), Vector2(x+1, 33)])
		_stroke(points, colors, indices, cord, 7.3, Color("403b2e"))
		_stroke(points, colors, indices, cord, 4.6, Color("c2ab77"))
		_stroke(points, colors, indices, cord, 1.6, Color("ecdaa680"))
	_stroke(points, colors, indices, PackedVector2Array([Vector2(-w, 0), Vector2(w, 0)]), 1.7, Color("d7c097"))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors)
	ART.prop(canvas, ART.ROPE_KNOT, Vector2(0.0, 12.0), 30.0)


static func bank_growth(canvas: Node2D, edge: Vector2, side: float, phase: int = 0) -> void:
	# Plantas originales del manglar; pequeñas, detrás del amarre,
	# con pies en la película de agua. Nunca otro islote físico.
	var texture := _texture(canvas, MANGROVE_SCENERY, &"_wet_scenery")
	var spread := 43.0 + clampi(phase, 1, 3) * 5.0
	var left := edge.x + (8.0 if side > 0 else -spread - 8.0)
	var pos := Rect2(left, edge.y - spread * 0.73, spread, spread)
	# El nenúfar del atlas mantiene forma y proporción; alfa y gradación
	# suave en su pie para no presentar otro horizonte rígido.
	canvas.draw_texture_rect_region(texture, pos, Rect2(2, 770, 380, 380),
		Color("c1cba5b5"), false, true)


static func log_face(canvas: Node2D, radius: float, serial: int) -> void:
	var index := posmod(serial, 2)
	var cell: Rect2 = LOGS[index]
	var factor: float = radius / WOOD_RADIUS[index]
	var center: Vector2 = WOOD_PITH[index]
	var at := Rect2(-center * factor, cell.size * factor)
	canvas.draw_texture_rect_region(_texture(canvas, FLOATWOOD, &"_wet_floatwood_v3"), at, cell)


static func reed_mat(canvas: Node2D, rect: Rect2) -> void:
	# Los flecos cuelgan por debajo de un apoyo unidireccional; el borde
	# que encuentra Diego es la cresta de la trenza, no su centro.
	var factor := (rect.size.x + 2.0) / WOVEN_MAT.size.x
	var at := Rect2(rect.position - Vector2(1.0, 8.0 * factor), WOVEN_MAT.size * factor)
	canvas.draw_texture_rect_region(_texture(canvas, FLOATWOOD, &"_wet_floatwood_v3"), at, WOVEN_MAT)


static func root(canvas: Node2D, rect: Rect2, variant: int = 0, supported: bool = true,
	clip_under: bool = false) -> void:
	if rect.size.x < 4.0 or rect.size.y < 4.0:
		return
	var texture := _texture(canvas, FLOATWOOD, &"_wet_floatwood_v3")
	var light: Color = [Color("f8f6df"), Color("f6ead7"), Color("e1eede")][clampi(variant, 0, 2)]
	if not supported:
		light = light.lerp(Color("839b90"), 0.35)
	# Escala uniforme: los extremos pintados conservan su forma; los mástiles
	# muy largos se revisten con muestras de la zona interior, nunca se estiran.
	var factor := minf(rect.size.x / WET_ROOT.size.x, minf(rect.size.y, 52.0) / 78.0)
	var pos := rect.position - Vector2(0, 4.0 * factor)
	var max_y := minf(WET_ROOT.size.y, 4.0 + rect.size.y / factor) if clip_under else WET_ROOT.size.y
	var side := 60.0
	for end in 2:
		var from := 0.0 if end == 0 else WET_ROOT.size.x - side
		var dest := pos if end == 0 else pos + Vector2(rect.size.x - side * factor, 0)
		var src := Rect2(WET_ROOT.position + Vector2(from,0), Vector2(side,max_y))
		canvas.draw_texture_rect_region(texture, Rect2(dest, src.size * factor), src, light, false, true)
	var middle := WET_ROOT.size.x - side * 2.0
	var left := side * factor
	var limit := rect.size.x - left
	var n := 0
	while left < limit - 0.01:
		var width := minf(limit - left, middle * factor)
		var src_x := side if n == 0 else side + (middle - width / factor) * .52
		var src := Rect2(WET_ROOT.position + Vector2(src_x,0), Vector2(width / factor, max_y))
		canvas.draw_texture_rect_region(texture, Rect2(pos + Vector2(left,0), Vector2(width, max_y * factor)), src, light, false, true)
		left += width
		n += 1


static func root_arch(canvas: Node2D, rect: Rect2, surface_y: float, variant: int = 0) -> void:
	# La raíz nace en el apoyo, no en un pedestal desconectado. Se
	# ramifica por debajo y sus puntas se sumergen en el agua real.
	# Todo el canto superior sigue en la cota exacta de rect.
	var depth := surface_y - rect.end.y
	if depth < 8.0:
		root(canvas, rect, variant)
		return
	var direction := -1.0 if posmod(roundi(rect.position.x * 0.17), 3) == 1 else 1.0
	var bottom := surface_y + 17.0
	var top := rect.end.y - minf(10.0, rect.size.y * 0.38)
	var draw_height := bottom - top
	var draw_width := minf(rect.size.x * 1.35, draw_height * 1.55)
	var center := rect.get_center().x - direction * rect.size.x * 0.14
	var dest := Rect2(center - draw_width * 0.50, top, draw_width, draw_height)
	# En vez de tres patas paralelas se abre una raíz principal oblicua
	# y un nudo bifurcado bajo su manto de raíces. La silueta raster veteada
	# de world6 mantiene las mismas formas y material del manglar lejano.
	var source := ROOT_CLUSTER_RECT
	var crop_width := minf(source.size.x, draw_width / maxf(draw_height, 1.0) * source.size.y)
	source.position.x += (source.size.x - crop_width) * 0.31
	source.size.x = crop_width
	var texture := _texture(canvas, MANGROVE_SCENERY, &"_wet_scenery")
	var uv_start := source.position / texture.get_size()
	var uv_end := source.end / texture.get_size()
	var left_u := uv_start.x if direction > 0 else uv_end.x
	var right_u := uv_end.x if direction > 0 else uv_start.x
	# Los recortes de atlas conservan su alfa, pero un corte interior
	# puede tener un borde de píxel opaco (tinta de fondo de la escena).
	# Fundir ambos laterales y pie con el agua en UNA malla texturada:
	# nada de paneles rectangulares detrás del borde físico de la raíz.
	var columns := PackedFloat32Array([0.0, 0.15, 0.31, 0.52, 0.72, 0.86, 1.0])
	var rows := PackedFloat32Array([0.0, 0.18, 0.43, 0.70, 0.86, 1.0])
	var mesh := PackedVector2Array()
	var texcoords := PackedVector2Array()
	var tint := PackedColorArray()
	var tris := PackedInt32Array()
	for row in rows.size():
		var v := rows[row]
		for column in columns.size():
			var u := columns[column]
			var edge := smoothstep(0.0, 0.22, u) * smoothstep(0.0, 0.22, 1.0 - u)
			var under := smoothstep(0.57, 1.0, v)
			var shade := Color("bdba95").lerp(Color("81977e"), under)
			# Mota pintada se funde al emerger; el borde superior y la
			# textura de apoyo permanecen reales y opacos por separado.
			mesh.append(dest.position + dest.size * Vector2(u, v))
			texcoords.append(Vector2(lerpf(left_u, right_u, u), lerpf(uv_start.y, uv_end.y, v)))
			tint.append(Color(shade, edge * (1.0 - under * 0.95)))
			if row > 0 and column > 0:
				var k := (row - 1) * columns.size() + column - 1
				var next := k + columns.size()
				tris.append_array(PackedInt32Array([k, k+1, next+1, k, next+1, next]))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), tris, mesh, tint, texcoords,
		PackedInt32Array(), PackedFloat32Array(), texture.get_rid())

	root(canvas, rect, variant)
	# Ondulación de contacto irregular en el pie, al nivel físico exacto.
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for i in 3:
		var x := center + (i - 1) * draw_width * 0.32
		var y := surface_y + 3.0 + i % 2 * 4.0
		_taper(points, colors, indices, Vector2(x - 15.0, y), Vector2(x, y + 1.8),
			Vector2(x + 22.0, y), 1.5, Color("b3dacc9a"))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors)


static func mud_bed(canvas: Node2D, rect: Rect2, water_level: float) -> void:
	# Suelo real de vado único. La pintura de turba húmeda conserva
	# volumen aunque el agua baje por él; no un panel marrón liso.
	var amount := maxf(0.0, water_level - rect.position.y)
	if amount <= 1.0:
		return
	var end_y := water_level + 15.0
	var exposed := smoothstep(0.0, 22.0, amount)
	var tile := 210.0
	var x := rect.position.x
	var i := 0
	var texture := _texture(canvas, MUD_RASTER, &"_wet_mud_raster")
	var tex_size := texture.get_size()
	var uv0 := MUD_RECT.position / tex_size
	var uv1 := MUD_RECT.end / tex_size
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	while x < rect.end.x - 0.05:
		var step := minf(tile, rect.end.x - x)
		# Más de un segmento horizontal incluso en primer y último
		# trozo para que el borde de sedimento no termine en columna.
		for k in 6:
			var u0 := float(k) / 6.0
			var u1 := float(k + 1) / 6.0
			var x0 := x + step * u0
			var x1 := x + step * u1
			var frac0 := step * u0 / tile
			var frac1 := step * u1 / tile
			var left := lerpf(uv0.x, uv1.x, frac0)
			var right := lerpf(uv0.x, uv1.x, frac1)
			if i % 2:
				left = lerpf(uv1.x, uv0.x, frac0)
				right = lerpf(uv1.x, uv0.x, frac1)
			var edge0 := smoothstep(0.0, 27.0, x0 - rect.position.x) * smoothstep(0.0, 27.0, rect.end.x - x0)
			var edge1 := smoothstep(0.0, 27.0, x1 - rect.position.x) * smoothstep(0.0, 27.0, rect.end.x - x1)
			var face := PackedVector2Array([Vector2(x0, rect.position.y), Vector2(x1, rect.position.y),
				Vector2(x1, end_y), Vector2(x0, end_y)])
			_mesh_quad(points, colors, indices, face, PackedColorArray([
				Color(Color("9e9472"), edge0 * 0.95), Color(Color("9e9472"), edge1 * 0.95),
				Color(Color("4d6654"), edge1 * 0.06), Color(Color("4d6654"), edge0 * 0.06)]))
			uv.append_array(PackedVector2Array([Vector2(left, uv0.y), Vector2(right, uv0.y),
				Vector2(right, uv1.y), Vector2(left, uv1.y)]))
		x += step
		i += 1

	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors,
		uv, PackedInt32Array(), PackedFloat32Array(), texture.get_rid())
	# Brillo del barro mojado en charcos irregulares dentro del vado;
	# las burbujas de fauna las anuncia otro sistema.
	points = PackedVector2Array()
	colors = PackedColorArray()
	indices = PackedInt32Array()
	for n in range(ceili(rect.size.x / 44.0)):
		var pos_x := minf(rect.end.x - 13.0, rect.position.x + 14.0 + n * 44.0)
		var height := rect.position.y + 12.0 + fposmod(n * 7.3, maxf(5.0, amount - 8.0))
		if height > water_level - 3.0:
			continue
		var width := minf(16.0 + fposmod(n * 3.1, 25.0), rect.end.x - pos_x)
		_taper(points, colors, indices, Vector2(pos_x - 8.0, height), Vector2(pos_x + width * 0.42, height - 1.5),
			Vector2(pos_x + width, height), 3.0, Color("c5c6a37b"))
	if not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors)
	if exposed > 0.01:
		canvas.draw_line(rect.position, Vector2(rect.end.x, rect.position.y), Color("c4b394"), 1.9, true)


static func low_branch(canvas: Node2D, rect: Rect2) -> void:
	# Obstáculo macizo: la sombra y el canto inferior se quedan dentro
	# de su perfil real. No descolgar hojas falsas que sugieran daño.
	anchor_vine(canvas, rect.position + Vector2(10, 4), -1.0, false, 0.46)
	anchor_vine(canvas, Vector2(rect.end.x - 11.0, rect.position.y + 3.0), 1.0, false, 0.46)
	root(canvas, rect, 1, true, true)
	if rect.size.y < 7:
		return
	var left := rect.position + Vector2(0, rect.size.y - 2)
	var right := Vector2(rect.end.x, left.y)
	canvas.draw_line(left, right, Color("423d30"), 3.6, true)
	for x in range(int(rect.position.x + 19.0), int(rect.end.x - 8.0), 70):
		# Nudos en forma de V hacia abajo, reflejo corto sobre la madera.
		var at := Vector2(x, right.y - 4.0)
		canvas.draw_polyline(PackedVector2Array([at + Vector2(-5, -6), at, at + Vector2(5,-6)]),
			Color("bcaa7cbd"), 1.8, true)


static func dock(canvas: Node2D, rect: Rect2, rope_anchor: Vector2, tied: bool) -> void:
	root(canvas, rect, 1)
	# Postes visuales, no colisión sobre tablones.
	# Sin cuerda flotando cuando no está ligada a la embarcación.
	var x := rect.position.x if rope_anchor.x < rect.get_center().x else rect.end.x
	var foot := Vector2(x, rect.position.y)
	var pole := Rect2(foot + Vector2(-8, -27), Vector2(16, 57))
	ART.slab(canvas, pole, ART.MANGROVE, Color("ae9670"))
	canvas.draw_line(pole.position, pole.position + Vector2(16, 0), Color("d2c49a"), 2.0, true)
	ART.prop(canvas, ART.ROPE_KNOT, foot - Vector2(0, 16), 32.0)
	if tied:
		_rope(canvas, foot - Vector2(0, 15), rope_anchor, 5.0)


static func anchor_vine(canvas: Node2D, anchor: Vector2, side: float = 1.0, knot: bool = true, veil: float = 1.0) -> void:
	# La liana sale de una raíz oblicua sostenida por el manglar, no de
	# una tabla flotante. El soporte queda en segundo plano, sin borde
	# de plataforma; la propia liana conserva el agarre/colisión.
	var sign := -1.0 if side < 0.0 else 1.0
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var texcoords := PackedVector2Array()
	var source := ART.cell(ART.MANGROVE)
	var tex_size: Vector2 = ART.ATLAS.get_size()
	for branch in 2:
		var tip := anchor + Vector2(sign * (106.0 - branch * 47.0), -181.0 + branch * 47.0)
		var bend := anchor + Vector2(sign * (48.0 + branch * 32.0), -54.0 - branch * 26.0)
		var base := points.size()
		for n in range(10):
			var t := float(n) / 9.0
			var point := anchor.lerp(bend, t).lerp(bend.lerp(tip, t), t)
			var tangent := (bend - anchor).lerp(tip - bend, t).normalized()
			var normal := tangent.orthogonal()
			var width := lerpf(11.0, 20.0 if branch == 0 else 9.0, t)
			var opacity := 1.0 - smoothstep(0.52, 1.0, t) * 0.89
			points.append(point - normal * width)
			points.append(point + normal * width * 0.80)
			colors.append(Color(Color("756d4fb8").lerp(Color("6478661a"), 1.0 - opacity), opacity * veil * 0.75))
			colors.append(Color(Color("4a4b3baf").lerp(Color("63765c1a"), 1.0 - opacity), opacity * veil * 0.7))
			texcoords.append((source.position + Vector2(source.size.x * t, source.size.y * (0.12 + branch * 0.29))) / tex_size)
			texcoords.append((source.position + Vector2(source.size.x * t, source.size.y * (0.38 + branch * 0.29))) / tex_size)
			if n > 0:
				var k := base + (n - 1) * 2
				indices.append_array(PackedInt32Array([k, k+1, k+3, k, k+3, k+2]))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors,
		texcoords, PackedInt32Array(), PackedFloat32Array(), ART.ATLAS.get_rid())
	if knot:
		ART.prop(canvas, ART.ROPE_KNOT, anchor, 26.0)


static func mooring(canvas: Node2D, bank_foot: Vector2, side: float, raft_hook: Vector2,
	tied: bool) -> void:
	# bank_foot es suelo físico de la orilla, raft_hook el punto de
	# reposo real de la cuerda en la balsa; no hay cuerda estirada
	# cuando navega. El poste y el anillo no son un nuevo apoyo.
	var x := bank_foot.x
	var y := bank_foot.y
	var pole := PackedVector2Array([Vector2(x-8, y+13), Vector2(x-10, y-28),
		Vector2(x-4, y-42), Vector2(x+7, y-40), Vector2(x+11, y-29), Vector2(x+9, y+13)])
	ART.facet(canvas, pole, Rect2(x-11, y-43, 23, 57), ART.MANGROVE, Color("c4a97c"), Color("584a33"))
	ART.prop(canvas, ART.ROPE_KNOT, bank_foot - Vector2(0, 20), 30.0)
	var hook := bank_foot + Vector2(signf(side) * 5.0, -17.0)
	# Un amarre local nunca alcanza otra orilla o un tramo dormido.
	# El límite cubre holgadamente el atraque aun con variación de marea.
	if tied and hook.distance_squared_to(raft_hook) < 160.0 * 160.0:
		_rope(canvas, hook, raft_hook, 4.8)


static func sluice(canvas: Node2D, anchor: Vector2, rope_target: Vector2, opened: float, counterweight: float) -> void:
	# anchor centro del polea/soporte real; rope_target es el punto
	# real de enganche del contrapeso; no se añade pared jugable. La
	# cuerda nunca apunta a otro mecanismo que el activo.
	anchor_vine(canvas, anchor + Vector2(0, 5), -1.0)
	_rope(canvas, anchor, rope_target, 5.0)
	ART.prop(canvas, ART.PULLEY, anchor, 55.0)
	ART.prop(canvas, ART.WEIGHT, rope_target, 39.0, Color("f0e2ba").lerp(Color("becda7"), clampf(counterweight, 0.0, 1.0)))
	var angle := lerpf(-PI * 0.8, -PI * 0.2, clampf(opened, 0.0, 1.0))
	ART.rivet(canvas, anchor, 5.0, Color("ad8d58"))
	canvas.draw_line(anchor, anchor + Vector2.from_angle(angle) * 13.0, Color("eee3b1"), 3.0, true)


static func _rope(canvas: CanvasItem, from: Vector2, to: Vector2, width: float) -> void:
	var direction := to - from
	if direction.length_squared() <= 0.1:
		return
	var middle := from.lerp(to, 0.5) + Vector2(0, minf(direction.length() * 0.12, 14.0))
	var path := PackedVector2Array()
	for n in 9:
		var t := float(n) / 8.0
		path.append(from.lerp(middle, t).lerp(middle.lerp(to, t), t))
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	_stroke(points, colors, indices, path, width + 2.2, Color("50402c"))
	_stroke(points, colors, indices, path, width, Color("cfaf78"))
	var normal := direction.normalized().orthogonal() * width * 0.40
	for i in range(1, path.size() - 1):
		_stroke(points, colors, indices, PackedVector2Array([path[i] - normal + direction.normalized() * 1.1,
			path[i] + normal - direction.normalized() * 1.1]), 1.35, Color("85674cbd"))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors)


static func _stroke(points: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array,
	path: PackedVector2Array, width: float, tint: Color) -> void:
	# Borde con alfa de cobertura conservado al agrupar las cuerdas y
	# los anillos (sin MSAA, compatible con el móvil). Un trazo es una
	# tira de triángulos con bisel continuo, no cientos de draw calls.
	if path.size() < 2:
		return
	var base := points.size()
	var radius := width * 0.5
	for i in path.size():
		var a := path[i] - path[maxi(0, i - 1)]
		var b := path[mini(i + 1, path.size() - 1)] - path[i]
		var tangent := (a.normalized() + b.normalized()).normalized()
		var normal := tangent.orthogonal()
		for offset: float in [-radius - 0.65, -radius, radius, radius + 0.65]:
			points.append(path[i] + normal * offset)
			colors.append(Color(tint, 0.0) if absf(offset) > radius + 0.1 else tint)
		if i > 0:
			var k := base + (i - 1) * 4
			for column in range(3):
				var v := k + column
				indices.append_array(PackedInt32Array([v, v+1, v+5, v, v+5, v+4]))


static func _disk(points: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array,
	center: Vector2, axis: Vector2, tint: Color) -> void:
	var base := points.size()
	points.append(center)
	colors.append(tint)
	for i in range(17):
		var n := Vector2.from_angle(TAU * float(i) / 16.0)
		points.append(center + n * axis)
		colors.append(tint)
		points.append(center + n * (axis + Vector2(0.6, 0.6)))
		colors.append(Color(tint, 0.0))
		if i > 0:
			var v := base + i * 2 - 1
			indices.append_array(PackedInt32Array([base, v, v+2, v, v+1, v+3, v, v+3, v+2]))


static func _mesh_quad(points: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array,
	face: PackedVector2Array, tints: PackedColorArray) -> void:
	var base := points.size()
	points.append_array(face)
	colors.append_array(tints)
	indices.append_array(PackedInt32Array([base, base+1, base+2, base, base+2, base+3]))


static func _taper(points: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array,
	start: Vector2, middle: Vector2, end: Vector2, thickness: float, tint: Color) -> void:
	var base := points.size()
	points.append_array(PackedVector2Array([start, middle - Vector2(0, thickness * 0.5),
		end, middle + Vector2(0, thickness * 0.5)]))
	colors.append_array(PackedColorArray([Color(tint, 0.0), tint, Color(tint, 0.0), tint]))
	indices.append_array(PackedInt32Array([base, base+1, base+3, base+1, base+2, base+3]))


static func _texture(canvas: CanvasItem, path: String, slot: StringName) -> Texture2D:
	# Los scripts de composición compartida pueden conocer RootSwamp
	# por tipo. No cargar el atlas de Pantano ni de raíces al abrir
	# otro mundo: recurso en la instancia que dibuja, nunca un preload
	# pesado/global ni una variable static que impida liberarlo al salir.
	# Una única carga por objeto; ResourceLoader comparte la textura
	# entre los mecanismos de la escena. El meta se libera con el nodo.
	if not canvas.has_meta(slot):
		canvas.set_meta(slot, load(path))
	return canvas.get_meta(slot, null) as Texture2D
