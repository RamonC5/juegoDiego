extends RefCounted
## Una expedición principal por aventura, con techo realmente sólido,
## dos geografías y dos conjuntos de criaturas del repertorio local.
const ROOF_GATE := preload("res://game/features/levels/biomes/solar_expedition_gate.gd")
const SURFACE := preload("res://game/features/levels/biomes/solar_route_surface.gd")
const VIS := preload("res://game/features/levels/biomes/solar_ruins_v2_art.gd")
const ART := preload("res://game/features/levels/biomes/solar_ruins_art.gd")
const MURAL_PATH := "res://game/assets/textures/remaster/mural.webp"
const META := &"campaign_fork_routes_v2"
const PLANS := [
	{"id":&"vigias_azotea","begin":35740.0,"end":38620.0,"panels":Vector2i(35,38),
		"core":[[650,620,128],[1270,560,60],[1830,570,120]],"gate_x":1620.0,"gate_floor":60.0,
		"upper":["dunizco","arcilon"],"lower":[["dunizco",550,600,17],["arcilon",2335,600,18]]},
	{"id":&"acueducto_roto","begin":31900.0,"end":34780.0,"panels":Vector2i(31,34),
		"core":[[650,560,120],[1210,410,40],[1620,360,104],[1980,420,150]],"gate_x":1480.0,"gate_floor":40.0,
		"upper":["dunizco","arcilon"],"lower":[["pilastron",330,600,8],["tablizo",2320,430,9]]},
	{"id":&"puerta_rampas","begin":5980.0,"end":8860.0,"panels":Vector2i(4,7),
		"core":[[650,480,120],[1130,440,20],[1570,430,-60],[2000,400,75]],"gate_x":1800.0,"gate_floor":-60.0,
		"upper":["solrueda","dunizco"],"lower":[["arcilon",640,600,2],["tablizo",2680,420,3]]},
]


