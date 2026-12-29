extends RefCounted
## Capa de presentación de las tres aventuras de Ruinas. Recibe posiciones,
## orientaciones y estados ya calculados por el mecanismo: no activa receptores,
## no infiere colisiones ni introduce otras superficies jugables.
## Materiales originales de la remasterización 0.45. Efectos batidos en mallas
## de triángulos; los relojes los entrega la escena y son pausables/reducibles.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const STONE_EDGES := preload("res://game/features/levels/biomes/campaign_stone_edges.gd")
const MIRROR_PATH := "res://game/assets/textures/mechanisms/solar_lens.png"
const SAND_PATH := "res://game/assets/textures/environments/ruinas_del_sol/arena_grano_v002.webp"
# Sedimento propio de Ruinas: cuarzo, arenisca y mica, sin agua ni conchas.
# La tesela de 720x256 evita ampliar la muestra antigua de 33x23.
# Carga perezosa en esta escena; nunca precargar otro mundo.
const SAND_SOURCE := Rect2(2, 2, 716, 252)
const RELIEF_PATH := "res://game/assets/textures/mechanisms/sun_relief.webp"
const GOLD := Color("ffe6ad")
const BRASS := Color("a97d54")
const RECESS := Color("36263e")
const STONE := Color("cda486")
const INK := Color("302438")
const FACE_SIZE := 76.0


static func mirror(canvas: Node2D, at: Vector2, normal_angle: float, symbol: int,
	active: bool = false, covered: float = 0.0, focus: bool = false,
	foot_y: float = INF) -> void:
	# La cara conserva el alfa y proporción del raster original. El
	# soporte articula la normal angular, no se deforma el espejo.
	var base_y := at.y + 53.0 if is_inf(foot_y) else foot_y
	var back := Vector2(at.x, base_y)
	if base_y > at.y + 18.0:
		_pedestal(canvas, at + Vector2(0, 7), back, 0)
	# Bisagra lateral y placa circular: la marca permanece vertical
	# para que normal y símbolo se lean independientemente.
	var tint := Color("c7b099").lerp(Color.WHITE, 0.75 if (active or focus) else 0.20)
	var tex := _texture(canvas, MIRROR_PATH, &"_ruins_original_lens")
	canvas.draw_set_transform(at, normal_angle + PI / 2.0)
	canvas.draw_texture_rect(tex, Rect2(Vector2.ONE * -FACE_SIZE * 0.5,
		Vector2.ONE * FACE_SIZE), false, tint)
	canvas.draw_set_transform(Vector2.ZERO)
	# Un pequeño cuello pulido sobreelevado sobre el borde señala la
	# normal del plano. Es material de la montura, no un puntero UI.
	var axis := Vector2.from_angle(normal_angle)
	var edge := axis.orthogonal()
	var neck := PackedVector2Array([at + axis * 24.0 - edge * 6.0,
		at + axis * 43.0 - edge * 4.0, at + axis * 46.0,
		at + axis * 43.0 + edge * 4.0, at + axis * 24.0 + edge * 6.0])
	ART.facet(canvas, neck, _bounds(neck), ART.BRONZE,
		GOLD if (active or focus) else Color("debb8a"), Color("715047"))
	_draw_symbol(canvas, at, symbol, 12.0, active or focus)
	if active or focus:
		# Borde luminoso corto y estable, sin parpadeos.
		canvas.draw_arc(at, 31.5, normal_angle - 0.55, normal_angle + 0.55,
			18, Color("fff4d2"), 2.5, true)
	if covered > 0.015:
		# La arena tapa progresivamente el cristal desde la parte
		# inferior. No escala ni cambia el límite de interacción.
		var amount := clampf(covered, 0.0, 1.0)
		var y := lerpf(at.y + 30.0, at.y - 36.0, amount)
		var face := PackedVector2Array([Vector2(at.x - 35, y + 4), Vector2(at.x - 19, y),
			Vector2(at.x + 3, y + 2), Vector2(at.x + 21, y - 3),
			Vector2(at.x + 35, y + 2), at + Vector2(36, 36), at + Vector2(-36, 36)])
		sand_surface(canvas, face, _bounds(face), Color("f6dcbd"), Color("a96d4c"))


static func receiver(canvas: Node2D, at: Vector2, symbol: int, lit: bool,
	charge: float = 0.0) -> void:
	# Receptor tallado en piedra con cámara oscura de luz y remates
	# de bronce. Evita confundir el receptor con un espejo accionable.
	var box := Rect2(at - Vector2(40, 43), Vector2(80, 86))
	stone(canvas, box.grow(5.0), Color("755d5c"), 0.44)
	stone(canvas, box, Color("b89579") if not lit else Color("d3b38f"), 0.21)
	var socket := PackedVector2Array([at + Vector2(-22, -13), at + Vector2(-13, -25),
		at + Vector2(13, -25), at + Vector2(22, -13), at + Vector2(22, 13),
		at + Vector2(13, 25), at + Vector2(-13, 25), at + Vector2(-22, 13)])
	ART.facet(canvas, socket, _bounds(socket), ART.BRONZE, Color("8c6552"), RECESS)
	ART.prop(canvas, ART.SCARAB, at, 63.0,
		Color("fff2c2") if lit else Color("a88b80"))
	_draw_symbol(canvas, at, symbol, 12.0, lit)
	# Carga visible por arco y figura, también en escala de grises.
	var amount := 1.0 if lit else clampf(charge, 0.0, 1.0)
	if amount > 0.005:
		canvas.draw_arc(at, 33.0, -PI * 0.5, -PI * 0.5 + TAU * amount,
			32, GOLD, 3.2, true)
	if lit:
		_check(canvas, at + Vector2(26.0, 28.0), 9.0)


static func source(canvas: Node2D, at: Vector2, symbol: int = 0, lit: bool = true) -> void:
	# Emisor fijado a la cámara: escarabeo solar, no un botón.
	var plaque := Rect2(at - Vector2(49, 39), Vector2(98, 78))
	stone(canvas, plaque, Color("b7987b"), 0.35)
	ART.prop(canvas, ART.SCARAB, at, 85.0, Color.WHITE if lit else Color("927e75"))
	_draw_symbol(canvas, at, symbol, 9.0, lit)


