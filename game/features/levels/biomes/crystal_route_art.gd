extends RefCounted
## Seis composiciones locales de 05-cristal. Las aristas de las plataformas
## las dibuja la pintura original. Aquí solo incrustamos vetas en rectángulos
## sólidos y dibujamos anclajes decorativos al fondo de la roca física.
## Sin procesos, colisiones, sensores ni arte cargado de otro bioma.
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const CRYSTAL_PATH := "res://game/assets/textures/remaster/world5.webp"
const INK := Color("352646")
const QUARTZ := Color("b8abd2")


static func install(stage: ForestStage) -> void:
	if not is_instance_valid(stage) or not stage._authored_campaign \
		or stage.DEFINITION.world_id != "world_05" or stage.DEFINITION.level_number not in [1,2,3]:
		return
	install_sites(stage,stage.get_meta(&"crystal_route_variation", []),&"CrystalRouteDecoration")


static func install_sites(stage: ForestStage, sites: Array, group_name: StringName) -> void:
	if sites.is_empty() or stage.get_node_or_null(NodePath(String(group_name))) != null:
		return
	var group := Node2D.new()
	group.name = group_name
	group.add_to_group(&"crystal_route_art")
	stage.add_child(group)
	# Referencia sólo local a la escena, ligada a la señal de cada
	# panel. El script estático no retiene esta atlas de 1152 × 1152
	# al salir de Cristal hacia el selector u otro bioma.
	var texture:=load(CRYSTAL_PATH) as Texture2D
	for site: Dictionary in sites:
		if site.has("massif"):
			_install_fractured_underside(stage,site)
		var backdrop := Node2D.new()
		backdrop.name = String(site.id)
		backdrop.position = site.bounds.position
		backdrop.z_index = -2
		group.add_child(backdrop)
		var plan := _plan(stage, site)
		backdrop.set_meta(&"crystal_art_plan", plan)
		backdrop.draw.connect(_draw_site.bind(backdrop, site, plan, texture))
		# Acabado de caras físicas, después del terreno pero detrás de Diego.
		# Se queda dentro del cuerpo registrado, nunca encima de una trayectoria.
		if not site.get("solid", []).is_empty():
			var faces := Node2D.new()
			faces.name = String(site.id) + "Facets"
			faces.position = site.bounds.position
			faces.z_index = -1
			group.add_child(faces)
			faces.draw.connect(_draw_faces.bind(faces, site))


static func _floor_at(stage: ForestStage, x: float, y: float) -> Vector2:
	var best := INF
	for rect: Rect2 in stage.DEFINITION.ground_sections:
		if rect.position.x < x and x < rect.end.x and rect.position.y >= y + 4.0:
			best = minf(best, rect.position.y)
	for rect: Rect2 in stage.DEFINITION.recovery_platforms:
		if rect.position.x + 6 < x and x < rect.end.x - 6 and rect.position.y >= y + 4.0:
			best = minf(best, rect.position.y)
	return Vector2(x,best)


static func _plan(stage: ForestStage, site: Dictionary) -> Dictionary:
	var anchors: Array[Dictionary] = []
	# Colgantes de cristal en la cara inferior de las cornisas de verdad,
	# no una pilastra ancha que confunda los atajos con un muro colisionable.
	var raised: Array = site.get("raised", [])
	for i in raised.size():
		var r: Rect2 = raised[i]
		var underside := Vector2(r.position.x + r.size.x * (0.25 if i % 2 == 0 else 0.74), r.end.y-7)
		var below := _floor_at(stage, underside.x, underside.y)
		if is_finite(below.y) and below.y - underside.y > 44.0:
			anchors.append({"top":underside,"floor":below,"length":minf(43.0,(below.y-underside.y)*0.43),"angle":-0.18 if i%2==0 else 0.22})
	var rail: Dictionary = {}
	if site.has("moving_id"):
		for mover in stage.moving_platforms:
			if not is_instance_valid(mover) or mover.definition.platform_id != site.moving_id:
				continue
			# La garganta de la geoda alcanza la veta y no una guía flotante.
			var a := mover.definition.start_position + Vector2(0, 38)
			var b := mover.definition.end_position + Vector2(0, 38)
			var root_a := _floor_at(stage,a.x,a.y)
			var root_b := _floor_at(stage,b.x,b.y)
			if not is_finite(root_a.y) or not is_finite(root_b.y):
				break
			rail = {"a":a,"b":b,"root_a":root_a,"root_b":root_b}
			# Retirar exactamente la línea decorativa antigua (no física).
			for child in stage.get_children():
				var line := child as Line2D
				if line != null and line.z_index == -3 and line.points.size() == 2 \
					and ((line.points[0].is_equal_approx(a) and line.points[1].is_equal_approx(b)) \
					or (line.points[1].is_equal_approx(a) and line.points[0].is_equal_approx(b))):
					line.hide()
					break
			break
	return {"anchors":anchors,"rail":rail}


