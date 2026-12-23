extends RefCounted
## Relieve de la Costa 0.45: malla retenida a partir del mismo polígono
## que usa la colisión, con materiales originales y sombreado del canto
## íntegramente interior. Sin relojes, procesado ni colisiones propias.

const SURFACE := preload("res://game/features/levels/coral/coral_relief_surface.gdshader")
const ROCK := preload("res://game/assets/textures/environments/costa_de_coral/penasco_v002.webp")
const CORAL := preload("res://game/assets/textures/environments/costa_de_coral/repisa_v002.webp")
const SAND := preload("res://game/assets/textures/environments/costa_de_coral/estratos_v002.webp")
const TIMBER := preload("res://game/assets/textures/environments/campaign/mechanism_material_v001.webp")
const PONTOON := preload("res://game/assets/textures/environments/costa_de_coral/barca_v002.webp")
const MOORING := preload("res://game/assets/textures/environments/costa_de_coral/ancla_v002.webp")
const KINDS := {&"rock": 0, &"coral": 1, &"wood": 2, &"sand": 3}
static var _shared_materials: Dictionary = {}


static func make(points: PackedVector2Array, material: StringName, phase: int, dry_join:=Vector2.ZERO, dry_cap:=false) -> Node2D:
	var result := Node2D.new()
	result.name = "PaintedRelief"
	result.set_meta(&"relief_outline", points.duplicate())
	result.set_meta(&"relief_material", material)
	result.set_meta(&"relief_phase", phase)
	var clean := _without_duplicate_ends(points)
	var indices := Geometry2D.triangulate_polygon(clean)
	if clean.size() < 3 or indices.is_empty():
		push_error("Coral: polígono inválido de relieve, no se puede pintar el contorno físico.")
		return result
	var kind := int(KINDS.get(material, 0))
	var grain_angle := _long_edge_angle(clean) if kind == 2 else 0.0
	var uv := PackedVector2Array()
	for p in clean:
		uv.append(p.rotated(-grain_angle))
	var face := MeshInstance2D.new()
	face.name = "SurfaceRaster"
	face.mesh = _mesh(clean, indices, uv, PackedColorArray())
	face.material = _face_material(kind, clampi(phase, 1, 3))
	if dry_join.y>dry_join.x:
		var mixed := face.material.duplicate() as ShaderMaterial
		mixed.set_shader_parameter(&"dry_bank_join",true)
		mixed.set_shader_parameter(&"dry_bank_cap",dry_cap)
		mixed.set_shader_parameter(&"dry_bank_bounds",dry_join)
		mixed.set_shader_parameter(&"bank_sediment",SAND)
		face.material=mixed
	result.add_child(face)
	# Segundo (y último) lote de triángulos: luces/oclusiones de canto
	# recortadas por la geología real. No hay una línea exterior que
	# convierta decoración no sólida en un falso apoyo.
	var bevel := _beveled_edges(clean, kind,dry_join.y>dry_join.x)
	if bevel != null:
		result.add_child(bevel)
	return result


