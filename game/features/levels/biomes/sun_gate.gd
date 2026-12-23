extends ForestRootGate
## Compuerta de arenisca: los heliostatos cargan el receptor y la piedra sube.
## Conserva el contrato del portón para guardar por farol, no su madera ni arte.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const VIS := preload("res://game/features/levels/biomes/solar_ruins_art.gd")
const HEIGHT := 1280.0
const WIDTH := 76.0
const SOCKET := Vector2(-48, -151)
const EDGE := Color("754b49")
const SUN := Color("ffdfa0")
const RETRACT_TIME := 0.48


func _ready() -> void:
	position = definition.position
	collision_layer = 1
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(WIDTH, HEIGHT)
	_shape.shape = rectangle
	_shape.position = Vector2(0, -HEIGHT * 0.5)
	add_child(_shape)
	_roots = Node2D.new()
	_roots.draw.connect(_draw_stone)
	add_child(_roots)
	queue_redraw()


func activate_station(id: StringName) -> void:
	# La lista histórica sigue siendo la llave del guardado. No llamar
	# al portón genérico, que aparta la forma entera antes de animar.
	if activated.has(id):
		return
	for station in definition.stations:
		if station.mechanism_id != id:
			continue
		activated.append(id)
		if activated.size() == definition.stations.size():
			is_open = true
			_opening_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			_opening_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_opening_tween.tween_method(_apply_stone_lift, 0.0, 1.0, RETRACT_TIME)
			_opening_tween.tween_callback(_finish_stone_lift)
		queue_redraw()
		return


func _apply_stone_lift(progress: float) -> void:
	_lift_progress = clampf(progress, 0.0, 1.0)
	var lift := HEIGHT * _lift_progress
	# Una única traslación de la hoja de piedra y de su forma real.
	# La parte baja deja hueco de manera monótona, sin una fase invisible
	# ni un desplazamiento lateral que pueda aplastar al personaje.
	_roots.position.y = -lift
	_shape.position.y = -HEIGHT * 0.5 - lift


func _finish_stone_lift() -> void:
	if not is_open:
		return
	_apply_stone_lift(1.0)
	_shape.set_deferred("disabled", true)


func reset_closed() -> void:
	super.reset_closed()
	_apply_stone_lift(0.0)


func restore_state(stations: Array[StringName]) -> void:
	reset_closed()
	for station in definition.stations:
		if stations.has(station.mechanism_id):
			activated.append(station.mechanism_id)
	is_open = activated.size() == definition.stations.size()
	_apply_stone_lift(1.0 if is_open else 0.0)
	_shape.set_deferred("disabled", is_open)
	queue_redraw()


func _ruins_finish() -> bool:
	var stage := get_parent() as ForestStage
	return is_instance_valid(stage) and stage._authored_campaign \
		and stage.DEFINITION.world_id == "world_03" and stage.DEFINITION.level_number in [1,2,3]


func _draw_stone() -> void:
	if _ruins_finish():
		VIS.door_leaf(_roots,Rect2(-WIDTH*0.5,-HEIGHT,WIDTH,HEIGHT),0.0,0,false,72.0)
		return
	_roots.draw_rect(Rect2(-WIDTH * 0.5, -HEIGHT, WIDTH, HEIGHT), EDGE.darkened(0.30))
	for row in 20:
		var y := -HEIGHT + row * 64.0
		var seam := -17.0 if row % 2 == 0 else 8.0
		for side in 2:
			var x0 := -37.5 if side == 0 else seam + 1.0
			var x1 := seam - 1.0 if side == 0 else 36.0
			var face := _stone_face(x0, x1, y + 1.0, 62.0)
			ART.sandstone(_roots, face, Rect2(x0, y, x1 - x0, 64.0),
				0.04 + 0.18 * float((row + side * 2) % 4),
				Color("fff3dc"), Color("a18774"))
			_roots.draw_line(Vector2(x0 + 5.0, y + 4.0), Vector2(x1 - 3.0, y + 2.8),
				Color(0.99, 0.86, 0.63, 0.52), 1.7, true)
	ART.prop(_roots, ART.LOCK, Vector2(0, -72), 58)
	var beam := _stone_face(-45.0, 45.0, -28.0, 21.0)
	ART.sandstone(_roots, beam, Rect2(-45, -28, 90, 21), 0.28, Color.WHITE, Color("b18b67"))


func _stone_face(left: float, right: float, top: float, depth: float) -> PackedVector2Array:
	var chip := minf(4.0, (right - left) * 0.1)
	return PackedVector2Array([Vector2(left + chip, top), Vector2(right - chip, top + 1.0),
		Vector2(right, top + chip), Vector2(right - 1.0, top + depth - chip),
		Vector2(right - chip * 2.0, top + depth), Vector2(left + chip, top + depth - 1.0),
		Vector2(left, top + depth - chip), Vector2(left, top + chip)])


func _draw() -> void:
	# Los canales laterales, anclados al suelo, enmarcan el hueco abierto.
	for side: float in [-1.0, 1.0]:
		var x := side * 48.0
		var stave := _stone_face(x - 7.0, x + 7.0, -252.0, 252.0)
		ART.sandstone(self, stave, Rect2(x - 7, -252, 14, 252), 0.66,
			Color("e3cbad"), Color("a88461"))
		for y in [-190.0, -112.0, -38.0]:
			ART.slab(self, Rect2(x - 8.5, y, 17.0, 8), ART.BRONZE, Color("c29f78"))
	# El receptor está engastado en el canal izquierdo, no flotando sobre
	# el hueco; conserva un destino visible para el rayo al alzarse la piedra.
	ART.sandstone(self, _stone_face(-58, 58, -259, 17), Rect2(-58, -259, 116, 17), 0.45,
		Color("fff2d6"), Color("ad8760"))
	var glow := SUN if not activated.is_empty() else Color("af8056")
	if _ruins_finish():
		VIS.receiver(self,SOCKET,0,not activated.is_empty(),float(activated.size())/maxf(1.0,definition.stations.size()))
	else:
		ART.prop(self, ART.SCARAB, SOCKET, 59, Color.WHITE if not activated.is_empty() else glow)
	if is_open and not _ruins_finish():
		return
	var stage := get_parent() as ForestStage
	var gate_index := stage.DEFINITION.root_gates.find(definition) if is_instance_valid(stage) else 0
	for i in definition.stations.size():
		var marker := Vector2(-13.0 + 26.0 * i, -109.0)
		if definition.stations.size() == 1:
			marker.x = 0.0
		var color := SUN if activated.has(definition.stations[i].mechanism_id) else EDGE
		if _ruins_finish():
			VIS._draw_symbol(self, marker, (maxi(0, gate_index) + i) % 3, 7.5, activated.has(definition.stations[i].mechanism_id))
		else:
			ART.rivet(self, marker, 4.5, color)
