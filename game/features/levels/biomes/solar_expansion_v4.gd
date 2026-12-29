extends RefCounted
## La pirámide continúa tras el patio que antes acababa en el portón.
## Cada capítulo tiene dos situaciones de autoría y terreno conectivo
## de distinta altura. Nada modifica la misión, salas o bifurcaciones V3.
const MOVE:=preload("res://game/features/levels/biomes/solar_expansion_mover.gd")
const PRESS:=preload("res://game/features/levels/biomes/solar_expansion_press.gd")
const ROCK:=preload("res://game/features/levels/biomes/solar_expansion_rock.gd")
const VIS:=preload("res://game/features/levels/biomes/solar_ruins_art.gd")
const V2:=preload("res://game/features/levels/biomes/solar_ruins_v2_art.gd")
const GALLERY:=preload("res://game/features/levels/biomes/solar_gallery_v2.gd")
const HELPER:="res://game/features/levels/campaign_extension.gd"
const PLANS:=[
	[
		["estela_umbral",3500,[["S",1120,520,600,550],["S",2400,480,555,600]], [2,2,1,2]],
		["pozo_del_sol",3600,[["G",540,480,600,430],["G",2100,510,570,410]], [4,0,4,1]],
		["canal_de_estelas",3700,[["R",420,930,575,575],["R",2110,1020,600,600]], [3,2,3,1]],
		["torno_del_patio",3700,[["T",540,510,600,440],["T",2100,490,575,455]], [0,4,0,2]],
		["galeria_de_sedimento",3800,[["S",680,520,560,510],["A",2350,260,600,600]], [1,3,1,0]],
		["reloj_de_arenisca",3800,[["E",580,660,600,535],["R",2260,900,570,570]], [2,4,2,3]],
		["umbral_del_compas",3900,[["T",500,490,600,455],["P",2580,260,600,600]], [0,1,2,5]],
	],
	[
		["boca_de_la_cantera",3400,[["S",1080,535,600,500],["A",2390,280,600,600]], [3,2,3,2]],
		["vasos_del_desierto",3500,[["G",440,540,600,410],["G",2040,480,570,445]], [4,0,4,1]],
		["friso_movil",3400,[["T",520,510,600,470],["E",2170,580,545,490]], [0,1,0,4]],
		["cantera_rodante",3500,[["R",440,960,545,545],["A",2050,200,600,600],["P",2390,260,600,600]], [3,3,2,0]],
		["nicho_del_escarabajo",3500,[["A",570,330,600,600],["E",2010,650,565,465]], [1,0,3,4]],
		["contrapesos_del_cauce",3600,[["E",620,620,600,530],["T",2180,510,570,430]], [4,0,4,2]],
		["puerta_de_luz",3600,[["P",550,250,600,600],["R",1800,900,600,600]], [0,1,3,5]],
	],
	[
		["escalera_del_calendario",3300,[["E",960,580,600,525],["T",2120,490,570,430]], [2,4,0,2]],
		["camara_de_la_pesa",3350,[["P",630,250,530,530],["P",2040,280,600,600],["A",2700,235,600,600]], [0,1,0,4]],
		["conducto_del_sol",3300,[["R",430,920,580,580],["A",1640,210,600,600],["T",2090,500,600,455]], [3,2,0,1]],
		["azotea_del_eclipse",3400,[["S",440,680,600,530],["G",2010,490,580,425]], [2,3,2,4]],
		["doble_cabrestante",3350,[["E",440,690,600,515],["T",2010,510,550,410]], [4,0,4,0]],
		["vestibulo_del_equinoccio",3400,[["P",530,250,540,540],["P",2390,270,600,600]], [1,0,1,2]],
		["umbral_del_observatorio",4400,[["R",420,1050,600,600],["S",2180,520,555,520],["A",3300,280,600,600]], [3,2,1,5]],
	],
]
const MECH:={"S":"losa lastrada","G":"surtidor de arena","T":"torno de presión","E":"contrapesos encadenados","P":"prensa con retén","R":"piedra rodante","A":"dintel bajo/alto"}
const ROSTER:=[["arcilon","dunizco","tablizo"],["dunizco","arcilon","pilastron","tablizo"],["solrueda","arcilon","dunizco","pilastron","tablizo"]]

