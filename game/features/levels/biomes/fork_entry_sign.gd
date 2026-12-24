extends Node2D
## Señal de bifurcación apoyada en la boca común. Las dos placas tienen
## orientación e iconografía propias; nunca se confunden con un farol/llave.
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const SLOTS := [ART.MANGROVE,ART.BRONZE,ART.BRONZE,ART.GLACIER,ART.AMETHYST,ART.MANGROVE,ART.SAILCLOTH,ART.OBSIDIAN]
const LIGHT := [Color("c4a66f"),Color("e7c596"),Color("e4b575"),Color("d2eefc"),Color("e5c4ff"),Color("b8cc87"),Color("fff2cb"),Color("e4b49a")]
const SHADOW := [Color("4b2d1f"),Color("684938"),Color("70401f"),Color("365e87"),Color("51386b"),Color("43532e"),Color("74605b"),Color("4a3037")]
# Tres ilustraciones de cada bioma, procedentes de la identidad de fase;
# las placas pequeñas combinan ese material con una silueta direccional.
const ICONS := [[0,2],[1,0],[0,1],[0,1],[0,1],[1,0],[0,1],[2,1]]
var world := 1
var direction := 1.0
var fork_id: StringName
var next_high := Vector2.ZERO
var next_low := Vector2.ZERO
var sheet: Texture2D
var low_slope := 0.0
var high_slope := -0.42
var badge_high: int
var badge_low: int

func configure(number:int,id:StringName,at:Vector2,heading:float,high:Vector2,low:Vector2)->void:
	world=number
	fork_id=id
	position=at
	direction=heading
	next_high=high
	next_low=low
	high_slope=clampf(atan2(high.y-at.y,maxf(30.0,absf(high.x-at.x))),-0.58,-0.28)
	low_slope=clampf(atan2(low.y-at.y,maxf(30.0,absf(low.x-at.x))),0.0,0.38)
	if world in [2,7]:low_slope=maxf(low_slope,0.28)
	sheet=load("res://game/assets/textures/remaster/journey/entry_%02d.webp"%world) as Texture2D
	badge_high=ICONS[world-1][0]
	badge_low=ICONS[world-1][1]
	# Está detrás de Diego, no tapa su salto ni el contacto de los pies.
	z_index=-1
	add_to_group(&"campaign_fork_entry_v3")

func _draw()->void:
	if sheet==null:return
	var material:int=SLOTS[world-1]
	var light:Color=LIGHT[world-1]
	var shade:Color=SHADOW[world-1]
	# Poste con base irregular e incrustaciones reales, con su pie en el
	# banco de autoría. No simula una plataforma.
	var stem:=PackedVector2Array([Vector2(-10,1),Vector2(-23,-7),Vector2(-13,-31),
		Vector2(-10,-142),Vector2(7,-155),Vector2(12,-29),Vector2(24,-7),Vector2(12,1)])
	ART.facet(self,stem,Rect2(-24,-155,48,156),material,light,shade)
	draw_polyline(PackedVector2Array([Vector2(-10,-132),Vector2(-10,-36),Vector2(-19,-8)]),light.darkened(0.13),2.6,true)
	_panel(Vector2(0,-123),high_slope,badge_high,true,material,light,shade)
	_panel(Vector2(0,-67),low_slope,badge_low,false,material,light,shade)
	ART.rivet(self,Vector2(0,-123),4.8,light)
	ART.rivet(self,Vector2(0,-67),4.8,light)

func _panel(origin:Vector2,angle:float,badge:int,upper:bool,material:int,light:Color,shade:Color)->void:
	var heading:=direction
	# Chapa biselada con flecha inequívoca, punta hacia el apoyo de ese
	# camino. El pictograma no gira ni se deforma al recorrer en sentido inverso.
	var base:=PackedVector2Array([Vector2(-62,-20),Vector2(32,-20),Vector2(32,-31),Vector2(78,0),
		Vector2(32,31),Vector2(32,20),Vector2(-62,20),Vector2(-71,12),Vector2(-71,-12)])
	var face:=PackedVector2Array()
	for point in base:
		var rot:=point.rotated(angle)
		face.append(origin+Vector2(rot.x*heading,rot.y))
	var bounds:=Rect2(face[0],Vector2.ZERO)
	for point in face:bounds=bounds.expand(point)
	ART.facet(self,face,bounds,material,light,shade)
	var closed:=face.duplicate()
	closed.append(face[0])
	draw_polyline(closed,Color("221c25"),5,true)
	draw_polyline(closed,light.lightened(.23),2.0,true)
	var art_center:=origin+Vector2(-32*heading,0)
	var src:=Rect2(float(badge)*80.0,0,80,64)
	draw_texture_rect_region(sheet,Rect2(art_center-Vector2(25,20),Vector2(50,40)),src,Color.WHITE,false,true)
	# Chevrón grabado en el mismo brazo; en escala de grises se lee
	# incluso si el icono paisajístico es pequeño.
	var a:=origin+Vector2(15*heading,0)
	var tip:=origin+Vector2(cos(angle)*54*heading,sin(angle)*54)
	var vector:Vector2=(tip-a).normalized()
	var ortho:=vector.orthogonal()
	draw_polyline(PackedVector2Array([tip-vector*15+ortho*12,tip,tip-vector*15-ortho*12]),Color("201b25"),8,true)
	draw_polyline(PackedVector2Array([tip-vector*15+ortho*12,tip,tip-vector*15-ortho*12]),light.lightened(.42),4.5,true)
