extends Node2D
## Terreno de las tres arenas medias. El mismo perfil genera el apoyo real,
## su canto y sus materiales; las juntas no tienen paredes invisibles.
const ICE := preload("res://game/features/levels/biomes/ice_surface_art.gd")
const STONE := preload("res://game/features/levels/biomes/mechanism_material.gd")
const ICE_LEFT := 195.0
const ICE_RIGHT := 1005.0
const ICE_PROFILE := [Vector2(359,600), Vector2(388,603), Vector2(423,614),
	Vector2(468,635), Vector2(519,643), Vector2(570,635), Vector2(615,614),
	Vector2(662,602), Vector2(691,600)]
const SOLAR_PROFILE := [Vector2(404,600), Vector2(426,604), Vector2(462,624),
	Vector2(535,624), Vector2(573,603), Vector2(597,600)]
const CRYSTAL_PROFILE := [Vector2(228,600), Vector2(372,600), Vector2(397,604), Vector2(418,624),
	Vector2(442,621), Vector2(469,600), Vector2(578,600), Vector2(602,610),
	Vector2(628,627), Vector2(648,612), Vector2(667,600), Vector2(812,600)]
var kind := ""
var profiles: Array[PackedVector2Array] = []


func configure(id: String) -> void:
	kind = id
	match kind:
		"ventisquin": profiles.append(PackedVector2Array(ICE_PROFILE))
		"escaral": profiles.append(PackedVector2Array(SOLAR_PROFILE))
		"amatista":
			profiles.append(PackedVector2Array(CRYSTAL_PROFILE))


func _ready() -> void:
	z_index = -1
	if kind == "ventisquin":
		# Nieve de decoración a espaldas del recorrido. La franja del
		# anclaje queda en y=600 y el perfil pisable se pinta aparte.
		var snow: Texture2D = load("res://game/assets/textures/guardians/snow.png")
		for x in [ICE_LEFT,ICE_RIGHT]:
			var pile := Sprite2D.new()
			pile.texture = snow
			pile.scale = Vector2.ONE*0.49
			pile.position = Vector2(x,600.0-snow.get_height()*pile.scale.y*0.5)
			pile.z_index = -1
			pile.modulate = Color("a9c2de")
			add_child(pile)
	for path in profiles:
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		add_child(body)
		# Contorno estanco desde la superficie hasta el subsuelo. Sin pared
		# interior en las uniones con los bancos/umbrales de cada extremo.
		var polygon := CollisionPolygon2D.new()
		var points := path.duplicate()
		points.append(Vector2(path[-1].x, 1120.0))
		points.append(Vector2(path[0].x, 1120.0))
		polygon.polygon = points
		body.add_child(polygon)


func surface(x: float) -> Vector2:
	for path in profiles:
		for i in range(path.size() - 1):
			var a := path[i]
			var b := path[i+1]
			if x >= a.x and x <= b.x:
				var grade := (b.y-a.y)/(b.x-a.x)
				return Vector2(a.y+(x-a.x)*grade,grade)
	return Vector2(600.0,0.0)


func _draw() -> void:
	# Los apoyos altos nacen de la roca del plano trasero. Los caminos
	# bajos pasan por delante; no se añade una columna de colisión falsa.
	match kind:
		"escaral": _rear_support(Rect2(456,518,121,34),516.0)
		"ventisquin": _rear_support(Rect2(403,509,164,40),486.0)
		"amatista":
			_rear_support(Rect2(390,494,61,24),420.0)
			_rear_support(Rect2(599,478,61,24),629.0)
	for path in profiles:
		var lower := Color("24415f") if kind == "ventisquin" else (Color("3b2749") if kind == "amatista" else Color("624030"))
		var upper := Color("85bada") if kind == "ventisquin" else (Color("af91c5") if kind == "amatista" else Color("c29b6c"))
		_paint_biome_strata(path)
		if kind == "ventisquin":
			ICE.glacier(self,path,PackedFloat32Array([22,30,39,47,51,47,39,30,22]),2.0)
			# Las rozaduras de patín se incrustan debajo de la cota física.
			for i in range(12):
				var x := lerpf(path[0].x+12,path[-1].x-16,float(i)/11.0)
				var surface_y := surface(x).x
				draw_line(Vector2(x,surface_y+9),Vector2(x+10,surface(x+10).x+14),Color("def1f39f"),2.1,true)
		else:
			var edge := path.duplicate()
			for i in edge.size():
				edge[i].y += 4
			draw_polyline(edge,lower,7.0,true)
			draw_polyline(path,upper.lightened(0.35),2.6,true)


