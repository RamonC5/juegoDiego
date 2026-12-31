extends Control
## Una ficha ilustrada por golpe; el retrato y los engastes no son botones.
## El retrato permanece en la cabecera existente (nunca encima de la arena).
const ATLAS: Texture2D = preload("res://game/assets/ui/guardians/portrait_medallions_v001.webp")
const CELL := 144
const NAMES := ["Nudor", "Corazán", "Escaral", "Ventisquín", "Amatista", "Manglón", "Alisol", "Calderón"]
const HELP := [
	"Apártate de la embestida. Cuando Nudor se quede atascado, alcanza la bellota expuesta.",
	"Esquiva la pinza. Cuando se enganche al arrecife, nada hacia la perla y pulsa Salto, o lánzale un objeto.",
	"Mira dónde tiembla la arena. Esquiva a Escaral y alcanza su cierre cuando asome.",
	"Deja pasar a Ventisquín en el hielo. Cuando choque, aprovecha la hebilla descubierta.",
	"Esquiva el pulso del cristal. Cuando Amatista pierda el equilibrio, alcanza su gema.",
	"Salta el golpe de Manglón. Cuando pierda el equilibrio, aprovecha el broche descubierto.",
	"Apártate del picado. En el aterrizaje, aprovecha el arnés de Alisol.",
	"Salta las ondas. Cuando se enfríe Calderón, aprovecha el cierre de su caldera."
]
var rival: Variant
var music: LevelMusic
var voice := AudioStreamPlayer.new()
var _world := 1
var _remaining := 0
var _maximum := 0
var _age := 0.0
var _impact := 0.0
var _broken := -1
var _outro := -1.0
var _phase := -1
var _still := false
var _last_pulse := 0.0

func setup(boss: Node, world: int, track: LevelMusic) -> void:
	rival = boss
	music = track
	_world = clampi(world, 1, 8)
	name = "GuardianPortraitHUD"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	process_mode = Node.PROCESS_MODE_PAUSABLE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	custom_minimum_size = Vector2(0, 54)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	accessibility_name = NAMES[_world - 1]
	voice.process_mode = Node.PROCESS_MODE_PAUSABLE
	voice.bus = &"Music"
	add_child(voice)
	var path := "res://game/assets/audio/guardians/%d.wav" % _world
	if ResourceLoader.exists(path):
		voice.stream = load(path)
	boss.health_changed.connect(_health)
	boss.cue_played.connect(_cue)
	boss.defeated.connect(_finish)
	_health(int(boss.health), int(boss.maximum_health))
	refresh()

func segment_count() -> int:
	return _maximum

func filled_segments() -> int:
	return _remaining

func portrait_expression() -> StringName:
	if _remaining == 0:
		return &"defeated"
	if _impact > 0.0:
		return &"hurt"
	if _remaining == 1:
		return &"tired"
	return &"idle"

func _health(value: int, maximum: int) -> void:
	var total := maxi(maximum, 1)
	var next := clampi(value, 0, total)
	if _maximum != total or next > _remaining or _outro >= 0.0 and next > 0:
		_age = 0.0
		_impact = 0.0
		_outro = -1.0
		_broken = -1
	if _maximum == total and next < _remaining:
		_broken = next
		_impact = 0.42
	_remaining = next
	_maximum = total
	if next == 0 and _outro < 0:
		_outro = 0.0
	# Solo accesibilidad: ningún texto, Label, número o porcentaje dibujado.
	accessibility_description = "%s: quedan %d de %d fichas." % [NAMES[_world - 1],next,total]
	queue_redraw()

func _finish() -> void:
	if _outro < 0.0:
		_outro = 0.0
	queue_redraw()

func _cue(kind: String) -> void:
	if not voice.stream or not is_instance_valid(music):
		return
	voice.volume_db = maxf(-80, music.volume_db - 4)
	voice.pitch_scale = {"arch":1.0,"diamond":1.26,"star":1.5,"warn":1.0,"success":1.34,"error":0.69,"victory":1.75}.get(kind, 1.0)
	voice.play()

