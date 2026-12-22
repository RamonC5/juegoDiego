class_name ForestThrowTarget
extends StaticBody2D
## Rotura tipo cristal: celdas irregulares de Voronoi, destello y caída.
## Las piezas conservan el PNG, no tienen colisión y no afectan a la lógica del puente.

signal activated(mechanism_id: StringName)

const TEXTURE: Texture2D = preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/throw_target_v001.png")
const BREAK_SECONDS: float = 0.72
const SHARD_COUNT: int = 19
const HIT_RADIUS := 58.0
const FINISH := preload("res://game/features/levels/biomes/forest_mechanism_finish.gd")
const EFFECTS := preload("res://game/core/components/painted_fx.gd")
const SHARD_SHADER := preload("res://game/features/levels/mechanisms/forest_shard.gdshader")

var definition: RootBridgeDefinition
var active: bool = true
var _sprite: Sprite2D
var show_connection: bool = true
var _fragments: Node2D
var _break_tween: Tween
var _forest_finish := false
var _impact_at := Vector2.ZERO
var _impact_direction := Vector2.ZERO
var _impact_power := 0.0
var _support_offset := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	var stage := FINISH.forest_stage_of(self)
	_forest_finish = stage != null
	position = definition.target_position
	if _forest_finish:
		_find_support(stage)
	collision_layer = 64
	collision_mask = 8
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = HIT_RADIUS
	shape.shape = circle
	add_child(shape)
	_sprite = Sprite2D.new()
	_sprite.texture = TEXTURE
	_sprite.scale = Vector2.ONE * 136.0 / maxf(TEXTURE.get_width(), TEXTURE.get_height())
	var material := ShaderMaterial.new()
	material.shader = preload("res://game/features/player/sprite_alpha.gdshader")
	_sprite.material = material
	add_child(_sprite)


func receive_thrown_hit(object: ThrowableObject) -> void:
	if not active or not is_instance_valid(object) or not object.can_cause_thrown_damage():
		return
	if _forest_finish:
		# El barrido ya ha tocado el círculo; la piña está fuera de su
		# superficie, así que proyectamos el origen al borde del disco.
		_impact_at = to_local(object.global_position).limit_length(HIT_RADIUS - 3.0)
		_impact_direction = object.velocity.normalized()
		_impact_power = clampf(object.velocity.length() / 760.0, 0.25, 1.0)
	_activate()


## Usa el mismo impacto, los mismos fragmentos y la misma señal que un
## objeto arrojado. El controlador de la lengua resuelve alcance y terreno.
func receive_tongue_hit(contact: Vector2) -> bool:
	if not active or not contact.is_finite() or not is_instance_valid(definition) \
			or global_position.distance_squared_to(contact) > HIT_RADIUS * HIT_RADIUS:
		return false
	if _forest_finish:
		_impact_at = to_local(contact)
		_impact_direction = -_impact_at.normalized()
		_impact_power = 0.42
	_activate()
	return true


func _activate() -> void:
	break_apart()
	activated.emit(definition.mechanism_id)


