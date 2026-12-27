extends Control
## Candidato B: escena editorial por capas, sin cargar los mundos jugables.
## Composición aprobada: el arte exclusivo de la portada no altera el
## atlas jugable, el resto de capas ni la geometría de los controles.
const SKY := preload("res://game/assets/textures/environments/islas_del_cielo/sea_of_clouds_v001.webp")
const OCEAN := preload("res://game/assets/textures/world_map/adventure_islands_v001.webp")
const PROPS := preload("res://game/assets/textures/environments/bosque_esmeralda/forest_props_v001.png")
const TERRAIN := preload("res://game/assets/textures/environments/bosque_esmeralda/forest_terrain_v001.png")
const TUTI := preload("res://game/assets/textures/entrance/tuti_title_v002.png")
const HERO_ART := preload("res://game/assets/textures/entrance/diego_title_action_v003.png")
const HERO_CELL := Vector2(640, 832)
const HERO_ROOT := Vector2(320, 810)
const HERO_POSES := [&"jump_up", &"fall", &"land", &"victory"]
# Extensión visible del alfa por celda, medida en la hoja versionada.
const HERO_BOUNDS := [Rect2(60,50,543,761), Rect2(84,108,512,703),
	Rect2(20,99,537,711), Rect2(75,51,445,759)]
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
	accessibility_name = "Diego salta alegremente junto a Ramón y al farol. Sobre los ocho mundos recuerda a su abuela Tuti."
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
	diego.name = "DiegoAventura"
	diego.sprite_frames = _make_hero_frames()
	diego.centered = false
	diego.offset = -HERO_ROOT
	diego.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var actor_mat := ShaderMaterial.new()
	actor_mat.shader = ACTOR
	diego.material = actor_mat
	add_child(diego)
	lamp = Sprite2D.new()
	var post:=AtlasTexture.new()
	post.atlas=PROPS
	post.region=Rect2(752,650,454,594)
	post.filter_clip=true
	lamp.texture=post
	lamp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	lamp.material=actor_mat
	add_child(lamp)
	move_child(lamp,ramon.get_index())
	_shadow = _gradient(Color("112826a0"), Color.TRANSPARENT, true)

	_shade = _gradient(Color("142e39bb"),Color.TRANSPARENT,false)
	resized.connect(_reflow)
	_reflow()

func _make_hero_frames()->SpriteFrames:
	var frames:=SpriteFrames.new()
	frames.remove_animation(&"default")
	for i:int in HERO_POSES.size():
		var pose:StringName=HERO_POSES[i]
		var atlas:=AtlasTexture.new()
		atlas.atlas=HERO_ART
		atlas.region=Rect2(Vector2(i%2,i/2)*HERO_CELL,HERO_CELL)
		atlas.filter_clip=true
		frames.add_animation(pose)
		frames.set_animation_loop(pose,false)
		frames.add_frame(pose,atlas)
	return frames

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
	# Cuatro poses de portada propias de Diego y rig articulado de Ramón,
	# con cámara y apoyo independientes. No se modifica la física de juego.
	var hero_h:=h*0.45
	var ramon_h:=h*0.41
	var hero_x:=safe.position.x+w*(0.68+0.025*k)
	var ramon_x:=safe.position.x+w*(0.42+0.030*k)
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
	# Pose de portada tridimensional expresiva: salto abierto, con pie adelantado.
	# La altura usa una parábola de duración limitada, con caída, aterrizaje y saludo.
	# La hoja nueva tiene escala uniforme y raíz común, sin estirar cada pose.
	var t:=fposmod(clock+0.10,4.0)
	var pose:=&"jump_up"
	var lift:=0.0
	# La altura se adapta a la caja reservada del logotipo sin cortar el arco.
	var jump_height:=minf(h*0.055,maxf(0.0,_base_hero.y-(safe.position.y+h*0.282)-hero_h))
	if reduced_motion:
		# Fotograma editorial estable del salto (sombra sigue en el suelo).
		lift=jump_height
	elif t<1.10:
		var u:=t/1.10
		lift=jump_height*4.0*u*(1.0-u)
		if u>=0.85:
			pose=&"fall"
	elif t<1.30:
		pose=&"land"
	elif t<3.80:
		pose=&"victory"
	else:
		pose=&"land"
	diego.animation=pose
	diego.set_frame_and_progress(0,0.0)
	diego.pause()
	var visible_bounds:Rect2=HERO_BOUNDS[HERO_POSES.find(pose)]
	var factor:=hero_h/761.0
	diego.scale=Vector2.ONE*factor
	diego.position=_base_hero-Vector2(0,lift)
	hero_rect=Rect2(diego.position+(visible_bounds.position+diego.offset)*factor,visible_bounds.size*factor)
	# El poste permanece como motivo del paisaje aprobado; en la lámina de
	# actuación Diego trae su propio farol integrado en la mano.
	var post_h:=h*0.30
	lamp.scale=Vector2.ONE*(post_h/lamp.texture.get_height())
	var post_x:=safe.position.x+w*0.88
	lamp.position=Vector2(post_x,_ground_y(post_x)-post_h*0.48)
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