static func lengths()->Array:
	return [26000,24500,24500]

static func install(stage:ForestStage,start_x:float,goal_x:float)->Dictionary:
	var h:=load(HELPER) as GDScript
	var phase:=stage.DEFINITION.level_number
	var definitions:Array=PLANS[phase-1]
	var chapters:Array[Dictionary]=[]
	var tests:Array[Dictionary]=[]
	var camera_sites:Array[Dictionary]=[]
	var rest:Array[Vector2]=[Vector2(start_x+420,600)]
	var cursor:=start_x
	var mural:=load("res://game/assets/textures/remaster/mural.webp") as Texture2D
	var relief:=load(VIS.RELIEF_PATH) as Texture2D
	var plate := GALLERY.ILLUSTRATION.load_phase(phase)
	for c in definitions.size():
		var plan:Array=definitions[c]
		var span:=float(plan[1])
		var end:=cursor+span
		var name_id:=StringName("ruinas_v4_"+str(plan[0]))
		var chapter:Dictionary={"id":name_id,"start":cursor,"end":end,"mechanics":[],"tests":["contacto","recepción y retorno","ritmo activo","fauna y pausa"]}
		var banks:Array[Rect2]=[]
		var obstacles:Array[Dictionary]=[]
		var x:=cursor
		var y:=600.0
		if c==0:
			# Banco amplio sin subida, premio, fauna ni trampa en el farol.
			_bank(h,stage,Rect2(x,600,840,520),banks)
			x+=840
		var ret:Array=plan[2]
		for k in ret.size():
			var challenge:Array=ret[k]
			var mode:=str(challenge[0])
			var left:=cursor+float(challenge[1])
			var width:=float(challenge[2])
			var left_y:=float(challenge[3])
			var right_y:=float(challenge[4])
			_terraces(h,stage,x,left,y,left_y,0.0 if c==0 and k==0 else _crest(phase,c,k),banks)
			var site:=_challenge(h,stage,name_id,k,phase,c,mode,left,width,left_y,right_y,banks)
			obstacles.append(site)
			camera_sites.append(site)
			chapter.mechanics.append(MECH[mode])
			x=left+width
			y=right_y
		if c==definitions.size()-1:
			# Despeje del portón y su muro real. Nada que golpee en esos pies.
			var clear_x:=goal_x-520.0
			_terraces(h,stage,x,clear_x,y,600.0,0.0,banks)
			_bank(h,stage,Rect2(clear_x,600,end-clear_x,520),banks)
		else:
			_terraces(h,stage,x,end,y,600.0,_crest(phase,c,2),banks)
		_gallery(stage,cursor,span,phase,c,plan[3],mural,relief,plate)
		if c in [1,3,4,5]:
			var reward:=_reward(h,stage,banks,cursor,goal_x)
			if reward.is_finite():
				chapter.reward=reward
		_enemies(h,stage,banks,obstacles,phase,c,rest[0].x,goal_x,chapter.get("reward",Vector2.INF))
		chapters.append(chapter)
		tests.append({"id":name_id,"start":cursor,"end":end,"banks":banks,"obstacles":obstacles})
		cursor=end
	stage.set_meta(&"ruins_expansion_challenges_v4",tests)
	stage.set_meta(&"ruins_expansion_camera_v4",camera_sites)
	return {"rest":rest,"chapters":chapters}

static func _crest(phase:int,c:int,k:int)->float:
	return float([0,44,-34,58,-42,25,48,-30][posmod(phase*3+c*2+k,8)])

static func _bank(h:GDScript,stage:ForestStage,rect:Rect2,banks:Array[Rect2])->void:
	if rect.size.x<=1.0:
		return
	h.add_ground(stage,rect)
	banks.append(rect)

