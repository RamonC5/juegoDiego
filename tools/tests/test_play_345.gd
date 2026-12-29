extends "res://tools/tests/test_early_guardian_roles.gd"
## Escenas del catálogo sin ayudas de vida, señales manuales ni recolocaciones.
## Por defecto pulsa la cruceta y botones en pantalla. -- --keys usa teclado.
var rival: RULES
var keys := "--keys" in OS.get_cmdline_user_args()
var axis := 0
var wins := 0
var shots := 0
var inputs := {&"left": &"move_left", &"right": &"move_right", &"jump": &"jump", &"action": &"grab_throw"}


func _run() -> void:
	if "--capture-play" in OS.get_cmdline_user_args():
		root.add_child(preload("res://tools/tests/record_guardians.gd").new())
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	for world in [3,4,5]:
		await _load_world(world)
		main.settings.classic_touch = false
		main.settings.show_touch = true
		main.settings.menu_reduced_motion = keys
		main.touch.refresh()
		rival = (stage as CampaignBossStage).boss
		wins = 0
		shots = 0
		for ammo in stage.pine_stations + stage.object_stations:
			ammo.thrown.connect(func(): shots += 1)
		rival.defeated.connect(func(): wins += 1)
		await _until("intro")
		match world:
			3: await _solar()
			4: await _ice_race()
			5: await _crystal()
		await _until("win",400)
		check(stage.completed and wins == 1 and not hero.dead and hero.held_object == null,
			"Victoria ambiental única %s en %.2f segundos, energía %d" % [rival._art_id,stage.seconds,hero.health])
		check(shots == 1 and main.progress.is_completed(stage.DEFINITION.level_id),
			"Un solo lanzamiento y victoria guardada")
		check(ForestAdventureCatalog.next_after(stage.DEFINITION.level_id,main.progress).contains("world_%02d/menu.tscn" % (world+1)),
			"Se ofrece el mundo siguiente")
		_direction(0)
		await _unload()
	for suffix in ["", ".bak", ".tmp", ".progress", ".progress.bak", ".progress.tmp"]:
		DirAccess.remove_absolute(_save + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("VICTORIAS DE SOL, NIEVE Y CRISTAL: %d comprobaciones, %d fallos" % [checks,failures])
	quit(0 if failures == 0 else 1)


func _button(which: StringName, down: bool) -> void:
	if keys:
		var action: StringName = inputs[which]
		for key in InputMap.action_get_events(action):
			if key is InputEventKey:
				var k := key.duplicate() as InputEventKey
				k.pressed = down
				Input.parse_input_event(k)
				Input.flush_buffered_events()
				return
	else:
		var e := InputEventScreenTouch.new()
		e.index = 0 if which in [&"left",&"right"] else 1
		e.position = main.touch.control_rect(which).get_center()
		e.pressed = down
		root.push_input(e,true)


func _direction(dir: int) -> void:
	if axis == dir:
		return
	if axis:
		_button(&"left" if axis < 0 else &"right",false)
	axis = dir
	if dir:
		_button(&"left" if axis < 0 else &"right",true)


func _go(x: float, limit := 200) -> void:
	var dir := signi(roundi(x - hero.position.x))
	for i in limit:
		if (x - hero.position.x)*dir <= 14:
			break
		_direction(dir)
		await step(1)
	_direction(0)
	await step(12)


func _jump(hold := 7) -> void:
	_button(&"jump",true)
	await step(hold)
	_button(&"jump",false)
	for i in 85:
		if hero.is_on_floor(): break
		await step(1)
	await step(3)


func _until(label: String, limit := 410) -> bool:
	for i in limit:
		var done := rival.attack == label
		match label:
			"intro": done = rival.state != CampaignBoss.State.INTRO
			"open": done = rival.state == CampaignBoss.State.OPEN
			"final": done = rival.combat_phase() == 2 and rival.state == CampaignBoss.State.WARNING
			"win": done = stage.completed
			"wave_jump": done = rival.state == CampaignBoss.State.ATTACK and rival.traveling_x < 655
			"charge_jump": done = rival.state == CampaignBoss.State.ATTACK and rival.traveling_x > 560
		if done: return true
		await step(1)
	print("Esperaba ",label,". Llegó ",rival.attack," estado ",rival.state," modo ",rival.hint," fase ",rival.phase," p=",hero.position," reloj ",rival.elapsed)
	return false


func _throw() -> bool:
	if not check(await _until("open"),"Solo el mecanismo deja a la vista el cierre"):
		return false
	await _go(766)
	for interaction in 2:
		_button(&"action",true)
		await step(2)
		_button(&"action",false)
		await step(32)
		if interaction == 0:
			check(hero.held_object != null, "Diego recoge una piña básica sin hojas")
	return check(await _until("final",150),"Un único tiro de campaña libera el cierre")


func _solar() -> void:
	await _go(350)
	await _jump()
	if not check(await _until("wave"),"El primer reflejo provoca la ráfaga"): return
	_button(&"jump",true)
	await _go(510)
	_button(&"jump",false)
	await step(44)
	check(hero.position.y < 530,"Apoyo físico en la repisa")
	await _until("wave_jump")
	await _jump(20)
	if not await _throw(): return
	await _go(650)
	await _jump()
	await _go(350)
	await _jump()
	check(rival.ray[-1] == RULES.SEAL and rival.ray.size() == 4, "Trayectoria de dos reflexiones")


func _ice_race() -> void:
	await _go(743)
	if not check(await _until("charge"),"Velocidad y frenada suficientes"): return
	await _until("charge_jump")
	await _jump(24)
	if not await _throw(): return
	if not await _until("slide"): return
	await _go(291)
	_direction(1)
	if not await _until("charge",30):
		_direction(0)
		return
	_button(&"jump",true)
	await _go(474)
	_button(&"jump",false)
	await step(45)
	check(hero.position.y < 519,"Aterrizaje en la salida elevada después de atraer la carga")


func _crystal() -> void:
	for round_index in 2:
		if round_index == 1:
			await _go(550)
		if not check(await _until("answer"),"Eco visible sin necesidad de música"): return
		for note in rival.sequence:
			await _go(RULES.ECHO_PADS[note])
			await _jump()
		if round_index == 0 and not await _throw(): return
