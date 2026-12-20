extends Node2D
## Chambers connect through the original ruin; light makes a traversable route.

const ROOM := preload("res://game/features/levels/biomes/solar_pyramid_room.gd")
const SAND_ROOM := preload("res://game/features/levels/biomes/solar_sand_room.gd")
const RELIEF := preload("res://game/assets/textures/mechanisms/sun_relief.webp")
const STONE := preload("res://game/features/levels/biomes/campaign_stone_edges.gd")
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
		_draw_facade(panel, slope, width, phase)
		var entry_x := float([800.0, 860.0, 520.0][phase - 1])
		var portal := PackedVector2Array([Vector2(entry_x - 79, 594), Vector2(entry_x - 79, 190),
			Vector2(entry_x - 57, 146), Vector2(entry_x + 57, 146), Vector2(entry_x + 79, 190),
			Vector2(entry_x + 79, 594)])
		panel.draw_polygon(portal, PackedColorArray([Color("594153"), Color("241b30"),
			Color("181425"), Color("181425"), Color("302439"), Color("7d5851")]))
		panel.draw_polyline(portal, Color("34202c"), 23.0, true)
		panel.draw_polyline(portal, Color("8b6956"), 16.0, true)
		panel.draw_polyline(portal, Color("dfb884"), 4.0, true)
		for side in [-1, 1]:
			var column_x := entry_x + float(side) * 80.0
			for i in 6:
				_masonry(panel, Rect2(column_x - 14, 201 + i * 64, 28, 62), Color("cead86"), i * 0.12)
			for y in [186, 562, 579]:
				_masonry(panel, Rect2(column_x - 21, y, 42, 15), Color("f3cf92"), y * 0.03)
		ART.rivet(panel, Vector2(entry_x, 146), 13, Color("cda876"))
	else:
		var panel_id := floori(panel.position.x / SPAN)
		var pattern := posmod(panel_id + phase * 7, 5)
		var hall: Color = [Color("604e52"), Color("624642"), Color("56404c")][phase - 1]
		panel.draw_rect(panel_rect, h.lerp(hall, 0.74))
		# Aprieta el aparejo en las esquinas y alterna bloques altos y bajos.
		# La decoración no perfila una plataforma falsa en el fondo.
		for row in 9:
			var y := 69.0 * row - 36.0
			var block_width := SPAN / (4.0 + float(posmod(row + pattern, 3)))
			var offset := 0.0 if (row % 2 == 0) else block_width * 0.42
			for i in 8:
				var left := maxf(0.0, i * block_width - offset)
				var right := minf(width, (i + 1) * block_width - offset)
				if right - left < 6.0:
					continue
				var block := Rect2(left, y, right - left - 1.6, 66.0)
				var trim := float(posmod(row * 17 + i * 7 + panel_id * 11, 13)) / 12.0
				var tint := hall.lightened(0.12 + trim * 0.20)
				_masonry(panel, block, tint, 0.03 + 0.28 * trim)
				if (row + i * 3 + panel_id) % 6 == 0 and right - left > 46.0:
					panel.draw_line(block.position + Vector2(9, 3),
						Vector2(block.end.x - 12, block.position.y + 3), Color("dcc2a32f"), 1.5, true)
		match pattern:
			0:
				_draw_arch(panel, width * 0.43, 389.0)
			1, 3:
				_draw_arch(panel, width * 0.24, 410.0)
				_draw_arch(panel, width * 0.72, 383.0)
			2:
				_carved_stele(panel, Vector2(width * 0.61, 460), phase)
			4:
				_carved_stele(panel, Vector2(width * 0.28, 430), phase)
				_draw_arch(panel, width * 0.74, 397.0)
		var buttress_x := width * (0.93 if pattern % 2 == 0 else 0.08)
		_masonry(panel, Rect2(buttress_x - 17.0, 94.0, 34.0, 483.0), hall.lightened(0.20), 0.16)
		for y: float in [122.0, 379.0, 569.0]:
			_masonry(panel, Rect2(buttress_x - 25.0, y, 50.0, 16.0), hall.lightened(0.30), 0.27)

	panel.draw_line(Vector2(0, 593), Vector2(width, 593), Color("b18c7252"), 5.0)