static func _draw_site(canvas: Node2D, site: Dictionary, plan: Dictionary, texture:Texture2D) -> void:
	var origin: Vector2 = canvas.position
	for data: Dictionary in plan.anchors:
		var root: Vector2 = data.top-origin
		# La textura facetada forma una inclusión corta hacia abajo. Tono de
		# fondo: el canto jugable sigue siendo el raster brillante de la losa.
		var point := root + Vector2.from_angle(PI*0.5+float(data.angle))*float(data.length)
		_mineral(canvas, root, point, 16.0, Color("8979ac"), Color("4d3e6f"))
		var side := signf(float(data.angle))
		_mineral(canvas, root+Vector2(side*12.0,0),root+Vector2(side*25.0,float(data.length)*0.63),9.0,Color("716991"),Color("3a3055"))
	# Los distintos capítulos tienen un motivo pintado local, pero no
	# una nueva copia del fondo extendida delante de las plataformas.
	if site.id == &"mica_hendida":
		# La pequeña geoda queda en el fondo físico de la grieta.
		_cluster(canvas,texture,Vector2(16635,680)-origin,Vector2i(0,1),88.0)
	elif site.id in [&"veta_de_amatista",&"muelle_de_geoda",&"pasaje_de_resonancia"]:
		# Inclusión a ras de suelo: nunca dibujar una falsa colisión.
		_cluster(canvas,texture,Vector2(site.bounds.get_center().x,600)-origin,Vector2i(0,1),104.0)
	elif site.id == &"estratos_gemelos":
		_cluster(canvas,texture,Vector2(14320,600)-origin,Vector2i(0,1),78.0)
	elif site.id == &"tridente_de_cuarzo":
		_cluster(canvas,texture,Vector2(1380,600)-origin,Vector2i(0,1),74.0)
	elif site.id == &"coda_de_cornisas":
		# El grupo de columnas se distingue de la ruta anterior y se
		# apoya en tierra; la decoración baja nunca cubre los premios.
		_cluster(canvas,texture,Vector2(50430,600)-origin,Vector2i(0,1),91.0)
	if not plan.rail.is_empty():
		var a:Vector2 = plan.rail.a-origin
		var b:Vector2 = plan.rail.b-origin
		_rail_end(canvas,a,plan.rail.root_a-origin)
		_rail_end(canvas,b,plan.rail.root_b-origin)
		# Veta de cuarzo del transporte: nervios oscuros y pequeños
		# segmentos de luz, no borde transitable. Termina en ambos raíles.
		canvas.draw_line(a,b,Color("423252"),7.8,true)
		canvas.draw_line(a,b,Color("87749f"),3.7,true)
		canvas.draw_dashed_line(a,b,Color("c0b9dc"),1.6,15.0,true,true)
		var direction:=(b-a).normalized()
		var perpendicular:=direction.orthogonal()
		for i in range(1,6):
			var p:=a.lerp(b,float(i)/6.0)
			_mineral(canvas,p-perpendicular*4,p+perpendicular*19,8.0,Color("75658e"),Color("3b3155"))


# Racimos raster de la atlas original: región completa con alfa, proporción
# uniforme y pie empotrado un par de píxeles en el suelo real.
static func _cluster(canvas:Node2D,texture:Texture2D,foot:Vector2,cell:Vector2i,width:float)->void:
	if texture==null:
		return
	var source:=Rect2(Vector2(cell)*384,Vector2(384,384)).grow(-2)
	canvas.draw_texture_rect_region(texture,Rect2(foot-Vector2(width*0.5,width-3),Vector2.ONE*width),source,Color("a198b5"),false,true)


