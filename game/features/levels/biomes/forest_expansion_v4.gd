extends Node2D
## W1 V4, siete capítulos propios de cada aventura. Las coordenadas de las
## tablas se añaden a la anchura antigua, sin alterar los tramos V3 ni sus ID.
const EXTENSION_PATH := "res://game/features/levels/campaign_extension.gd"
const BRANCH := preload("res://game/features/levels/biomes/forest_expansion_branch.gd")
const LEDGE := preload("res://game/features/levels/biomes/forest_expansion_ledge.gd")
const VINE := preload("res://game/features/levels/biomes/forest_expansion_vine.gd")
const FINISH := preload("res://game/features/levels/biomes/forest_mechanism_finish.gd")
const TREE := preload("res://game/assets/textures/environments/bosque_esmeralda/canopy_tree_v001.png")
# [id, length, [gap start, end, mechanics]..., intermediate ground Y,
# reward, two/three independent family choices]. Final bank at y600.
const MAP := [
	[
		["sendero_brotes",3200,[[850,1080,"salto"],[1570,1930,"rebote"],[2490,3000,"raices"]],570,true,["lenguin","lenguin"]],
		["pulso_helechos",3500,[[620,1460,"pulso_doble"],[2130,3050,"pulso"]],560,true,["velaluz","lenguin"]],
		["lianas_dos_orillas",3500,[[580,1610,"liana"],[2160,3100,"liana_rebote"]],600,false,["bananeco","lenguin"]],
		["balance_arbol",3700,[[700,1650,"balance"],[2270,3180,"balance"]],550,false,["lenguin","velaluz"]],
		["semilla_presion",3200,[[600,1380,"presion"],[1940,2680,"presion"]],600,true,["lenguin","bananeco"]],
		["troncos_con_guia",3500,[[600,1760,"guia"],[2300,3040,"guia"]],570,true,["bananeco","velaluz"]],
		["copa_final",4000,[[650,1470,"flexion_rebote"],[2160,3190,"balance"]],600,true,["lenguin","velaluz"]],
	],[
		["ramon_raices",3500,[[920,1200,"salto"],[1720,2160,"rebote"],[2650,3070,"raices"]],600,true,["avellanin","lenguin"]],
		["tronco_serpenteante",3700,[[550,1830,"guia"],[2430,3180,"guia"]],550,true,["bananeco","velaluz"]],
		["bancos_contrapeso",3600,[[620,1580,"presion_rebote"],[2170,3050,"presion"]],600,false,["avellanin","lenguin","velaluz"]],
		["dosel_cazadores",3400,[[590,1480,"liana"],[2010,2960,"pulso"]],570,true,["bananeco","avellanin"]],
		["ramas_resistentes",3900,[[680,1710,"flexion_rebote"],[2420,3300,"flexion"]],550,false,["avellanin","lenguin","velaluz"]],
		["puente_trepa",3300,[[590,1460,"balance"],[2010,2900,"liana"]],600,false,["bananeco","lenguin"]],
		["la_cosecha",3800,[[630,1640,"pulso_doble"],[2300,2950,"rebote"]],560,true,["avellanin","velaluz"]],
	],[
		["ramaje_rafagas",3400,[[850,1770,"liana"],[2320,2950,"liana_rebote"]],550,true,["velaluz","lenguin"]],
		["copa_cede",3600,[[540,1590,"flexion_rebote"],[2040,3100,"flexion_doble"]],600,false,["avellanin","bananeco","lenguin"]],
		["troncos_huida",3800,[[650,1880,"guia"],[2490,3220,"guia"]],570,true,["velaluz","bananeco"]],
		["peso_doble",3500,[[600,1630,"balance"],[2140,2990,"presion"]],550,false,["trompiz","avellanin","lenguin"]],
		["raiz_viva",3700,[[700,1780,"presion"],[2420,3200,"presion"]],600,true,["bananeco","lenguin"]],
		["sinuosidad",3400,[[550,1470,"pulso_doble"],[2040,2930,"pulso_rebote"]],560,false,["velaluz","avellanin","lenguin"]],
		["claro_nudor",3600,[[630,1560,"balance"],[2200,2780,"liana"]],600,true,["trompiz","bananeco"]],
	],
]
var stage:ForestStage
var _ext:GDScript
var _atlas:AtlasTexture
var _tree_index:=0
var _serial:=0
var _movers:Array[Node2D]=[]
var _vines:Array[ForestSwingingVine]=[]
var _springs:Array[ForestSpringBranch]=[]

static func lengths()->Array:
	return [24600,25200,25000]

static func install(target:ForestStage,start_x:float,goal_x:float)->Dictionary:
	if target.DEFINITION.world_id!="world_01" or target.DEFINITION.level_number not in [1,2,3]:
		return {}
	var course:=new()
	course.name="BosqueV4ElBosqueVivo"
	course.stage=target
	course._ext=load(EXTENSION_PATH)
	target.add_child(course)
	return course._build(start_x,goal_x)

