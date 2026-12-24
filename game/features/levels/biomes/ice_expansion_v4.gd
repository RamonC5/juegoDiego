extends Node2D
## Cumbres V4: siete capítulos encadenados tras la ruta V3 intacta.
## Cada célula tiene orillas propias y terreno/mecanismo de contacto real.
const SURFACE := preload("res://game/features/levels/biomes/ice_surface_art.gd")
const LEDGE := preload("res://game/features/levels/painted_ledge.gd")
const ALCOVE := preload("res://game/features/levels/biomes/ice_icicle_alcove.gd")
const MACHINE := preload("res://game/features/levels/biomes/ice_expansion_machine.gd")
const WEATHER := preload("res://game/features/levels/biomes/ice_expansion_weather.gd")
const H := "res://game/features/levels/campaign_extension.gd"

const TITLES := [
 ["Vega del hielo corrido","Cruce al viento","Trineos del espolón","Barranco de contrapesos","Escarcha quebrada","Pico de ráfagas","Mirador de Ventisca"],
 ["Umbral de la gruta","Columnas de agujas","Pozo de las pesas","Labio del hielo azul","Cueva de placas dobles","Cañón fracturado","Arco de salida"],
 ["Grietas de la cresta","Primer alud","Escalones de rescate","Paso de los contrapesos","Cornisa de esquirlas","Tormenta de hielo corrido","Descenso de Ventisquín"]]
const SPINE := [[600,500,680,600,440,615,525,600],
 [600,680,475,600,485,710,510,600],
 [600,400,675,600,405,700,425,600]]
const PLAN := [
 [
  [["grade",900],["favor",950],["balance",1100],["gap",850],["boost",1050],["grade",900]],
  [["opp",900],["grade",1000],["balance",1200],["pulse",1050],["gap",900],["grade",850]],
  [["sled",1250],["gap",900],["grade",950],["sled",1200],["rest",800]],
  [["grade",900],["balance",1300],["grade",850],["balance",1250],["boost",950],["gap",900]],
  [["plug",1050],["gap",850],["plate",1000],["grade",900],["grade",950]],
  [["pulse",1050],["gap",900],["plate",1000],["opp",1000],["sled",1050]],
  [["grade",900],["boost",1050],["grade",850],["balance",1100],["sled",1200],["grade",450]]
 ],
 [
  [["plug",1000],["grade",700],["icicle",950],["gap",850],["icicle",950],["plate",800]],
  [["icicle",900],["sled",1050],["icicle",950],["gap",750],["grade",750]],
  [["balance",1150],["icicle",850],["balance",1100],["gap",800],["plug",1050],["rest",600]],
  [["grade",850],["plug",1200],["plate",950],["boost",1000],["plug",1000]],
  [["icicle",950],["gap",900],["sled",1200],["grade",850],["sled",1050],["pulse",900]],
  [["plug",1050],["icicle",950],["balance",1200],["plate",900],["gap",900]],
  [["icicle",950],["grade",850],["gap",750],["balance",1100],["balance",1150],["grade",750]]
 ],
 [
  [["fragile",1000],["grade",900],["gap",850],["fragile",1000],["boost",950],["fragile",1000]],
  [["avalanche",1150],["grade",900],["favor",850],["avalanche",1150],["boost",1000],["grade",800]],
  [["balance",1150],["fragile",1000],["boost",1000],["grade",950],["rest",600]],
  [["balance",1260],["avalanche",1100],["sled",1250],["boost",1050],["fragile",1090],["grade",700]],
  [["fragile",1100],["plug",1050],["boost",1050],["plate",1000],["grade",900]],
  [["pulse",1050],["avalanche",1150],["balance",1150],["fragile",1000],["sled",850]],
  [["grade",850],["boost",1050],["grade",850],["fragile",1050],["balance",1150],["grade",800]]
 ]]
