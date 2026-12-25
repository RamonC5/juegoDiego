extends Node2D
## Un solo atlas del mundo activo. Cada fila es una profundidad distinta.
## La cámara desplaza listas de dibujo retenidas, nunca la geometría del nivel.

const RATES := [0.105, 0.255, 0.52]
const SPACING := [890.0, 960.0, 577.0]
const OFFSETS := [212.0, 840.0, 172.0]
# Canales abiertos, bosque de raíces en calma y túnel de raudal. En las
# tres profundidades reservan palafitos, barca y atalaya como hitos
# remotos de escala pequeña; sin pasarela, bote ni escalera cerca del
# plano jugable. La orilla solo tiene vegetación sin colisión.
const SWAMP_RATES := [0.082, 0.22, 0.47]
const SWAMP_SPACING := [
	[1090.0, 1420.0, 990.0], [850.0, 1080.0, 860.0], [940.0, 900.0, 630.0],
]
const SWAMP_HEIGHTS := [
	Vector3(339, 472, 116), Vector3(425, 484, 136), Vector3(393, 520, 132),
]
const SWAMP_ANCHORS := [
	Vector3(486, 590, 695), Vector3(503, 608, 710), Vector3(539, 597, 704),
]
const SWAMP_OPACITY := [
	[0.69, 0.73, 0.34], [0.66, 0.64, 0.29], [0.62, 0.71, 0.30],
]
const SWAMP_HAZE := [
	[0.19, 0.14, 0.12], [0.26, 0.22, 0.16], [0.19, 0.17, 0.14],
]
const SWAMP_INKS := [Color("94b6a1"), Color("9ebfb9"), Color("81977b")]
const SWAMP_TINTS := [Color("f1e7c9"), Color("d3f0f3"), Color("e8c792")]
const SWAMP_ATMOSPHERE := "res://game/features/levels/biomes/swamp_scenery.gdshader"
const SKY_RATES := [0.072, 0.21, 0.43]
# Originales del atlas 0.45: amanecer abierto, archipiélago de arcos
# y molinos, ciudad distante a sotavento. La composición (no solo el
# tinte) es propia de cada capítulo. Las capas no son superficies sólidas.
const SKY_SPACING := [
	[1270.0, 1490.0, 920.0],
	[1020.0, 1150.0, 800.0],
	[1460.0, 1560.0, 1070.0],
]
const SKY_OPACITY := [0.73, 0.76, 0.34]
const SKY_HAZE := [0.24, 0.20, 0.17]
const SKY_MIST := [Color("c4d9e3"), Color("a6cfe1"), Color("93a6c4")]
const SKY_TINT := [Color("eae8dd"), Color("dcebf0"), Color("b2c0d8")]
const SKY_SCALE := [[0.92, 0.94, 0.84], [0.83, 1.04, 0.89], [0.98, 0.79, 0.92]]
const SKY_ANCHOR := [[0.0, 25.0, 65.0], [-32.0, 9.0, 58.0], [52.0, -26.0, 79.0]]
# Altura del motivo lejano, intermedio y pie de escena en el encuadre de 720.
const HEIGHTS := [
	Vector3(425, 482, 150), Vector3(308, 292, 132), Vector3(375, 418, 141),
	Vector3(385, 375, 144), Vector3(362, 331, 152), Vector3(362, 416, 162),
	Vector3(270, 308, 165), Vector3(417, 436, 136),
]
const ROOTS := [
	Vector3(531, 647, 638), Vector3(405, 508, 642), Vector3(608, 632, 625),
	Vector3(510, 652, 641), Vector3(532, 624, 632), Vector3(496, 615, 637),
	Vector3(330, 511, 742), Vector3(539, 632, 634),
]
const MIST := preload("res://game/features/levels/landscape.gdshader")
const SKY_MIST_SHADER := "res://game/features/levels/biomes/sky_atmosphere.gdshader"
const INKS := ["8cc6b3", "7cbac7", "edb579", "9fbde5", "887dce", "6fa09a", "abd4e7", "ab6464"]

var _sheet: Texture2D
var _bands: Array[Node2D] = []
var _first := [-999, -999, -999]
var _size := Vector2.ZERO
var _world: int
var _chapter: int
var _arena: bool
var _sky_adventure := false
var _swamp_adventure := false