func _build(start_x:float,goal_x:float)->Dictionary:
	_atlas=AtlasTexture.new()
	_atlas.atlas=TREE
	_atlas.region=Rect2(25,127,1210,1009)
	_atlas.filter_clip=true
	var chapters:Array[Dictionary]=[]
	var rest:Array[Vector2]=[Vector2(start_x+380,600)]
	var phase:=stage.DEFINITION.level_number
	var origin:=start_x
	for index in MAP[phase-1].size():
		var design:Array=MAP[phase-1][index]
		var finish:=origin+float(design[1])
		var gaps:Array=design[2]
		var banks:Array[Rect2]=[]
		var cursor:=origin
		# La altura intermedia cambia en la isla sólida, no en la unión de
		# capítulos. Los fondos se especifican individualmente por vano.
		for i in gaps.size()+1:
			var end:=origin+float(gaps[i][0]) if i<gaps.size() else finish
			var y:=float(design[3]) if i==1 else 600.0
			var ground:=Rect2(cursor,y,end-cursor,1060-y)
			_ext.add_ground(stage,ground)
			banks.append(ground)
			if end-cursor>430:
				_tree(Vector2(cursor+(end-cursor)*.47,y),340.0+float((index+i)%3)*45.0,-7)
			if i<gaps.size():
				cursor=origin+float(gaps[i][1])
		var tests:Array[Dictionary]=[]
		var mechanics:Array[String]=[]
		for i in gaps.size():
			var gap:Array=gaps[i]
			var mode:=str(gap[2])
			tests.append(_gap(banks[i].end.x,banks[i+1].position.x,banks[i].position.y,
				banks[i+1].position.y,mode,index,i))
			mechanics.append(mode)
		# Una raíz de suelo lleva a un salto real, no rellena un vano.
		var obstacles:Array[Rect2]=[]
		if index==0:
			obstacles.append(_root(banks[0].position.x+610,600,108,52))
		else:
			var bank:=banks[0]
			if bank.size.x>520:
				obstacles.append(_root(bank.position.x+210,bank.position.y,112,64 if phase==3 else 48))
		var reward:=Vector2.INF
		if bool(design[4]):
			# Premio exclusivamente en rama fija: el objeto original mantiene
			# su coordenada de apoyo aunque cambie la rama de al lado.
			var at:=Vector2(banks[0].end.x-145,banks[0].position.y-148)
			_static_branch(at,142,false,banks[0].position.y,false)
			reward=at-Vector2(0,51)
		var fauna:Array[Vector2]=_enemies(banks,design[5],index)
		var chapter:Dictionary={"id":"bosque_v4_"+str(design[0]),"start":Vector2(origin,600),
			"end":Vector2(minf(finish,goal_x-70),600),"mechanics":mechanics,"tests":tests,
			"banks":banks,"roots":obstacles,"fauna":fauna}
		if reward!=Vector2.INF:
			chapter["reward"]=reward
		# Se declaran candidatos de reposo sobre el banco, nunca sobre la
		# rama móvil ni encima de la boca de un barranco.
		if index>0 and index<6 and index%2==0:
			rest.append(Vector2(origin+100,600))
		if index in [2,4] and banks[0].size.x>550:
			_ext.add_throwable(stage,Vector2(origin+90,600),2)
		chapters.append(chapter)
		origin=finish
	stage.biome_respawned.connect(_reset_after)
	return {"rest":rest,"chapters":chapters}

