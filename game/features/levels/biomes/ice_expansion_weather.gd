extends Node2D
## Tiempo local del glaciar: viento rasante y desprendimientos. El volumen
## de daño barre la misma masa de hielo visible, no el polvo decorativo.
const BLOCK := preload("res://game/assets/textures/objects/bloque_hielo/idle_v001.png")
const CROP := Rect2(110,129,1053,1036)
const SURFACE := preload("res://game/features/levels/biomes/ice_surface_art.gd")

enum State {IDLE, WARNING, MOVING, REST}
var stage:ForestStage
var mode:String
var area:Rect2
var floor_y:float
var phase:int
var variant:int
var clock:=0.0
var state:=State.IDLE
var age:=0.0
var center:=Vector2.ZERO
var struck:=false
var activated:=false
var _visible_near:=false
var _force:=0.0


func configure(target:ForestStage, kind:String, bounds:Rect2, y:float, number:int, ordinal:int) -> void:
	stage=target
	mode=kind
	position=Vector2(bounds.position.x,0)
	area=Rect2(0,bounds.position.y,bounds.size.x,bounds.size.y)
	floor_y=y
	phase=number
	variant=ordinal
	_rearm()


func _ready() -> void:
	z_index=1
	process_physics_priority=-8
	stage.biome_respawned.connect(_reset_ahead)


func is_wind() -> bool:
	return mode in ["favor","opp","pulse"]


func wind_at(world_feet:Vector2) -> float:
	if not is_wind():
		return 0.0
	var at:=to_local(world_feet)
	if not area.has_point(at):
		return 0.0
	var fade:=smoothstep(0.0,95.0,at.x)*smoothstep(0.0,95.0,area.size.x-at.x)
	return _force*fade


func _rearm() -> void:
	state=State.IDLE
	age=0
	struck=false
	center=Vector2(area.size.x-65.0,floor_y)


func _reset_ahead(at:Vector2) -> void:
	if at.x<=position.x+area.size.x:
		_rearm()
		queue_redraw()


func _physics_process(delta:float) -> void:
	var hero:=stage.player
	if not is_instance_valid(hero) or hero.dead or hero.celebrating:
		return
	var feet:=to_local(hero.global_position)
	var near:=feet.x>-900 and feet.x<area.size.x+900
	if not near:
		if _visible_near:
			_visible_near=false
			queue_redraw()
		if not is_wind() and state!=State.IDLE:
			_rearm()
		return
	_visible_near=true
	clock+=delta
	if is_wind():
		var strength:=0.70+0.30*sin(clock*2.7+float(variant))
		match mode:
			"favor": _force=650.0*strength
			"opp": _force=-720.0*strength
			"pulse": _force=730.0*sin(clock*2.35+float(variant)*.35)
		queue_redraw()
		return
	if state==State.IDLE:
		var approaching:=feet.x>-90.0 and feet.x<area.size.x-165.0 and absf(feet.y-floor_y)<150.0
		if approaching and _on_screen(center-Vector2(0,42)):
			state=State.WARNING
			activated=true
			age=0
		return
	if state==State.REST:
		return
	age+=delta
	if state==State.WARNING:
		if age>=.72:
			age=0
			state=State.MOVING
		queue_redraw()
		return
	var old_box:=_damage_box(center)
	var speed:=-345.0-20.0*float(variant%2) if mode=="avalanche" else -225.0-20.0*float(phase-1)
	center.x+=speed*delta
	var now:=_damage_box(center)
	var swept:=old_box.merge(now)
	var body:=Rect2(feet-Vector2(13.0,64.0 if hero.crouching else 90.0),
		Vector2(26.0,60.0 if hero.crouching else 86.0))
	var overlap:=swept.intersection(body)
	if not struck and overlap.has_area() and _on_screen(overlap.get_center()) and _on_screen(center-Vector2(0,30)):
		if hero.take_damage(to_global(center)):
			struck=true
	if center.x<30.0 or center.x>area.size.x-35.0:
		state=State.REST
	queue_redraw()


func _damage_box(point:Vector2) -> Rect2:
	var size:=Vector2(105,92) if mode=="avalanche" else Vector2(68,63)
	return Rect2(point.x-size.x*.5,point.y-size.y,size.x,size.y)


func _on_screen(at:Vector2) -> bool:
	return get_viewport_rect().grow(4.0).has_point(get_global_transform_with_canvas()*at)


func _draw() -> void:
	if not _visible_near:
		return
	if is_wind():
		var direction:=signf(_force)
		var reduced:bool=stage.get_parent().settings.menu_reduced_motion
		for i in range(13 if not reduced else 7):
			var phase_offset:=fposmod(float(i)*89.0+direction*clock*110.0,area.size.x) if not reduced else float(i)*area.size.x/7.0
			var x:=phase_offset
			var y:=floor_y-35.0-float(i%4)*23.0
			var a:=Vector2(x,y)
			var b:=a-Vector2(direction*(22.0+absf(_force)*.05),4.0)
			draw_line(b,a,Color("3b67829a"),5,true)
			draw_line(b+Vector2(0,-1),a+Vector2(0,-1),Color("e9faffd0"),2,true)
		return
	if state==State.REST:
		return
	var scale:=128.0 if mode=="avalanche" else 85.0
	var image_box:=Rect2(center.x-scale*.5,center.y-scale,scale,scale)
	var tint:=Color("daedff")
	if state==State.WARNING:
		tint=Color("f1f8ff")
		for i in 4:
			var x:=center.x+float(i-2)*19.0
			draw_line(Vector2(x,center.y-7),Vector2(x+10,center.y-13-3*sin(age*12)),Color("effcff"),3,true)
	draw_texture_rect_region(BLOCK,image_box,CROP,tint)
	if mode=="avalanche" and state!=State.IDLE:
		for i in 4:
			var x:=center.x+53.0+float(i)*22.0
			SURFACE.chip(self,Vector2(x,floor_y-12.0-float(i%2)*18.0),24-i*3,
				age*2.3+float(i),.66)
