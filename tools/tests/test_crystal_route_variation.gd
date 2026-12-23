extends "res://tools/tests/test_world_05_routes.gd"
## Falsación geométrica enfocada: arrancar antes de la cámara sólo para
## aislarla; después cada tránsito usa las entradas normales. El recorrido
## continuo desde spawn, llaves/faroles y vuelta a mapa están en la suite base.

func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	AudioServer.set_bus_mute(0,true)
	save_path = "user://crystal-variation-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	for n in range(1,4):
		main = load("res://game/boot/campaign/world_05/level_%02d.tscn" % n).instantiate()
		main.progress = LevelProgress.new(save_path)
		main.collection_progress = CollectionProgress.new(save_path+".collection")
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = main.player
		hero.controls.automatic_run = true
		hero.controls.full_jump = true
		# La comparación de geometría no atribuye victoria contra fauna.
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._stomp.collision_layer = 0
			enemy._contact.monitoring = false
		await step(6)
		var sites: Array = stage.get_meta(&"crystal_route_variation",[])
		var id := stage.DEFINITION.level_id
		check(sites.size()==2, id+" dos sitios diferenciados en escena real")
		check(stage.authored_rest_positions().size()==3 and stage.checkpoint_positions().size()==2 and stage.level_keys.size()==3,
			id+" se preservan tres claros, dos faroles y tres llaves")
		check(stage.collectibles.size()+stage.fragments.size()==[74,80,86][n-1],
			id+" mismo presupuesto opcional")
		var historical: Array = stage.collectibles.filter(func(p):return p.has_meta(&"crystal_route_reward"))
		check(historical.size()==1,id+" un cristal original trasladado al apoyo de ruta")
		for crystal in historical:
			check(not stage.collectibles.any(func(p):return p!=crystal and p.position.distance_to(crystal.position)<70.0),
				id+" el cristal histórico no se superpone con gemas comunes")
		for site: Dictionary in sites:
			var supports: Array[Node] = []
			for child in stage.get_children():
				if child is ForestPlatform and (Rect2(child.position,child.dimensions) in site.get("raised",[]) or Rect2(child.position,child.dimensions) in site.get("solid",[]) or Rect2(child.position,child.dimensions) in site.get("rescue",[]) or Rect2(child.position,child.dimensions) in site.get("ground",[])):
					supports.append(child)
			var expected: int = site.get("raised",[]).size()+site.get("solid",[]).size()+site.get("rescue",[]).size()+site.get("ground",[]).size()
			check(supports.size()==expected, "%s: todos los apoyos declarados son cuerpos físicos (%d)" % [site.id,expected])
			for support in supports:
				var shape := support.get_child(0) as CollisionShape2D
				if shape==null:
					shape = support.find_children("*","CollisionShape2D",false,false)[0] as CollisionShape2D
				check(shape.shape is RectangleShape2D and shape.shape.size==support.dimensions and not shape.disabled
					and shape.one_way_collision==not support.is_ground and support.collision_layer==1, "%s: el apoyo coincide con su rectángulo" % site.id)
			for alternate in [false,true]:
				_alternate = alternate
				hero.respawn(site.entry)
				await step(7)
				if not check(await _pass_site(site), "%s: salida real por %s" % [site.id,"alto" if alternate else "bajo"]):
					break
				check(hero.is_on_floor() and absf(hero.position.y-site.exit.y)<4.0, "%s: retoma tierra firme" % site.id)
				check(not stage.exit_door.is_open and stage.collected_keys.is_empty(), "%s: ninguna elección omite llaves" % site.id)
			check(await _return_site(site), "%s: regreso físico a la orilla inicial" % site.id)
			if site.has("crystal_reward"):
				var legacy: Vector2 = site.crystal_legacy
				var persistent := "%s/crystal/%d/%d" % [id, int(legacy.x), int(legacy.y)]
				var crystals := stage.collectibles.filter(func(p):return p.persistent_id==persistent)
				var saved := CollectionProgress.new(save_path+".collection")
				check(crystals.size()==1 and crystals[0].position==site.crystal_reward and crystals[0].taken and saved.has_item(persistent),
					"%s: mismo único ID de cristal persistido por contacto" % site.id)
		await preload("res://tools/tests/audio_cleanup.gd").retire_scene(self,main)
		main=null
	for suffix in ["",".collection",".collection.bak",".collection.tmp"]:
		DirAccess.remove_absolute(save_path+suffix)
	print("CRISTAL VARIACION: %d comprobaciones, %d fallos" % [checks,failures])
	quit(0 if failures==0 else 1)


func _return_site(site:Dictionary)->bool:
	if not await move_along(site.exit.x):
		return false
	match site.id:
		&"mica_hendida":
			if not await move_along(16560.0):
				return false
			await step(22)
			if not check(hero.is_on_floor() and absf(hero.position.y-680)<4.0,"Mica: fondo recuperable también desde la derecha"):
				return false
			if not await move_along(16485.0) or not await jump_to(16410.0,636.0) or not await jump_to(16305.0,515.0):
				return false
		&"arco_de_amatista":
			if not await move_along(site.crouch_to):
				return false
			# El mismo hueco bloquea al cuerpo erguido antes de
			# agacharse. No se toca la forma al saltarse la prueba.
			_input_axis(-1.0)
			await step(35)
			_input_clear()
			if not check(hero.position.x>31455.0 and hero.is_on_floor() and not hero.crouching,
				"Arco: el cuerpo erguido no atraviesa el techo sólido"):
				return false
			_input_down(true)
			_input_axis(-1.0)
			var under := false
			for i in 550:
				await step(1)
				if hero.position.x>31065.0 and hero.position.x<31430.0 and hero.crouching and hero.is_on_floor():
					under=true
				if hero.dead or hero.position.x<site.crouch_from:
					break
			_input_clear()
			if not under or hero.position.x>=site.crouch_from:
				return false
		&"estratos_gemelos":
			if not await move_along(14865.0) or not await jump_to(14725.0,510.0) or not await move_along(14450.0):
				return false
			await step(15)
			if not await move_along(14255.0) or not await jump_to(14120.0,522.0):
				return false
		&"tridente_de_cuarzo":
			var steps:Array=site.lower_steps.duplicate()
			steps.reverse()
			for at:Vector2 in steps:
				if not await jump_to(at.x,at.y):
					return false
		_:
			pass
	return await move_along(site.entry.x) and await _wait_floor(site.entry.y)


func _wait_floor(y:float)->bool:
	for tick in 80:
		if hero.is_on_floor() and absf(hero.position.y-y)<4.0:
			return true
		if hero.dead:
			break
		await step(1)
	return false
