extends Node2D
## Chambers connect through the original ruin; light makes a traversable route.

const ROOM := preload("res://game/features/levels/biomes/solar_pyramid_room.gd")
const SAND_ROOM := preload("res://game/features/levels/biomes/solar_sand_room.gd")
const OPTICAL_ROOM_PATH := "res://game/features/levels/biomes/solar_optical_room.gd"
const RELIEF_PATH := "res://game/assets/textures/mechanisms/sun_relief.webp"
const STONE := preload("res://game/features/levels/biomes/campaign_stone_edges.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const ROOFS := preload("res://game/features/levels/biomes/solar_roof_forks.gd")
const GALLERY_V2 := preload("res://game/features/levels/biomes/solar_gallery_v2.gd")
# Paletas por cámara: el primer plano conserva la luz dorada de interacción;
# el fresco distante recibe bruma de arena y oclusión violeta.
const GALLERY_INKS := [Color("c4ac9f"), Color("c29b82"), Color("9695ab")]
const GALLERY_SHADE := [Color("5a4553"), Color("61474d"), Color("443b57")]
const GALLERY_SCENES := [[1, 0, 1, 1], [2, 1, 2, 0], [3, 0, 3, 1]]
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
	"Ruinas del Sol · Agáchate, suelta y vuelve a agacharte para orientar el primer espejo. Sigue el polvo iluminado hasta el receptor con su misma figura. En las galerías, la luz revela los escalones.",
	"Ruinas del Sol · Las dunas enseñan el ritmo de la arena. En la sala central sube al nicho seco, observa qué lado queda libre y gira el reflector. La galería exterior vuelve a la misma llave.",
	"Ruinas del Sol · Practica con las cestas y losas. En la última cámara orienta dos haces, agáchate sin moverte sobre el contrapeso y espera a que la lente encaje. Solo entonces sube a la llave.",
]

# Las ilustraciones exclusivas de Ruinas viven en las instancias de
# pirámide. Carga perezosa y liberación al salir, nunca preload global.
var _chapter_plate: Texture2D
var _mural: Texture2D
var _relief: Texture2D


static func install(target: ForestStage) -> void:
	var phase := target.DEFINITION.level_number
	if phase < 1 or phase > 3 or target.original_definition == null:
		return
	var pyramid := new()
	pyramid._chapter_plate = GALLERY_V2.ILLUSTRATION.load_phase(phase)
	pyramid._mural = load("res://game/assets/textures/remaster/mural.webp")
	pyramid._relief = load(RELIEF_PATH)
	pyramid.name = "SolarPyramid"
	target.add_child(pyramid)
	var margin_end := target.DEFINITION.goal.x - 280.0
	for x in range(int(ENTRY), int(margin_end), int(SPAN)):
		var panel := Node2D.new()
		panel.position.x = x
		panel.z_index = -6
		pyramid.add_child(panel)
		var width := minf(SPAN, margin_end - x)
		panel.draw.connect(pyramid._draw_gallery.bind(panel, width, x == int(ENTRY), phase, x + SPAN >= margin_end))
	var rooms: Array[Node2D] = []
	var mirrors: Array[Node2D] = []
	var sand_rooms: Array[Node2D] = []
	var optical_rooms: Array[Node2D] = []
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
			# Sustituir, no duplicar, una cámara histórica. 3-2 conserva
			# la duna de aprendizaje y la descarga final; la central
			# cambia la decisión. 3-3 termina con la óptica y el ascenso
			# tras aprender las cestas en sus dos primeras salas.
			var featured := (phase == 2 and i == 1) or (phase == 3 and i == 2)
			var chamber: Node2D
			if featured:
				chamber = load(OPTICAL_ROOM_PATH).new()
			else:
				chamber = SAND_ROOM.new()
			chamber.name = "%s%02d" % ["LluviaDeArena" if phase == 2 else "ContrapesosDeArena", i + 1]
			chamber.stage = target
			chamber.phase = phase
			chamber.variant = i
			chamber.position.x = CHAMBERS[phase - 1][index]
			pyramid.add_child(chamber)
			rooms.append(chamber)
			if featured:
				optical_rooms.append(chamber)
				target.set_meta(&"ruins_sand_decision" if phase == 2 else &"ruins_weight_ascent", chamber)
			else:
				sand_rooms.append(chamber)
	target.set_meta("pyramid_chambers", rooms)
	target.set_meta("pyramid_mirrors", mirrors)
	target.set_meta("pyramid_sand_rooms", sand_rooms)
	target.set_meta("pyramid_optical_rooms", optical_rooms)
	if phase == 1:
		target.set_meta(&"ruins_first_reflection", target.get_node("SunRuinsStation"))
	target.set_meta("pyramid_bounds", Vector2(ENTRY, margin_end))
	target.set_meta("biome_help", str(HELP[phase - 1]))