func setup(world: int, chapter: int, arena: bool, swamp_finish: bool = false) -> void:
	_world = world - 1
	_chapter = clampi(chapter - 1, 0, 2)
	_arena = arena
	_sky_adventure = world == 7 and not arena
	_swamp_adventure = swamp_finish and world == 6 and not arena
	_sheet = load("res://game/assets/textures/remaster/world%d.webp" % world)
	var shader: Shader = load(SKY_MIST_SHADER) as Shader if _sky_adventure else MIST
	if _swamp_adventure:
		shader = load(SWAMP_ATMOSPHERE) as Shader
	for depth in 3:
		var band := Node2D.new()
		band.name = ["Panorama", "Monumentos", "Orilla"][depth]
		var paint := ShaderMaterial.new()
		paint.shader = shader
		paint.set_shader_parameter("tint", Color(INKS[_world]))
		paint.set_shader_parameter("depth", float(depth))
		paint.set_shader_parameter("floating", world == 7)
		band.material = paint
		band.modulate.a = (0.65 if arena else 1.0) * [0.81, 0.89, 0.88][depth]
		if _sky_adventure:
			# Los monumentos no pisan ni dan acceso. Una capa lejana pierde
			# contraste; el motivo cercano queda abajo y no parece una repisa.
			band.modulate = Color(SKY_TINT[_chapter], SKY_OPACITY[depth])
			paint.set_shader_parameter("tint", SKY_MIST[_chapter])
			paint.set_shader_parameter("sky_haze", SKY_HAZE[depth])
		if _swamp_adventure:
			band.modulate = Color(SWAMP_TINTS[_chapter], SWAMP_OPACITY[_chapter][depth])
			paint.set_shader_parameter("tint", SWAMP_INKS[_chapter])
			paint.set_shader_parameter("swamp_haze", SWAMP_HAZE[_chapter][depth])
		if world == 8 and depth == 1:
			band.modulate.a *= 0.69
		band.draw.connect(_compose.bind(depth))
		add_child(band)
		_bands.append(band)


func follow(view: Vector2, camera: Vector2, still: bool, clock: float) -> void:
	if view.y <= 0.0:
		return
	var unit := view.y / 720.0
	var offset := Vector2.ZERO if still else camera - Vector2(640, 360)
	for depth in 3:
		var band := _bands[depth]
		var step: float = SKY_SPACING[_chapter][depth] if _sky_adventure else SPACING[depth]
		if _swamp_adventure:
			step = SWAMP_SPACING[_chapter][depth]
		var travel: float = offset.x * (SKY_RATES[depth] if _sky_adventure else RATES[depth])
		if _swamp_adventure:
			travel = offset.x * SWAMP_RATES[depth]
		var first := floori(travel / step)
		var drift := 0.0
		if not still and not _swamp_adventure and (_world == 6 or (_world == 5 and depth == 1)):
			drift = sin(clock * (0.42 + depth * 0.2) + depth) * (2.0 + depth)
		if view != _size:
			band.scale = Vector2.ONE * unit
		var vertical_rate: float = [0.045, 0.16, 0.54][depth]
		if _world == 0 and not _arena:
			# La textura y su desplazamiento usan la misma unidad de arte.
			# En móvil no debe desplazarse el doble de lo que mide el plano.
			vertical_rate *= unit
		if _sky_adventure:
			vertical_rate = [0.07, 0.18, 0.36][depth] * unit
		if _swamp_adventure:
			vertical_rate = [0.045, 0.115, 0.22][depth] * unit
		band.position = Vector2(-fposmod(travel, step) * unit,
			drift - clampf(offset.y, -450, 470) * vertical_rate)
		if first != _first[depth] or view != _size:
			_first[depth] = first
			band.queue_redraw()
	_size = view