static func plan(stage: ForestStage) -> void:
	if not stage._authored_campaign or stage.DEFINITION.world_id!="world_03" or stage.DEFINITION.level_number not in [1,2,3]:
		return
	var cfg: Dictionary = PLANS[stage.DEFINITION.level_number-1]
	var sites: Array = stage.get_meta(&"campaign_forks_v1",[])
	for site: Dictionary in sites:
		if site.id != cfg.id:
			continue
		var begin: float = cfg.begin
		var end: float = cfg.end
		if not _safe_expedition(stage,begin,end):
			push_error("Ruinas: cambió un anclaje común de la expedición " + String(cfg.id))
			return
		var structure: Array[Rect2] = []
		for stone: Array in cfg.core:
			structure.append(Rect2(begin+float(stone[0]),float(stone[2]),float(stone[1]),65.0))
		var upper: Array[Rect2] = [
			Rect2(begin+90,501,220,38),
			Rect2(begin+230,410,217,38),
			Rect2(begin+375,315,212,38),
			Rect2(begin+510,220,185,38),
		]
		var ending_y := float(structure[-1].position.y)
		# Salida por peldaños del propio templo, no caída de otra ruta.
		var exits: Array[Rect2] = [
			Rect2(begin+2370, maxf(210.0,ending_y+90.0),162,38),
			Rect2(begin+2490,305,147,38),
			Rect2(begin+2590,405,146,38),
			Rect2(begin+2700,500,88,38),
		]
		upper.append_array(exits)
		var geometry: Array[Rect2] = upper.slice(0,4)
		geometry.append_array(structure)
		geometry.append_array(exits)
		var start := Vector2(begin+30,600)
		var merge := Vector2(end-30,600)
		var points: Array[Vector2] = [start]
		for rect: Rect2 in geometry:
			points.append(Vector2(rect.get_center().x,rect.position.y))
		points.append(merge)
		var low_points: Array[Vector2] = [start]
		var rubble: Array[Rect2] = []
		if site.moving_ids.is_empty():
			# Dos piezas desprendidas del antiguo dintel, colliders reales
			# que obligan a calcular el salto en la galería inferior.
			rubble = [Rect2(begin+1370,538,174,62),Rect2(begin+2060,518,164,82)]
			for rock: Rect2 in rubble:
				low_points.append(Vector2(rock.position.x-66,600))
				low_points.append(Vector2(rock.get_center().x,rock.position.y))
				low_points.append(Vector2(rock.end.x+76,600))
		else:
			# Un sillar caído en el primer estribo de la cantera
			# separa físicamente al Pilastrón de la recepción de losa.
			# Su persecución se mantiene hasta el muro, no se lo
			# congela ni se añade escudo artificial al pasajero.
			if stage.DEFINITION.level_number==2:
				rubble = [Rect2(begin+440,538,85,62)]
				for rock: Rect2 in rubble:
					low_points.append(Vector2(rock.position.x-66,600))
					low_points.append(Vector2(rock.get_center().x,rock.position.y))
					low_points.append(Vector2(rock.end.x+76,600))
			for id: StringName in site.moving_ids:
				for mover in stage.DEFINITION.moving_platforms:
					if mover.platform_id == id:
						low_points.append(Vector2(mover.start_position.x-185,600))
						low_points.append(mover.start_position)
						low_points.append(mover.end_position)
						low_points.append(Vector2(mover.end_position.x+185,600))
		low_points.append(merge)
		site["expedition"] = true
		site["panels"] = cfg.panels
		site["start"] = start
		site["merge"] = merge
		site["bounds"] = Rect2(begin,-365,end-begin,1020)
		site["raised"] = geometry
		site["structure"] = structure
		site["entry_exit"] = upper
		site["rubble"] = rubble
		site["paths"] = {"azoteas":points,"galeria":low_points}
		site["gate_x"] = begin + float(cfg.gate_x)
		site["gate_floor"] = float(cfg.gate_floor)
		var first: Rect2 = structure.front()
		var last: Rect2 = structure.back()
		var high_encounters: Array[Dictionary] = [
			_ground_encounter(str(cfg.upper[0]),first,first.position.x+250.0),
			_ground_encounter(str(cfg.upper[1]),last,last.position.x+240.0),
		]
		var low_encounters: Array[Dictionary] = []
		for spec: Array in cfg.lower:
			var x := begin+float(spec[1])
			var y := float(spec[2])
			var at := Vector2(x,y)
			var encounter := {"kind":str(spec[0]),"position":at,"patrol":Vector2(x-105,x+105)}
			if spec.size() >= 4:
				# Trasladar el mismo guardia de la entrada común a la
				# galería propia. Conserva índice, familia y rol nativo.
				encounter["spawn_index"] = int(spec[3])
			if y == 600.0:
				for bank: Rect2 in stage.DEFINITION.ground_sections:
					if at.x>=bank.position.x+35 and at.x<=bank.end.x-35 and bank.position.y==600.0:
						encounter["support"] = bank
						encounter["patrol"] = Vector2(maxf(bank.position.x+45,x-105),minf(bank.end.x-45,x+105))
						break
			low_encounters.append(encounter)
		# La Y de centro separa las expediciones: el hero puede subir al
		# comienzo, pero el tramo intermedio no comunica verticalmente.
		var x0 := begin+590.0
		var width := 1810.0
		stage.set_meta(META,[{"id":cfg.id,"start":start,"merge":merge,"routes":[
			{"id":&"azoteas_expedicion","territory":Rect2(x0,-430,width,620),"waypoints":points,"encounters":high_encounters},
			{"id":&"galerias_expedicion","territory":Rect2(begin+(260.0 if stage.DEFINITION.level_number==2 else 400.0),260,end-begin-(315.0 if stage.DEFINITION.level_number==2 else 455.0),700),"waypoints":low_points,"encounters":low_encounters},
		]}])
		stage.set_meta(&"campaign_forks_v1",sites)
		return


static func _safe_expedition(stage: ForestStage, begin: float, end: float) -> bool:
	var layout := stage.DEFINITION
	var points := layout.key_positions + layout.checkpoints + [layout.goal]
	for gate in layout.root_gates:
		points.append(gate.position)
		for station in gate.stations:
			points.append(station.pine_position)
			points.append(station.target_position)
	for point: Vector2 in points:
		if point.x>=begin-95.0 and point.x<=end+95.0:
			return false
	var secret_path := "res://game/data/worlds/world_03/secret_%02d.json"%layout.level_number
	if FileAccess.file_exists(secret_path):
		var data := JSON.parse_string(FileAccess.get_file_as_string(secret_path)) as Dictionary
		if data.has("x"):
			var x := stage.route_pacing.project(float(data.x))
			if begin < x+CampaignSecret.WIDTH+95.0 and end>x-95.0:
				return false
	return true


static func _ground_encounter(kind: String, support: Rect2, x: float) -> Dictionary:
	return {"kind":kind,"position":Vector2(x,support.position.y),
		"patrol":Vector2(maxf(support.position.x+64,x-110),minf(support.end.x-64,x+110)),
		"support":support}


