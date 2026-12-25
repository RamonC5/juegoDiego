class_name ForestBackdrop
extends Node2D
## Fondo en CanvasLayer: parallax limitado, sin cámaras 3D ni sacudidas.

const BACKGROUND: Texture2D = preload("res://game/assets/textures/environments/bosque_esmeralda/forest_backdrop_v001.png")
const DEPTH := preload("res://game/features/levels/painted_depth.gdshader")
const SWAMP_PANORAMA_SHADER := "res://game/features/levels/biomes/swamp_panorama.gdshader"
const STORM_PANORAMA := "res://game/assets/textures/environments/islas_del_cielo/sea_of_clouds_storm_v001.webp"
# Solo las tres aventuras de Islas. El fondo no anuncia reglas de daño:
# ese aviso vive en la geometría y los trazos de viento físicos.
const SKY_LIGHT := [
	[Color("a4bfd8"), 0.21, Color("fff3db")],
	[Color("8ab6ca"), 0.23, Color("e6f4f6")],
	[Color("7e8baa"), 0.17, Color("f6e5d0")],
]
# Misma pintura base del manglar, tres momentos distintos. La variación
# de luz no cambia el color de un aviso de enemigo ni de mecanismo.
const SWAMP_LIGHT := [
	[Color("789c84"), 0.21, Color("f7edc1")],
	[Color("739a99"), 0.39, Color("ddeef4")],
	[Color("546d58"), 0.27, Color("ffce93")],
]
const SWAMP_GRADE := [Color("fff9e6"), Color("d0f1ff"), Color("f6dc99")]
const ATMOSPHERES := [
	[Color("458381"), 0.23], [Color("237e90"), 0.16], [Color("a88965"), 0.22],
	[Color("6488b1"), 0.28], [Color("556489"), 0.30], [Color("42656b"), 0.25],
	[Color("95b7c9"), 0.16], [Color("714848"), 0.34],
]
# Luz filtrada, partículas y corriente vertical en píxeles por segundo.
const FX := preload("res://game/core/components/painted_fx.gd")
const MOTIFS := [FX.LEAF, FX.BUBBLE, FX.SPARKS, FX.SNOW, FX.STAR, FX.BUTTERFLY, FX.DASH, FX.CINDER]
const WEATHER := [
	[Color("ffea99"), Color("dfff82"), 8.0],
	[Color("b6faff"), Color("deffff"), -19.0],
	[Color("ffcd81"), Color("ffe6ae"), 5.0],
	[Color("d4faff"), Color("ffffff"), 29.0],
	[Color("af9bff"), Color("82fff8"), -8.0],
	[Color("acecc9"), Color("f5ff8b"), -4.0],
	[Color("fff7dc"), Color("fcffff"), 7.0],
	[Color("ff7838"), Color("ffb446"), -34.0],
]
const SCENERY := preload("res://game/features/levels/painted_scenery.gd")
var scenery: SCENERY
var camera_y := 360.0
var arena := false
var adventure := 1
var reduced_motion := false
var campaign_world := 0
var swamp_adventure_presentation := false
var _halo: GradientTexture2D
var _depth_material: ShaderMaterial

var background: Texture2D = BACKGROUND
var camera_x: float = 640.0
var _slow_frames := 0
var _mote_elapsed := 0.0
var _time: float = 0.0
var _tiles: Node2D
var _motes: Node2D
var _tile_size := Vector2.ZERO
var _screen_size := Vector2.ZERO
var _tile_parity := -1
var _last_light_offset := -1.0
var _active_background: Texture2D
var _sky_adventure := false
var _swamp_adventure := false


