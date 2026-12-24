extends RefCounted
## Continuación de las cornisas históricas: ahora tienen destino y descenso.
## Se conserva el suelo de reunión y la geometría de misión. Sólo W5.
const META := &"crystal_campaign_forks"
const VARIATION := &"crystal_route_variation"
const ROUTE_ART := preload("res://game/features/levels/biomes/crystal_route_art.gd")

# No se alteran los transportes ni las cornisas de resonancia obligatorios.
# Las alturas describen pies y superficies reales en coordenadas compactadas.
const PLANS := {
	1: {
		"id": &"veta_de_amatista", "bounds": Rect2(6270,310,1600,302),
		"entry": Vector2(6270,600), "exit": Vector2(7870,600),
		"raised": [Rect2(7410,330,228,45), Rect2(7655,452,155,44)],
		"upper_steps": [Vector2(6415,515), Vector2(6680,430), Vector2(7090,345),
			Vector2(7300,345), Vector2(7520,330), Vector2(7730,452)],
		"lower_steps": [Vector2(6810,600), Vector2(7440,600)],
	},
	2: {
		"id": &"muelle_de_geoda", "bounds": Rect2(17190,270,2180,342),
		"entry": Vector2(17190,600), "exit": Vector2(19370,600),
		"raised": [Rect2(18925,325,195,43), Rect2(19145,450,152,42)],
		"upper_steps": [Vector2(17425,515), Vector2(17690,430), Vector2(18050,345),
			Vector2(18290,345), Vector2(19015,325), Vector2(19215,450)],
		"lower_steps": [Vector2(17940,600), Vector2(18780,600)],
		"moving_id": &"cristal_bifurcacion_05_02",
		"moving_start": Vector2(18485,357), "moving_end": Vector2(18835,306),
		"moving_width": 140.0, "board_step": 3,
	},
	3: {
		"id": &"pasaje_de_resonancia", "bounds": Rect2(24430,270,1960,342),
		"entry": Vector2(24430,600), "exit": Vector2(26390,600),
		"raised": [Rect2(26060,318,160,40), Rect2(26205,444,116,38)],
		"upper_steps": [Vector2(24660,515), Vector2(24920,430), Vector2(25290,345),
			Vector2(25535,345), Vector2(26145,318), Vector2(26265,444)],
		"lower_steps": [Vector2(25100,600), Vector2(25920,600)],
		"moving_id": &"cristal_bifurcacion_05_03",
		"moving_start": Vector2(25705,305), "moving_end": Vector2(25965,305),
		"moving_width": 138.0, "board_step": 3,
	},
}


static func apply(stage: ForestStage) -> void:
	if not stage._authored_campaign or stage.DEFINITION.world_id != "world_05" \
		or not PLANS.has(stage.DEFINITION.level_number):
		return
	var plan: Dictionary = PLANS[stage.DEFINITION.level_number].duplicate(true)
	var layout := stage.DEFINITION
	# Comprobar la cota de entrada histórica y el suelo común. Si se recorta
	# de nuevo la campaña, no fabricar una bifurcación sobre una llave.
	var entry_ground: bool = layout.ground_sections.any(func(r: Rect2):
		return r.position.y == plan.entry.y and r.position.x <= plan.entry.x and r.end.x >= plan.exit.x)
	if not entry_ground:
		push_error("Cristal: la garganta ha cambiado de posición %s" % plan.id)
		return
	for rect: Rect2 in plan.raised:
		layout.raised_platforms.append(rect)
	if plan.has("moving_id"):
		var transport := MovingPlatformDefinition.new()
		transport.platform_id = plan.moving_id
		transport.display_name = "Geoda de resonancia"
		transport.start_position = plan.moving_start
		transport.end_position = plan.moving_end
		transport.width = plan.moving_width
		transport.travel_seconds = 3.2 if layout.level_number == 2 else 2.4
		transport.stop_seconds = 2.0
		transport.tutorial = false
		layout.moving_platforms.append(transport)
	stage.set_meta(META, plan)
	_summary(stage, plan)


static func _summary(stage: ForestStage, new_site: Dictionary) -> void:
	# La lista común no es un sistema de física ni un nuevo guardado. Las
	# dos cámaras anteriores conservan sus propios contratos y scripts.
	var result: Array[Dictionary] = []
	var lower_names := {"mica_hendida":"fondo de mica", "arco_de_amatista":"bajo el arco",
		"estratos_gemelos":"bancos y suelo", "ascenso_diagonal":"bajo la veta",
		"tridente_de_cuarzo":"entre crestas", "coda_de_cornisas":"suelo bajo la coda"}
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
			"paths":{"cornisas":upper, lower_names.get(String(site.id),"fondo firme"):low}})
	var branch: Array = new_site.upper_steps.duplicate()
	if new_site.has("moving_id"):
		branch.insert(new_site.board_step+1,new_site.moving_start)
		branch.insert(new_site.board_step+2,new_site.moving_end)
	result.append({"id":new_site.id,"start":new_site.entry,"merge":new_site.exit,
		"paths":{"veta elevada":branch,"galería inferior":new_site.lower_steps}})
	stage.set_meta(&"campaign_forks_v1",result)


static func install(stage: ForestStage) -> void:
	var plan: Dictionary = stage.get_meta(META,{})
	if plan.is_empty():
		return
	# La misma terminación de cuarzo, raíces minerales y veta conductora
	# que las galerías 0.45, en un grupo separado de la autoría anterior.
	ROUTE_ART.install_sites(stage,[plan],&"CrystalCampaignForkDecoration")
