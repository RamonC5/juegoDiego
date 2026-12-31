extends Node2D
## Dos soportes realmente pisables en las arenas de elección. La cota que
## anima la superficie es también la del cuerpo. No hay un segundo piso invisible.
const STONE := preload("res://game/features/levels/biomes/mechanism_material.gd")
const ICE := preload("res://game/features/levels/biomes/ice_surface_art.gd")
const PAINT := preload("res://game/core/components/painted_fx.gd")
const GROUND := preload("res://game/features/bosses/early_guardian_ground.gd")
const S := CampaignBoss.State
const WINGS := [Rect2(302,543,78,15), Rect2(647,540,62,15)]
const SHELVES := [Rect2(736,489,76,15), Rect2(985,493,67,15)]
const SNOW := [Vector2(385,464), Vector2(561,656)]
const BRAKE := [Vector2(24,361),Vector2(689,1256)]
var kind := ""
var ground: GROUND
var decks: Array[AnimatableBody2D] = []
var homes: Array[Rect2] = []
var travel: Array[float] = [0.0,0.0]
var tier := 1
var chosen := -1
var powder_amount: Array[float] = [0.0,0.0]
var softening := false
var warned := 0.0
var last_grip := Vector2.ZERO
var wave_x := -2048.0
var wave_live := false
var quiet_x := 0.0
var _reduced := false
var _has_attack := false
var call_weight := 0.0
var call_spot := Vector2.ZERO
var call_phase := 0.0
var _director: Node

# La banda estática se dibuja una vez; el controlador solo repinta el polvo móvil.
class BrakeBands extends Node2D:
	func _draw() -> void:
		for strip: Vector2 in BRAKE:
			var tiles := ceili((strip.y-strip.x)/98.0)
			for i in tiles:
				var p := lerpf(strip.x,strip.y,float(i)/tiles)
				var q := lerpf(strip.x,strip.y,float(i+1)/tiles)
				ICE.powder(self,Rect2(p,600,q-p,16))


func configure(id: String, terrain: GROUND) -> void:
	kind = id
	ground = terrain
	name = "EleccionDelTerreno"
	# Por delante de la cara del terreno y detrás de Diego, sin z alto sobre el HUD.
	z_index = 0


func _ready() -> void:
	if kind == "ventisquin":
		add_child(BrakeBands.new())
		return
	for box: Rect2 in (WINGS if kind=="escaral" else SHELVES):
		homes.append(box)
		var deck := AnimatableBody2D.new()
		deck.name = "CornisaIzquierda" if decks.is_empty() else "CornisaDerecha"
		deck.collision_layer = 0
		deck.collision_mask = 0
		deck.sync_to_physics = false # El controlador padre mueve una sola vez por tick físico.
		deck.position = box.position
		var surface := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = box.size
		surface.shape = shape
		surface.position = box.size*0.5
		surface.one_way_collision = true
		surface.one_way_collision_margin = 3.0
		deck.add_child(surface)
		add_child(deck)
		decks.append(deck)


func select_grade(value: int) -> void:
	tier = value
	for deck in decks: deck.collision_layer = 1 if tier==3 else 0
	queue_redraw()


func reset() -> void:
	chosen = -1
	softening = false
	warned = 0.0
	last_grip = Vector2.ZERO
	wave_live = false
	call_weight = 0.0
	powder_amount.fill(0.0)
	travel.fill(0.0)
	for i in decks.size(): decks[i].position = homes[i].position
	queue_redraw()


func begin(turn: int, passage: int, grade: int, help_on: bool) -> void:
	select_grade(grade)
	# El primer ejemplo muestra el conjunto en reposo. No añade una ráfaga
	# ni derrumba la superficie utilizada por un niño que está aprendiendo.
	softening = turn>1 and tier==3 and not help_on
	# En hielo chosen = nieve nueva; en ruinas = la que cede; en cristal = la que pulsa.
	chosen = posmod(turn+passage,2) if softening else -1
	warned = 0.0
	wave_live = false
	_has_attack = false
	if chosen >= 0 and kind == "amatista":
		var quiet := homes[1-chosen]
		quiet_x = quiet.get_center().x