static func local_source(canvas: Node2D, at: Vector2, symbol: int,
	lit: bool = true, foot_y: float = 0.0) -> void:
	# La estación histórica emite en su propia huella, no a otra cámara.
	# Poste estrecho (18 px en pie) para el apoyo real de la plataforma.
	_local_post(canvas, at + Vector2(0, 15), Vector2(at.x, foot_y), 0.31)
	var plaque := Rect2(at - Vector2(23, 24), Vector2(46, 48))
	stone(canvas, plaque, Color("b7987b"), 0.35)
	ART.prop(canvas, ART.SCARAB, at, 55.0, Color.WHITE if lit else Color("927e75"))
	_draw_symbol(canvas, at, symbol, 8.6, lit)


static func local_receiver(canvas: Node2D, at: Vector2, symbol: int,
	lit: bool, charge: float = 0.0, foot_y: float = 0.0) -> void:
	# Cavidad octogonal distinta del espejo y del emisor alado.
	_local_post(canvas, at + Vector2(0, 17), Vector2(at.x, foot_y), 0.42)
	stone(canvas, Rect2(at - Vector2(25, 27), Vector2(50, 54)),
		Color("caa887") if lit else Color("997e74"), 0.28)
	var socket := PackedVector2Array([at + Vector2(-19, -10), at + Vector2(-10, -20),
		at + Vector2(10, -20), at + Vector2(19, -10), at + Vector2(19, 10),
		at + Vector2(10, 20), at + Vector2(-10, 20), at + Vector2(-19, 10)])
	ART.facet(canvas, socket, _bounds(socket), ART.BRONZE, Color("a47d54"), RECESS)
	ART.prop(canvas, ART.GEAR, at, 43.0, Color("fff3d4") if lit else Color("b49786"))
	_draw_symbol(canvas, at, symbol, 8.6, lit)
	var amount := 1.0 if lit else clampf(charge, 0.0, 1.0)
	if amount > 0.005:
		canvas.draw_arc(at, 24.0, -PI * 0.5, -PI * 0.5 + TAU * amount,
			28, GOLD, 2.4, true)
	if lit:
		_check(canvas, at + Vector2(19.0, 20.0), 6.0)


static func _local_post(canvas: Node2D, at: Vector2, foot: Vector2, grain: float) -> void:
	if foot.y <= at.y + 4.0:
		return
	var shaft := PackedVector2Array([at + Vector2(-5.0, 0), at + Vector2(5.0, 0),
		foot + Vector2(8.0, -4.0), foot + Vector2(-8.0, -4.0)])
	ART.facet(canvas, shaft, _bounds(shaft), ART.BRONZE, Color("d5ad78"), Color("77564c"))
	# La base no excede el apoyo bajo el centro del dispositivo.
	stone(canvas, Rect2(foot - Vector2(9.0, 8.0), Vector2(18.0, 8.0)),
		Color("c2a285"), grain)


static func plate(canvas: Node2D, foot: Vector2, half_width: float,
	press: float, active: bool, symbol: int = 0, action: StringName = &"crouch_release") -> void:
	# Cota del sensor, no añade falso escalón. La presión acompaña
	# el estado real de pulsación. Grabado de acción dentro de la placa,
	# no una flecha flotando ni otro botón en pantalla.
	var amount := clampf(press, 0.0, 1.0)
	var rect := Rect2(foot + Vector2(-half_width, -12.0), Vector2(half_width * 2.0, 12.0))
	stone(canvas, rect, Color("d9b795") if active else Color("9e8275"), 0.30)
	var pad_center := foot + Vector2(0, -18.0 + amount * 4.0)
	ART.prop(canvas, ART.PEDAL, pad_center, 42.0,
		Color.WHITE if active else Color("a18b81"))
	_draw_symbol(canvas, pad_center - Vector2(0, 3), symbol, 8.3, active)
	# Dos pequeños esmaltes en el ancho ya real del sensor, con
	# forma propia de gesto, sin depender del amarillo.
	if half_width >= 30.0:
		var x := foot.x + half_width - 12.0
		var glyph := Vector2(x, foot.y - 7.0 - (1.0 - amount) * 2.0)
		_plate_glyph(canvas, glyph, action, active, 9.0)
		if half_width >= 44.0:
			_plate_glyph(canvas, Vector2(foot.x - half_width + 12.0, glyph.y), action, active, 9.0)


static func _plate_glyph(canvas: CanvasItem, at: Vector2, action: StringName, active: bool, r: float) -> void:
	# Signos grabados en una pieza de bronce mate; el subrayado oscuro
	# permanece reconocible en gris y cuando se apaga el esplendor.
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var tris := PackedInt32Array()
	_ellipse(points,colors,tris,at,Vector2(r+1.5,r*0.68+0.9),Color("4a3435d0"),16)
	var path := PackedVector2Array()
	var bright := Color("fff3c8") if active else Color("c2b4a1")
	if action == &"hold":
		# Pesa que permanece apoyada: mesa inferior y poste, sin rebote.
		path = PackedVector2Array([at+Vector2(-5,3),at+Vector2(-4,-2),at+Vector2(-2,-4),
			at+Vector2(2,-4),at+Vector2(4,-2),at+Vector2(5,3),at+Vector2(-5,3)])
		_stroke(points,colors,tris,path,1.8,bright)
		_stroke(points,colors,tris,PackedVector2Array([at+Vector2(-7,5),at+Vector2(7,5)]),1.6,bright)
	elif action == &"land":
		# Aterrizaje: trayectoria hacia superficie y doble marca de contacto.
		path = PackedVector2Array([at+Vector2(0,-5),at+Vector2(0,2)])
		_stroke(points,colors,tris,path,2.0,bright)
		_stroke(points,colors,tris,PackedVector2Array([at+Vector2(-4,-1),at+Vector2(0,3),at+Vector2(4,-1)]),1.9,bright)
		_stroke(points,colors,tris,PackedVector2Array([at+Vector2(-6,5),at+Vector2(6,5)]),1.5,bright)
	else:
		# Agachar y soltar: una muesca baja y otra que regresa. La
		# deformación real de la placa al pisar completa el mensaje.
		_stroke(points,colors,tris,PackedVector2Array([at+Vector2(-6,-3),at+Vector2(-3,1),at+Vector2(0,-3)]),2.0,bright)
		_stroke(points,colors,tris,PackedVector2Array([at+Vector2(0,3),at+Vector2(3,-1),at+Vector2(6,3)]),2.0,bright)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),tris,points,colors)


