extends RefCounted
## V2: dos galerías largas de roca, no una colección de plataformas
## opcionales. Un macizo sólido separa las alturas y sus encuentros.
const META := &"crystal_campaign_forks"
const VARIATION := &"crystal_route_variation"
const ROUTE_ART := preload("res://game/features/levels/biomes/crystal_route_art.gd")

const PLANS := {
	1: {
		"id": &"veta_de_amatista", "bounds": Rect2(6000,190,3330,440),
		"entry": Vector2(6000,600), "exit": Vector2(9330,600),
		"remove_raised": [Rect2(6350,515,240,56),Rect2(6610,430,240,54),Rect2(6870,345,515,54)],
		"raised": [Rect2(6120,515,150,38),Rect2(6300,425,140,38),Rect2(9000,449,145,40),Rect2(9155,530,120,36)],
		"massif": [Rect2(6490,340,610,65),Rect2(7100,285,585,120),Rect2(7685,328,635,77),Rect2(8320,268,640,137)],
		"lower_obstacles": [Rect2(7200,552,160,48),Rect2(8170,548,160,52)],
		"lower_steps": [Vector2(6970,600),Vector2(7280,552),Vector2(7450,600),
			Vector2(8000,600),Vector2(8250,548),Vector2(8420,600),Vector2(9050,600)],
		"upper_steps": [Vector2(6195,515),Vector2(6370,425),Vector2(6650,340),
			Vector2(7030,340),Vector2(7190,285),Vector2(7605,285),Vector2(7840,328),
			Vector2(8255,328),Vector2(8430,268),Vector2(8880,268),Vector2(9070,449),Vector2(9215,530)],
		"upper_encounters": [
			{"kind":"geodin","position":Vector2(7440,285),"patrol":Vector2(7250,7580),"support":Rect2(7100,285,585,120)},
			{"spawn_index":1,"position":Vector2(8730,153),"patrol":Vector2(8600,8870)},
		],
		"lower_encounters": [
			{"kind":"geodin","position":Vector2(6770,600),"patrol":Vector2(6610,6920)},
			{"kind":"geodin","position":Vector2(8650,600),"patrol":Vector2(8500,8810)},
		],
	},
	2: {
		"id": &"muelle_de_geoda", "bounds": Rect2(27700,180,4080,450),
		"entry": Vector2(27700,600), "exit": Vector2(31780,600),
		"remove_raised": [Rect2(30525,245,625,52)],
		"raised": [Rect2(31360,450,150,40),Rect2(31530,530,155,36)],
		"massif": [Rect2(28200,330,750,84),Rect2(28950,270,730,144),Rect2(29680,345,800,69),Rect2(30480,285,840,129)],
		"lower_obstacles": [Rect2(28610,554,160,46),Rect2(30580,552,160,48)],
		"crouch": Rect2(29860,414,180,122),
		"lower_steps": [Vector2(28490,600),Vector2(28690,554),Vector2(28890,600),
			Vector2(29770,600),Vector2(30130,600),Vector2(30460,600),Vector2(30660,552),Vector2(30880,600),Vector2(31100,600)],
		"upper_steps": [Vector2(28345,330),Vector2(28875,330),Vector2(29055,270),
			Vector2(29605,270),Vector2(29815,345),Vector2(30405,345),Vector2(30615,285),
			Vector2(31225,285),Vector2(31435,450),Vector2(31610,530)],
		"moving_id": &"cuevas_02_lift10", "moving_start": Vector2(27990,548), "moving_end": Vector2(28105,380),
		"moving_width": 140.0,
		"upper_encounters": [
			{"kind":"prismaleta","position":Vector2(28580,225),"patrol":Vector2(28470,28740)},
			{"kind":"resonajo","position":Vector2(30820,285),"patrol":Vector2(30670,31060),"support":Rect2(30480,285,840,129)},
		],
		"lower_encounters": [
			{"spawn_index":6,"position":Vector2(29460,600),"patrol":Vector2(29280,29600)},
			{"kind":"geodin","position":Vector2(31040,600),"patrol":Vector2(30850,31220)},
		],
	},
	3: {
		"id": &"pasaje_de_resonancia", "bounds": Rect2(27400,150,3880,480),
		"entry": Vector2(27400,600), "exit": Vector2(31280,600),
		"remove_raised": [Rect2(28680,215,625,52)],
		"raised": [Rect2(30830,448,154,40),Rect2(30995,530,155,36)],
		"massif": [Rect2(27950,310,710,110),Rect2(28660,250,700,170),Rect2(29360,315,730,105),Rect2(30090,265,700,155)],
		"lower_obstacles": [Rect2(28480,554,160,46),Rect2(29810,556,165,44)],
		"crouch": Rect2(29180,420,180,116),
		"lower_steps": [Vector2(28360,600),Vector2(28560,554),Vector2(28740,600),
			Vector2(29090,600),Vector2(29450,600),Vector2(29700,600),Vector2(29890,556),Vector2(30100,600),Vector2(30580,600)],
		"upper_steps": [Vector2(28100,310),Vector2(28585,310),Vector2(28775,250),
			Vector2(29290,250),Vector2(29490,315),Vector2(30010,315),Vector2(30205,265),
			Vector2(30700,265),Vector2(30905,448),Vector2(31070,530)],
		"moving_id": &"cuevas_03_lift08", "moving_start": Vector2(27710,548), "moving_end": Vector2(27855,375),
		"moving_width": 140.0,
		"upper_encounters": [
			{"kind":"resonajo","position":Vector2(29030,250),"patrol":Vector2(28890,29200),"support":Rect2(28660,250,700,170)},
			{"kind":"esquirlin","position":Vector2(30420,265),"patrol":Vector2(30250,30630),"support":Rect2(30090,265,700,155)},
		],
		"lower_encounters": [
			{"kind":"geodin","position":Vector2(28850,600),"patrol":Vector2(28730,28990)},
			{"spawn_index":6,"position":Vector2(30480,600),"patrol":Vector2(30230,30670)},
		],
	},
}


