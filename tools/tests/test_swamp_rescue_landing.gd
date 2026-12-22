extends "res://tools/tests/test_swamp_dynamic_physics.gd"
## Amarre de la segunda llave de 6-1 y reintento inferior por ambos lados.
## Gestos reales en pantalla compacta y espejo de controles. Las dos
## reapariciones del jugador preparan casos independientes solamente;
## la balsa conserva su posición y resuelve cada llamada con su física.

var move_center := Vector2.ZERO
var jump_center := Vector2.ZERO


func _run() -> void:
	root.size = Vector2i(1200, 540)
	root.content_scale_size = root.size
	await _open(1)
	main.settings.classic_touch = true
	main.settings.legacy_touch_zones = false
	main.settings.left_handed = true
	main.settings.show_touch = true
	main._apply_settings()
	main.touch.refresh()
	hero.controls.full_jump = true
	# Lado de dirección derecho, separado de Salto y Acción.
	move_center = Vector2(float(root.size.x) * 0.73, float(root.size.y) * 0.44)
	jump_center = main.touch.control_rect(&"jump").get_center()
	await _rescue_banks()
	await _close()
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("AMARRE DE LA LLAVE: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _move_mirrored(direction: float) -> void:
	touch(10, move_center, false)
	if absf(direction) > 0.02:
		touch(10, move_center, true)
		var event := InputEventScreenDrag.new()
		event.index = 10
		event.position = move_center + Vector2(92.0 * direction, 0.0)
		root.push_input(event, true)


func _trim_mirrored(raft: ForestMovingPlatform, relative: float) -> void:
	var error := raft.global_position.x + relative - hero.global_position.x - hero.velocity.x * 0.08
	_move_mirrored(clampf(error / 40.0, -0.85, 0.85) if absf(error) > 4.0 else 0.0)


func _mirror_board(raft: ForestMovingPlatform) -> bool:
	tap(8, jump_center)
	var boarded := await _until(func(): return raft.carries(hero), 2.4, func(): _trim_mirrored(raft, 0.0))
	_move_mirrored(0.0)
	return boarded


func _mirror_jump(target: Vector2) -> bool:
	tap(8, jump_center)
	var landed := await _until(func(): return hero.is_on_floor() and absf(hero.position.y - target.y) < 5.0 and absf(hero.position.x - target.x) < 32.0,
		2.4, func():
			var error := target.x - hero.position.x - hero.velocity.x * 0.08
			_move_mirrored(clampf(error / 45.0, -0.86, 0.86) if absf(error) > 4.0 else 0.0))
	_move_mirrored(0.0)
	return landed


func _fall_to(crossing: RootSwamp, side: int) -> bool:
	var root_body := crossing.rescue_roots[side]
	var target := crossing.position + crossing.rescue_rects[side].get_center()
	var landed := await _until(func(): return rides_floor(root_body), 2.3,
		func():
			var error := target.x - hero.position.x - hero.velocity.x * 0.1
			_move_mirrored(clampf(error / 42.0, -0.90, 0.90) if absf(error) > 4.5 else 0.0))
	_move_mirrored(0.0)
	return landed


func _rescue_banks() -> void:
	var crossing: RootSwamp = stage.get_meta(&"swamp_key_dock", null)
	if not check(is_instance_valid(crossing) and is_instance_valid(crossing.landing_root) and crossing.rescue_roots.size() == 2,
		"6-1: la llave precedida por canal real con una raíz de amarre y dos raíces de socorro"):
		return
	check(crossing.far_bank.x < stage.DEFINITION.key_positions[1].x and crossing.landing_root_rect.position.y == -53.0,
		"6-1: el nuevo amarre conduce hacia la segunda llave ya existente")
	var gap := crossing.far_bank.x - crossing.near_bank.x
	var ray := PhysicsRayQueryParameters2D.create(stage.to_global(crossing.near_bank + Vector2(gap * 0.5, 65.0)),
		stage.to_global(crossing.near_bank + Vector2(gap * 0.5, 200.0)), 1)
	check(stage.get_world_2d().direct_space_state.intersect_ray(ray).is_empty(),
		"6-1: las raíces de socorro no forman un suelo paralelo que elimine la balsa")
	var health := hero.health
	var left := crossing.near_bank + Vector2(-30.0, -15.0)
	var right := crossing.far_bank + Vector2(34.0, -15.0)
	stage.respawn_position = left
	stage.respawn_player()
	await step(6)
	# Una vuelta desde la orilla contraria (como después de un farol): la
	# balsa permanece en el inicio. La caída se hace andando, no teletransportando.
	hero.respawn(right)
	await step(4)
	if not check(await _fall_to(crossing, 1) and hero.health == health and not crossing.raft.carries(hero),
		"6-1: con la balsa ausente, una caída corta a la derecha aterriza en raíz real sin perder vida"):
		return
	if not check(await _until(func(): return crossing.travel == 1.0 and absf(crossing.speed) < 4.0, 7.0) and rides_floor(crossing.rescue_roots[1]),
		"6-1: la balsa vacía vuelve a la raíz derecha mientras Diego espera sobre ella"):
		return
	if not check(await _mirror_board(crossing.raft), "6-1: mando espejo permite reembarcar desde la raíz baja derecha"):
		return
	if not check(await _until(func(): return crossing.travel == 0.0 and crossing.raft.carries(hero), 6.0,
		func(): _trim_mirrored(crossing.raft, -80.0)), "6-1: navega de vuelta a izquierda usando el peso y conserva su apoyo"):
		return
	_move_mirrored(0.0)
	if not check(await _mirror_jump(left), "6-1: salta a tierra firme desde la balsa devuelta"):
		return
	if not check(await _mirror_board(crossing.raft) and await _until(func(): return crossing.travel == 1.0 and crossing.raft.carries(hero), 6.0,
		func(): _trim_mirrored(crossing.raft, 80.0)), "6-1: gobierna nuevamente la proa hacia el amarre de la llave"):
		return
	_move_mirrored(0.0)
	# Llegar al extremo de la raíz que sobresale del escalón superior
	# (en el centro, un salto alto también permite alcanzar ese escalón).
	var landing := crossing.position + Vector2(crossing.landing_root_rect.position.x + 28.0, crossing.landing_root_rect.position.y)
	if not check(await _mirror_jump(landing) and rides_floor(crossing.landing_root),
		"6-1: atraca y salta físicamente a la raíz junto a la subida de la segunda llave"):
		return
	# El barco queda a la derecha sin cambiar su travel. Preparamos caída
	# equivalente en la otra orilla, fuera del amarre físico de la balsa.
	hero.respawn(left)
	await step(4)
	if not check(await _fall_to(crossing, 0) and hero.health == health,
		"6-1: la caída corta hacia la izquierda también tiene un apoyo real de recuperación"):
		return
	if not check(await _until(func(): return crossing.travel == 0.0 and absf(crossing.speed) < 4.0, 7.0) and rides_floor(crossing.rescue_roots[0]),
		"6-1: recupera la misma balsa desde la raíz de la orilla contraria"):
		return
	check(await _mirror_board(crossing.raft) and hero.health == health,
		"6-1: vuelve a subir con los mandos espejo a ambos lados, sin daño ni tecla nueva")
	check(not hero.controls.held(&"crouch") and not hero.controls.consume(&"grab_throw"),
		"6-1: Salto, dirección y Acción siguen separados en pantalla compacta")