static func key_positions(phase: int) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	for i in KEY_ROOMS:
		positions.append(Vector2(float(CHAMBERS[phase - 1][i]) + 613.0, ROOM.CREST - 43.0))
	return positions


static func gallery_motif(phase: int, panel_id: int) -> int:
	# Los tres interiores se distinguen incluso en escala de grises:
	# 3-1 escarabeo alado/ventana, 3-2 relojes de arena, 3-3 engranajes.
	var profile: Array = GALLERY_SCENES[clampi(phase - 1, 0, 2)]
	return int(profile[posmod(panel_id, profile.size())])


static func protected_gallery(phase:int,panel_id:int)->bool:
	# La cámara óptica no pierde contraste aunque el exterior esté
	# iluminado. Conservamos todo el paño que intersecta su huella.
	if phase not in [1,2,3]:
		return false
	var begin:=ENTRY+SPAN*panel_id
	var end:=begin+SPAN
	var chamber_indices:=MIRROR_ROOMS if phase==1 else KEY_ROOMS
	for index in chamber_indices:
		var chamber_x:=float(CHAMBERS[phase-1][index])
		if end>=chamber_x-90.0 and begin<=chamber_x+950.0:
			return true
	return false


static func gallery_style(phase: int, panel_id: int) -> int:
	if protected_gallery(phase,panel_id):
		return GALLERY_V2.CLOSED
	return GALLERY_V2.style(phase,panel_id)


func _illustrated(phase: int, panel_id: int) -> bool:
	if panel_id < 1 or ROOFS.roof_panel(get_parent(), panel_id) or gallery_style(phase, panel_id) != GALLERY_V2.CLOSED:
		return false
	# Pausa visual entre salas; los antiguos frescos siguen relatando símbolos,
	# arena y engranajes en las galerías de transición, no en los mecanismos.
	return protected_gallery(phase, panel_id) or posmod(panel_id + phase, 5) == 1


func _spread(phase: int, panel_id: int) -> Vector2i:
	var first := panel_id
	while first > 1 and _illustrated(phase, first - 1):
		first -= 1
	var side := (panel_id - first) % 2
	var width := 2 if side == 1 or _illustrated(phase, panel_id + 1) else 1
	return Vector2i(side, width)


func _draw_gallery(panel: Node2D, width: float, is_entrance: bool, phase: int, last: bool) -> void:
	var chapter := clampi(phase - 1, 0, 2)
	var h: Color = GALLERY_SHADE[chapter]
	# Mantener el interior detrás de los fosos y las plataformas de recuperación.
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
		var entry_x := float([800.0, 860.0, 520.0][chapter])
		_draw_entry_portal(panel, entry_x, chapter)
	else:
		var panel_id := floori((panel.position.x - ENTRY) / SPAN)
		# Las azoteas reales tienen cielo sobre los sillares. El mismo
		# fondo exterior sigue visible; sin muro alto pintado detrás.
		if ROOFS.roof_panel(get_parent(), panel_id):
			_wall_course(panel, Rect2(0,600,width,670),h,Vector2.ZERO,false)
			return
		var style_id := gallery_style(phase,panel_id)
		var motif := gallery_motif(phase, panel_id)
		if style_id==GALLERY_V2.WINDOW or style_id==GALLERY_V2.BREACH:
			motif=0
		var cell := Vector2(motif % 2, floori(motif / 2.0)) * Vector2(768, 512)
		var sampled := Rect2(cell, Vector2(768, 512)).grow(-1.0)
		var ink: Color = GALLERY_INKS[chapter]
		if motif == 0:
			ink = ink.darkened(0.16)
		# Muros completos en cámaras y alrededor de espejos, pero
		# patio, ruina quebrada y tiros de luz entre ellos. Las
		# aberturas revelan el fondo real de parallax.
		var open_bay := style_id in [GALLERY_V2.COURTYARD,GALLERY_V2.SHAFT,GALLERY_V2.SANCTUARY]
		if open_bay:
			GALLERY_V2.open_bay(panel,_mural,width,ink,phase,style_id,last,gallery_style(phase,panel_id+1),panel_id)
		else:
			_wall_course(panel, Rect2(0, -690, width, 650), h.lightened(0.19), cell, true)
			if style_id==GALLERY_V2.WINDOW or style_id==GALLERY_V2.BREACH:
				GALLERY_V2.masked_window(panel,_mural,width,ink,style_id==GALLERY_V2.BREACH,GALLERY_V2.fracture_variant(panel_id))
			elif _illustrated(phase, panel_id):
				GALLERY_V2.chamber_recess(panel, _mural, _chapter_plate, width, GALLERY_INKS[chapter], phase,
					SPAN, _spread(phase, panel_id), _illustrated(phase, panel_id - 1), _illustrated(phase, panel_id + 1))
			else:
				sampled.size.x *= width / SPAN
				panel.draw_texture_rect_region(_mural, Rect2(0, -40, width, 640), sampled, ink)
		_wall_course(panel, Rect2(0, 600, width, 670), h, cell, false)
		# Oclusión junto a pies y relieves de fondo: evita que un borde
		# de piedra pintado parezca la repisa que se pisa. Gradación
		# suave en una única malla, sin barras de luz horizontales.
		var ground_veil := PackedVector2Array([Vector2(0, 400),Vector2(width,400),
			Vector2(width,642),Vector2(0,642)])
		panel.draw_polygon(ground_veil, PackedColorArray([Color(h,0.0),Color(h,0.0),
			Color(h.darkened(0.26),0.49),Color(h.darkened(0.26),0.49)]))
		if last and not open_bay:
			# Rematar en el mismo módulo de jamba, misma proporción
			# (72 px de textura se representan con unos 90 px).
			panel.draw_texture_rect_region(_mural, Rect2(width - 90, -40, 90, 640),
				Rect2(cell + Vector2(695, 1), Vector2(72, 510)), ink)