static func _rail_end(canvas:Node2D, at:Vector2, root:Vector2)->void:
	if root.y-at.y>12:
		var stem:=PackedVector2Array([at+Vector2(-7,1),at+Vector2(6,1),root+Vector2(12,1),root+Vector2(-11,1)])
		ART.facet(canvas,stem,Rect2(at+Vector2(-12,1),Vector2(24,root.y-at.y)),ART.AMETHYST,Color("8875ab"),Color("433657"))
		canvas.draw_line(at+Vector2(-2,3),root+Vector2(-4,-3),Color("c1acdf81"),1.8,true)
	ART.prop(canvas,ART.QUARTZ,root-Vector2(0,13),34,Color("9689b0"))
	ART.prop(canvas,ART.DIAMOND,at,30,Color("b8abcf"))


static func _mineral(canvas:Node2D,root:Vector2,tip:Vector2,width:float,light:Color,dark:Color)->void:
	var d:=tip-root
	if d.length()<6.0:
		return
	var n:=d.normalized().orthogonal()*width*0.5
	var profile:=PackedVector2Array([root-n,root+n,root.lerp(tip,0.64)+n*0.62,tip,root.lerp(tip,0.58)-n*0.74])
	var bounds:=Rect2(profile[0],Vector2.ZERO)
	for p in profile:
		bounds=bounds.expand(p)
	ART.facet(canvas,profile,bounds,ART.AMETHYST,light,dark)
	canvas.draw_line(root,tip,Color(light,0.61),1.5,true)


static func _draw_faces(canvas:Node2D,site:Dictionary)->void:
	for rect:Rect2 in site.get("solid",[]):
		# Superficie: la piedra original define todo su perfil. Las inclusiones
		# se limitan exactamente a la cara del cuerpo opaco añadido.
		var r:=Rect2(rect.position-canvas.position,rect.size)
		var n:=maxi(1,floori(r.size.x/100.0))
		for i in n:
			var x:=r.position.x+r.size.x*(float(i)+0.5)/float(n)
			var h:=minf(r.size.y-18.0,42.0+float(i%2)*18.0)
			if h<=18.0:
				continue
			var root:=Vector2(x,r.end.y-7)
			var tip:=root+Vector2(8.0 if i%2==0 else -6.0,-h)
			_mineral(canvas,root,tip,minf(22.0,r.size.x*0.12),Color("c0a3de"),Color("6c548d"))
			if r.size.y>=120.0:
				_mineral(canvas,root+Vector2(-20,0),tip+Vector2(-18,10),14.0,Color("a6a6d7"),Color("534b8b"))


# El canto inferior del macizo V2 no termina en una recta rectangular.
# Cada fractura usa mineral raster de 0.45 y su propia forma de colisión.
# La parte superior está empotrada en la roca sólida; las puntas bajas
# limitadas preservan el espacio de salto del túnel. Sin sombras falsas.
static func _install_fractured_underside(stage:ForestStage,site:Dictionary)->void:
	for rect:Rect2 in site.massif:
		var rock:=StaticBody2D.new()
		rock.name="CantoFacetado"
		rock.position=Vector2(rect.position.x,rect.end.y)
		rock.collision_layer=1
		rock.collision_mask=0
		rock.z_index=-2 # La pintura del macizo oculta el empotramiento superior.
		stage.add_child(rock)
		var profiles:Array[PackedVector2Array]=[]
		var n:=ceili(rect.size.x/116.0)
		var w:=rect.size.x/float(n)
		for i in n:
			var x:=float(i)*w
			# Variar muestras de longitud, relieve y profundidad, manteniendo
			# empalmes reales. El espesor extra máximo es 13 px.
			var ridge:=5.0+float(posmod(roundi(rect.position.x)+i*7,8))
			var profile:=PackedVector2Array([Vector2(x,-20),Vector2(x+w,-20),
				Vector2(x+w,0),Vector2(x+w*0.78,4),Vector2(x+w*0.52,ridge),
				Vector2(x+w*0.22,3),Vector2(x,0)])
			var shape:=CollisionPolygon2D.new()
			shape.polygon=profile
			rock.add_child(shape)
			profiles.append(profile)
		rock.draw.connect(_draw_fractures.bind(rock,profiles))


static func _draw_fractures(rock:Node2D,profiles:Array[PackedVector2Array])->void:
	for i in profiles.size():
		var profile:=profiles[i]
		var area:=Rect2(profile[0],Vector2.ZERO)
		for point:Vector2 in profile:
			area=area.expand(point)
		var hue:=Color("89759a") if i%2==0 else Color("9686a4")
		ART.facet(rock,profile,area,ART.AMETHYST,hue,Color("524466"))
