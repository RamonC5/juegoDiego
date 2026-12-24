extends "res://tools/tests/test_forest_route.gd"
## Se prueban las dos trayectorias nuevas en las tres escenas reales.
## Solo se aísla fauna para comparar geometría: no se deshabilita terreno,
## gravedad, inercia ni se recoloca en mitad del cruce.

var _profile := "user://ice-forks-%d" % Time.get_ticks_usec()
var _rate := 60
var _compact := false
var _mirror := false

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg in ["--ticks=30","--ticks=60"]:
			Engine.physics_ticks_per_second = int(arg.trim_prefix("--ticks="))
		elif arg == "--compact":
			_compact = true
		elif arg == "--mirror":
			_mirror = true
	_rate = int(Engine.physics_ticks_per_second)
	root.size = Vector2i(640,360) if _compact else Vector2i(1280,720)
	root.content_scale_size = root.size
	for number in [1,2,3]:
		main = load("res://game/boot/campaign/world_04/level_%02d.tscn" % number).instantiate()
		main.collection_progress = CollectionProgress.new(_profile)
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
		main.settings.left_handed = _mirror
		main.settings.classic_touch = true
		main.settings.legacy_touch_zones = false
		main.settings.show_touch = true
		main._apply_settings()
		main.touch.refresh()
		hero.controls.full_jump = true
		hero.controls.automatic_run = true
		await step(6)
		var run := stage.get_node("IcePeaksRuns") as IcePeaksRuns
		var metadata: Array = stage.get_meta(&"campaign_forks_v1",[])
		check(run.forks.size()==2 and metadata.size()==2, "4-%d tiene dos nuevas decisiones" % number)
		for fork in run.forks:
			var id: String = fork.route_id
			check(fork.describe() in metadata and fork.profiles.size() >= 2, id+" metadata real")
			var reward_at: Vector2 = fork.position + fork.profiles[1][1] - Vector2(0,46)
			var prizes := stage.collectibles.filter(func(item: ForestCollectible):
				return item.position.is_equal_approx(reward_at) and item.get_meta(&"route_pickup","") == "espolón de hielo")
			check(prizes.size()==1 and not prizes[0].persistent_id.is_empty() if not prizes.is_empty() else false,
				id+" una pieza histórica local visible sobre el espolón")
			var pitch := (fork.profiles[0][1]-fork.profiles[0][0]).normalized()
			check(not is_zero_approx(pitch.y),id+" pendientes reales")
			await _bottom(fork)
			if fork.fragile_index >= 0:
				check(fork._crack_time < 0 and not fork._broken, id+" el valle no activa la fractura")
			await _upper(fork)
			if fork.fragile_index >= 0:
				await _fracture_reset(fork)
		check(run.snow_bays.size()==4 and stage.level_keys.size()==3 and stage.checkpoint_positions().size()==2
			and stage.authored_rest_positions().size()==3 and stage.collectibles.size()+stage.fragments.size()<=100,
			"4-%d conserva misión, cuatro nieves, faroles y colección" % number)
		await preload("res://tools/tests/audio_cleanup.gd").flush(self)
		current_scene = null
		main.queue_free()
		await step(4)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(_profile+suffix)
	print("BIFURCACIONES HIELO: %d/%d; fallos=%d (%d Hz compacto=%s espejo=%s)" % [checks-failures,checks,failures,_rate,_compact,_mirror])
	quit(int(failures!=0))


func _bottom(fork: Node2D) -> void:
	hero.controls.clear_virtual()
	hero.respawn(fork.start)
	await step(6)
	var hp := hero.health
	var ground := 0
	var upper := false
	var arrived := false
	var canvas := Vector2(root.content_scale_size)
	var origin := canvas * Vector2(0.73 if _mirror else 0.27,0.58)
	var destination := origin + Vector2(canvas.x*0.16,0)
	_touch(7,origin,true)
	var drag := InputEventScreenDrag.new()
	drag.index = 7
	drag.position = destination
	root.push_input(drag,true)
	for i in range(_rate*8):
		await step(1)
		if hero.is_on_floor():
			ground += int(absf(hero.position.y-600.0)<5.0 and hero.ice_rink_active)
			if fork.contact_index(hero)>=0 and not upper:
				print("contacto accidental ",fork.route_id," ",hero.position, " idx=",fork.contact_index(hero)," v=",hero.velocity)
			upper = upper or fork.contact_index(hero)>=0
			if hero.position.x>=fork.merge.x:
				arrived = true
				break
		if hero.dead:
			break
	_touch(7,destination,false)
	hero.controls.clear_virtual()
	check(arrived and not upper and ground>_rate/2 and hero.health==hp, fork.route_id+" valle: arrastre táctil, pista original e inercia sin perder vida (%d, alto=%s, salud=%d→%d)" % [ground,upper,hp,hero.health])