func _wall_course(panel: Node2D, area: Rect2, tint: Color, cell: Vector2, above: bool) -> void:
	# Continuación de los muros: muestrea hiladas inferiores pintadas
	# del fresco (sin abertura/engranaje ni recortar una figura). Los
	# bordes se alinean con su textura a escala uniforme, coste 1 malla.
	var texture := _mural
	var tile := Rect2(cell + Vector2(13, 409), Vector2(742, 92))
	var scale_factor := 1.25
	var size := tile.size * scale_factor
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var uv := PackedVector2Array()
	var y := area.position.y
	var row := 0
	while y < area.end.y - 0.05:
		var step_y := minf(size.y,area.end.y-y)
		var x := area.position.x
		var col := 0
		while x < area.end.x - 0.05:
			var step_x := minf(size.x, area.end.x-x)
			var a := Vector2(x,y)
			var b := a+Vector2(step_x,step_y)
			var base := points.size()
			points.append_array(PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]))
			var fade := smoothstep(area.position.y,area.end.y,y) if above else 1.0 - smoothstep(area.position.y,area.end.y,y)
			var end_fade := smoothstep(area.position.y,area.end.y,b.y) if above else 1.0 - smoothstep(area.position.y,area.end.y,b.y)
			var top_tint := tint.darkened(0.35 - fade * 0.24)
			var bottom_tint := tint.darkened(0.35 - end_fade * 0.24)
			colors.append_array(PackedColorArray([top_tint,top_tint,bottom_tint,bottom_tint]))
			indices.append_array(PackedInt32Array([base,base+1,base+2,base,base+2,base+3]))
			var u0 := tile.position.x
			var u1 := u0 + step_x / scale_factor
			if posmod(row + col, 2) != 0:
				u0 = tile.end.x
				u1 = u0 - step_x / scale_factor
			var v0 := tile.position.y
			var v1 := v0 + step_y / scale_factor
			uv.append_array(PackedVector2Array([Vector2(u0,v0),Vector2(u1,v0),Vector2(u1,v1),Vector2(u0,v1)]))
			x += step_x
			col += 1
		y += step_y
		row += 1
	if not indices.is_empty():
		var tex_size := texture.get_size()
		for i in uv.size():
			uv[i] /= tex_size
		RenderingServer.canvas_item_add_triangle_array(panel.get_canvas_item(),indices,points,colors,
			uv,PackedInt32Array(),PackedFloat32Array(),texture.get_rid())


