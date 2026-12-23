extends SceneTree
## El encuadre no debe dejar al propio nadador fuera de pantalla al
## usar Salto/Brazada: comprueba cuerpo real, resizes y transición.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	for level in [1,2,3]:
		var scene := load("res://game/boot/coral_level_%02d.tscn" % level) as PackedScene
		var game := scene.instantiate()
		game.collection_progress = CollectionProgress.new("user://coral-camera-%d-%d" % [OS.get_process_id(),level])
		root.add_child(game)
		current_scene = game
		var hero: DiegoPlayer = game.player
		var stage: CoralStage = game.stage
		var water := stage.ocean_paths[0]
		var x := water.position.x + minf(900.0,water.width*0.40)
		for size in [Vector2i(1280,720),Vector2i(640,360),Vector2i(1200,540),Vector2i(1280,720)]:
			root.size = size
			root.content_scale_size = size
			await process_frame
			for y in [600.0,712.0,820.0,965.0,minf(water.floor_y()-8.0,1250.0)]:
				hero.respawn(Vector2(x,y))
				game._update_camera(1.0/60)
				game._camera.force_update_scroll()
				var center := hero.get_canvas_transform() * (hero.global_position-Vector2(0,49))
				var feet := hero.get_canvas_transform() * hero.global_position
				_check(center.y >= 28.0 and center.y <= size.y - 28.0 and feet.y <= size.y-2.0,
					"2-%d %s y%.0f cuerpo/ pies dentro: %s %s" % [level,size,y,center,feet])
				if size.y == 720:
					var expected := lerpf(360.0+maxf(0.0,y-712.0),y-240.0,smoothstep(712.0,965.0,y))
					# El encuadre de V8 ya limita el pie a 35 px del borde.
					# La cota 712 queda en 387, no en 360; conservar el
					# margen físico y comprobar la fórmula completa.
					expected=clampf(expected,y-360.0+35.0,y-49.0+360.0-65.0)
					_check(is_equal_approx(game._camera.position.y,expected),"2-%d y%.0f ancla histórica 720 con margen seguro" % [level,y])
		await CLEANUP.retire_scene(self,game)
	await CLEANUP.flush(self)
	print("CÁMARA CORAL V5: ",checks," comprobaciones, ",failures," fallos")
	quit(int(failures>0))
