extends ForestMovingPlatform
## Aerolita con cuerda: atraca en el extremo próximo, responde al
## embarque físico. El balancín gira su cuerpo, no solamente el dibujo.
const ART:=preload("res://game/features/levels/biomes/mechanism_material.gd")
var stage:ForestStage
var profile:=&"carrier"
var progress:=0.0
var destination:=0.0
var speed:=0.0
var latched:=false
var ride_count:=0
var _angle_velocity:=0.0
var _pose_clock:=0.0


func _ready()->void:
	super._ready()
	add_to_group(&"sky_camera_landings")
	if profile==&"balance":
		set_meta(&"sky_balancer",true)


func _physics_process(delta:float)->void:
	var hero:=stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		return
	if absf(hero.position.x-definition.start_position.x)>1600 and absf(hero.position.x-definition.end_position.x)>1600:
		return
	var aboard:=carries(hero)
	if profile==&"balance":
		var load_x:=clampf((hero.position.x-position.x)/(definition.width*0.5),-1,1) if aboard else 0.0
		_angle_velocity+= (load_x*9.5-rotation*32.0-_angle_velocity*8.0)*delta
		rotation=clampf(rotation+_angle_velocity*delta,-0.23,0.23)
		if aboard and not latched:ride_count+=1
		latched=aboard
		return
	if aboard and not latched:
		destination=1.0 if progress<0.5 else 0.0
		ride_count+=1
	elif not aboard:
		destination=0.0 if absf(hero.position.x-definition.start_position.x)<absf(hero.position.x-definition.end_position.x) else 1.0
	latched=aboard
	var rate:=1.0/maxf(definition.travel_seconds,0.5)
	speed=move_toward(speed,rate if absf(progress-destination)>0.015 else 0.0,delta*1.1)
	progress=move_toward(progress,destination,delta*speed)
	var curvature:=sin(progress*PI)
	var rise:=32.0*curvature if profile==&"carrier" else 84.0*curvature
	position=definition.start_position.lerp(definition.end_position,progress)-Vector2(0,rise)
	_pose_clock+=delta
	if _pose_clock>0.032:
		_pose_clock=0.0
		queue_redraw()


func reset_cycle()->void:
	super.reset_cycle()
	progress=0.0
	speed=0.0
	destination=0.0
	rotation=0.0
	_angle_velocity=0.0
	latched=false


func camera_landing_rect()->Rect2:
	return Rect2(position-Vector2(definition.width*0.5,0),Vector2(definition.width,24))


func _draw()->void:
	var w:=definition.width*0.5
	var hull:=PackedVector2Array([Vector2(-w,0),Vector2(w,0),Vector2(w-14,22),
		Vector2(w*0.48,34),Vector2(-w*0.48,34),Vector2(-w+14,22)])
	ART.facet(self,hull,Rect2(-w,0,2*w,35),ART.SAILCLOTH,Color("eed9b7"),Color("8492a1"))
	ART.physical_edge(self,Vector2(-w,0),Vector2(w,0),Color("536579"),Color("fff0d6"))
	for x in [-w+12,w-12]:
		ART.rivet(self,Vector2(x,13),5,Color("e8c99a"))
	if profile==&"balance":
		ART.rivet(self,Vector2(0,20),9,Color("d4c3a9"))
	else:
		var mast:=Vector2(0,-95)
		for edge in [-w+18,w-18]:
			draw_line(Vector2(edge,1),mast,Color("5c657b"),3.5,true)
		var canopy:=PackedVector2Array([Vector2(-w*0.72,-87),Vector2(-w*0.33,-121),Vector2(w*0.35,-121),Vector2(w*0.72,-87),Vector2(0,-70)])
		ART.facet(self,canopy,Rect2(-w,-125,w*2,60),ART.SAILCLOTH,Color("e7f0e2"),Color("b58376"))
		ART.rivet(self,mast,5,Color("fff0b7"))
		var pulley:=Vector2(0,415.0-position.y)
		draw_line(Vector2(0,-118),pulley,Color("626879"),3.5,true)
		draw_line(Vector2(1,-118),pulley+Vector2(1,0),Color("dac4a6"),1.1,true)
		ART.prop(self,ART.ROPE_KNOT,pulley,20)