static func beam(canvas: CanvasItem, from: Vector2, to: Vector2, clock: float,
	live: bool = true, strength: float = 1.0, preview: bool = false, fade_end: bool = false) -> void:
	# Segmento limitado EXACTAMENTE por endpoints de trazado y oclusión.
	# La anchura se expresa en normal perpendicular, nunca extiende el
	# rayo más allá del reflector bloqueado. Previsión = tramos, no luz real.
	var delta := to - from
	var distance := delta.length()
	if distance < 1.0:
		return
	var tangent := delta / distance
	var normal := tangent.orthogonal()
	var amount := clampf(strength, 0.0, 1.0)
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	if preview or not live:
		# Marcas cortas separadas, no confundir con el haz activo.
		for i in range(ceili(distance / 24.0)):
			var begin := float(i) * 24.0
			var finish := minf(distance, begin + 9.0)
			if finish - begin < 1.0:
				continue
			_lobe(points, colors, indices, from + tangent * begin,
				from + tangent * ((begin + finish) * 0.5),
				from + tangent * finish, normal * 1.9, Color("ead6a5a0") * Color(1,1,1,amount))
	else:
		# Bruma cálida, bulto amarillo y un núcleo brillante. Los bordes
		# transparentes dan volumen sin destello de pantalla ni shader costoso.
		var radii := PackedFloat32Array([-18.0, -10.0, -4.7, -1.6, 1.6, 4.7, 10.0, 18.0])
		var ink := [Color("f9b76000"), Color("eaa05d24"), Color("ffc87978"),
			Color("fff3cadf"), Color("fff3cadf"), Color("ffc87978"), Color("eaa05d24"), Color("f9b76000")]
		for i in range(radii.size() - 1):
			var a := normal * radii[i]
			var b := normal * radii[i + 1]
			var c0: Color = ink[i]
			var c1: Color = ink[i+1]
			var fade_length := minf(38.0, distance * 0.30) if fade_end else 0.0
			var last_full := to - tangent * fade_length
			var t0 := Color(c0,c0.a*amount)
			var t1 := Color(c1,c1.a*amount)
			_quad(points, colors, indices,
				PackedVector2Array([from+a,last_full+a,last_full+b,from+b]),
				PackedColorArray([t0,t0,t1,t1]))
			if fade_length > 0.0:
				# Un rayo sin receptor pierde polvo cerca del final de
				# su tramo, sin fingir impacto o atravesar el límite.
				_quad(points,colors,indices,PackedVector2Array([last_full+a,to+a,to+b,last_full+b]),
					PackedColorArray([t0,Color(t0,0),Color(t1,0),t1]))
		# Polvo iluminado retenido en el volumen: dirección y fin del rayo
		# legibles incluso sin destellos. El reloj reducido queda congelado.
		var motes := clampi(ceili(distance / 13.0), 4, 38)
		for i in motes:
			var u := fposmod(float(i) / float(motes) + clock * (0.034 + 0.008 * float(i % 3)), 1.0)
			var m := 6.0 + 1.35 * float(i % 5)
			var pos := from + tangent * (2.0 + u * maxf(0.1, distance - 4.0)) \
				+ normal * sin(i * 2.4 + clock * 0.73) * m
			var r := 1.15 + float(i % 3) * 0.49
			# Cada mota permanece dentro del segmento y halo.
			r = minf(r, maxf(0.0, minf(u * distance, (1.0 - u) * distance) - 0.65))
			var dust_fade := clampf((1.0 - u) * distance / 38.0, 0.0, 1.0) if fade_end else 1.0
			if r > 0.15:
				_ellipse(points, colors, indices, pos, Vector2(r, r * 0.72),
					Color(1.0, 0.90, 0.62, amount * dust_fade * (0.42 + 0.13 * float(i % 4))), 8)
	if not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors)


static func sand_hardware(canvas: Node2D, mirrors: Array, selector: Vector2, outlets: Array) -> void:
	# La cámara conserva sus ménsulas, placas, remaches y conductos,
	# agrupados en tres mallas en vez de decenas de instancias de dibujo.
	# Cada posición es de fondo, nunca crea un nuevo apoyo.
	var masonry: Array = []
	var bronze: Array = []
	var rivets := PackedVector2Array()
	var colors := PackedColorArray()
	var triangles := PackedInt32Array()
	var mounts: Array = [selector]
	mounts.append_array(mirrors)
	for i in mounts.size():
		var at: Vector2 = mounts[i]
		var tray := i > 0
		var h := 88.0 if tray else 61.0
		masonry.append([Rect2(at-Vector2(34.0,33.0),Vector2(68.0,h)),Color("94746b"),0.48])
		var neck := at + Vector2(0,20)
		var width := 29.0 if tray else 20.0
		for side: int in [-1,1]:
			var bracket := PackedVector2Array([neck + Vector2(side*width,-3),
				neck+Vector2(side*(width+6.0),2),neck+Vector2(side*width,18.0),
				neck+Vector2(side*10.0,10.0),neck+Vector2(side*15.0,1.0)])
			bronze.append([bracket,Color("bba078"),Color("66504b")])
			var bolt := neck+Vector2(side*width,5)
			_ellipse(rivets,colors,triangles,bolt+Vector2(0,0.7),Vector2(4,4),Color("514136"),12)
			_ellipse(rivets,colors,triangles,bolt,Vector2(3,3),Color("a08264"),12)
	for outlet in outlets:
		var origin: Vector2 = outlet
		var shaft := Rect2(origin+Vector2(-14.0,-89.0),Vector2(28.0,79.0))
		masonry.append([shaft,Color("9d7c6f"),0.38])
		masonry.append([Rect2(origin+Vector2(-20.0,-91.0),Vector2(40.0,13.0)),Color("aa8b76"),0.26])
		var slot := Rect2(shaft.position+Vector2(8.0,4.0),Vector2(12.0,shaft.size.y-8.0))
		bronze.append([_quad_face(slot),Color("877061"),Color("675149")])
		for y in [shaft.position.y+7.0,shaft.end.y-10.0]:
			bronze.append([_quad_face(Rect2(origin.x-19.0,y,38.0,6.0)),Color("b2946b"),Color("775b4c")])
	stone_batch(canvas,masonry)
	_bronze_batch(canvas,bronze)
	if not triangles.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),triangles,rivets,colors)


