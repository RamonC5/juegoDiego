class_name ForestRootGate
extends StaticBody2D
## Raíces verticales: abrir físicamente el paso comunica su estado, sin rótulos ni iconos.

const FINISH := preload("res://game/features/levels/biomes/forest_mechanism_finish.gd")
const FOREST_GATE_HEIGHT := 1280.0
const RETRACT_SECONDS := 0.45
const RELEASE_SECONDS := 0.18
const LIFT_DELAY := 0.075

var definition: ForestRootGateDefinition
var activated: Array[StringName] = []
var is_open: bool = false
var _shape: CollisionShape2D
var _roots: Node2D
var _opening_tween: Tween
var _forest_finish := false
var _lift_progress := 0.0
var _barrier_height := FOREST_GATE_HEIGHT
var _latch_progress := PackedFloat32Array()
var _latch_tweens: Array[Tween] = []


func _ready() -> void:
	position = definition.position
	_forest_finish = FINISH.forest_stage_of(self) != null
	collision_layer = 1
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(76, 1280)
	_shape.shape = rectangle
	_shape.position = Vector2(0, -640)
	add_child(_shape)
	_roots = Node2D.new()
	if _forest_finish:
		# Los amarres del suelo se dibujan delante de la raíz, no como
		# iconos suspendidos. La raíz tiene su propia traslación visible.
		_roots.show_behind_parent = true
		_latch_progress.resize(definition.stations.size())
		_latch_tweens.resize(definition.stations.size())
	add_child(_roots)
	var texture: Texture2D = RootBridge.TEXTURE
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = Rect2(texture.get_size() * Vector2(0.007, 0.26), texture.get_size() * Vector2(0.987, 0.52))
	if _forest_finish:
		# La antigua tira sola parecía una liana de fondo. Dos raíces
		# entrelazadas, un núcleo continuo y diagonales hacen visible
		# una barrera maciza. Una única superficie de dibujo mueve
		# conjuntamente la ilustración, sin diez nodos adicionales.
		_roots.draw.connect(_draw_forest_body)
	else:
		for index in 4:
			var sprite := Sprite2D.new()
			sprite.texture = atlas
			sprite.scale = Vector2(350.0 / atlas.get_width(), 90.0 / atlas.get_height())
			sprite.rotation = PI / 2.0
			sprite.position = Vector2(0, -160.0 - index * 320.0)
			_roots.add_child(sprite)
	queue_redraw()


func activate_station(id: StringName) -> void:
	if activated.has(id):
		return
	for station in definition.stations:
		if station.mechanism_id == id:
			activated.append(id)
			if _forest_finish:
				_release_binding(definition.stations.find(station))
			if activated.size() == definition.stations.size():
				is_open = true
				if _forest_finish:
					# La madera se retrae hacia arriba: no se atraviesa
					# antes de que el hueco tenga la altura del personaje.
					_opening_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
					# La fibra suelta y retrocede antes de que la raíz
					# suba. El gesto completo no se alarga respecto a
					# los 0,45 segundos originales de desaparición.
					_opening_tween.tween_interval(LIFT_DELAY)
					_opening_tween.tween_method(_apply_lift, 0.0, 1.0, RETRACT_SECONDS - LIFT_DELAY)
					_opening_tween.tween_callback(_finish_lift)
				else:
					_shape.set_deferred("disabled", true)
					_opening_tween = create_tween()
					_opening_tween.tween_property(_roots, "scale:x", 0.12, 0.45)
					_opening_tween.parallel().tween_property(_roots, "modulate:a", 0.0, 0.45)
			queue_redraw()
			return



func reset_closed() -> void:
	# Anula la desaparición en curso, restaura el bloqueo y las dos estaciones.
	if _opening_tween != null and _opening_tween.is_running():
		_opening_tween.kill()
	_opening_tween = null
	activated.clear()
	is_open = false
	_shape.set_deferred("disabled", false)
	_roots.scale = Vector2.ONE
	_roots.modulate = Color.WHITE
	if _forest_finish:
		for i in _latch_tweens.size():
			if _latch_tweens[i] != null and _latch_tweens[i].is_running():
				_latch_tweens[i].kill()
			_latch_tweens[i] = null
			_latch_progress[i] = 0.0
		_apply_lift(0.0)
	queue_redraw()


func restore_state(stations: Array[StringName]) -> void:
	# Restaurar dibujo, marcas y bloqueo físico juntos, sin animación ni señales nuevas.
	reset_closed()
	for station in definition.stations:
		if stations.has(station.mechanism_id):
			activated.append(station.mechanism_id)
			if _forest_finish:
				_latch_progress[definition.stations.find(station)] = 1.0
	is_open = activated.size() == definition.stations.size()
	_shape.set_deferred("disabled", is_open)
	if is_open:
		if _forest_finish:
			_apply_lift(1.0)
		else:
			_roots.scale.x = 0.12
			_roots.modulate.a = 0.0
	queue_redraw()


func _apply_lift(progress: float) -> void:
	_lift_progress = progress
	var lift := _barrier_height * smoothstep(0.0, 1.0, progress)
	# Solo se retira la parte que deja de verse. No se mueve el muro
	# lateralmente ni se introduce un cuerpo que pueda aplastar a Diego.
	# La altura que queda visible coincide con la del obstáculo real.
	var shape := _shape.shape as RectangleShape2D
	shape.size.y = maxf(1.0, _barrier_height - lift)
	if _barrier_height <= 192.0:
		# La raíz baja se hunde en tierra. Si solo la levantáramos su
		# propia altura quedaría una silueta flotante, engañosa, en medio
		# de la liana alta. La parte bajo el suelo deja de dibujarse.
		_roots.position.y = lift
		_shape.position.y = -shape.size.y * 0.5
		_roots.queue_redraw()
	else:
		_roots.position.y = -lift
		_shape.position.y = -_barrier_height + shape.size.y * 0.5