const CREATURES := [
 [["patifilo","copalud"],["patifilo","estalino"],["copalud","patifilo"],["patifilo","estalino"],["copalud","patifilo"],["copalud","estalino"],["patifilo","copalud"]],
 [["copalud","balumba"],["patifilo","copalud"],["balumba","copalud"],["balumba","patifilo"],["balumba","estalino"],["copalud","balumba"],["balumba","copalud"]],
 [["balumba","copalud"],["venton","patifilo"],["balumba","estalino"],["venton","copalud"],["balumba","venton"],["patifilo","balumba"],["venton","copalud"]]]
const LABELS := {"grade":"ladera física","favor":"viento favorable rasante","opp":"viento contrario rasante","pulse":"ráfaga alterna",
 "gap":"hueco con refugio","boost":"labio de impulso","balance":"bandejas de contrapeso","sled":"trineo real por peso",
 "plug":"tapón de hielo quebrantable","icicle":"aguja por aproximación","fragile":"costra quebradiza",
 "plate":"placa deslizante","avalanche":"alud breve con salida","rest":"refugio firme"}

var stage:ForestStage
var helper:Script
var origin:float
var goal:float
var phase:int
var regions:Array[Rect2]=[]
var profiles:Array[PackedVector2Array]=[]
var events:Array[Dictionary]=[]
var chapters:Array[Dictionary]=[]
var rest:Array[Vector2]=[]
var machines:Array[Node2D]=[]
var weather:Array[Node2D]=[]
var icicles:Array[Node2D]=[]
var _ordinal:=0
var _chapter:=0


static func lengths() -> Array:
	return [38800,37200,39350]


static func install(target:ForestStage,start_x:float,goal_x:float) -> Dictionary:
	var course=load("res://game/features/levels/biomes/ice_expansion_v4.gd").new()
	course.name="CordilleraAmpliadaV4"
	course.stage=target
	course.origin=start_x
	course.goal=goal_x
	course.phase=target.DEFINITION.level_number
	course.helper=load(H)
	target.add_child(course)
	course._build()
	target.get_node("IcePeaksRuns").expansion=course
	return {"rest":course.rest,"chapters":course.chapters}


func _build() -> void:
	var cursor:=origin
	var rows:Array=PLAN[phase-1]
	var heights:Array=SPINE[phase-1]
	for chapter_index in rows.size():
		_chapter=chapter_index
		var row:Array=rows[chapter_index]
		var total:=0.0
		for entry:Array in row:
			total+=float(entry[1])
		var start:=cursor
		var mechanics:Array[String]=[]
		var chapter_events:Array[Dictionary]=[]
		for entry:Array in row:
			var kind:=str(entry[0])
			var width:=float(entry[1])
			var y0:=lerpf(heights[chapter_index],heights[chapter_index+1],(cursor-start)/total)
			var y1:=lerpf(heights[chapter_index],heights[chapter_index+1],(cursor+width-start)/total)
			var record:=_cell(kind,cursor,cursor+width,y0,y1)
			chapter_events.append(record)
			events.append(record)
			var label:=str(LABELS[kind])
			if not mechanics.has(label):
				mechanics.append(label)
			cursor+=width
			_ordinal+=1
		_place_fauna(chapter_index,chapter_events)
		var data:Dictionary={"id":"hielo_v4_%d_%d" % [phase,chapter_index+1],
			"name":TITLES[phase-1][chapter_index],"start":Vector2(start,heights[chapter_index]),
			"end":Vector2(cursor,heights[chapter_index+1]),"mechanics":mechanics,
			"tests":["apoyo físico y recepción","cruce con inercia y fauna nativa","salida al siguiente capítulo"]}
		if chapter_index in [0,1,3,4,5]:
			var reward:=_optional_reward(chapter_events)
			if reward.is_finite():
				data["reward"]=reward
		chapters.append(data)
	# Claro de portón firme: los cuatro claros blancos originales permanecen
	# donde estaban; no hay una quinta mancha de nieve.
	var last:=Rect2(cursor,600,goal+200-cursor,500)
	_bank(last,false)
	rest.append(Vector2(last.get_center().x-25,600))
	queue_redraw()