func break_apart() -> void:
	if not active:
		return
	active = false
	set_deferred("collision_layer", 0)
	_sprite.hide()
	_clear_fragments()
	_fragments = Node2D.new()
	_fragments.name = "CrystalShards"
	add_child(_fragments)
	var rng := RandomNumberGenerator.new()
	# Semilla propia: geometría repetible en pruebas, sin tocar el RNG del juego.
	rng.seed = 1927 + int(absf(position.x) * 13.0) + int(absf(position.y) * 29.0)
	var source_size: Vector2 = TEXTURE.get_size()
	var seeds: PackedVector2Array = _shard_seeds(rng, source_size)
	_break_tween = create_tween().set_parallel(true)
	var gentle := _forest_finish and FINISH.reduced_motion(self)
	var shard_material := _sprite.material
	if _forest_finish:
		var painted := ShaderMaterial.new()
		painted.shader = SHARD_SHADER
		shard_material = painted
	for index in seeds.size():
		var polygon: PackedVector2Array = _shard_cell(seeds, index, source_size)
		if polygon.size() < 3:
			continue
		var center := Vector2.ZERO
		for vertex in polygon:
			center += vertex
		center /= float(polygon.size())
		var shard := Polygon2D.new()
		shard.name = "Shard_%02d" % index
		var local_vertices := PackedVector2Array()
		var uv := PackedVector2Array()
		for vertex in polygon:
			local_vertices.append(vertex - center)
			uv.append(vertex + source_size * 0.5)
		shard.polygon = local_vertices
		shard.uv = uv
		shard.texture = TEXTURE
		shard.material = shard_material
		shard.modulate = Color(0.89, 0.96, 1.0)
		if _forest_finish:
			# Las vetas amarillas y la corteza siguen siendo las del raster;
			# el cristal roto no dibuja contornos sobre el alfa transparente.
			var light := lerpf(0.93, 1.08, float(index % 5) / 4.0)
			shard.modulate = Color(light, light, light * 0.98)
		shard.scale = _sprite.scale
		shard.position = center * _sprite.scale
		_fragments.add_child(shard)
		# Arista brillante y fina que acompaña al vidrio durante el giro.
		if not _forest_finish:
			var edge := Line2D.new()
			edge.points = local_vertices
			edge.closed = true
			edge.width = 1.4 / maxf(_sprite.scale.x, 0.001)
			edge.default_color = Color(0.81, 0.96, 1.0, 0.52)
			shard.add_child(edge)
		var radial := center / maxf(source_size.x, source_size.y)
		if _forest_finish:
			radial -= _impact_at / 136.0
		var outward: Vector2 = (radial + Vector2(rng.randf_range(-0.18, 0.18), rng.randf_range(-0.18, 0.18))).normalized()
		if outward.length_squared() < 0.01:
			outward = Vector2.from_angle(rng.randf_range(0.0, TAU))
		var force: float = rng.randf_range(28.0, 94.0)
		var burst: Vector2 = shard.position + outward * force + Vector2(rng.randf_range(-18.0, 18.0), rng.randf_range(-37.0, -13.0))
		var landed: Vector2 = burst + Vector2(rng.randf_range(-37.0, 37.0), rng.randf_range(74.0, 158.0))
		if _forest_finish:
			var push := _impact_direction * (16.0 + 34.0 * _impact_power)
			burst = shard.position + outward * force * 0.58 + push \
				+ Vector2(0.0, -9.0 - 13.0 * _impact_power)
			landed = burst + push * 0.26 + Vector2(outward.x * 17.0, 70.0 + float(index % 5) * 11.0)
			if gentle:
				burst = shard.position.lerp(burst, 0.24)
				landed = burst + Vector2(outward.x * 3.0, 18.0)
		_break_tween.tween_property(shard, "position", burst, 0.19).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_break_tween.tween_property(shard, "position", landed, BREAK_SECONDS - 0.19).set_delay(0.19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		var spin := rng.randf_range(-2.6, 2.6)
		_break_tween.tween_property(shard, "rotation", spin * (0.18 if gentle else 1.0), BREAK_SECONDS)
		_break_tween.tween_property(shard, "modulate:a", 0.0, 0.30).set_delay(BREAK_SECONDS - 0.30)
	# Una chispa fría muy breve subraya el punto de impacto.
	if _forest_finish:
		var flash := Sprite2D.new()
		var atlas := AtlasTexture.new()
		atlas.atlas = EFFECTS.ATLAS
		atlas.region = Rect2(1, 1, 158, 158)
		flash.name = "ImpactFlash"
		flash.texture = atlas
		flash.position = _impact_at
		flash.scale = Vector2.ONE * (32.0 / 158.0)
		flash.modulate.a = 0.0 if gentle else 0.78
		_fragments.add_child(flash)
		_break_tween.tween_property(flash, "scale", flash.scale * (1.0 if gentle else 1.35), 0.13)
		_break_tween.tween_property(flash, "modulate:a", 0.0, 0.16)
	else:
		var flash := Polygon2D.new()
		flash.name = "ImpactFlash"
		flash.polygon = PackedVector2Array([Vector2(0, -15), Vector2(5, -5), Vector2(18, 0), Vector2(5, 5), Vector2(0, 15), Vector2(-5, 5), Vector2(-18, 0), Vector2(-5, -5)])
		flash.color = Color(0.83, 0.97, 1.0, 0.94)
		_fragments.add_child(flash)
		_break_tween.tween_property(flash, "scale", Vector2(2.1, 2.1), 0.13).set_trans(Tween.TRANS_CUBIC)
		_break_tween.tween_property(flash, "modulate:a", 0.0, 0.16)
	_break_tween.chain().tween_callback(_clear_fragments)
	queue_redraw()


func _shard_seeds(rng: RandomNumberGenerator, size: Vector2) -> PackedVector2Array:
	# Centro, primer anillo descompensado y segundo anillo de longitudes distintas:
	# NO hay ocho sectores iguales ni corte radial repetido.
	var seeds := PackedVector2Array()
	for index in SHARD_COUNT:
		if index == 0:
			seeds.append(Vector2(rng.randf_range(-0.07, 0.07) * size.x, rng.randf_range(-0.07, 0.07) * size.y))
			continue
		var inner: bool = index < 7
		var ring_index: int = index - (1 if inner else 7)
		var count: int = 6 if inner else 12
		var direction: float = TAU * float(ring_index) / float(count) + rng.randf_range(-0.19, 0.19)
		var distance: float = rng.randf_range(0.13, 0.29) if inner else rng.randf_range(0.33, 0.43 if _forest_finish else 0.61)
		seeds.append(Vector2(cos(direction) * size.x, sin(direction) * size.y) * distance)
	return seeds


func _shard_cell(seeds: PackedVector2Array, index: int, size: Vector2) -> PackedVector2Array:
	# Recorte de Voronoi: cada fragmento es poligonal, irregular y sin huecos.
	var half: Vector2 = size * 0.5
	var cell := PackedVector2Array([Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y)])
	for other in seeds.size():
		if other == index:
			continue
		var normal: Vector2 = seeds[other] - seeds[index]
		var limit: float = (seeds[other].length_squared() - seeds[index].length_squared()) * 0.5
		cell = _clip_half_plane(cell, normal, limit)
		if cell.size() < 3:
			break
	return cell


