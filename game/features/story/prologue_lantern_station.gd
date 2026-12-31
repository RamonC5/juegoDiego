extends Node2D
## Un farol narrativo, no checkpoint ni enemigo. Cada pieza comparte el apoyo
## de la ruta; la única transformación permanente se produce por contacto real.
signal completed(index: int, kind: StringName, helper: bool)
const ART := {
	"portilla_cerrada":preload("res://game/assets/textures/story/faroles_v4/portilla_cerrada.webp"),
	"portilla_abierta":preload("res://game/assets/textures/story/faroles_v4/portilla_abierta.webp"),
	"soporte_reflector":preload("res://game/assets/textures/story/faroles_v4/soporte_reflector.webp"),
	"disco_reflector":preload("res://game/assets/textures/story/faroles_v4/disco_reflector.webp"),
	"pedal":preload("res://game/assets/textures/story/faroles_v4/pedal.webp"),
	"resguardo":preload("res://game/assets/textures/story/faroles_v4/resguardo.webp"),
	"pantalla":preload("res://game/assets/textures/story/faroles_v4/pantalla.webp"),
	"cinta":preload("res://game/assets/textures/story/faroles_v4/cinta.webp"),
	"llama":preload("res://game/assets/textures/story/faroles_v4/llama.webp"),
}
const PAINT := preload("res://game/features/player/painted_light.gd")
const MARKER := preload("res://game/features/levels/mechanisms/biome_marker_art.gd")
const SCALE := 0.60
const EVENTS := [&"portilla_abierta", &"reflector_orientado", &"mecha_resguardada"]
const DURATION := [0.58, 0.66, 0.90]
const TOUCH_RADIUS := 112.0

var index: int
var support := 0.0 # Cota de la posición del objeto respecto al farol.
var actuator_x := 0.0 # Posición local del pedal sobre el puente.
var lamp_x := 0.0
var entered := false
var lit := false
var active := false
var helper := false
var exposed_attempt := false
var proximity := 0.0
var progress := 0.0
var cause := &""
var helper_foot := Vector2.ZERO
var contact_foot := Vector2.ZERO
var event_count := 0
var _timer := 0.0
var _wind_clock := 0.0
var _last_exposed := 0.0
var _reduced := false
var _base: Sprite2D
var _closed: Texture2D
var _open: Texture2D
var _flame: Sprite2D
var _disk: Sprite2D
var _pedal: Sprite2D
var _shield: Sprite2D
var _door: Sprite2D
var _mask: ShaderMaterial
var _ribbon: Sprite2D
var _flame_at := Vector2.ZERO
var _hook := Vector2.ZERO
var _hand := Vector2.ZERO
var _effect: Node2D
var _was_ground_contact := false

static func texture(key: String) -> Texture2D:
	# La importación de Godot debe contener todas las ilustraciones de autoría.
	return ART[key]


func _ready() -> void:
	z_index = 1
	_effect = Node2D.new()
	_effect.z_index = -1
	_effect.draw.connect(_draw_effect)
	add_child(_effect)
	if index == 0:
		_closed = texture("portilla_cerrada")
		_open = texture("portilla_abierta")
		_base = _piece(_closed, Vector2.ZERO, Vector2(128,244),0.70)
		_mask = ShaderMaterial.new()
		_mask.shader=preload("res://game/features/story/prologue_portilla.gdshader")
		_door = _piece(_open,Vector2(26,-135)*0.70,Vector2(0,19),0.70)
		_door.region_enabled=true
		_door.region_filter_clip_enabled=true
		_door.region_rect=Rect2(154,90,51,59)
		_door.hide()
		_flame_at = Vector2(3, -118)*0.70
	elif index == 1:
		_base = _piece(MARKER.texture_for("world_01", false), Vector2.ZERO, Vector2(0,0), 0.0)
		_base.centered = false
		_base.offset = -_base.texture.get_size() * Vector2(0.5, 1.0)
		_base.scale = Vector2.ONE * (145.0 / _base.texture.get_height())
		_base.modulate = Color("8b9182")
		var actuator := Vector2(actuator_x, support)
		_piece(texture("soporte_reflector"), actuator + Vector2(-85,0), Vector2(128,244),0.80)
		_disk = _piece(texture("disco_reflector"), actuator + Vector2(-85,-133*0.80), Vector2(64,64))
		_disk.rotation = -0.75
		_pedal = _piece(texture("pedal"), actuator+Vector2(-58.5,0), Vector2(19,34), 0.78)
		_flame_at = Vector2(55,-119)*145.0/220.0
	else:
		_base = _piece(texture("resguardo"), Vector2.ZERO, Vector2(128,244),0.61)
		_flame_at = Vector2(1,-86)*0.61
		_shield = _piece(texture("pantalla"), Vector2(-54,-68)*0.61, Vector2(48,112))
		_hook = Vector2(38,-192)*0.61
		_ribbon = _piece(texture("cinta"), _hook, Vector2(48,26), 0.39)
		_ribbon.hide()
	_flame = _piece(texture("llama"), _flame_at, Vector2(22,61), 0.45)
	_flame.hide()
	_refresh()


func _piece(tex: Texture2D, at: Vector2, pivot: Vector2, factor := SCALE) -> Sprite2D:
	var item := Sprite2D.new()
	item.texture = tex
	item.centered = false
	item.offset = -pivot
	item.scale = Vector2.ONE * factor
	item.position = at
	item.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(item)
	return item


func goal_for_tuti() -> float:
	return lamp_x + actuator_x if index == 1 else lamp_x + 50.0


func focus_x() -> float:
	return lamp_x + actuator_x if index == 1 else lamp_x