func _cell(kind:String,a:float,b:float,y0:float,y1:float) -> Dictionary:
	var data:Dictionary={"kind":kind,"start":Vector2(a,y0),"end":Vector2(b,y1),"banks":[]}
	var width:=b-a
	if kind=="rest":
		var lead:=minf(140.0,width*.2)
		_slope(PackedVector2Array([Vector2(a,y0),Vector2(a+lead*.5,lerpf(y0,600,.5)),Vector2(a+lead,600)]))
		var bank:=Rect2(a+lead,600,width-lead*2,500)
		_bank(bank,false)
		_slope(PackedVector2Array([Vector2(bank.end.x,600),Vector2(bank.end.x+lead*.5,lerpf(600,y1,.5)),Vector2(b,y1)]))
		rest.append(Vector2(bank.get_center().x-22,600))
		data["banks"]=[bank]
		return data
	if kind in ["gap","boost","balance","sled","fragile","plug"]:
		var gap_width:=145.0+float((phase+_ordinal)%3)*12.0
		match kind:
			"boost":gap_width=260.0+float(phase-1)*12
			"balance":gap_width=550.0+float(phase-1)*22
			"sled":gap_width=510.0+float(phase-1)*18
			"fragile":gap_width=397.0+float(phase-1)*12
			"plug":gap_width=360.0+float(phase-1)*18
		var left:=a+(width-gap_width)*.48
		var right:=left+gap_width
		var ly:=y0
		var ry:=y1
		var banks:Array[Rect2]=[]
		if kind=="boost":
			var lip_len:=minf(125.0,(left-a)*.49)
			var back:=minf(125.0,(b-right)*.49)
			ly=y0-18
			ry=y1-19
			var first:=Rect2(a,y0,left-a-lip_len,500)
			var last:=Rect2(right+back,y1,b-right-back,500)
			_bank(first,true);_bank(last,true)
			banks.assign([first,last])
			_slope(PackedVector2Array([Vector2(first.end.x,y0),Vector2(left-lip_len*.62,y0+16),
				Vector2(left-lip_len*.25,y0-4),Vector2(left,ly)]))
			_slope(PackedVector2Array([Vector2(right,ry),Vector2(right+back*.29,y1-4),
				Vector2(right+back*.62,y1+12),Vector2(last.position.x,y1)]))
		else:
			var first:=Rect2(a,ly,left-a,500)
			var last:=Rect2(right,ry,b-right,500)
			_bank(first,true);_bank(last,true)
			banks.assign([first,last])
		data["banks"]=banks
		data["left"]=Vector2(left,ly)
		data["right"]=Vector2(right,ry)
		var rescue_y:=minf(844,maxf(ly,ry)+119.0)
		var shelters:Array[Rect2]=[]
		if kind=="sled":
			for j in 3:
				var unit:=gap_width/3.0
				var box:=Rect2(left+j*unit+12,rescue_y-(16.0 if j!=1 else 0.0),unit-24,36)
				_ledge(box);shelters.append(box)
		else:
			var box:=Rect2(left+10,rescue_y,gap_width-20,36)
			_ledge(box)
			shelters.append(box)
		data["rescue"]=shelters
		if kind in ["balance","sled","fragile","plug"]:
			var mechanism:=MACHINE.new()
			mechanism.name="MecanismoDeHielo%d"%_ordinal
			mechanism.configure(stage,kind,data.left,data.right,phase,_ordinal)
			add_child(mechanism)
			machines.append(mechanism)
			data["machine"]=mechanism
			if kind=="plug":
				helper.add_throwable(stage,Vector2(left-205,ly-24),4)
		return data
	# Tres apoyos reales unidos por dos perfiles, no un pasillo plano.
	var mid:=lerpf(y0,y1,.5)+float((_ordinal%3)-1)*14.0
	var left_bank:=Rect2(a,y0,width*.19,500)
	var center:=Rect2(a+width*.32,mid,width*.40,500)
	var right_bank:=Rect2(a+width*.85,y1,width*.15,500)
	for flat in [left_bank,center,right_bank]:_bank(flat,true)
	var delta:=minf(width*.055,20.0+float((_ordinal+phase)%4)*5.0)
	_slope(PackedVector2Array([Vector2(left_bank.end.x,y0),Vector2(a+width*.24,lerpf(y0,mid,.40)+delta),Vector2(center.position.x,mid)]))
	_slope(PackedVector2Array([Vector2(center.end.x,mid),Vector2(a+width*.78,lerpf(mid,y1,.4)-delta*.72),Vector2(right_bank.position.x,y1)]))
	data["banks"]=[left_bank,center,right_bank]
	data["center"]=center
	if kind in ["favor","opp","pulse","plate","avalanche"]:
		var hazard:=WEATHER.new()
		hazard.name="MeteorologiaGlaciar%d"%_ordinal
		# La placa recorre el banco central plano; el alud tiene una
		# plataforma de resguardo por encima de esa masa, no un túnel.
		var zone:=Rect2(center.position.x,mid-185,center.size.x,195)
		if kind=="avalanche":
			var refuge:=Rect2(center.position.x+center.size.x*.37,mid-123,182,32)
			_ledge(refuge)
			data["refuge"]=refuge
		hazard.configure(stage,kind,zone,mid,phase,_ordinal)
		add_child(hazard)
		weather.append(hazard)
		data["hazard"]=hazard
	elif kind=="icicle":
		var needle:=ALCOVE.new()
		needle.name="AgujaDelEstrato%d"%_ordinal
		needle.configure(stage,center.get_center().x,_ordinal%2==0,4+_ordinal%3)
		needle.position.y=mid
		add_child(needle)
		icicles.append(needle)
		data["hazard"]=needle
	return data


