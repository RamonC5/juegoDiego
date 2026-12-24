extends "res://tools/tests/test_ruins_expansion_v4.gd"
## Contrastes focales independientes; fauna aislada sólo para probar
## los mecanismos, no como sustituto del recorrido con combate vivo.
func _run()->void:
	live=false
	var hz:=int(OS.get_environment("SUPER_DIEGO_TEST_HZ"))
	Engine.physics_ticks_per_second=hz if hz in [30,60] else 60
	root.size=_viewport_size()
	root.content_scale_size=root.size
	var scratch:="user://ruinas-exp-mec-%s"%Time.get_ticks_usec()
	main=(load(ForestAdventureCatalog.scene_for("world_03_level_01",LevelProgress.new(scratch))) as PackedScene).instantiate()
	main.collection_progress=CollectionProgress.new(scratch+".collection")
	root.add_child(main)
	current_scene=main
	main.progress=LevelProgress.new(scratch)
	stage=main.stage
	hero=main.player
	_isolate_fauna()
	await _configure_controls()
	await step(16)
	var chapters:Array=stage.get_meta(&"ruins_expansion_challenges_v4",[])
	var site:Dictionary=chapters[0].obstacles[0]
	var left:Vector2=site.left
	hero.respawn(left-Vector2(45,15))
	await step(20)
	var slab:ForestMovingPlatform=site.movers[0]
	if check(await _board(slab),"Losa lastrada: embarque por contacto real"):
		var before:float=slab.position.y
		await step(ceili(0.5*Engine.physics_ticks_per_second))
		check(slab.carries(hero) and slab.position.y>before+18,"La losa desciende bajo su peso sin perder el contacto")
		var pause_at:=slab.position
		var pause_progress:float=slab.progress
		paused=true
		await step(20)
		check(slab.position.is_equal_approx(pause_at) and is_equal_approx(slab.progress,pause_progress),"Pausa detiene cuerpo, arte y carrera de la losa")
		paused=false
		await step(ceili(.4*Engine.physics_ticks_per_second))
		check(slab.carries(hero) and slab.progress>=pause_progress,"Reanudación estable")
		check(await _hop_static(left-Vector2(42,0)),"Regreso al estribo auténtico sin recolocar")
		for t in Engine.physics_ticks_per_second*3:
			if slab.progress<.05:break
			await step(1)
		check(not slab.carries(hero) and slab.progress<.05,"Al liberar peso la losa vuelve a su cota")
	var press:Node2D=chapters.back().obstacles[1].press
	hero.respawn(press.position+Vector2(-108,-15))
	await step(20)
	_set_down(true)
	for i in Engine.physics_ticks_per_second*4:
		await step(1)
		if press.open_progress>=.96:break
	_input_clear()
	check(press.open_progress>=.96,"Disco real: eleva la hoja de prensa")
	var health:=hero.health
	if check(await _walk(press.position.x,false),"Entrar bajo prensa abierta"):
		await step(ceili(5.2*Engine.physics_ticks_per_second))
		check(hero.health==health and not hero.dead and press.open_progress>.26,"Retén físico: la hoja no aplasta la cápsula al cerrar")
		check(await _walk(press.position.x+155,false),"Salida del retén mediante los mandos")
		await step(ceili(1.1*Engine.physics_ticks_per_second))
		check(press.open_progress<.08 and not press.collision.disabled,"Al despejar, la hoja recupera la colisión")
	var rock:Node2D=chapters[2].obstacles[0].rock
	var direction:float=signf(rock.end_x-rock.source_x)
	hero.respawn(rock.position+Vector2(rock.source_x+direction*190,-15))
	await step(20)
	health=hero.health
	var warning:=false
	var moving:=false
	for i in Engine.physics_ticks_per_second*6:
		await step(1)
		warning=warning or rock.state==1
		moving=moving or rock.state==2
		if hero.health<health:break
	check(warning and moving,"Piedra avisa antes de rodar")
	check(hero.health==health-1 and rock._hit,"Contacto barrido con la piedra real quita exactamente un corazón")
	var after:=hero.health
	await step(ceili(.7*Engine.physics_ticks_per_second))
	check(hero.health==after,"Una sola lesión por pasada de piedra")
	var info:Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
	var reward:Vector2=info.chapters[1].reward
	var items:=stage.collectibles.filter(func(item):return not item.taken and item.position.distance_to(reward)<2.0)
	if check(items.size()==1,"Premio común histórico trasladado a repisa alta"):
		var item:ForestCollectible=items[0]
		var id:String=item.persistent_id
		hero.respawn(reward+Vector2(-50,165))
		await step(20)
		check(await _walk(reward.x+45,false) and not item.taken,"Andar debajo no concede la pieza")
		check(await _hop_static(reward+Vector2(0,35)) and item.taken and main.collection_progress.has_item(id),"Doble salto deliberado alcanza y persiste el ID original")
	_input_clear()
	await CLEANUP.retire_scene(self,main)
	print("MECANISMOS RUINAS V4: %d comprobaciones, %d fallos."%[checks,failures])
	quit(0 if failures==0 else 1)
