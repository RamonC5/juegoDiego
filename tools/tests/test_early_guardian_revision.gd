extends "res://tools/tests/test_infantil_345.gd"
## Rayos físicos, espejos, relieve y devolución voluntaria del eco. El recorrido
## completo sin recolocaciones se prueba en test_play_345 y test_infantil_345.

func _run() -> void:
	hz=30 if "--physics30" in OS.get_cmdline_user_args() else 60
	Engine.physics_ticks_per_second=hz
	root.size=Vector2i(640,360) if "--compact" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	root.content_scale_size=Vector2i(1280,720)
	for world in [3,4,5]:
		PRESETS.request(self,"world_%02d"%world,1)
		await _load_world(world)
		main.settings.classic_touch=false
		main.settings.left_handed="--mirror" in OS.get_cmdline_user_args()
		main.settings.show_touch=true
		main.touch.refresh()
		rival=(stage as CampaignBossStage).boss
		await _verify_geometry(world)
		_direction(0)
		await _unload()
	for suffix in ["", ".bak", ".tmp", ".progress", ".progress.bak", ".progress.tmp"]:
		DirAccess.remove_absolute(_save + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("RELIEVE Y ECO W3-W5 @%d: %d comprobaciones; %d fallos." % [hz,checks,failures])
	quit(0 if failures==0 else 1)


func _verify_geometry(world: int) -> void:
	await step(5)
	var points: Array[Vector2] = []
	match world:
		3: points.assign([Vector2(350,600),Vector2(500,624),Vector2(651,600)])
		4: points.assign([Vector2(277,600),Vector2(519,643),Vector2(780,600)])
		5: points.assign([Vector2(310,600),Vector2(418,624),Vector2(522,600),Vector2(628,627),Vector2(723,600)])
	for p in points:
		var query := PhysicsRayQueryParameters2D.create(Vector2(p.x,555),Vector2(p.x,p.y+70),1)
		var hit := hero.get_world_2d().direct_space_state.intersect_ray(query)
		check(not hit.is_empty() and absf((hit.get("position",Vector2.INF) as Vector2).y-p.y) < 1.0,
			"Relieve físico en (%d,%d), no rectángulo plano" % [p.x,p.y])
	if world == 3:
		for turned in [false,true]:
			var center: Vector2 = RULES.MIRRORS[0]
			var origin := RULES.SEAL
			var target := Vector2(rival.focal_x,rival.terrain.surface(rival.focal_x).x-4.0) if turned else Vector2(190,596)
			var tangent := Vector2.from_angle(rival._mirror_rotation(0,turned)+0.59)
			var reflected := (center-origin).normalized().reflect(tangent)
			check(reflected.dot((target-center).normalized()) > 0.999,"El giro del disco biseca el reflejo real")
		check(RULES._capsule_intersects_rect(Vector2(0,0),17,30,Rect2(-2,-46,4,3)),
			"El contacto sobre la coronilla erguida cuenta")
		check(not RULES._capsule_intersects_rect(Vector2(0,20),17,9,Rect2(-2,-46,4,3)),
			"Ese contacto no alcanza la cápsula agachada")
	elif world == 4:
		check(rival.terrain.surface(423).y > 0.0 and rival.terrain.surface(615).y < 0.0,
			"La inercia tiene pendientes opuestas que se pueden recorrer")
	elif world == 5:
		await _reflect_a_gem()


func _reflect_a_gem() -> void:
	await _go(320)
	var before := rival.health
	var did := false
	var fired := false
	for f in hz*30:
		if rival.state==S.ATTACK and not rival._returning and rival._echo_stop<rival._goal_x:
			var ahead := rival._gem.x-hero.position.x
			if not fired and ahead<174.0 and ahead>130.0 and hero.is_on_floor():
				fired=true
				_button(&"jump",true)
				await step(ceili(0.35*hz))
				_button(&"jump",false)
		if rival._echo_returned_by_hero:
			did=true
			break
		if rival.state==S.WARNING: fired=false
		await step(1)
	check(did and hero.velocity.y<0.0 and not hero.is_on_floor(), "Un salto real puede devolver la gema antes de tocar la geoda")
	check(did and rival.attack_boxes().is_empty() and rival.health==before,
		"El eco devuelto deja de herir sin quitar un segmento gratis")
	for f in 6*hz:
		if rival.state==S.OPEN: break
		await step(1)
	check(rival.state==S.OPEN and is_equal_approx(rival.global_position.y,rival.terrain.surface(rival.global_position.x).x),
		"Amatista se posa al recibir su eco, accesible con los mismos controles")