func set_barrier_height(height: float) -> void:
	# Los pasos bajos de 1-3 se pueden sobrevolar SIN romper la diana.
	# Su altura de autoría debe sobrevivir a la apertura y a rearmarse
	# en un farol; no volver a convertirlos en una pared de 1280 píxeles.
	if not _forest_finish or not is_instance_valid(_shape):
		return
	_barrier_height = clampf(height, 1.0, FOREST_GATE_HEIGHT)
	_apply_lift(_lift_progress)
	_roots.queue_redraw()


func _finish_lift() -> void:
	if not is_open:
		return
	_apply_lift(1.0)
	_shape.set_deferred("disabled", true)


func _release_binding(index: int) -> void:
	if FINISH.reduced_motion(self):
		_apply_binding(1.0, index)
		return
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_latch_tweens[index] = tween
	tween.tween_method(_apply_binding.bind(index), 0.0, 1.0, RELEASE_SECONDS)


func _apply_binding(progress: float, index: int) -> void:
	_latch_progress[index] = progress
	queue_redraw()


func _draw_forest_body() -> void:
	var texture: Texture2D = RootBridge.TEXTURE
	var source := Rect2(texture.get_size() * Vector2(0.007, 0.26), texture.get_size() * Vector2(0.987, 0.52))
	# Cota del suelo en el espacio de la raíz que se está hundiendo. En
	# las altas se mantiene la ilustración completa, que sube unida.
	var soil := -_roots.position.y if _barrier_height <= 192.0 else INF
	# El núcleo de madera se pinta primero: evita una escalera con huecos
	# de cielo dentro de lo que en realidad es un sólido continuo.
	var rows := maxi(1, ceili(_barrier_height / 320.0))
	var cell_height := _barrier_height / float(rows)
	for side in [0.0, -1.0, 1.0]:
		var width := 79.0 if side == 0.0 else 65.0
		var rotation := PI / 2.0 * (-1.0 if side < 0.0 else 1.0)
		var tint := Color("a39c70") if side == 0.0 else (Color("c9b993") if side > 0 else Color.WHITE)
		for index in rows:
			var top := -float(index + 1) * cell_height
			var foot := -float(index) * cell_height
			if index < rows - 1:
				top -= 14.0
			if index > 0:
				foot += 14.0
			var full_length := foot - top
			var clipped_foot := minf(foot, soil)
			var length := clipped_foot - top
			if length <= 0.05:
				continue
			var crop := source
			crop.size.x *= length / full_length
			if rotation < 0.0:
				crop.position.x += source.size.x - crop.size.x
			_roots.draw_set_transform(Vector2(side * 18.0, (top + clipped_foot) * 0.5), rotation)
			_roots.draw_texture_rect_region(texture, Rect2(-length * 0.5, -width * 0.5, length, width), crop, tint)
	for index in 2:
		var scale_x := -1.0 if index == 0 else 1.0
		var depth := 98.0 * FINISH.BRACE.get_height() / FINISH.BRACE.get_width()
		if 38.0 + float(index) * 70.0 + depth * 0.5 > _barrier_height:
			continue
		var center_y := -38.0 - float(index) * 70.0
		var top := center_y - depth * 0.5
		var visible := minf(center_y + depth * 0.5, soil) - top
		if visible <= 0.05:
			continue
		_roots.draw_set_transform(Vector2(0, center_y), 0.0, Vector2(scale_x, 1.0))
		var crop := Rect2(Vector2.ZERO, Vector2(FINISH.BRACE.get_width(), FINISH.BRACE.get_height() * visible / depth))
		_roots.draw_texture_rect_region(FINISH.BRACE, Rect2(-49.0, -depth * 0.5, 98.0, visible), crop, Color("d2c19a"))
	_roots.draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	if not _forest_finish:
		return
	# Cada marca suelta un amarre distinto y deja su cabo junto al tocón.
	# El mismo dibujo sirve sin luz/color y no exige otra acción.
	for i in definition.stations.size():
		var side := -1.0 if i == 0 else 1.0
		var anchor := Vector2(side * 63.0, -4.0)
		draw_set_transform(anchor, 0.0, Vector2(-side, 1.0))
		FINISH.stamp(self, FINISH.BRACE, Vector2(-25.0, -38.0), 60.0, Color("d7c49b"))
		draw_set_transform(Vector2.ZERO)
		var phase := _latch_progress[i]
		# La tensión tira primero hacia el lado; luego cae el nudo
		# hasta el tocón, con una única sacudida pequeña y sin flashes.
		var attached := Vector2(side * 31.0, -87.0 - float(i) * 31.0)
		var dropped := Vector2(side * 89.0, -5.0)
		var end := attached.lerp(dropped, ease(phase, 0.64))
		end.x += side * sin(phase * PI) * 13.0
		var taut := (anchor + attached) * 0.5 + Vector2(0, 5.0)
		var slack := anchor + Vector2(side * 7.0, 10.0)
		var bend := taut.lerp(slack, phase)
		FINISH.woven_tether(self, anchor, bend, end, 27.0, Color("dec396"), true)
		FINISH.stamp(self, FINISH.KNOT, end - Vector2(21.0, 20.0), 42.0, Color("efe0b3"))
