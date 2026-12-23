extends RefCounted
## Dirección visual de la resonancia - material original 0.45.
## Sin nodos, colisiones, reloj propio ni decisión de puzle. Las cotas de los
## apoyos vienen del collider; las señales leen el mismo estado que la física.
## Los perfiles pintados proceden del atlas existente, no de siluetas planas.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const LEDGE := preload("res://game/features/levels/painted_ledge.gd")
const FX := preload("res://game/core/components/painted_fx.gd")
const INK := Color("1d1531")
const ROCK := Color("6f5c8c")
const SILVER := Color("d0c3e3")
const PEARL := Color("fff3cc")
const GLOW := Color("e4fff7")
const NOTES: Array[Color] = [Color("a9d8f6"), Color("f1bad0"), Color("aaf7e0")]


static func _note(symbol: int) -> int:
	return clampi(symbol, 0, NOTES.size() - 1)


# El marco geométrico es una señal de control (identifica la forma incluso
# sin color); la piedra tallada y el engaste son raster original.
static func mark(canvas: Node2D, at: Vector2, symbol: int, radius: float,
		lit: bool, confirmed: bool = false, wrong: bool = false) -> void:
	var kind := _note(symbol)
	var outline := PackedVector2Array()
	match kind:
		0:
			outline = PackedVector2Array([Vector2(0, -1), Vector2(0.94, 0.83), Vector2(-0.94, 0.83), Vector2(0, -1)])
		1:
			outline = PackedVector2Array([Vector2(0, -1), Vector2(0.74, 0), Vector2(0, 1), Vector2(-0.74, 0), Vector2(0, -1)])
		2:
			outline = PackedVector2Array([Vector2(0, -1), Vector2(0.87, -0.5), Vector2(0.87, 0.5), Vector2(0, 1),
				Vector2(-0.87, 0.5), Vector2(-0.87, -0.5), Vector2(0, -1)])
	for i in outline.size():
		outline[i] = at + outline[i] * radius
	ART.prop(canvas, ART.TRIANGLE + kind, at, radius * 2.9, Color.WHITE if lit else Color("c5bacc"))
	canvas.draw_polyline(outline, INK, 4.3, true)
	canvas.draw_polyline(outline, PEARL if lit else SILVER, 2.2, true)
	if wrong:
		ART.fractured_note(canvas, at)
	elif confirmed:
		var check := PackedVector2Array([at + Vector2(-radius * 0.47, 0), at + Vector2(-radius * 0.15, radius * 0.31),
			at + Vector2(radius * 0.53, -radius * 0.39)])
		canvas.draw_polyline(check, INK, 4.8, true)
		canvas.draw_polyline(check, GLOW, 2.4, true)


static func _bevel(canvas: Node2D, rect: Rect2, tone: Color, shade: Color, corner: float = 6.0) -> void:
	if not rect.has_area():
		return
	var cut := minf(corner, minf(rect.size.x, rect.size.y) * 0.27)
	var p := rect.position
	var q := rect.end
	var profile := PackedVector2Array([p + Vector2(cut, 0), Vector2(q.x - cut, p.y),
		Vector2(q.x, p.y + cut), q - Vector2(0, cut), q - Vector2(cut, 0),
		Vector2(p.x + cut, q.y), Vector2(p.x, q.y - cut), p + Vector2(0, cut)])
	ART.facet(canvas, profile, rect, ART.AMETHYST, tone, shade)
	canvas.draw_polyline(PackedVector2Array([profile[7], profile[0], profile[1], profile[2]]),
		Color(tone.lightened(0.18), 0.89), 1.6, true)
	canvas.draw_polyline(PackedVector2Array([profile[2], profile[3], profile[4], profile[5], profile[6]]),
		Color(INK, 0.77), 2.0, true)