func _gap(left:float,right:float,left_y:float,right_y:float,mode:String,chapter:int,index:int)->Dictionary:
	var w:=right-left
	var floor:=Rect2(left,820,w,240)
	_ext.add_ground(stage,floor)
	var small:=w<420.0
	var rescue:Array[Node2D]=[]
	var step_width:=minf(125,w*.36)
	# Escaleras en los límites interiores. No introducir la salida dentro
	# del suelo sólido superior, y no crear un pasillo bajo varios vanos.
	rescue.append(_static_branch(Vector2(left+step_width*.5,731),step_width,false,820,true))
	rescue.append(_static_branch(Vector2(right-step_width*.5,731),step_width,true,820,true))
	rescue.append(_static_branch(Vector2(left+step_width*.5+20,643),step_width,false,820,true))
	rescue.append(_static_branch(Vector2(right-step_width*.5-20,643),step_width,true,820,true))
	# Los cinco mecanismos tienen comportamiento distinto, no una animación
	# de repisa sobre colisión fija. Los apoyos se escalonan en alturas y anchos.
	var count:=maxi(0,ceili(w/245.0)-1)
	if mode in ["presion","presion_rebote","pulso_doble","flexion_doble"]:
		count=maxi(2,count)
	elif mode!="salto":
		count=maxi(1,count)
	var supports:Array[Node2D]=[]
	var local_movers:Array[Node2D]=[]
	var local_vines:Array[ForestSwingingVine]=[]
	var major:=count/2
	var second:=mini(count-1,major+1)
	var guide_mode:=mode=="guia"
	var branches_y:=[526.0,557.0,505.0,550.0,526.0]
	for k in count:
		var ratio:=float(k+1)/float(count+1)
		var x:=left+w*ratio
		var y:float=branches_y[(k+chapter+index)%branches_y.size()]
		# Dejar paso amplio a pie y montado. Los apoyos estáticos de
		# rescate de los troncos guiados quedan por debajo de su recorrido.
		if guide_mode:y=587.0 if k%2==0 else 605.0
		if small:y=565.0
		var width:=minf(216.0,w/float(count+1)*.84)
		if stage.DEFINITION.level_number==2:width=minf(236.0,w/float(count+1)*.90)
		var at:=Vector2(x,y)
		var choice:=""
		if k==major:
			match mode:
				"rebote","liana_rebote":choice="rebote"
				"pulso","pulso_doble","pulso_rebote":choice="pulso"
				"balance":choice="balance"
				"presion","presion_rebote":choice="presion"
				"flexion","flexion_rebote","flexion_doble":choice="flexion"
		elif k==second:
			match mode:
				"pulso_doble":choice="pulso"
				"presion","presion_rebote":choice="presion"
				"flexion_doble":choice="flexion"
				"flexion_rebote","pulso_rebote":choice="rebote"
		if mode=="presion_rebote" and k==0 and count>=3 and k!=major and k!=second:
			choice="rebote"
		var body:Node2D
		if choice=="rebote":
			body=_spring(at)
		elif not choice.is_empty():
			var mover:=_moving(at,width,choice,chapter+index+k)
			local_movers.append(mover)
			body=mover
		else:
			body=_static_branch(at,width,(k+index)%2==1,820,false)
		supports.append(body)
	if local_movers.size()==2 and local_movers[0].mode=="presion" and local_movers[1].mode=="presion":
		local_movers[0].partner=local_movers[1]
		local_movers[1].partner=local_movers[0]
	if guide_mode:
		var travel:Array[Vector2]=[Vector2(left+112,left_y-55),
			Vector2(left+w*.34,470.0-float(chapter%3)*16),
			Vector2(left+w*.67,515.0+float(index%2)*18),Vector2(right-112,right_y-55)]
		var moving:=_moving(travel[0],210,"guia",chapter+index,travel)
		local_movers.append(moving)
		# La fibra fija pertenece a las mismas coordenadas de las dos
		# horquillas; el propio cuerpo dibuja la unión de cable y tirantes.
		_tree(Vector2(left+90,820),690,-5)
		_tree(Vector2(right-90,820),690,-5)
		FINISH.hanging_anchor(self,Vector2(left+90,265),152,1)
		FINISH.hanging_anchor(self,Vector2(right-90,265),152,-1)
	if mode.begins_with("liana"):
		var vine_count:=2 if w<1000 else 3
		for i in vine_count:
			var x:=left+w*float(i+1)/float(vine_count+1)
			var vine=VINE.new()
			vine.stage=stage
			vine.name=_name("Liana")
			vine.position=Vector2(x,223.0+float(i%2)*17.0)
			vine.length=265.0+float((chapter+i)%3)*18.0
			vine.swing_amplitude=.30+float(i%2)*.05
			vine.phase_offset=PI*.5*float(i)+float(chapter)*.47
			vine.deliberate_grip=true
			if stage.DEFINITION.level_number==3:
				vine.gust_side=1.0 if i%2==0 else -1.0
				vine.gust_offset=float(i)*2.1
			vine.z_index=-1
			stage.add_child(vine)
			stage.player.swinging_vines.append(vine)
			_vines.append(vine)
			local_vines.append(vine)
			FINISH.hanging_anchor(self,vine.position,182.0,1.0 if i%2==0 else -1.0)
			_tree(Vector2(x,820),700,-5)
	return {"mode":mode,"left":Vector2(left,left_y),"right":Vector2(right,right_y),
		"supports":supports,"movers":local_movers,"vines":local_vines,"rescue":rescue,"floor":floor}

func _name(prefix:String)->String:
	_serial+=1
	return "BosqueV4_%s_%03d"%[prefix,_serial]

func _root(x:float,y:float,width:float,height:float)->Rect2:
	var rect:=Rect2(x-width*.5,y-height,width,height+5)
	var body=LEDGE.new()
	body.name=_name("Raiz")
	body.position=rect.position
	body.dimensions=rect.size
	body.is_ground=true
	body.z_index=-1
	body.timber_light=Color("d2c49b")
	stage.add_child(body)
	return rect