static func _quad_face(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),
		rect.end,Vector2(rect.position.x,rect.end.y)])


static func _bronze_batch(canvas: Node2D, entries: Array) -> void:
	var p := PackedVector2Array()
	var colors := PackedColorArray()
	var tris := PackedInt32Array()
	var uv := PackedVector2Array()
	var texture := ART.ATLAS
	var region := ART.cell(ART.BRONZE)
	for entry in entries:
		var face: PackedVector2Array = entry[0]
		var light: Color = entry[1]
		var shade: Color = entry[2]
		var bounds := _bounds(face)
		if not bounds.has_area():
			continue
		var local_tris := Geometry2D.triangulate_polygon(face)
		if local_tris.is_empty():
			continue
		var base := p.size()
		var fit := minf(region.size.x/bounds.size.x,region.size.y/bounds.size.y)
		var source_size := bounds.size*fit
		var source := Rect2(region.get_center()-source_size*0.5,source_size)
		for point in face:
			var ratio := ((point-bounds.position)/bounds.size).clamp(Vector2.ZERO,Vector2.ONE)
			p.append(point)
			colors.append(light.lerp(shade,ratio.y))
			uv.append((source.position+ratio*source.size)/texture.get_size())
		for j in local_tris:
			tris.append(base+j)
	if not tris.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),tris,p,colors,uv,
			PackedInt32Array(),PackedFloat32Array(),texture.get_rid())


static func sand_surface(canvas: Node2D, face: PackedVector2Array, bounds: Rect2,
	light: Color, shade: Color, grains: bool = true) -> void:
	# Arena seca granular: el muestreo mantiene detalle de grano
	# a escala casi nativa, no amplía una mancha de 33x23 para cubrir
	# toda la duna, ni recicla nieve. El polígono óptico/físico que
	# llega desde el mecanismo se conserva exactamente.
	if not bounds.has_area() or face.size() < 3 or Geometry2D.triangulate_polygon(face).is_empty():
		return
	var texture := _texture(canvas, SAND_PATH, &"_ruins_sand")
	var world_scale:=maxf(0.94,maxf(bounds.size.x/SAND_SOURCE.size.x,bounds.size.y/SAND_SOURCE.size.y))
	var sample_size:=bounds.size/world_scale
	var center:=bounds.get_center().x
	var source_x:=clampf(110.0+fposmod(center*0.73,420.0)-sample_size.x*0.5,
		SAND_SOURCE.position.x,SAND_SOURCE.end.x-sample_size.x)
	# El grano fino de la superficie conserva una orientación
	# constante mientras se deposita o se retira la arena.
	var source:=Rect2(Vector2(source_x,SAND_SOURCE.position.y),sample_size)
	ART._textured(canvas,face,bounds,texture,source,
		light.lerp(Color("efd2ae"),0.32),shade.lerp(Color("a38164"),0.34))
	if not grains or bounds.size.y < 8.0:
		return
	# Granulado muy fino sobre la lámina original, estático en la arena
	# acumulada, dentro de la silueta. Se agrupa en un solo comando.
	var p := PackedVector2Array()
	var c := PackedColorArray()
	var tris := PackedInt32Array()
	var count := clampi(ceili(bounds.get_area() / 170.0), 8, 90)
	for i in count:
		var ratio := Vector2(fposmod(i * 0.6187 + 0.22, 1.0), fposmod(i * 0.4142 + 0.17, 1.0))
		var at := bounds.position + bounds.size * ratio
		if not Geometry2D.is_point_in_polygon(at,face):
			continue
		var radius := 0.65 + float(i % 3) * 0.22
		_ellipse(p,c,tris,at,Vector2(radius,radius*0.65),
			Color("f4d0a16c") if i % 2 == 0 else Color("8c563e64"),6)
	if not tris.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),tris,p,c)


static func sand_mound(impact: Vector2, width: float, cover: float) -> PackedVector2Array:
	# Sólido óptico y silueta pintada comparten los mismos siete vértices.
	# La bandeja no es terreno jugable; este contorno solo tapa los haces.
	var amount := clampf(cover, 0.0, 1.0)
	if amount <= 0.01:
		return PackedVector2Array()
	var half := maxf(24.0, width * 0.5)
	# Altura dinámica de cada vértice, relativa al pie: al empezar el
	# derrame una pendiente baja no cruza su propia base (ni el haz).
	var height := lerpf(2.0, 62.0, smoothstep(0.0, 1.0, amount))
	var crest := impact.y + 8.0 - height
	var radius := half * (0.62 + 0.38 * amount)
	return PackedVector2Array([impact + Vector2(-radius, 8),
		Vector2(impact.x - radius * 0.72, crest + height * 0.48),
		Vector2(impact.x - radius * 0.39, crest + height * 0.13),
		Vector2(impact.x + radius * 0.1, crest),
		Vector2(impact.x + radius * 0.44, crest + height * 0.15),
		Vector2(impact.x + radius * 0.73, crest + height * 0.50),
		impact + Vector2(radius, 8)])


