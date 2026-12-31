extends SceneTree
## Los acercamientos se preparan en suelo firme a ~100 px de cada labio.
## Desde allí sólo se envían dirección/salto: no mover a Diego a una horqueta
## ni invocar las detecciones de caída. La victoria completa usa otro piloto.
const SCENE := preload("res://game/boot/forest_boss.tscn")
const FAMILY := preload("res://game/features/bosses/nudor_infantil.gd")
const ADVENTURE := preload("res://game/features/bosses/guardian_adventure.gd")
var rate := 60
var checks := 0
var failures := 0
var main: Node2D
var boss: FAMILY
var hero: DiegoPlayer
var arena: ForestBossStage
var dticks := 0
var captures := ""
var sparse_render := false
var snap_flags := {}
var storage := "user://nudor-v3-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]

func _initialize() -> void: _run.call_deferred()

func expect(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALLO: ",why," pies=",hero.global_position, " hp=",hero.health, " jefe=",boss.state, " tick=",dticks)

func tick(n := 1) -> void:
	for i in n:
		await physics_frame
		await process_frame
		dticks += 1

func snap(key: String) -> void:
	if captures.is_empty() or snap_flags.has(key) or DisplayServer.get_name() == "headless": return
	snap_flags[key] = true
	if sparse_render: RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	var at := captures.path_join(key+"-%d.png" % root.size.x)
	expect(root.get_texture().get_image().save_png(at) == OK, "captura real "+key)
	if sparse_render: RenderingServer.render_loop_enabled = false

func walk(x: float) -> void:
	var ahead := hero.velocity.x * absf(hero.velocity.x) / 3600.0
	hero.controls.set_virtual_axis(clampf((x - hero.position.x - ahead) / 22.0, -1.0, 1.0))

func load_tier(tier: int) -> void:
	ADVENTURE.request(self, "world_01", tier)
	main = SCENE.instantiate()
	main.collection_progress = CollectionProgress.new(storage+".collection")
	root.add_child(main)
	main.progress = LevelProgress.new(storage+".progress")
	arena = main.stage as ForestBossStage
	boss = arena.boss
	hero = main.player
	hero.controls.automatic_run = true
	hero.controls.full_jump = true
	main.settings.menu_reduced_motion = rate == 30
	main.settings.left_handed = rate == 30
	expect(is_instance_valid(main._guardian_edges_v3), "controlador de caída de producción")
	await tick(3)

func near_lip(side: int, hp: int, inside := 83.0) -> float:
	var lip := arena.v3_lips.x if side < 0 else arena.v3_lips.y
	hero.respawn(Vector2(lip - inside * side, 598), hp)
	hero.controls.clear_virtual()
	for i in rate:
		if i >= 3 and hero.is_on_floor(): break
		await tick()
	expect(hero.is_on_floor() and absf(hero.position.y-600) < 3, "apoyo inicial en suelo de verdad")
	if boss.state == NudorBoss.State.INTRO: boss.skip_sequence()
	return lip

func test_lip(tier: int, side: int) -> void:
	var name_side := "izquierda" if side < 0 else "derecha"
	var label := "grado %d %s" % [tier,name_side]
	var lip: float = await near_lip(side, 3)
	var before: int = main._guardian_edges_v3.rescue_count
	var takeoff := false
	var rose := false
	for i in rate*3:
		if not takeoff:
			hero.controls.set_virtual_axis(side)
			if (lip-hero.position.x)*side <= 32.0:
				if tier == 1: await snap("nudor-labio-"+name_side)
				hero.controls.request_tap_jump()
				takeoff = true
		else:
			walk(lip - side*86)
		await tick()
		rose = rose or hero.position.y < 568
		if takeoff and rose and hero.is_on_floor(): break
	expect(takeoff and rose and hero.is_on_floor() and (lip-hero.position.x)*side > 8, label+" salto deliberado antes del borde")
	expect(hero.health == 3 and main._guardian_edges_v3.rescue_count == before, label+" salto no cobra rescate")
	lip = await near_lip(side, 3)
	var got := false
	for i in rate*3:
		walk(lip + side*78)
		await tick()
		if hero.is_on_floor() and absf(hero.position.y-arena.LEDGE_DEPTH)<2:
			got = true
			break
	expect(got and (hero.position.x-lip)*side > 30, label+" sale sin pared y aterriza en horqueta")
	expect(hero.health == 3 and main._guardian_edges_v3.rescue_count == before, label+" horqueta no cuesta salud")
	if tier == 1: await snap("nudor-horqueta-"+name_side)
	var back := false
	if got:
		hero.controls.request_tap_jump()
		for i in rate*3:
			walk(lip - side*60)
			await tick()
			if hero.is_on_floor() and hero.position.y<604 and (lip-hero.position.x)*side>8:
				back = true
				break
	expect(back and hero.health == 3, label+" vuelve de horqueta con un salto ordinario")
	if tier==1:
		# La liana lateral nunca agarra automáticamente el salto anterior.
		# Correr, saltar con arriba, trepar y soltar hacia dentro; no se
		# simula contacto ni se escribe la posición una vez dejado el labio.
		lip=await near_lip(side,3)
		for i in rate*3:
			walk(lip+side*64)
			await tick()
			if hero.is_on_floor() and absf(hero.position.y-arena.LEDGE_DEPTH)<2: break
		hero.controls.set_virtual_axis(-side)
		hero.controls.set_virtual_action(&"climb_up",true)
		hero.controls.request_tap_jump()
		var saved_vine := false
		for i in rate*2:
			await tick()
			if is_instance_valid(hero.attached_vine):
				saved_vine=true
				break
		expect(saved_vine and arena.rescue_vines.has(hero.attached_vine), label+" agarre opcional real en el codo del roble")
		if saved_vine:
			await tick(roundi(rate * 0.42))
			if tier==1: await snap("nudor-liana-"+name_side)
			hero.controls.set_virtual_action(&"climb_up",false)
			hero.controls.set_virtual_axis(-side)
			hero.controls.request_tap_jump()
			for i in rate*2:
				walk(lip-side*69)
				await tick()
				if not is_instance_valid(hero.attached_vine) and hero.is_on_floor() and (lip-hero.position.x)*side > 8: break
			expect(not is_instance_valid(hero.attached_vine) and hero.is_on_floor() and hero.position.y<604 and hero.health==3,
				label+" puede volver al macizo desde la liana sin daño")
	lip = await near_lip(side, 3)
	var boss_hp := boss.health
	var outside := false
	for i in rate*5:
		hero.controls.set_virtual_axis(side)
		await tick()
		outside = outside or (hero.position.x-lip)*side > 131 and hero.position.y > 690
		if main._guardian_edges_v3.rescue_count > before: break
	expect(outside and main._guardian_edges_v3.rescue_count == before+1, label+" atraviesa el labio y la repisa, sin teletransporte por X")
	expect(hero.health == 2 and boss.health == boss_hp, label+" caída cobra solo un corazón sin modificar rival")
	expect(hero.position.distance_to(arena.v3_rescue_position)<4 and hero.invulnerability>=1.38, label+" retorno seguro y protección")
	expect(boss.state==NudorBoss.State.SWEEP_WARNING and boss.state_seconds<0.12 and not boss.attack_bounds().has_area(),
		label+" aviso íntegro antes del siguiente ataque")
	hero.controls.set_virtual_axis(0)
	await tick(roundi(rate * 0.3))
	expect(hero.health == 2 and hero.is_on_floor(), label+" retorno estable: sin cobrar dos veces")
	lip = await near_lip(side, 1)
	for i in rate*5:
		hero.controls.set_virtual_axis(side)
		await tick()
		if hero.dead: break
	expect(hero.dead and hero.health == 0 and not arena.completed, label+" último corazón pierde, sin declarar victoria")
	main._resume()
	await tick(4)
	expect(not hero.dead and boss.adventure_tier == tier and boss.maximum_health==tier+2 and hero.position.distance_to(arena.respawn_position)<4, label+" reintento local conserva grado")
	if tier==1 and side==1:
		# La segunda rama es una elección física: salto normal a la horquilla,
		# carga por el peso de Diego y segundo salto con el impulso del bosque.
		hero.respawn(Vector2(710,598),3)
		await tick(5)
		hero.controls.request_tap_jump()
		var branch_support := false
		for i in rate*2:
			walk(790)
			await tick()
			if arena.middle_branch.carries(hero):
				branch_support = true
				break
		expect(branch_support, "la rama elevada da una ruta pisable con salto normal")
		if branch_support:
			await tick(roundi(rate*0.18))
			expect(arena.middle_branch._dip > 2.0, "rama comprime con apoyo, no sólo se pinta")
			hero.controls.request_tap_jump()
			await tick(2)
			expect(hero.velocity.y < -790, "la toma alta conserva el rebote real")

func root_contact(dodge: bool) -> void:
	await load_tier(3)
	# Dejar fallar una apertura desde la entrada (no forzar el estado/avance
	# del guardián). Sólo se sitúa el jugador para aislar el contacto al volver.
	for i in rate*31:
		if boss.returning_root and boss.state==NudorBoss.State.SWEEP_WARNING: break
		await tick()
	expect(boss.returning_root and boss.state==NudorBoss.State.SWEEP_WARNING,"genera retorno en una ronda auténtica de tres estrellas")
	var x := lerpf(boss._root_start_x,boss._root_end_x,0.50)
	hero.respawn(Vector2(x,598),3)
	hero.controls.clear_virtual()
	var taken := false
	var met := false
	var jumped := false
	var ycross := 0.0
	for i in rate*5:
		if not boss.returning_root: break
		if boss.state == NudorBoss.State.SWEEP:
			var dx := absf(boss._root_tip().x - hero.position.x)
			if not jumped and dodge and dx<95.0 and hero.is_on_floor():
				hero.controls.request_tap_jump()
				jumped = true
			if dx<14:
				met = true
				ycross = hero.position.y
		var prev := hero.health
		await tick()
		taken = taken or hero.health<prev
	expect(met,"la raíz física recorre la posición del jugador")
	if dodge:
		expect(jumped and ycross < 565 and not taken and hero.health==3,"un único salto ordinario supera la cabeza de la raíz")
	else:
		expect(taken and hero.health==2,"el nudo que regresa daña una vez a Diego de pie")
	main.queue_free()
	paused = false
	await tick(3)


func _run() -> void:
	if OS.has_environment("NUDOR_RATE"): rate = int(OS.get_environment("NUDOR_RATE"))
	Engine.physics_ticks_per_second = rate
	root.size = Vector2i(640,360) if rate==30 else Vector2i(1280,720)
	root.content_scale_size = Vector2i(1280,720)
	captures = OS.get_environment("NUDOR_CAPTURE_DIR")
	if not captures.is_empty(): DirAccess.make_dir_recursive_absolute(captures)
	sparse_render = OS.has_environment("NUDOR_STILLS_ONLY") and not captures.is_empty() and DisplayServer.get_name()!="headless"
	if sparse_render: RenderingServer.render_loop_enabled=false
	for grade in [1,2,3]:
		await load_tier(grade)
		for side in [-1,1]:
			await test_lip(grade,side)
		main.queue_free()
		paused = false
		await tick(3)
	await root_contact(false)
	await root_contact(true)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("NUDOR BORDES V3 ",rate," Hz: ",checks," comprobaciones, ",failures," fallos")
	quit(1 if failures>0 else 0)