# center es exactamente el punto del pie sobre la superficie de la roca.
# Los relieves se hunden en la propia placa, y la marca legible está en un
# pequeño atril lateral anclado, no es otro suelo ni requiere otro botón.
static func plate(canvas: Node2D, center: Vector2, half: float, symbol: int,
		held: float = 0.0, lit: bool = false, confirmed: bool = false, wrong: bool = false) -> void:
	half = maxf(half, 16.0)
	var is_lit := lit or confirmed
	var metal := Color("d8c8ed") if is_lit else Color("9a85ba")
	var outer := Rect2(center + Vector2(-half, 0), Vector2(half * 2.0, 12.0))
	_bevel(canvas, outer, metal, Color("473250"))
	var inset := Rect2(center + Vector2(-half + 6, 1.0), Vector2(half * 2.0 - 12, 6.0))
	ART.slab(canvas, inset, ART.AMETHYST, Color("b9b2da") if is_lit else Color("665075"))
	# Canto de contacto a la cota auténtica de la placa.
	canvas.draw_line(center + Vector2(-half + 3, 0), center + Vector2(half - 3, 0),
		GLOW if is_lit else SILVER, 2.3, true)
	var mount := center - Vector2(half * 0.68, 0)
	# El tallo de la señal lateral es una talla de mineral contenido en su
	# contorno. No atraviesa el borde de la plataforma hacia el vacío.
	var sign_top := mount - Vector2(0, 34)
	var stem := PackedVector2Array([mount + Vector2(-9, 0), mount + Vector2(-4, -26),
		mount + Vector2(5, -26), mount + Vector2(8, 0)])
	ART.facet(canvas, stem, Rect2(mount + Vector2(-9, -26), Vector2(17, 26)),
		ART.AMETHYST, Color("85779f"), Color("4d3e61"))
	if is_lit:
		# Un solo reflejo raster, sin luz de pantalla ni partículas infinitas.
		FX.stamp(canvas, FX.RING, sign_top, 51, Color(NOTES[_note(symbol)], 0.45))
	mark(canvas, sign_top, symbol, 15.0, is_lit, confirmed, wrong)
	if held > 0.0 and not confirmed:
		# Indicador de carga lineal retenido; también visible en gris.
		var from := center + Vector2(-half + 6, 5)
		var to := center + Vector2(half - 6, 5)
		canvas.draw_line(from, to, INK, 4.5, true)
		canvas.draw_line(from, from.lerp(to, clampf(held, 0.0, 1.0)), PEARL, 2.5, true)


# Plataforma viva: rect.position.y es la cara física y rect.size.x el ancho
# real. life indica presencia, no opacidad de colisión. Un soporte inactivo
# nunca conserva una arista horizontal que pueda confundirse con un suelo.
static func support(canvas: Node2D, rect: Rect2, symbol: int, life: float = 1.0,
		warning: bool = false, pinned: bool = false) -> void:
	if rect.size.x < 8.0:
		return
	var at := rect.position
	var width := rect.size.x
	if life <= 0.0:
		# Semilla pequeña, inequívocamente no transitable, sin canto superior.
		ART.prop(canvas, ART.QUARTZ, Vector2(rect.get_center().x, at.y + 22.0), 24.0, Color("82769b"))
		return
	var bottom := clampf(rect.size.y + 13.0, 31.0, 48.0)
	var lower := at + Vector2(width * 0.52, bottom)
	var face := PackedVector2Array([at, at + Vector2(width, 0), at + Vector2(width - 6, 17),
		lower, at + Vector2(width * 0.18, bottom * 0.65), at + Vector2(4, 17)])
	var tint := Color("d1c1e6") if pinned else Color("b5a2d4")
	ART.facet(canvas, face, Rect2(at, Vector2(width, bottom)), ART.AMETHYST, tint, Color("514269"))
	# Pintura original de cornisas de cuarzo, corte por tramos a escala uniforme.
	LEDGE.paint(canvas, 5, at, width, bottom, Color("b7aecb") if warning else Color.WHITE)
	var end := at + Vector2(width, 0)
	var crest := GLOW if pinned else Color("dcd4f1")
	ART.physical_edge(canvas, at, end, Color("30253d"), crest)
	# La figura repetida por la onda queda engastada bajo la cota: nunca tapa
	# a Diego ni simula una tercera altura. La unión fijada añade el cierre.
	var r := clampf(width * 0.155, 10.0, 15.0)
	var jewel := Vector2(at.x + width * 0.5, at.y + bottom * 0.61)
	mark(canvas, jewel, symbol, r, pinned or not warning, pinned)
	if warning:
		# Grietas/chevrones de retirada: forma estática de alto contraste para
		# movimiento reducido, no un parpadeo ni una opacidad mentirosa.
		for edge: float in [0.19, 0.81]:
			var p := at + Vector2(width * edge, 6)
			var chevron := PackedVector2Array([p + Vector2(-5, 0), p + Vector2(0, 7), p + Vector2(5, 0)])
			canvas.draw_polyline(chevron, INK, 4.2, true)
			canvas.draw_polyline(chevron, PEARL, 2.3, true)
			var fracture := PackedVector2Array([p + Vector2(-1, 10), p + Vector2(3, 15), p + Vector2(-2, 20)])
			canvas.draw_polyline(fracture, INK, 2.8, true)