func _near_floor(foot: Vector2, at_x: float, y: float, radius: float) -> bool:
	return absf(foot.x-at_x) <= radius and absf(foot.y-y) <= 23.0


func advance(delta: float, hero: DiegoPlayer, previous: Vector2, tuti_foot: Vector2, action_edge: bool, reduced: bool) -> void:
	_reduced = reduced
	_wind_clock = fposmod(_wind_clock + delta, 40.0)
	var now := hero.position
	var center := focus_x()
	var foot_y := position.y + (support if index == 1 else 0.0)
	var near := _near_floor(now, center, foot_y, TOUCH_RADIUS) and hero.is_on_floor()
	var crossed := maxf(now.x,previous.x) >= center-84 and minf(now.x,previous.x) <= center+84 \
		and maxf(now.y,previous.y) >= foot_y-340.0 and minf(now.y,previous.y) <= foot_y+30.0
	# Registrar aproximación o barrido por el volumen local incluso saltando.
	# No valen coordenadas de la otra mitad del escenario sin contacto previo.
	entered = entered or near or crossed
	var tuti_ready := _near_floor(tuti_foot,goal_for_tuti(),foot_y,19.0)
	_hand = to_local(tuti_foot) + Vector2(-45,-91)
	if not lit and not active:
		if entered:
			proximity += delta
		if index == 0 and near and action_edge:
			begin(false, &"portilla", now)
		elif index == 1 and _near_floor(now,center,foot_y,45.0) and hero.is_on_floor():
			# Dos muestras consecutivas de apoyo real en vez de pulsar Acción.
			if _was_ground_contact:
				begin(false, &"peso_pedal",now)
			_was_ground_contact = true
		else:
			_was_ground_contact = false
		if index == 2:
			if near and now.x < lamp_x+16.0 and not exposed_attempt:
				exposed_attempt = true
				_last_exposed = _wind_clock
			if hero.is_on_floor() and _near_floor(now,lamp_x+72.0,foot_y,38.0):
				begin(false,&"sotavento",now)
		if not active and entered and tuti_ready and proximity >= (1.20 if index==2 else 1.0):
			begin(true, &"ayuda_tuti",tuti_foot)
	if active:
		_timer += maxf(0,delta)
		progress = clampf(_timer/DURATION[index],0,1)
		if progress >= 1.0:
			active = false
			lit = true
			event_count += 1
			completed.emit(index, EVENTS[index], helper)
	_refresh()


func begin(assisted: bool, origin: StringName, foot: Vector2) -> void:
	if lit or active:
		return
	active = true
	helper = assisted
	cause = origin
	contact_foot = foot
	if assisted:
		helper_foot = foot
	_timer = 0.0


func _refresh() -> void:
	var amount := smoothstep(0.0,1.0,progress)
	var display := 1.0 if _reduced and active else amount
	if index == 0:
		if display<=0.005:
			_base.texture=_closed
			_base.material=null
			_door.hide()
		elif display>=0.76:
			_base.texture=_open
			_base.material=null
			_door.hide()
		else:
			_base.texture=_open
			_base.material=_mask
			_door.show()
			# Acortamiento perspectivo de una sola hoja rígida, no del actor.
			var yaw := lerpf(PI,0.0,clampf(display/0.76,0.0,1.0))
			_door.scale.x=cos(yaw)*0.70
	elif index == 1:
		_disk.rotation = lerpf(-0.75,0.12,display)
		_pedal.rotation = lerpf(-0.11,0.0,display)
		_base.modulate = Color("8b9182").lerp(Color("ffe6aa"),amount)
	else:
		var wind := 0.0 if _reduced else sin(_wind_clock*6.0)*0.035
		var attempt := 0.0 if _reduced or not exposed_attempt or active or lit else sin(maxf(0.0,1.0-(_wind_clock-_last_exposed)*2.5)*PI)*0.19
		_shield.rotation = lerpf(-0.64,0.10 if helper else 0.0,display) + wind + attempt
		_ribbon.visible = active and progress > 0.32 or lit
		var knot := 1.0 if _reduced else smoothstep(0.32,0.93,progress)
		_ribbon.position = _hand.lerp(_hook,knot)
		_ribbon.rotation = wind*(1.0-knot*0.25)
	_flame.visible = lit or (active and progress>=0.52)
	var flame_scale := 0.45 if _reduced else 0.45 + sin(_wind_clock*7.0)*0.012
	if index==1:
		flame_scale*=0.66
	_flame.scale = Vector2.ONE*flame_scale
	if _effect != null:
		_effect.queue_redraw()


func _draw_effect() -> void:
	if not is_instance_valid(_effect):
		return
	if index == 1 and (active or lit):
		# Haz del reflector que señala un apoyo YA presente, no geometría falsa.
		var head := Vector2(actuator_x-85,support-133*0.80)
		var t := smoothstep(0,1,progress)
		var target := head.lerp(_flame_at,t)
		var side := (target-head).normalized().orthogonal()
		if target.distance_to(head)>2.0:
			_effect.draw_colored_polygon(PackedVector2Array([head-side*9,head+side*9,target+side*26,target-side*26]), Color(1.0,0.91,0.57,0.18))
			_effect.draw_line(head,target,Color(1.0,0.91,0.59,0.30),5.0,true)
			PAINT.glow(_effect,head.lerp(Vector2(target.x,0),0.94),Vector2(88,23),Color(1,0.88,0.56,0.29))
	if _flame.visible:
		PAINT.glow(_effect,_flame_at+Vector2(0,-11),Vector2(74,70),Color(1.0,0.73,0.30,0.48))
		PAINT.glow(_effect,Vector2(0,-3),Vector2(81,18),Color(1.0,0.79,0.39,0.30))