func _draw_entry_portal(panel: Node2D, x: float, chapter: int) -> void:
	# Umbral vertical esculpido: la abertura se pierde dentro de la
	# pirámide, no es un plano negro con tres rayas de borde.
	var top := 155.0
	var bottom := 600.0
	var color: Color = [Color("deb689"),Color("c9a07c"),Color("d4b29a")][chapter]
	var arch := PackedVector2Array([Vector2(x-105,bottom),Vector2(x-105,223),
		Vector2(x-83,top+14),Vector2(x-37,top),Vector2(x+37,top),
		Vector2(x+83,top+14),Vector2(x+105,223),Vector2(x+105,bottom)])
	ART._textured(panel,arch,Rect2(x-105,top,210,bottom-top),_relief,Rect2(84,412,210,445),
		color,color.darkened(0.24))
	var inner := PackedVector2Array([Vector2(x-74,bottom),Vector2(x-74,231),
		Vector2(x-53,top+43),Vector2(x-25,top+34),Vector2(x+25,top+34),
		Vector2(x+53,top+43),Vector2(x+74,231),Vector2(x+74,bottom)])
	panel.draw_polygon(inner,PackedColorArray([Color("59404c"),Color("35273b"),
		Color("241d33"),Color("1c182f"),Color("1c182f"),Color("241d33"),
		Color("35273b"),Color("59404c")]))
	for side: int in [-1,1]:
		var px := x+side*90.0
		# La columna de fresco original tiene su proporción de talla;
		# recortamos una sección en vez de fabricar una pila de rectángulos.
		var jamb := Rect2(px-17,215,34,385)
		var src := Rect2(17,21,45,489)
		panel.draw_texture_rect_region(_mural,jamb,src,Color("d9b795"),false,true)
		for y in [208.0,563.0,583.0]:
			_masonry(panel,Rect2(px-26,y,52,16),color,0.32)
	# Dintel escarabeo y antorchas sobre jambas, a escala de la puerta.
	ART.prop(panel,ART.SCARAB,Vector2(x,top+4),86,Color("eac58c"))
	for side: int in [-1,1]:
		ART.prop(panel,ART.TORCH,Vector2(x+side*94,329),72,Color("d9ab82"))


func _draw_facade(panel: Node2D, slope: PackedVector2Array, width: float, phase: int) -> void:
	# Un relieve continuo sigue la silueta escalonada a escala de hilada;
	# las zonas superiores conservan proporción, sin comprimir el motivo.
	var ink: Color = [Color("cdd2ee"), Color("d3c4dd"), Color("bcc9ed")][phase - 1]
	var size := _relief.get_size()
	for tier in 13:
		var step := slope[2 * tier + 1]
		var span := width - step.x
		var area := Rect2(step, Vector2(span, 94))
		# Una hilada (94 px) de textura por otra de piedra, sin
		# comprimir los relieves superiores. Más allá de la lámina
		# se repite la zona alta de bloques sin el disco solar.
		var top := size.y - float(tier + 1) * 94.0
		if top < 0:
			top = 5.0 + float(tier - 10) * 94.0
		var source := Rect2(step.x * size.x / width, top, span * size.x / width, 94.0)
		var upper := ink.darkened(0.26 * clampf(step.y / 600.0, 0.0, 1.0))
		var lower := ink.darkened(0.26 * clampf(area.end.y / 600.0, 0.0, 1.0))
		ART._textured(panel, PackedVector2Array([step, Vector2(width, step.y),
			area.end, Vector2(step.x, area.end.y)]), area, _relief, source, upper, lower)
		panel.draw_line(step + Vector2(1, 0), step + Vector2(1, 94), Color("ffdb9270"), 3.0, true)
		# Cornisa corta de piedra clara en cada peldaño, sin extender el
		# perfil luminoso sobre los espejos del primer plano.
		_masonry(panel, Rect2(step - Vector2(2, 1), Vector2(76, 14)), Color("ffdfa0"), tier * 0.17)
		panel.draw_line(step + Vector2(1, 1), step + Vector2(70, 1), Color("ffe5b6"), 3.0, true)


func _masonry(panel: Node2D, stone: Rect2, tint: Color, grain: float) -> void:
	var a := stone.position
	var b := stone.end
	var chip := minf(6.0, minf(stone.size.x, stone.size.y) * 0.22)
	STONE.sandstone(panel, PackedVector2Array([a + Vector2(chip, 0), Vector2(b.x - chip, a.y),
		Vector2(b.x, a.y + chip), b - Vector2(0, chip), b - Vector2(chip, 0),
		Vector2(a.x + chip, b.y), Vector2(a.x, b.y - chip), a + Vector2(0, chip)]),
		stone, grain, tint, tint.darkened(0.25))
