extends "res://tools/tests/test_ruins_tactical_routes.gd"
## Regresión de la queja de Ramón: el malvado debe reducir distancia real
## hacia el jugador observable en ambos sentidos, no sesgar una patrulla.
## Bancos del selector, sin cambiar territorio/colliders/temporizador de
## la criatura. Se aíslan sólo otros encuentros para medir el suyo.
## El controlador del héroe recibe ejes, salto y doble salto normales.

func _run() -> void:
	root.size = Vector2i(640, 360) if OS.has_environment("SUPER_DIEGO_RUINS_REACTIVE_COMPACT") else Vector2i(1280,720)
	root.content_scale_size = root.size
	var scratch := "user://ruins-reactive-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	for phase in [1,2,3]:
		await _open(progress, scratch, phase)
		if phase == 1:
			await _living_scene()
		var fixtures := [18,6,9] if phase == 1 else ([11,5] if phase == 2 else [11])
		for index in fixtures:
			var actor := stage.enemies[index] as BiomeEnemy
			for side in [-1,1]:
				await _side(actor, float(side), phase)
		if phase == 1:
			await _anchored()
			await _occluded_and_loss()
			await _late_aim()
			await _inversion(stage.enemies[6])
		elif phase == 2:
			await _gallery_refuge(stage.enemies[5])
		else:
			await _inversion(stage.enemies[11])
		await _close_room()
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await CLEAN.flush(self)
	print("RUINAS · PERSECUCIÓN REACTIVA REAL: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _living_scene() -> void:
	# Sin aislar una sola instancia: comprobar también la reacción en
	# la escena tal como entra por selector, con todo su censo activo.
	var actor := stage.enemies[18] as BiomeEnemy
	hero.respawn(Vector2(actor._home.x+235.0,600.0),3)
	hero.invulnerability=0.0
	hero.controls.clear_virtual()
	await _step(8)
	var before := actor.global_position.x
	var census := stage.enemies.size()
	var active := true
	for foe in stage.enemies:
		active = active and is_instance_valid(foe) and foe.is_physics_processing() and foe.active
	_check(active and census==25, "3-1 vivo: 25 enemigos activos, sin retirar cuerpos")
	for i in 200:
		await _step(1)
		if _seen(actor) and actor.global_position.x>before+22.0: break
	var turn_x := actor.global_position.x
	var hero_x := hero.global_position.x
	hero.controls.set_virtual_axis(0.12)
	await _step(34)
	hero.controls.clear_virtual()
	_check(_seen(actor) and actor.global_position.x>turn_x+16.0 and hero.global_position.x>hero_x+8.0 and hero.health==3,
		"3-1 vivo: Arcilón avanza %.2fpx mientras Diego retrocede %.2fpx con todo el reparto" % [actor.global_position.x-turn_x,hero.global_position.x-hero_x])


func _seen(actor: BiomeEnemy) -> bool:
	return bool(actor.get("ruins_seen"))


func _side(actor: BiomeEnemy, side: float, phase: int) -> void:
	var scarab := bool(actor.get("_scarab"))
	var offset := side * (float(actor.design.reach) + 65.0)
	if scarab:
		# La galería derecha es más estrecha: mantener espacio legal
		# delante de la criatura para observar un avance y no su retirada.
		offset = -175.0 if side < 0.0 else 215.0
	await _isolated_start(actor, offset)
	var label := "%d:%d %s %s" % [phase,actor.spawn_index,actor.kind,"izquierda" if side < 0.0 else "derecha"]
	var ticks := 0
	while ticks < 220 and not _seen(actor):
		await _step(1)
		ticks += 1
	var before := actor.global_position
	var hero_before := hero.global_position
	var count := int(actor.get("ruins_perception_scans"))
	if not _check(_seen(actor) and actor.action == BiomeEnemy.Action.ROAM and hero.health == 3,
			label+": detección anterior a la preparación, cuerpo y objetivo jugables"):
		return
	var initial_distance := absf(hero.position.x - actor.position.x)
	hero.controls.set_virtual_axis(side * 0.12)
	var moving_ticks := 0
	for i in 75:
		await _step(1)
		moving_ticks += 1
		if i == 35:
			hero.controls.clear_virtual()
		if actor.action != BiomeEnemy.Action.ROAM:
			break
	hero.controls.clear_virtual()
	var actual := side * (actor.global_position.x - before.x)
	var hero_delta := side * (hero.global_position.x - hero_before.x)
	var distance := absf(hero.position.x - actor.position.x)
	var scans := int(actor.get("ruins_perception_scans")) - count
	# El cambio tiene que ser desplazamiento físico del actor, no una
	# variable de IA. El héroe también se ha movido con mandos reales.
	_check(actual > (5.0 if scarab and side > 0 else 15.0) and hero_delta > 5.0
		and actual > hero_delta * (0.50 if scarab and side > 0 else 0.90) and hero.health == 3,
		"%s: criatura avanza %.2fpx, Diego retrocede %.2fpx, distancia %.2f→%.2f" % [label,actual,hero_delta,initial_distance,distance])
	var max_scans := ceili(float(moving_ticks) / float(Engine.physics_ticks_per_second) * 10.0) + 2
	var bounds: Vector2 = actor.call("_pursuit_limits")
	_check(scans <= max_scans and actor.position.x >= bounds.x-2.0 and actor.position.x <= bounds.y+2.0,
		label+": percepción acotada %d/%d y límites reales" % [scans,max_scans])


func _anchored() -> void:
	var actor := stage.enemies[1] as BiomeEnemy
	for side in [-1.0,1.0]:
		await _isolated_start(actor,side * 95.0)
		var before := actor.global_position.x
		var detected := false
		for i in 180:
			await _step(1)
			if _seen(actor):
				detected=true
				break
		await _step(12)
		_check(actor.design.movement == "anchor" and detected and absf(actor.global_position.x-before)<1.0
			and actor._direction == side and hero.health==3,
			"vasija anclada: orienta pico al lado %.0f sin trasladar el pedestal" % side)


func _occluded_and_loss() -> void:
	var actor := stage.enemies[2] as BiomeEnemy
	await _isolated_start(actor,256.0)
	var strikes := actor.strike_count
	var blocked := not bool(actor.call("_clear",actor.call("_source"),actor.call("_player_center")))
	await _step(42)
	_check(blocked and not _seen(actor) and actor.strike_count == strikes and hero.health == 3,
		"3-1: la piedra real intercepta visión y no concede ataque")
	actor = stage.enemies[18]
	await _isolated_start(actor,235.0)
	for i in 180:
		await _step(1)
		if _seen(actor): break
	if not _check(_seen(actor),"3-1: avista objetivo antes de la huida"): return
	hero.controls.set_virtual_axis(1.0)
	await _step(24)
	var visible_before := _seen(actor)
	# Anticipar cámara no ciega los ojos de la criatura: conservar
	# seguimiento cercano con LOS, cancelar solo el golpe no legible.
	var actor_x := actor.position.x
	var strikes_before := actor.strike_count
	main.set_process(false)
	main._camera.position = actor.position + Vector2(1700.0,0.0)
	main._camera.force_update_scroll()
	await _step(38)
	hero.controls.clear_virtual()
	main.set_process(true)
	_check(visible_before and _seen(actor) and actor.position.x>actor_x+40.0
		and actor.action!=BiomeEnemy.Action.TELL and actor.strike_count==strikes_before and hero.health==3,
		"3-1: un perseguidor próximo sigue con LOS aunque la cámara anticipada lo recorte, sin emitir ataque oculto")


func _inversion(actor: BiomeEnemy) -> void:
	await _isolated_start(actor, float(actor.design.reach)+65.0)
	var before := actor.position.x
	for i in 240:
		await _step(1)
		if _seen(actor) and actor.position.x > before+34.0: break
	if not _check(actor.position.x>before+30.0 and _seen(actor),"inversión %s: aproximación inicial hacia la derecha" % actor.kind): return
	hero.controls.set_virtual_axis(-1.0)
	for i in 100:
		await _step(1)
		if hero.position.x-actor.position.x<160.0:break
	var moved_left := 0.0
	var seen_left := false
	var last := actor.position.x
	hero.controls.set_virtual_action(&"jump",true)
	for i in 130:
		await _step(1)
		if i==14: hero.controls.set_virtual_action(&"jump",false)
		if i==25: hero.controls.set_virtual_action(&"jump",true)
		if i==50: hero.controls.set_virtual_action(&"jump",false)
		if not is_instance_valid(actor) or hero.dead or hero.health<3: break
		if _seen(actor) and actor.action in [BiomeEnemy.Action.ROAM,BiomeEnemy.Action.TELL,BiomeEnemy.Action.RECOVER] and hero.position.x<actor.position.x-50.0:
			seen_left=true
			moved_left += maxf(0.0,last-actor.position.x)
		last=actor.position.x
		if hero.position.x<actor.position.x-210.0: break
	hero.controls.clear_virtual()
	if not _check(is_instance_valid(actor) and hero.health==3 and hero.position.x<actor.position.x-50.0,
		"inversión %s: Diego pasa físicamente al lado contrario con doble salto" % ("vivo" if is_instance_valid(actor) else "pisado")):
		return
	for i in 280:
		await _step(1)
		if not is_instance_valid(actor) or hero.dead: break
		if _seen(actor) and actor.action in [BiomeEnemy.Action.ROAM,BiomeEnemy.Action.TELL,BiomeEnemy.Action.RECOVER] and hero.position.x<actor.position.x:
			seen_left=true
			moved_left += maxf(0.0,last-actor.position.x)
		last=actor.position.x
		if moved_left>35.0:break
	_check(seen_left and moved_left>30.0 and hero.health==3 and actor._direction<0.0,
		"inversión %s: vuelve a perseguir a Diego a la izquierda, avance real %.2fpx sin golpe oculto" % [actor.kind,moved_left])


func _gallery_refuge(actor: BiomeEnemy) -> void:
	await _isolated_start(actor,215.0)
	hero.controls.set_virtual_axis(1.0)
	for i in 100:
		await _step(1)
		if hero.position.x >= PLAN.GALLERY_REFUGE_X + 40.0: break
	hero.controls.clear_virtual()
	await _step(45)
	_check(hero.position.x>PLAN.GALLERY_REFUGE_X and hero.health==3 and not _seen(actor)
		and float(actor.get("ruins_memory"))==0.0 and actor.position.x<=PLAN.GALLERY_LIMITS.y+0.1,
		"3-2: el escarabajo deja de perseguir al entrar en el nicho óptico y no amplía su corredor")


func _late_aim() -> void:
	var actor := stage.enemies[18] as BiomeEnemy
	await _isolated_start(actor,100.0)
	if not _check(await _wait_tell(actor), "3-1: la vasija prepara un soplo con gesto visible"): return
	var old := actor.aimed_at
	while actor.action==BiomeEnemy.Action.TELL and actor.remaining>0.33:
		await _step(1)
	var body_gesture := actor._visual.action_tell
	var no_predictor: bool = actor._trace.is_empty() and actor._attacks.is_empty() and actor.call("_natural_tell")
	hero.controls.set_virtual_axis(0.18)
	for i in 40:
		await _step(1)
		if actor.action != BiomeEnemy.Action.TELL:break
	hero.controls.clear_virtual()
	if not _check(actor.action==BiomeEnemy.Action.STRIKE and actor.aimed_at.distance_to(old)>6.0
		and body_gesture>0.2 and no_predictor and hero.health==3,
		"3-1: cambio visible tardío actualiza objetivo hasta soplar; sin traza ni daño en TELL (%.2fpx)" % actor.aimed_at.distance_to(old)):
		return
	await _step(2)
	if not _check(not actor._attacks.is_empty(),"3-1: el proyectil físico nace al emitir"):return
	var launch_x := float(Vector2(actor._attacks[0].velocity).x)
	var fixed := true
	var samples := 0
	hero.controls.set_virtual_axis(-0.75)
	for i in 50:
		await _step(1)
		if actor._attacks.is_empty():break
		samples+=1
		fixed=fixed and is_equal_approx(float(Vector2(actor._attacks[0].velocity).x),launch_x)
	hero.controls.clear_virtual()
	_check(samples>=3 and fixed,"3-1: desplazamiento posterior del héroe no modifica impulso horizontal (%d muestras)" % samples)