func refresh() -> void:
	if not is_instance_valid(rival):
		return
	var quiet: bool = rival.reduced_motion
	if quiet != _still:
		_still = quiet
		queue_redraw()
	var phase: int = rival.combat_phase()
	if phase != _phase:
		_phase = phase
		if is_instance_valid(music) and is_instance_valid(music.pulse):
			music.pulse.volume_db = clampf(music.volume_db - 14 + 3 * mini(phase, 3), -80.0, music.volume_db)
	if _remaining != int(rival.health) or _maximum != int(rival.maximum_health):
		_health(int(rival.health), int(rival.maximum_health))

func _process(delta: float) -> void:
	if _maximum <= 0:
		return
	_age += delta
	var has_impact := _impact > 0
	_impact = maxf(0.0, _impact - delta)
	if _outro >= 0.0:
		_outro += delta
	if _age < 1.1 or has_impact or (_outro >= 0.0 and _outro < 1.1):
		queue_redraw()
	elif _remaining == 1 and not _still:
		_last_pulse = fmod(_last_pulse + delta, TAU)
		queue_redraw()

# El título, no la pausa ni el inventario, ocupa la zona expansible de la cabecera.
# Las dimensiones parten del framebuffer: también en 640 físicos con diseño lógico 1280.
func arrange_header(panel: PanelContainer, health: HudCounter, wardrobe: Button, pause: Button) -> void:
	var pixel := clampf(get_viewport().get_screen_transform().get_scale().abs().y, 0.45, 2.0)
	var physical_width := get_viewport_rect().size.x * pixel
	var portrait := clampf(physical_width * 0.084, 46.0, 68.0) / pixel
	var tap := maxf(48.0 / pixel, 48.0)
	custom_minimum_size = Vector2(0, portrait + 2.0)
	for button in [wardrobe,pause]:
		button.size_flags_horizontal = Control.SIZE_SHRINK_END
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.custom_minimum_size = Vector2.ONE * tap
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_theme_constant_override("icon_max_width", roundi(tap * 0.57))
	wardrobe.text = ""
	health.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	health.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	health.custom_minimum_size = Vector2(82.0 / pixel, minf(tap,portrait))
	health.icon.custom_minimum_size = Vector2.ONE * 23.0 / pixel
	health.value_label.add_theme_font_size_override("font_size", roundi(19.0 / pixel))
	panel.size.y = maxf(portrait + 2.0, tap) + 10.0

func _unit() -> float:
	var width_units := 1.15 + _maximum * 0.78
	return maxf(0.0, minf(size.y - 2.0, (size.x - 6.0) / width_units))

func _span(u: float) -> float:
	var packed := u * (1.15 + _maximum * 0.78) + 6.0
	# En la vista compacta, incluso tres golpes tienen el mismo peso que los botones secundarios.
	var desired := minf(get_viewport_rect().size.x * 0.37, packed + u * (0.50 + _maximum * 0.30))
	return minf(size.x, maxf(packed, desired))

func _center(i: int, u: float, span_width: float) -> Vector2:
	var right := span_width - u * 0.41 - 3.0
	var left := u * 1.54 + 3.0
	return Vector2(lerpf(left,right, float(i) / float(maxi(1,_maximum-1))), size.y * 0.5)

## Reserva incluye desplazamientos y fragmentos; está dentro del panel superior seguro.
func painted_bounds() -> Rect2:
	if _outro >= 0.92 or _maximum <= 0:
		return Rect2(global_position, Vector2.ZERO)
	return Rect2(global_position, Vector2(_span(_unit()), size.y))

func _source(col: int) -> Rect2:
	return Rect2(Vector2(col, _world - 1) * CELL, Vector2.ONE * CELL)

func _piece(col: int, center: Vector2, width: float, tint: Color) -> void:
	var span := Vector2.ONE * width
	draw_texture_rect_region(ATLAS, Rect2(center - span * 0.5, span), _source(col), tint, false, true)

