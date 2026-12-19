extends SceneTree
## Redibujar el plano visible no cambia alcance del océano ni el agarre de lianas.

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, words: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", words])


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _run() -> void:
	root.size = Vector2i(1900, 900)
	root.content_scale_size = Vector2i(1900, 900)
	var room := Node2D.new()
	root.add_child(room)
	current_scene = room
	var hero := Node2D.new()
	hero.position.x = 4000.0
	room.add_child(hero)
	var coast := CoralWater.new()
	coast.position = Vector2(2200.0, CoralWater.BEACH_SURFACE)
	coast.width = 6750.0
	coast.depth = 644.0
	coast.painted_ocean = true
	coast.sealed = true
	coast.surface_current = 24.0
	coast.deep_current = -45.0
	coast.watcher = hero
	room.add_child(coast)
	var camera := Camera2D.new()
	camera.position = Vector2(4890, 660)
	room.add_child(camera)
	await _step(3)
	camera.force_update_scroll()
	_check(_covers_canvas(coast), "el mar se recorta según una cámara adelantada en 19:9")
	var first := coast._visible_x()
	var current_before := coast.current_at(732.0, 4000.0)
	camera.position.x += 410.0
	camera.zoom = Vector2(0.82, 0.82)
	camera.force_update_scroll()
	_check(_covers_canvas(coast) and coast._visible_x().x > first.x,
		"el recorte acompaña desplazamiento y zoom sin pintar fuera del agua")
	_check(is_equal_approx(current_before, coast.current_at(732.0, 4000.0)),
		"el encuadre no modifica corriente física")
	camera.position.x = 640.0
	camera.zoom = Vector2.ONE
	camera.force_update_scroll()
	var dry_view := coast._visible_x()
	_check(is_equal_approx(dry_view.x, dry_view.y) and coast.covers_x(4000.0)
		and is_equal_approx(coast.surface_y(), 618.0),
		"fuera de cámara no hay geometría animada, pero siguen el volumen y la cota")
	var before := coast._time
	await _step(6)
	_check(coast._time > before, "el reloj de la corriente sigue avanzando aunque no se dibuje")
	var vine := ForestSwingingVine.new()
	vine.length = 490.0
	vine.position = Vector2(7700.0, 150.0)
	room.add_child(vine)
	var draws := [0]
	var raster := vine.get_node_or_null("VineRaster") as Node2D
	_check(raster != null, "la liana conserva el raster en un nodo que solo gira")
	if raster != null:
		raster.draw.connect(func(): draws[0] += 1)
		var prev := vine.grip_global_position()
		await _step(45)
		_check(not vine.grip_global_position().is_equal_approx(prev)
			and is_equal_approx(raster.rotation, -vine.angle) and draws[0] <= 1,
			"la liana fuera de cámara sigue moviendo los apoyos sin reconstruir el dibujo")
		vine.push(-1.0, 0.1)
		await _step(4)
		_check(is_equal_approx(raster.rotation, -vine.angle),
			"el dibujo sigue el impulso real del balanceo")
		vine.reset_cycle()
		_check(is_zero_approx(vine.elapsed) and is_equal_approx(raster.rotation, -vine.angle)
			and vine.grip_velocity == Vector2.ZERO, "reaparición restablece fase y apoyo")
	var backdrop := ForestBackdrop.new()
	room.add_child(backdrop)
	await _step(3)
	var tile_draws := [0]
	backdrop._tiles.draw.connect(func(): tile_draws[0] += 1)
	var before_x := backdrop._tiles.position.x
	for i in 12:
		backdrop.camera_x += 20.0
		await _step(1)
	_check(backdrop._tiles.position.x < before_x - 20.0 and tile_draws[0] == 0,
		"el parallax desplaza toda la imagen sin reconstruir el fondo por cuadro")
	var parity := backdrop._tile_parity
	backdrop.camera_x += backdrop._tile_size.x / 0.17
	await _step(4)
	_check(backdrop._tile_parity != parity, "el fondo conserva el espejo al cruzar el borde de baldosa")
	room.queue_free()
	await _step(2)
	print("DIBUJO RETENIDO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _covers_canvas(coast: CoralWater) -> bool:
	var local_rect := coast.get_global_transform_with_canvas().affine_inverse() * coast.get_viewport_rect()
	var visible := coast._visible_x()
	return visible.x <= maxf(0.0, local_rect.position.x) and visible.y >= minf(coast.width, local_rect.end.x) \
		and visible.y - visible.x <= local_rect.size.x + 225.0
