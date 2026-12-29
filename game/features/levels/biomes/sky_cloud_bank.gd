extends ForestPlatform
## Islas de nube: la silueta se construye con el mismo contorno para el
## material raster y el cuerpo físico. No se recorta una roca visual dejando
## un muro rectangular invisible, ni se deforma el dibujo del atlas.
## Solo las tres aventuras de Cielo instancian este componente.

const GEAR_ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const CELESTE_ART := [
	preload("res://game/assets/textures/environments/islas_del_cielo/celeste_chapter_1_v001.webp"),
	preload("res://game/assets/textures/environments/islas_del_cielo/celeste_chapter_2_v001.webp"),
	preload("res://game/assets/textures/environments/islas_del_cielo/celeste_chapter_3_v001.webp"),
]
const CLOUDS := [
	preload("res://game/assets/textures/environments/islas_del_cielo/cloud_bank_1_v001.webp"),
	preload("res://game/assets/textures/environments/islas_del_cielo/cloud_bank_2_v001.webp"),
	preload("res://game/assets/textures/environments/islas_del_cielo/cloud_bank_3_v001.webp"),
]
const DEEP := [Color("578598"), Color("678393"), Color("566b91")]

var chapter := 1
# En terrazas de un sentido el cordaje es decorativo y termina en un anclaje
# físico sobre el banco, no actúa como escalera ni como pared de colisión.
var tether_floor := 0.0
var rock_face := PackedVector2Array()


func _ready() -> void:
	# Both the main banks and the long, independently authored forks
	# instantiate this component. Material selection belongs here.
	biome_terrain = CELESTE_ART[chapter - 1]
	biome_cell = Rect2(Vector2.ZERO, biome_terrain.get_size())
	super._ready()
	if not is_ground:
		# La cota de apoyo real permanece horizontal. El collider
		# unilateral es el del padre; solo se afina la base no pisable.
		rock_face = _contour(dimensions, 0.18)
		return
	rock_face = _contour(dimensions, 1.0)
	var collision := get_child(0) as CollisionShape2D
	var hull := ConvexPolygonShape2D.new()
	hull.points = rock_face
	collision.position = Vector2.ZERO
	collision.shape = hull


func _contour(size: Vector2, factor: float) -> PackedVector2Array:
	var w := size.x
	var h := size.y
	var seed := posmod(roundi(position.x * 17.0 + position.y * 11.0), 11) / 10.0
	var left := minf(w * 0.29, h * lerpf(0.52, 0.81, seed)) * factor
	var right := minf(w * 0.26, h * lerpf(0.82, 0.55, seed)) * factor
	# Bordes convexos erosionados, con coronación verdadera de extremo a
	# extremo. Muestrear un arco elíptico en el propio cuerpo de colisión;
	# las juntas del raster nunca definen un límite distinto.
	var face := PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h * 0.16)])
	for i in range(1, 8):
		var t := float(i) / 7.0
		var inset := 1.0 - sqrt(maxf(0.0, 1.0 - t * t))
		face.append(Vector2(w - right * inset, h * lerpf(0.16, 1.0, t)))
	face.append(Vector2(left, h))
	for i in range(6, -1, -1):
		var t := float(i) / 7.0
		var inset := 1.0 - sqrt(maxf(0.0, 1.0 - t * t))
		face.append(Vector2(left * inset, h * lerpf(0.16, 1.0, t)))
	return face



