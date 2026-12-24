extends "res://tools/tests/test_swamp_journey_routes.gd"
## Recorrido continuo de campaña eligiendo las nuevas raíces altas.
## Conserva el driver anterior para puentes, lianas, amarres de llave,
## marea, remanso/raudal, faroles, llaves y portones.

func _cross_gap(left: float, right: float, phase: int) -> bool:
	for fork: Dictionary in stage.get_meta(&"campaign_forks_v1", []):
		var span: Vector2 = fork.span
		if absf(span.x-left) > 1.0 or absf(span.y-right) > 1.0:
			continue
		if not await _navigate(fork.start.x):
			return false
		var decks: Array = fork.decks
		for i in decks.size():
			var rect: Rect2 = decks[i]
			if not await _land_on(rect.get_center().x, rect.position.y, rect.size.x*0.36, true):
				return false
			if not check(rides_floor(fork.bodies[i]), "%s raíz %d sostiene a Diego en ruta continua" % [fork.id,i+1]):
				return false
		return await _land_on(fork.merge.x, 600.0, 40.0) and await _navigate(fork.merge.x)
	return await super._cross_gap(left, right, phase)
