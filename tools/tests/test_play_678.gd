extends "res://tools/tests/test_forest_route.gd"
## Piloto con controles públicos. Nunca cambia una posición ni una vida.
const KEYS := {"left":"move_left", "right":"move_right", "down":"crouch", "jump":"jump", "action":"grab_throw"}
var keyboard := false
var held := {}
var boss: Node
var scratch := "user://rescates-%d" % Time.get_ticks_usec()
var progress := LevelProgress.new(scratch)
var shots := 0
var wins := 0
var previous := ""
var last_tap := 0


func _run() -> void:
	if "--capture-play" in OS.get_cmdline_user_args():
		root.add_child(preload("res://tools/tests/record_guardians.gd").new())
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	keyboard = "--keys" in OS.get_cmdline_user_args()
	progress.record_completion("world_05_boss", {})
	for w in range(6, 9):
		await load_arena(w)
		var hp := hero.health
		for i in 4200:
			if stage.completed or hero.dead:
				break
			await drive(w)
		check(stage.completed and wins == 1, "%d · victoria única tras %.2f s" % [w, stage.seconds])
		check(hero.health > 0 and hero.health <= hp and hero.held_object == null, "Diego vence con las manos vacías")
		check(shots == 0 and boss.health == 0, "Cero lanzamientos obligatorios: %d" % shots)
		check(progress.is_completed("world_%02d_boss" % w), "Perfil actualizado")
		await unload_arena()
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("RESCATES: %d comprobaciones, %d fallos" % [checks, failures])
	quit(int(failures > 0))


func load_arena(w: int) -> void:
	var id := "world_%02d" % w
	for n in range(1, 4):
		progress.record_completion("%s_level_%02d" % [id, n], {})
	var path := ForestAdventureCatalog.scene_for(id + "_boss", progress, true)
	check(not path.is_empty(), "Catálogo " + id)
	main = (load(path) as PackedScene).instantiate()
	main.collection_progress = CollectionProgress.new(scratch + ".collection")
	root.add_child(main)
	main.progress = progress
	main.settings.show_touch = true
	main.settings.classic_touch = false
	main.settings.menu_reduced_motion = keyboard
	main.touch.refresh()
	stage = main.stage
	hero = main.player
	boss = stage.boss
	wins = 0
	shots = 0
	last_tap = 0
	previous = ""
	boss.defeated.connect(func(): wins += 1)
	for item in stage.pine_stations + stage.object_stations:
		item.thrown.connect(func(): shots += 1)
	await step(5)


func unload_arena() -> void:
	for key in held.keys():
		press(key, false)
	main.queue_free()
	paused = false
	await step(5)


func press(key: String, on: bool) -> void:
	if held.get(key, false) == on:
		return
	held[key] = on
	if keyboard:
		var action := InputEventKey.new()
		action.physical_keycode = main.settings._key_codes(KEYS[key])[0]
		action.pressed = on
		Input.parse_input_event(action)
		Input.flush_buffered_events()
	else:
		var touch := InputEventScreenTouch.new()
		touch.index = KEYS.keys().find(key)
		touch.position = main.touch.control_rect(key).get_center()
		touch.pressed = on
		root.push_input(touch, true)


func drive(w: int,wait_opening: bool = false) -> void:
	var s: int=boss.state
	var p:=hero.global_position
	var goal:=150.0
	var jump:=false
	if s in [CampaignBoss.State.WARNING,CampaignBoss.State.ATTACK]:
		# Elige el lado ancho de la marca sin dejar la primera orilla.
		goal=55.0 if boss.focal_x>145.0 else 240.0
		if w==8:
			goal=65.0
			var front:float=boss.traveling_x-p.x
			jump=s==CampaignBoss.State.ATTACK and front> -25.0 and front<104.0
		elif boss.task=="mud_wave":
			jump=s==CampaignBoss.State.ATTACK and absf(boss.traveling_x-p.x)<108.0
	elif s==CampaignBoss.State.OPEN and not wait_opening:
		goal=boss._stomp.global_position.x
		jump=absf(p.x-goal)<82.0
	elif s==CampaignBoss.State.OPEN:
		goal=65.0
	# El piloto antiguo permanecía para siempre en x65. La última fragua
	# ahora cambia de ribera: elegir la que se acaba de ver y saltar los
	# cauces reales, usando los mismos mandos que el jugador.
	if w == 8 and (boss.adventure_tier == 3 or p.x >= 299.0 or boss._landing.x > 636.0):
		if s in [CampaignBoss.State.WARNING, CampaignBoss.State.ATTACK]:
			goal = (92.0 if boss._landing.x >= 156.0 else 249.0) if boss._landing.x < 495.0 else (743.0 if boss._landing.x > 866.0 else 973.0)
			jump = false
			# Subir al estribo (o usar el tablero) antes de cruzar el hueco.
			if s == CampaignBoss.State.ATTACK and boss.task == "wave":
				var distance: float = absf(p.x - boss._landing.x) - maxf(0.0, boss.elapsed - 0.25) * 236.0 / boss.assistance()
				jump = distance > -25.0 and distance < 112.0
		elif s == CampaignBoss.State.HURT or s == CampaignBoss.State.DEFEATED:
			goal = 134.0 if p.x < 495.0 else 920.0
		if absf(p.x - goal) > 40.0:
			var moving_right := goal > p.x
			var far_bank := goal >= 640.0 if moving_right else goal <= 300.0
			var at_pits := p.x > (235.0 if moving_right else 300.0) and p.x < (638.0 if moving_right else 711.0)
			if far_bank and at_pits:
				jump = hero.is_on_floor() or hero.velocity.y < -15.0
	var dx:=goal-p.x
	if dx>=-6.0: press("left",false)
	if dx<=6.0: press("right",false)
	if dx< -6.0: press("left",true)
	if dx>6.0: press("right",true)
	# El salto no se recorta durante la subida, tampoco se fabrican
	# saltos de aire si el jugador mantiene el mismo dedo.
	press("jump",jump and (hero.is_on_floor() or held.get("jump",false)))
	await step(1)