func sand_emergence(x: float) -> float:
	if kind!="escaral" or tier!=3: return x
	for i in decks.size():
		if i==chosen: continue
		var shelf:=homes[i]
		if x>shelf.position.x-18.0 and x<shelf.end.x+18.0:
			# La cornisa con soporte y el dintel son refugios físicos. Escaral
			# rodea el saliente; no atraviesa piedra para llegar a Diego.
			return shelf.position.x-70.0 if i==0 else shelf.end.x+70.0
	return x


func _read_call(state: int) -> bool:
	var previous:=call_weight
	call_weight=0.0
	if state==S.HURT:
		if not is_instance_valid(_director): _director=get_parent().get_node_or_null("GuardianReinforcements")
		if is_instance_valid(_director):
			var phase:=int(_director.get("phase"))
			var spot:Vector2=_director.get("spot")
			if phase in [2,3] and spot.is_finite():
				var elapsed:float=_director.get("clock")
				var m=_director.get("active")
				if phase==2 or (is_instance_valid(m) and m.step in [m.Step.MOUTH,m.Step.EMERGE,m.Step.NOTICE]):
					call_spot=spot
					call_phase=elapsed
					call_weight=smoothstep(.02,.34,elapsed) if phase==2 else 1.0
	return previous>0.0 or call_weight>0.0


func crystal_landing() -> float:
	# La cota alta queda al lado, nunca encima del centro de la corona.
	if chosen < 0: return 0.0
	return quiet_x + (98.0 if chosen==1 else -99.0)


func update_surface(dt: float, state: int, warning_ratio: float,
		hero: DiegoPlayer, echo: Vector2, outgoing: bool, reduced: bool) -> void:
	_reduced = reduced
	if not is_instance_valid(hero): return
	var draw_call:=_read_call(state)
	# Durante la llamada del director no pasa el reloj de las amenazas del jefe.
	warned = clampf(warning_ratio,0,1) if state==S.WARNING else (1.0 if state==S.ATTACK else 0.0)
	_has_attack = state==S.ATTACK
	wave_live = kind=="amatista" and state==S.ATTACK and outgoing
	wave_x = echo.x
	if kind=="ventisquin":
		if tier==3:
			for i in SNOW.size():
				var slot: Vector2 = SNOW[i]
				var stood := hero.is_on_floor() and hero.position.x>slot.x-18 and hero.position.x<slot.y+18 \
					and absf(hero.position.y-ground.surface(hero.position.x).x)<9.0
				# Nunca quitar agarre por debajo de un pie plantado. El parche
				# entrante siempre acaba de cuajar antes de que el jefe invierta.
				var target := 1.0 if i==chosen or (stood and powder_amount[i] >= 0.5) else 0.0
				powder_amount[i] = move_toward(powder_amount[i],target,dt*1.35)
	elif tier==3:
		for i in decks.size():
			var target := 0.0
			if i==chosen and kind=="escaral":
				# El talón de la piedra ya cruje durante un aviso completo:
				# cede a una COTA INFERIOR REAL, no desaparece bajo los pies.
				if state in [S.ATTACK,S.OPEN,S.HURT]: target = 41.0 if i==0 else 44.0
			elif i==chosen and kind=="amatista":
				# La cara de la geoda sube/baja como un pequeño pistón durante
				# el pulso. La otra queda siempre quieta para poder saltar de ella.
				if state==S.ATTACK:
					var proximity := clampf(1.0-absf(wave_x-homes[i].get_center().x)/166.0,0.0,1.0)
					target = 30.0*smoothstep(0.0,1.0,proximity)
			var box := homes[i]
			var underside := deck_rect(i).end.y
			var below := hero.position.x>box.position.x-17.0 and hero.position.x<box.end.x+17.0 \
				and hero.position.y>underside+20.0 and hero.position.y<underside+110.0
			# No descender sobre una cabeza. El jugador puede seguir por debajo
			# de una superficie unidireccional; las caras no tienen daño.
			if below and target>travel[i]: target = travel[i]
			var rate := (82.0 if target>travel[i] else 51.0) if kind=="escaral" else 92.0
			travel[i] = move_toward(travel[i],target,dt*rate)
			decks[i].position = box.position+Vector2(0,travel[i])
	if kind=="ventisquin":
		var now := Vector2(powder_amount[0],powder_amount[1])
		if last_grip != now or draw_call: queue_redraw()
		last_grip = now
	elif tier==3 or kind=="amatista" or draw_call:
		queue_redraw()


