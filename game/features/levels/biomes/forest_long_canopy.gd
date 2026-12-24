extends Node2D
## V2: dos recorridos sostenidos antes del siguiente hito compartido. Las
## coordenadas son de las escenas compactadas. No se toca el suelo original,
## las llaves, las dianas, la red, los elevadores ni el portón.
const LIMB := preload("res://game/features/levels/biomes/forest_canopy_landing.gd")
const FINISH := preload("res://game/features/levels/biomes/forest_mechanism_finish.gd")
const TREE := preload("res://game/assets/textures/environments/bosque_esmeralda/canopy_tree_v001.png")
# Los centros, cotas y anchos se alternan deliberadamente. 0: alta, 1: rama
# elástica real de incorporación; 2: apoyo preexistente; 3: salida de
# copa unilateral para no obstaculizar el viejo resorte inferior.
const ROUTES := [
	{
		"start": 21000.0, "merge": 23915.0,
		"upper_start": 21490.0,
		"steps": [Vector4(21110,515,240,2),Vector4(21350,300,170,0),
			Vector4(21620,180,185,0),Vector4(21930,105,245,0),
			Vector4(22240,100,245,0),Vector4(22550,175,245,0),
			Vector4(22855,125,240,0),Vector4(23165,160,240,0),
			Vector4(23465,205,235,0),Vector4(23775,205,225,3)],
		"roots": [Vector3(21780,55,167),Vector3(22520,73,170),Vector3(23235,58,150)],
		"high_fauna": [["bananeco",22240,100,80],["velaluz",22855,80,100]],
		"low_fauna": [["lenguin",21980,600,115],["bananeco",23170,430,68]],
	},
	{
		"start": 48190.0, "merge": 52420.0,
		"upper_start": 48890.0,
		"steps": [Vector4(48370,505,166,0),Vector4(48625,393,187,0),
			Vector4(48910,225,182,0),Vector4(49200,70,235,0),
			Vector4(49495,155,177,0),Vector4(49870,190,620,2),
			Vector4(50380,140,237,0),Vector4(50670,100,222,0),
			Vector4(50970,175,235,0),Vector4(51270,125,245,0),
			Vector4(51570,205,240,0),Vector4(51870,155,235,0),
			Vector4(52150,200,222,0)],
		"roots": [Vector3(48730,61,160),Vector3(50310,78,185),Vector3(51970,64,158)],
		"high_fauna": [["bananeco",50670,100,72],["velaluz",51270,78,95],["avellanin",51870,155,76]],
		"low_fauna": [["lenguin",49455,600,100],["bananeco",51328,430,62]],
	},
	{
		"start": 53245.0, "merge": 57245.0,
		"upper_start": 53830.0,
		"steps": [Vector4(53435,520,154,1),Vector4(53710,311,185,0),
			Vector4(53980,172,184,0),Vector4(54280,65,215,0),
			Vector4(54645,190,620,2),Vector4(55170,165,216,0),
			Vector4(55490,105,300,3),Vector4(55800,170,240,0),
			Vector4(56100,118,226,0),Vector4(56400,206,228,0),
			Vector4(56700,156,240,0),Vector4(57000,214,220,0)],
		"roots": [Vector3(53700,72,168),Vector3(55220,83,186),Vector3(56550,54,151)],
		"high_fauna": [["bananeco",55490,105,70],["velaluz",56100,76,115],["lenguin",56700,156,74]],
		"low_fauna": [["avellanin",53940,600,110],["trompiz",55420,600,125]],
	},
]
var stage: ForestStage
var springs: Array[ForestSpringBranch] = []
var _atlas: AtlasTexture

static func install(target: ForestStage) -> void:
	if not target._authored_campaign or target.DEFINITION.world_id != "world_01" \
			or target.DEFINITION.level_number not in [1,2,3] or target.original_definition == null:
		return
	var course := new()
	course.name = "ForestLongCanopyRoutes"
	course.stage = target
	target.add_child(course)
	course._build()

