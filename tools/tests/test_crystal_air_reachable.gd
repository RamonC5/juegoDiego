extends "res://tools/tests/test_crystal_fauna_safety.gd"
## Escena 5-1 intacta: observar un salto real y el sensor de pisotón.
## No modificar la altura, estado, máscara, tiempos ni IA de la fauna.
var dt := 1.0 / 60.0


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			Engine.physics_ticks_per_second = int(arg.trim_prefix("--ticks="))
	dt = 1.0 / float(Engine.physics_ticks_per_second)
	root.size = Vector2i(640, 360) if OS.has_environment("CRYSTAL_FAUNA_COMPACT") else Vector2i(1280,720)
	root.content_scale_size = root.size
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	AudioServer.set_bus_mute(0, true)
	await _open(1)
	for index in [1,4]:
		await _jump_contact(stage.enemies[index])
	await CLEAN.retire_scene(self, main)
	main = null
	stage = null
	hero = null
	await _open(2)
	await _echo_crossing()
	await CLEAN.retire_scene(self, main)
	main = null
	stage = null
	hero = null
	await CLEAN.flush(self)
	for suffix in [".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	print("CRISTAL AIRE · %d comprobaciones, %d fallos, %.1f Hz %s" % [checks,failures,1.0/dt,str(root.size)])
	quit(0 if failures==0 else 1)


func _jump_contact(actor: BiomeEnemy) -> void:
	await _start_at(actor._home + Vector2(-135.0 if actor.kind == "pulsarra" else -175.0,115.0))
	var label := "%s #%d" % [actor.kind,actor.spawn_index]
	for tick in ceili(3.0/dt):
		if actor.get("reactive_seen") or hero.dead or hero.health < 3:
			break
		await _step(1)
	if not _check(actor.active and bool(actor.get("reactive_seen")) and hero.health==3 and hero.is_on_floor(),label+": detección real con vida y apoyo"):
		return
	var start := actor.position.y
	var start_hero := hero.position.y
	var old := actor.position.y
	var rise := 0.0
	var highest := start_hero
	var horizontal := 0.0
	var previous_x := actor.position.x
	var touchable := false
	var pursued := false
	var jumped := 0
	var descending := false
	var stomped: Array[bool] = [false]
	actor._stomp.stomped.connect(func(_player: Node2D): stomped[0] = true)
	_input_jump()
	for tick in ceili(1.7/dt):
		# Acercar el eje físico al enemigo cuando los pies estén sobre
		# la cabeza, sin teletransporte ni atribuirle inmunidad.
		if hero.position.y <= actor._stomp.position.y + actor.position.y + 12.0:
			var error := actor.position.x - hero.position.x - hero.velocity.x * 0.12
			_input_axis(clampf(error / 40.0,-0.88,0.88) if absf(error)>5.0 else 0.0)
		else:
			# No limpiar la solicitud de salto antes de que la física la
			# consuma; sólo poner a cero el eje horizontal.
			_input_axis(0.0)
		await _step(1)
		if not hero.is_on_floor():
			jumped += 1
		highest = minf(highest,hero.position.y)
		if actor.active and bool(actor.get("reactive_seen")):
			horizontal += absf(actor.position.x - previous_x)
			pursued = pursued or actor.action == BiomeEnemy.Action.TELL
			if actor.action != BiomeEnemy.Action.RECOVER:
				rise = maxf(rise, old - actor.position.y)
				_check_bound = maxf(_check_bound, start - actor.position.y)
			touchable = touchable or hero.position.y <= actor._stomp.position.y + actor.position.y + 8.0
			descending = descending or (hero.velocity.y > 0.0 and touchable)
		old = actor.position.y
		previous_x = actor.position.x
		if OS.has_environment("CRYSTAL_AIR_TRACE") and actor.kind == "pulsarra" and (tick % 6 == 0 or hero.health < 3):
			print("TRAZA ",tick," actor=",actor.position," Diego=",hero.position," v=",hero.velocity," estado=",actor.action," head=",actor._stomp.global_position," salud=",hero.health)
		if stomped[0] or hero.dead or hero.health < 3:
			break
	_input_stop()
	print("VUELO ",label," cota=",start," arriba=",rise," arriba total=",_check_bound," salto=",start_hero-highest," horizontal=",horizontal," accesible=",touchable," descenso=",descending," pisado=",stomped[0]," vida=",hero.health)
	_check(jumped>3 and start_hero-highest>85 and pursued and horizontal>20.0,label+": salto real mientras caza y prepara")
	_check(rise<=1.0 and _check_bound<=1.0,label+": no gana altura mientras persigue o ataca")
	_check(stomped[0] and not actor.active and hero.health==3,label+": sensor de pisotón real y derrota sin perder un corazón")
	_check_bound = 0.0


var _check_bound := 0.0