static func _terraces(h:GDScript,stage:ForestStage,x0:float,x1:float,y0:float,y1:float,crest:float,banks:Array[Rect2])->void:
	var distance:=x1-x0
	if distance<=1.0:
		return
	var n:=maxi(2 if absf(y1-y0)>2.0 else 1,ceili(distance/360.0))
	n=maxi(n,ceili(absf(y1-y0)/70.0)+1)
	if distance<160.0:
		n=1
	for i in n:
		var f:=float(i)/float(maxi(1,n-1))
		var y:=lerpf(y0,y1,f)
		if i>0 and i<n-1:
			y+=sin(PI*f)*crest
		var left:=lerpf(x0,x1,float(i)/float(n))
		var right:=lerpf(x0,x1,float(i+1)/float(n))
		_bank(h,stage,Rect2(left,y,right-left,1120-y),banks)

static func _challenge(h:GDScript,stage:ForestStage,id:StringName,index:int,phase:int,chapter:int,mode:String,left:float,width:float,left_y:float,right_y:float,banks:Array[Rect2])->Dictionary:
	var site_id:=StringName(str(id)+"_"+str(index+1))
	var site:Dictionary={"id":site_id,"mode":mode,"left":Vector2(left,left_y),"right":Vector2(left+width,right_y),"bounds":Rect2(left-115,minf(left_y,right_y)-170,width+230,500),"rescue":[],"moving_ids":[],"expansion_v4":true}
	if mode in ["S","G","T","E"]:
		var pit_y:=720.0
		var bottom:=Rect2(left,pit_y,width,400)
		h.add_ground(stage,bottom)
		site.rescue.append(bottom)
		var movers:Array[ForestMovingPlatform]=[]
		var count:=3 if mode=="S" and width>=650 else (2 if mode in ["S","E"] else 1)
		for k in count:
			var frac:=float(k+1)/float(count+1)
			var cx:=left+width*frac
			var from:=Vector2(cx,lerpf(left_y,right_y,frac))
			var to:=from
			var deck_width:=156.0 if count>=2 else 182.0
			var travel:=1.3
			var stop:=0.85
			match mode:
				"S":
					from.y=maxf(520.0,from.y-18.0)
					to.y=from.y+float([73,91,104][posmod(k+chapter,3)])
					deck_width=143.0 if count==3 else 162.0
				"G":
					from.y=left_y+44.0
					to.y=right_y+4.0
					stop=0.93
					travel=1.35+0.12*float(index)
				"T":
					from=Vector2(left+130,left_y+25)
					to=Vector2(left+width-130,right_y+3)
					travel=1.65+0.18*float(phase-1)+0.13*float(index)
				"E":
					from=Vector2(cx+(-23.0 if k==0 else 23.0),left_y+40.0 if k==0 else right_y+104.0)
					to=Vector2(cx+(23.0 if k==0 else -23.0),maxf(420.0,left_y-103.0) if k==0 else right_y+6.0)
					travel=1.65+0.1*float(index)
					stop=0.90
			var def:=MovingPlatformDefinition.new()
			def.platform_id=StringName(str(site_id)+"_deck_"+str(k))
			def.display_name=MECH[mode]
			def.start_position=from
			def.end_position=to
			def.width=deck_width
			def.travel_seconds=travel
			def.stop_seconds=stop
			var mover:=MOVE.new()
			mover.name=String(def.platform_id)
			mover.stage=stage
			mover.definition=def
			mover.mode=mode
			mover.group_x=left+width*.5
			mover.pit_y=pit_y
			mover.phase_offset=2.1*float(k) if mode=="E" else 0.32*float(index) if mode=="G" else 0.0
			stage.DEFINITION.moving_platforms.append(def)
			stage.add_child(mover)
			stage.moving_platforms.append(mover)
			movers.append(mover)
			site.moving_ids.append(def.platform_id)
			if mode!="G":
				var track:=Node2D.new()
				track.name="Carril_"+String(def.platform_id)
				track.z_index=-3
				stage.add_child(track)
				track.draw.connect(V2._draw_transport_track.bind(track,mover,site.bounds,site_id,stage))
		site.movers=movers
	else:
		# Canal o cámara: suelo realmente continuo desde el estribo hasta
		# la salida, con la trampa actuando encima, no bajo un suelo falso.
		var floor_rect:=Rect2(left,left_y,width,1120-left_y)
		h.add_ground(stage,floor_rect)
		if mode=="R":
			var rock:=ROCK.new()
			rock.name="Piedra_"+String(site_id)
			rock.position=Vector2(left,left_y)
			rock.stage=stage
			rock.channel_width=width
			rock.reverse=posmod(phase+chapter+index,3)==0
			rock.speed=228.0+12.0*float(phase)+8.0*float(index)
			stage.add_child(rock)
			site.rock=rock
			for f:float in [0.33,0.68]:
				var refuge:=Rect2(left+width*f-68,left_y-97,136,35)
				h.add_ledge(stage,refuge)
				_pier(stage,refuge,left_y)
		elif mode=="P":
			var press:=PRESS.new()
			press.name="Prensa_"+String(site_id)
			press.position=Vector2(left+width*.5,left_y)
			press.stage=stage
			press.manual=(phase==1 or (phase==3 and chapter==5 and index==1))
			press.offset=0.82*float(index)
			stage.add_child(press)
			site.press=press
		else:
			# Masa superior de la bóveda de protección: corta el rayo
			# físico de la tela que persigue. El hueco inferior sigue
			# midiendo 65px; por arriba es posible el salto doble.
			var rise:=175.0 if (phase==2 and chapter==3) or (phase==3 and chapter in [1,2]) else 106.0
			var lintel:=Rect2(left+18,left_y-rise,width-36,rise-65.0)
			h.add_ground(stage,lintel)
			_pier(stage,lintel,left_y)
			site.lintel=lintel
	return site

