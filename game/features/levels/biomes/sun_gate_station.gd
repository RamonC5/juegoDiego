extends ForestThrowTarget
## Pedal de heliostato: un aterrizaje orienta el espejo. No usa diana, golpes,
## munición ni colisión de proyectil; solo se conserva el ID de la estación.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const VIS := preload("res://game/features/levels/biomes/solar_ruins_art.gd")
const HALF := 45.0
const GATE := preload("res://game/features/levels/biomes/sun_gate.gd")
const EDGE := Color("74483b")
const BRASS := Color("d6954b")
const SUN := Color("ffe6a0")
const LENS := preload("res://game/features/levels/biomes/solar_lens.gd")
const LEGACY_CENTER := Vector2(25, -77)
const CENTER := Vector2(25, -147)
const SOURCE := Vector2(-40, -192)
const RECEIVER := Vector2(105, -183)
const LIGHT_BOUNDS := Rect2(-125, -258, 265, 243)
const OPT := preload("res://game/features/levels/biomes/solar_optics.gd")
const TURN_TIME := 0.17
const CHARGE_TIME := 0.10
const BLOCKED_RETRY := 0.65
var _face: LENS

var stage: ForestStage
var _receiver := Vector2.ZERO
var _above := false
var _seen := false
var _mirror := 0.0
var _turning := false
var _returning := false
var _charge := 0.0
var _blocked_time := 0.0
var _symbol := 0
var _incoming: Dictionary = {}
var _outgoing: Dictionary = {}
var _preview: Dictionary = {}
var _focused := false
var _ray_poll := 0.0
var _light_clock := 0.0
var _light_frame := 0


func _ready() -> void:
	position = definition.pine_position + Vector2(0, 26)
	collision_layer = 0
	collision_mask = 0
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_face = LENS.new(stage, CENTER if _ruins_finish() else LEGACY_CENTER, 0)
	add_child(_face)
	# La práctica conserva la lente histórica. En las aventuras reales
	# mostramos el mismo espejo raster que en las cámaras ópticas.
	if _ruins_finish():
		_face.hide()
		_face.set_process(false)
	for gate_index in stage.DEFINITION.root_gates.size():
		var gate := stage.DEFINITION.root_gates[gate_index]
		for index in gate.stations.size():
			var station := gate.stations[index]
			if station.mechanism_id == definition.mechanism_id:
				_receiver = gate.position + GATE.SOCKET - position
				_symbol = (gate_index + index) % 3
				break
	queue_redraw()


func _ruins_finish() -> bool:
	return is_instance_valid(stage) and stage._authored_campaign \
		and stage.DEFINITION.world_id == "world_03" and stage.DEFINITION.level_number in [1,2,3]



func camera_preview_points() -> Array[Vector2]:
	# Coordenadas locales que tienen contraparte visible y física.
	# La cámara decide cómo anticipar el aterrizaje, sin tocar controles.
	if not _ruins_finish() or _receiver == Vector2.ZERO:
		return []
	return [SOURCE, CENTER, RECEIVER, Vector2.ZERO]


func collection_light_clearance() -> Dictionary:
	# Los premios se distribuyen en _ready de la escena, antes de
	# que PhysicsServer permita consultar rayos. Reservar el volumen
	# conservador que dibujará el giro, no solo el destino final.
	if not _ruins_finish() or _receiver == Vector2.ZERO:
		return {}
	var segments: Array[PackedVector2Array] = [
		PackedVector2Array([SOURCE, CENTER]), PackedVector2Array([CENTER, RECEIVER])]
	var incoming := (CENTER - SOURCE).normalized()
	# 0.45 rad de normal dividido en 12 intervalos: a 190 px
	# la separación angular entre rayos contiguos no supera 14.3 px.
	for i in 13:
		var ray := OPT.reflected(incoming, _normal(float(i) / 12.0))
		var reach := 190.0
		for axis in 2:
			if absf(ray[axis]) > OPT.EPS:
				var edge := LIGHT_BOUNDS.end[axis] if ray[axis] > 0.0 else LIGHT_BOUNDS.position[axis]
				reach = minf(reach, maxf(0.0, (edge - CENTER[axis]) / ray[axis]))
		segments.append(PackedVector2Array([CENTER, CENTER + ray * reach]))
	return {"marks": [SOURCE, CENTER, RECEIVER], "segments": segments}


func landing_target() -> Vector2:
	return Vector2.ZERO