func _ready() -> void:
	_sky_adventure = campaign_world == 7 and not arena and adventure in [1, 2, 3]
	_swamp_adventure = swamp_adventure_presentation and campaign_world == 6 and not arena and adventure in [1, 2, 3]
	if _sky_adventure and adventure == 3:
		background = load(STORM_PANORAMA) as Texture2D
	_tiles = Node2D.new()
	_tiles.name = "BackdropTiles"
	if _swamp_adventure:
		_tiles.self_modulate = SWAMP_GRADE[adventure - 1]
	if campaign_world >= 1 and campaign_world <= ATMOSPHERES.size():
		_depth_material = ShaderMaterial.new()
		_depth_material.shader = load(SWAMP_PANORAMA_SHADER) as Shader if _swamp_adventure else DEPTH
		var art: Array = SKY_LIGHT[adventure - 1] if _sky_adventure else ATMOSPHERES[campaign_world - 1]
		if _swamp_adventure:
			art = SWAMP_LIGHT[adventure - 1]
		_depth_material.set_shader_parameter("depth_ink", art[0])
		_depth_material.set_shader_parameter("strength", art[1])
		_depth_material.set_shader_parameter("sunlight", art[2] if _sky_adventure or _swamp_adventure else WEATHER[campaign_world - 1][0])
		_depth_material.set_shader_parameter("uplight", campaign_world == 8)
		_tiles.material = _depth_material
	_tiles.draw.connect(_draw_tiles)
	add_child(_tiles)
	if campaign_world in range(1, 9):
		scenery = SCENERY.new()
		add_child(scenery)
		scenery.setup(campaign_world, adventure, arena, _swamp_adventure)
	_halo = GradientTexture2D.new()
	_halo.width = 32
	_halo.height = 32
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(0.5, 0.5)
	_halo.fill_to = Vector2(1.0, 0.5)
	_halo.gradient = Gradient.new()
	_halo.gradient.offsets = PackedFloat32Array([0.0, 0.14, 0.26, 0.58, 1.0])
	_halo.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color("ffffff77"),
		Color("ffffff28"), Color("ffffff00")])
	_motes = Node2D.new()
	_motes.name = "BackdropMotes"
	_motes.draw.connect(_draw_motes)
	add_child(_motes)
	_sync_tiles()


func _process(delta: float) -> void:
	_sync_tiles()
	if not reduced_motion and not get_tree().paused:
		# Evitar que una carga aislada rebaje la calidad. Tras varios fotogramas
		# lentos se conserva la tinta del horizonte sin calcular rayos por píxel.
		# En las aventuras de Bosque no cambiar de técnica a mitad del
		# ascenso: en móviles a 30 Hz el antiguo umbral retiraba el
		# material tras 18 cuadros y cambiaba todo el color de repente.
		# La pasada original es una sola superficie; se mantiene estable.
		if _depth_material != null and not (campaign_world == 1 and not arena):
			_slow_frames = clampi(_slow_frames + (1 if delta > 0.0185 else -2), 0, 18)
			if _slow_frames == 18:
				_tiles.material = null
				_depth_material = null
				var ink: Color = SKY_LIGHT[adventure - 1][0] if _sky_adventure else ATMOSPHERES[campaign_world - 1][0]
				if _swamp_adventure:
					ink = SWAMP_LIGHT[adventure - 1][0]
				_tiles.self_modulate = (SWAMP_GRADE[adventure - 1] if _swamp_adventure else Color.WHITE).lerp(ink, 0.12)
		_time += delta
		# Solo las partículas ambientales se actualizan a 30 Hz.
		_mote_elapsed += delta
		if _mote_elapsed >= 1.0 / 30.0:
			_mote_elapsed = fmod(_mote_elapsed, 1.0 / 30.0)
			_motes.queue_redraw()


func _sync_tiles() -> void:
	var size := get_viewport_rect().size
	if size.y <= 0.0 or background == null or background.get_height() <= 0:
		return
	var width: float = size.y * background.get_width() / background.get_height()
	var view_x := 640.0 if reduced_motion else camera_x
	if scenery:
		scenery.follow(size, Vector2(camera_x, camera_y), reduced_motion, _time)
	# El horizonte de campaña es una sola panorámica. Se recorre con
	# desaceleración en los extremos, sin empalmar copias simétricas.
	var travel := view_x * 0.17
	var height := size.y
	if scenery:
		var factor := maxf(1.0, size.x * 1.21 / width)
		width *= factor
		height *= factor
		var margin := width - size.x
		var progress := (view_x - 9750.0 + (adventure - 2) * 3100.0) * 0.09 / margin
		if _swamp_adventure:
			# Las escenas mantienen el recorte original sin pasarela. Se
			# revela el claro central al inicio; luego más profundidad de
			# raíz en bajamar y copa cerrada en el raudal.
			progress = (view_x - [10700.0, 17200.0, 5900.0][adventure - 1]) * 0.045 / margin
		travel = margin * (0.5 + atan(progress) / PI)
		_tiles.position.y = (size.y - height) * 0.44
		if campaign_world == 1 and not arena and not reduced_motion:
			# La pintura del horizonte ya está cargada; movimiento vertical
			# suave con la cámara real, sin otra panorámica ni costuras.
			var vertical := (camera_y - 360.0) * 0.075 * size.y / 720.0
			_tiles.position.y = clampf(_tiles.position.y - vertical, size.y - height, 0.0)
		if _sky_adventure and not reduced_motion:
			# La altura cambia también el horizonte lejano. Derivado del
			# centro efectivo que usa la cámara; nunca del gesto ni del rumbo.
			# Se conserva una panorámica única y termina antes de mostrar huecos.
			var vertical := (camera_y - 360.0) * 0.13
			_tiles.position.y = clampf(_tiles.position.y - vertical, size.y - height, 0.0)
	var light_offset := view_x * 0.055 + adventure * 234.0
	if _depth_material != null and light_offset != _last_light_offset:
		# La luz recorre el fondo a menor velocidad que la pintura.
		_depth_material.set_shader_parameter("light_offset", light_offset)
		_last_light_offset = light_offset
	var parity := posmod(floori(travel / width), 2)
	# Mismo espejo y solape: cuando no cambia la baldosa, solo se
	# traslada la capa. No se vuelve a crear su lista de dibujos.
	_tiles.position.x = -fposmod(travel, width)
	if parity != _tile_parity or size != _screen_size or background != _active_background:
		_tile_parity = parity
		if size != _screen_size:
			_motes.queue_redraw()
		if _depth_material != null and size != _screen_size:
			_depth_material.set_shader_parameter("screen_height", size.y)
		_screen_size = size
		_tile_size = Vector2(width, height)
		_active_background = background
		_tiles.queue_redraw()


