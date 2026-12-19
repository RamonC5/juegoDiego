extends SceneTree
## Comprobación de regresión: la pose al entrar en cámara es exactamente
## la continua, y los efectos visibles desaparecen al terminar el ataque.
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _expect(condition: bool, detail: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		print("FALLO: ", detail)

func _run() -> void:
	for kind: String in ["bananeco", "lenguin", "brincamar", "cometin", "geodin"]:
		var definition := BiomeFauna.profile(kind)
		var specimen := BiomeEnemy.new()
		specimen.design = definition
		specimen.kind = kind
		var continuous := EnemyVisual.new()
		var culled := EnemyVisual.new()
		root.add_child(continuous)
		root.add_child(culled)
		continuous.configure(kind, definition.texture, specimen._visual_spec())
		culled.configure(kind, definition.texture, specimen._visual_spec())
		specimen.free()
		var initial := culled.pose_angles.duplicate()
		for frame in 44:
			for actor in [continuous, culled]:
				actor.action_tag = definition.attack
				actor.action_tell = clampf((float(frame) - 12) / 30.0, 0.0, 1.0)
				actor.face_left(frame > 22, true)
				actor.advance(1.0 / 60.0, 87.0, not actor.profile.flying, true, true, actor == continuous)
		_expect(culled.pose_angles == initial and continuous.pose_angles != initial, kind + ": no procesa juntas fuera de cámara")
		_expect(is_equal_approx(culled.phase, continuous.phase), kind + ": conserva el reloj de animación")
		for actor in [continuous, culled]:
			actor.advance(1.0 / 60.0, 87.0, not actor.profile.flying, true, true, true)
		_expect(culled.pose_angles == continuous.pose_angles and culled.pose_offsets == continuous.pose_offsets
			and culled.transform == continuous.transform and culled._mesh.transform == continuous._mesh.transform,
			kind + ": vuelve a cámara con la misma silueta, orientación y movimiento")
		continuous.queue_free()
		culled.queue_free()
		await process_frame
	var enemy := BiomeEnemy.new()
	enemy.kind = "lenguin"
	enemy.design = BiomeFauna.profile(enemy.kind)
	root.add_child(enemy)
	enemy._update_attack_drawing()
	_expect(not enemy._attack_drawing_live, "una patrulla en reposo no pide dibujo de ataque")
	enemy.action = BiomeEnemy.Action.TELL
	enemy._update_attack_drawing()
	_expect(enemy._attack_drawing_live, "el aviso usa el mismo lienzo que en producción")
	enemy._attacks.append({"point": Vector2.ZERO})
	enemy.action = BiomeEnemy.Action.RECOVER
	enemy._update_attack_drawing()
	_expect(enemy._attack_drawing_live, "un objeto que sigue en vuelo no se oculta al terminar el lanzamiento")
	enemy.reset_awareness()
	_expect(not enemy._attack_drawing_live and enemy._attacks.is_empty(), "la reaparición limpia el lienzo y sus efectos")
	enemy.queue_free()
	await process_frame
	print("PRESUPUESTO VISUAL DE FAUNA: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)