static func install(stage: ForestStage, site: Dictionary) -> void:
	var phase := stage.DEFINITION.level_number
	var visual := Node2D.new()
	visual.name = "SolarExpeditionArchitecture"
	visual.z_index = -4
	stage.add_child(visual)
	visual.draw.connect(_draw_interior.bind(visual,site,phase))
	for rect: Rect2 in site.structure:
		# Registrar el cuerpo físico para que la fauna terrestre use
		# el dominio de apoyo verdadero, sin cambiar la colección.
		stage.DEFINITION.ground_sections.append(rect)
		_slab(stage,rect,site.id,phase,true)
	for rect: Rect2 in site.entry_exit:
		stage.DEFINITION.raised_platforms.append(rect)
		_slab(stage,rect,site.id,phase,false)
	for rect: Rect2 in site.rubble:
		stage.DEFINITION.recovery_platforms.append(rect)
		_slab(stage,rect,site.id,phase,true)
	var gate := ROOF_GATE.new()
	gate.name = "RoofCounterweight"
	gate.stage = stage
	gate.position = Vector2(float(site.gate_x),float(site.gate_floor))
	gate.floor_y = 0.0
	gate.left_pad = Vector2(-105,0)
	gate.right_pad = Vector2(148,0)
	# Si la placa derecha está en el escalón siguiente, respetar su cota.
	for rect: Rect2 in site.structure:
		if rect.position.x <= gate.position.x+148 and gate.position.x+148 <= rect.end.x:
			gate.right_pad.y = rect.position.y-gate.position.y
	gate.symbol = phase-1
	stage.add_child(gate)
	stage.set_meta(&"ruins_roof_counterweight",gate)


static func _slab(stage: ForestStage, rect: Rect2, id: StringName, phase: int, solid: bool) -> void:
	var body := StaticBody2D.new()
	body.name = "Expedition_%s_%d" % [id,int(rect.position.x)]
	body.position = rect.position
	body.z_index = -1
	body.collision_layer = 1
	body.collision_mask = 0
	body.set_meta(&"ruins_roof_site",id)
	body.set_meta(&"ruins_expedition_solid",solid)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	col.position = rect.size*0.5
	col.shape = shape
	col.one_way_collision = not solid
	col.one_way_collision_margin = 8.0
	body.add_child(col)
	body.draw.connect(_draw_slab.bind(body,rect.size,phase,solid))
	stage.add_child(body)


static func _draw_slab(body: Node2D,size:Vector2,phase:int,solid:bool) -> void:
	var style: StringName = &"vigia" if phase==1 else (&"cantera_doble" if phase==2 else &"gradas_del_templo")
	if solid:
		# El espesor visible coincide con el cuerpo continuo de piedra.
		var shade := Color("bd9979")
		var below := Rect2(0,30,size.x,size.y-30)
		for i in ceili(below.size.x/94.0):
			var x := i*94.0
			ART.stone(body,Rect2(x,30,minf(94.0,size.x-x),below.size.y),shade,0.18)
	SURFACE.paint(body,size,style,false)


static func _draw_interior(canvas:Node2D,site:Dictionary,phase:int) -> void:
	# Exterior del templo sobre la cota de cubierta; por debajo se
	# mantiene una galería interior de relieve original. Cada recorte
	# conserva la proporción del raster y termina donde comienza el techo.
	var mural := ART._texture(canvas,MURAL_PATH,&"ruins_expedition_inside")
	for i in site.structure.size():
		var rect: Rect2 = site.structure[i]
		var area := Rect2(rect.position.x,rect.end.y,rect.size.x,600.0-rect.end.y)
		var motif: int = 2 if phase==2 else (3 if phase==3 else i%2)
		var cell := Vector2(motif%2,floori(motif/2.0))*Vector2(768,512)
		var scale_factor := maxf(1.0,area.size.y/510.0)
		var x := area.position.x
		while x<area.end.x-0.1:
			var w := minf(766.0*scale_factor,area.end.x-x)
			var source := Rect2(cell+Vector2(1,1),Vector2(w,area.size.y)/scale_factor)
			canvas.draw_texture_rect_region(mural,Rect2(x,area.position.y,w,area.size.y),source,Color("c9af97"))
			x += w
		# El relieve de fondo es deliberadamente mate bajo el techo:
		# la franja pisable no se repite en decoración.
		var shadow := PackedVector2Array([area.position,Vector2(area.end.x,area.position.y),Vector2(area.end.x,area.position.y+66),Vector2(area.position.x,area.position.y+66)])
		canvas.draw_polygon(shadow,PackedColorArray([Color("38283c9e"),Color("38283c9e"),Color("38283c00"),Color("38283c00")]))
