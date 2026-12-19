extends Node2D
## Chambers connect through the original ruin; light makes a traversable route.

const ROOM := preload("res://game/features/levels/biomes/solar_pyramid_room.gd")
const SAND_ROOM := preload("res://game/features/levels/biomes/solar_sand_room.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
# Runtime positions clear of the old elevators, heliostats, crystals,
# rest points and the approved secret.
const CHAMBERS := [
	[3150, 6750, 9470, 14635, 18570, 22040, 27770, 31660, 36540, 40750, 43820],
	[3185, 5970, 8860, 14830, 18540, 22015, 28005, 31320, 36480, 40425, 43830],
	[3165, 5980, 9000, 14730, 18870, 21685, 27830, 31460, 36720, 40570, 43845],
]
const KEY_ROOMS: Array[int] = [2, 6, 9]
const ENTRY := 2140.0
const SPAN := 960.0
const MIRROR_ROOMS: Array[int] = [0, 2, 6, 9]
const HELP := [
	"Ruinas del Sol · Agáchate en los espejos del pedestal. Sigue el haz hasta las galerías de las llaves.",
	"Ruinas del Sol · El techo suelta arena. Busca el paso bajo antes de que se llene, o sube por la duna hasta la galería.",
	"Ruinas del Sol · Desvía la arena a las cestas. Los contrapesos levantan losas de piedra para alcanzar la galería.",
]

static func install(target: ForestStage) -> void:
	var phase := target.DEFINITION.level_number
	if phase < 1 or phase > 3 or target.original_definition == null:
		return
	var pyramid := new()
	pyramid.name = "SolarPyramid"
	target.add_child(pyramid)
	var margin_end := target.DEFINITION.goal.x - 280.0
	for x in range(int(ENTRY), int(margin_end), int(SPAN)):
		var panel := Node2D.new()
		panel.position.x = x
		panel.z_index = -6
		pyramid.add_child(panel)
		var width := minf(SPAN, margin_end - x)
		panel.draw.connect(pyramid._draw_gallery.bind(panel, width, x == int(ENTRY), phase))
	var rooms: Array[Node2D] = []
	var mirrors: Array[Node2D] = []
	var sand_rooms: Array[Node2D] = []
	if phase == 1:
		for i: int in MIRROR_ROOMS:
			var mirror := ROOM.new()
			mirror.name = "GaleriaSolar%02d" % (i + 1)
			mirror.stage = target
			mirror.phase = 3 if i == KEY_ROOMS.back() else (2 if i == 6 else 1)
			mirror.room_number = i
			mirror.holds_key = i in KEY_ROOMS
			mirror.allows_low = i == 6
			mirror.position.x = CHAMBERS[phase - 1][i]
			pyramid.add_child(mirror)
			rooms.append(mirror)
			mirrors.append(mirror)
	else:
		for i in KEY_ROOMS.size():
			var index: int = KEY_ROOMS[i]
			var sand := SAND_ROOM.new()
			sand.name = "%s%02d" % ["LluviaDeArena" if phase == 2 else "ContrapesosDeArena", i + 1]
			sand.stage = target
			sand.phase = phase
			sand.variant = i
			sand.position.x = CHAMBERS[phase - 1][index]
			pyramid.add_child(sand)
			rooms.append(sand)
			sand_rooms.append(sand)
	target.set_meta("pyramid_chambers", rooms)
	target.set_meta("pyramid_mirrors", mirrors)
	target.set_meta("pyramid_sand_rooms", sand_rooms)
	target.set_meta("pyramid_bounds", Vector2(ENTRY, margin_end))
	target.set_meta("biome_help", str(HELP[phase - 1]))


static func key_positions(phase: int) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	for i in KEY_ROOMS:
		positions.append(Vector2(float(CHAMBERS[phase - 1][i]) + 613.0, ROOM.CREST - 43.0))
	return positions


func _draw_gallery(panel: Node2D, width: float, is_entrance: bool, phase: int) -> void:
	var h := Color("534755").lerp(Color("4a3647"), (phase - 1) * 0.35)
	var panel_rect := Rect2(0, -690, width, 1290)
	if is_entrance:
		# La cara exterior asciende desde la propia arena; al cruzar el
		# umbral se ve el corte interior y no una pared pintada en primer plano.
		var slope := PackedVector2Array([Vector2(0, 600)])
		for tier in 13:
			var previous := slope[-1]
			var rise := Vector2(30, -94)
			slope.append(previous + Vector2(0, rise.y))
			slope.append(previous + rise + Vector2(41, 0))
		var shell := slope.duplicate()
		shell.append(Vector2(width, slope[-1].y))
		shell.append(Vector2(width, 600))
		ART.sandstone(panel, shell, Rect2(0, slope[-1].y, width, 600 - slope[-1].y),
			0.04, Color("d3c09d"), Color("756178"))
		panel.draw_polyline(slope, Color("d8b381"), 9.0, true)
		for tier in 8:
			var seam := slope[2 * tier + 1]
			panel.draw_line(seam, Vector2(width, seam.y), Color("3026317a"), 4.0, true)
		var entry_x := float([800.0, 860.0, 520.0][phase - 1])
		var portal := PackedVector2Array([Vector2(entry_x - 79, 594), Vector2(entry_x - 79, 190),
			Vector2(entry_x - 57, 146), Vector2(entry_x + 57, 146), Vector2(entry_x + 79, 190),
			Vector2(entry_x + 79, 594)])
		panel.draw_colored_polygon(portal, Color("443444"))
		panel.draw_polyline(portal, Color("af8e75"), 11.0, true)
		ART.rivet(panel, Vector2(entry_x, 146), 13, Color("cda876"))
	else:
		panel.draw_rect(panel_rect, h)
		for row in 9:
			var y := 69.0 * row - 36.0
			var block_width := SPAN / 5.0
			var offset := 0.0 if (row % 2 == 0) else block_width * 0.5
			for i in 6:
				var left := maxf(0.0, i * block_width - offset)
				var right := minf(width, (i + 1) * block_width - offset)
				if right - left < 6.0:
					continue
				var block := Rect2(left, y, right - left - 1.0, 67.0)
				var tint := Color("797078").lightened(0.035 * float((row + i) % 4))
				_masonry(panel, block, tint, 0.02 + 0.09 * float((row + i) % 5))
		# La cámara ve hornacinas con dovelas, sombra de contacto, jambas
		# y un alféizar. No se confunden con salidas activas del muro frontal.
		for u: float in [0.26, 0.76]:
			_draw_arch(panel, width * u, 385.0)
		# Dintel de las dos cotas visibles; cada capitel cambia la sombra.
		for u: float in [0.019, 0.49, 0.97]:
			var x := width * u
			_masonry(panel, Rect2(x - 11.0, 159.0, 22.0, 419.0), Color("766879"), 0.18)
			for y: float in [156.0, 374.0, 579.0]:
				_masonry(panel, Rect2(x - 22.0, y, 44.0, 17.0), Color("a28980"), 0.31)

	panel.draw_line(Vector2(0, 593), Vector2(width, 593), Color("b18c7252"), 5.0)



func _draw_arch(panel: Node2D, x: float, floor_y: float) -> void:
	var shape := PackedVector2Array([Vector2(x - 86, floor_y), Vector2(x - 86, floor_y - 126),
		Vector2(x - 55, floor_y - 169), Vector2(x, floor_y - 189), Vector2(x + 55, floor_y - 169),
		Vector2(x + 86, floor_y - 126), Vector2(x + 86, floor_y)])
	panel.draw_polygon(shape, PackedColorArray([Color("594451"), Color("38303e"), Color("241f2b"),
		Color("221c28"), Color("292330"), Color("3c303d"), Color("65505a")]))
	for j in 6:
		var a := shape[j]
		var b := shape[j + 1]
		var outer := (b - a).normalized().orthogonal()
		var relief := PackedVector2Array([a, b, b + outer * 10.0, a + outer * 10.0])
		var box := Rect2(relief[0], Vector2.ZERO)
		for p in relief:
			box = box.expand(p)
		ART.sandstone(panel, relief, box, 0.11 + 0.07 * (j % 4),
			Color("b29387"), Color("5b4b60"))
	var sill := Rect2(x - 98.0, floor_y - 2.0, 196.0, 15.0)
	_masonry(panel, sill, Color("9b7f78"), 0.39)
	var distant := Rect2(x - 9.0, floor_y - 115.0, 18.0, 105.0)
	_masonry(panel, distant, Color("5a4557"), 0.28)
	ART.rivet(panel, Vector2(x, floor_y - 118.0), 11.0, Color("a38265"))


func _masonry(panel: Node2D, stone: Rect2, tint: Color, grain: float) -> void:
	var a := stone.position
	var b := stone.end
	var chip := minf(6.0, minf(stone.size.x, stone.size.y) * 0.22)
	ART.sandstone(panel, PackedVector2Array([a + Vector2(chip, 0), Vector2(b.x - chip, a.y),
		Vector2(b.x, a.y + chip), b - Vector2(0, chip), b - Vector2(chip, 0),
		Vector2(a.x + chip, b.y), Vector2(a.x, b.y - chip), a + Vector2(0, chip)]),
		stone, grain, tint, tint.darkened(0.25))
