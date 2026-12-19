extends SceneTree
## El recordatorio debe enseñar el gesto adecuado sin tapar ni capturar dedos.
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("%s %s" % ["OK" if ok else "FALLO", message])


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _run() -> void:
	for logical_size in [Vector2i(1280, 720), Vector2i(960, 720)]:
		root.size = logical_size
		root.content_scale_size = logical_size
		var level := (load("res://game/boot/coral_level_01.tscn") as PackedScene).instantiate()
		var scratch := "user://swim-hints-%d-%d" % [OS.get_process_id(), logical_size.x]
		level.collection_progress = CollectionProgress.new(scratch)
		root.add_child(level)
		current_scene = level
		await _step(6)
		var stage := level.stage as CoralStage
		var guide: Label = level._dive_guide
		var water := stage.dive_waters.filter(func(w: CoralWater) -> bool: return w.has_key)[0] as CoralWater
		_check(not guide.is_visible_in_tree(), "el aviso no ocupa la salida ni sigue fijo en pantalla")
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
		level.settings.classic_touch = false
		level.touch.visible = true
		level.player.respawn(Vector2(water.position.x - 100, 599))
		await _step(6)
		_check(guide.is_visible_in_tree() and "hacia abajo" in guide.text, "antes de entrar indica la inmersión")
		_check(guide.mouse_filter == Control.MOUSE_FILTER_IGNORE and guide.position.x >= 14
			and guide.position.x + guide.size.x < level.get_viewport_rect().size.x - 14,
			"el aviso de %d px queda en el área visible y no captura toques" % logical_size.x)
		level.player.respawn(Vector2(water.position.x + 185, CoralWater.SURFACE + 70))
		await _step(8)
		_check(guide.is_visible_in_tree() and "dirección" in guide.text and "Brazada" in guide.text,
			"bajo el agua explica dirección libre e impulso")
		level.settings.classic_touch = true
		await _step(3)
		_check("cualquier dirección" in guide.text and "Toca salto" in guide.text,
			"el modo de gestos clásico conserva su indicación")
		level.touch.visible = false
		await _step(3)
		_check("direcciones" in guide.text and not "Arrastra" in guide.text, "teclado/mando recibe indicación sin gesto táctil")
		level._toggle_pause()
		await _step(5)
		_check(not guide.is_visible_in_tree(), "el aviso no se superpone a pausa")
		level._resume()
		await _step(3)
		stage.collected_keys.append(0)
		await _step(5)
		_check(not guide.is_visible_in_tree(), "al conseguir la llave deja de ocupar la vista")
		level.queue_free()
		current_scene = null
		await _step(4)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("GUÍA DE NADO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)
