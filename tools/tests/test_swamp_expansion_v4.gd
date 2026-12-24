extends "res://tools/tests/test_swamp_journey_routes.gd"
## Viaje focal completo del terreno V4 con la escena del catálogo y los
## mandos de Diego. La única colocación inicial se hace sobre suelo anterior
## a la extensión; no altera llaves, velocidad, estados ni la puerta.
var sampling:=false
var idle_steps:=0
var samples:=0
var contact_kinds:Dictionary={}
var enemy_seen:Dictionary={}
var enemy_strikes:Dictionary={}
var _last:=Vector2.ZERO
var rate:=60
var compact:=false
var live:=false

func step(count:int) -> void:
	for frame in count:
		await physics_frame
		if not sampling or not is_instance_valid(hero):continue
		samples+=1
		if hero.position.distance_to(_last)<0.2:idle_steps+=1
		_last=hero.position
		for i in hero.get_slide_collision_count():
			var hit:=hero.get_slide_collision(i)
			if hit.get_normal().y>-.55:continue
			var body:=hit.get_collider() as Node2D
			if body!=null and body.has_method("surface_y"):
				contact_kinds[String(body.get("kind"))]=true
		for enemy in stage.enemies:
			if not is_instance_valid(enemy) or not enemy.active or not enemy.has_meta(&"campaign_expansion_v4"):continue
			if enemy is BiomeEnemy:
				if enemy.get("reactive_seen"):enemy_seen[enemy.spawn_index]=true
				if enemy.action in [BiomeEnemy.Action.TELL,BiomeEnemy.Action.STRIKE]:enemy_strikes[enemy.spawn_index]=true

func _run() -> void:
	rate=int(OS.get_environment("PANTANO_V4_HZ")) if not OS.get_environment("PANTANO_V4_HZ").is_empty() else 60
	Engine.physics_ticks_per_second=rate
	compact=OS.get_environment("PANTANO_V4_COMPACT")=="1"
	live=OS.get_environment("PANTANO_V4_LIVE")=="1"
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	var filter:=int(OS.get_environment("PANTANO_V4_PHASE"))
	var one_cell:=int(OS.get_environment("PANTANO_V4_CELL")) if not OS.get_environment("PANTANO_V4_CELL").is_empty() else -1
	for phase in [1,2,3]:
		if filter!=0 and filter!=phase:continue
		var scratch:="user://swamp-v4-%d-%d-%d"%[OS.get_process_id(),phase,Time.get_ticks_usec()]
		var scene:=ForestAdventureCatalog.scene_for("world_06_level_%02d"%phase,LevelProgress.new(scratch))
		main=load(scene).instantiate()
		main.collection_progress=CollectionProgress.new(scratch+".collection")
		root.add_child(main);current_scene=main
		main.progress=LevelProgress.new(scratch)
		stage=main.stage;hero=main.player
		hero.controls.automatic_run=true;hero.controls.full_jump=true
		if not live:_isolate_fauna()
		await step(12)
		var data:Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
		var cells:Array=stage.get_meta(&"swamp_expansion_v4_cells",[])
		if not check(not data.is_empty() and cells.size()>=8 and data.chapters.size()==7,"6-%d expansión física mediante catálogo real"%phase):break
		check(stage.level_keys.size()==3 and stage.checkpoint_positions().size()==2 and stage.authored_rest_positions().size()==3 and stage.collectibles.size()+stage.DEFINITION.fragment_positions.size()==[74,80,86][phase-1],"Tres llaves, dos faroles, claros, inventario histórico intacto")
		check(stage.exit_door.position.is_equal_approx(data.goal) and not stage.exit_door.is_open and stage.collected_keys.is_empty(),"Portón único trasladado, sigue cerrado sin llaves")
		check(stage.enemies.size()==int(data.old_enemy_count)+[8,9,10][phase-1],"Fauna añadida sin reemplazar los índices anteriores")
		var optional:=0
		var supported:=0
		for item in stage.collectibles:
			if not item.has_meta(&"expansion_v4_old_position"):continue
			optional+=1
			var q:=PhysicsRayQueryParameters2D.create(item.global_position-Vector2(0,4),item.global_position+Vector2(0,180),1)
			var hit:=stage.get_world_2d().direct_space_state.intersect_ray(q)
			if not hit.is_empty():supported+=1
		check(optional>=3 and optional<=6 and optional==supported,"Premios opcionales con ID existente y apoyo físico real %d/%d"%[supported,optional])
		var species:Dictionary={}
		for enemy in stage.enemies:species[enemy.kind]=true
		check(species.size()==phase+2,"Se respetan las 3/4/5 especies de Pantano")
		if live:check(hero.collision_mask&4!=0 and stage.enemies.all(func(e):return e.is_physics_processing()),"Fauna activa, daño normal")
		var entry:float=data.start-75.0 if one_cell<0 else float(cells[one_cell].left)-70.0
		hero.respawn(Vector2(entry,600));await step(15)
		var health:=hero.health
		_route_pause_done=false
		idle_steps=0;samples=0;contact_kinds.clear();enemy_seen.clear();enemy_strikes.clear()
		_last=hero.position
		var begin:=stage.seconds
		sampling=true
		var passed:=true
		for i in cells.size():
			if one_cell>=0 and one_cell!=i:continue
			var cell:Dictionary=cells[i]
			var at:=stage.seconds
			passed=await _cross_gap(float(cell.left),float(cell.right),phase)
			check(passed,"6-%d %s %d por apoyos reales; %.2fs"%[phase,cell.mode,i,stage.seconds-at])
			if not passed:break
		if passed and one_cell<0:
			passed=await _navigate(GATE_DRIVER.approach_x(stage)) and not stage.exit_door.is_open and not stage.completed
			check(passed,"Llega por movimiento a la nueva meta, no concede llaves ni victoria")
		sampling=false
		var duration:=stage.seconds-begin
		print("MEDIDA V4 fase=%d hz=%d compact=%s fauna=%s dt=%.2fs inactivo=%.2fs apoyos=%s vida=%d→%d percepciones=%s ataques=%s"%[phase,rate,compact,live,duration,float(idle_steps)/rate,contact_kinds.keys(),health,hero.health,enemy_seen.keys(),enemy_strikes.keys()])
		if one_cell<0 and passed:
			check(duration>=105.0 and duration<=135.0,"Duración nominal de extensión 105-135 segundos, sin espera de relleno")
			check(contact_kinds.has("roll") and contact_kinds.has("sink") and (phase==3 or contact_kinds.has("tide")),"Contacto con las familias dinámicas de la fase")
			check(_route_pause_done,"Pausa física en la ampliación")
		if live:check(not hero.dead and hero.health>0 and enemy_seen.size()>0 and enemy_strikes.size()>0,"Supervivencia y ataque real de fauna V4")
		hero.controls.clear_virtual()
		if paused:paused=false
		await CLEANUP.flush(self)
		main.process_mode=Node.PROCESS_MODE_DISABLED;current_scene=null;main.queue_free()
		await process_frame;await step(4)
		for suffix in ["",".bak",".tmp",".collection",".collection.bak",".collection.tmp"]:
			if FileAccess.file_exists(scratch+suffix):DirAccess.remove_absolute(scratch+suffix)
		if not passed:break
	print("PANTANO EXPANSIÓN V4: %d comprobaciones, %d fallos"%[checks,failures]);quit(int(failures>0))
