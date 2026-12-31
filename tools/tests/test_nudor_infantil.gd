extends SceneTree
## Recorrido desde la entrada, con movimiento/saltos reales y sensor de pies.
## No escribe vida, estado del jefe ni posición de Diego durante una victoria.
const SCENE := preload("res://game/boot/forest_boss.tscn")
const BROTECAZ := preload("res://game/features/bosses/guardian_minion.gd")
const FAMILY := preload("res://game/features/bosses/nudor_infantil.gd")
var rate := 60
var checks := 0
var failures := 0
var snap_dir := ""
var capture_only := false
var compact := false
var main: Node2D
var boss: FAMILY
var hero: DiegoPlayer
var arena: ForestBossStage
var step_n := 0
var assert_sizes: Array[int] = []
var emitted := 0
var rebounds := 0
var minion_calls := 0
var minion_landed := 0
var minion_avoided := 0
var evidence := {}
var last_jump := -999
var storage := "user://nudor-infantil-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]


func _initialize() -> void:
	_run.call_deferred()


func expect(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALLO: ",why)


func ticks(count := 1) -> void:
	for i in count:
		await physics_frame
		await process_frame
		step_n += 1


func capture(key: String) -> void:
	if snap_dir.is_empty() or evidence.has(key) or DisplayServer.get_name() == "headless": return
	evidence[key] = true
	# En servidores con llvmpipe se pueden rasterizar únicamente las
	# tomas solicitadas. Físicas y señales del árbol siguen ejecutándose.
	if capture_only:
		RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	var file := snap_dir.path_join("%s-%d.png" % [key,root.size.x])
	expect(root.get_texture().get_image().save_png(file)==OK, "captura real " + key)
	if capture_only: RenderingServer.render_loop_enabled=false


func touch_button(action: StringName, pressing: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 3
	event.position = main.touch.control_rect(action).get_center()
	event.pressed = pressing
	root.push_input(event,true)


func walk(x: float) -> void:
	var ahead := hero.velocity.x * absf(hero.velocity.x) / 3600.0
	hero.controls.set_virtual_axis(clampf((x-hero.position.x-ahead)/22.0,-1.0,1.0))


func tap_jump() -> void:
	if step_n - last_jump > maxi(3,roundi(rate*0.18)) and hero.is_on_floor():
		hero.controls.request_tap_jump()
		last_jump = step_n


func load_tier(tier: int) -> void:
	preload("res://game/features/bosses/guardian_adventure.gd").request(self,"world_01",tier)
	main = SCENE.instantiate()
	main.collection_progress = CollectionProgress.new(storage+".collection")
	root.add_child(main)
	main.progress = LevelProgress.new(storage+".progress")
	arena = main.stage as ForestBossStage
	hero = main.player
	boss = arena.boss
	hero.controls.automatic_run = true
	hero.controls.full_jump = true
	main.settings.show_touch = true
	main.settings.left_handed = compact
	main.settings.classic_touch = false
	main.settings.legacy_touch_zones = false
	main.touch.refresh()
	assert_sizes.clear()
	rebounds = 0
	emitted = 0
	minion_calls = 0
	minion_landed = 0
	minion_avoided = 0
	var director: Node = main._guardian_reforcements_v3
	if is_instance_valid(director):
		director.call_started.connect(func(_name: String): minion_calls += 1)
		director.call_finished.connect(func(killed: bool):
			if killed: minion_landed+=1
			else: minion_avoided+=1
		)
	boss.health_changed.connect(func(h: int,_m: int): assert_sizes.append(h))
	boss.defeated.connect(func(): emitted += 1)
	hero.bounced.connect(func(): rebounds += 1)
	if OS.has_environment("NUDOR_TRACE"):
		hero.health_changed.connect(func(h: int): print("NUDOR CONTACT A",boss.adventure_tier," ",h,"HP state=",boss.state," actor=",boss.position," hero=",hero.position," fruit=",boss._fall_pos()," dir=",boss._direction," rolling=",boss._rolling))
	await ticks(3)


func press_use() -> void:
	hero.controls.set_virtual_action(&"grab_throw",true)
	await ticks()
	hero.controls.set_virtual_action(&"grab_throw",false)


func pine_throw() -> void:
	await load_tier(1)
	var pine := arena.pine_stations[0] as ThrowableObject
	var contacted: Array = []
	pine.hit_target.connect(func(target: Node): contacted.append(target))
	for i in rate*2:
		walk(301.0)
		if absf(hero.position.x - 301.0) < 10: break
		await ticks()
	hero.controls.set_virtual_axis(0)
	await press_use()
	await ticks(roundi(rate * 0.6))
	expect(hero.held_object == pine, "acción recoge la piña real de la estación")
	for i in rate*11:
		if boss.state == NudorBoss.State.OPEN: break
		walk(353.0)
		await ticks()
	hero.controls.set_virtual_axis(0)
	expect(boss.state == NudorBoss.State.OPEN and hero.facing > 0,"niño llega con la piña y mira al cierre")
	boss.receive_thrown_hit(pine)
	expect(boss.health==3, "tener el objeto en la mano no puntúa")
	await press_use()
	await ticks(roundi(rate * 0.85))
	expect(contacted.has(boss) and pine.launch_serial == 1 and boss.health == 2, "impacto físico del arrojadizo; no se invoca daño artificial")
	if boss.health != 2:
		print("THROW DEBUG hero=", hero.position, " facing=", hero.facing, " object=",pine.global_position," state=",pine.state," target=",boss.throat.global_position," contacts=",contacted)
	# Conserva un segmento GANADO (no sólo la vida inicial) tras una caída.
	# Se juega hasta el vacío desde donde se lanzó el objeto, sin escribir x/y.
	var rescues: int = main._guardian_edges_v3.rescue_count
	var hp_before := hero.health
	for i in rate*7:
		hero.controls.set_virtual_axis(-1)
		await ticks()
		if hero.dead or main._guardian_edges_v3.rescue_count>rescues: break
	hero.controls.set_virtual_axis(0)
	expect(not hero.dead and main._guardian_edges_v3.rescue_count==rescues+1 and hero.health==hp_before-1,
		"caída lateral real después del golpe: sólo un corazón")
	expect(boss.health==2 and boss.state==NudorBoss.State.SWEEP_WARNING and boss.state_seconds<0.12,
		"retorno sin borrar el segmento ganado por objeto ni saltar el aviso")
	expect(not is_instance_valid(hero.held_object) and pine.state==ThrowableObject.State.FREE and
		not is_instance_valid(main._guardian_reforcements_v3.active),"rescate retira el refuerzo y devuelve el objeto renovable")
	await dispose()


func dispose() -> void:
	main.queue_free()
	paused = false
	await ticks(3)


func win(tier: int) -> void:
	await load_tier(tier)
	expect(boss.maximum_health == 2+tier and boss.health == boss.maximum_health, "segmentos iniciales A%d"%tier)
	expect(is_equal_approx(boss._warning_time(),[1.8,1.5,1.2][tier-1]), "aviso inicial")
	expect(is_equal_approx(boss.opening_time(),[4.0,3.5,3.0][tier-1]), "apertura inicial")
	var hud: Control = main._boss_label
	expect(hud.segment_count()==tier+2 and hud.filled_segments()==boss.health and not hud is Label,
		"HUD no numérico sincronizado con nivel elegido")
	expect(hud.painted_bounds().size.x > 0 and Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(hud.painted_bounds()), "marco pintado dentro de pantalla")
	var charges := 0
	var last := boss.state
	var changes: Array[String] = []
	var last_hp := boss.health
	var observed_acorn := false
	var seen_weak := false
	var actual_roll := false
	var actual_return := false
	var impacted_trees: Array[int] = []
	for i in rate*145:
		if hero.dead or arena.completed: break
		var calls: Node = main._guardian_reforcements_v3
		if is_instance_valid(calls):
			if calls.phase==2 and calls.clock>0.20:
				await capture("nudor-v3-llamada")
			var seen: BROTECAZ = calls.active as BROTECAZ
			if is_instance_valid(seen):
				match seen.step:
					BROTECAZ.Step.MOUTH:
						if seen.elapsed>0.09: await capture("nudor-v3-brote")
					BROTECAZ.Step.EMERGE:
						if seen.elapsed>0.31: await capture("nudor-v3-asoma")
					BROTECAZ.Step.NOTICE:
						if seen.elapsed>0.14: await capture("nudor-v3-aviso")
					BROTECAZ.Step.FOLLOW:
						if seen.elapsed>0.12: await capture("nudor-v3-sigue")
					BROTECAZ.Step.PASSING:
						if seen.elapsed>0.12: await capture("nudor-v3-pasada")
					BROTECAZ.Step.STOMPED:
						if seen.stomp_won: await capture("nudor-v3-pisoton")
					BROTECAZ.Step.RETIRE:
						if seen.elapsed>0.12: await capture("nudor-v3-retirada")
		if boss.state != last:
			changes.append("%d:%.1f"%[boss.state,arena.seconds])
			last = boss.state
			if last == NudorBoss.State.SWEEP and not boss.returning_root: charges += 1
			if last == NudorBoss.State.OPEN: impacted_trees.append(roundi(boss.position.x))
		match boss.state:
			NudorBoss.State.SWEEP_WARNING, NudorBoss.State.SWEEP:
				if boss.returning_root:
					# Leer la vuelta, no atravesarla como si Nudor estuviera cargando.
					# El bolsillo exterior junto al roble queda dentro del labio.
					walk(boss.global_position.x + boss._direction * 118.0)
					if boss.state == NudorBoss.State.SWEEP and boss.state_seconds > 0.3:
						actual_return = true
						if tier == 3: await capture("nudor-v3-raiz-de-retorno")
				elif charges <= 1 and boss.health == boss.maximum_health and boss._direction < 0:
					walk(boss._target - 95)
				else: walk(boss.global_position.x - 117 * boss._direction)
				if tier == 1 and boss.state==NudorBoss.State.SWEEP_WARNING and boss.state_seconds > 0.6: await capture("nudor-aviso")
			NudorBoss.State.OPEN:
				var where := boss.crown.global_position.x
				walk(where)
				if boss.state_seconds > 0.26:
					seen_weak = true
					if tier == 2: await capture("nudor-mareado")
					if absf(hero.position.x - where) <= 68: tap_jump()
			NudorBoss.State.SLAM, NudorBoss.State.SLAM_WARNING:
				observed_acorn = true
				walk(boss._fall_end.x + 115.0 * boss._direction)
				if tier == 3 and boss.state == NudorBoss.State.SLAM and boss._fall_progress > 0.5:
					await capture("nudor-bellota")
				actual_roll = actual_roll or boss._rolling and boss._fall_progress > 1.15
			NudorBoss.State.HURT:
				var director: Node = main._guardian_reforcements_v3
				if is_instance_valid(director) and is_instance_valid(director.active):
					var helper: Node = director.active
					var mx: float = helper.global_position.x
					var md := 1.0 if hero.position.x > mx else -1.0
					if tier == 2 and helper.origin.x < 650 and hero.position.x > helper.origin.x+85:
						# Pasar por las ramas elevadas en lugar de disputar el atajo.
						walk(arena.middle_branch.position.x)
						if hero.is_on_floor() and hero.position.y>560 and absf(hero.position.x-arena.middle_branch.position.x)<103:
							tap_jump()
					elif tier <= 2 or minion_landed>0:
						walk(clampf(mx+md*292.0,126.0,1192.0))
					elif helper.step in [BROTECAZ.Step.MOUTH, BROTECAZ.Step.EMERGE]:
						walk(mx+md*72.0)
					else:
						var aim_x := mx + float(helper.velocity.x)*0.27
						if absf(hero.position.x - mx)<134.0 and helper.step in [BROTECAZ.Step.NOTICE, BROTECAZ.Step.FOLLOW, BROTECAZ.Step.PASSING]:
							tap_jump()
						walk(aim_x)
				else:
					walk(boss.global_position.x + boss._direction * 110.0)
			NudorBoss.State.RELEASE:
				if tier == 1 and boss.state_seconds > 0.6: await capture("nudor-victoria")
			_: hero.controls.set_virtual_axis(0)
		if boss.health != last_hp:
			expect(boss.health==last_hp-1 and boss.state==NudorBoss.State.HURT, "un único segmento por rebote")
			expect(hud.filled_segments()==boss.health and String(hud.portrait_expression()) in ["hurt","defeated"], "ficha perdida y expresión de impacto real")
			if tier==1 and boss.health>0: await capture("nudor-impacto")
			last_hp=boss.health
		await ticks()
	hero.controls.clear_virtual()
	expect(not hero.dead and arena.completed and emitted == 1, "victoria local única A%d"%tier)
	expect(hero.health==hero.maximum_health, "hay ruta sin recibir daño, incluso junto al árbol derecho")
	expect(boss.health == 0 and assert_sizes.size()==tier+2 and rebounds>=tier+2, "todos los impactos desde pie real")
	expect(seen_weak and observed_acorn and (tier != 3 or actual_roll), "oportunidad y variación física visibles")
	expect(minion_calls>0, "llama a Brotecaz después de un impacto real")
	expect((minion_avoided>0 if tier<3 else minion_landed>0), "Brotecaz se esquiva o se pisa físicamente en la victoria")
	print("BROTECAZ A",tier," llamadas=",minion_calls," pisados=",minion_landed," esquivados=",minion_avoided)
	expect(actual_return == (tier == 3), "la raíz de regreso es una maniobra propia de tres estrellas")
	for i in range(1, impacted_trees.size()):
		expect(absi(impacted_trees[i]-impacted_trees[i-1]) > 500, "choca físicamente en el otro árbol")
	expect(is_equal_approx(arena.exit_bough.rotation,arena.BOUGH_OPEN), "se levanta la rama del sendero")
	expect(hero.celebrating and hero.held_object==null,"Diego celebra, manos libres")
	expect(hud.filled_segments()==0 and hud.portrait_expression()==&"defeated", "último segmento y retrato de derrota")
	expect(main.progress.is_completed("world_01_boss"),"mismo ID de victoria")
	boss.skip_sequence()
	expect(emitted==1, "no duplica victoria")
	print("NUDOR PLAY A",tier," ",rate,"Hz hpDiego=",hero.health," golpes=",assert_sizes," rebotes=",rebounds," tiempo=",arena.seconds," cambios=",changes)
	await dispose()


func access_and_supplies() -> void:
	var local := LevelProgress.new(storage+".v1")
	expect(not ForestAdventureCatalog.scene_for("world_01_boss",local).is_empty(),"jefe accesible sin falsificar victorias")
	local.record_completion("world_01_level_03",{})
	expect(not local.is_completed("world_01_level_01") and not local.is_completed("world_01_boss"),"la selección no altera victorias")
	for id in ["world_01_level_01","world_01_level_02"]: local.record_completion(id,{})
	local = LevelProgress.new(storage+".v1")
	expect(local.is_completed("world_01_level_03") and ForestAdventureCatalog.next_after("world_01_level_03",local).ends_with("forest_boss.tscn"), "partida v1 conserva continuación desde fase 3")
	expect(ForestAdventureCatalog.next_after("world_01_level_02",local).ends_with("forest_level_03.tscn"),"la fase 2 sigue a fase 3")
	var menu := ForestAdventureMenu.new()
	menu.progress = local
	root.add_child(menu)
	for view in [Vector2i(1280,720),Vector2i(960,540),Vector2i(1024,768)]:
		root.size=view
		root.content_scale_size=view
		await ticks(3)
		expect(menu.level_buttons.size()==4 and menu.level_buttons[3].has_focus(), "cuatro destinos y foco inicial de jefe")
		expect(menu._panel.get_global_rect().end.y<=view.y and menu._panel.position.y>=0.0,"mapa sin recortar salida")
	menu.queue_free()
	await ticks(3)
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=Vector2i(1280,720)
	await load_tier(1)
	expect(arena.checkpoint_positions().is_empty() and arena.level_keys.is_empty(), "sin cuarto farol ni llaves extra")
	expect(arena.pine_stations.size()==2 and not main._keys_card.visible,"dos fuentes renovables, HUD de aventura oculto")
	for pine in arena.pine_stations: pine.global_position=Vector2(-550,900)
	await ticks(8)
	for pine in arena.pine_stations:
		expect(pine.state==ThrowableObject.State.FREE and pine.global_position.x>0,"la piña perdida se repone")
	for i in rate:
		if hero.is_on_floor(): break
		await ticks()
	var feet := hero.global_position.y
	touch_button(&"jump",true)
	await ticks(3)
	touch_button(&"jump",false)
	await ticks(3)
	expect(hero.global_position.y < feet-14, "salto desde botón táctil real, también en disposición zurda compacta")
	await dispose()


func adversarial() -> void:
	await load_tier(3)
	# Dejar fallar dos oportunidades en la zona de inicio, sin mover al jugador.
	for i in rate * 60:
		if boss.missed_windows >= 2: break
		await ticks()
	expect(boss.missed_windows >= 2 and boss.health == 5, "la espera no resta segmentos")
	expect(boss.opening_time() > 3.0 and boss._warning_time() > 1.2, "ayuda después de dos fallos")
	var held_time := boss.state_seconds
	paused = true
	await ticks(6)
	expect(is_equal_approx(held_time, boss.state_seconds), "pausa congela reloj físico")
	paused = false
	hero._die()
	main._resume()
	await ticks(3)
	expect(not hero.dead and boss.attempts >= 1 and boss.health == 5, "derrota y reintento sin repetir aventura")
	expect(hero.position.distance_to(arena.respawn_position)<4.0 and boss.state != NudorBoss.State.INTRO, "punto seguro, omite presentación repetida")
	await dispose()


func _run() -> void:
	if OS.has_environment("NUDOR_RATE"): rate = int(OS.get_environment("NUDOR_RATE"))
	Engine.physics_ticks_per_second = rate
	compact = OS.has_environment("NUDOR_COMPACT")
	root.size = Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size = Vector2i(1280,720)
	snap_dir = OS.get_environment("NUDOR_CAPTURE_DIR")
	if not snap_dir.is_empty(): DirAccess.make_dir_recursive_absolute(snap_dir)
	capture_only = OS.has_environment("NUDOR_STILLS_ONLY") and not snap_dir.is_empty() and DisplayServer.get_name()!="headless"
	if capture_only: RenderingServer.render_loop_enabled=false
	if "--capture-play" in OS.get_cmdline_user_args():
		root.add_child(preload("res://tools/tests/record_guardians.gd").new())
	for tier in [1,2,3]:
		await win(tier)
	await access_and_supplies()
	await adversarial()
	await pine_throw()
	for suffix in [".v1",".v1.bak",".v1.tmp",".collection",".collection.bak",".collection.tmp",".progress",".progress.bak",".progress.tmp"]:
		DirAccess.remove_absolute(storage+suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("NUDOR INFANTIL %dHz: %d comprobaciones, %d fallos"%[rate,checks,failures])
	quit(0 if failures == 0 else 1)
