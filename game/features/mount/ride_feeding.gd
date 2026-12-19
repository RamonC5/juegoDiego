extends Node2D
## Ataque fugaz de la montura de Bosque 1-2. Enteramente local al intento.
## El controlador llama a try_eat/tick en física y a cancel al desmontar.

signal swallowed(count: int, tier: int)

const LEVEL := "world_01_level_02"
const TERRAIN_MASK := 1
const REACH := 176.0
const AIM_HEIGHT := 62.0
const AIM_BELOW := 94.0
const EXTEND := 0.11
const RETRACT := 0.17
const SWALLOW := 0.28
const COOLDOWN := 0.48
const DUCK_SECONDS := 0.085
const LEAN_FORWARD := 8.0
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
var _target: ForestEnemy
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
		var end := _mouth + Vector2(_facing * REACH, 0.0)
		var has_target := is_instance_valid(_target) and _can_target(_target)
		if has_target:
			end = _target.mount_target_point()
		var u := minf(1.0, tongue_time / EXTEND)
		_tip = _clip_terrain(_mouth, _mouth.lerp(end, 1.0 - (1.0 - u) * (1.0 - u)))
		if tongue_time >= EXTEND:
			if has_target and _tip.distance_squared_to(end) < 1.0 and _target.defeat_by_mount(_mouth):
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


func _find_target(stage: ForestStage) -> ForestEnemy:
	var best: ForestEnemy
	var distance := INF
	# Usar solo los cuerpos de fauna de esta etapa, nunca jefes o arrojadizos.
	# La lista refleja las instancias nuevas tras reaparecer en el farol.
	for enemy in stage.enemies:
		if not is_instance_valid(enemy) or not _can_target(enemy):
			continue
		var d := _mouth.distance_squared_to(enemy.mount_target_point())
		if d < distance:
			distance = d
			best = enemy
	return best


func _can_target(enemy: ForestEnemy) -> bool:
	if not enemy.active or enemy.is_queued_for_deletion() or not enemy.is_inside_tree():
		return false
	if absf(enemy.global_position.x - _mouth.x) > REACH:
		return false
	var point := enemy.mount_target_point()
	var offset := point - _mouth
	return offset.x * _facing >= 4.0 and offset.y >= -AIM_HEIGHT - crouch_drop * attack_crouch() and offset.y <= AIM_BELOW and offset.length_squared() <= REACH * REACH \
		and _terrain_hit(_mouth, point).is_empty()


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