# El receptor crece desde su apoyo real. No pinta una viga horizontal ni
# una segunda superficie. floor_y proviene del anclaje en la roca del foso.
static func anchor(canvas: Node2D, at: Vector2, floor_y: float, symbol: int,
		lit: bool = false) -> void:
	var foot := Vector2(at.x, maxf(at.y + 20.0, floor_y))
	var stem_top := at + Vector2(0, 11.0)
	var height := foot.y - stem_top.y
	if height > 9.0:
		var root := PackedVector2Array([stem_top + Vector2(-7, 0), stem_top + Vector2(6, 0),
			foot + Vector2(11, -1), foot + Vector2(-13, -1)])
		ART.facet(canvas, root, Rect2(stem_top + Vector2(-14, 0), Vector2(28, height)), ART.AMETHYST,
			Color("a692c2"), Color("403451"))
		canvas.draw_line(stem_top + Vector2(-3, 3), foot + Vector2(-6, -6), Color("c0a9ef72"), 1.8, true)
		# Pie de cuarzo pintado en su raíz real: no alzamos una base horizontal.
		ART.prop(canvas, ART.QUARTZ, foot - Vector2(0, 13), 28.0, Color("8f80af"))
	_bevel(canvas, Rect2(at + Vector2(-14, 1), Vector2(28, 17)), Color("d2c0e8") if lit else ROCK, Color("41334f"))
	ART.prop(canvas, ART.QUARTZ, at + Vector2(0, 8), 27.0, Color("c5b8df") if lit else Color("827696"))
	if lit:
		FX.stamp(canvas, FX.RING, at + Vector2(0, 6), 37.0, Color(NOTES[_note(symbol)], 0.36))
	mark(canvas, at + Vector2(0, 12), symbol, 9.0, lit)


# Única cresta por onda lógica. Un trayecto corto de luz se dibuja sólo
# mientras exista ese pulso. En reducido mantenemos origen/destino y figura
# sin ornamentación dinámica. No se asigna un nodo/partícula por onda.
static func pulse(canvas: Node2D, from: Vector2, to: Vector2, symbol: int,
		fraction: float, reduced: bool = false) -> void:
	if fraction < 0.0 or fraction > 1.001:
		return
	var t := clampf(fraction, 0.0, 1.0)
	var head := from.lerp(to, t)
	var vector := to - from
	var distance := vector.length()
	if distance > 1.0:
		if reduced:
			# La indicación no es una superficie: línea fina y discontinua,
			# y dos marcas de la misma forma en las dos recepciones.
			canvas.draw_dashed_line(from, to, INK, 4.2, 12.0, true, true)
			canvas.draw_dashed_line(from, to, Color("ccebe9"), 1.6, 12.0, true, true)
			mark(canvas, to, symbol, 11, true)
			return
		var behind := from.lerp(to, maxf(0.0, t - 0.23))
		canvas.draw_line(behind, head, Color(INK, 0.85), 7.0, true)
		canvas.draw_line(behind, head, Color(NOTES[_note(symbol)], 0.92), 3.2, true)
	FX.stamp(canvas, FX.RING, head, 48.0, Color(NOTES[_note(symbol)], 0.70))
	mark(canvas, head, symbol, 11.0, true)


