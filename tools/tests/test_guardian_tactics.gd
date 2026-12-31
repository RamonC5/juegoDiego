extends "res://tools/tests/test_early_guardian_roles.gd"
## Escenas y físicas reales; la colocación inicial aísla la lectura de la arena.
## No cambia el resultado sin golpe; la victoria y los tiros están en otras suites.

const EARLY := preload("res://game/features/bosses/campaign_boss_early.gd")
const LATE := preload("res://game/features/bosses/campaign_boss_late.gd")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	await _load_world(1)
	await _root_seam()
	await _unload()
	await _load_world(2)
	await _wake()
	await _unload()
	await _load_world(3)
	await _both_reflectors()
	await _unload()
	await _load_world(4)
	await _ice_bend()
	await _unload()
	await _load_world(5)
	await _echo()
	await _unload()
	await _load_world(6)
	await _trunk_weight()
	await _unload()
	await _load_world(7)
	await _top_of_lift()
	await _unload()
	await _load_world(8)
	await _steam_choice()
	await _unload()
	for suffix in ["", ".bak", ".tmp", ".progress", ".progress.bak", ".progress.tmp"]:
		DirAccess.remove_absolute(_save + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("TÁCTICAS GUARDIANES: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _root_seam() -> void:
	var arena := stage as ForestBossStage
	var boss := arena.boss
	var charged := false
	var x0 := boss.position.x
	for tick in Engine.physics_ticks_per_second*12:
		if boss.state == NudorBoss.State.SWEEP:
			charged = true
		if boss.state == NudorBoss.State.OPEN: break
		await step(1)
	check(charged and boss.position.x < x0-420 and absf(boss.position.x-boss._trees[0].position.x-boss.BODY_CLEARANCE)<1.0,
		"La embestida recorre físicamente el claro hasta chocar contra el árbol, no una horquilla")
	await step(24)
	check(boss.crown.enabled and boss.health == boss.maximum_health and not boss.attack_bounds().has_area(),
		"El impacto real baja la copa sin regalar daño; no se solapan ataque y apertura")
	arena.respawn_player()
	check(not boss.crown.enabled and not boss.root_jammed and boss.attempts==1, "La copa y el punto seguro se rearman al reintentar")


func _wake() -> void:
	# Contrato actual: la pinza anuncia dirección y un salto real deja atrás el carril.
	check(await preload("res://tools/tests/corazan_reef_probes_v2.gd").surf(self,stage as CoralBossStage,hero),
		"Sobre arena firme el aviso precede la carrera; un salto permite esquivar la pinza")


func _both_reflectors() -> void:
	await _ruins()


func _ice_bend() -> void:
	var boss: EARLY = (stage as CampaignBossStage).boss
	var entered := false
	var crossed_slope := false
	var harmful := false
	for f in 600:
		if boss.state == CampaignBoss.State.ATTACK:
			entered = true
			harmful = harmful or not boss.attack_boxes().is_empty()
			if boss.position.x < 643.0 and boss.position.x > 412.0:
				crossed_slope = crossed_slope or is_equal_approx(boss.position.y,boss.terrain.surface(boss.position.x).x)
		if boss.state==CampaignBoss.State.OPEN: break
		await step(1)
	check(entered and crossed_slope and harmful, "La carga se desplaza por la depresión física, incluso sin mover a Diego")
	check(boss.state==CampaignBoss.State.OPEN and is_equal_approx(boss.position.x,boss.ICE_LEFT) and boss.attack_boxes().is_empty(),
		"Ventisquín golpea el banco real y deja de hacer daño")
	check(boss.health==boss.maximum_health,"Chocar contra la nieve no regala un golpe")


func _echo() -> void:
	var boss: EARLY=(stage as CampaignBossStage).boss
	var shot := false
	var returning := false
	var harmless := true
	for f in 650:
		if boss.state == CampaignBoss.State.ATTACK:
			shot = shot or (not boss._returning and not boss.attack_boxes().is_empty())
			if boss._returning:
				returning=true
				harmless=harmless and boss.attack_boxes().is_empty()
		if boss.state==CampaignBoss.State.OPEN: break
		await step(1)
	check(shot and returning and harmless, "El eco visible sale peligroso, la geoda lo devuelve sin daño a Diego")
	check(boss.state==CampaignBoss.State.OPEN and boss.actor.visible and boss.health==boss.maximum_health,
		"También se puede esperar la caída, sin memorizar figuras ni oír una secuencia")
	stage.respawn_player()
	check(boss.state==CampaignBoss.State.INTRO and not boss._returning,"El reintento limpia la dirección de la gema")



func _dodge_opening(boss: LATE) -> void:
	for tick in Engine.physics_ticks_per_second*4:
		if boss.state == CampaignBoss.State.WARNING: break
		await step(1)
	var mark := boss.focal_x
	hero.controls.automatic_run = true
	hero.controls.set_virtual_axis(-1)
	for tick in Engine.physics_ticks_per_second:
		if hero.position.x < 76: break
		await step(1)
	hero.controls.set_virtual_axis(0)
	check(absf(mark-boss.focal_x)<0.1 and hero.position.x<mark-70,"La huella advierte sin perseguir a Diego")
	for tick in Engine.physics_ticks_per_second*8:
		if boss.state == CampaignBoss.State.OPEN: break
		await step(1)
	check(boss.state==CampaignBoss.State.OPEN and not boss.struck and hero.health==hero.maximum_health,
		"Esquiva antes de una apertura sin daño gratuito")

func _trunk_weight() -> void:
	var boss: LATE = (stage as CampaignBossStage).boss
	await _dodge_opening(boss)
	check(not boss.trapping and boss.health == boss.maximum_health,"Quedar agotado no atribuye un contacto falso a la cesta")
	stage.respawn_player()
	check(not boss.trapping and boss.elements.loaded_charge == 0.0, "El tronco se nivela al reintentar")
	# Caso positivo independiente: preparar al jugador sobre el cuerpo del
	# balancín y dejar que física, peso y punta articulada produzcan el contacto.
	hero.respawn(Vector2(591,480))
	var actual_tail := false
	var tilted := false
	for tick in Engine.physics_ticks_per_second*12:
		await step(1)
		tilted = tilted or boss.elements.is_on_trunk() and absf(boss.elements.tilt)>0.06
		actual_tail = actual_tail or boss._tail_in_basket
		if boss.state==CampaignBoss.State.OPEN: break
	check(tilted and actual_tail and boss.trapping,"El peso del jugador inclina el tronco; el contacto de la cola atrapa la cesta")
	check(boss._opening_time()>[4.0,3.5,3.0][boss.adventure_tier-1]*boss.assistance(),"Un atrapado real prolonga la oportunidad")

func _top_of_lift() -> void:
	var boss: LATE = (stage as CampaignBossStage).boss
	await _dodge_opening(boss)
	check(not boss.passed and not boss.caught and boss._landing.distance_to(boss.actor.global_position)<1.0,
		"El ave queda sobre roca pisable sin tener que encadenar anillas")
	stage.respawn_player()
	check(not boss.passed and not boss.caught and boss.can_ride_wind(),"Se rearma la térmica")

func _steam_choice() -> void:
	var boss := (stage as CampaignBossStage).boss
	for tick in Engine.physics_ticks_per_second*4:
		if boss.state == CampaignBoss.State.WARNING: break
		await step(1)
	check(boss.attack=="wave" and boss.health==boss.maximum_health,"La primera brasa se anuncia antes de causar daño")
	var both:=false
	for tick in Engine.physics_ticks_per_second*9:
		if boss.state==CampaignBoss.State.ATTACK and boss.attack_boxes().size()==2: both=true
		if boss.state==CampaignBoss.State.OPEN: break
		await step(1)
	check(both and boss.state==CampaignBoss.State.OPEN and boss.health==boss.maximum_health,"Dos brasas separadas; enfriarse no quita vida por sí solo")
	check(boss._stomp.global_position.y>484.0 and absf(boss.actor.rotation)>0.7,"La tapa volcada queda al alcance del salto simple")
	stage.respawn_player()
	check(boss.get("closed")==0,"Sin presión heredada al volver")
