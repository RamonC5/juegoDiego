extends Control
## «El farol de Tuti»: una escena propia de portada, no el mapa ni el atlas de juego.
const ROOT := "res://game/assets/textures/entrance/farol_v3/"
const VALLEY := preload("res://game/assets/textures/entrance/farol_v3/valle.webp")
const RIDGE := preload("res://game/assets/textures/entrance/farol_v3/colina.webp")
const MEMORY := preload("res://game/assets/textures/entrance/farol_v3/recuerdo_tuti.webp")
const HERO := preload("res://game/assets/textures/entrance/farol_v3/diego.webp")
const COMPANION := preload("res://game/assets/textures/entrance/farol_v3/ramon.webp")
const ACTOR := preload("res://game/ui/menus/intro_actor.gdshader")
const LOOP := 16.0
const CELL := Vector2(640, 704)
const ROOT_PX := Vector2(320, 688)
const NAMES: Array[StringName] = [&"idle", &"ready", &"jump_up", &"land"]
# Límites de alfa medidos después de empacar las hojas, respecto a raíz.
const DIEGO_BOUNDS := [Rect2(-165, -607, 331, 607), Rect2(-207, -558, 413, 558),
	Rect2(-173, -511, 346, 511), Rect2(-203, -596, 405, 596)]
const RAMON_BOUNDS := [Rect2(-139, -621, 279, 621), Rect2(-227, -578, 455, 578),
	Rect2(-225, -645, 451, 645), Rect2(-282, -628, 564, 628)]
var clock := 0.0
var reduced_motion := false
var suspended := false
var _application_focused := true
var _safe := Rect2()
var hero_rect := Rect2()
var ramon_rect := Rect2()
var tuti_rect := Rect2()
var _base_hero := Vector2.ZERO
var _base_ramon := Vector2.ZERO
var _hero_lift := 0.0
var _ramon_lift := 0.0
var _valley: TextureRect
var _ridge: TextureRect
var _clouds: TextureRect
var _memory: TextureRect
var _warmth: TextureRect
var _shade: TextureRect
var _hero_shadow: TextureRect
var _ramon_shadow: TextureRect
var diego: AnimatedSprite2D
var ramon: AnimatedSprite2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	accessibility_name = "Diego alza el farol de Tuti en una colina junto a Ramón. El camino dorado une los ocho mundos. Tuti sonríe en un recuerdo luminoso."
	_valley = _layer(VALLEY, "ValleOchoMundos")
	_clouds = _layer(load(ROOT + "bruma.webp"), "BrumaAlta")
	_warmth = _layer(_gradient(Color("ffe6ab92"), Color("ffe5ad00"), true), "ResplandorRecuerdo")
	_memory = _layer(MEMORY, "RecuerdoTuti")
	_ridge = _layer(RIDGE, "PromontorioIlustrado")
	var shadow := _gradient(Color("19251cbf"), Color("19251c00"), true)
	_hero_shadow = _layer(shadow, "SombraDiego")
	_ramon_shadow = _layer(shadow, "SombraRamon")
	ramon = _actor(COMPANION, "RamonCompanero")
	diego = _actor(HERO, "DiegoConFarol")
	_shade = _layer(_gradient(Color("091e22ac"), Color("091e2200"), false), "LecturaBotones")
	resized.connect(_arrange)
	_arrange()


func _layer(tex: Texture2D, node_name: String) -> TextureRect:
	var child := TextureRect.new()
	child.name = node_name
	child.texture = tex
	child.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	child.stretch_mode = TextureRect.STRETCH_SCALE
	child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(child)
	return child