func _bank(box:Rect2,ice:bool) -> void:
	helper.add_ground(stage,box,true)
	# Los bancos sólidos y los perfiles se cierran por debajo; Diego no
	# puede penetrar el estrato si un golpe empuja por debajo de un borde.
	if ice:
		regions.append(Rect2(box.position,Vector2(box.size.x,16)))
		var x:=box.position.x
		while x<box.end.x-.1:
			var end:=minf(x+370,box.end.x)
			_paint(PackedVector2Array([Vector2(x,box.position.y),Vector2((x+end)*.5,box.position.y),Vector2(end,box.position.y)]),25.0)
			x=end
	else:
		var art:=Node2D.new()
		art.name="RocaFirme"
		art.position=box.position
		art.z_index=-1
		art.draw.connect(_draw_rock.bind(art,box.size.x))
		add_child(art)


func _draw_rock(art:Node2D,width:float) -> void:
	LEDGE.paint(art,4,Vector2.ZERO,width,43,Color("858b9f"))
	art.draw_line(Vector2(0,1),Vector2(width,1),Color("66748c"),4,true)


func _ledge(box:Rect2) -> void:
	helper.add_ledge(stage,box,true)
	regions.append(Rect2(box.position,Vector2(box.size.x,16)))


func _slope(path:PackedVector2Array) -> void:
	profiles.append(path)
	var body:=StaticBody2D.new()
	body.name="PendienteGlaciar"
	body.collision_layer=1
	body.collision_mask=0
	body.position=path[0]
	add_child(body)
	var collider:=CollisionPolygon2D.new()
	var solid:=PackedVector2Array()
	var bottom:=0.0
	for p in path:
		solid.append(p-body.position)
		bottom=maxf(bottom,p.y-body.position.y)
	solid.append(Vector2(path[-1].x-body.position.x,bottom+500.0))
	solid.append(Vector2(0,bottom+500.0))
	collider.polygon=solid
	body.add_child(collider)
	_paint(path,112)


func _paint(path:PackedVector2Array,depth:float) -> void:
	var art:=Node2D.new()
	art.name="EstratoPintado"
	art.position=path[0]
	art.z_index=-1
	var points:=PackedVector2Array()
	for p in path:points.append(p-art.position)
	art.draw.connect(_draw_stratum.bind(art,points,depth))
	add_child(art)