static func sand_spill(canvas: Node2D, origin: Vector2, impact: Vector2, width: float,
	cover: float, warned: bool, clock: float, still: bool = false, falling: bool = false) -> void:
	var half := maxf(24.0, width * 0.5)
	var amount := clampf(cover, 0.0, 1.0)
	var time := 0.0 if still else clock
	# Boquilla de bronce tallada, en contacto con el techo del conducto.
	var mouth := PackedVector2Array([origin+Vector2(-16,-18),origin+Vector2(16,-18),
		origin+Vector2(26,-1),origin+Vector2(23,7),origin+Vector2(-23,7),origin+Vector2(-26,-1)])
	ART.sandstone(canvas,mouth,_bounds(mouth),0.18,Color("c2a184"),Color("805f5b"))
	ART.slab(canvas, Rect2(origin + Vector2(-23, 3), Vector2(46, 7)), ART.BRONZE, Color("ba9164"))
	canvas.draw_line(origin + Vector2(-19, 9), origin + Vector2(19, 9), Color("4d3540"), 5.0, true)
	if warned:
		# Sombra con forma de abanico que anuncia exactamente el lugar
		# del derrame; visible aunque el modo reducido suprima movimiento.
		var shadow := PackedVector2Array([origin + Vector2(-10, 11), origin + Vector2(10, 11),
			impact + Vector2(half, 7), impact + Vector2(-half, 7)])
		canvas.draw_polygon(shadow, PackedColorArray([Color("492a3d08"), Color("492a3d08"),
			Color("4f30407e"), Color("4f30407e")]))
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		var indices := PackedInt32Array()
		_ellipse(points, colors, indices, impact + Vector2(0, 4),
			Vector2(half, 8), Color("352438a8"), 20)
		for i in 5:
			var x := lerpf(-half * 0.75, half * 0.75, i / 4.0)
			var pos := impact + Vector2(x, 4)
			var shape := PackedVector2Array([pos + Vector2(-5, -3), pos + Vector2(0, 3),
				pos + Vector2(5,-3)])
			_stroke(points, colors, indices, shape, 2.0, Color("ffdda5"))
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors)
	if falling:
		var bottom := impact - Vector2(0, 6.0 + 22.0 * amount)
		var delta := bottom - origin
		var distance := maxf(1.0, delta.length())
		var h := minf(half, 34.0)
		var flow := PackedVector2Array([origin + Vector2(-17, 7), origin + Vector2(17, 7),
			bottom + Vector2(h, 6), bottom + Vector2(-h, 6)])
		sand_surface(canvas, flow, _bounds(flow),
			Color("fff2c58a"), Color("d9a16c8f"), false)
		var p := PackedVector2Array()
		var c := PackedColorArray()
		var tris := PackedInt32Array()
		for i in range(clampi(ceili(distance / 5.5), 14, 47)):
			var seed := fposmod(i * 0.617, 1.0)
			var u := fposmod(seed + time * (0.46 + 0.16 * float(i % 3)), 1.0)
			var fall := u * u
			var at := origin.lerp(bottom, fall) + Vector2(sin(i * 3.2 + time * 0.9) * lerpf(12.0, h, fall), 8)
			var size := 1.2 + float(i % 5) * 0.45
			_ellipse(p, c, tris, at, Vector2(size, size * (1.4 + fall)),
				Color(1.0, 0.84, 0.58, 0.54 + 0.11 * float(i % 3)), 6)
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), tris, p, c)
	if amount > 0.01:
		var mound := sand_mound(impact, width, amount)
		# La silueta se comparte con la óptica y es triangulable desde
		# el primer grano. Las vetas no sobresalen en la pila baja.
		if Geometry2D.triangulate_polygon(mound).is_empty():
			return
		var crest := mound[3].y
		var radius := half * (0.62 + 0.38 * amount)
		sand_surface(canvas, mound, _bounds(mound), Color("ffe4bc"), Color("a66f4c"))
		if impact.y + 8.0 - crest < 16.0:
			return
		# Breves vetas siguen el montículo (sin borde de plataforma).
		var p := PackedVector2Array()
		var c := PackedColorArray()
		var tris := PackedInt32Array()
		for i in 3:
			var at := Vector2(impact.x - radius * (0.42 - float(i) * 0.42), lerpf(crest + 9, impact.y, 0.14 + i * 0.22))
			_lobe(p, c, tris, at - Vector2(12, -2), at, at + Vector2(16, 2),
				Vector2(0, 1.5), Color("e3b27e9d"))
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), tris, p, c)


static func lens_lift(canvas: Node2D, lens_center: Vector2, pulley: Vector2,
	counterweight_center: Vector2, locked: bool, tension: float,
	weight_diameter: float = 54.0) -> void:
	# Guías detrás de la lente y contrapeso fijadas al techo; nunca una
	# barra flotante. La cuerda recorre cada polea hasta su anilla real.
	var turn := Vector2(counterweight_center.x, pulley.y)
	var cap := Rect2(Vector2(minf(pulley.x, turn.x) - 25.0, pulley.y - 30),
		Vector2(absf(turn.x - pulley.x) + 50, 20))
	stone(canvas, cap, Color("b08c78"), 0.33)
	# El carril permanece anclado, no se alarga con la lente.
	# La altura de este bastidor cubre el recorrido de la cámara;
	# las juntas del metal se repiten con su grano a escala fija.
	var rail := Rect2(pulley + Vector2(-13, 4), Vector2(26.0, 400.0))
	_bronze_rail(canvas, rail, Color("8f736b"))
	stone(canvas, Rect2(rail.end - Vector2(38.0, 10.0), Vector2(50.0, 15.0)), Color("9b7a70"), 0.41)
	var brace := Rect2(lens_center - Vector2(27, 11), Vector2(54, 25))
	stone(canvas, brace, Color("be997c"), 0.42)
	ART.prop(canvas, ART.PULLEY, pulley, 46)
	ART.prop(canvas, ART.PULLEY, turn, 42)
	_rope(canvas, PackedVector2Array([lens_center + Vector2(0, -10), pulley,
		turn, counterweight_center + Vector2(0, -weight_diameter * (24.0 / 54.0))]), 5.5)
	ART.prop(canvas, ART.WEIGHT, counterweight_center, weight_diameter,
		Color("f3d9aa") if locked else Color("c1a08a"))
	var buckle := lens_center + Vector2(31, 0)
	ART.prop(canvas, ART.LOCK if locked else ART.GEAR, buckle, 28.0,
		GOLD if locked else Color("b99c73"))
	if locked:
		_check(canvas, buckle + Vector2(12, 12), 7.0)
	if tension > 0.02 and not locked:
		canvas.draw_arc(counterweight_center, weight_diameter * (29.0 / 54.0), PI*0.1, PI*0.9, 20,
			Color(GOLD, clampf(tension, 0.2, 1.0)), 2.7, true)


