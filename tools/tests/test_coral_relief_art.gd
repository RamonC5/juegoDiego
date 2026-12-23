extends SceneTree
## Contrato de malla y láminas de materiales, no recorrido de una fase.
## CORAL_RELIEF_ART_CAPTURE=/ruta en GL real guarda 3 láminas y sus
## contornos físicos superpuestos, sin añadir líneas al juego final.
const ART := preload("res://game/features/levels/coral/coral_relief_art.gd")
const BACKDROP := preload("res://game/assets/textures/environments/costa_de_coral/abismo_v002.webp")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", message])


func _fixtures(phase: int) -> Array:
	match phase:
		1:
			return [
				[&"sand", PackedVector2Array([Vector2(20,605),Vector2(150,605),Vector2(285,642),Vector2(385,706),Vector2(495,785),Vector2(585,820),Vector2(585,1180),Vector2(20,1180)])],
				[&"coral", PackedVector2Array([Vector2(575,907),Vector2(635,865),Vector2(735,765),Vector2(830,747),Vector2(930,806),Vector2(1005,856),Vector2(1100,870),Vector2(1100,1180),Vector2(575,1180)])],
				[&"rock", PackedVector2Array([Vector2(565,668),Vector2(655,635),Vector2(787,643),Vector2(863,681),Vector2(935,666),Vector2(964,710),Vector2(855,734),Vector2(771,704),Vector2(675,709),Vector2(585,735)])],
			]
		2:
			return [
				[&"wood", PackedVector2Array([Vector2(80,605),Vector2(400,605),Vector2(400,642),Vector2(88,642)])],
				[&"wood", PackedVector2Array([Vector2(470,710),Vector2(810,865),Vector2(794,901),Vector2(455,748)])],
				[&"wood", PackedVector2Array([Vector2(795,866),Vector2(820,880),Vector2(725,1087),Vector2(692,1075)])],
				[&"rock", PackedVector2Array([Vector2(620,1078),Vector2(680,1058),Vector2(741,1068),Vector2(830,1000),Vector2(925,1015),Vector2(1010,965),Vector2(1180,965),Vector2(1180,1180),Vector2(620,1180)])],
				[&"coral", PackedVector2Array([Vector2(100,1030),Vector2(213,940),Vector2(309,918),Vector2(430,966),Vector2(470,1060),Vector2(470,1180),Vector2(100,1180)])],
			]
		_:
			# Polígono invertido y cóncavo: techo con intradós y fosa con
			# terrazas, no sólo muestras rectangulares convexas.
			return [
				[&"rock", PackedVector2Array([Vector2(15,1180),Vector2(600,1180),Vector2(600,1110),Vector2(510,1060),Vector2(467,990),Vector2(390,967),Vector2(340,880),Vector2(236,810),Vector2(163,805),Vector2(105,748),Vector2(15,748)])],
				[&"coral", PackedVector2Array([Vector2(600,1110),Vector2(713,1090),Vector2(807,991),Vector2(930,972),Vector2(1008,848),Vector2(1110,819),Vector2(1220,690),Vector2(1260,690),Vector2(1260,1180),Vector2(600,1180)])],
				[&"rock", PackedVector2Array([Vector2(315,580),Vector2(600,580),Vector2(624,666),Vector2(560,735),Vector2(490,700),Vector2(450,655),Vector2(315,640)])],
			]


func _area(poly: PackedVector2Array) -> float:
	var result := 0.0
	for i in poly.size():
		result += poly[i].cross(poly[(i + 1) % poly.size()])
	return absf(result) * 0.5


func _edge_distance(p: Vector2, poly: PackedVector2Array) -> float:
	var distance := INF
	for i in poly.size():
		distance = minf(distance, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])))
	return distance


func _inspect(node: Node2D, points: PackedVector2Array, label: String) -> void:
	var surface := node.get_node_or_null("SurfaceRaster") as MeshInstance2D
	if surface == null:
		_check(false,label + " no hay malla visible")
		return
	var arrays := surface.mesh.surface_get_arrays(0)
	var vertices: PackedVector2Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	_check(vertices == points and node.get_meta(&"relief_outline") == points,
		label + " mismos puntos que perfil físico, sin desplazamiento")
	var total := 0.0
	for i in range(0,indices.size(),3):
		var a := vertices[indices[i]]
		var b := vertices[indices[i+1]]
		var c := vertices[indices[i+2]]
		total += absf((b-a).cross(c-a)) * 0.5
	_check(absf(total-_area(points)) < 0.1, label + " área exacta triangulada sin huecos ni sobrecobertura")
	var metric := true
	for i in vertices.size():
		var j := (i+1)%vertices.size()
		metric = metric and absf(uv[i].distance_to(uv[j])-vertices[i].distance_to(vertices[j])) < 0.001
	_check(metric,label + " UV conserva métrica 1:1, incluso en madera diagonal")
	var bevel := node.get_node_or_null("RecessedEdgeLighting") as MeshInstance2D
	var clipped := bevel != null
	if clipped:
		var shade_vertices: PackedVector2Array = bevel.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for p in shade_vertices:
			clipped = clipped and (Geometry2D.is_point_in_polygon(p,points) or _edge_distance(p,points) <= 0.03)
	_check(clipped,label + " bisel interior, sin falsas plataformas por fuera")
	_check(node.get_child_count() == 2 and not node.is_processing() and not node.is_physics_processing(),
		label + " dos mallas retenidas sin trabajo de cuadro")


