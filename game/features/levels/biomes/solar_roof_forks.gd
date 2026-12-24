extends RefCounted
## Las cubiertas se levantan sobre las cámaras existentes sin rehacer sus
## caminos ni cambiar la distribución histórica de premios. La colisión de
## las losas se crea antes de preparar la cámara y después del inventario.
const SURFACE := preload("res://game/features/levels/biomes/solar_route_surface.gd")
const VIS := preload("res://game/features/levels/biomes/solar_ruins_v2_art.gd")
const EXPEDITIONS := preload("res://game/features/levels/biomes/solar_expeditions.gd")
const META := &"campaign_forks_v1"
const PANEL_WIDTH := 960
const ENTRY := 2140
# [distancia desde comienzo de sector, anchura, altura]. Los saltos tienen
# margen respecto a la altura de Salto y los cambios tienen recepción amplia.
const PLANS := [
	[
		[&"ala_solar",4,1, [[120,170,502],[280,180,411],[448,226,320],[650,140,410],[766,98,505]], []],
		[&"vigias_azotea",36,2, [[115,225,475],[340,250,375],[670,258,295],[988,250,295],[1294,272,394],[1545,256,488]], []],
	],
	[
		[&"cantera_azotea",13,2, [[138,203,515],[345,236,423],[639,242,331],[946,300,280],[1234,205,365],[1510,285,500]], []],
		[&"acueducto_roto",31,3, [[96,225,490],[331,230,397],[646,300,309],[1030,300,315],[1410,230,388],[1735,300,285],[2114,232,375],[2394,220,500]], [&"ruinas_02_10_0",&"ruinas_02_10_1"]],
	],
	[
		[&"puerta_rampas",4,3, [[160,235,505],[405,255,410],[740,310,313],[1100,250,235],[1418,265,299],[1725,230,380],[2040,315,318],[2380,280,438],[2630,165,510]], [&"ruinas_03_02_0",&"ruinas_03_02_1"]],
		[&"observatorio_azotea",13,2, [[120,230,502],[350,220,415],[648,235,319],[930,310,233],[1290,244,326],[1570,230,500]], []],
	],
]


static func plan(stage: ForestStage) -> void:
	if not stage._authored_campaign or stage.DEFINITION.world_id != "world_03" \
		or stage.DEFINITION.level_number not in [1,2,3]:
		return
	var sites: Array[Dictionary] = []
	for row: Array in PLANS[stage.DEFINITION.level_number - 1]:
		var begin: float = ENTRY + int(row[1]) * PANEL_WIDTH
		var end: float = begin + int(row[2]) * PANEL_WIDTH
		# Si se vuelve a compactar el mapa, no convertir una azotea
		# en un atajo a una llave ni invadir un farol o la entrada
		# del secreto. La prueba exige todos los lugares de autoría.
		if not _safe_bounds(stage, begin, end):
			push_error("Ruinas: cambió el sector exterior de " + String(row[0]))
			continue
		var plates: Array[Rect2] = []
		var top_way: Array[Vector2] = []
		for stone: Array in row[3]:
			var plate := Rect2(begin + float(stone[0]), float(stone[2]), float(stone[1]), 38.0)
			plates.append(plate)
			top_way.append(Vector2(plate.get_center().x, plate.position.y))
		var low_way: Array[Vector2] = [Vector2(begin + 30.0,600.0)]
		var transports: Array = row[4]
		for id: StringName in transports:
			for mover in stage.DEFINITION.moving_platforms:
				if mover.platform_id == id:
					low_way.append(Vector2(mover.start_position.x-185.0,600.0))
					low_way.append(mover.start_position)
					low_way.append(mover.end_position)
					low_way.append(Vector2(mover.end_position.x+185.0,600.0))
		if transports.is_empty():
			low_way.append(Vector2(lerpf(begin,end,0.33),600.0))
			low_way.append(Vector2(lerpf(begin,end,0.67),600.0))
		# La reunión de ruta alta y baja siempre es en firme, antes de
		# la siguiente llave, farol o mecanismo: no hay superposición.
		var merge := Vector2(end - 30.0,600.0)
		low_way.append(merge)
		var upper_path: Array[Vector2] = [Vector2(begin + 30.0,600.0)]
		upper_path.append_array(top_way)
		upper_path.append(merge)
		sites.append({"id": row[0], "start": Vector2(begin + 30.0,600.0), "merge": merge,
			"bounds": Rect2(begin, 190.0, end - begin, 430.0),
			"panels": Vector2i(int(row[1]), int(row[1]) + int(row[2])),
			"raised": plates, "moving_ids": transports,
			"paths": {"azoteas": upper_path, "galeria": low_way}})
	stage.set_meta(META, sites)
	EXPEDITIONS.plan(stage)