func _static_branch(at:Vector2,width:float,mirror:bool,root_y:float,rescue:bool)->Node2D:
	var rect:=Rect2(at-Vector2(width*.5,0),Vector2(width,28))
	var body=LEDGE.new()
	body.name=_name("Rescate" if rescue else "Horquilla")
	body.position=rect.position
	body.dimensions=rect.size
	body.mirrored=mirror
	body.timber_light=Color("c4bb91") if rescue else Color.WHITE
	body.z_index=-2 if rescue else -1
	stage.DEFINITION.raised_platforms.append(rect)
	stage.add_child(body)
	body.set_meta(&"forest_expansion_feet",at)
	if not rescue:
		_tree(Vector2(at.x+width*.39*(1 if mirror else -1),root_y),maxf(242,(root_y-at.y)*2.05),-5)
	return body

func _spring(at:Vector2)->ForestSpringBranch:
	var body:=ForestSpringBranch.new()
	body.name=_name("Rebote")
	body.stage=stage
	body.position=at
	body.illustrated_limb=true
	body.anchor_side=-1.0
	body.teaches_recovery=true
	stage.add_child(body)
	_springs.append(body)
	_tree(Vector2(at.x-60,820),maxf(290,(820-at.y)*2.05),-5)
	return body

func _moving(at:Vector2,width:float,mode:String,variation:int,guide:Array[Vector2]=[])->Node2D:
	var body=BRANCH.new()
	body.name=_name(mode)
	body.stage=stage
	body.position=at
	body.width=width
	body.mode=mode
	body.period=2.9+float(variation%3)*.28
	body.amplitude=([45.0,54.0,62.0][variation%3] if mode=="pulso" else 70.0)
	body.phase_offset=float(variation%4)*.69
	body.guide=guide
	body.anchor=Vector2(at.x-width*.38,at.y+105)
	if mode=="guia":
		body.anchor=Vector2(at.x,265)
		body.phase_offset=0.0
	else:
		var root:=Vector2(at.x-width*.38,820)
		if mode=="balance":
			root.x=at.x
			var brace:=Sprite2D.new()
			brace.texture=FINISH.BRACE
			brace.position=at+Vector2(0,38)
			brace.scale=Vector2.ONE*(120.0/FINISH.BRACE.get_width())
			brace.z_index=-2
			add_child(brace)
		_tree(root,maxf(300,(820-at.y)*2.05),-5)
	stage.add_child(body)
	_movers.append(body)
	return body

func _tree(at:Vector2,height:float,depth:int)->void:
	height*=float([.94,1.08,1.0,1.12][_tree_index%4])
	var art:=Sprite2D.new()
	art.texture=_atlas
	art.position=at-Vector2(0,height*.5)
	art.scale=Vector2.ONE*height/_atlas.region.size.y
	art.flip_h=_tree_index%2==1
	art.modulate=[Color.WHITE,Color("e5dfc4"),Color("c8d6b3")][_tree_index%3]
	art.z_index=depth
	_tree_index+=1
	add_child(art)

func _enemies(banks:Array[Rect2],families:Array,chapter:int)->Array[Vector2]:
	var positions:Array[Vector2]=[]
	var candidates:Array[Rect2]=[]
	if chapter>0:candidates.append(banks[0])
	candidates.append(banks[1])
	if banks.size()>3:candidates.append(banks[2])
	if chapter<6:candidates.append(banks.back())
	else:
		# Claro terminal sin ningún enemigo que pueda patrullar por la puerta.
		if candidates.size()<families.size():candidates.insert(0,banks[0])
	for i in families.size():
		var bank:=candidates[i%candidates.size()]
		var x:=bank.position.x+bank.size.x*(.52 if i<candidates.size() else .72)
		var kind:=str(families[i])
		var at:=Vector2(x,bank.position.y)
		var support:=bank
		if kind=="bananeco":
			at.y-=166
			var deck:Node2D=_static_branch(at,192,false,bank.position.y,false)
			support=Rect2(deck.position,Vector2(192,28))
		elif kind=="velaluz":
			at.y-=102
			support=Rect2()
		var half:=minf(110.0,bank.size.x*.25)
		if kind=="bananeco":half=60.0
		_ext.add_enemy(stage,kind,at,Vector2(x-half,x+half),support)
		positions.append(at)
	return positions

func _reset_after(at:Vector2)->void:
	for moving in _movers:
		if moving._max_x>=at.x:moving.reset_motion()
	for spring in _springs:
		if spring.position.x>=at.x:spring.reset_motion()
	for vine in _vines:
		if vine.position.x>=at.x:vine.reset_cycle()
