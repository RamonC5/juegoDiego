extends RefCounted
const COMMON:=preload("res://game/features/levels/campaign_extension.gd")
const CROSS:=preload("res://game/features/levels/biomes/volcan_expansion_crossing.gd")
const PROFILES:=[
	["steps","vents","carrier","balance","gallery","climb"],
	["steam","linked","carrier","presses","climb","tide"],
	["gallery","tide","steam","break","vents","climb"]]
const NAMES:=[
	["Escalones de escoria","Dos respiraderos","Carro de cantera","Balancín frío","Galería de basalto","Últimos islotes"],
	["Cubierta de vapor","Prensas vinculadas","Carril de acero","Prensa alterna","Descenso y cornisa","Cuenca de presión"],
	["Cornisa y caldera","Marea de magma","Cobertura de vapor","Anclaje frágil","Respiraderos enlazados","Ascenso final"]]

static func lengths()->Array:
	return [31900,30900,30400]

static func install(stage:ForestStage,start_x:float,goal_x:float)->Dictionary:
	var phase:=stage.DEFINITION.level_number
	var chapters:Array[Dictionary]=[]
	var rest:Array[Vector2]=[Vector2(start_x+220,600)]
	var crossings:Array[Node2D]=[]
	var field:Node=(stage as CampaignStage).volcano_lava
	var measure:=float(lengths()[phase-1])/6
	for i in 6:
		var a:=start_x+measure*i
		var b:=a+measure
		var profile:=StringName(PROFILES[phase-1][i])
		var gap_length:=780.0+float((i+phase)%3)*70.0
		var gap_left:=a+measure*.49-gap_length*.5
		var gap_right:=gap_left+gap_length
		var small_gap:=122.0+float((i+phase)%2)*24
		var rubble_left:=a+measure*.19
		var rubble_right:=rubble_left+small_gap
		var after_x:=gap_right+(b-gap_right)*.53
		COMMON.add_ground(stage,Rect2(a,600,rubble_left-a,520))
		COMMON.add_ground(stage,Rect2(rubble_right,570 if i%2==0 else 610,gap_left-rubble_right-280,520))
		COMMON.add_ground(stage,Rect2(gap_left-280,600,280,520))
		field._add_pool(rubble_left,rubble_right,null)
		var crossing:=CROSS.new()
		crossing.name="CalderaV4%d"%i
		crossing.stage=stage
		crossing.left_bank=gap_left
		crossing.right_bank=gap_right
		crossing.profile=profile
		crossing.phase_number=3 if profile==&"tide" else phase
		crossing.ordinal=i
		stage.add_child(crossing)
		crossings.append(crossing)
		field._add_pool(gap_left,gap_right,crossing)
		COMMON.add_ground(stage,Rect2(gap_right,600,after_x-gap_right,520))
		var tail_gap:=122.0+float(i%2)*18
		field._add_pool(after_x,after_x+tail_gap,null)
		var last_gaps:Array[Vector2]=[Vector2(rubble_left,rubble_right),Vector2(after_x,after_x+tail_gap)]
		if i in [1,3,4] and b-after_x-tail_gap>1040:
			var last_gap:=b-650.0
			COMMON.add_ground(stage,Rect2(after_x+tail_gap,600,last_gap-after_x-tail_gap,520))
			field._add_pool(last_gap,last_gap+118.0,null)
			COMMON.add_ground(stage,Rect2(last_gap+118.0,600,b-last_gap-118.0,520))
			last_gaps.append(Vector2(last_gap,last_gap+118.0))
		else:
			COMMON.add_ground(stage,Rect2(after_x+tail_gap,600,b-after_x-tail_gap,520))
		# Cornisa de altura accesible y separada de la ruta obligatoria.
		var prize:=Vector2(gap_right+250,452)
		COMMON.add_ledge(stage,Rect2(prize.x-110,507,220,34))
		chapters.append({"id":StringName("volcan_v4_%d_%d"%[phase,i]),"name":NAMES[phase-1][i],
			"start":Vector2(a,600),"end":Vector2(b,600),"reward":prize,"mechanics":[profile,"tres cauces"],
			"tests":["salto y recuperación","colisión de lava","desembarco"],"crossing":crossing,
			"small_gaps":last_gaps})
		if i<5:
			rest.append(Vector2(b-250,600))
		# Una plaza en tierra real antes del cauce y otra con margen de
		# recuperación tras él. No invadir el portón o un farol.
		var kind: String = "magmalandra" if phase>=2 and i%3==1 else ("obsidionte" if phase>=3 and i%3==2 else ("forjillo" if i%2==0 else "carbonujo"))
		var ground:Rect2=Rect2(a,600,rubble_left-a,520)
		if i>0 and ground.size.x>600:
			COMMON.add_enemy(stage,kind,Vector2(ground.get_center().x+70,600),
				Vector2(a+200,ground.end.x-125),ground)
		if i%2==1 and i<5:
			COMMON.add_enemy(stage,"cenizal",Vector2(gap_right+530,500),Vector2(gap_right+430,gap_right+630))
		if i in [1,3]:
			COMMON.add_throwable(stage,Vector2(gap_right+35,573),1)
	field.pools.sort_custom(func(x:Dictionary,y:Dictionary):return float(x.left)<float(y.left))
	stage.set_meta(&"volcan_expansion_v4_crossings",crossings)
	return {"rest":rest,"chapters":chapters}