func _build() -> void:
	_atlas = AtlasTexture.new()
	_atlas.atlas = TREE
	_atlas.region = Rect2(25,127,1210,1009)
	_atlas.filter_clip = true
	var phase := stage.DEFINITION.level_number
	var p: Dictionary = ROUTES[phase-1]
	var start := Vector2(p.start,600)
	var merge := Vector2(p.merge,600)
	if not _bank(start.x, merge.x):
		push_error("Dosel largo de Bosque: el banco original no es continuo")
		return
	var upper: Array[Vector2] = []
	var decks: Array[Node2D] = []
	var support_rects: Array[Rect2] = []
	var phase_id := "bosque_largo_%d" % phase
	for step: Vector4 in p.steps:
		var feet := Vector2(step.x,step.y)
		var rect := Rect2(feet-Vector2(step.z*0.5,0),Vector2(step.z,29))
		var deck: Node2D
		if step.w == 2:
			deck = _old_deck(feet)
			if deck == null:
				push_error("Dosel largo: no se encuentra repisa de autoría %s" % feet)
				return
			var existing: ForestPlatform = deck
			rect = Rect2(existing.position,existing.dimensions)
			_tree(Vector2(rect.position.x+70,600),600-feet.y+55,upper.size())
			if rect.size.x >= 500:
				_tree(Vector2(rect.end.x-65,600),600-feet.y+65,upper.size()+1)
		elif step.w == 1:
			var spring := ForestSpringBranch.new()
			spring.stage = stage
			spring.position = feet
			spring.anchor_side = -1.0
			spring.illustrated_limb = true
			stage.add_child(spring)
			springs.append(spring)
			deck = spring
			_tree(Vector2(feet.x-65,600), maxf(260,600-feet.y+44),upper.size())
		else:
			var b: ForestCanopyBranch = LIMB.new()
			b.position=rect.position
			b.dimensions=rect.size
			# Acceso libre al pie de las primeras ramas; el dosel maduro
			# tiene espesor sólido, no se atraviesa desde el camino bajo.
			# Se conservan huecos entre ramas para cambiar de ruta al caer.
			b.is_ground=feet.y<245 and step.w!=3
			b.timber_light=Color("ecd9ad") if upper.size()%3==1 else Color.WHITE
			b.z_index=-1
			stage.add_child(b)
			deck=b
			_tree(Vector2(rect.position.x+14,600),maxf(260,600-feet.y+41),upper.size())
		if step.w != 2:
			deck.name=phase_id+"_Copa_%d"%upper.size()
			deck.add_to_group("campaign_fork_support")
		decks.append(deck)
		upper.append(feet)
		support_rects.append(rect)
	# En el combate de 1-3 un plátano puede tirar a Diego del borde. Una
	# horquilla de rescate bajo el vano retiene al jugador en la aventura
	# alta, dejando caer voluntariamente por cualquier extremo. Es una
	# superficie de colisión, no protección contra el impacto.
	if phase==3:
		var catch_branch:ForestCanopyBranch=LIMB.new()
		catch_branch.name="BosqueRescateDelBananeco"
		catch_branch.position=Vector2(55210,218)
		catch_branch.dimensions=Vector2(375,27)
		catch_branch.timber_light=Color("c5bd96")
		catch_branch.z_index=-2
		stage.add_child(catch_branch)
		_tree(Vector2(55235,600),424,3)
	var roots: Array[Node2D]=[]
	var lower_points: Array[Vector2]=[start]
	for spec:Vector3 in p.roots:
		var root := Rect2(spec.x-spec.z*0.5,600-spec.y,spec.z,spec.y+10)
		var hurdle: ForestCanopyBranch=LIMB.new()
		hurdle.name=phase_id+"_Raiz_%d"%roots.size()
		hurdle.position=root.position
		hurdle.dimensions=root.size
		hurdle.is_ground=true
		hurdle.timber_light=Color("b8af88")
		hurdle.z_index=-1
		stage.add_child(hurdle)
		roots.append(hurdle)
		lower_points.append(Vector2(spec.x,600-spec.y))
	lower_points.append(merge)
	var territory_upper=Rect2(float(p.upper_start),-380,merge.x-float(p.upper_start)-75,615)
	var territory_lower=Rect2(start.x+95,245,merge.x-start.x-170,515)
	var high:=_encounters(p.high_fauna,support_rects)
	var low:=_encounters(p.low_fauna,stage.DEFINITION.raised_platforms)
	var meta: Array = stage.get_meta(&"campaign_fork_routes_v2",[])
	meta.append({"id":phase_id,"start":start,"merge":merge,
		"routes":[{"id":"dosel","territory":territory_upper,"waypoints":upper,"encounters":high},
			{"id":"sotobosque","territory":territory_lower,"waypoints":lower_points,"encounters":low}],
		"supports":decks,"roots":roots})
	stage.set_meta(&"campaign_fork_routes_v2",meta)
	# El presupuesto y los ID se preservan. Seleccionar piezas normales
	# después de que el roster histórico se haya asignado; respetar los
	# premios señalizados de V1 y los especiales/secretos.
	_relocate_prizes.call_deferred(phase_id, start.x,merge.x,
		[upper[upper.size()/2]-Vector2(0,52),lower_points[lower_points.size()/2]-Vector2(0,52)])
	stage.biome_respawned.connect(_reset_after)