func _draw_stratum(art:Node2D,path:PackedVector2Array,depth:float) -> void:
	if depth>=100.0 and stage is CampaignStage and (stage as CampaignStage)._biome_terrain!=null:
		_draw_slope_body(art,path)
		return
	var steps:=PackedVector2Array()
	var lower:=PackedFloat32Array()
	for i in range(path.size()-1):
		for t in [0.0,.38,.72]:
			var point:=path[i].lerp(path[i+1],t)
			steps.append(point)
			lower.append(depth*.78+depth*.20*sin(float(i)*2.1+t*TAU))
	steps.append(path[-1])
	lower.append(depth*.62)
	SURFACE.glacier(art,steps,lower,fposmod(art.position.x*.021,8.0),.96)


func _draw_slope_body(art:Node2D,path:PackedVector2Array)->void:
	# La veta original continúa por la masa completa del estrato sobre
	# su polígono físico; no queda una lámina oscura dentada suspendida
	# entre dos bloques rectangulares.
	var campaign:=stage as CampaignStage
	var tex:Texture2D=campaign._biome_terrain
	var cell:Rect2=campaign._biome_cell.grow(-1.5)
	var atlas:Vector2=tex.get_size()
	var tile_width:float=cell.size.x*94.0/cell.size.y
	for i in range(path.size()-1):
		var a:=path[i]
		var b:=path[i+1]
		var x:=a.x
		while x<b.x-.01:
			var first:float=(art.position.x+x)/tile_width
			var index:=floori(first+.00001)
			var u:=clampf(first-index,0,1)
			var right:=minf(b.x,x+maxf(.01,(1-u)*tile_width))
			var other:=minf(1.0,u+(right-x)/tile_width)
			if posmod(index,2)!=0:
				u=1.0-u;other=1.0-other
			var ta:=a.lerp(b,(x-a.x)/(b.x-a.x))
			var tb:=a.lerp(b,(right-a.x)/(b.x-a.x))
			for row in 6:
				var upper:=0.0 if row==0 else 94.0+76.0*float(row-1)
				var lower:=94.0 if row==0 else 94.0+76.0*float(row)
				var v:=0.0 if row==0 else (1.0 if row%2 else .32)
				var endv:=1.0 if row==0 else (.32 if row%2 else 1.0)
				var tint:=Color.WHITE.lerp(Color("6689a3"),smoothstep(56,350,upper))
				var dark:=Color.WHITE.lerp(Color("6689a3"),smoothstep(56,350,lower))
				var uv:=PackedVector2Array()
				for q in [Vector2(u,v),Vector2(other,v),Vector2(other,endv),Vector2(u,endv)]:
					uv.append((cell.position+q*cell.size)/atlas)
				art.draw_polygon(PackedVector2Array([ta+Vector2(0,upper),tb+Vector2(0,upper),tb+Vector2(0,lower),ta+Vector2(0,lower)]),
					PackedColorArray([tint,tint,dark,dark]),uv,tex)
			x=right
	art.draw_polyline(path,Color("dceef8"),2.6,true)


func _place_fauna(number:int, chapter_events:Array[Dictionary]) -> void:
	var roster:Array=CREATURES[phase-1][number]
	var options:Array[Rect2]=[]
	# Una plaza por banco sin peligro inmediato, alejada de cada salto.
	for cell in chapter_events:
		if cell.kind in ["rest","avalanche","plate","icicle"]:
			continue
		var best:=Rect2()
		for bank:Rect2 in cell.banks:
			if bank.size.x>best.size.x and bank.size.x>=230:
				best=bank
		if best.has_area():
			options.append(best)
	if options.size()<2:
		for cell in chapter_events:
			if cell.kind=="rest":
				continue
			for bank:Rect2 in cell.banks:
				if bank.size.x>=245 and not options.has(bank):
					options.append(bank)
					break
	if options.is_empty():
		return
	options.sort_custom(func(a:Rect2,b:Rect2):return a.position.x<b.position.x)
	for i in roster.size():
		# No plantar ambos seres en el mismo sitio. El hueco y el refugio
		# de farol quedan protegidos por distancia física.
		var index:=0 if i==0 else options.size()-1
		if i>0 and options.size()<2:
			break
		var bank:=options[index]
		var at:=Vector2(bank.get_center().x,bank.position.y)
		var kind:=str(roster[i])
		var radius:=minf(85.0,bank.size.x*.20)
		if kind=="estalino":
			at.y-=126.0
			helper.add_enemy(stage,kind,at,Vector2(at.x-radius,at.x+radius))
		else:
			helper.add_enemy(stage,kind,at,Vector2(at.x-radius,at.x+radius),bank)