static func niche(canvas: Node2D, rect: Rect2, variant: int = 0) -> void:
	# La repisa de rescate es real; el nicho es una concavidad tallada
	# DE FONDO, no un segundo techo/transición de colisión.
	var x := rect.position.x
	var w := rect.size.x
	var y := rect.position.y
	var h := 105.0 + mini(variant, 2) * 13.0
	var arch := PackedVector2Array([Vector2(x, y), Vector2(x, y-h+30),
		Vector2(x+10, y-h+13), Vector2(x+w*0.30, y-h), Vector2(x+w*0.70, y-h),
		Vector2(x+w-10, y-h+13), Vector2(x+w, y-h+30), Vector2(x+w,y)])
	var inner := arch.duplicate()
	for i in inner.size():
		if i in [0,1,2,3]:
			inner[i].x += 7.0
		else:
			inner[i].x -= 7.0
		if i not in [0,inner.size()-1]:
			inner[i].y += 9.0
	ART.sandstone(canvas, arch, Rect2(x, y-h, w, h), 0.44, Color("91726b"), Color("624f59"))
	# Interior de piedra original en sombra, no una pantalla violeta
	# plana. El hueco recorta la textura y mantiene sus hiladas.
	var relief := _texture(canvas, RELIEF_PATH, &"_ruins_relief")
	ART._textured(canvas, inner, _bounds(inner), relief, Rect2(220, 702, 142, 122),
		Color("775c63"), Color("493542"))
	# Guía de refugio tallada y discreta: la propia repisa se pinta desde
	# sus coordenadas reales, no los bordes de la concavidad.
	stone(canvas, rect, Color("c69d80"), 0.23)
	canvas.draw_line(rect.position, Vector2(rect.end.x, rect.position.y),
		Color("e4c39f"), 2.1, true)


static func gate(canvas: Node2D, rect: Rect2, open_progress: float,
	symbol: int, lit: bool) -> void:
	# Hoja que asciende sobre guía, el material no se aplasta. Dibujar
	# sólo la porción visible de la misma hilada dentro del vano.
	var progress := clampf(open_progress, 0.0, 1.0)
	var lintel := Rect2(rect.position - Vector2(9, 16), Vector2(rect.size.x + 18.0, 15.0))
	stone(canvas, lintel, Color("c9a688"), 0.29)
	for side: int in [-1, 1]:
		var edge_x := rect.position.x - 5.0 if side < 0 else rect.end.x + 1.0
		var guide := Rect2(edge_x, rect.position.y, 5.0, rect.size.y)
		_bronze_rail(canvas, guide, Color("877064"))
	door_leaf(canvas, rect, progress, symbol, lit)


static func door_leaf(canvas: Node2D, rect: Rect2, open_progress: float,
	symbol: int, lit: bool, seal_from_bottom: float = -1.0) -> void:
	var progress := clampf(open_progress,0.0,1.0)
	var dy := -rect.size.y * progress
	var depth := rect.size.y * (1.0 - progress)
	if depth < 1.0:
		ART.prop(canvas, ART.LOCK, rect.position + Vector2(rect.size.x * 0.5,-8.0), 34, Color("f5e4bd"))
		_check(canvas, rect.position + Vector2(rect.size.x * 0.5,-8.0), 8)
		return
	# Todas las hiladas, incluso la puerta histórica de 1280 px, usan
	# una sola malla raster y la misma proporción de junta. La hoja
	# se desplaza, no se deforma; UV recortados al entrar en dintel.
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var uv := PackedVector2Array()
	var texture := ART.TERRAIN
	var texture_size := texture.get_size()
	var tex_cell := texture_size / Vector2(2,3)
	var row_height := 38.0 if rect.size.y < 540.0 else 52.0
	for i in ceili(rect.size.y / row_height):
		var full := Rect2(rect.position + Vector2(0, i * row_height + dy),
			Vector2(rect.size.x, minf(row_height - 1.0, rect.size.y - i * row_height)))
		var cropped := full.intersection(rect)
		if cropped.size.y <= 1.0:
			continue
		var face := PackedVector2Array([cropped.position,Vector2(cropped.end.x,cropped.position.y),
			cropped.end,Vector2(cropped.position.x,cropped.end.y)])
		var tint := Color("d4b28e") if (i % 2 == 0) else Color("c09c80")
		_quad(points,colors,indices,face,PackedColorArray([tint.lightened(0.10),tint,tint.darkened(0.18),tint.darkened(0.10)]))
		var tex_rect := Rect2(tex_cell.x * (0.16 + fmod(i * 0.17, 0.52)),
			tex_cell.y * 0.22, tex_cell.x * 0.18, tex_cell.y * 0.66)
		var cut := (cropped.position.y - full.position.y) / full.size.y
		var fraction := cropped.size.y / full.size.y
		tex_rect.position.y += cut * tex_rect.size.y
		tex_rect.size.y *= fraction
		uv.append_array(PackedVector2Array([tex_rect.position/texture_size,
			Vector2(tex_rect.end.x,tex_rect.position.y)/texture_size,tex_rect.end/texture_size,
			Vector2(tex_rect.position.x,tex_rect.end.y)/texture_size]))
	if not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,points,colors,
			uv,PackedInt32Array(),PackedFloat32Array(),texture.get_rid())
	if depth > 49.0:
		var y := maxf(25.0, depth * 0.5) if seal_from_bottom < 0.0 else maxf(25.0, depth-seal_from_bottom)
		var seal := rect.position + Vector2(rect.size.x * 0.5, y)
		ART.prop(canvas, ART.LOCK, seal, minf(51.0, rect.size.x * 1.15), GOLD if lit else Color("b99c79"))
		_draw_symbol(canvas, seal, symbol, 8.0, lit)
	canvas.draw_line(Vector2(rect.position.x, rect.position.y + depth),
		Vector2(rect.end.x, rect.position.y + depth), Color("e5bd93"), 2.0, true)


