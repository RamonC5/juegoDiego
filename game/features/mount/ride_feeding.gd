extends Node2D
## Ataque fugaz de la montura de Bosque 1-2. Enteramente local al intento.
## El controlador llama a try_eat/tick en física y a cancel al desmontar.

signal swallowed(count: int, tier: int)

const LEVEL := "world_01_level_02"
const TERRAIN_MASK := 1
const LATCH_FRUIT := preload("res://game/features/levels/biomes/forest_latch_fruit.gd")
const REACH := 176.0
const AIM_HEIGHT := 62.0
const AIM_BELOW := 94.0
const EXTEND := 0.11
const RETRACT := 0.17
const SWALLOW := 0.28
const COOLDOWN := 0.48
const DUCK_SECONDS := 0.085
const LEAN_FORWARD := 8.0
const DISC_EDGE := 39.0
const BELLY_SCALES := [1.0, 1.055, 1.12, 1.165, 1.21, 1.25]

## La montura de Bosque 1-2 usa el mismo descenso para la malla, el
## asiento y el origen de la lengua. El cuerpo físico no se modifica.
var crouch_drop := 0.0
var eaten_count: int = 0
var belly_tier: int = 0
## Aplicar solo al dibujo de la barriga, nunca al cuerpo físico ni al personaje completo.
var belly_scale: float = 1.0
var _hero: DiegoPlayer
var _facing := 1.0
var _mouth := Vector2.ZERO
var _standing_mouth := Vector2.ZERO
var _tip := Vector2.ZERO
var _cooldown := 0.0
var _elapsed := -1.0
var _chew := 0.0
var _retract_offset := Vector2.ZERO
var _target: Node2D
var _has_aimed := false


func _ready() -> void:
	z_index = 4


## true consume esta pulsación: un ataque fallido también tiene animación y pausa.
func try_eat(hero: DiegoPlayer, mouth: Vector2, facing: float) -> bool:
	if _cooldown > 0.0 or not is_inside_tree() or not mouth.is_finite() or is_zero_approx(facing):
		return false
	if _stage_for(hero) == null:
		return false
	_hero = hero
	_facing = signf(facing)
	_standing_mouth = mouth
	_mouth = mouth
	_tip = mouth
	_elapsed = 0.0
	_cooldown = COOLDOWN
	_has_aimed = false
	return true


func attack_crouch() -> float:
	if _elapsed < 0.0 or crouch_drop <= 0.0:
		return 0.0
	var windup := smoothstep(0.0, DUCK_SECONDS, _elapsed)
	var rise := smoothstep(DUCK_SECONDS + EXTEND + RETRACT * 0.45,
		DUCK_SECONDS + EXTEND + RETRACT, _elapsed)
	return windup * (1.0 - rise)


func crouch_forward() -> float:
	return LEAN_FORWARD * attack_crouch()


func tick(delta: float, mouth: Vector2) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	belly_scale = lerpf(belly_scale, BELLY_SCALES[mini(eaten_count, BELLY_SCALES.size() - 1)], 1.0 - exp(-12.0 * delta))
	var was_chewing := _chew > 0.0
	_chew = maxf(0.0, _chew - delta)
	if mouth.is_finite():
		_standing_mouth = mouth
	_mouth = _standing_mouth
	if _elapsed < 0.0:
		if was_chewing:
			queue_redraw()
		return
	if not is_instance_valid(_hero):
		cancel()
		return
	var stage := _stage_for(_hero)
	if stage == null:
		cancel()
		return
	var windup := DUCK_SECONDS if crouch_drop > 0.0 else 0.0
	var previous := maxf(_elapsed - windup, 0.0)
	_elapsed += delta
	var lowered := attack_crouch()
	_mouth += Vector2(_facing * LEAN_FORWARD, crouch_drop) * lowered
	if _elapsed < windup:
		_tip = _mouth
		queue_redraw()
		return
	if not _mouth_reachable():
		cancel()
		return
	var tongue_time := _elapsed - windup
	if not _has_aimed:
		_target = _find_target(stage)
		_has_aimed = true
	if previous < EXTEND:
		var contact := _aim_point(_target) if is_instance_valid(_target) else Vector2.INF
		var end := contact if contact.is_finite() else _mouth + Vector2(_facing * REACH, 0.0)
		var u := minf(1.0, tongue_time / EXTEND)
		_tip = _clip_terrain(_mouth, _mouth.lerp(end, 1.0 - (1.0 - u) * (1.0 - u)))
		if tongue_time >= EXTEND:
			if contact.is_finite() and _tip.distance_squared_to(contact) < 1.0:
				if _target is ForestThrowTarget:
					_target.receive_tongue_hit(_tip)
				elif _target is LATCH_FRUIT:
					_target.receive_tongue_hit(_tip)
				elif _target is ForestEnemy and _target.defeat_by_mount(_mouth):
					eaten_count += 1
					belly_tier = 2 if eaten_count >= 5 else (1 if eaten_count >= 2 else 0)
					_chew = SWALLOW
					swallowed.emit(eaten_count, belly_tier)
			_retract_offset = _tip - _mouth
			_target = null
	else:
		var u := clampf((tongue_time - EXTEND) / RETRACT, 0.0, 1.0)
		_tip = _clip_terrain(_mouth, _mouth + _retract_offset * (1.0 - u) * (1.0 - u))
		if u >= 1.0:
			_elapsed = -1.0
			_hero = null
	queue_redraw()


## Desmontar interrumpe el gesto sin rescatar enemigos ya derrotados ni quitar peso.
func cancel() -> void:
	_hero = null
	_target = null
	_elapsed = -1.0
	_chew = 0.0
	_tip = _mouth
	queue_redraw()