func _paint_biome_strata(path: PackedVector2Array) -> void:
	# La veta original continúa por la curva, con la escala del terreno
	# vecino. No estirar una tesela hasta el fondo vertical del escenario.
	var atlas := STONE.TERRAIN
	var cell_size := atlas.get_size()/Vector2(2,3)
	var cell_index := Vector2(1,0) if kind == "ventisquin" else (Vector2(0,1) if kind == "amatista" else Vector2.ZERO)
	var cell := Rect2(cell_size*cell_index+Vector2(1,0),cell_size-Vector2(2,1)).grow(-1.5)
	var tile_w := cell.size.x*94.0/cell.size.y
	var tint := Color("afb0c1") if kind == "amatista" else Color.WHITE
	var ambient := Color("6c6266") if kind == "escaral" else Color("506279")
	for i in range(path.size()-1):
		var a := path[i]
		var b := path[i+1]
		var x := a.x
		while x < b.x-0.01:
			var number := floori(x/tile_w + 0.00001)
			var right := minf(b.x,maxf(x+0.02,(number+1)*tile_w))
			var u := clampf(x/tile_w-number,0,1)
			var u2 := clampf(right/tile_w-number,0,1)
			if posmod(number,2) != 0:
				u = 1.0-u
				u2 = 1.0-u2
			var y0 := lerpf(a.y,b.y,inverse_lerp(a.x,b.x,x))
			var y1 := lerpf(a.y,b.y,inverse_lerp(a.x,b.x,right))
			var depth := 0.0
			for row in 7:
				var h := 94.0 if row == 0 else 76.0
				var v := 0.0 if row == 0 else (1.0 if row % 2 == 1 else 0.32)
				var v2 := 1.0 if row == 0 else (0.32 if row % 2 == 1 else 1.0)
				var face := PackedVector2Array([Vector2(x,y0+depth),Vector2(right,y1+depth),
					Vector2(right,y1+depth+h),Vector2(x,y0+depth+h)])
				var uv := PackedVector2Array()
				for q: Vector2 in [Vector2(u,v),Vector2(u2,v),Vector2(u2,v2),Vector2(u,v2)]:
					uv.append((cell.position+q*cell.size)/atlas.get_size())
				var top := tint.lerp(ambient,smoothstep(56.0,350.0,depth))
				var bottom := tint.lerp(ambient,smoothstep(56.0,350.0,depth+h))
				draw_polygon(face,PackedColorArray([top,top,bottom,bottom]),uv,atlas)
				depth += h
			x = right


func _rear_support(deck: Rect2, root_x: float) -> void:
	var y := deck.end.y-7.0
	var floor := surface(root_x).x+9.0
	var top_w := deck.size.x*0.36
	var path := PackedVector2Array([Vector2(root_x-top_w,y),Vector2(root_x+top_w*0.76,y),
		Vector2(root_x+top_w*0.53,lerpf(y,floor,0.27)),Vector2(root_x+top_w*0.86,lerpf(y,floor,0.64)),
		Vector2(root_x+top_w*0.64,floor),Vector2(root_x-top_w*0.64,floor),
		Vector2(root_x-top_w*0.48,lerpf(y,floor,0.58)),Vector2(root_x-top_w*0.73,lerpf(y,floor,0.2))])
	var bounds := Rect2(Vector2(root_x-top_w,y),Vector2(top_w*2,floor-y))
	if kind == "escaral":
		STONE.sandstone(self,path,bounds,0.32,Color("d4b68f"),Color("856849"))
		for i in 2:
			var joint := lerpf(y,floor,float(i+1)/3.0)
			draw_line(Vector2(root_x-top_w*0.55,joint),Vector2(root_x+top_w*0.51,joint),Color("674b3b"),1.8,true)
	else:
		var material := STONE.GLACIER if kind == "ventisquin" else STONE.AMETHYST
		var tint := Color("adcfe3") if kind == "ventisquin" else Color("ad8bc1")
		STONE.facet(self,path,bounds,material,tint,tint.darkened(0.35))