func _upper(fork: Node2D) -> void:
	hero.controls.clear_virtual()
	hero.respawn(fork.start)
	await step(6)
	var hp := hero.health
	var contacts := 0
	var iced := 0
	for index in fork.profiles.size():
		var track: PackedVector2Array = fork.profiles[index]
		# La diana del ensayo es el centro visible del siguiente estrato,
		# no una posición impuesta; la entrada se mantiene por el mando.
		var target := fork.to_global(track[1])
		var reached := await _jump_to(fork,index,target)
		if not reached:
			print("NO ALCANZA ",fork.route_id," estrato ",index," en ",hero.position," a ",target," v=",hero.velocity," controles=",hero.controls.enabled," suelo=",hero.is_on_floor()," jumps=",hero.jumps_used," paused=",paused," action=",hero._action)
			break
		contacts += 1
		var ice_contact := false
		hero.controls.set_virtual_axis(1.0)
		for i in range(ceili(_rate*0.25)):
			await step(1)
			if hero.ice_rink_active and fork.slope_at(hero.global_position)!=Vector2.INF:
				ice_contact = true
				break
		if not ice_contact:
			print("sin rink ",fork.route_id," estrato ",index," hero=",hero.position," grade=",fork.slope_at(hero.global_position), " idx=",fork.contact_index(hero))
		iced += int(ice_contact)
		if index == fork.fragile_index and fork._crack_time >= 0:
			var before: float = fork._crack_time
			paused = true
			await step(8)
			check(is_equal_approx(before,fork._crack_time),fork.route_id+" fractura detenida en pausa")
			paused = false
	hero.controls.set_virtual_axis(1.0)
	var arrived := false
	for i in range(_rate*8):
		await step(1)
		if hero.is_on_floor() and absf(hero.position.y-600.0)<5 and hero.position.x>=fork.merge.x:
			arrived = true
			break
		if hero.dead:
			break
	hero.controls.clear_virtual()
	check(contacts==fork.profiles.size() and iced==contacts,
		fork.route_id+" espolones: %d/%d contactos reales, hielo activo=%d" % [contacts,fork.profiles.size(),iced])
	check(arrived and hero.health==hp, fork.route_id+" espolones: salida al valle intacta (llega=%s salud=%d→%d)" % [arrived,hp,hero.health])


func _jump_to(fork: Node2D, index: int, target: Vector2) -> bool:
	hero.controls.set_virtual_axis(1.0)
	hero.controls.request_tap_jump()
	var airborne := false
	var second := false
	for i in range(_rate*3):
		var difference := target.x-hero.position.x
		hero.controls.set_virtual_axis(clampf(difference/42.0-hero.velocity.x/385.0,-1.0,1.0))
		if airborne and not second and hero.velocity.y > -30.0 and (difference > 85.0 or hero.position.y > target.y - 22.0):
			hero.controls.request_tap_jump()
			second = true
		await step(1)
		airborne = airborne or not hero.is_on_floor()

		if airborne and hero.is_on_floor() and fork.contact_index(hero)==index:
			return true
		if airborne and hero.is_on_floor() and absf(hero.position.y-600.0)<5:
			break
		if hero.dead:
			break
	return false

func _touch(index: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = down
	root.push_input(event,true)

func _fracture_reset(fork: Node2D) -> void:
	var fragile: StaticBody2D = fork.bodies[fork.fragile_index]
	if not fork._broken:
		for i in range(_rate):
			await step(1)
			if fork._broken:
				break
	check(fork._broken and fragile.collision_layer == 0 and not hero.dead,
		fork.route_id+" contacto arma rotura, colisión desaparece sin daño")
	stage.respawn_player()
	await step(6)
	check(not fork._broken and fork._crack_time<0 and fragile.collision_layer==1,
		fork.route_id+" reaparición de etapa reconstruye el apoyo")