func deck_rect(index: int) -> Rect2:
	return Rect2(decks[index].position, homes[index].size)


func snow_grip(x: float) -> bool:
	for i in SNOW.size():
		var patch: Vector2 = SNOW[i]
		var mid := (patch.x+patch.y)*0.5
		if powder_amount[i]>=0.5 and absf(x-mid)<=(patch.y-patch.x)*0.5*powder_amount[i]: return true
	return x<=361.0 or x>=689.0


func _draw() -> void:
	if not is_instance_valid(ground): return
	if call_weight>0.01: _draw_material_call()
	if kind=="ventisquin":
		if tier==3:
			for i in SNOW.size():
				if powder_amount[i]>0.01: _draw_powder(i)
	elif tier==3:
		for i in decks.size():
			if kind=="escaral": _sand_wing(i)
			else: _geode_shelf(i)
	if kind=="amatista" and wave_live:
		# La cresta avanza por los azulejos bajo el MISMO proyectil que daña.
		# No dibujar una falsa línea de peligro ni llevar el efecto a los rescates.
		for x in range(285,1088,32):
			var strength := clampf(1.0-absf(x-wave_x)/64.0,0.0,1.0)
			if strength<0.08: continue
			var y := ground.surface(x).x
			var rise := 2.0+strength*4.0
			var tooth := PackedVector2Array([Vector2(x-8,y+1),Vector2(x-2,y-rise),Vector2(x+2,y-rise*.8),Vector2(x+7,y+1)])
			STONE.facet(self,tooth,Rect2(x-8,y-rise,15,rise+2),STONE.AMETHYST,Color("f1e8ff"),Color("947bab"))


func _draw_material_call() -> void:
	var p:=call_spot
	var strength:=call_weight
	# La boca procede del soporte concreto y se queda allí. Ninguna de
	# estas tres señales dibuja una trayectoria, un aviso de texto o un área de daño.
	match kind:
		"escaral":
			for side in [-1,1]:
				var groove:=PackedVector2Array([p+Vector2(side*3,-1),p+Vector2(side*12,-2),
					p+Vector2(side*20,0),p+Vector2(side*29,1)])
				draw_polyline(groove,Color(0.35,0.22,0.15,.85*strength),2.2,true)
				PAINT.stamp(self,PAINT.DUST,p+Vector2(side*13,-4),20+strength*9,Color(.9,.74,.54,.56*strength))
		"ventisquin":
			for i in 2:
				var groove:=PackedVector2Array([p+Vector2(-24,1+i*3),p+Vector2(-10,-2+i*3),
					p+Vector2(7,-2+i*2),p+Vector2(22,0+i*2)])
				draw_polyline(groove,Color(.39,.55,.69,.79*strength),1.8,true)
			PAINT.stamp(self,PAINT.DUST,p+Vector2(-8,-3),24,Color(.85,.95,1,.62*strength))
		"amatista":
			# Vibra UNA losa enrasada. La junta mate y el borde que se separa
			# siguen comunicando la llamada sin audio, color o sacudida de cámara.
			var lift:=1.0+strength*(2.5 if _reduced else 2.5+1.3*sin(13.0*call_phase))
			var shape:=PackedVector2Array([p+Vector2(-27,1),p+Vector2(-19,-lift),p+Vector2(19,-lift),
				p+Vector2(28,1),p+Vector2(15,7),p+Vector2(-16,7)])
			STONE.facet(self,shape,Rect2(p-Vector2(28,6),Vector2(56,15)),STONE.AMETHYST,Color("d4cdda"),Color("786b87"))
			var joint:=PackedVector2Array([p+Vector2(-14,1),p+Vector2(-3,4),p+Vector2(8,1),p+Vector2(15,2)])
			draw_polyline(joint,Color("4a4057"),2.0,true)


func _draw_powder(i: int) -> void:
	var extent: Vector2 = SNOW[i]
	var mid := (extent.x+extent.y)*0.5
	var half := (extent.y-extent.x)*0.5*powder_amount[i]
	var p := mid-half
	var q := mid+half
	if q-p < 1.0: return
	var edge := PackedVector2Array()
	var lower := PackedVector2Array()
	for col in 9:
		var ratio := float(col)/8.0
		var x := lerpf(p,q,ratio)
		var y := ground.surface(x).x
		edge.append(Vector2(x,y))
		lower.insert(0,Vector2(x,y+3.0+sin(PI*ratio)*7.5))
	var face := edge.duplicate()
	face.append_array(lower)
	STONE.facet(self,face,Rect2(p,ground.surface(p).x-25,q-p,55),STONE.POWDER,Color("fff9e8"),Color("88a5bc"))
	draw_polyline(edge,Color("fcf6e5"),2.6,true)
	for j in 4:
		var x := lerpf(p,q,float(j+1)/5.0)
		draw_line(Vector2(x,ground.surface(x).x+3.0),Vector2(x+2.6,ground.surface(x).x+5.0),Color("8da7b9"),1.2,true)


