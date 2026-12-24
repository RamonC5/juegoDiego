extends RefCounted
## Una travesía larga de las ya navegables: archipiélago inferior completo y
## vuelo superior, con enemigos nativos separados por relieve y dominio real.
const CLOUD := preload("res://game/features/levels/biomes/sky_cloud_bank.gd")
const FAUNA := preload("res://game/features/levels/independent_route_fauna.gd")

static func install(stage: CampaignStage) -> void:
	if not stage._authored_campaign or stage.DEFINITION.level_number not in [1,2,3]:
		return
	var flight := stage.get_node_or_null("SkyFlightCourse")
	if flight == null:
		return
	var phase := stage.DEFINITION.level_number
	var index: int = [3,4,3][phase-1]
	if not flight.soaring_lanes.has(index) or flight.relays.has(index) or flight.fronts.has(index):
		push_error("Cielo V2: falta travesía larga libre")
		return
	var span: Vector2 = flight.crossings[index]
	var elevations: Vector2 = flight.crossing_arrivals[index]
	var distance := span.y - span.x
	var pivot: float = flight.soaring_lanes[index]
	var count := 9
	var gap := 64.0 if phase == 1 else 72.0
	var lip := 55.0
	var weights: Array[float] = [1.0,1.0,2.1,1.05,1.85,1.0,2.1,1.0,1.0]
	var total := 0.0
	for weight in weights:total+=weight
	var unit := (distance - lip * 2.0 - gap * (count - 1)) / total
	var low: Array[Vector2] = []
	var decks: Array[Rect2] = []
	var x := span.x + lip
	# Los combates se dan en islas anchas: permiten pisotón y recuperación
	# sin que el primer roce mande a Diego inevitablemente al vacío.
	var profile: Array = [
		[48,102,146,110,156,100,150,86,48],
		[48,130,165,112,162,100,170,95,48],
		[48,114,160,120,165,105,168,87,48]
	][phase-1]
	for i in count:
		var ratio := float(i)/float(count-1)
		var y := minf(788.0, lerpf(elevations.x,elevations.y,ratio)+float(profile[i]))
		var width := unit*weights[i]
		# La cubierta histórica sigue legible y no se invade su volumen.
		if i in [3,4,5]:
			y = 776.0
		# Bajo la cubierta de recuperación antigua, el corredor de roca
		# enlaza tres terrazas contiguas. No obliga a saltar hacia la vela.
		var deck_width := width + (gap if i in [3,4] else 0.0)
		var box := Rect2(x,y,deck_width,98.0+float((i+phase)%3)*19.0)
		_tile(stage,box,phase,"IslaInferiorV2%d"%i)
		decks.append(box)
		low.append(Vector2(box.get_center().x,box.position.y))
		x += width + gap
	# Macizos suspendidos: auténtica roca sólida entre los dos recorridos.
	# Cubren las islas de combate y conservan altura libre para pisar al
	# enemigo; el techo no es alcanzable por un salto ordinario desde abajo.
	var roofs: Array[Rect2] = []
	for ordinal: int in [2,6]:
		var deck := decks[ordinal]
		var y := 426.0 if phase!=3 else 408.0
		var b := Rect2(deck.position.x-18,y,deck.size.x+36,80.0)
		_tile(stage,b,phase,"MacizoAereoV2")
		roofs.append(b)
		flight.obstructions[index].append(b)
		# Térmicas propias de las bocas: levantar de verdad antes del
		# macizo, no detener al jugador horizontalmente por una pared.
		for vent in [Rect2(b.position.x-338.0,170.0,318.0,630.0),Rect2(b.end.x+20.0,175.0,318.0,625.0)]:
			flight.jets[index].append(vent)
	var lower_region := Rect2(span.x+190,625.0,distance-380.0,260.0)
	var upper_region := Rect2(span.x+190,-90.0,distance-380.0,625.0)
	var bottom_encounters: Array[Dictionary] = []
	var top_encounters: Array[Dictionary] = []
	var ground_species := ["nubalto","nubalto","giravela"][phase-1] as String
	for i: int in [2,6]:
		var b: Rect2 = decks[i]
		var at := Vector2(b.get_center().x,b.position.y)
		bottom_encounters.append({"kind":ground_species,"position":at,"patrol":Vector2(at.x-53,at.x+53),"support":b})
	for half: Array in [[0.17,0.32,0.39],[0.83,0.68,0.62]]:
		# Si ya vive un volador en ese medio corredor, no añadir otro
		# encima de él; cuenta como encuentro propio de ese brazo.
		var left := span.x if half[0] < 0.5 else pivot
		var right := pivot if half[0] < 0.5 else span.y
		var resident := stage.enemies.any(func(e:ForestEnemy):return e.is_flyer() and e.position.x>left+194 and e.position.x<right-194 and upper_region.has_point(e.position))
		if resident:
			continue
		for fraction: float in half:
			var at := Vector2(lerpf(span.x,span.y,fraction),350.0 if phase==1 else 320.0)
			if absf(at.x-pivot)<390 or stage.enemies.any(func(e:ForestEnemy):return e.is_flyer() and absf(e.position.x-at.x)<620):
				continue
			top_encounters.append({"kind":"cometin","position":at,"patrol":Vector2(at.x-58,at.x+58)})
			break
	var routes := [
		{"id":"archipielago","territory":lower_region,"waypoints":low,"encounters":bottom_encounters,"supports":decks},
		{"id":"corriente-alta","territory":upper_region,"waypoints":[Vector2(span.x+380,360),Vector2(pivot,300),Vector2(span.y-390,340)],"encounters":top_encounters}
	]
	stage.set_meta(&"campaign_fork_routes_v2",[{"id":"cielo_travesia_%d"%phase,"start":Vector2(span.x-34,elevations.x),
		"merge":Vector2(span.y+34,elevations.y),"routes":routes,"separators":roofs}])
	FAUNA.attach_late(stage)

static func _tile(stage: CampaignStage, box: Rect2, phase: int, title: String) -> void:
	var tile := CLOUD.new()
	tile.name = title
	tile.position = box.position
	tile.dimensions = box.size
	tile.is_ground = true
	tile.z_index = -1
	tile.biome_terrain = stage._biome_terrain
	tile.biome_cell = stage._biome_cell
	tile.biome_underlayer = stage._biome_underlayer
	tile.chapter = phase
	tile.add_to_group(&"route_choice_support")
	tile.add_to_group(&"sky_camera_landings")
	tile.add_to_group(&"independent_fork_support")
	stage.add_child(tile)