## Reaparición/reinicio: sin crecimiento ni recuento en el guardado.
func reset() -> void:
	cancel()
	_cooldown = 0.0
	eaten_count = 0
	belly_tier = 0
	belly_scale = 1.0


func _stage_for(hero: DiegoPlayer) -> ForestStage:
	if not is_instance_valid(hero) or not hero.is_inside_tree() or hero.dead or hero.celebrating:
		return null
	var stage := hero.get_parent() as ForestStage
	if stage == null or stage.player != hero or stage.completed or stage.DEFINITION.level_id != LEVEL:
		return null
	if stage.get_world_2d() != get_world_2d():
		return null
	return stage


func _find_target(stage: ForestStage) -> Node2D:
	var best: Node2D
	var distance := INF
	# Solo la fauna normal y dianas registradas en esta aventura. La lengua
	# golpea una cosa por vez: un malvado delante aún intercepta el ataque.
	for enemy: ForestEnemy in stage.enemies:
		if not is_instance_valid(enemy):
			continue
		var point := _aim_point(enemy)
		if point.is_finite() and point.distance_squared_to(_mouth) < distance:
			distance = point.distance_squared_to(_mouth)
			best = enemy
	for target: ForestThrowTarget in stage.throw_targets:
		if not is_instance_valid(target):
			continue
		var point := _aim_point(target)
		if point.is_finite() and point.distance_squared_to(_mouth) < distance:
			distance = point.distance_squared_to(_mouth)
			best = target
	var fruit: Node2D = stage.get_meta(&"ramon_high_fruit", null)
	if is_instance_valid(fruit):
		var point := _aim_point(fruit)
		if point.is_finite() and point.distance_squared_to(_mouth) < distance:
			best = fruit
	return best


func _aim_point(target: Node2D) -> Vector2:
	if not is_instance_valid(target) or target.is_queued_for_deletion() or not target.is_inside_tree():
		return Vector2.INF
	if target is ForestEnemy:
		var point: Vector2 = target.mount_target_point()
		if target.active and absf(target.global_position.x - _mouth.x) <= REACH \
				and _can_touch(point, AIM_HEIGHT + crouch_drop * attack_crouch()):
			return point
	elif target is LATCH_FRUIT and target.active:
		# El fruto es pequeño y cuelga alto: apuntar hacia arriba, no
		# aplicar el radio generoso de las dianas de cristal.
		var fruit_center := target.global_position
		var fruit_edge := fruit_center.move_toward(_mouth, 13.0)
		if _can_touch(fruit_edge, 133.0):
			return fruit_edge
	elif target is ForestThrowTarget and target.active:
		# La diana grande admite contacto en el círculo visible. No hay
		# que acertar a un único píxel central ni se alarga la lengua.
		var center := target.global_position
		var distance := _mouth.distance_to(center)
		if (center.x - _mouth.x) * _facing < 0.0 or distance > REACH + DISC_EDGE:
			return Vector2.INF
		var edge := center.move_toward(_mouth, minf(DISC_EDGE, maxf(0.0, distance - 8.0)))
		if _can_touch(edge, 134.0):
			return edge
		if _can_touch(center, 134.0):
			return center
	return Vector2.INF


func _can_touch(point: Vector2, height: float) -> bool:
	var offset := point - _mouth
	return offset.x * _facing >= 4.0 and offset.y >= -height and offset.y <= AIM_BELOW \
		and offset.length_squared() <= REACH * REACH and _terrain_hit(_mouth, point).is_empty()


func _mouth_reachable() -> bool:
	# El sprite puede sobresalir del cuerpo. No lanzar desde el lado opuesto
	# de una pared aunque el ancla gráfica de la boca haya llegado allí.
	var rider_center := _hero.body_collision.global_position
	return (_mouth.x - rider_center.x) * _facing >= -4.0 \
		and rider_center.distance_squared_to(_mouth) <= 210.0 * 210.0 and _terrain_hit(rider_center, _mouth).is_empty()


func _terrain_hit(from: Vector2, to: Vector2) -> Dictionary:
	if from.is_equal_approx(to):
		return {}
	var ray := PhysicsRayQueryParameters2D.create(from, to, TERRAIN_MASK)
	ray.hit_from_inside = true
	return get_world_2d().direct_space_state.intersect_ray(ray)


func _clip_terrain(from: Vector2, to: Vector2) -> Vector2:
	var hit := _terrain_hit(from, to)
	if hit.is_empty():
		return to
	var point: Vector2 = hit.position
	# Retraer el borde del trazo del obstáculo, no solo el centro del rayo.
	return point.move_toward(from, 5.0)


func _draw() -> void:
	if _elapsed >= 0.0 and _mouth.distance_squared_to(_tip) > 4.0:
		var a := to_local(_mouth)
		var b := to_local(_tip)
		draw_line(a, b, Color("7e375d"), 8.0, true)
		draw_line(a, b, Color("ff909d"), 5.0, true)
		draw_circle(b, 4.0, Color("ffbfaf"), true, -1.0, true)
	if _chew > 0.0:
		var u := 1.0 - _chew / SWALLOW
		var a := to_local(_mouth)
		var gold := Color(1.0, 0.85, 0.49, 1.0 - u)
		for i in 3:
			var angle := -2.35 + i * 0.82
			var at := a + Vector2.from_angle(angle) * (10.0 + u * 22.0)
			draw_circle(at, 2.8 - 1.2 * u, gold, true, -1.0, true)
