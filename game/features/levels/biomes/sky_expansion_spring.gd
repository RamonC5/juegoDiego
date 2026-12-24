extends ForestVineTarget
## Almohadilla de lona suspendida y muelle visible, su cara superior
## coincide con la colisión del rebote. No genera impulso desde un sensor.
const ART:=preload("res://game/features/levels/biomes/mechanism_material.gd")
var stage:ForestStage
var bounces:=0
func bounce(hero:DiegoPlayer)->bool:
	if not super.bounce(hero):return false
	hero.velocity.y=-920.0
	bounces+=1
	return true

func _physics_process(delta:float)->void:
	if intact:return
	elapsed+=delta
	if elapsed>=0.58:reset_target()
	else:queue_redraw()

func _draw()->void:
	var drop:=sin(clampf(elapsed/0.58,0,1)*PI)*12.0 if not intact else 0.0
	var a:=Vector2(-80,drop)
	var b:=Vector2(80,drop)
	var face:=PackedVector2Array([a,b,b+Vector2(-12,18),Vector2(0,28+drop),a+Vector2(12,18)])
	ART.facet(self,face,Rect2(-80,drop,160,29),ART.SAILCLOTH,Color("f4dabb"),Color("8b6b85"))
	ART.physical_edge(self,a,b,Color("536478"),Color("fff4db"))
	for x in [-51.0,51.0]:
		draw_line(Vector2(x,20+drop),Vector2(x,49),Color("687a87"),5,true)
		ART.prop(self,ART.ROPE_KNOT,Vector2(x,49),19)
