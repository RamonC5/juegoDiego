extends ForestCanopyBranch
## Raíces y horquillas del bosque: el borde de apoyo coincide con el musgo.
const FINISH := preload("res://game/features/levels/biomes/forest_mechanism_finish.gd")
var timber_light:=Color.WHITE
var mirrored:=false

func _draw()->void:
	var art_width:=dimensions.x/.73
	var art_height:=art_width*FINISH.LIMB.get_height()/FINISH.LIMB.get_width()
	if mirrored:
		draw_set_transform(Vector2(dimensions.x,0),0,Vector2(-1,1))
	draw_texture_rect(FINISH.LIMB,Rect2(-art_width*.22,-art_height*FINISH.RIM,art_width,art_height),false,timber_light)
	draw_set_transform(Vector2.ZERO)