static func _safe_bounds(stage: ForestStage, begin: float, end: float) -> bool:
	var level := stage.DEFINITION
	var points := level.key_positions + level.checkpoints + [level.goal]
	for gate in level.root_gates:
		points.append(gate.position)
		for station in gate.stations:
			points.append(station.pine_position)
			points.append(station.target_position)
	for point: Vector2 in points:
		if point.x >= begin - 100.0 and point.x <= end + 100.0:
			return false
	var secret_file := "res://game/data/worlds/world_03/secret_%02d.json" % level.level_number
	if FileAccess.file_exists(secret_file):
		var secret := JSON.parse_string(FileAccess.get_file_as_string(secret_file)) as Dictionary
		if secret.has("x"):
			var origin := stage.route_pacing.project(float(secret.x))
			if begin < origin + CampaignSecret.WIDTH + 100.0 and end > origin-100.0:
				return false
	for x: float in [begin+30.0,end-30.0]:
		if not level.ground_sections.any(func(rect: Rect2):return rect.position.y==600.0 and x >= rect.position.x+12.0 and x <= rect.end.x-12.0):
			return false
	return true


static func roof_panel(stage: ForestStage, panel_index: int) -> bool:
	for site: Dictionary in stage.get_meta(META, []):
		var panels: Vector2i = site.panels
		if panel_index >= panels.x and panel_index < panels.y:
			return true
	return false


static func install(stage: ForestStage) -> void:
	var sites: Array = stage.get_meta(META, [])
	if sites.is_empty():
		return
	var architecture := Node2D.new()
	architecture.name = "SolarRoofArchitecture"
	architecture.z_index = -3 # fondo de pilastras, no falsa superficie
	stage.add_child(architecture)
	for site: Dictionary in sites:
		if site.get("expedition",false):
			EXPEDITIONS.install(stage,site)
			var approaches := Node2D.new()
			approaches.name = "SolarExpeditionApproaches"
			architecture.add_child(approaches)
			var approach_site := site.duplicate()
			approach_site["raised"] = site.entry_exit
			approaches.draw.connect(_back_arches.bind(approaches,approach_site,stage))
			_move_optional_fragment(stage,site)
			continue
		var support_group := Node2D.new()
		support_group.name = String(site.id)
		architecture.add_child(support_group)
		support_group.draw.connect(_back_arches.bind(support_group, site, stage))
		for rect: Rect2 in site.raised:
			_build_slab(stage, rect, site.id)
		_move_optional_fragment(stage, site)


static func _build_slab(stage: ForestStage, rect: Rect2, site_id: StringName) -> void:
	var slab := StaticBody2D.new()
	slab.name = "Roof_%s_%d" % [site_id, int(rect.position.x)]
	slab.position = rect.position
	slab.z_index = -1
	slab.collision_layer = 1
	slab.collision_mask = 0
	slab.set_meta(&"ruins_roof_site", site_id)
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collider.shape = shape
	collider.position = rect.size * 0.5
	collider.one_way_collision = true
	collider.one_way_collision_margin = 8.0
	slab.add_child(collider)
	var style: StringName = &"vigia" if stage.DEFINITION.level_number == 1 else (&"cantera_doble" if stage.DEFINITION.level_number == 2 else &"gradas_del_templo")
	slab.draw.connect(SURFACE.paint.bind(slab, rect.size, style, false))
	stage.add_child(slab)


# Canto original de la arcada del fresco, recortado al propio relieve.
# Coordenadas de atlas 1536×1024, borde exterior e interior; no contiene
# un trozo de cielo ni una segunda silueta que se pueda confundir con suelo.
const ARCH_OUTLINE := [
	Vector2(183,237), Vector2(189,205), Vector2(207,163), Vector2(234,126),
	Vector2(267,95), Vector2(304,73), Vector2(342,59), Vector2(384,55),
	Vector2(423,61), Vector2(459,77), Vector2(493,98), Vector2(526,129),
	Vector2(553,166), Vector2(573,204), Vector2(584,237),
	Vector2(530,237), Vector2(520,205), Vector2(505,182), Vector2(488,158),
	Vector2(468,139), Vector2(442,126), Vector2(412,119), Vector2(384,118),
	Vector2(356,121), Vector2(328,133), Vector2(304,150), Vector2(283,171),
	Vector2(268,196), Vector2(250,226), Vector2(246,237),
]


