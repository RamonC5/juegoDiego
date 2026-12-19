extends SceneTree
## El fondo debe recibir el centro definitivo, incluso en un teléfono panorámico.

const BOSSES := [
	"res://game/boot/forest_boss.tscn",
	"res://game/boot/coral_boss.tscn",
	"res://game/boot/campaign/world_03/boss.tscn",
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1920, 720)
	root.content_scale_size = Vector2i(1280, 720)
	var failures := 0
	var checks := 0
	for scene in BOSSES:
		var arena: Node2D = (load(scene) as PackedScene).instantiate()
		root.add_child(arena)
		for frame in 3:
			await process_frame
		for moving_x in [200.0, 1080.0]:
			arena.player.respawn(Vector2(moving_x, 600.0))
			for frame in 3:
				await process_frame
			checks += 1
			if arena._camera.position != Vector2(640.0, 360.0) \
				or not is_equal_approx(arena.backdrop.camera_x, arena._camera.position.x):
				failures += 1
				print("FALLO %s: ventana=%s cámara=%s fondo=%s" % [
					scene, arena.get_viewport_rect().size, arena._camera.position, arena.backdrop.camera_x])
		arena.queue_free()
		await process_frame
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("ENCUADRE JEFE: %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)