func _no_collision(node: Node) -> bool:
	if node is CollisionObject2D or node is CollisionShape2D or node is CollisionPolygon2D:
		return false
	for child in node.get_children():
		if not _no_collision(child):
			return false
	return true


func _inspect_support(node: Node2D, support: StringName, floor_left: float, floor_right: float, label: String) -> void:
	_check(node.z_index < 0 and bool(node.get_meta(&"relief_backdrop_only", false)) and _no_collision(node),
		label + " soporte de segundo plano, no obstáculo invisible")
	if support == &"float":
		var boat := node.get_node_or_null("WetTimberPontoon") as Sprite2D
		var anchor := node.get_node_or_null("RearMooring") as Sprite2D
		_check(boat != null and anchor != null and is_equal_approx(boat.scale.x,boat.scale.y)
			and is_equal_approx(anchor.scale.x,anchor.scale.y),label + " casco y ancla originales, escala uniforme")
	else:
		var arch: PackedVector2Array = node.get_meta(&"relief_arch_polygon",PackedVector2Array())
		var left_reaches := false
		var right_reaches := false
		for i in arch.size():
			left_reaches = left_reaches or absf(arch[i].y-(floor_left+14.0)) < 0.1
			right_reaches = right_reaches or absf(arch[i].y-(floor_right+14.0)) < 0.1
		_check(arch.size() >= 12 and left_reaches and right_reaches and not Geometry2D.triangulate_polygon(arch).is_empty(),
			label + " intradós cóncavo continuo y dos pies anclados al lecho")


func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var capture_dir := OS.get_environment("CORAL_RELIEF_ART_CAPTURE")
	var capture := not capture_dir.is_empty() and DisplayServer.get_name() != "headless"
	if capture:
		DirAccess.make_dir_recursive_absolute(capture_dir)
	for phase in [1,2,3]:
		var sheet := Node2D.new()
		root.add_child(sheet)
		var background := Sprite2D.new()
		background.texture = BACKDROP
		background.position = Vector2(640,880)
		background.z_index = -5
		sheet.add_child(background)
		var camera := Camera2D.new()
		camera.position = background.position
		sheet.add_child(camera)
		camera.make_current()
		var contours: Array[Line2D] = []
		var shared: Dictionary = {}
		var fixture_index := 0
		for fixture in _fixtures(phase):
			var points: PackedVector2Array = fixture[1]
			var kind: StringName = fixture[0]
			var node := ART.make(points,kind,phase)
			sheet.add_child(node)
			_inspect(node,points,"2-%d %s" % [phase,kind])
			var material: Material = node.get_node("SurfaceRaster").material
			if shared.has(kind):
				_check(shared[kind] == material,"2-%d %s comparte material, no recrea uniformes" % [phase,kind])
			shared[kind] = material
			if (phase == 1 and fixture_index == 2) or (phase == 2 and fixture_index == 0) or (phase == 3 and fixture_index == 2):
				var support_kind := &"float" if phase == 2 else &"rear_arch"
				var support := ART.make_support(points, 1100.0, 1150.0, support_kind, phase)
				node.add_child(support)
				_inspect_support(support, support_kind, 1100.0, 1150.0,"2-%d" % phase)
			var contour := Line2D.new()
			contour.points = points
			contour.closed = true
			contour.width = 2.0
			contour.default_color = Color("fef8d5")
			contour.z_index = 4
			contour.visible = false
			sheet.add_child(contour)
			contours.append(contour)
			fixture_index += 1
		if capture:
			await process_frame
			await RenderingServer.frame_post_draw
			var normal := root.get_texture().get_image()
			_check(normal.save_png(capture_dir.path_join("2-%d-materiales.png" % phase)) == OK,"lámina raster")
			for contour in contours:
				contour.visible = true
			await process_frame
			await RenderingServer.frame_post_draw
			_check(root.get_texture().get_image().save_png(capture_dir.path_join("2-%d-contorno.png" % phase)) == OK,"lámina con contorno físico")
		await process_frame
		sheet.queue_free()
		await process_frame
	print("CORAL ARTE · %d comprobaciones, %d fallos" % [checks,failures])
	quit(0 if failures == 0 else 1)