func _compose(depth: int) -> void:
	var band := _bands[depth]
	var step: float = SKY_SPACING[_chapter][depth] if _sky_adventure else SPACING[depth]
	if _swamp_adventure:
		step = SWAMP_SPACING[_chapter][depth]
	var span := 720.0 * _size.x / maxf(_size.y, 1)
	for index in range(-2, ceili(span / step) + 2):
		var place: int = _first[depth] + index
		var variation := posmod(place * 73 + _world * 31 + depth * 41, 101) / 100.0
		var slot := _chapter
		if depth == 2 or place != 0:
			slot = posmod(_chapter + place + (2 if depth == 2 else 0), 3)
		var extent: float = HEIGHTS[_world][depth] * (0.89 + variation * 0.21)
		var anchor: float = ROOTS[_world][depth]
		if _world == 6:
			anchor += (variation - 0.5) * 112.0
		var source_row := depth
		if _sky_adventure:
			var motif := sky_motif(depth, place)
			slot = motif.x
			source_row = motif.y
			extent *= float(SKY_SCALE[_chapter][depth])
			anchor += float(SKY_ANCHOR[_chapter][depth])
			# Cotas irregulares: las nubes integran la base de las islas
			# lejanas. Las ornamentaciones cercanas quedan por debajo
			# de los pies; no se confunden con apoyos de aterrizaje.
			anchor += (variation - 0.5) * (92.0 if depth < 2 else 16.0)
			if _chapter == 2 and depth == 1:
				extent *= 0.88
		if _swamp_adventure:
			var motif := swamp_motif(depth, place)
			slot = motif.x
			source_row = motif.y
			extent = SWAMP_HEIGHTS[_chapter][depth] * (0.82 + variation * 0.32)
			if source_row == 0 and depth == 1:
				# Alternar el arbolado recortado de bruma con el mangle
				# de raíz abierta mantiene el horizonte sin duplicar la
				# misma silueta a izquierda y derecha.
				extent *= 0.86
			anchor = SWAMP_ANCHORS[_chapter][depth] + (variation - 0.5) * 28.0
			# Cada aventura se reconoce por un hito en la lejanía:
			# poblado de palafitos / pecio / atalaya. No ocupan la
			# altura de los pies; la niebla y escala menor separan
			# su silueta de las plataformas jugables.
			if depth == 0 and motif != Vector2i(1, 0):
				extent *= 0.77
				# El pecio tiene su base bajo el horizonte del manglar:
				# no lo situamos entre las copas. Su casco se hunde en
				# bruma y queda detrás de las raíces cercanas.
				anchor += 76.0 if _chapter == 1 else -24.0

		var x: float = OFFSETS[depth] + step * index + (variation - 0.5) * 143.0
		# Reservar la portada del templo. Los santuarios lejanos nacen sobre la duna exterior.
		if _world == 2 and depth == 0:
			x -= 300.0
		# Hitos de fondo en el último claro. Desplazar únicamente estos
		# motivos de composición (no suelo ni colisiones); se fija por
		# índice de autoría para evitar un salto al acercarse a la meta.
		if not _arena:
			if _world == 2 and _chapter in [1, 2] and depth == 2 and place == 43:
				x -= 255.0
			elif _world == 7 and _chapter == 0:
				if depth == 1 and place == 9:
					x -= 510.0
				elif depth == 2 and place == 31:
					x -= 260.0
		# La banda se desplaza entre -step y 0 hasta el siguiente redibujo.
		if x + extent * 0.5 < 0.0 or x - extent * 0.5 > span + step:
			continue
		var box := Rect2(x - extent * 0.5, anchor - extent, extent, extent)
		var source := Rect2(slot * 384, source_row * 384, 384, 384).grow(-2.0)
		if _swamp_adventure and posmod(place * 17 + depth, 3) == 1:
			# Siluetas distintas sin duplicar atlas. Salto entre anclas
			# discretas de panorama conservado, nunca cambia colisión.
			band.draw_set_transform(Vector2(box.get_center().x * 2.0, 0), 0.0, Vector2(-1, 1))
			band.draw_texture_rect_region(_sheet, box, source, Color.WHITE, false, true)
			band.draw_set_transform(Vector2.ZERO)
		else:
			band.draw_texture_rect_region(_sheet, box, source, Color.WHITE, false, true)


func swamp_motif(depth: int, place: int) -> Vector2i:
	# La coordenada (columna, fila) del atlas ilustrado. Distancia:
	# hitos pequeños y lejanos de cada fase, separados por mangles;
	# banda intermedia: árboles; pie de escena: loto y musgo sin proa.
	if depth == 0:
		if posmod(place, 2) == 0:
			return [Vector2i(0, 0), Vector2i(1, 1), Vector2i(2, 0)][_chapter]
		return Vector2i(1, 0)
	if depth == 1:
		if posmod(place + _chapter, 4) == (0 if _chapter == 2 else 1):
			return Vector2i(1, 0)
		return Vector2i(0, 1)
	return Vector2i(1 if _chapter != 0 or posmod(place, 2) else 0, 2)


func sky_motif(depth: int, place: int) -> Vector2i:
	# La fuente de cada ilustración es la hoja original de Cielo, nunca
	# una copia de la panorámica. Se preserva la escalera de fondo solo
	# para el atlas histórico de Alisol, no para el recorrido jugable.
	if depth == 0:
		match _chapter:
			0:
				return Vector2i(1 if posmod(place, 4) == 1 else 0, 0)
			1:
				return Vector2i(0 if posmod(place, 3) == 2 else 1, 0)
			_:
				return Vector2i(2 if posmod(place, 3) != 1 else 1, 0)
	if depth == 1:
		match _chapter:
			0:
				return Vector2i(1 if posmod(place, 5) == 2 else 0, 1)
			1:
				return Vector2i(0 if posmod(place, 4) == 1 else 1, 1)
			_:
				# Ruinas de la ciudad y bancos de nubes a sotavento.
				# Nunca reproducir aquí el motivo de escalera colgante
				# que confundía la línea de contacto de una isla.
				return Vector2i(0, 0) if posmod(place, 3) == 2 else Vector2i(1, 1)
	return Vector2i(_chapter, 2)
