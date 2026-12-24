extends RefCounted
## Galerías de fundición por fuera y por dentro, sujetas al mismo banco
## pero físicamente separadas por un techo real de obsidiana/acero.
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const FORGE := preload("res://game/features/levels/biomes/volcan_foundry_art.gd")
const SITES := [Vector2(19300,21930),Vector2(13790,16890),Vector2(14300,17650)]

static func install(stage: ForestStage) -> void:
	if not stage._authored_campaign or stage.DEFINITION.level_number not in [1,2,3]:
		return
	var phase := stage.DEFINITION.level_number
	var site: Vector2 = SITES[phase-1]
	if not _continuous(stage,site):
		push_error("Volcán V2: expedición fuera de banco seco")
		return
	var start := Vector2(site.x,600.0)
	var merge := Vector2(site.y,600.0)
	var width := site.y-site.x
	var high: Array[Vector2] = []
	var low: Array[Vector2] = [start,Vector2(site.x+width*0.32,600),Vector2(site.x+width*0.68,600),merge]
	var platforms: Array[Rect2] = []
	var cores: Array[Rect2] = []
	# Las entradas se escalonan en ambos extremos para evitar saltos a
	# ciegas; son unilaterales de madera/metal y no bloquean el paso bajo.
	var steps := [508.0,413.0,315.0,239.0]
	for i in steps.size():
		var box := Rect2(site.x+40.0+i*145.0,steps[i],170.0,34.0)
		_step(stage,box)
		platforms.append(box)
		high.append(Vector2(box.get_center().x,box.position.y))
	var middle_start := site.x+641.0
	var middle_end := site.y-641.0
	var interval := (middle_end-middle_start)/3.0
	var heights: Array = [[196.0,134.0,207.0],[127.0,72.0,112.0],[118.0,59.0,130.0]][phase-1]
	for i in 3:
		var y := float(heights[i])
		var ceiling := 262.0 if phase==1 else 175.0
		var b := Rect2(middle_start+i*interval,y,interval+0.5,ceiling-y)
		_solid(stage,b,phase,i)
		cores.append(b)
		var center := Vector2(b.get_center().x,y)
		high.append(center)
	for i in range(steps.size()-1,-1,-1):
		var b := Rect2(site.y-40.0-i*145.0-170.0,steps[i],170.0,34.0)
		_step(stage,b)
		platforms.append(b)
		high.append(Vector2(b.get_center().x,b.position.y))
	# Los pies que circulan por encima del techo y los del túnel nunca
	# pertenecen al mismo territorio de combate. Las bocas son comunes.
	var upper := Rect2(middle_start-12,-165,middle_end-middle_start+24,445)
	var lower := Rect2(site.x+130,350,width-260,285)
	var new_upper: Array[Dictionary] = []
	var species := [["carbonujo","forjillo"],["forjillo","magmalandra"],["obsidionte","carbonujo"]][phase-1] as Array
	for i in [0,2]:
		var b: Rect2=cores[i]
		var at:=Vector2(b.get_center().x,b.position.y)
		new_upper.append({"kind":species[0 if i==0 else 1],"position":at,"patrol":Vector2(at.x-65,at.x+65),"support":b})
	var routes := [
		{"id":"galeria-baja","territory":lower,"waypoints":low,"encounters":[]},
		{"id":"fundicion-superior","territory":upper,"waypoints":high,"encounters":new_upper,"supports":platforms+cores}
	]
	stage.set_meta(&"campaign_fork_routes_v2",[{"id":"volcan_galeria_%d"%phase,"start":start,"merge":merge,
		"routes":routes,"separators":cores}])

static func _continuous(stage:ForestStage,site:Vector2)->bool:
	var edge := site.x
	for b in stage.DEFINITION.ground_sections:
		if absf(b.position.y-600)<0.1 and b.position.x<=edge+0.1 and b.end.x>edge:
			edge=b.end.x
			if edge>=site.y:
				return true
	return false