func _reduced_finish() -> bool:
	var hero := stage.player
	var host := stage.get_parent()
	return (is_instance_valid(hero) and hero.reduced_actor_motion) or \
		(is_instance_valid(host) and "settings" in host and is_instance_valid(host.settings) and host.settings.menu_reduced_motion)


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		_above = false
		return
	# Mantener el comportamiento de la práctica histórica. Las 3 aventuras
	# reales comparten el relé óptico local del nuevo acabado.
	if not _ruins_finish() or _receiver == Vector2.ZERO:
		_legacy_step(hero, delta)
		return
	var near := absf(hero.position.x - position.x) < 225.0 and absf(hero.position.y - position.y) < 175.0
	if near and active and not _seen:
		_seen = true
		stage.hint_requested.emit("HELIOSTATO · Salta y aterriza sobre el pedal para orientar el reflejo.")
	var focus_changed := near != _focused
	_focused = near
	# Solo se trazan rayos en la ventana de interés o mientras gira un
	# mecanismo. El receptor local se enclava; una vez resuelto, su
	# transmisión lleva energía al portón por canalización, no por una
	# línea de luz de un kilómetro a través de terreno sólido.
	var visible := absf(hero.position.x - position.x) < 1280.0
	if not visible and not _turning and not _returning:
		_above = false
		return
	var previous_mirror := _mirror
	var previous_charge := _charge
	var previous_incoming := _incoming
	var previous_outgoing := _outgoing
	var previous_preview := _preview
	var previous_light_frame := _light_frame
	# La animación de polvo se limita al mecanismo cercano y se
	# actualiza discretamente, sin reloj ornamental fuera del cuadro.
	if _focused and not _reduced_finish():
		_light_clock = fmod(_light_clock + delta, 30.0)
		_light_frame = floori(_light_clock * 10.0)
	else:
		_light_clock = 0.0
		_light_frame = 0
	if _returning:
		_mirror = maxf(0.0, _mirror - delta / TURN_TIME)
		_returning = _mirror > 0.0
	elif _turning:
		_mirror = minf(1.0, _mirror + delta / TURN_TIME)
	# Cada tick físico durante giro/carga; en reposo solo refrescar
	# geometría estática a 10 Hz. Un cambio de foco fuerza el primer
	# trazado y ninguna marca se activa por una previsión cacheada.
	_ray_poll -= delta
	if _turning or _returning or focus_changed or _ray_poll <= 0.0:
		_trace_paths()
		_ray_poll = 0.10
	if _turning and _mirror >= 0.999:
		if _incoming.get("hit", -1) == 0 and _outgoing.get("hit", -1) == 0:
			_charge = minf(CHARGE_TIME, _charge + delta)
			_blocked_time = 0.0
			if _charge >= CHARGE_TIME:
				break_apart()
				activated.emit(definition.mechanism_id)
		else:
			_charge = 0.0
			_blocked_time += delta
			if _blocked_time >= BLOCKED_RETRY:
				# Una obstrucción no concede la victoria ni agota el
				# pedal: permite volver a saltar tras despejar el rayo.
				_turning = false
				_returning = true
				_blocked_time = 0.0
	# Los segmentos estáticos se cachean en CanvasItem; una estación
	# fuera de la zona activa no anima polvo ni invalida el dibujo.
	if focus_changed or previous_mirror != _mirror or previous_charge != _charge or previous_light_frame != _light_frame \
			or previous_incoming != _incoming or previous_outgoing != _outgoing or previous_preview != _preview:
		queue_redraw()
	if not active or _turning or _returning:
		_above = false
		return
	if _landing(hero):
		_turning = true
		_charge = 0.0
		_blocked_time = 0.0


func _legacy_step(hero: DiegoPlayer, delta: float) -> void:
	if not active:
		if _mirror < 1.0:
			_mirror = minf(1.0, _mirror + delta * 4.0)
			queue_redraw()
		return
	if not _seen and absf(hero.position.x - position.x) < 225.0 and absf(hero.position.y - position.y) < 175.0:
		_seen = true
		stage.hint_requested.emit("HELIOSTATO · Salta y aterriza sobre el pedal de bronce para girar el espejo.")
	if _landing(hero):
		break_apart()
		activated.emit(definition.mechanism_id)


func _landing(hero: DiegoPlayer) -> bool:
	if absf(hero.position.x - position.x) > HALF:
		_above = false
		return false
	var height := position.y - hero.position.y
	if not hero.is_on_floor():
		if height > 27.0:
			_above = true
		return false
	var landed := _above and absf(height) < 6.0
	_above = false
	return landed


func _normal(amount: float) -> float:
	var final := OPT.normal_angle(SOURCE, CENTER, RECEIVER)
	return final - (1.0 - amount) * 0.45


func _trace_paths() -> void:
	_incoming = OPT.aim(self, SOURCE, CENTER, [])
	_outgoing = {}
	_preview = {}
	if _incoming.get("hit", -1) != 0:
		return
	var ray := (CENTER - SOURCE).normalized()
	_outgoing = OPT.trace(self, CENTER, OPT.reflected(ray, _normal(_mirror)),
		PackedVector2Array([RECEIVER]), [], 190.0, OPT.RECEIVER_RADIUS, LIGHT_BOUNDS)
	if active and (_focused or _turning):
		_preview = OPT.preview(OPT.trace(self, CENTER, OPT.reflected(ray, _normal(1.0)),
			PackedVector2Array([RECEIVER]), [], 190.0, OPT.RECEIVER_RADIUS, LIGHT_BOUNDS))


func receive_thrown_hit(_object: ThrowableObject) -> void:
	# El peso de Diego sobre el pedal acciona el espejo; lanzar no hace nada.
	pass


