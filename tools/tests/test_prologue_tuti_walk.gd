extends SceneTree

const WALK := preload("res://game/features/story/prologue_tuti_walk.gd")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var actor := WALK.new()
	root.add_child(actor)
	var distance := actor.stride_distance()
	_check(distance > 70.0 and distance < 140.0, "la zancada queda a escala de Tuti")
	var beats: Array[int] = []
	for index in 6:
		actor.update_walk(distance * (float(index) + 0.1) / 6.0, true, true)
		beats.append(actor.beat_index)
		var swing := 1 - actor.planted_foot
		_check(is_zero_approx(actor.foot_offsets[actor.planted_foot].y)
			and actor.foot_offsets[swing].y < 0.0, "un pie apoya y el otro avanza")
	_check(beats == [0, 1, 2, 3, 4, 5], "alternancia de seis fases")
	for direction in [true, false]:
		var sign := 1.0 if direction else -1.0
		for fraction in [0.07, 0.74]:
			var first := distance * float(fraction)
			actor.update_walk(first, true, direction, 0.18)
			var planted := actor.planted_foot
			var initial := actor.foot_offsets[planted]
			var advance := 3.0
			actor.update_walk(first + advance, true, direction, 0.18)
			var next := actor.foot_offsets[planted]
			_check(absf(sign * (advance + next.x - initial.x)) < 0.005
				and absf(sign * advance * 0.18 + next.y - initial.y) < 0.005,
				"suela plantada en el mismo sitio mundial sobre la pendiente")
	actor.update_walk(distance * 0.07, true, false, 0.0, true, true)
	var rear := actor.planted_foot
	var backwards_before := actor.foot_offsets[rear].x
	actor.update_walk(distance * 0.07 + 3.0, true, false, 0.0, true, true)
	_check(absf(actor.foot_offsets[rear].x - backwards_before - 3.0) < 0.005,
		"el pie sigue fijo cuando Tuti retrocede mirando a Diego")
	actor.update_walk(0.0, true, true)
	var start := actor.foot_offsets.duplicate()
	actor.update_walk(distance, true, true)
	_check(start == actor.foot_offsets, "el ciclo vuelve a empezar sin salto")
	actor.update_walk(11.0, false, false)
	_check(actor.foot_offsets == PackedVector2Array([Vector2.ZERO, Vector2.ZERO]), "reposo apoyado")
	actor.queue_free()
	await process_frame
	print("MARCHA TUTI: %d fallos" % failures)
	quit(1 if failures else 0)