static func stone(canvas: Node2D, rect: Rect2, tint: Color, grain: float = 0.34) -> void:
	if rect.size.x < 1.0 or rect.size.y < 1.0:
		return
	stone_batch(canvas, [[rect,tint,grain]])


static func stone_batch(canvas: Node2D, entries: Array) -> void:
	# Los muros/andamios estáticos comparten una sola malla de textura,
	# con el mismo bisel y modelado que stone(). Formato [rect,tint,grain].
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var uv := PackedVector2Array()
	var texture := ART.TERRAIN
	var tex_size := texture.get_size()
	var tex_scale := tex_size / Vector2(1024,288)
	for entry in entries:
		var whole: Rect2 = entry[0]
		var tint: Color = entry[1]
		var grain := clampf(float(entry[2]),0.0,0.75)
		if whole.size.x < 1.0 or whole.size.y < 1.0:
			continue
		# Una cornisa larga se lee como hilada de sillares, no corteza
		# estirada. Cada recorte mantiene proporción y costura cerrada.
		var pieces := maxi(1,ceili(whole.size.x / maxf(34.0,whole.size.y*1.82)))
		for piece in pieces:
			var width := whole.size.x / float(pieces)
			var rect := Rect2(whole.position+Vector2(piece*width,0),Vector2(width,whole.size.y))
			var upper := tint.lightened(0.16) if entry.size() < 4 else tint
			var lower: Color = tint.darkened(0.23) if entry.size() < 4 else entry[3]
			if piece % 2:
				upper = upper.darkened(0.045)
				lower = lower.darkened(0.045)
			var a := rect.position
			var b := rect.end
			var chip := minf(5.0,minf(rect.size.x,rect.size.y)*0.22) if entry.size() < 4 				else minf(minf(5.0,rect.size.x*0.17),rect.size.y*0.37)
			var lc := chip if piece == 0 else 0.0
			var rc := chip if piece == pieces-1 else 0.0
			var face := PackedVector2Array([a+Vector2(lc,0),Vector2(b.x-rc,a.y),
				Vector2(b.x,a.y+rc),b-Vector2(0,rc),b-Vector2(rc,0),
				Vector2(a.x+lc,b.y),Vector2(a.x,b.y-lc),a+Vector2(0,lc)])
			# Las esquinas internas (lc/rc=0) repiten vértice; limpiar
			# antes de triangular para no producir error de render.
			var clean := PackedVector2Array()
			for p in face:
				if clean.is_empty() or not p.is_equal_approx(clean[-1]):
					clean.append(p)
			if clean.size()>3 and clean[0].is_equal_approx(clean[-1]):
				clean.resize(clean.size()-1)
			var local_tris := Geometry2D.triangulate_polygon(clean)
			if local_tris.is_empty():
				continue
			var base := points.size()
			var sample: Rect2 = STONE_EDGES.PLAIN[posmod(floori((grain+piece*0.19) * 97.0),STONE_EDGES.PLAIN.size())]
			var source := Rect2(sample.position*tex_scale,sample.size*tex_scale)
			var fit := minf(source.size.x/rect.size.x,source.size.y/rect.size.y)
			var crop_size := rect.size*fit
			var crop := Rect2(source.get_center()-crop_size*0.5,crop_size)
			for p in clean:
				var ratio := ((p-rect.position)/rect.size).clamp(Vector2.ZERO,Vector2.ONE)
				points.append(p)
				uv.append((crop.position+ratio*crop.size)/tex_size)
				var paint := upper.lerp(lower,ratio.y)
				var side := lerpf(1.09,0.91,ratio.x)
				colors.append(Color(paint.r*side,paint.g*side,paint.b*side,paint.a))
			for i in local_tris:
				indices.append(base+i)
	if not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,points,colors,
			uv,PackedInt32Array(),PackedFloat32Array(),texture.get_rid())


static func _bronze_rail(canvas: Node2D, rect: Rect2, tint: Color) -> void:
	if rect.size.x < 1.0 or rect.size.y < 1.0:
		return
	var texture := ART.ATLAS
	var cell := ART.cell(ART.BRONZE)
	var source := Rect2(cell.position + Vector2(cell.size.x * 0.42,cell.size.y * 0.08),
		Vector2(cell.size.x * 0.14,cell.size.y * 0.81))
	var scale_factor := rect.size.x / source.size.x
	var tile_h := source.size.y * scale_factor
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var uv := PackedVector2Array()
	var y := rect.position.y
	while y < rect.end.y - 0.05:
		var step := minf(tile_h, rect.end.y-y)
		var a := Vector2(rect.position.x,y)
		var b := Vector2(rect.end.x,y+step)
		_quad(points,colors,indices,PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]),
			PackedColorArray([tint.lightened(0.12),tint,tint,tint.lightened(0.12)]))
		var v1 := source.position.y + step / scale_factor
		var tex_size := texture.get_size()
		uv.append_array(PackedVector2Array([source.position/tex_size,
			Vector2(source.end.x,source.position.y)/tex_size,Vector2(source.end.x,v1)/tex_size,
			Vector2(source.position.x,v1)/tex_size]))
		y += step
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,points,colors,
		uv,PackedInt32Array(),PackedFloat32Array(),texture.get_rid())