func _draw_facade(panel: Node2D, slope: PackedVector2Array, width: float, phase: int) -> void:
	# Un relieve continuo sigue la silueta escalonada. La mitad superior
	# se comprime fuera del plano jugable para no estirar el sol.
	var ink: Color = [Color("cdd2ee"), Color("d3c4dd"), Color("bcc9ed")][phase - 1]
	var size := RELIEF.get_size()
	for tier in 13:
		var step := slope[2 * tier + 1]
		var span := width - step.x
		var area := Rect2(step, Vector2(span, 94))
		var top := 0.0
		var height := 94.0
		if tier < 7:
			top = 128.0 + (6 - tier) * 94.0
		else:
			height = 128.0 / 6.0
			top = (12 - tier) * height
		var source := Rect2(step.x * size.x / width, top, span * size.x / width, height)
		var upper := ink.darkened(0.26 * clampf(step.y / 600.0, 0.0, 1.0))
		var lower := ink.darkened(0.26 * clampf(area.end.y / 600.0, 0.0, 1.0))
		ART._textured(panel, PackedVector2Array([step, Vector2(width, step.y),
			area.end, Vector2(step.x, area.end.y)]), area, RELIEF, source, upper, lower)
		panel.draw_line(step + Vector2(1, 0), step + Vector2(1, 94), Color("ffdb9270"), 3.0, true)
		# Cornisa corta de piedra clara en cada peldaño, sin extender el
		# perfil luminoso sobre los espejos del primer plano.
		_masonry(panel, Rect2(step - Vector2(2, 1), Vector2(76, 14)), Color("ffdfa0"), tier * 0.17)
		panel.draw_line(step + Vector2(1, 1), step + Vector2(70, 1), Color("ffe5b6"), 3.0, true)


func _carved_stele(panel: Node2D, foot: Vector2, phase: int) -> void:
	var plaque := Rect2(foot - Vector2(49, 201), Vector2(98, 193))
	_masonry(panel, plaque.grow(6.0), Color("473846"), 0.19)
	_masonry(panel, plaque, Color("7d6865"), 0.27)
	var centre := plaque.get_center() - Vector2(0, 20)
	var incised := Color("534352")
	if phase == 1:
		panel.draw_arc(centre, 24.0, 0.0, TAU, 22, incised, 3.2, true)
		for ray in 8:
			var axis := Vector2.from_angle(float(ray) * TAU / 8.0)
			panel.draw_line(centre + axis * 30.0, centre + axis * 37.0, incised, 3.1, true)
	elif phase == 2:
		for i in 3:
			var top := centre + Vector2(-30, i * 14)
			panel.draw_polyline(PackedVector2Array([top, top + Vector2(27, -16), top + Vector2(62, 0)]), incised, 3.2, true)
	else:
		panel.draw_line(centre - Vector2(30, 0), centre + Vector2(30, 0), incised, 4.0, true)
		panel.draw_line(centre + Vector2(0, -18), centre + Vector2(0, 35), incised, 4.0, true)
		for sign_value: float in [-1, 1]:
			var bowl := centre + Vector2(26 * sign_value, 22)
			panel.draw_arc(bowl, 12.0, 0.0, PI, 12, incised, 3.0, true)
	for y in [plaque.end.y - 36, plaque.end.y - 24]:
		panel.draw_line(Vector2(plaque.position.x + 19, y), Vector2(plaque.end.x - 20, y), incised, 2.0, true)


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
		STONE.sandstone(panel, relief, box, 0.11 + 0.07 * (j % 4),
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
	STONE.sandstone(panel, PackedVector2Array([a + Vector2(chip, 0), Vector2(b.x - chip, a.y),
		Vector2(b.x, a.y + chip), b - Vector2(0, chip), b - Vector2(chip, 0),
		Vector2(a.x + chip, b.y), Vector2(a.x, b.y - chip), a + Vector2(0, chip)]),
		stone, grain, tint, tint.darkened(0.25))