static func apply(stage: ForestStage) -> void:
	if not stage._authored_campaign or stage.DEFINITION.world_id != "world_05" \
		or not PLANS.has(stage.DEFINITION.level_number):
		return
	var plan: Dictionary = PLANS[stage.DEFINITION.level_number].duplicate(true)
	var layout := stage.DEFINITION
	# El pie de toda la rama baja está en el suelo original continuo.
	# La unión de las regiones compactadas no permite inventar un puente
	# sobre una grieta obligatoria.
	var cursor: float = plan.entry.x
	for rect: Rect2 in layout.ground_sections:
		if rect.position.y==600.0 and rect.position.x<=cursor+1.0 and rect.end.x>cursor:
			cursor=rect.end.x
	if cursor<plan.exit.x:
		push_error("Cristal V2: falta continuidad del fondo %s"%plan.id)
		return
	for rect: Rect2 in plan.remove_raised:
		if not layout.raised_platforms.has(rect):
			push_error("Cristal V2: apoyo original desplazado %s"%rect)
			return
	var mover_index := -1
	if plan.has("moving_id"):
		for i in layout.moving_platforms.size():
			if layout.moving_platforms[i].platform_id == plan.moving_id:
				mover_index=i
				break
		if mover_index<0:
			push_error("Cristal V2: falta geoda histórica")
			return
	for rect: Rect2 in plan.remove_raised:
		layout.raised_platforms.erase(rect)
	for rect: Rect2 in plan.raised:
		layout.raised_platforms.append(rect)
	# Macizo sólido no atravesable, techo y suelo de dos salas. Las
	# discontinuidades de altura son peldaños reales, no rendijas.
	var solids: Array=plan.massif.duplicate()
	solids.append_array(plan.lower_obstacles)
	if plan.has("crouch"):
		solids.append(plan.crouch)
	for rect: Rect2 in solids:
		layout.recovery_platforms.append(rect)
	plan.solid=solids
	if mover_index>=0:
		var transport:=layout.moving_platforms[mover_index].duplicate() as MovingPlatformDefinition
		transport.start_position=plan.moving_start
		transport.end_position=plan.moving_end
		transport.width=plan.moving_width
		transport.travel_seconds=2.7
		transport.stop_seconds=2.0
		transport.tutorial=false
		layout.moving_platforms[mover_index]=transport
	stage.set_meta(META,plan)
	_summary(stage,plan)


static func _summary(stage: ForestStage, plan: Dictionary) -> void:
	var result: Array[Dictionary] = []
	for site: Dictionary in stage.get_meta(VARIATION, []):
		var low: Array = site.get("lower_steps", []).duplicate()
		if site.has("crouch_from"):
			low = [Vector2(site.crouch_from,600), Vector2(site.crouch_to,600)]
		if low.is_empty():
			low = [Vector2(lerpf(site.entry.x,site.exit.x,0.5),site.entry.y)]
		var upper: Array = site.upper_steps.duplicate()
		if site.has("moving_id"):
			upper.push_front(site.expect_start)
			upper.insert(1,site.moving_end)
		result.append({"id":site.id,"start":site.entry,"merge":site.exit,
			"paths":{"cornisas":upper,"fondo firme":low}})
	var branch: Array = plan.upper_steps.duplicate()
	if plan.has("moving_id"):
		branch.push_front(plan.moving_end)
		branch.push_front(plan.moving_start)
	result.append({"id":plan.id,"start":plan.entry,"merge":plan.exit,
		"paths":{"veta elevada":branch,"galería inferior":plan.lower_steps}})
	stage.set_meta(&"campaign_forks_v1",result)
	var first: Rect2=plan.massif.front()
	var last: Rect2=plan.massif.back()
	# Los pies altos jamás entran en la envolvente baja (ni viceversa);
	# los extremos de aparición/retorno son espacio común.
	var span:=last.end.x-first.position.x
	stage.set_meta(&"campaign_fork_routes_v2", [{
		"id":plan.id,"start":plan.entry,"merge":plan.exit,
		"routes":[
			{"id":&"galeria_ametista","territory":Rect2(first.position.x,-320.0,span,first.end.y+320.0),
				"waypoints":branch,"encounters":plan.upper_encounters},
			{"id":&"tunel_cuarzo","territory":Rect2(first.position.x,first.end.y,span,670.0-first.end.y),
				"waypoints":plan.lower_steps,"encounters":plan.lower_encounters},
		],
	}])


static func install(stage: ForestStage) -> void:
	var plan: Dictionary = stage.get_meta(META,{})
	if plan.is_empty():
		return
	ROUTE_ART.install_sites(stage,[plan],&"CrystalCampaignForkDecoration")