func _actor(atlas: Texture2D, node_name: String) -> AnimatedSprite2D:
	var poses := SpriteFrames.new()
	poses.remove_animation(&"default")
	for i in NAMES.size():
		var cut := AtlasTexture.new()
		cut.atlas = atlas
		cut.region = Rect2(Vector2(i % 2, floori(float(i) / 2.0)) * CELL, CELL)
		cut.filter_clip = true
		poses.add_animation(NAMES[i])
		poses.add_frame(NAMES[i], cut)
	var body := AnimatedSprite2D.new()
	body.name = node_name
	body.sprite_frames = poses
	body.centered = false
	body.offset = -ROOT_PX
	body.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var material := ShaderMaterial.new()
	material.shader = ACTOR
	body.material = material
	add_child(body)
	return body


func _gradient(start: Color, end: Color, radial: bool) -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([start, end])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 128
	tex.height = 128
	if radial:
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
	else:
		tex.fill_from = Vector2(0.5, 1.0)
		tex.fill_to = Vector2(0.5, 0.0)
	return tex


func reflow(area: Rect2) -> void:
	_safe = area
	_arrange()


func set_reduced(value: bool) -> void:
	reduced_motion = value
	if value:
		clock = 0.0
	_arrange()
	_update_processing()


func set_suspended(value: bool) -> void:
	suspended = value
	_update_processing()


func _update_processing() -> void:
	set_process(is_visible_in_tree() and not reduced_motion and not suspended and _application_focused)

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_application_focused = false
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_application_focused = true
		NOTIFICATION_VISIBILITY_CHANGED:
			pass
		_:
			return
	if is_node_ready():
		_update_processing()


func _process(delta: float) -> void:
	clock = fposmod(clock + minf(delta, 0.1), LOOP)
	_arrange()


func _ground_y(x: float) -> float:
	# La superficie del promontorio, no el límite inferior del sprite.
	# La huella queda entre la cresta despejada y las flores inferiores.
	var u := (x - _ridge.position.x) / maxf(_ridge.size.x, 1.0)
	# Ramón está en el tramo más lejano de la senda: diferencia real de
	# cota proyectada (unos 40 px a 720), no sólo un adulto miniaturizado.
	var safe := _safe if _safe.has_area() else Rect2(Vector2.ZERO, size)
	var depth := 1.0 - smoothstep(safe.position.x + safe.size.x * 0.35,
		safe.position.x + safe.size.x * 0.64, x)
	return _ridge.position.y + _ridge.size.y * (0.50 + 0.16 * absf(u - 0.5)) - depth * safe.size.y * 0.061


