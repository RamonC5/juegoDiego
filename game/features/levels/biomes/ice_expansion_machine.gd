extends Node2D
## Mecanismos exclusivos del apéndice de Cumbres. El cuerpo que recibe
## el contacto es el que se desplaza, pesa, se asienta o se fractura.
const SURFACE := preload("res://game/features/levels/biomes/ice_surface_art.gd")
const SLED := preload("res://game/assets/textures/environments/cumbres_de_hielo/transbordador_v002.webp")
const PYLON := preload("res://game/assets/textures/environments/cumbres_de_hielo/pilar_transbordador_v002.webp")
const BLOCK := preload("res://game/assets/textures/objects/bloque_hielo/idle_v001.png")
const BLOCK_CROP := Rect2(110,129,1053,1036)

class IcePlugBody extends StaticBody2D:
	var machine: Node2D
	func receive_thrown_hit(_object:Node) -> void:
		if is_instance_valid(machine):
			machine.release_plug()

var stage: ForestStage
var mode: String
var left: Vector2
var right: Vector2
var phase: int
var variant: int
var plates: Array[AnimatableBody2D] = []
var homes: Array[Vector2] = []
var widths: Array[float] = []
var crack: Array[float] = []
var drops: Array[float] = []
var broke: Array[bool] = []
var plug: IcePlugBody
var released := false
var deflection := 0.0
var sled_destination := -1
var sled_arrived := false
var sled_departed := false
var moved := false
var contact_observed := false
var release_kind := ""
var _swing := 72.0


func configure(target:ForestStage, kind:String, a:Vector2, b:Vector2, number:int, ordinal:int) -> void:
	stage=target
	mode=kind
	left=a
	right=b
	phase=number
	variant=ordinal
	position=Vector2(a.x,0)
	_swing = minf(75.0,(170.0-absf(a.y-b.y))*0.5)


func _ready() -> void:
	z_index=-1
	process_physics_priority=-9
	var span:=right.x-left.x
	match mode:
		"balance":
			_add_plate(Vector2(span*0.26,lerpf(left.y,right.y,.26)-35.0),175.0)
			_add_plate(Vector2(span*0.74,lerpf(left.y,right.y,.74)-35.0),175.0)
		"sled":
			_add_plate(Vector2(82.0,left.y-13.0),178.0)
		"fragile":
			_add_plate(Vector2(span*.26,lerpf(left.y,right.y,.26)-15.0),span*.43)
			_add_plate(Vector2(span*.74,lerpf(left.y,right.y,.74)-25.0),span*.43)
		"plug":
			_add_plate(Vector2(span*.5,lerpf(left.y,right.y,.5)-155.0),span*.55)
			plug=IcePlugBody.new()
			plug.name="TapónDeEscarcha"
			plug.machine=self
			plug.position=Vector2(-94.0,left.y-170.0)
			plug.collision_layer=1
			plug.collision_mask=0
			add_child(plug)
			var floor:=CollisionShape2D.new()
			var shape:=RectangleShape2D.new()
			shape.size=Vector2(78,75)
			floor.position=Vector2(0,-37.5)
			floor.shape=shape
			plug.add_child(floor)
			var art:=Node2D.new()
			art.draw.connect(_draw_plug.bind(art))
			plug.add_child(art)
	stage.biome_respawned.connect(_reset_ahead)


func _add_plate(at:Vector2, width:float) -> void:
	var body:=AnimatableBody2D.new()
	body.name="ApoyoReal%d" % (plates.size()+1)
	body.position=at
	body.sync_to_physics=true
	body.collision_layer=1
	body.collision_mask=0
	add_child(body)
	var hit:=CollisionShape2D.new()
	var shape:=RectangleShape2D.new()
	shape.size=Vector2(width,24.0)
	hit.shape=shape
	hit.position.y=12.0
	hit.one_way_collision=true
	hit.one_way_collision_margin=8.0
	body.add_child(hit)
	var index:=plates.size()
	body.draw.connect(_draw_plate.bind(body,index))
	plates.append(body)
	homes.append(at)
	widths.append(width)
	crack.append(-1.0)
	drops.append(0.0)
	broke.append(false)


func _contact(hero:DiegoPlayer) -> int:
	if not hero.is_on_floor():
		return -1
	for i in hero.get_slide_collision_count():
		var hit:=hero.get_slide_collision(i)
		var body:=hit.get_collider() as AnimatableBody2D
		if body==null or hit.get_normal().y>=-.65:
			continue
		var idx:=plates.find(body)
		if idx>=0 and not broke[idx]:
			return idx
	return -1


func carries(hero:DiegoPlayer) -> bool:
	return _contact(hero)>=0


func ice_at(feet:Vector2) -> bool:
	if mode not in ["fragile","plug"]:
		return false
	var local:=to_local(feet)
	for i in plates.size():
		if broke[i]:
			continue
		var point:=plates[i].position
		if absf(local.x-point.x)<=widths[i]*.5+14 and absf(local.y-point.y)<=8:
			return true
	return false


func release_plug() -> void:
	if mode!="plug" or released:
		return
	released=true
	release_kind="impacto"
	plug.set_deferred("collision_layer",0)
	plug.hide()
	queue_redraw()