static func _pedestal(canvas: Node2D, pivot: Vector2, foot: Vector2, variant: int) -> void:
	var height := maxf(5.0, foot.y - pivot.y)
	var shaft := PackedVector2Array([pivot + Vector2(-8, 0), pivot + Vector2(8, 0),
		foot + Vector2(18, 0), foot + Vector2(-18, 0)])
	ART.sandstone(canvas, shaft, Rect2(pivot - Vector2(18, 0), Vector2(36, height)),
		0.19 + variant * 0.12, Color("e1b890"), Color("876264"))
	stone(canvas, Rect2(foot - Vector2(22, 11), Vector2(44, 11)), Color("cfb08b"), 0.42)


static func symbol_outline(at: Vector2, symbol: int, radius: float) -> PackedVector2Array:
	var count := 24 if symbol == 0 else (3 if symbol == 1 else 4)
	var mark := PackedVector2Array()
	var r := radius * (0.82 if symbol == 0 else 1.0)
	for i in range(count + 1):
		mark.append(at + Vector2.UP.rotated(TAU * float(i) / float(count)) * r)
	return mark


static func _draw_symbol(canvas: CanvasItem, at: Vector2, symbol: int, radius: float, lit: bool) -> void:
	# Círculo solar, triángulo o rombo: misma marca de forma en los dos
	# extremos; borde oscuro y grabado claro incluso sin distinguir colores.
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var mark := symbol_outline(at, symbol, radius)
	_ellipse(points, colors, indices, at, Vector2(radius + 3.3, radius + 3.3),
		Color("33233cc4"), 24)
	_stroke(points, colors, indices, mark, 4.4, INK)
	_stroke(points, colors, indices, mark, 2.4,
		Color("fff4c9") if lit else Color("d3ddd8"))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors)


static func _check(canvas: CanvasItem, at: Vector2, r: float) -> void:
	var path := PackedVector2Array([at + Vector2(-0.74, 0.03) * r,
		at + Vector2(-0.15, 0.61) * r, at + Vector2(0.79, -0.62) * r])
	canvas.draw_polyline(path, INK, 5.0, true)
	canvas.draw_polyline(path, Color("fff1bd"), 2.8, true)


static func _rope(canvas: CanvasItem, path: PackedVector2Array, width: float) -> void:
	# Cuerda en un único comando, volumen y trenza sin rayas espurias.
	var p := PackedVector2Array()
	var c := PackedColorArray()
	var tris := PackedInt32Array()
	_stroke(p,c,tris,path,width+2.0,Color("4c3738"))
	_stroke(p,c,tris,path,width,Color("d9b67f"))
	for i in range(1, path.size()):
		var delta := path[i] - path[i-1]
		var normal := delta.normalized().orthogonal() * width * 0.40
		for j in range(1, mini(18, floori(delta.length()/12.0))):
			var at := path[i-1] + delta.normalized() * (j * 12.0)
			_stroke(p,c,tris,PackedVector2Array([at - normal, at+normal+delta.normalized()*1.7]),1.2,Color("80604a9c"))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), tris, p, c)


static func _bounds(points: PackedVector2Array) -> Rect2:
	var rect := Rect2(points[0], Vector2.ZERO)
	for point in points:
		rect = rect.expand(point)
	return rect


static func _quad(points: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array,
	face: PackedVector2Array, tint: PackedColorArray) -> void:
	var base := points.size()
	points.append_array(face)
	colors.append_array(tint)
	indices.append_array(PackedInt32Array([base,base+1,base+2,base,base+2,base+3]))


static func _lobe(points: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array,
	a: Vector2, center: Vector2, b: Vector2, normal: Vector2, tint: Color) -> void:
	var base := points.size()
	points.append_array(PackedVector2Array([a,center-normal,b,center+normal]))
	colors.append_array(PackedColorArray([Color(tint,0.0),tint,Color(tint,0.0),tint]))
	indices.append_array(PackedInt32Array([base,base+1,base+3,base+1,base+2,base+3]))


static func _stroke(points: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array,
	path: PackedVector2Array, width: float, tint: Color) -> void:
	if path.size() < 2:
		return
	var base := points.size()
	var radius := width * 0.5
	for i in path.size():
		var a := path[i] - path[maxi(0,i-1)]
		var b := path[mini(i+1,path.size()-1)] - path[i]
		var normal := (a.normalized() + b.normalized()).normalized().orthogonal()
		for offset: float in [-radius-0.65,-radius,radius,radius+0.65]:
			points.append(path[i] + normal*offset)
			colors.append(Color(tint,0.0) if absf(offset)>radius+0.1 else tint)
		if i > 0:
			var k := base+(i-1)*4
			for c in range(3):
				var v := k+c
				indices.append_array(PackedInt32Array([v,v+1,v+5,v,v+5,v+4]))


static func _ellipse(points: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array,
	center: Vector2, axis: Vector2, tint: Color, segments: int) -> void:
	var base := points.size()
	points.append(center)
	colors.append(tint)
	for i in range(segments + 1):
		var n := Vector2.from_angle(TAU * i / segments)
		points.append(center+n*axis)
		colors.append(tint)
		points.append(center+n*(axis+Vector2.ONE*0.6))
		colors.append(Color(tint,0))
		if i > 0:
			var v := base+i*2-1
			indices.append_array(PackedInt32Array([base,v,v+2,v,v+1,v+3,v,v+3,v+2]))


static func _texture(canvas: CanvasItem, path: String, slot: StringName) -> Texture2D:
	# El raster de espejo se carga únicamente en una sala de Ruinas;
	# metadato de instancia compartido por caché, liberado al salir.
	if not canvas.has_meta(slot):
		canvas.set_meta(slot, load(path))
	return canvas.get_meta(slot, null) as Texture2D