func _arrange() -> void:
	if not is_instance_valid(diego) or size.x <= 0 or size.y <= 0:
		return
	var safe := _safe if _safe.has_area() else Rect2(Vector2.ZERO, size)
	var h := safe.size.y
	var w := safe.size.x
	var angle := clock * TAU / LOOP
	var shift := sin(angle)
	# Conservar el ancho de la panorámica (hasta el volcán en el borde
	# derecho). En 4:3 el promontorio cubre la extensión inferior, no se
	# corta una parte del mundo; en 20:9 se recorta sólo cielo/margen bajo.
	var landscape_scale := size.x * 1.026 / VALLEY.get_width()
	_valley.size = VALLEY.get_size() * landscape_scale
	_valley.position = Vector2((size.x - _valley.size.x) * 0.5 + shift * size.x * 0.006,
		minf(0.0, (size.y - _valley.size.y) * 0.34))
	if _clouds.texture:
		_clouds.size = _clouds.texture.get_size() * (size.x * 1.06 / _clouds.texture.get_width())
		_clouds.position = Vector2((size.x - _clouds.size.x) * 0.5 + sin(angle + 0.6) * size.x * 0.015, -h * 0.02)
		_clouds.modulate.a = 0.36
	var ridge_scale := maxf(size.x * 1.035 / RIDGE.get_width(), size.y * 0.38 / RIDGE.get_height())
	_ridge.size = RIDGE.get_size() * ridge_scale
	_ridge.position = Vector2((size.x - _ridge.size.x) * 0.5 - shift * size.x * 0.008, size.y - _ridge.size.y)
	var memory_h := h * 0.31
	var memory_w := memory_h * MEMORY.get_width() / MEMORY.get_height()
	tuti_rect = Rect2(safe.position + Vector2(w * 0.045 + shift * w * 0.006, h * 0.085), Vector2(memory_w, memory_h))
	_memory.position = tuti_rect.position
	_memory.size = tuti_rect.size
	_memory.modulate.a = 0.89
	_warmth.size = Vector2.ONE * memory_h * 1.57
	_warmth.position = tuti_rect.get_center() - _warmth.size * 0.5 + Vector2(0, -h*0.02)
	_warmth.modulate.a = 0.77 + 0.08 * sin(angle + 0.7)
	# Los actores tienen cuatro ilustraciones completas independientes,
	# con raíz común y farol incluido en cada pose. La cámara no cambia
	# su escala. Las sombras se quedan en la superficie al saltar.
	var hero_scale := h * 0.464 / 600.0
	var ramon_scale := h * 0.377 / 620.0
	var t := fposmod(clock, 8.0)
	var hero_pose := 0
	var hop := 0.0
	var slide := 0.0
	if not reduced_motion:
		if t < 0.15:
			hero_pose = 1
		elif t < 0.83:
			hero_pose = 2
			var flight := (t - 0.15) / 0.68
			hop = sin(flight * PI) * h * 0.048
			slide = smoothstep(0.0, 1.0, flight)
		elif t < 1.24:
			hero_pose = 3
			slide = 1.0
		elif t < 6.75:
			slide = 1.0
		else:
			hero_pose = 3 if t < 7.60 else 1
			slide = 1.0 - smoothstep(6.75, 8.0, t)
	var rt := fposmod(clock + 7.58, 8.0)
	var ramon_pose := 0
	var companion_hop := 0.0
	if not reduced_motion:
		if rt < 0.2: ramon_pose = 1
		elif rt < 0.85:
			ramon_pose = 2
			companion_hop = sin((rt - 0.2) / 0.65 * PI) * h * 0.020
		elif rt < 1.35: ramon_pose = 1
		elif rt < 4.40: ramon_pose = 3
	var hero_x := safe.position.x + w * (0.668 + 0.018 * slide) - shift * size.x * 0.008
	var ramon_x := safe.position.x + w * 0.365 - shift * size.x * 0.008
	_base_hero = Vector2(hero_x, _ground_y(hero_x))
	_base_ramon = Vector2(ramon_x, _ground_y(ramon_x))
	_hero_lift = hop
	_ramon_lift = companion_hop
	hero_rect = _pose(diego, hero_pose, _base_hero, hop, hero_scale)
	ramon_rect = _pose(ramon, ramon_pose, _base_ramon, companion_hop, ramon_scale)
	_place_shadow(_hero_shadow, _base_hero, h * 0.15, hop / h)
	_place_shadow(_ramon_shadow, _base_ramon, h * 0.16, companion_hop / h)
	_shade.position = Vector2(0, size.y * 0.84)
	_shade.size = Vector2(size.x, size.y * 0.16)


func _pose(actor: AnimatedSprite2D, index: int, contact: Vector2, lift: float, zoom: float) -> Rect2:
	actor.animation = NAMES[index]
	actor.frame = 0
	actor.scale = Vector2.ONE * zoom
	actor.position = contact - Vector2(0, lift)
	# Caja medida de alfa; la parte transparente no invade el logotipo.
	var bounds: Rect2 = DIEGO_BOUNDS[index] if actor == diego else RAMON_BOUNDS[index]
	return Rect2(actor.position + bounds.position * zoom, bounds.size * zoom)


func _place_shadow(layer: TextureRect, contact: Vector2, width: float, lift: float) -> void:
	var distance := clampf(lift / 0.08, 0.0, 1.0)
	layer.size = Vector2(width * (1.0 + distance * 0.3), width * 0.22)
	layer.position = contact - layer.size * Vector2(0.5, 0.49)
	layer.modulate.a = 0.95 - distance * 0.44