func break_apart() -> void:
	active = false
	_above = false
	_turning = false
	_returning = false
	if _ruins_finish() and _receiver != Vector2.ZERO:
		_mirror = 1.0
		_charge = CHARGE_TIME
	queue_redraw()


func reset_to_intact() -> void:
	active = true
	_above = false
	_seen = false
	_mirror = 0.0
	_turning = false
	_returning = false
	_charge = 0.0
	_blocked_time = 0.0
	_focused = false
	_ray_poll = 0.0
	_light_clock = 0.0
	_light_frame = 0
	_incoming.clear()
	_outgoing.clear()
	_preview.clear()
	queue_redraw()


func restore_activated() -> void:
	break_apart()
	_mirror = 1.0


func _draw() -> void:
	var pedal_y := -10.0 + 8.0 * _mirror
	var lens := CENTER if _ruins_finish() else LEGACY_CENTER
	# Pieza baja, con remaches legibles sobre arena, y espejo engastado en latón.
	# La altura del brazo coloca el haz por encima de la cabeza de Diego.
	var stem_top := lens.y + 7.0
	var stalk := PackedVector2Array([Vector2(12, pedal_y + 4), Vector2(20, stem_top),
		Vector2(31, stem_top - 1.0), Vector2(35, pedal_y + 4)])
	ART.facet(self, stalk, Rect2(11, stem_top - 1.0, 24, pedal_y + 5.0 - stem_top), ART.BRONZE, Color("e7bc6c"), Color("764f41"))
	ART.slab(self, Rect2(-HALF, -4.0, HALF * 2.0, 5.0), ART.BRONZE, Color("885843"))
	var tread := PackedVector2Array([Vector2(-HALF + 5, pedal_y), Vector2(HALF - 5, pedal_y),
		Vector2(HALF - 11, pedal_y - 10), Vector2(-HALF + 11, pedal_y - 10)])
	ART.facet(self, tread, Rect2(-HALF + 5, pedal_y - 10, (HALF - 5) * 2.0, 10.0),
		ART.BRONZE, Color("fff3ca"), Color("ad6d43"))
	draw_line(Vector2(-HALF + 12.0, pedal_y - 8), Vector2(HALF - 12.0, pedal_y - 8), SUN, 1.7, true)
	ART.prop(self, ART.PEDAL, Vector2(-15, pedal_y - 10), 42,
		Color.WHITE if active else Color("c0a08c"))
	_face.indicate(active, not active, 0.0)
	if _ruins_finish() and _receiver != Vector2.ZERO:
		# El receptor local comparte el grabado de la marca del portón.
		# Las lámparas/soportes se anclan al mismo banco del pedal. El
		# resultado visible proviene de los dos segmentos trazados.
		VIS.local_source(self, SOURCE, _symbol)
		VIS.local_receiver(self, RECEIVER, _symbol, not active, _charge / CHARGE_TIME)
		# La cara de la placa distingue aterrizar de agacharse o peso
		# continuo; los grabados son parte del bronce, no otro botón.
		VIS._plate_glyph(self, Vector2(-32, pedal_y - 4.0), &"land", active, 7.5)
		VIS._plate_glyph(self, Vector2(32, pedal_y - 4.0), &"land", active, 7.5)
		VIS.mirror(self, lens, _normal(_mirror), _symbol, not active, 0.0, _focused and active, lens.y)
		var clock: float = 0.0 if _reduced_finish() else float(_light_frame) / 10.0
		if not _incoming.is_empty() and _incoming.from.distance_to(_incoming.to) > 1.0:
			# Núcleo acotado y borde de contraste sobre el patio soleado.
			draw_line(_incoming.from, _incoming.to, Color("624535a0"), 5.5, true)
			VIS.beam(self, _incoming.from, _incoming.to, clock, true, 0.72)
		if not _outgoing.is_empty() and _outgoing.from.distance_to(_outgoing.to) > 1.0:
			draw_line(_outgoing.from, _outgoing.to, Color("624535a0"), 5.5, true)
			VIS.beam(self, _outgoing.from, _outgoing.to, clock, true, 0.8 if active else 1.0,
				false, _outgoing.kind == &"miss")
		if not _preview.is_empty() and _mirror < 0.9:
			# Contorno breve y discontinuo sobre el trayecto REAL que
			# seguirá la luz. Visible también sin amarillo y a 640 px.
			draw_dashed_line(_preview.from, _preview.to, Color("432b38c9"), 5.0, 8.0, true, true)
			draw_dashed_line(_preview.from, _preview.to, Color("fff3cf"), 2.2, 8.0, true, true)
			VIS.beam(self, _preview.from, _preview.to, clock, false, 1.0, true)
	elif not active and _receiver != Vector2.ZERO:
		var lit := lens.lerp(_receiver, _mirror)
		if _mirror > 0.02:
			draw_line(lens, lit, Color(1.0, 0.74, 0.33, 0.30), 14.0, true)
			draw_line(lens, lit, SUN, 3.0, true)