func _draw() -> void:
	if _maximum <= 0 or _outro >= 0.92:
		return
	var u := _unit()
	if u < 1.0:
		return
	var appear := 1.0 if _still else smoothstep(0.0, 0.35, _age)
	var vanish := 1.0 if _outro < 0.0 else 1.0 - smoothstep(0.72, 0.92, _outro)
	# Movimiento reducido: sin rebotes ni destellos; queda la forma llena/vacía.
	var view_tint := Color(1,1,1,appear * (1.0 if _still else vanish))
	var span_width := _span(u)
	# El cordón encerado enlaza los engastes; no es una superficie de juego ni depende del color.
	var metal: Color = [Color("c9a65d"),Color("e99187"),Color("d9b866"),Color("9dd5e0"),Color("cb99d7"),Color("a7a963"),Color("dac389"),Color("b78d73")][_world-1]
	var recoil := 0.0 if _still or _impact <= 0.0 else -sin(PI*(1.0-_impact/0.42)) * _impact/0.42 * minf(2.0,u*0.035)
	var start := Vector2(0.57*u,size.y*0.5 + recoil)
	var end := _center(_maximum-1,u,span_width) + Vector2(0.0,recoil)
	var depth := Color("172331"); depth.a = view_tint.a
	metal.a = view_tint.a
	var sheen := Color("f5edbd"); sheen.a = view_tint.a * 0.80
	for offset in [-0.046,0.046]:
		var d := Vector2(0.0,offset*u)
		draw_line(start+d,end+d,depth,maxf(1.0,0.075*u),true)
		draw_line(start+d,end+d,metal,maxf(1.0,0.044*u),true)
		draw_line(start+d-Vector2(0,.012*u),end+d-Vector2(0,.012*u),sheen,maxf(0.6,0.013*u),true)
	var portrait_center := Vector2(3.0 + u * 0.52, size.y * 0.5)
	var frame := 0
	match portrait_expression():
		&"hurt": frame = 1
		&"tired": frame = 2
		&"defeated": frame = 3
	var knock := 0.0 if _still else sin(PI * (1.0 - _impact / 0.42)) * _impact
	portrait_center.x += -2.0 * knock - (1.0 - appear) * 2.5
	var bow := 0.0 if _still or _outro < 0.0 else sin(PI * clampf(_outro/0.66,0.0,1.0)) * 0.09
	draw_set_transform(portrait_center,bow,Vector2.ONE)
	_piece(frame, Vector2.ZERO, u * (0.94 + 0.06 * appear), view_tint)
	draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)
	for i in _maximum:
		var center := _center(i,u,span_width) + Vector2(0.0,recoil)
		var dim := u * 0.73
		var grow := 1.0 if _still else smoothstep(i * 0.065, i * 0.065 + 0.26, _age)
		_piece(5, center, dim, view_tint)
		if i < _remaining and grow > 0.001:
			var pulse := 1.0 + 0.055 * (0.5 + 0.5 * sin(_last_pulse * 3.0)) if _remaining == 1 and not _still else 1.0
			_piece(4, center, dim * grow * pulse, view_tint)
		elif i == _broken and _impact > 0.0 and not _still:
			# Cuatro fragmentos de la MISMA pieza raster se separan: no confeti genérico.
			var progress := 1.0 - _impact / 0.42
			var shade := Color(1.0 + 0.3 * (1-progress),1.0 + 0.2 * (1-progress),1.0,view_tint.a * (1.0-progress))
			for j in 4:
				var lane := Vector2(j % 2, j / 2)
				var drift := (lane - Vector2(0.5,0.5)) * dim * 0.52 * progress
				var dest := Rect2(center - Vector2.ONE * dim * 0.5 + lane * dim * 0.5 + drift, Vector2.ONE * dim * 0.5)
				var src := Rect2(_source(4).position + lane * CELL * 0.5, Vector2.ONE * CELL * 0.5)
				draw_texture_rect_region(ATLAS,dest,src,shade,false,true)
