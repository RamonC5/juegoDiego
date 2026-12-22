extends "res://tools/tests/test_swamp_navigation.gd"
## La cota visible debe cruzar el casco real en ambos extremos y centro,
## durante la aceleración, el retorno, la elección de vías y la compuerta.
## Reusa el recorrido físico desde los mandos de navegación.

func _watch_line(crossing: RootSwamp, bounds: Array[float]) -> void:
	if not is_instance_valid(hero) or not crossing.raft.carries(hero):
		return
	var raft := crossing.raft
	# Durante un único tick de reaparición Godot conserva el collider
	# anterior como suelo, aunque Diego ya esté lejos en el farol. No es
	# una maniobra sobre el tronco; exige también pies sobre el cuerpo.
	var feet := raft.to_local(hero.global_position)
	if absf(feet.x) > raft.definition.width * 0.5 + 12.0 or absf(feet.y) > 10.0:
		return
	for fraction in [-0.35, 0.0, 0.35]:
		var deck := raft.transform * Vector2(raft.definition.width * fraction, 0.0)
		var water := crossing.water_surface_at(deck.x) - deck.y
		bounds[0] = minf(bounds[0], water)
		bounds[1] = maxf(bounds[1], water)
		bounds[2] += 1.0


func _line_result(crossing: RootSwamp, bounds: Array[float]) -> void:
	print("LÍNEA DE AGUA %s: %.1f..%.1f px bajo cubierta, %d muestras" %
		[crossing.raft.definition.platform_id, bounds[0], bounds[1], int(bounds[2])])
	check(bounds[2] >= 100 and bounds[0] >= 3.0 and bounds[1] <= 35.0,
		"el agua corta el casco físico en las maniobras, sin cubrir la cubierta ni quedar debajo del casco")


func _exercise(crossing: RootSwamp, number: int) -> void:
	var bounds: Array[float] = [INF, -INF, 0.0]
	var observer := _watch_line.bind(crossing, bounds)
	physics_frame.connect(observer)
	await super._exercise(crossing, number)
	physics_frame.disconnect(observer)
	_line_result(crossing, bounds)


func _exercise_sluice(crossing: RootSwamp) -> void:
	var bounds: Array[float] = [INF, -INF, 0.0]
	var observer := _watch_line.bind(crossing, bounds)
	physics_frame.connect(observer)
	await super._exercise_sluice(crossing)
	physics_frame.disconnect(observer)
	_line_result(crossing, bounds)