func _physics_process(delta:float) -> void:
	var hero:=stage.player
	if not is_instance_valid(hero) or hero.dead or hero.celebrating:
		return
	if hero.position.x<left.x-900 or hero.position.x>right.x+900:
		if mode=="fragile" and broke.has(true):
			_reset_ahead(Vector2.ZERO)
		return
	var contact:=_contact(hero)
	contact_observed=contact_observed or contact>=0
	var old:=plates[0].position
	match mode:
		"balance":
			var target:=_swing if contact==0 else (-_swing if contact==1 else 0.0)
			deflection=move_toward(deflection,target,delta*(140.0 if contact>=0 else 95.0))
			plates[0].position=homes[0]+Vector2(0,deflection)
			plates[1].position=homes[1]-Vector2(0,deflection)
		"sled":
			var span:=right.x-left.x
			var far:=Vector2(span-82,right.y-13)
			var start:=homes[0]
			if contact>=0 and not sled_arrived and sled_destination<0:
				sled_destination=1 if plates[0].position.distance_to(start)<plates[0].position.distance_to(far) else 0
				sled_departed=true
			if sled_destination>=0:
				var docking:=far if sled_destination==1 else start
				plates[0].position=plates[0].position.move_toward(docking,delta*295.0)
				if plates[0].position.distance_to(docking)<1.0:
					sled_destination=-1
					sled_arrived=true
			elif contact<0:
				sled_arrived=false
				# El retorno en vacío se hace al muelle de aproximación;
				# no existe teletransporte ni espera obligada (peldanos abajo).
				var dock:=start if hero.position.x<(left.x+right.x)*.5 else far
				plates[0].position=plates[0].position.move_toward(dock,delta*260.0)
		"fragile":
			if contact>=0 and crack[contact]<0:
				crack[contact]=0.0
			for i in plates.size():
				if crack[i]<0 or broke[i]:
					continue
				crack[i]+=delta
				var warning:=1.10-float((variant+i)%3)*.10
				if crack[i]>=warning:
					drops[i]+=delta
					plates[i].position=homes[i]+Vector2(0,minf(178.0,480.0*drops[i]*drops[i]))
					if drops[i]>=.56:
						broke[i]=true
						plates[i].set_deferred("collision_layer",0)
						plates[i].hide()
				plates[i].queue_redraw()
		"plug":
			if not released:
				for i in hero.get_slide_collision_count():
					var hit:=hero.get_slide_collision(i)
					if hit.get_collider()==plug and hit.get_normal().y>.65:
						release_plug()
						release_kind="salto"
						break
			if released:
				var seat:=Vector2(homes[0].x,lerpf(left.y,right.y,.5))
				plates[0].position=plates[0].position.move_toward(seat,delta*310.0)
	moved=moved or plates[0].position.distance_to(homes[0])>8.0
	if not old.is_equal_approx(plates[0].position):
		queue_redraw()


func _reset_ahead(at:Vector2) -> void:
	if at.x>right.x:
		return
	deflection=0
	sled_destination=-1
	sled_arrived=false
	sled_departed=false
	released=false
	if is_instance_valid(plug):
		plug.set_deferred("collision_layer",1)
		plug.show()
	for i in plates.size():
		plates[i].position=homes[i]
		plates[i].reset_physics_interpolation()
		plates[i].set_deferred("collision_layer",1)
		plates[i].show()
		crack[i]=-1
		drops[i]=0
		broke[i]=false
		plates[i].queue_redraw()
	queue_redraw()


func _draw_plate(body:Node2D,index:int) -> void:
	var width:=widths[index]
	if mode in ["balance","sled"]:
		var size:=Vector2(width+8.0,(width+8.0)*212.0/390.0)
		body.draw_texture_rect(SLED,Rect2(-size.x*.5,-size.y*.791,size.x,size.y),false)
		body.draw_line(Vector2(-width*.5+3,1),Vector2(width*.5-3,1),Color("e5f7fa"),3,true)
	else:
		SURFACE.ledge(body,Rect2(-width*.5,0,width,42),float(variant+index))
		if crack[index]>=0:
			var progress:=clampf(crack[index]/1.1,0,1)
			for k in [1,2,3]:
				var c:=Vector2(-width*.5+width*float(k)*.25,1)
				body.draw_polyline(PackedVector2Array([c,c+Vector2(-6,13),c+Vector2(9,24),c+Vector2(2,35)]),
					Color("21384f"),2+3*progress,true)


func _draw_plug(canvas:Node2D) -> void:
	canvas.draw_texture_rect_region(BLOCK,Rect2(-47,-88,94,92),BLOCK_CROP,Color("d9effe"))
	canvas.draw_polyline(PackedVector2Array([Vector2(-11,-86),Vector2(2,-67),Vector2(-8,-44),Vector2(10,-21)]),Color("516c8d"),2.8,true)


func _draw() -> void:
	if mode not in ["balance","sled","plug"]:
		return
	var span:=right.x-left.x
	var left_anchor:=Vector2(-29,left.y-240)
	var right_anchor:=Vector2(span+29,right.y-240)
	for a in [left_anchor,right_anchor]:
		var size:=Vector2(117,239)
		draw_texture_rect(PYLON,Rect2(a.x-58,a.y,size.x,size.y),false,Color("afcde5"))
	draw_line(left_anchor,right_anchor,Color("34455a"),6,true)
	draw_line(left_anchor+Vector2(0,-2),right_anchor+Vector2(0,-2),Color("a7c7d9"),2,true)
	for i in plates.size():
		var point:=plates[i].position
		if mode=="balance":
			draw_line(Vector2(point.x,lerpf(left_anchor.y,right_anchor.y,point.x/span)),point-Vector2(0,50),Color("4b6580"),4,true)
		elif mode=="sled":
			draw_line(Vector2(point.x,lerpf(left_anchor.y,right_anchor.y,point.x/span)),point-Vector2(0,65),Color("4b6580"),4,true)
		elif not released:
			draw_line(Vector2(point.x,lerpf(left_anchor.y,right_anchor.y,point.x/span)),point,Color("83a6bf"),3,true)
	if mode=="plug" and not released:
		draw_line(left_anchor,plug.position-Vector2(0,80),Color("6b8ca6"),3,true)