func _sand_wing(i: int) -> void:
	var area := deck_rect(i)
	var x := area.position.x
	var y := area.position.y
	var w := area.size.x
	# Respaldo tallado con un hueco de asiento: al quebrarse el diente, la
	# losa descansa sobre el escalón inferior, con la junta todavía visible.
	var root_x := x+(w*0.28 if i==0 else w*0.72)
	var foot := ground.surface(root_x).x+4.0
	var top := homes[i].position.y+12.0
	var rear := PackedVector2Array([Vector2(root_x-15,foot),Vector2(root_x-10,top+14),Vector2(root_x-4,top),
		Vector2(root_x+8,top),Vector2(root_x+13,top+17),Vector2(root_x+9,foot)])
	STONE.sandstone(self,rear,Rect2(root_x-15,top,29,foot-top),0.14,Color("b49875"),Color("715946"))
	var cap := PackedVector2Array([Vector2(x,y+4),Vector2(x+6,y),Vector2(x+w-4,y),Vector2(x+w,y+4),
		Vector2(x+w-8,y+15),Vector2(x+w*.61,y+17),Vector2(x+w*.36,y+13),Vector2(x+5,y+16)])
	STONE.sandstone(self,cap,Rect2(x,y,w,17),0.4,Color("edc995"),Color("956948"))
	STONE.physical_edge(self,Vector2(x+3,y),Vector2(x+w-3,y),Color("7d523a"),Color("ffdfaa"))
	var marks := PackedVector2Array([Vector2(x+w*.56-4,y),Vector2(x+w*.56+1,y+5),Vector2(x+w*.56-3,y+10),Vector2(x+w*.56-1,y+15)])
	draw_polyline(marks,Color("593b30"),2.6 if i==chosen else 1.1,true)
	if i==chosen and warned>0.0:
		var dust := Vector2(x+w*.56, y+16.0)
		PAINT.stamp(self,PAINT.DUST,dust,16.0+12.0*warned,Color(0.84,0.69,0.45,0.44+0.33*warned))


func _geode_shelf(i: int) -> void:
	var area := deck_rect(i)
	var x := area.position.x
	var y := area.position.y
	var w := area.size.x
	var cx := area.get_center().x
	var foot := ground.surface(cx).x+3.0
	# Filón anclado, más oscuro que el canto pisable. Facetas y biseles
	# comparten el material original de las cuevas; sin destello obligatorio.
	var column := PackedVector2Array([Vector2(cx-17,foot),Vector2(cx-12,y+30),Vector2(cx-17,y+14),
		Vector2(cx+12,y+13),Vector2(cx+14,y+35),Vector2(cx+7,foot-27),Vector2(cx+16,foot)])
	STONE.facet(self,column,Rect2(cx-18,y+12,36,maxf(8,foot-y-12)),STONE.AMETHYST,Color("817496"),Color("4b485f"))
	var face := PackedVector2Array([Vector2(x,y+3),Vector2(x+6,y),Vector2(x+w-5,y),Vector2(x+w,y+4),
		Vector2(x+w-9,y+13),Vector2(cx+1,y+21),Vector2(x+12,y+17)])
	STONE.facet(self,face,Rect2(x,y,w,21),STONE.AMETHYST,Color("d9d3e2"),Color("78667e"))
	STONE.physical_edge(self,Vector2(x+3,y),Vector2(x+w-3,y),Color("58465e"),Color("ece7ee"))
	if i==chosen and (warned>0.0 or _has_attack):
		var amount := warned if not _has_attack else clampf(1.0-absf(wave_x-cx)/150.0,0.0,1.0)
		if amount>0.08: STONE.resonance(self,Vector2(cx,y+8.0),1,Color("eae4f2"),6.0+2.0*amount,true)