func _clip_half_plane(polygon: PackedVector2Array, normal: Vector2, limit: float) -> PackedVector2Array:
	var clipped := PackedVector2Array()
	if polygon.is_empty():
		return clipped
	var previous: Vector2 = polygon[polygon.size() - 1]
	var previous_distance: float = previous.dot(normal) - limit
	for current in polygon:
		var current_distance: float = current.dot(normal) - limit
		if (previous_distance <= 0.0) != (current_distance <= 0.0):
			var fraction: float = previous_distance / (previous_distance - current_distance)
			clipped.append(previous.lerp(current, clampf(fraction, 0.0, 1.0)))
		if current_distance <= 0.0:
			clipped.append(current)
		previous = current
		previous_distance = current_distance
	return clipped


func restore_activated() -> void:
	# Herramientas de captura: representar una diana ya resuelta sin animación.
	_clear_fragments()
	active = false
	set_deferred("collision_layer", 0)
	_sprite.hide()
	queue_redraw()


func reset_to_intact() -> void:
	_clear_fragments()
	active = true
	_impact_at = Vector2.ZERO
	_impact_direction = Vector2.ZERO
	_impact_power = 0.0
	set_deferred("collision_layer", 64)
	_sprite.show()
	queue_redraw()


func _clear_fragments() -> void:
	if _break_tween != null and _break_tween.is_running():
		_break_tween.kill()
	_break_tween = null
	if is_instance_valid(_fragments):
		remove_child(_fragments)
		_fragments.queue_free()
	_fragments = null


func _draw() -> void:
	# Poste y raíz pertenecen al escenario; no se añaden marcas ni insignias.
	if _forest_finish:
		if absf(_support_offset) > 4.0:
			# La diana del ensayo alto de 1-1 queda 70 px fuera de
			# la repisa. La ménsula oblicua nace del lateral REAL,
			# no dejamos un pequeño tocón que flote tras el impacto.
			var distance := absf(_support_offset)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(-signf(_support_offset), 1.0))
			FINISH.stamp(self, FINISH.BRACE, Vector2(-distance - 21.0, 24.0), distance + 36.0, Color("c4b995"))
			draw_set_transform(Vector2.ZERO)
		else:
			FINISH.stamp(self, FINISH.BRACE, Vector2(-33, 40), 58, Color("bfb78e"))
		if show_connection:
			var anchor: Vector2 = definition.bridge_rect.position - position + Vector2(14, 14)
			var from := Vector2(8, 63)
			var sag := (from + anchor) * 0.5 + Vector2(0, 10.0 if active else 27.0)
			FINISH.woven_tether(self, from, sag, anchor, 13.0, Color("dfd0a1"), true)
			FINISH.stamp(self, FINISH.KNOT, from - Vector2(11, 12), 22, Color("d3c59a"))
		return
	draw_line(Vector2(0, 54), Vector2(0, 72), Color("382b1c"), 13, true)
	if show_connection:
		var connection: Vector2 = definition.bridge_rect.position - position + Vector2(14, 13)
		draw_polyline(PackedVector2Array([Vector2(0, 65), Vector2(32, 76), connection]), Color("59482d"), 7, true)


func _find_support(stage: Node) -> void:
	# Las posiciones de la diana se conservan; solo se mide dónde acaba
	# la repisa de autoría. El amarre ilustrado no amplía su colisión.
	var data = stage.get("DEFINITION")
	var sections: Array[Rect2] = []
	sections.assign(data.ground_sections)
	sections.append_array(data.raised_platforms)
	var best := INF
	for rect in sections:
		if absf(rect.position.y - position.y - 70.0) > 8.0:
			continue
		var offset := clampf(position.x, rect.position.x, rect.end.x) - position.x
		if absf(offset) < best:
			best = absf(offset)
			_support_offset = offset
