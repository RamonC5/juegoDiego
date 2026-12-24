extends "res://tools/tests/test_swamp_route_with_fauna.gd"
## Encuentros nuevos sin aislar fauna ni máscaras; una colocación inicial
## en tierra por ensayo focal. Navegación con el conductor de esquivas
## histórico y las nuevas secuencias físicas de V4.
var sampling:=false
var _seen:Dictionary={}
var _action:Dictionary={}
var rate:=60

func step(count:int) -> void:
	for frame in count:
		await physics_frame
		if not sampling:continue
		for enemy in stage.enemies:
			if not is_instance_valid(enemy) or not enemy.active or not enemy.has_meta(&"campaign_expansion_v4") or not enemy is BiomeEnemy:continue
			if bool(enemy.get("reactive_seen")):_seen[enemy.spawn_index]=true
			if enemy.action in [BiomeEnemy.Action.TELL,BiomeEnemy.Action.STRIKE]:_action[enemy.spawn_index]=true

func _run() -> void:
	rate=int(OS.get_environment("PANTANO_V4_HZ")) if not OS.get_environment("PANTANO_V4_HZ").is_empty() else 60
	Engine.physics_ticks_per_second=rate
	var compact:=OS.get_environment("PANTANO_V4_COMPACT")=="1"
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	var filter:=int(OS.get_environment("PANTANO_V4_PHASE"))
	for phase in [1,2,3]:
		if filter!=0 and filter!=phase:continue
		var scratch:="user://swamp-v4-live-%d-%d"%[Time.get_ticks_usec(),phase]
		var entry:=ForestAdventureCatalog.scene_for("world_06_level_%02d"%phase,LevelProgress.new(scratch))
		main=load(entry).instantiate();main.collection_progress=CollectionProgress.new(scratch+".collection")
		root.add_child(main);current_scene=main;main.progress=LevelProgress.new(scratch)
		stage=main.stage;hero=main.player
		hero.controls.automatic_run=true;hero.controls.full_jump=true
		await step(15)
		var cells:Array=stage.get_meta(&"swamp_expansion_v4_cells",[])
		var data:Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
		check(hero.collision_mask&4!=0 and stage.enemies.all(func(e):return e.is_physics_processing()),"6-%d fauna, contacto y daño activos"%phase)
		# R2 brotes con Nenúflig; M4 copa con su Nenúflig y Raizanco
		# en la plaza siguiente; D6 Turbiona de superficie en raudal.
		var idx:int=[1,4,6][phase-1]
		var cell:Dictionary=cells[idx]
		hero.respawn(Vector2(float(cell.left)-74,600));await step(14)
		var health:=hero.health
		_seen.clear();_action.clear();_route_pause_done=true;_jumps_avoiding=0;_track_damage();sampling=true
		var passed:=await _cross_gap(float(cell.left),float(cell.right),phase)
		if passed and phase==2:passed=await _navigate(float(data.start)+14330)
		if passed and phase==3:
			var next:Dictionary=cells[idx+1]
			passed=await _cross_gap(float(next.left),float(next.right),phase)
		sampling=false
		check(passed and not hero.dead and hero.health>0,"6-%d cruce con fauna real y salida física"%phase)
		check(_seen.size()>0 and _action.size()>0,"6-%d nuevos enemigos detectan y ejecutan ataques"%phase)
		print("V4 VIVO %d: salud %d→%d, perciben %s, atacan %s, impactos %d"%[phase,health,hero.health,_seen.keys(),_action.keys(),_damage_count])
		check(not stage.exit_door.is_open and stage.collected_keys.is_empty(),"No regala misiones ni altera el inventario")
		hero.controls.clear_virtual();await CLEANUP.flush(self)
		main.process_mode=Node.PROCESS_MODE_DISABLED;current_scene=null;main.queue_free();await process_frame;await step(3)
	print("PANTANO FAUNA V4 %dHz compacto=%s: %d comprobaciones, %d fallos"%[rate,compact,checks,failures]);quit(int(failures>0))
