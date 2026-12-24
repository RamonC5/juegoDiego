extends Node2D
## Piedra del canal solar: la cara tallada rueda con el mismo radio de
## contacto; consulta física barrida de la cápsula, un golpe por pasada.
const VIS:=preload("res://game/features/levels/biomes/solar_ruins_art.gd")
const ART:=preload("res://game/features/levels/biomes/mechanism_material.gd")
const R:=34.0
var stage:ForestStage
var channel_width:=900.0
var reverse:=false
var speed:=252.0
var state:=0 # reposo, aviso, rodada, llegada
var age:=0.0
var rock_x:=0.0
var source_x:=0.0
var end_x:=0.0
var _circle:=CircleShape2D.new()
var _hit:=false
var _reduced:=false

func _ready()->void:
	process_mode=Node.PROCESS_MODE_PAUSABLE
	process_physics_priority=-5
	z_index=-1
	_circle.radius=R-3.0
	source_x=68.0 if reverse else channel_width-68.0
	end_x=channel_width-68.0 if reverse else 68.0
	stage.biome_respawned.connect(reset_for_respawn)
	reset_for_respawn(Vector2.ZERO)

func reset_for_respawn(_at:Vector2)->void:
	state=0
	age=0.0
	rock_x=source_x
	_hit=false
	queue_redraw()

func _visible(at:Vector2)->bool:
	return get_viewport_rect().grow(-8.0).has_point(get_global_transform_with_canvas()*at)

func _physics_process(delta:float)->void:
	var hero:=stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		return
	var at:=to_local(hero.global_position)
	var host:=stage.get_parent()
	_reduced=hero.reduced_actor_motion or (is_instance_valid(host) and "settings" in host and is_instance_valid(host.settings) and host.settings.menu_reduced_motion)
	if state==3:
		if (at.x< -600.0 or at.x>channel_width+600.0) and not _visible(Vector2(end_x,-R)):
			reset_for_respawn(Vector2.ZERO)
		return
	if state==0:
		if absf(source_x-at.x)<=480.0 and absf(source_x-at.x)>=115.0 and absf(at.y)<160.0 and _visible(Vector2(source_x,-R)):
			state=1
			age=0.0
			queue_redraw()
		return
	age+=delta
	if state==1:
		if not _visible(Vector2(source_x,-R)):
			age=0.0
		elif age>=0.84:
			# Retén de la tolva: no surge una roca dentro de la cápsula.
			# Quien está en la boca puede retirarse o salir por encima
			# antes de que arranque; el resto de la trayectoria sí golpea.
			if absf(at.x-source_x)<99.0 and at.y>-100.0:
				age=0.84
			else:
				state=2
				age=0.0
		queue_redraw()
		return
	var before:=rock_x
	rock_x=move_toward(rock_x,end_x,speed*delta)
	# Un obstáculo sólido corta la trayectoria de la masa, no la permite
	# pasar por la piedra desde el otro lado de un muro.
	var ray:=PhysicsRayQueryParameters2D.create(to_global(Vector2(before,-R)),to_global(Vector2(rock_x,-R)),1)
	if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
		rock_x=before
		state=3
	else:
		for f:float in [0.0,0.5,1.0]:
			_check_contact(hero,Vector2(lerpf(before,rock_x,f),-R))
		if is_equal_approx(rock_x,end_x):
			state=3
	queue_redraw()

func _check_contact(hero:DiegoPlayer,at:Vector2)->void:
	if _hit or not _visible(at) or not _visible(to_local(hero.global_position)-Vector2(0,45)):
		return
	var query:=PhysicsShapeQueryParameters2D.new()
	query.shape=_circle
	query.collision_mask=2
	query.transform=Transform2D(0,to_global(at))
	for hit:Dictionary in get_world_2d().direct_space_state.intersect_shape(query,4):
		if hit.collider!=hero:
			continue
		var ray:=PhysicsRayQueryParameters2D.create(to_global(at),hero.body_collision.global_position,1)
		if get_world_2d().direct_space_state.intersect_ray(ray).is_empty() and hero.take_damage(to_global(at)):
			_hit=true
		return

func _draw()->void:
	# Bocanas en el plano trasero; nunca una repisa pintada sin cuerpo.
	_mouth(source_x)
	_mouth(end_x)
	if state==1:
		var at:=Vector2(source_x,-6)
		var dust:=VIS.sand_mound(at,100.0,0.3+0.5*clampf(age/.84,0,1))
		VIS.sand_surface(self,dust,VIS._bounds(dust),Color("ffe0ad"),Color("9a6548"))
		for i in 5:
			var f:=float(i)/4.0
			var rise:=fposmod(age*(1.4+f)+f,1.0) if not _reduced else f
			draw_circle(at+Vector2(lerpf(-34,34,f),-rise*32),2.1+f*1.6,Color(0.94,0.75,0.50,0.75))
	if state!=2 and state!=3:
		return
	var rotation_amount:float=(rock_x-source_x)/R
	draw_set_transform(Vector2(rock_x,-R),rotation_amount)
	var points:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var colors:=PackedColorArray()
	var tex:=VIS._texture(self,VIS.RELIEF_PATH,&"expansion_rock")
	for i in 24:
		var a:=TAU*float(i)/24.0
		var p:=Vector2.from_angle(a)*R*(0.96+0.035*sin(a*7.0)+0.02*cos(a*5.0))
		points.append(p)
		uv.append((Vector2(595,336)+p*3.5)/tex.get_size())
		colors.append(Color("f4cb99").lerp(Color("815941"),clampf((p.y+R)/(2.0*R),0,1)))
	draw_polygon(points,colors,uv,tex)
	points.append(points[0])
	draw_polyline(points,Color("77503a"),1.6,true)
	draw_set_transform(Vector2.ZERO)

func _mouth(x:float)->void:
	var arch:=PackedVector2Array([Vector2(x-45,0),Vector2(x-45,-58),Vector2(x-33,-89),Vector2(x-13,-105),Vector2(x+13,-105),Vector2(x+33,-89),Vector2(x+45,-58),Vector2(x+45,0)])
	ART.sandstone(self,arch,VIS._bounds(arch),0.38,Color("ac8972"),Color("513b3d"))
	var inner:=PackedVector2Array([Vector2(x-35,0),Vector2(x-35,-58),Vector2(x-25,-77),Vector2(x-9,-91),Vector2(x+9,-91),Vector2(x+25,-77),Vector2(x+35,-58),Vector2(x+35,0)])
	var tex:=VIS._texture(self,VIS.RELIEF_PATH,&"expansion_mouth")
	ART._textured(self,inner,VIS._bounds(inner),tex,Rect2(220,702,142,122),Color("745459"),Color("3b2b35"))