static func _pier(stage:ForestStage,rect:Rect2,floor_y:float)->void:
	var art:=Node2D.new()
	art.position=rect.position
	art.z_index=-3
	stage.add_child(art)
	art.draw.connect(_paint_pier.bind(art,rect.size,floor_y-rect.position.y))

static func _paint_pier(art:Node2D,size:Vector2,depth:float)->void:
	var entries:Array=[]
	for x:float in [24.0,size.x-24.0]:
		V2._pier(entries,x,size.y-5,depth,27.0,0.78)
	V2._backstone_batch(art,entries)

static func _gallery(stage:ForestStage,x:float,width:float,phase:int,c:int,styles:Array,mural:Texture2D,relief:Texture2D,plate:Texture2D)->void:
	var n:=styles.size()
	var w:=width/float(n)
	for i in n:
		var panel:=Node2D.new()
		panel.name="AnexoSolar_%d_%d"%[c,i]
		panel.position=Vector2(x+w*float(i),0)
		panel.z_index=-6
		stage.add_child(panel)
		panel.draw.connect(_paint_gallery.bind(panel,w,phase,c*4+i,int(styles[i]),int(styles[i+1]) if i+1<n else GALLERY.COURTYARD,mural,relief,plate,i==n-1 and c==6))

static func _paint_gallery(panel:Node2D,width:float,phase:int,index:int,style:int,next:int,mural:Texture2D,relief:Texture2D,plate:Texture2D,last:bool)->void:
	var ink:Color=[Color("c4ac9f"),Color("c29b82"),Color("9695ab")][phase-1]
	# La pared del recinto continúa detrás de los fosos. Usar recortes
	# del mismo relieve en escala fija, sin la ventana brillante bajo
	# la pared a y600 que haría parecer la cámara una lámina suspendida.
	var y:=594.0
	while y<1120.0:
		var height:=minf(125.0,1120.0-y)
		var x:=0.0
		while x<width:
			var w:=minf(250.0,width-x)
			var src:=Rect2(15+float(posmod(floori(x/250)+index,3))*246.0,720,w*.90,height*.90)
			panel.draw_texture_rect_region(relief,Rect2(x,y,w,height),src,ink.darkened(0.61))
			x+=w
		y+=height
	if style in [GALLERY.COURTYARD,GALLERY.SHAFT,GALLERY.SANCTUARY]:
		GALLERY.open_bay(panel,mural,width,ink,phase,style,last,next,index)
	elif style in [GALLERY.WINDOW,GALLERY.BREACH]:
		GALLERY.masked_window(panel,mural,width,ink.darkened(0.13),style==GALLERY.BREACH,index)
	else:
		GALLERY.chamber_recess(panel, mural, plate, width, ink, phase, width, Vector2i(0, 1))

