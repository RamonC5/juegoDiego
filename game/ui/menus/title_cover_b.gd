extends Control
## Candidato B: escena editorial por capas, sin cargar los mundos jugables.
## Los recursos propios de producción permiten probar composición y movimiento
## mientras se produce el paisaje panorámico definitivo de la spec.
const SKY := preload("res://game/assets/textures/environments/islas_del_cielo/sea_of_clouds_v001.webp")
const OCEAN := preload("res://game/assets/textures/world_map/adventure_islands_v001.webp")
const PROPS := preload("res://game/assets/textures/environments/bosque_esmeralda/forest_props_v001.png")
const TERRAIN := preload("res://game/assets/textures/environments/bosque_esmeralda/forest_terrain_v001.png")
const TUTI := preload("res://game/assets/textures/entrance/tuti_title_v002.png")
const FRAMES := preload("res://game/features/player/diego_frames.tres")
const MOUNT := preload("res://game/features/companions/forest_mount_visual.gd")
const ACTOR := preload("res://game/ui/menus/intro_actor.gdshader")
const MARK := preload("res://game/ui/menus/phase_picker_icon.gd")
const LOOP := 16.0
const EDGE_SHADER := preload("res://game/ui/menus/title_layer_fade.gdshader")
var clock := 0.0
var reduced_motion := false
var suspended := false
var _safe := Rect2()
var hero_rect := Rect2()
var ramon_rect := Rect2()
var tuti_rect := Rect2()
var lantern_rect := Rect2()
var contact_y := 0.0
var ocean: TextureRect
var tuti: TextureRect
var _shadow: GradientTexture2D
var _warmth: GradientTexture2D
var _shade: GradientTexture2D
var diego: AnimatedSprite2D
var ramon: Node2D
var lamp: Sprite2D
var _rig: Array[ShaderMaterial] = []
var _phase := 0.0
var _ground: CanvasItem
var _glow: TextureRect
var _base_hero := Vector2.ZERO
var _base_ramon := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	accessibility_name = "Diego lleva el farol y corre junto a Ramón. Sobre los ocho mundos recuerda a su abuela Tuti."
	ocean = _layer(OCEAN, "Archipielago")
	var mat := ShaderMaterial.new()
	mat.shader = EDGE_SHADER
	mat.set_shader_parameter("mode", 0)
	ocean.material = mat
	_ground = Control.new()
	_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ground.draw.connect(_draw_ground)
	add_child(_ground)
	_warmth = _gradient(Color("ffe9abdd"),Color.TRANSPARENT,true)
	_glow = _layer(_warmth, "LuzRecuerdo")
	tuti = _layer(TUTI, "RecuerdoTuti")
	var memory := AtlasTexture.new()
	memory.atlas = TUTI
	memory.region = Rect2(0,0,240,330)
	memory.filter_clip = true
	tuti.texture = memory
	var memory_mat := ShaderMaterial.new()
	memory_mat.shader = EDGE_SHADER
	memory_mat.set_shader_parameter("mode", 1)
	memory_mat.set_shader_parameter("bottom_uv",330.0/567.0)
	tuti.material = memory_mat
	ramon = Node2D.new()
	ramon.name = "RamonExplorador"
	add_child(ramon)
	var mesh := MOUNT._make_mesh()
	for part: int in [2,1,0]:
		var chunk := MeshInstance2D.new()
		chunk.mesh = mesh
		chunk.texture = MOUNT.BODY
		chunk.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var material := ShaderMaterial.new()
		material.shader = MOUNT.MOTION
		material.set_shader_parameter("layer",part)
		chunk.material=material
		ramon.add_child(chunk)
		_rig.append(material)
	diego = AnimatedSprite2D.new()
	diego.name = "DiegoConFarol"
	diego.sprite_frames = FRAMES
	diego.centered = false
	diego.offset = Vector2(-512,-906)
	diego.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var actor_mat := ShaderMaterial.new()
	actor_mat.shader = ACTOR
	diego.material = actor_mat
	add_child(diego)
	lamp = Sprite2D.new()
	lamp.texture = MARK.texture_for(MARK.Kind.LANTERN)
	lamp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(lamp)
	_shadow = _gradient(Color("112826a0"), Color.TRANSPARENT, true)

	_shade = _gradient(Color("142e39bb"),Color.TRANSPARENT,false)
	resized.connect(_reflow)
	_reflow()

