extends "res://tools/tests/capture_forest.gd"


func _capture() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	main = load("res://game/boot/forest_level_03.tscn").instantiate()
	main.collection_progress = CollectionProgress.new("user://capture-forest03-%d.json" % Time.get_ticks_usec())
	root.add_child(main)
	main.player.invulnerability = 10000
	await _frames(20)
	_save("preview_forest03_start")
	main.player.respawn(main.stage.route_pacing.point(Vector2(19000, 600)))
	await _frames(10)
	_save("preview_forest03_key")
	main.player.respawn(main.stage.route_pacing.point(Vector2(42600, 85)))
	await _frames(3)
	_save("preview_forest03_crystal")
	main.queue_free()
	await _frames(3)
	main = load("res://game/boot/forest_boss.tscn").instantiate()
	main.collection_progress = CollectionProgress.new("user://capture-nudor-%d.json" % Time.get_ticks_usec())
	root.add_child(main)
	main.player.invulnerability = 10000
	await _frames(25)
	_save("preview_nudor_intro")
	var boss: NudorBoss = main.stage.boss
	main.player.respawn(Vector2(756, 600))
	main.player.controls.full_jump = true
	for frame in 390:
		if boss.state == NudorBoss.State.SWEEP_WARNING and boss.state_seconds >= 1.48:
			main.player.controls.request_tap_jump()
			break
		await _frames(1)
	for frame in 180:
		if boss.state == NudorBoss.State.SWEEP:
			break
		await _frames(1)
	await _frames(25)
	_save("preview_nudor_sweep")
	for frame in 220:
		if boss.state == NudorBoss.State.SLAM_WARNING:
			break
		await _frames(1)
	main.player.controls.set_virtual_axis(1)
	await _frames(34)
	main.player.controls.set_virtual_axis(0)
	_save("preview_nudor_slam_warning")
	for frame in 210:
		if boss.state == NudorBoss.State.OPEN:
			break
		await _frames(1)
	if boss.state != NudorBoss.State.OPEN:
		push_error("La horquilla no retuvo la raíz de Nudor")
		quit(1)
		return
	await _frames(22)
	_save("preview_nudor_open")
	main._toggle_pause()
	await _frames(3)
	_save("preview_nudor_pause")
	main._resume()
	root.size = Vector2i(960, 540)
	root.content_scale_size = root.size
	await _frames(10)
	_save("preview_nudor_mobile")
	main.queue_free()
	await _frames(3)
	var menu := ForestAdventureMenu.new()
	menu.progress = LevelProgress.new("user://capture-forest03-menu-%d.json" % Time.get_ticks_usec())
	for id in ["world_01_level_01", "world_01_level_02", "world_01_level_03"]:
		menu.progress.record_completion(id, {})
	root.add_child(menu)
	await _frames(5)
	_save("preview_forest03_selector")
	menu.queue_free()
	await _frames(3)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	quit(0)
