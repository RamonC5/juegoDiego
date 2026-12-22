extends "res://tools/tests/test_forest_route.gd"
## Repite el mismo gesto contra la inercia de hielo en ambos checkouts.
func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = Vector2i(1280,720)
	main = load("res://game/boot/campaign/world_04/level_02.tscn").instantiate()
	main.collection_progress = CollectionProgress.new("user://sonda-inercia-%s.json" % Time.get_ticks_usec())
	root.add_child(main)
	current_scene = main
	stage = main.stage
	hero = main.player
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	main.settings.classic_touch = true
	main.settings.legacy_touch_zones = false
	main.settings.show_touch = true
	main.settings.left_handed = false
	main.settings.automatic_run = true
	main._apply_settings()
	main.touch.refresh()
	hero.respawn(Vector2(12155.0,600.0),3)
	await step(41)
	var pad := Vector2(345.6,331.2)
	_touch(pad, true)
	_drag(pad + Vector2(110.0,0.0))
	await step(3)
	_drag(pad - Vector2(110.0,0.0))
	var axis := hero.controls.horizontal()
	var x := hero.position.x
	var start := hero.velocity.x
	var peak := 0.0
	var remaining := 0
	for i in 28:
		await step(1)
		peak = maxf(peak, hero.position.x - x)
		remaining += int(hero.ice_rink_active)
	_touch(pad - Vector2(110.0,0.0), false)
	print("INERCIA comparable ", JSON.stringify({"axis": axis, "dx":hero.position.x-x, "frontal_maximo":peak,
		"vx_inicio":start,"vx_final":hero.velocity.x,"tics_helados":remaining,"pies":[hero.position.x,hero.position.y]}))
	current_scene = null
	main.queue_free()
	await step(5)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	quit()

func _touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 7
	event.position = at
	event.pressed = down
	root.push_input(event, true)

func _drag(at: Vector2) -> void:
	var gesture := InputEventScreenDrag.new()
	gesture.index = 7
	gesture.position = at
	root.push_input(gesture, true)