func _bank(left:float,right:float)->bool:
	return stage.DEFINITION.ground_sections.any(func(b:Rect2)->bool:
		return b.position.y==600 and b.position.x<=left and b.end.x>=right)

func _old_deck(feet:Vector2)->ForestPlatform:
	for child in stage.get_children():
		if child is ForestPlatform and not child.is_ground:
			var rect:=Rect2(child.position,child.dimensions)
			if absf(rect.position.y-feet.y)<1 and feet.x>rect.position.x and feet.x<rect.end.x:
				return child
	return null

func _tree(at:Vector2,height:float,index:int)->void:
	var sprite:=Sprite2D.new()
	sprite.texture=_atlas
	sprite.position=at-Vector2(0,height*0.5)
	sprite.scale=Vector2.ONE*(height/_atlas.region.size.y)
	sprite.flip_h=index%2==1
	sprite.modulate=[Color.WHITE,Color("dedabf"),Color("f6e5bb")][index%3]
	sprite.z_index=-5
	add_child(sprite)

func _encounters(specs:Array,supports:Array)->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	for spec:Array in specs:
		var at:=Vector2(spec[1],spec[2]); var half:=float(spec[3])
		var encounter:Dictionary={"kind":str(spec[0]),"position":at,"patrol":Vector2(at.x-half,at.x+half)}
		if str(spec[0])!="velaluz":
			for rect:Rect2 in supports:
				if absf(rect.position.y-at.y)<1 and at.x>=rect.position.x and at.x<=rect.end.x:
					encounter["support"]=rect
					break
			if not encounter.has("support"):
				for rect:Rect2 in stage.DEFINITION.ground_sections:
					if rect.position.y==at.y and at.x>=rect.position.x and at.x<=rect.end.x:
						encounter["support"]=rect
						break
		result.append(encounter)
	return result

func _relocate_prizes(id:String,left:float,right:float,positions:Array)->void:
	var protected:Dictionary=stage.get_meta(&"route_feature_pickups",{})
	var chosen:Array[ForestCollectible]=[]
	for point:Vector2 in positions:
		var nearest:ForestCollectible
		var distance:=INF
		for item:ForestCollectible in stage.collectibles:
			if item.crystal or chosen.has(item) or protected.has(item.position) \
					or item.position.x<left or item.position.x>right:
				continue
			var d:=item.position.distance_squared_to(point)
			if d<distance:
				distance=d
				nearest=item
		if is_instance_valid(nearest):
			nearest.position=point
			nearest.set_meta(&"route_pickup",id)
			chosen.append(nearest)

func _reset_after(at:Vector2)->void:
	for spring in springs:
		if spring.rest_position.x+98>=at.x:
			spring.reset_motion()
