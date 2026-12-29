extends Node2D
## Arrecife y caliza pintados: cámara de fondo mate, cantos sólidos recortados
## y repisas sobre su contacto real. Exclusivo de los tres secretos de Coral.
const STONE := preload("res://game/assets/textures/environments/costa_de_coral/penasco_v002.webp")
const LEDGE := preload("res://game/assets/textures/environments/costa_de_coral/repisa_v002.webp")
const WOOD := preload("res://game/assets/textures/environments/costa_de_coral/barca_v002.webp")
const ROCK_SHADER := preload("res://game/features/levels/coral/coral_rock_surface.gdshader")
const SEDIMENT := preload("res://game/assets/textures/environments/costa_de_coral/estratos_v002.webp")
const WIDTH := [1540.0, 1515.0, 1530.0]

var phase := 1
var _outer := PackedVector2Array()


static func make_background(entrance: Vector2, number: int) -> Node2D:
	var art := new()
	art.name = "SecretLimestoneBackdrop"
	art.position = entrance
	art.z_index = -9
	art.phase = number
	art.material = _rock_material(360.0, true)
	return art


static func _rock_material(depth: float, recessed := false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = ROCK_SHADER
	mat.set_shader_parameter("reef_rock", STONE)
	mat.set_shader_parameter("sediment", SEDIMENT)
	mat.set_shader_parameter("face_depth", depth)
	mat.set_shader_parameter("recessed", recessed)
	return mat


func _ready() -> void:
	var w: float = WIDTH[phase - 1]
	# La gruta se cobija entre masas de caliza. En el muelle la roca
	# queda bajo el embarcadero y nunca tapa el cielo de su cubierta.
	var roof := -132.0 if phase == 1 else 12.0
	var bottom := 570.0 if phase == 1 else 670.0
	var knots := PackedVector2Array([
		Vector2(-45, 70), Vector2(41, roof + 51), Vector2(w * 0.25, roof + 12),
		Vector2(w * 0.51, roof + 36), Vector2(w * 0.75, roof), Vector2(w - 18, roof + 83),
		Vector2(w + 25, 167), Vector2(w - 12, 322), Vector2(w * 0.77, bottom),
		Vector2(w * 0.50, bottom - 18), Vector2(w * 0.22, bottom + 12),
		Vector2(-26, bottom - 96), Vector2(-60, 219)])
	_outer = _closed_curve(knots)
	queue_redraw()


static func _closed_curve(points: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	var n := points.size()
	for i in n:
		var a := points[i]
		var b := points[(i + 1) % n]
		for step in 6:
			result.append(a.cubic_interpolate(b, points[posmod(i - 1, n)], points[(i + 2) % n], step / 6.0))
	return result


func _draw() -> void:
	if _outer.is_empty():
		return
	# Una sola malla: piedra en sombra, con borde suavemente desgastado.
	# La capa es decorativa, profunda y nunca simula un soporte jugable.
	var center := Vector2(WIDTH[phase - 1] * 0.5, 200)
	var points := _outer.duplicate()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var inner := PackedVector2Array()
	var edge: Color = [Color("485c64"), Color("54716d"), Color("405b69")][phase - 1]
	var dark: Color = [Color("233841"), Color("284044"), Color("243c48")][phase - 1]
	for p in _outer:
		colors.append(Color(edge, 0.0))
		inner.append(p.move_toward(center, 46.0))
	var n := _outer.size()
	for p in inner:
		points.append(p)
		colors.append(edge)
	var deep := PackedVector2Array()
	for p in inner:
		deep.append(p.move_toward(center, 83.0))
		points.append(deep[-1])
		colors.append(dark)
	for i in n:
		var next := (i + 1) % n
		indices.append_array(PackedInt32Array([i, next, n + next, i, n + next, n + i,
			n + i, n + next, 2 * n + next, n + i, 2 * n + next, 2 * n + i]))
	for index in Geometry2D.triangulate_polygon(deep):
		indices.append(2 * n + index)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colors)


## Todos los topes de colisión, excepto el bisel local del canto expuesto,
## siguen en las cotas históricas. Nunca se amplía un sólido ni se cierra
## un hueco. Los pisos abiertos pegados a otro suelo no se biselan allí.
static func dress_platform(bank: ForestPlatform, entrance: Vector2, number: int, sediment_light: ShaderMaterial = null) -> bool:
	if not bank.visible or bank.dimensions.x < 40.0:
		return false
	var w: float = WIDTH[number - 1]
	var at := bank.position - entrance
	var size := bank.dimensions
	if at.x + size.x < -240 or at.x > w + 10:
		return false
	# Solo las piezas del desvío y sus dos cortes al exterior. No vestir
	# otros tramos vecinos, balizas, fondos, canales ni arena de playa.
	var left_bank := at.x < -240.0 and absf(at.x + size.x - (212.0 if number == 1 else 0.0)) < 0.1 and absf(at.y) < 0.1
	var right_bank := absf(at.x - w) < 0.1 and absf(at.y) < 0.1
	if not left_bank and not right_bank and (at.x < -240.0 or at.x + size.x > w + 35.0):
		return false
	bank.set_meta(&"coral_secret_rock", true)
	bank.self_modulate.a = 0.0
	var poly := PackedVector2Array()
	for point in _profile(size, bank.is_ground, left_bank, right_bank, number, at):
		if poly.is_empty() or not point.is_equal_approx(poly[-1]):
			poly.append(point)
	if poly[0].is_equal_approx(poly[-1]):
		poly.remove_at(poly.size() - 1)
	if bank.is_ground:
		# Misma superficie visual y física. El polígono convexo conserva
		# la parte plana más amplia y corta solo esquinas salientes.
		var collision := bank.get_child(0) as CollisionShape2D
		var shape := ConvexPolygonShape2D.new()
		shape.points = poly
		collision.position = Vector2.ZERO
		collision.shape = shape
	if not bank.is_ground and size.x <= 460.0:
		# Repisa ilustrada con alfa antiguo; el canto exacto queda en la
		# franja estrecha de caliza. La base no tiene colisión propia.
		var shelf := Node2D.new()
		shelf.name = "OrganicCoralShelf"
		shelf.draw.connect(_shelf.bind(shelf, size, number))
		bank.add_child(shelf)
		return true
	var front := Polygon2D.new()
	front.name = "OrganicLimestone"
	front.polygon = poly
	front.material = _rock_material(size.y)
	front.color = Color("e2d6c3") if bank.is_ground else Color("e4dcc7")
	bank.add_child(front)
	if sediment_light != null and bank.is_ground and (left_bank or right_bank):
		_join_real_bank(bank,poly,left_bank,sediment_light)
	return true


## La caliza acababa a escuadra contra la arena aunque el suelo real no
## cambia de cota (p. ej. 2-2, x28000). No tocar un talud/pared aislados.
static func _join_real_bank(bank: ForestPlatform, outline: PackedVector2Array, exterior_left: bool, light: ShaderMaterial) -> void:
	var seam := bank.position.x if exterior_left else bank.position.x + bank.dimensions.x
	var neighbor := false
	for node in bank.get_parent().get_children():
		var other := node as ForestPlatform
		if other == null or other == bank or not other.visible or not other.is_ground or other.sand_texture == null:
			continue
		if not is_equal_approx(other.position.y,bank.position.y):
			continue
		var edge := other.position.x + other.dimensions.x if exterior_left else other.position.x
		if absf(edge - seam) < 0.01 and not other.has_meta(&"coral_secret_rock"):
			neighbor = true
			break
	if not neighbor:
		return
	var width := minf(160.0,bank.dimensions.x)
	var left := 0.0 if exterior_left else bank.dimensions.x - width
	var right := left + width
	var clip := PackedVector2Array([Vector2(left,-1.0),Vector2(right,-1.0),
		Vector2(right,bank.dimensions.y+1.0),Vector2(left,bank.dimensions.y+1.0)])
	for interior: PackedVector2Array in Geometry2D.intersect_polygons(outline,clip):
		if interior.size() < 3:
			continue
		var veneer := Polygon2D.new()
		veneer.name = "SedimentoDeContacto"
		veneer.polygon = interior
		var mat := light.duplicate() as ShaderMaterial
		mat.set_shader_parameter("limestone_contact",Vector2(bank.to_global(Vector2(0 if exterior_left else bank.dimensions.x,0)).x,1.0 if exterior_left else -1.0))
		veneer.material = mat
		bank.add_child(veneer)
		veneer.add_to_group(&"coral_v3_limestone_contact")


static func _profile(size: Vector2, solid: bool, left_bank: bool, right_bank: bool,
		number: int, at: Vector2) -> PackedVector2Array:
	var width := size.x
	var h := size.y
	var cap := minf(26.0, minf(width * 0.16, h * 0.21))
	# La cara expuesta junto a la entrada o salida no es una pared a
	# escuadra: hombro convexo de caliza cuya malla es también el collider.
	# La unión con el suelo vecino queda intacta en la zona intermedia.
	# La salida 2-3 es una rampa unida al suelo: mantener su junta exacta
	# evita crear una pequeña muesca que atasque la marcha cuesta arriba.
	if solid and (left_bank or right_bank) and not (right_bank and number == 3):
		var side := PackedVector2Array([Vector2(0, 0), Vector2(width - cap, 0),
			Vector2(width - cap * 0.55, h * 0.045), Vector2(width - cap * 0.25, h * 0.15),
			Vector2(width - cap * 0.08, h * 0.30), Vector2(width, h * 0.44), Vector2(width, h * 0.61),
			Vector2(width - cap * 0.14, h * 0.76), Vector2(width - cap * 0.50, h * 0.90),
			Vector2(width - cap * 1.7, h), Vector2(0, h)])
		if right_bank:
			for i in side.size():
				side[i] = Vector2(width - side[i].x, side[i].y)
			side.reverse()
		return side
	if solid:
		# Las cotas del paso agachado y el borde transitable se conservan.
		# En el terreno unido se deja la junta vertical intacta.
		var l := 0.0 if left_bank or (right_bank and number == 3) or (number != 1 and at.y >= 330.0) else cap
		var r := 0.0 if right_bank or (number == 1 and at.y >= 255.0) else cap
		return PackedVector2Array([Vector2(l, 0), Vector2(width - r, 0),
			Vector2(width - r * 0.23, r * 0.43), Vector2(width, r),
			Vector2(width, h - r * 1.65), Vector2(width - r * 0.55, h - r * 0.44),
			Vector2(width - r * 1.55, h), Vector2(l * 1.55, h),
			Vector2(l * 0.45, h - l * 0.57), Vector2(0, h - l * 1.8),
			Vector2(0, l), Vector2(l * 0.27, l * 0.31)])
	# Cara de apoyo exacta en toda la anchura (colisión unilateral).
	# La base no necesita corresponder a una pared inexistente.
	var pts := PackedVector2Array([Vector2(0, 0), Vector2(width, 0), Vector2(width, h * 0.33)])
	var segments := maxi(8, ceili(width / 18.0))
	for i in range(segments, -1, -1):
		var x := float(i) / float(segments) * width
		var y := h * (0.77 + 0.11 * cos(x * 0.045 + at.x * 0.007) + 0.09 * sin(x * 0.097 + number))
		var taper := smoothstep(0.0, 27.0, minf(x, width - x))
		pts.append(Vector2(x, lerpf(h * 0.45, y, taper)))
	pts.append(Vector2(0, h * 0.26))
	return pts


static func _shelf(canvas: Node2D, size: Vector2, number: int) -> void:
	# La superficie firme coincide con el cuerpo unilateral. El raster
	# completo de la repisa, sin recortes de su cresta erosionada, aporta
	# curvas, coral y oquedades bajo ese contacto. Sin estirar en un eje.
	var width := size.x
	var h := size.y
	var art: Texture2D = STONE if width / h > 3.1 else LEDGE
	var ratio := width / art.get_width()
	var extent := art.get_size() * ratio
	var tint := Color("f1d7b4") if number != 3 else Color("cfdfd1")
	var source := Rect2(46,45, minf(LEDGE.get_width() - 70.0, width),7.0)
	# Para las piezas más anchas la línea continúa mediante roca original.
	var x := 0.0
	while x < width - 0.1:
		var segment := minf(source.size.x, width-x)
		canvas.draw_texture_rect_region(LEDGE,Rect2(x,0,segment,7.0),Rect2(source.position,Vector2(segment,7.0)),tint,false,true)
		x += segment
	canvas.draw_texture_rect(art, Rect2(Vector2((width - extent.x) * 0.5, -extent.y * 0.075), extent), false, tint)


static func dress_ramp(ramp: StaticBody2D, vertices: PackedVector2Array) -> void:
	var face := Polygon2D.new()
	face.name = "TideRampLimestone"
	face.polygon = vertices
	face.material = _rock_material(430.0)
	face.color = Color("d5c6aa")
	ramp.add_child(face)
	# La veta original muestra la arena consolidada sobre la cara del talud.
	# El marcador fino sigue exactamente la pendiente física.
	var rim := Line2D.new()
	rim.points = PackedVector2Array([vertices[0], vertices[1]])
	rim.width = 2.0
	rim.default_color = Color("dfc49aab")
	ramp.add_child(rim)


static func paint_pier(canvas: Node2D, deck: Rect2) -> void:
	# Madera real del casco de Coral. Las vigas verticales y tornapuntas
	# terminan en la arena; son decorado profundo, no plataformas nuevas.
	for offset in [56.0, 370.0, 684.0, 998.0, 1168.0]:
		var top := deck.position + Vector2(offset, 14.0)
		_log(canvas, top, top + Vector2(-8.0 if int(offset) % 4 == 2 else 6.0, 316.0), 33.0, Color("899487"))
		if offset in [370.0, 998.0]:
			_log(canvas, top + Vector2(-87, 9), top + Vector2(5, 115), 19.0, Color("737b71"))
	# Contacto de madera continuo en y=0, remates gastados bajo la cubierta.
	var x := 0.0
	while x < deck.size.x - 0.1:
		var span := minf(204.0, deck.size.x - x)
		canvas.draw_texture_rect_region(WOOD, Rect2(deck.position + Vector2(x, 0), Vector2(span, 31.0)),
			Rect2(172 + fposmod(x, 197.0), 37, span, 31), Color("e5ccad"), false, true)
		x += span


static func _log(canvas: Node2D, a: Vector2, b: Vector2, width: float, tint: Color) -> void:
	var d := b - a
	canvas.draw_set_transform(a, d.angle())
	var length := d.length()
	var x := 0.0
	while x < length - 0.1:
		var span := minf(200.0, length - x)
		canvas.draw_texture_rect_region(WOOD, Rect2(x, -width * 0.5, span, width),
			Rect2(212, 56.0, span, width), tint, false, true)
		x += span
	canvas.draw_set_transform(Vector2.ZERO)


## Las zanjas de 2-3 conservan su profundidad completa y los pasos de
## nado. Sólo se redondea el hombro expuesto de cada acantilado submarino
## (resta material al rectángulo anterior, nunca añade obstáculo).
static func dress_trench_lip(bank: ForestPlatform, stage: Node2D, sediment_light: ShaderMaterial) -> bool:
	if stage.DEFINITION.level_number != 3 or not bank.is_ground or bank.dimensions.x < 150.0 or bank.position.y < 800.0:
		return false
	var left_drop := false
	var right_drop := false
	var box := Rect2(bank.position, bank.dimensions)
	for other in stage.get_children():
		if other == bank or not other is ForestPlatform or not other.is_ground or not other.visible:
			continue
		var depth: float = other.position.y - box.position.y
		if depth < 90.0 or depth > 280.0:
			continue
		left_drop = left_drop or absf(other.position.x + other.dimensions.x - box.position.x) < 0.1
		right_drop = right_drop or absf(other.position.x - box.end.x) < 0.1
	if not left_drop and not right_drop:
		return false
	var w := box.size.x
	var h := box.size.y
	var r := minf(64.0, w * 0.19)
	var points := PackedVector2Array()
	if left_drop:
		points.append_array(PackedVector2Array([Vector2(0, 84), Vector2(r * 0.08, 46),
			Vector2(r * 0.26, 23), Vector2(r * 0.55, 7), Vector2(r, 0)]))
	else:
		points.append(Vector2.ZERO)
	if right_drop:
		points.append_array(PackedVector2Array([Vector2(w - r, 0), Vector2(w - r * 0.55, 7),
			Vector2(w - r * 0.26, 23), Vector2(w - r * 0.08, 46), Vector2(w, 84)]))
	else:
		points.append(Vector2(w, 0))
	points.append(Vector2(w, h))
	points.append(Vector2(0, h))
	var collision := bank.get_child(0) as CollisionShape2D
	var shape := ConvexPolygonShape2D.new()
	shape.points = points
	collision.position = Vector2.ZERO
	collision.shape = shape
	bank.self_modulate.a = 0.0
	bank.set_meta(&"coral_trench_lip", true)
	var art := Polygon2D.new()
	art.name = "RoundedSeabedLip"
	art.polygon = points
	# La misma arena y el mismo sombreado que los tramos contiguos.
	art.material = sediment_light
	bank.add_child(art)
	return true
