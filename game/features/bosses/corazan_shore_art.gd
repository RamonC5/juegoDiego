extends Node2D
## La costa ya pintada se monta a escala de sus materiales, sin dibujar
## superficies falsas sobre el carril. El noray lleva vueltas de maroma de
## sección redonda; la misma cara interior del macizo detiene la pinza.
const JETTY := preload("res://game/assets/textures/environments/costa_de_coral/penasco_v002.webp")
const PILLAR := preload("res://game/assets/textures/environments/costa_de_coral/columna_v002.webp")
const LIMESTONE := preload("res://game/assets/textures/environments/costa_de_coral/repisa_v002.webp")
const CAST := preload("res://game/assets/textures/environments/costa_de_coral/campana_v002.webp")
const SHELL := preload("res://game/assets/textures/environments/costa_de_coral/concha_v002.webp")
var boss: Node2D
func _draw() -> void:
	# Un único frente calcáreo pintado, con grietas, sombras, oquedades y
	# corales secos. La pasada anterior repetía dos rectángulos naranjas.
	# La cota del frente superior queda a y=600; los corales del borde
	# trasero son atrezo bajo, no peldaños invisibles.
	var world_floor:float=get_parent().FLOOR_Y
	var rock_scale:=1280.0/JETTY.get_width()
	var top:=world_floor-56.0*rock_scale
	for i in 5:
		var h:=238.0+(i%3)*24.0
		draw_texture_rect_region(PILLAR,Rect2(35+i*264,world_floor+267,98,h),Rect2(8,117,155,304),Color("8da19a"))
	draw_texture_rect(JETTY,Rect2(0,top,1280,JETTY.get_height()*rock_scale),false,Color("fff1d2"))
	# Un canto salpicado de conchas pequeñas da aviso de ambos bordes incluso
	# sin sonido. Tienen el valor intermedio de la arena, no el del munible.
	for side in 2:
		for i in 7:
			var x := 10.0 + i * (17.0+i*0.9)
			if side==1: x=1280-x
			var w := 8.0+(6-i)*0.82
			draw_set_transform(Vector2(x,604.0+fmod(i*13.0,6.0)),(i%3-1)*.27)
			draw_texture_rect(SHELL,Rect2(-w*.5,-w*.4,w,w*.8),false,Color("d8b092"))
		draw_set_transform(Vector2.ZERO,0)
	# Repisas de recuperación finitas, con contacto en el estrato superior.
	for rect in get_parent().LANDINGS:
		_stone(rect,Color("eedaac"))
	for rect in get_parent().TERRACES:
		_stone(rect,Color("fff2d9"))
	for ends in get_parent().RAMPS:
		var a:Vector2=ends[0]
		var b:Vector2=ends[1]
		var edge:=PackedVector2Array([a,b,Vector2(b.x,604),Vector2(a.x,604)])
		var uv:=PackedVector2Array([Vector2(.11,.12),Vector2(.87,.12),Vector2(.87,.88),Vector2(.11,.88)])
		draw_polygon(edge,PackedColorArray([Color("fff0d4")]),uv,LIMESTONE)
	for i in get_parent().BREAKWATERS.size():
		var rect: Rect2 = get_parent().BREAKWATERS[i]
		var at := rect.position
		# Caliza perforada, sombrerete de bronce con labio y maroma: sin
		# poste fino decorativo donde en realidad hay un obstáculo de 48px.
		draw_texture_rect_region(PILLAR,Rect2(at+Vector2(0,3),rect.size+Vector2(0,2)),Rect2(11,110,150,267),Color("ede1bb"))
		draw_texture_rect_region(CAST,Rect2(at-Vector2(0,0),Vector2(rect.size.x,11)),Rect2(105,78,244,45),Color("d2bf90"))
		for j in 3:
			var a := at+Vector2(1,23+j*7)
			var points:=PackedVector2Array([a,a+Vector2(10,4),a+Vector2(31,2),a+Vector2(46,-6)])
			draw_polyline(points,Color("5a3b2b"),5.3,true)
			draw_polyline(points,Color("c49f66"),3.2,true)
			for k in 6:
				var p:=a+Vector2(5+k*6.8,3.8-maxf(0,k-2)*1.6)
				draw_line(p,p+Vector2(1.9,-2.5),Color("f7dfb0"),1.5,true)
		# La cara que engancha está ilustrada en el mismo sitio que el barrido
		# de la pinza. En dominio, tras soltarla la anterior cae contra la
		# piedra: queda una argolla erguida y otra plegada (también en gris).
		var usable:bool=not is_instance_valid(boss) or int(boss._live_bollard)<0 or int(boss._live_bollard)==i
		var active:bool=is_instance_valid(boss) and boss.caught_on_bollard and boss.last_bollard==i
		var x:=rect.end.x-11.0 if i==0 else at.x-10.0
		var ring:=Rect2(x,at.y+13,22,23) if usable else Rect2(x,at.y+29,22,7)
		draw_texture_rect_region(CAST,ring,Rect2(324,0,70,57),Color("fff1b1") if usable else Color("8c7762"))
		if active and usable:
			draw_line(Vector2(x+10,at.y+30),Vector2(x+6,at.y+35),Color("fff0bb"),1.7,true)

func _stone(rect: Rect2,tint: Color) -> void:
	# Solo recortar extremos hundidos: el remate de roca coincide con el
	# plano de las botas. Los poros y los corales menores no son colisión.
	draw_texture_rect_region(LIMESTONE,rect,Rect2(35,12,360,144),tint)
