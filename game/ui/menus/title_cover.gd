extends Control
## Portada V1: composición de las ilustraciones originales 0.45.
## La interfaz queda en la escena de entrada, no dentro de una imagen.
const BACKDROP := preload("res://game/assets/textures/environments/bosque_esmeralda/forest_backdrop_v001.png")
const HERO := preload("res://game/assets/textures/entrance/diego_title_v001.png")
const PROPS := preload("res://game/assets/textures/environments/bosque_esmeralda/forest_props_v001.png")
const TERRAIN := preload("res://game/assets/textures/environments/bosque_esmeralda/forest_terrain_v001.png")
const ACTOR_SHADER := preload("res://game/ui/menus/intro_actor.gdshader")

var hero_rect := Rect2()
var lantern_rect := Rect2()
var contact_y := 0.0
var _safe := Rect2()
var _hero: TextureRect
var _shade: TextureRect
var _ground_shadow: GradientTexture2D

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	accessibility_name = "Diego, preparado para partir del Bosque Esmeralda junto al farol de Tuti."
	_hero = TextureRect.new()
	_hero.name = "DiegoOriginal"
	_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var atlas := AtlasTexture.new()
	atlas.atlas = HERO
	# Recorte virtual del alfa pintado, nunca deformar la ilustración.
	atlas.region = Rect2(430, 60, 468, 1150)
	atlas.filter_clip = true
	_hero.texture = atlas
	var material := ShaderMaterial.new()
	material.shader = ACTOR_SHADER
	_hero.material = material
	add_child(_hero)
	_shade = TextureRect.new()
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.stretch_mode = TextureRect.STRETCH_SCALE
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0,0.31,0.49,0.67,1.0])
	gradient.colors = PackedColorArray([Color("081e2af7"),Color("081e2adf"),Color("081e2a99"),Color("081e2a12"),Color("081e2a0a")])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0,0.5)
	texture.fill_to = Vector2(1,0.5)
	_shade.texture = texture
	add_child(_shade)
	var shadow_gradient := Gradient.new()
	shadow_gradient.offsets = PackedFloat32Array([0.0,0.5,1.0])
	shadow_gradient.colors = PackedColorArray([Color("0b201cc2"),Color("0b201c62"),Color.TRANSPARENT])
	_ground_shadow = GradientTexture2D.new()
	_ground_shadow.gradient = shadow_gradient
	_ground_shadow.fill = GradientTexture2D.FILL_RADIAL
	_ground_shadow.fill_from = Vector2(0.5,0.5)
	_ground_shadow.fill_to = Vector2(1.0,0.5)
	resized.connect(_reflow)
	_reflow()

func reflow(area: Rect2) -> void:
	_safe = area
	_reflow()

func _reflow() -> void:
	if not is_instance_valid(_hero) or size.x<=0 or size.y<=0:
		return
	var safe := _safe if _safe.has_area() else Rect2(Vector2.ZERO,size)
	contact_y = safe.position.y + safe.size.y * 0.920
	var h := minf(safe.size.y * 0.79, safe.size.x * 0.32 * 1150.0 / 468.0)
	var w := h * 468.0 / 1150.0
	var center := safe.position.x + safe.size.x * 0.735
	hero_rect = Rect2(Vector2(center-w*0.5,contact_y+h*15.0/1150.0-h),Vector2(w,h))
	_hero.position = hero_rect.position
	_hero.size = hero_rect.size
	_shade.position = Vector2.ZERO
	_shade.size = size
	queue_redraw()

func _draw() -> void:
	if size.x<=0 or size.y<=0 or not is_instance_valid(_ground_shadow):
		return
	# Panorámica a sangre, recorte uniforme centrado en el bosque.
	var bg_scale := maxf(size.x/BACKDROP.get_width(),size.y/BACKDROP.get_height())
	var bg_size := BACKDROP.get_size()*bg_scale
	draw_texture_rect(BACKDROP,Rect2((size-bg_size)*Vector2(0.5,0.42),bg_size),false)
	var safe := _safe if _safe.has_area() else Rect2(Vector2.ZERO,size)
	# Plano intermedio: arco y flora ilustrados, con profundidad por modulación.
	var arch_height := safe.size.y*0.48
	var arch_region := Rect2(0,627,627,627)
	var arch_pos := Vector2(safe.position.x+safe.size.x*0.86-arch_height*0.50,contact_y-arch_height+3)
	draw_texture_rect_region(PROPS,Rect2(arch_pos,Vector2.ONE*arch_height),arch_region,Color(0.76,0.88,0.81,0.77))
	# Suelo: textura original sin estirar. El pie del protagonista cae exactamente
	# sobre la cresta del terreno, no sobre una transparencia flotante.
	var earth_src := Rect2(0,258,2172,466)
	var earth_scale := maxf(size.x/earth_src.size.x,0.2)
	var earth_size := earth_src.size*earth_scale
	var earth_y := contact_y - safe.size.y*0.025 - 15.0*earth_scale
	draw_texture_rect_region(TERRAIN,Rect2(Vector2((size.x-earth_size.x)*0.5,earth_y),earth_size),earth_src,Color(0.79,0.9,0.78))
	# Farol real sobre una raíz: mismo atlas del juego, escala uniforme.
	var lamp_size := safe.size.y*0.30
	lantern_rect = Rect2(Vector2(safe.position.x+safe.size.x*0.91-lamp_size*0.45,contact_y-lamp_size+3),Vector2.ONE*lamp_size)
	draw_texture_rect_region(PROPS,lantern_rect,Rect2(627,627,627,627),Color.WHITE)
	# Sombra de contacto física editorial (no sustituye la ilustración).
	draw_texture_rect(_ground_shadow,Rect2(Vector2(hero_rect.get_center().x-hero_rect.size.x*0.45,contact_y-hero_rect.size.x*0.045),Vector2(hero_rect.size.x*0.9,hero_rect.size.x*0.16)),false)
	# Foreground botánico, anclado al mismo suelo; la interfaz lo vela a la izquierda.
	var foliage := safe.size.y*0.27
	draw_texture_rect_region(PROPS,Rect2(Vector2(safe.position.x-safe.size.y*0.045,contact_y-foliage*0.78),Vector2.ONE*foliage),Rect2(627,0,627,627),Color(0.55,0.75,0.60,1))
