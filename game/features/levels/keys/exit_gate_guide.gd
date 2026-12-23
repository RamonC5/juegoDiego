extends Panel
## Tutorial diegético del primer portón. Solo presentación: no posee
## llaves, relojes de inserción, controles ni estado de campaña.
const FIRST_LEVEL := "world_01_level_01"
const PORTRAIT_PATH := "res://game/assets/textures/characters/forest_rider/idle_v001.png"
const INTRO := "Diego, coloca las tres llaves con Acción, una a una. Luego cruza."
const OPEN := "¡Bien, Diego! Ya puedes cruzar."
var _portrait: TextureRect
var _speaker: Label
var _line: Label
var _last_width := 0.0
var _portrait_size := 0.0
var _text_width := 0.0
var _body_size := 0


func _ready() -> void:
	name = "ConsejoDeRamon"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("172e2bee")
	style.border_color = Color("bba16b")
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.shadow_color = Color("14231999")
	style.shadow_size = 3
	style.shadow_offset = Vector2(0, 2)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		style.set_content_margin(side, 10.0)
	add_theme_stylebox_override("panel", style)
	_portrait = TextureRect.new()
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var atlas := AtlasTexture.new()
	atlas.atlas = load(PORTRAIT_PATH)
	atlas.region = Rect2(445, 0, 620, 620)
	atlas.filter_clip = true
	_portrait.texture = atlas
	add_child(_portrait)
	_speaker = Label.new()
	_speaker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speaker.text = "Ramón"
	_speaker.add_theme_color_override("font_color", Color("f6d590"))
	add_child(_speaker)
	_line = Label.new()
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.add_theme_color_override("font_color", Color("fff7e5"))
	add_child(_line)
	hide()


func place(safe: Rect2, hud: Rect2) -> void:
	var compact := safe.size.x < 900.0
	var width := minf(288.0 if compact else 404.0, safe.size.x * 0.46)
	position = Vector2(safe.position.x + 16.0, hud.end.y + 10.0)
	if is_equal_approx(width, _last_width):
		return
	_last_width = width
	_portrait_size = 50.0 if compact else 70.0
	_text_width = width - _portrait_size - 34.0
	_body_size = 15 if compact else 19
	_speaker.add_theme_font_size_override("font_size", 17 if compact else 22)
	_line.add_theme_font_size_override("font_size", _body_size)
	_fit_card()


func _fit_card() -> void:
	var text_height := _line.get_theme_default_font().get_multiline_string_size(
		_line.text, HORIZONTAL_ALIGNMENT_LEFT, _text_width, _body_size).y
	var title_height := 23.0 if _body_size == 15 else 29.0
	var height := maxf(_portrait_size + 20.0, title_height + text_height + 24.0)
	size = Vector2(_last_width, height)
	_portrait.position = Vector2(10.0, (height - _portrait_size) * 0.5)
	_portrait.size = Vector2.ONE * _portrait_size
	var text_x := _portrait_size + 20.0
	_speaker.position = Vector2(text_x, 9.0)
	_speaker.size = Vector2(_text_width, title_height)
	_line.position = Vector2(text_x, title_height + 10.0)
	_line.size = Vector2(_text_width, text_height + 4.0)


func present(gate: KeyExitDoor, hero: DiegoPlayer, completed: bool) -> void:
	if not is_instance_valid(gate) or not is_instance_valid(hero) or hero.dead or completed \
			or get_tree().paused or gate._level_id != FIRST_LEVEL \
			or absf(hero.global_position.x - gate.global_position.x) > 300.0 \
			or absf(hero.global_position.y - gate.global_position.y) > 125.0 \
			or gate.has_active_insertion or gate.state in [KeyExitDoor.State.UNLATCHING, KeyExitDoor.State.OPENING, KeyExitDoor.State.CROSSED]:
		hide()
		return
	var line := OPEN if gate.is_open else INTRO
	if line != _line.text:
		_line.text = line
		accessibility_name = "Ramón. " + line
		_fit_card()
	show()
