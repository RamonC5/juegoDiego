extends "res://tools/tests/test_play_678.gd"
## Primera apertura por lanzamiento básico; el resto con el pisotón real. Ni
## teletransporte, ni forzar vulnerabilidad, ni alterar daño, colas o salud.
var hz := 60
var only_world := 0
var tier := 1
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="): hz = int(arg.trim_prefix("--ticks="))
		if arg.begins_with("--world="): only_world = int(arg.trim_prefix("--world="))
		if arg.begins_with("--tier="): tier = int(arg.trim_prefix("--tier="))
	Engine.physics_ticks_per_second = hz
	_run.call_deferred()

func _run() -> void:
	keyboard = "--keys" in OS.get_cmdline_user_args()
	progress.record_completion("world_05_boss", {})
	for w in [6, 7, 8]:
		if only_world != 0 and w != only_world: continue
		preload("res://game/features/bosses/guardian_adventure.gd").request(self,"world_%02d" % w,tier)
		await load_arena(w)
		var hp: int = boss.health
		var pickups := 0
		var first_contact := false
		var last_press := -hz
		var first_item: ThrowableObject = stage.pine_stations[1 if w == 8 else 0]
		var touched := [false]
		first_item.hit_target.connect(func(receiver: Node):
			if receiver == boss: touched[0] = true)
		var crossed_forge := false
		for frame in hz * 45:
			if boss.health < hp or hero.dead:
				first_contact = boss.health == hp - 1 and touched[0]
				break
			var foot := hero.position
			var aim: Vector2 = boss._weak.global_position
			var active: bool = boss.state == CampaignBoss.State.OPEN
			var goal := 187.0
			var trigger := false
			var leap := false
			if w == 8:
				# La corona vuelca hacia la orilla. Una ruta alternativa busca
				# la piedra de la derecha y el puesto de x768; no hay que
				# disparar desde el mismo sitio/altura que el pisotón.
				crossed_forge = crossed_forge or foot.x >= 715.0 and foot.y <= 603.0
				goal = 768.0
				if hero.held_object != null:
					pickups = 1
					if not active or boss._landing.x < 495.0:
						goal = 875.0
					else:
						goal = clampf(aim.x - 104.0, 715.0, 1120.0)
						if absf(foot.x-goal) < 10.0 and hero.facing < 0:
							goal = foot.x + 14.0
						elif absf(foot.x-goal) < 14.0 and hero.facing > 0 and hero._action.is_empty() and frame-last_press > hz / 2:
							trigger = true
							if not hero.is_on_floor(): trigger = false
				elif crossed_forge and absf(foot.x - 768.0) < 15 and first_item.state == ThrowableObject.State.FREE and hero._action.is_empty() and frame - last_press > hz / 2:
					trigger = true
				if not crossed_forge and foot.x >= 233.0 and foot.x <= 651.0:
					leap = hero.is_on_floor() or hero.velocity.y < -15.0
			elif hero.held_object == null:
				if absf(foot.x - 190) < 14 and first_item.state == ThrowableObject.State.FREE and hero._action.is_empty() and frame - last_press > hz / 2:
					trigger = true
			else:
				pickups = 1
				var direction := -1.0 if w == 7 else 1.0
				var endpoint: float = aim.x if active else boss._landing.x
				if boss.state == CampaignBoss.State.INTRO:
					goal = 190.0
				else:
					goal = clampf(endpoint - direction * 105.0,65.0,305.0)
				if active and (aim.x-foot.x)*hero.facing > 15.0 and absf(foot.x-goal)<12.0 and frame-last_press > hz/2 and hero._action.is_empty():
					trigger = true
				if active and absf(goal-foot.x)<9.0 and (aim.x-foot.x) * hero.facing < 0:
					goal = foot.x + 14.0 * direction
			if w == 8 and boss.state == CampaignBoss.State.ATTACK and boss.task == "wave":
				var hazard: float = absf(foot.x - boss._landing.x) - maxf(0.0, boss.elapsed - 0.25) * 236.0 / boss.assistance()
				if hazard > -20.0 and hazard < 104.0:
					leap = true
			press("jump",leap and (hero.is_on_floor() or held.get("jump", false)))
			if trigger and hero.held_object != null:
				goal = foot.x # no invertir el mando en el mismo paso que Acción
			var dx: float = goal - foot.x
			press("left", dx < -5.0)
			press("right", dx > 5.0)
			press("action",trigger)
			if trigger: last_press = frame
			if "--trace" in OS.get_cmdline_user_args() and (frame % hz == 0 or trigger):
				print("TIRO ",w, " t=",frame/float(hz)," estado=",boss.state," hp=",boss.health," pie=",foot," mano=",hero.hand.global_position," blanco=",aim," dir=",hero.facing," meta=",goal," acción=",trigger," objeto=",first_item.state)
			await step(1)
		press("action",false)
		check(pickups == 1 and shots >= 1 and first_contact,"W%d · llevar y lanzar el objeto básico con Acción causa el primer impacto real sobre el cierre" % w)
		if first_contact:
			for i in range(hz * 135):
				if stage.completed or hero.dead: break
				await drive(w)
		check(stage.completed and boss.health == 0 and wins == 1, "W%d · victoria tras lanzamiento y pisotones, sin reubicar ni curar" % w)
		print("MIXTA ",w,"/",tier," golpes_por_lanzamiento_inicial=",first_contact," lanzamientos=",shots," corazones=",hero.health)
		await unload_arena()
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("LANZAMIENTO TARDÍO V3: %d comprobaciones, %d fallos, %d Hz" % [checks,failures,hz])
	quit(int(failures > 0))