static func _reward(h:GDScript,stage:ForestStage,banks:Array[Rect2],start:float,goal:float)->Vector2:
	var candidates:Array[Rect2]=[]
	for rect:Rect2 in banks:
		if rect.size.x>=235 and rect.get_center().x>start+500 and rect.get_center().x<goal-850.0:
			candidates.append(rect)
	if candidates.is_empty():
		return Vector2.INF
	candidates.sort_custom(func(a:Rect2,b:Rect2)->bool:return a.size.x>b.size.x)
	var base:Rect2=candidates.front()
	var ledge:=Rect2(base.get_center().x-76,base.position.y-145,152,36)
	h.add_ledge(stage,ledge)
	_pier(stage,ledge,base.position.y)
	return Vector2(ledge.get_center().x,ledge.position.y-35.0)

static func _enemies(h:GDScript,stage:ForestStage,banks:Array[Rect2],obstacles:Array[Dictionary],phase:int,chapter:int,safe:float,goal:float,reward:Vector2)->void:
	var kinds:Array=ROSTER[phase-1]
	var count:=2 if chapter in [2,4,6] else 1
	var candidates:Array[Rect2]=[]
	for rect:Rect2 in banks:
		var x:=rect.get_center().x
		var clear:=true
		for site:Dictionary in obstacles:
			var margin:=300.0 if str(site.mode) in ["S","G","T","E"] else 180.0
			if x>float(site.left.x)-margin and x<float(site.right.x)+margin:
				clear=false
				break
		if clear and rect.size.x>=220 and absf(x-safe)>760 and x<goal-900 and (not reward.is_finite() or absf(x-reward.x)>210):
			candidates.append(rect)
	candidates.sort_custom(func(a:Rect2,b:Rect2)->bool:return a.size.x>b.size.x)
	var used:Array[float]=[]
	for slot in count:
		var bank:=Rect2()
		for candidate:Rect2 in candidates:
			var x:=candidate.get_center().x
			if not used.any(func(other:float)->bool:return absf(x-other)<600.0):
				bank=candidate
				break
		if not bank.has_area():
			continue
		var x:=bank.get_center().x
		var kind:=str(kinds[posmod(chapter+slot*2, kinds.size())])
		# No duplicar tela emisora en el pozo final de la misma aventura:
		# la otra plaza ofrece el duelo aéreo; aquí prima el mecanismo.
		if phase==3 and chapter==1 and slot==0:
			kind="tablizo"
		elif kind=="tablizo" and (chapter>=5 or phase==3 and chapter==4):
			kind=str(kinds[0])
		var at:=Vector2(x,bank.position.y-(100.0 if kind=="tablizo" else 0.0))
		var travel:=minf(108.0,bank.size.x*.34)
		# Su plaza es un banco fuera de la zona de recepción; la IA V8
		# mantiene su dominio físico y no frenamos su persecución.
		h.add_enemy(stage,kind,at,Vector2(x-travel,x+travel),bank)
		used.append(x)
		if kind in ["pilastron","solrueda"] or (chapter in [2,5] and slot==0):
			h.add_throwable(stage,Vector2(x-travel-9.0,bank.position.y),3)