func _layer(tex:Texture2D,node_name:String)->TextureRect:
	var rect := TextureRect.new()
	rect.name=node_name
	rect.texture=tex
	rect.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode=TextureRect.STRETCH_SCALE
	rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	return rect

func _gradient(start:Color,end:Color,radial:bool)->GradientTexture2D:
	var g:=Gradient.new()
	g.colors=PackedColorArray([start,end])
	var result:=GradientTexture2D.new()
	result.gradient=g
	result.width=128
	result.height=128
	if radial:
		result.fill=GradientTexture2D.FILL_RADIAL
		result.fill_from=Vector2(0.5,0.5)
		result.fill_to=Vector2(1.0,0.5)
	else:
		result.fill_from=Vector2(0.5,1.0)
		result.fill_to=Vector2(0.5,0.0)
	return result

func reflow(area:Rect2)->void:
	_safe=area
	_reflow()

func set_reduced(value:bool)->void:
	reduced_motion=value
	if value:
		clock=0.0
	_arrange()
	set_process(is_visible_in_tree() and not reduced_motion and not suspended)

func set_suspended(value:bool)->void:
	suspended=value
	set_process(is_visible_in_tree() and not reduced_motion and not suspended)

func _notification(what:int)->void:
	if what==NOTIFICATION_VISIBILITY_CHANGED and is_node_ready():
		set_process(is_visible_in_tree() and not reduced_motion and not suspended)

func _process(delta:float)->void:
	clock=fposmod(clock+minf(delta,0.10),LOOP)
	_arrange()

func _reflow()->void:
	if not is_instance_valid(diego) or size.x<=0 or size.y<=0:
		return
	_arrange()

func _ground_y(x:float)->float:
	return contact_y-(x-size.x*0.50)*0.065