func _draw() -> void:
	if rock_face.is_empty() or biome_terrain == null:
		super._draw()
		return
	# Haze at the *lower* rock edge only, behind terrain and actors. Soft
	# translucent outline, much lower than the collision crown; never a
	# fake landing platform. Not attached to the camera or toggled on entry.
	if is_ground and dimensions.x >= 420.0 and dimensions.y >= 120.0:
		var mist: Texture2D = CLOUDS[chapter - 1]
		var width := minf(dimensions.x * 1.19, 860.0)
		var size := mist.get_size() * width / mist.get_width()
		draw_texture_rect(mist, Rect2(Vector2((dimensions.x - width) * 0.5,
			dimensions.y - size.y * 0.56), size), false, Color(1, 1, 1, 0.43))
	if tether_floor > dimensions.y + 14.0:
		_paint_tethers()
	_paint_raster()
	# El filete hierba/laja se asienta sobre la cota exacta, no otra
	# plataforma aparente. El reborde lateral queda en la silueta física.
	var line := Color("778b62") if chapter != 3 else Color("869779")
	draw_line(Vector2(0, 0.8), Vector2(dimensions.x, 0.8), line, 1.6, true)
	if not is_ground:
		return
	var shade := Color(DEEP[chapter - 1], 0.72)
	for i in range(1, rock_face.size() - 1):
		draw_line(rock_face[i], rock_face[i + 1], shade, 1.45, true)


func _paint_raster() -> void:
	# Tres ilustraciones originales de caliza celeste con raíces y filones.
	# Cada segmento toma la sección original a escala uniforme. Recortar
	# contra rock_face evita estiramientos en extremos/bisel y conserva
	# textura real tanto sobre suelo ancho como sobre un banco pequeño.
	var source := biome_cell.grow(-1.5)
	var scale := 0.67 if is_ground else 0.40
	var tile_width := source.size.x * scale
	var cap_height := source.size.y * scale
	var row_depth := source.size.y * 0.68 * scale
	var pixel_size := biome_terrain.get_size()
	var row := 0
	var y := 0.0
	while y < dimensions.y - 0.001:
		var step := cap_height if row == 0 else row_depth
		var second := minf(dimensions.y, y + step)
		var upper_v := 0.0 if row == 0 else 0.32
		var goal_v := 1.0
		var x := 0.0
		while x < dimensions.x - 0.001:
			var first := (position.x + x) / tile_width
			var index := floori(first + 0.00001)
			var u := clampf(first - index, 0.0, 1.0)
			var next_x := minf(dimensions.x, x + maxf(0.01, (1.0 - u) * tile_width))
			var quad := PackedVector2Array([
				Vector2(x, y), Vector2(next_x, y),
				Vector2(next_x, second), Vector2(x, second)
			])
			for face: PackedVector2Array in Geometry2D.intersect_polygons(rock_face, quad):
				if face.size() < 3:
					continue
				var uv := PackedVector2Array()
				var colors := PackedColorArray()
				for vertex in face:
					var uu := clampf(u + (vertex.x - x) / tile_width, 0.0, 1.0)
					if posmod(index, 2) != 0:
						uu = 1.0 - uu
					var vv := lerpf(upper_v, goal_v, clampf((vertex.y - y) / step, 0.0, 1.0))
					uv.append((source.position + Vector2(uu, vv) * source.size) / pixel_size)
					# Modelar el canto sin interferir con otras siluetas.
					var level := smoothstep(25.0, maxf(44.0, dimensions.y), vertex.y)
					var tint: Color = Color.WHITE.lerp(DEEP[chapter - 1], level * 0.38)
					var side := 0.95 + 0.05 * cos((position.x + vertex.x) * 0.012)
					colors.append(tint.darkened(1.0 - side))
				draw_polygon(face, colors, uv, biome_terrain)
			x = next_x
		y = second
		row += 1


func _paint_tethers() -> void:
	# La cuerda tiene anclajes dibujados en la terraza y en la roca
	# inferior, por detrás del pelo/pies de Diego. No hay travesaño ni
	# borde horizontal que pueda confundirse con apoyo.
	for side: int in [-1, 1]:
		var source := Vector2(dimensions.x * (0.18 if side < 0 else 0.82), dimensions.y * 0.71)
		var socket := Vector2(source.x + side * 13.0, tether_floor)
		draw_line(source, socket, Color("61443b"), 3.2, true)
		draw_line(source - Vector2(0.7, 0), socket - Vector2(0.7, 0), Color("c2ab77"), 1.2, true)
		GEAR_ART.prop(self, GEAR_ART.ROPE_KNOT, source, 13.0)
		GEAR_ART.prop(self, GEAR_ART.ROPE_KNOT, socket, 14.0)