# Partitura tallada sobre la propia geoda: las dos piezas de anclaje
# caen bajo el marco. Se puede leer siempre, el pulso añade una marca,
# no sustituye la pista ni exige acertar por color/sonido.
static func score(canvas: Node2D, center: Vector2, sequence: Array, progress: int,
		next: int = -1) -> void:
	if sequence.is_empty():
		return
	var spacing := 46.0
	var span := float(sequence.size()) * spacing + 18.0
	var frame := Rect2(center - Vector2(span * 0.5, 25), Vector2(span, 50))
	for direction: float in [-1, 1]:
		var root := center + Vector2(direction * (span * 0.5 - 16), 24)
		var fixing := PackedVector2Array([root + Vector2(-8, -3), root + Vector2(8, -3),
			root + Vector2(6, 10), root + Vector2(-6, 10)])
		ART.facet(canvas, fixing, Rect2(root + Vector2(-8, -3), Vector2(16, 13)), ART.AMETHYST,
			Color("aa94c6"), Color("5d496e"))
	_bevel(canvas, frame, Color("aa96cd"), Color("4a365c"), 9)
	var cavity := frame.grow(-6)
	ART.slab(canvas, cavity, ART.AMETHYST, Color("3e2e59"))
	canvas.draw_rect(cavity, Color("20162d75"))
	for i in sequence.size():
		var at := center + Vector2((float(i) - (float(sequence.size()) - 1.0) * 0.5) * spacing, 0)
		var accepted := i < progress
		var current := i == progress or i == next
		mark(canvas, at, int(sequence[i]), 15.0, accepted or current, accepted)
		if current and not accepted:
			# La única posición pendiente tiene una muesca triangular estable.
			var arrow := PackedVector2Array([at + Vector2(-5, 17), at + Vector2(0, 13), at + Vector2(5, 17)])
			canvas.draw_polyline(arrow, INK, 4.4, true)
			canvas.draw_polyline(arrow, PEARL, 2.2, true)


# Geoda viajera histórica de 5: la veta bajo los pies acumula energía
# física al permanecer en su centro. Se pinta con una sola cota de apoyo;
# el collar inferior de tres incrustaciones es un indicador, no más losas.
static func moving_geode(canvas:Node2D, width:float, charge:float, reduced:bool=false)->void:
	if width<18.0:
		return
	var w:=width*0.5
	var hull:=PackedVector2Array([Vector2(-w,0),Vector2(w,0),Vector2(w-9,17),Vector2(w*0.48,38),
		Vector2(0,59),Vector2(-w*0.49,38),Vector2(-w+10,17)])
	var bounds:=Rect2(-w,0,width,59)
	ART.facet(canvas,hull,bounds,ART.AMETHYST,Color("e0cbea"),Color("68557f"))
	ART.facet(canvas,PackedVector2Array([Vector2(-w+12,5),Vector2(0,16),Vector2(0,53),Vector2(-w*0.48,34)]),bounds,
		ART.AMETHYST,Color("d5c9e8"),Color("8c73aa"))
	LEDGE.paint(canvas,5,Vector2(-w,0),width,32)
	ART.physical_edge(canvas,Vector2(-w,0),Vector2(w,0),Color("392b4a"),GLOW if charge>=0.7 else SILVER)
	var cradle:=Vector2(0,35)
	ART.prop(canvas,ART.QUARTZ,cradle,47,Color("c7badf"))
	if charge>0.7 and not reduced:
		FX.stamp(canvas,FX.RING,cradle,65,Color("b8fedf66"))
	# Tres umbrales de vibración, llenado de la izquierda a la derecha
	# aunque la geoda viaje en cualquiera de los dos sentidos.
	var spacing:=minf(24.0,width*0.23)
	for i in 3:
		var p:=Vector2((float(i)-1.0)*spacing,14)
		var reached:=charge>=float(i+1)*0.30
		mark(canvas,p,1,8.0,reached,reached)