## Segundo plano, nunca un collider adicional. Las repisas están apoyadas
## en un arco/pilar de fondo que llega al lecho; los muelles emergidos
## descansan sobre un casco de madera con amarra dorsal. El contraste y
## el Z son deliberadamente distintos del borde que Diego puede pisar.
static func make_support(points: PackedVector2Array, floor_y_left: float, floor_y_right: float, kind: StringName, phase: int) -> Node2D:
	var result := Node2D.new()
	result.name = "ReliefRearSupport"
	result.z_index = -4
	result.set_meta(&"relief_backdrop_only", true)
	result.set_meta(&"relief_support_kind", kind)
	if points.size() < 3:
		return result
	var min_x := INF
	var max_x := -INF
	for point in points:
		min_x = minf(min_x, point.x)
		max_x = maxf(max_x, point.x)
	var width := max_x-min_x
	if width < 24.0:
		return result
	var left_x := min_x + width * 0.17
	var right_x := max_x - width * 0.17
	var left_top := _bottom_at(points,left_x) - 7.0
	var right_top := _bottom_at(points,right_x) - 7.0
	if kind == &"float":
		var center := Vector2((min_x+max_x)*0.5, (left_top+right_top)*0.5)
		var pontoon := Sprite2D.new()
		pontoon.name = "WetTimberPontoon"
		pontoon.texture = PONTOON
		var ratio := width * 0.98 / PONTOON.get_width()
		pontoon.scale = Vector2.ONE * ratio
		pontoon.rotation = Vector2(right_x-left_x,right_top-left_top).angle()
		pontoon.position = center + Vector2(0, PONTOON.get_height()*ratio*0.28)
		pontoon.modulate = Color(0.59,0.73,0.70,0.90)
		result.add_child(pontoon)
		var anchor := Sprite2D.new()
		anchor.name = "RearMooring"
		anchor.texture = MOORING
		var anchor_height := clampf(width*0.26, 62.0, 105.0)
		anchor.scale = Vector2.ONE * anchor_height/MOORING.get_height()
		# La cuerda del recurso cuelga desde el intradós del tablón;
		# ancla y amarra están más lejos, nunca en el corredor físico.
		anchor.position = Vector2(left_x, left_top + anchor_height*0.39)
		anchor.modulate = Color(0.33,0.59,0.66,0.66)
		anchor.z_index = -1
		result.add_child(anchor)
		return result
	if kind != &"rear_arch" or not is_finite(floor_y_left) or not is_finite(floor_y_right):
		return result
	# Los dos pilares ensanchan el pie y se unen en un intradós curvo.
	# Se dibujan en una única forma cóncava, sin fingir una pared en el
	# plano de tránsito; el hueco central conserva la lectura del paso.
	var left_depth := maxf(32.0, floor_y_left-left_top)
	var right_depth := maxf(32.0, floor_y_right-right_top)
	var pier := clampf(width*0.18, 30.0, 76.0)
	var middle_x := (left_x+right_x)*0.5
	var crown := (left_top+right_top)*0.5 + 13.0
	var arch := PackedVector2Array([
		Vector2(left_x-pier*0.26,left_top),
		Vector2(right_x+pier*0.26,right_top),
		Vector2(right_x+pier*0.18,right_top+right_depth*0.40),
		Vector2(max_x+7.0,floor_y_right+14.0),
		Vector2(right_x-pier*0.58,floor_y_right+14.0),
		Vector2(right_x-pier*0.62,right_top+right_depth*0.57),
		Vector2(lerpf(middle_x,right_x,0.57),crown+right_depth*0.17),
		Vector2(lerpf(middle_x,right_x,0.28),crown+right_depth*0.055),
		Vector2(middle_x,crown),
		Vector2(lerpf(middle_x,left_x,0.28),crown+left_depth*0.055),
		Vector2(lerpf(middle_x,left_x,0.57),crown+left_depth*0.17),
		Vector2(left_x+pier*0.62,left_top+left_depth*0.57),
		Vector2(left_x+pier*0.58,floor_y_left+14.0),
		Vector2(min_x-7.0,floor_y_left+14.0),
		Vector2(left_x-pier*0.18,left_top+left_depth*0.40),
	])
	# El lecho puede subir en el tramo; evitar una forma que se dobla
	# sobre sí misma si el perfil cambia en el punto de contacto.
	if Geometry2D.triangulate_polygon(arch).is_empty():
		return result
	var rock := make(arch,&"rock",phase)
	rock.name = "RecessedLimestoneArch"
	rock.modulate = Color(0.32,0.58,0.65,0.64) if phase < 3 else Color(0.27,0.49,0.63,0.60)
	result.add_child(rock)
	result.set_meta(&"relief_arch_polygon", arch)
	return result


static func _bottom_at(points: PackedVector2Array, x: float) -> float:
	var y := -INF
	for i in points.size():
		var a := points[i]
		var b := points[(i+1)%points.size()]
		if x < minf(a.x,b.x) or x > maxf(a.x,b.x):
			continue
		if absf(a.x-b.x) < 0.001:
			y = maxf(y,maxf(a.y,b.y))
		else:
			y = maxf(y,lerpf(a.y,b.y,clampf(inverse_lerp(a.x,b.x,x),0.0,1.0)))
	return y


static func _without_duplicate_ends(points: PackedVector2Array) -> PackedVector2Array:
	var clean := PackedVector2Array()
	for p in points:
		if clean.is_empty() or p.distance_squared_to(clean[-1]) > 0.000001:
			clean.append(p)
	if clean.size() > 1 and clean[0].distance_squared_to(clean[-1]) <= 0.000001:
		clean.remove_at(clean.size() - 1)
	return clean