func _optional_reward(chapter_events:Array[Dictionary]) -> Vector2:
	for i in [3,1,0,2,4]:
		var data:=chapter_events[i]
		if data.kind in ["rest","balance","sled","avalanche","plate","icicle","fragile"]:
			continue
		var base:=Rect2()
		for bank:Rect2 in data.banks:
			if bank.size.x>=220 and bank.size.x>base.size.x:
				base=bank
		if not base.has_area():
			continue
		var site:=Rect2(base.get_center().x-77,base.position.y-105,154,29)
		_ledge(site)
		return Vector2(site.get_center().x,site.position.y-48)
	return Vector2.INF


func _pitch(feet:Vector2) -> Vector2:
	for path in profiles:
		if feet.x<path[0].x-16 or feet.x>path[-1].x+16:
			continue
		for j in range(path.size()-1):
			var a:=path[j];var b:=path[j+1]
			if feet.x<a.x-10 or feet.x>b.x+10:
				continue
			var grade:float=(b.y-a.y)/(b.x-a.x)
			var y:float=a.y+(feet.x-a.x)*grade
			if absf(y-feet.y)<=12:
				return Vector2(y,grade)
	return Vector2.INF


func ice_at(feet:Vector2) -> bool:
	if feet.x<origin-4:
		return false
	if _pitch(feet)!=Vector2.INF:
		return true
	for run in regions:
		if absf(run.position.y-feet.y)<6 and feet.x>=run.position.x and feet.x<run.end.x:
			return true
	for mechanism in machines:
		if mechanism.ice_at(feet):
			return true
	for needle in icicles:
		if needle.supports(feet):
			return true
	return false


func accelerate(hero:DiegoPlayer,delta:float) -> void:
	if hero.position.x<origin:
		return
	var current:=absf(hero.velocity.x)
	if current<=1.0:
		return
	var sign_x:=signf(hero.velocity.x)
	var pitch:=_pitch(hero.position)
	if pitch!=Vector2.INF and sign_x*pitch.y>0:
		current=maxf(current,minf(520.0,current+absf(pitch.y)*hero.tuning.gravity*delta))
	var force:=0.0
	for gust in weather:
		if absf(gust.position.x-hero.position.x)<1800:
			force+=gust.wind_at(hero.position)
	if not is_zero_approx(force):
		current=clampf(current+sign_x*force*delta,128.0,maxf(520.0,absf(hero.velocity.x)))
	hero.velocity.x=sign_x*current


func boost_jump(hero:DiegoPlayer) -> void:
	if not hero.is_on_floor() or hero.jumps_used!=1 or hero.crouching or absf(hero.velocity.x)<190:
		return
	for record in events:
		if record.kind!="boost":
			continue
		var toward:=signf(hero.velocity.x)
		var lip:Vector2=record.left if toward>0 else record.right
		var d:float=(lip.x-hero.position.x)*toward
		if d>=-12 and d<=95 and absf(hero.position.y-lip.y)<48.0 and ice_at(hero.position):
			hero.velocity.x=toward*maxf(absf(hero.velocity.x),610.0)
			hero.velocity.y=minf(hero.velocity.y,-815.0)
			return


func camera_floor(feet:Vector2,viewport_height:float) -> float:
	for record in events:
		if not record.has("rescue"):
			continue
		var a:Vector2=record.left
		var b:Vector2=record.right
		if feet.x<a.x-185 or feet.x>b.x+155 or feet.y<minf(a.y,b.y)-95:
			continue
		var lower:float=maxf(a.y,b.y)+149
		var ordinary:float=feet.y-240+viewport_height*.5
		var distance:=maxf(maxf(a.x-feet.x,feet.x-b.x),0.0)
		var factor:=1.0-smoothstep(30,185,distance)
		return lerpf(ordinary,maxf(ordinary,lower),factor)
	return -INF