static func _step(stage:ForestStage,b:Rect2)->void:
	stage._add_platform(b,false)
	var node:=stage.get_child(-1) as Node2D
	node.add_to_group(&"independent_fork_support")
	var brace:=Node2D.new()
	brace.position=Vector2(b.get_center().x,b.position.y)
	brace.z_index=-3
	brace.draw.connect(func():
		FORGE.girder(brace,Vector2(-55,18),Vector2(-76,600-b.position.y),15,Color("817079"))
		FORGE.girder(brace,Vector2(55,18),Vector2(76,600-b.position.y),15,Color("817079"))
	)
	stage.add_child(brace)

static func _solid(stage:ForestStage,box:Rect2,phase:int,ordinal:int)->void:
	var body:=StaticBody2D.new()
	body.name="MacizoFundicion%d"%ordinal
	body.position=box.position
	body.z_index=-1
	body.collision_layer=1
	body.collision_mask=0
	var w:=box.size.x
	var h:=box.size.y
	# La silueta misma es la forma física, arista superior pisable y
	# cantos inferiores biselados, textura original sin un bloque plano.
	var bevel:=minf(32.0,h*0.40)
	var polygon:=PackedVector2Array([Vector2.ZERO,Vector2(w,0),Vector2(w,h-bevel),Vector2(w-54,h),
		Vector2(66,h),Vector2(0,h-minf(36.0,h*0.46))])
	var shape:=ConvexPolygonShape2D.new()
	shape.points=polygon
	var collision:=CollisionShape2D.new()
	collision.shape=shape
	body.add_child(collision)
	body.add_to_group(&"independent_fork_support")
	body.draw.connect(func():
		_paint_mineral(body,polygon,w,h,box.position.x)
		FORGE.platform_edge(body,0,w,0,phase==1)
		for x in [35.0,w*0.5,w-35.0]:
			FORGE.girder(body,Vector2(x,h-12),Vector2(x+10,600-box.position.y),20,Color("8a787e"))
			ART.rivet(body,Vector2(x,h-15),5.0,Color("c3a78a"))
	)
	stage.add_child(body)


static func _paint_mineral(canvas:Node2D,polygon:PackedVector2Array,w:float,h:float,world_x:float)->void:
	# La veta se tesela a escala uniforme con reflexión alternada y
	# luz continua en X. No hay un degradado lateral por pieza que
	# produzca bandas verticales artificiales de 120px.
	var cell:=ART.cell(ART.OBSIDIAN)
	var scale:=0.55
	var period:=cell.size.x*scale
	var height_period:=cell.size.y*scale
	var x:=0.0
	while x<w-0.01:
		var first:=(world_x+x)/period
		var ix:=floori(first+0.00001)
		var a:=clampf(first-ix,0.0,1.0)
		var right:=minf(w,x+maxf(0.01,(1-a)*period))
		var y:=0.0
		while y<h-0.01:
			var iy:=floori(y/height_period+0.00001)
			var bottom:=minf(h,(iy+1)*height_period)
			var clip:=PackedVector2Array([Vector2(x,y),Vector2(right,y),Vector2(right,bottom),Vector2(x,bottom)])
			for part:PackedVector2Array in Geometry2D.intersect_polygons(polygon,clip):
				var color:=PackedColorArray()
				var uv:=PackedVector2Array()
				for point:Vector2 in part:
					var u:=clampf(a+(point.x-x)/period,0.0,1.0)
					var v:=clampf((point.y-y)/height_period,0.0,1.0)
					if ix%2!=0:u=1-u
					if iy%2!=0:v=1-v
					uv.append((cell.position+Vector2(u,v)*cell.size)/ART.ATLAS.get_size())
					var tint:=Color("c0adb3").lerp(Color("6d4e5e"),point.y/h)
					color.append(tint.darkened(0.06*(1-cos((world_x+point.x)*0.014))))
				canvas.draw_polygon(part,color,uv,ART.ATLAS)
			y=bottom
		x=right