static func _long_edge_angle(points: PackedVector2Array) -> float:
	var longest := Vector2.RIGHT
	for i in points.size():
		var edge := points[(i + 1) % points.size()] - points[i]
		if edge.length_squared() > longest.length_squared():
			longest = edge
	# Una misma tabla en sentido inverso usa la misma dirección de veta.
	if longest.x < 0.0 or (is_zero_approx(longest.x) and longest.y < 0.0):
		longest = -longest
	return longest.angle()


static func _mesh(vertices: PackedVector2Array, indices: PackedInt32Array, uv: PackedVector2Array, colors: PackedColorArray) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	if not uv.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = uv
	if not colors.is_empty():
		arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return mesh


static func _face_material(kind: int, phase: int) -> ShaderMaterial:
	var key := Vector2i(kind, phase)
	if _shared_materials.has(key):
		return _shared_materials[key]
	var source: Texture2D = ROCK
	var crop := Vector4(150, 75, 725, 150)
	match kind:
		1:
			source = CORAL
			# 100% de la muestra tiene alfa >= 243, sin halo exterior.
			crop = Vector4(55, 40, 330, 92)
		2:
			source = TIMBER
			# Celda inferior izquierda del atlas original 0.45: madera,
			# margen de ocho texeles respecto a las otras familias.
			crop = Vector4(8, 264, 240, 240)
		3:
			source = SAND
			crop = Vector4(8, 8, 1102, 521)
	var shader_material := ShaderMaterial.new()
	shader_material.shader = SURFACE
	shader_material.set_shader_parameter(&"face_texture", source)
	shader_material.set_shader_parameter(&"atlas_size", source.get_size())
	shader_material.set_shader_parameter(&"crop_px", crop)
	shader_material.set_shader_parameter(&"material_kind", kind)
	shader_material.set_shader_parameter(&"chapter", phase)
	_shared_materials[key] = shader_material
	return shader_material


static func _edge_style(inward: Vector2, kind: int) -> Array:
	# Las caras arriba/izquierda reciben luz; la parte baja del arco
	# queda en oclusión. Se trata de volumen del raster, no de un reborde
	# fosforescente ni una silueta ajena a la forma física.
	var lit := inward.dot(Vector2(0.42, 0.91))
	var warm := Color("e5d7a8")
	if kind == 0:
		warm = Color("c4d1ad")
	elif kind == 1:
		warm = Color("e9cfb0")
	elif kind == 2:
		warm = Color("d0a26a")
	var shadow := Color("183e45") if kind != 2 else Color("292f2d")
	if lit > 0.20:
		return [warm, lerpf(0.12, 0.42, lit), 7.0 if kind == 2 else 12.0]
	return [shadow, lerpf(0.22, 0.54, clampf(-lit, 0.0, 1.0)), 9.0 if kind == 2 else 19.0]


static func _beveled_edges(outline: PackedVector2Array, kind: int, dry_join:=false) -> MeshInstance2D:
	var area_twice := 0.0
	for i in outline.size():
		area_twice += outline[i].cross(outline[(i + 1) % outline.size()])
	var orientation := 1.0 if area_twice >= 0.0 else -1.0
	var left:=INF
	var right:=-INF
	if dry_join:
		for p in outline:
			left=minf(left,p.x)
			right=maxf(right,p.x)
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var edge := b - a
		if edge.length_squared() < 0.1:
			continue
		var inward := Vector2(-edge.y, edge.x).normalized() * orientation
		var style := _edge_style(inward, kind)
		var ink: Color = style[0]
		var density: float = style[1]
		var width: float = style[2]
		# En un ángulo cóncavo, un bisel ingenuo sobresaldría. Clipper
		# devuelve únicamente los trozos del canto dentro del collidor.
		var band := PackedVector2Array([a, b, b + inward * width, a + inward * width])
		for clipped in Geometry2D.intersect_polygons(outline, band):
			var triangles := Geometry2D.triangulate_polygon(clipped)
			if triangles.is_empty():
				continue
			var first := vertices.size()
			for p in clipped:
				vertices.append(p)
				var falloff := 1.0 - clampf((p - a).dot(inward) / width, 0.0, 1.0)
				var seam_alpha:=smoothstep(0.0,100.0,minf(p.x-left,right-p.x)) if dry_join else 1.0
				colors.append(Color(ink, density * falloff * falloff * seam_alpha))
			for index in triangles:
				indices.append(first + index)
	if indices.is_empty():
		return null
	var result := MeshInstance2D.new()
	result.name = "RecessedEdgeLighting"
	result.mesh = _mesh(vertices, indices, PackedVector2Array(), colors)
	return result
