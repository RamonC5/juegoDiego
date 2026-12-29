extends Node2D
## Jaula sobre guías remachadas; el tablero físico, las cadenas y el
## personaje bajan a la misma cota, también con movimiento reducido.
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const FORGE := preload("res://game/features/levels/biomes/volcan_foundry_art.gd")
const CHAIN := preload("res://game/assets/textures/guardians/chain.png")
const BRIDGE := preload("res://game/assets/textures/guardians/bridge.png")
const CEILING := 90.0
const START_Y := 326.0
const FLOOR_Y := 600.0
var deck := AnimatableBody2D.new()
var front := Node2D.new()
var height_y := START_Y
var opening := 0.0


func _ready() -> void:
	z_index = -1
	deck.name = "AscensorDeTuti"
	deck.sync_to_physics = false
	deck.collision_layer = 1
	deck.collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(134,14)
	var support := CollisionShape2D.new()
	support.shape = shape
	support.position.y = 7
	support.one_way_collision = true
	support.one_way_collision_margin = 8.0
	deck.add_child(support)
	add_child(deck)
	front.z_index = 2
	add_child(front)
	front.draw.connect(_draw_front)
	set_position_of_cage(START_Y,0.0)


func set_position_of_cage(y: float, aperture: float) -> void:
	height_y = y
	opening = aperture
	deck.position = Vector2(0,y)
	queue_redraw()
	front.queue_redraw()


func _draw() -> void:
	for x in [-78.0,78.0]:
		var crown := Vector2(x,CEILING)
		var foot := Vector2(x,FLOOR_Y)
		FORGE.girder(self,crown,foot,14.0,Color("685963"))
		FORGE.girder(self,foot-Vector2(x*0.30,17),foot,11.0,Color("59464c"))
		for y in range(int(CEILING+15),int(FLOOR_Y),75):
			ART.rivet(self,Vector2(x,y),4.4,Color("b9946e"))
	FORGE.girder(self,Vector2(-94,CEILING),Vector2(94,CEILING),21,Color("8d7773"))
	for x in [-47.0,47.0]:
		ART.prop(self,ART.WINCH,Vector2(x,CEILING),31)
		var end_y := height_y-120.0
		var chain_count := maxi(1,ceili((end_y-CEILING)/60.0))
		var span := (end_y-CEILING)/float(chain_count)+4.0
		for j in chain_count:
			var y := lerpf(CEILING,end_y,(j+0.5)/chain_count)
			draw_set_transform(Vector2(x,y),PI*0.5)
			draw_texture_rect(CHAIN,Rect2(-span*0.5,-span*78.0/560.0,span,span*78.0/280.0),false,Color("ccb097"))
		draw_set_transform(Vector2.ZERO)
	draw_texture_rect_region(BRIDGE,Rect2(-67,height_y,134,20.1),Rect2(0,0,280,42),Color("e1c4a0"),false,true)
	FORGE.platform_edge(self,-67,67,height_y,false)
	for x in [-60.0,60.0]:
		FORGE.girder(self,Vector2(x,height_y-122),Vector2(x,height_y+5),10,Color("5d535c"))
	FORGE.girder(self,Vector2(-63,height_y-121),Vector2(63,height_y-121),15,Color("83716b"))


func _draw_front() -> void:
	# Dos mitades de celosía que se abren hacia las guías. El suelo no
	# desaparece al abrirse: el mismo cuerpo físico llega hasta la roca.
	for side: int in [-1,1]:
		var shift := side*46.0*opening
		for i in 2:
			var x := side*(12.0+i*24.0)+shift
			ART.slab(front,Rect2(x-2.7,height_y-113.0,5.4,111.0),ART.IRON,Color("a8a2a3"))
		var beam_x := -58.0+shift if side==-1 else shift
		ART.slab(front,Rect2(beam_x,height_y-59.0,58.0,5.0),ART.IRON,Color("b2a08e"))
	if opening < 0.99:
		ART.prop(front,ART.LOCK,Vector2(0,height_y-56),30,Color(1,1,1,1.0-opening))