func _draw_tiles() -> void:
	var width := _tile_size.x
	if width <= 0.0:
		return
	if scenery:
		_tiles.draw_texture_rect(_active_background, Rect2(Vector2.ZERO, _tile_size), false)
		return
	for index in range(-1, int(ceil(_screen_size.x / width)) + 3):
		var x := index * width
		if (_tile_parity + index) % 2 == 0:
			_tiles.draw_texture_rect(_active_background, Rect2(x, 0, width + 1, _tile_size.y), false)
		else:
			_tiles.draw_set_transform(Vector2(x + width, 0), 0.0, Vector2(-1, 1))
			_tiles.draw_texture_rect(_active_background, Rect2(0, 0, width + 1, _tile_size.y), false)
			_tiles.draw_set_transform(Vector2.ZERO)


func _draw_motes() -> void:
	var size := get_viewport_rect().size
	if size.x <= 0.0:
		return
	var climate: Array = WEATHER[clampi(campaign_world - 1, 0, WEATHER.size() - 1)]
	var tint: Color = climate[1]
	var drift: float = climate[2]
	var view_x := 640.0 if reduced_motion else camera_x
	for index in 32:
		var near := index % 3 == 0
		var distance := 0.39 if near else 0.24
		var phase := index * 2.43 + adventure
		var age := _time * (1.0 if near else 0.63)
		var x := fposmod(index * 317.0 - view_x * distance + age * 10.0 + 13.0 * sin(age * 0.5 + phase), size.x + 40.0) - 20.0
		var y := fposmod(index * 109.0 + age * drift + 6.0 * sin(age * 0.83 + phase), size.y + 40.0) - 20.0
		var halo := Vector2.ONE * (17.0 if near else 9.0)
		if campaign_world == 8 or campaign_world == 4:
			halo.y *= 1.48
		var opacity := (0.65 if near else 0.42) + 0.17 * sin(age * 1.3 + phase)
		if _swamp_adventure:
			# Sin mariposas/luces que simulen un aviso del depredador,
			# ni adornos brillantes sobre la línea de agua jugable.
			opacity *= [0.62, 0.34, 0.51][adventure - 1]
			if y > size.y * 0.60:
				opacity *= 0.31
		if near and campaign_world in [1, 3, 4, 5, 6, 7, 8] and index % 2 == 0 and not _swamp_adventure:
			var slot: int = MOTIFS[campaign_world - 1]
			if campaign_world == 1 and index % 12 == 0:
				slot = FX.BUTTERFLY
			var span := 24.0 if slot == FX.BUTTERFLY else 15.0
			if slot == FX.BUTTERFLY:
				y += 22.0 * sin(age * 1.95 + phase)
				x += 17.0 * cos(age * 1.22 + phase)
			FX.stamp(_motes, slot, Vector2(x, y), span, Color(1, 1, 1, opacity))
			continue
		_motes.draw_texture_rect(_halo, Rect2(Vector2(x, y) - halo * 0.5, halo), false, Color(tint, opacity))