static func _back_arches(panel: Node2D, site: Dictionary, stage: ForestStage) -> void:
	# La propia ilustración de la arcada y las columnas talladas de
	# Ruinas visten una cubierta exterior. Cada recorte conserva la
	# proporción del raster y el hueco queda realmente abierto al fondo.
	var mural := preload("res://game/assets/textures/remaster/mural.webp")
	for rect: Rect2 in site.raised:
		var ratio := (rect.size.x - 18.0)/401.0
		var origin := Vector2(rect.position.x+9.0,rect.position.y+26.0)
		var arch_foot := origin.y + 182.0*ratio
		var column_width := clampf(71.0*ratio,22.0,65.0)
		for pillar_x: float in [origin.x+32.0*ratio,origin.x+369.0*ratio]:
			var base := VIS._base_under(stage,pillar_x,rect.end.y+2.0)
			_column(panel,mural,pillar_x,arch_foot-7.0*ratio,base,column_width)
		# La dovela solar de la ilustración queda en el mismo sitio de
		# cada arco, y las claves y hojas de luz se conservan legibles.
		var points := PackedVector2Array()
		var uv := PackedVector2Array()
		var colors := PackedColorArray()
		for q: Vector2 in ARCH_OUTLINE:
			points.append(origin + (q-Vector2(183,55))*ratio)
			uv.append(q/mural.get_size())
			colors.append(Color(0.94,0.88,0.83,0.98))
		panel.draw_polygon(points,colors,uv,mural)


static func _column(panel: Node2D, mural: Texture2D, x: float, top: float, base: float, width: float) -> void:
	var depth := base-top
	if depth < 8.0:
		return
	var ratio := width/74.0
	var tint := Color(0.93,0.86,0.79,0.98)
	var top_h := minf(54.0*ratio,depth*0.25)
	var foot_h := minf(70.0*ratio,depth*0.22)
	var left := x-width*0.5
	panel.draw_texture_rect_region(mural,Rect2(left,top,width,top_h),Rect2(0,0,74,top_h/ratio),tint)
	# Fuste acanalado de la lámina original: tramo esculpido completo
	# cuando cabe, y tramos lisos en su propia proporción por debajo.
	var y := top+top_h
	var shaft_end := base-foot_h
	var motif_h := minf(195.0*ratio,shaft_end-y)
	if motif_h > 0.0:
		panel.draw_texture_rect_region(mural,Rect2(left,y,width,motif_h),Rect2(0,135,74,motif_h/ratio),tint)
		y += motif_h
	while y<shaft_end-0.1:
		var h := minf(73.0*ratio,shaft_end-y)
		panel.draw_texture_rect_region(mural,Rect2(left,y,width,h),Rect2(0,61,74,h/ratio),tint)
		y += h
	panel.draw_texture_rect_region(mural,Rect2(left,shaft_end,width,foot_h),Rect2(0,335,74,foot_h/ratio),tint)


static func _move_optional_fragment(stage: ForestStage, site: Dictionary) -> void:
	# Se mueve el mismo coleccionable común; no un cristal, fragmento,
	# premio de óptica o secreto. La ruta baja conserva el resto.
	var plates: Array = site.raised
	var crown: Rect2 = plates[plates.size() / 2]
	var target := Vector2(crown.get_center().x, crown.position.y - 47.0)
	var features: Dictionary = stage.get_meta(&"route_feature_pickups", {})
	var choice: ForestCollectible
	var distance := INF
	for item: ForestCollectible in stage.collectibles:
		if item.crystal or item is ForestFragment or features.has(item.position):
			continue
		if item.position.x <= site.start.x + 120.0 or item.position.x >= site.merge.x - 120.0:
			continue
		if item.position.y < 380.0:
			continue
		var d := absf(item.position.x - target.x)
		if d < distance:
			distance = d
			choice = item
	if is_instance_valid(choice):
		choice.position = target
		choice.set_meta(&"ruins_roof_reward", site.id)
