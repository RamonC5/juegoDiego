extends RefCounted
## Consultas de trayectoria solo para ataques de Ruinas. No hay geometría
## visual inventada: muestras del mismo reloj físico y suelo real.


static func ballistic(actor: BiomeEnemy, origin: Vector2, launch: Vector2, gravity: float, ttl: float) -> PackedVector2Array:
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	var point := origin
	var speed := launch
	var path := PackedVector2Array([origin])
	for tick in ceili(ttl / dt):
		# Coincide con BiomeEnemy._advance_projectiles: primero gravedad,
		# luego posición y raycast al primer obstáculo.
		speed.y += gravity * dt
		var goal := point + speed * dt
		var end := actor._clip(point, goal)
		path.append(end)
		if not end.is_equal_approx(goal):
			break
		point = end
	return path


static func floor_at(actor: BiomeEnemy, at: Vector2) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(at - Vector2(0, 8), at + Vector2(0, 24), 1)
	ray.exclude = [actor.get_rid()]
	var floor_hit := actor.get_world_2d().direct_space_state.intersect_ray(ray)
	return not floor_hit.is_empty() and absf(float(floor_hit.position.y) - at.y) < 6.0 and float(floor_hit.normal.y) < -0.65


static func lane(actor: BiomeEnemy, start: Vector2, direction: float, distance: float, body_margin: float) -> Vector2:
	# La propia onda necesita apoyo, pero no el ancho de un cuerpo.
	# La rueda requiere espacio para el collider hasta el último pie.
	var chosen := start
	var h := actor._height * 0.53 if body_margin > 0 else 17.0
	var count := maxi(1, ceili(distance / 6.0))
	var bounds := actor._ground_bounds()
	for i in range(1, count + 1):
		var at := start + Vector2(direction * minf(distance, float(i) * 6.0), 0.0)
		if body_margin > 0.0 and (at.x < bounds.x or at.x > bounds.y):
			break
		if not actor._can_approach_sanctuary(at):
			break
		if not floor_at(actor, at + Vector2(direction * body_margin, 0.0)):
			break
		var from := chosen - Vector2(0.0, h)
		var to := at + Vector2(direction * body_margin, -h)
		if not actor._clear(from, to):
			break
		chosen = at
	return chosen