func _arrange()->void:
	if not is_instance_valid(diego) or size.x<=0 or size.y<=0:
		return
	var safe:=_safe if _safe.has_area() else Rect2(Vector2.ZERO,size)
	var h:=safe.size.y
	var w:=safe.size.x
	var k:=sin(clock*TAU/LOOP)
	var wave:=sin(clock*TAU/LOOP+0.9)
	contact_y=safe.position.y+h*0.785
	# Recorte panorámico conservando proporciones y encuadre del archipiélago.
	var ocean_w:=w*1.02
	var ocean_h:=ocean_w*OCEAN.get_height()/OCEAN.get_width()
	ocean.size=Vector2(ocean_w,ocean_h)
	ocean.position=Vector2(safe.position.x+(w-ocean_w)*0.5+k*w*0.009,safe.position.y+h*(0.16-maxf(0.0, w/h-1.34)*0.20)+wave*h*0.006)
	var memory_h:=h*0.31
	tuti_rect=Rect2(Vector2(safe.position.x+w*0.065,safe.position.y+h*0.10),Vector2(memory_h*240.0/330.0,memory_h))
	tuti.position=tuti_rect.position+Vector2(k*w*0.008,0)
	tuti.size=tuti_rect.size
	_glow.size=Vector2.ONE*memory_h*1.45
	_glow.position=tuti.position+tuti.size*Vector2(0.5,0.35)-_glow.size*0.5
	# El mismo ciclo de poses de Diego y rig articulado de Ramón del juego,
	# con cámara y apoyo independientes. No se modifica la física de juego.
	var hero_h:=h*0.38
	var ramon_h:=h*0.43
	var hero_x:=safe.position.x+w*(0.62+0.037*k)
	var ramon_x:=safe.position.x+w*(0.42+0.037*k)
	_base_hero=Vector2(hero_x,_ground_y(hero_x))
	_base_ramon=Vector2(ramon_x,_ground_y(ramon_x))
	ramon.scale=Vector2.ONE*(ramon_h/1258.0)
	ramon.position=_base_ramon
	ramon_rect=Rect2(ramon.position-Vector2(555,1258)*ramon.scale,Vector2(1200,1310)*ramon.scale)
	var cycle:=fposmod(clock*1.5,1.0)
	var running:=not reduced_motion
	var leg_a:=MOUNT._leg(cycle) / MOUNT.SCALE if running else Vector2.ZERO
	var leg_b:=MOUNT._leg(fposmod(cycle+0.5,1.0)) / MOUNT.SCALE if running else Vector2.ZERO
	for m:ShaderMaterial in _rig:
		m.set_shader_parameter("left_step",leg_a)
		m.set_shader_parameter("right_step",leg_b)
		m.set_shader_parameter("run_swing",sin(cycle*TAU)*0.17 if running else 0.0)
		m.set_shader_parameter("bounce",-12.0*absf(sin(cycle*TAU)) if running else 0.0)
	# Se usan poses reales de transporte, no se deforma el dibujo del niño.
	var pose:=&"carry_run" if running else &"carry_idle"
	diego.animation=pose
	var count:=FRAMES.get_frame_count(pose)
	diego.set_frame_and_progress(int(clock*10.0)%count if running else 0,0.0)
	diego.pause()
	var atlas:AtlasTexture=FRAMES.get_frame_texture(pose,diego.frame)
	var factor:=hero_h/atlas.region.size.y
	# Un pequeño impulso durante la carrera deja el suelo visible bajo el cuerpo.
	var lift:=h*0.028*pow(maxf(0.0,sin(clock*TAU/4.0)),3.0) if running else 0.0
	diego.scale=Vector2.ONE*factor
	diego.position=_base_hero-Vector2(0,lift)
	hero_rect=Rect2(diego.position+(atlas.margin.position+diego.offset)*factor,atlas.region.size*factor)
	lamp.scale=Vector2.ONE*(hero_h*0.25/lamp.texture.get_width())
	lamp.position=Vector2(hero_rect.end.x-hero_rect.size.x*0.18,hero_rect.position.y+hero_rect.size.y*0.43)
	lantern_rect=Rect2(lamp.position-lamp.texture.get_size()*lamp.scale*0.5,lamp.texture.get_size()*lamp.scale)
	_ground.queue_redraw()
	queue_redraw()

func _draw()->void:
	if size.x<=0 or size.y<=0 or not is_instance_valid(_warmth):
		return
	# Plano lejano: ilustración original del cielo, desplazamiento de cámara leve.
	var s:=maxf(size.x/SKY.get_width(),size.y/SKY.get_height())*1.04
	var extent:=SKY.get_size()*s
	draw_texture_rect(SKY,Rect2((size-extent)*0.5+Vector2(sin(clock*TAU/LOOP)*size.x*0.006,0),extent),false)


func _draw_ground()->void:
	if not is_instance_valid(_shadow):
		return
	# Colina de hierba ilustrada: la misma pendiente define sombras y apoyos.
	var src:=Rect2(0,258,2172,466)
	var f:=size.x/src.size.x*1.16
	var extent:=src.size*f
	_ground.draw_set_transform(Vector2(size.x*0.5,contact_y-size.y*0.038),-atan(0.065))
	_ground.draw_texture_rect_region(TERRAIN,Rect2(Vector2(-extent.x*0.5,-15.0*f),extent),src,Color("d4e4bc"))
	_ground.draw_set_transform(Vector2.ZERO)
	for p in [_base_ramon,_base_hero]:
		var span:=size.y*0.19
		_ground.draw_texture_rect(_shadow,Rect2(p-Vector2(span*0.5,span*0.055),Vector2(span,span*0.16)),false)
	# Raíces y flora sobre el mismo suelo, sin decorar el espacio de interacción.
	var a:=size.y*0.27
	_ground.draw_texture_rect_region(PROPS,Rect2(Vector2(-a*0.14,_ground_y(0.0)-a*0.80),Vector2.ONE*a),Rect2(627,0,627,627),Color("cbe4bd"))
	_ground.draw_texture_rect_region(PROPS,Rect2(Vector2(size.x-a*0.84,_ground_y(size.x)-a*0.74),Vector2.ONE*a),Rect2(0,0,627,627),Color("bbd1ab"))
