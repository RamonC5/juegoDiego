extends "res://tools/tests/test_play_678.gd"
## Escenas distribuidas, controles públicos físicos/táctiles, ningún teletransporte,
## escritura de vidas, daño simulado ni resolución automática para ganar.
var hz := 60
var capture_dir := ""
var compact := false
var first_world := 6
var last_world := 8
var first_tier := 1
var last_tier := 3

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="): hz = int(arg.trim_prefix("--ticks="))
		if arg.begins_with("--capture-dir="): capture_dir = arg.trim_prefix("--capture-dir=")
		if arg.begins_with("--from-world="): first_world=int(arg.trim_prefix("--from-world="))
		if arg.begins_with("--world="):
			first_world=int(arg.trim_prefix("--world="))
			last_world=first_world
		if arg.begins_with("--tier="):
			first_tier=int(arg.trim_prefix("--tier="))
			last_tier=first_tier
	compact = "--compact" in OS.get_cmdline_user_args()
	Engine.physics_ticks_per_second=hz
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size = Vector2i(1280,720)
	keyboard = "--keys" in OS.get_cmdline_user_args()
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	progress.record_completion("world_05_boss", {})
	for w in range(first_world,last_world+1):
		for tier in range(first_tier,last_tier+1):
			preload("res://game/features/bosses/guardian_adventure.gd").request(self,"world_%02d"%w,tier)
			await load_arena(w)
			main.settings.left_handed=compact
			main.settings.menu_reduced_motion=compact
			main.touch.refresh()
			var stamp := "%d-%d-%d" % [w,tier,root.size.x]
			check(boss.maximum_health==tier+2 and boss.health==boss.maximum_health,stamp+" · salud")
			var seen := {}
			var captured := {}
			var extra_beat := false
			var saw_timed_trunk := false
			var visited_other_bank := false
			var max_air_drift := 0.0
			var saw_helper := false
			var helper_before_hit := false
			var director: Node = stage.get_node_or_null("GuardianReinforcements")
			var locked_mark := Vector2.INF
			var old_health: int=boss.health
			var hits := 0
			var opening_missed := false
			# Dejar expirar la primera apertura en tier 1 demuestra la
			# asistencia REAL, no invocar el método que la configura.
			for i in range(hz*130):
				if stage.completed or hero.dead: break
				var s: int=boss.state
				if "--trace" in OS.get_cmdline_user_args() and (i % hz == 0 or previous !=str(s)):
					print("TRACE ",s," t=",snappedf(boss.elapsed,0.01)," p=",hero.position," v=",hero.velocity," hp=",hero.health," boss=",boss.actor.global_position," foot=",boss._stomp.global_position)
					previous=str(s)
				seen[s]=true
				if is_instance_valid(director) and is_instance_valid(director.active):
					saw_helper = saw_helper or (director.active.source != null and director.active.sprite.texture != null)
					helper_before_hit = helper_before_hit or boss.health == boss.maximum_health
					if tier == 3 and not capture_dir.is_empty() and DisplayServer.get_name() != "headless" and not captured.has("ayudante") and director.active.step in [director.active.Step.FOLLOW, director.active.Step.PASSING]:
						await screenshot(stamp+"-ayudante-en-suelo")
						captured["ayudante"] = true
				if tier == 3 and w == 6 and absf(boss.elements.root_tug) > 0.70:
					saw_timed_trunk = saw_timed_trunk or absf(boss.elements.lever.rotation) > 0.12
				if tier == 3 and w == 7:
					max_air_drift = maxf(max_air_drift, boss._gust_crossed)
				if tier == 3 and w == 8 and boss._bank_transfer and hero.is_on_floor():
					if boss._departure_bank.x < 495.0:
						visited_other_bank = visited_other_bank or hero.position.x > 660.0
					else:
						visited_other_bank = visited_other_bank or hero.position.x < 290.0
				if s==CampaignBoss.State.ATTACK and w==7 and boss.task=="gust":
					var cloud: Array[Rect2]=boss.attack_boxes()
					if not cloud.is_empty():
						extra_beat = extra_beat or cloud[0].end.y<boss._landing.y-100.0
				if w==8 and boss.task=="ember":
					if s==CampaignBoss.State.WARNING:
						locked_mark=Vector2(boss.focal_x,boss._ember_y)
					elif s==CampaignBoss.State.ATTACK and boss.elapsed>0.55:
						extra_beat = extra_beat or (absf(locked_mark.x-boss.focal_x)<0.1 and boss._ember_y>locked_mark.y+35)
					if not capture_dir.is_empty() and DisplayServer.get_name()!="headless" and s==CampaignBoss.State.ATTACK and boss.elapsed>0.62 and not captured.has("ember"):
						await screenshot(stamp+"-escoria")
						captured["ember"]=true
				if not capture_dir.is_empty() and not DisplayServer.get_name()=="headless" and not captured.has(s):
					var due: bool = (s==CampaignBoss.State.OPEN and boss.elapsed>=0.25)
					if tier==1:
						due = due or s==CampaignBoss.State.WARNING and boss.elapsed>=0.86
						due = due or s==CampaignBoss.State.ATTACK and boss.elapsed>=(0.42 if w==6 else 0.72)
					if w==8 and tier==3 and s==CampaignBoss.State.DEFEATED and boss.elapsed>=1.55: due=true
					if due:
						await screenshot(stamp+"-"+str(s))
						captured[s]=true
				if tier == 3 and not capture_dir.is_empty() and DisplayServer.get_name() != "headless":
					var scene := ""
					if w == 6 and absf(boss.elements.root_tug) > 0.72: scene = "tronco-en-tension"
					if w == 7 and boss.task == "gust" and s == CampaignBoss.State.WARNING and boss.elapsed > 0.65: scene = "mangas-antes-del-picado"
					if w == 7 and boss.task == "gust" and s == CampaignBoss.State.ATTACK and boss.elapsed > 0.62: scene = "viento-lateral"
					if w == 8 and boss._bank_transfer and s == CampaignBoss.State.WARNING and boss.elapsed > 0.9: scene = "salto-entre-riberas"
					if not scene.is_empty() and not captured.has(scene):
						await screenshot(stamp+"-"+scene)
						captured[scene] = true
				if boss.health!=old_health:
					check(boss.health==old_health-1,stamp+" · un único segmento por colisión")
					check(main._boss_label.filled_segments()==boss.health,stamp+" · segmentos del HUD = vida real")
					old_health=boss.health
					hits+=1
				if boss.misses>0: opening_missed=true
				await drive(w,tier==1 and not opening_missed)
			check(stage.completed and wins==1,stamp+" · victoria única por controles")
			check(hits==boss.maximum_health and boss.health==0,stamp+" · impactos físicos")
			check(tier!=1 or opening_missed,stamp+" · se puede fallar sin reiniciar")
			check(not helper_before_hit and saw_helper, stamp+" · al menos un ayudante aparece de verdad solo tras golpear al jefe")
			check(seen.has(CampaignBoss.State.WARNING) and seen.has(CampaignBoss.State.OPEN) and seen.has(CampaignBoss.State.HURT),stamp+" · aviso > apertura > reacción")
			if w == 6 and tier == 3:
				check(saw_timed_trunk, stamp+" · el tronco físico ha girado tras el coletazo")
			if w == 7 and tier == 3:
				check(is_zero_approx(max_air_drift), stamp+" · recorrido a pie evita por completo el viento lateral")
			if w == 8 and tier == 3:
				check(visited_other_bank, stamp+" · cruzó con mandos y pisó la otra ribera tras la onda")
			if w==7 and tier>=2: check(extra_beat,stamp+" · ráfaga deja espacio físico a Diego de pie")
			if w==8 and tier==3: check(extra_beat,stamp+" · escoria cae sobre la marca fija que anunció")
			if w==8:
				check(absf(boss.tuti.position.y-boss.HOIST.FLOOR_Y)<1.0,stamp+" · Tuti a salvo en el suelo")
			print("RESULTADO ",stamp," s=",snappedf(stage.seconds,0.01)," vidaDiego=",hero.health," golpes=",hits)
			await unload_arena()
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("INFANTIL 678: %d comprobaciones, %d fallos, %d Hz"%[checks,failures,hz])
	quit(int(failures>0))

func screenshot(label: String) -> void:
	if "--manual-render" in OS.get_cmdline_user_args():
		await process_frame
		RenderingServer.force_draw()
	else:
		await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	if is_instance_valid(image):
		check(image.save_webp(capture_dir.path_join(label+".webp"),true,0.88)==OK,label+" · captura real")
