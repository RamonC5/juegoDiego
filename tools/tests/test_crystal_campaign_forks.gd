extends "res://tools/tests/test_crystal_touch_routes.gd"
## V2: usar los controles de pantalla, no desactivar fauna por defecto.
## Una escena por rama para que los encuentros, derrotas y vida sean
## independientes; colocación diagnóstica inicial en su entrada común.
var _route_id := ""
var _territory := Rect2()
var _own_seen: Dictionary={}
var _own_actions: Dictionary={}
var _foreign_allowed:=0
var _foreign_actions:=0
var _lane_frames:=0
var _wrong_lane_frames:=0
var _cleared_lane:=false
var _tracking:=false

func _run() -> void:
	Engine.physics_ticks_per_second = int(OS.get_environment("CRISTAL_FORK_TICKS")) if OS.has_environment("CRISTAL_FORK_TICKS") else 60
	root.size = _viewport_size()
	root.content_scale_size = root.size
	AudioServer.set_bus_mute(0,true)
	save_path="user://crystal-branches-v2-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	_live=OS.get_environment("CRISTAL_FORK_ISOLATE")!="1"
	for number in [1,2,3]:
		for high in [false,true]:
			var selector:ForestAdventureMenu=load("res://game/boot/campaign/world_05/menu.tscn").instantiate()
			selector.progress=LevelProgress.new(save_path)
			root.add_child(selector)
			current_scene=selector
			await step(5)
			selector.level_buttons[number-1].pressed.emit()
			await step(12)
			main=current_scene
			if not check(main.scene_file_path.ends_with("level_%02d.tscn"%number),"Abre aventura auténtica 5-%d"%number):
				break
			stage=main.stage
			hero=main.player
			main.progress=LevelProgress.new(save_path)
			var collection:=CollectionProgress.new(save_path+".collection")
			var level_id:String=stage.DEFINITION.level_id
			collection.register_level(level_id,stage.collection_progress._manifests.get(level_id,{}))
			stage.collection_progress=collection
			await _configure_inputs()
			var plan:Dictionary=stage.get_meta(&"crystal_campaign_forks",{})
			var sites:Array=stage.get_meta(&"campaign_fork_routes_v2",[])
			if not check(sites.size()==1 and sites[0].routes.size()==2,"Dos subaventuras en una bifurcación larga"):
				break
			var fork:Dictionary=sites[0]
			var route:Dictionary=fork.routes[int(not high)]
			var other:Dictionary=fork.routes[int(high)]
			check(not route.territory.intersects(other.territory) and fork.merge.x-fork.start.x>=3000.0,"Galerías centrales disjuntas y largas")
			check(stage.level_keys.size()==3 and stage.checkpoint_positions().size()==2 and stage.authored_rest_positions().size()==3,"Misma misión y guardados")
			check(stage.collectibles.size()+stage.fragments.size()==[74,80,86][number-1],"Mismo presupuesto opcional")
			_route_id="%s/%s"%[fork.id,route.id]
			_territory=route.territory
			_own_seen.clear()
			_own_actions.clear()
			_foreign_allowed=0
			_foreign_actions=0
			_lane_frames=0
			_wrong_lane_frames=0
			_cleared_lane=false
			var own:=stage.enemies.filter(func(e):return String(e.fork_route_id)==_route_id)
			var foreign:=stage.enemies.filter(func(e):return String(e.fork_route_id)=="%s/%s"%[fork.id,other.id])
			check(own.size()>=2 and foreign.size()>=2,"Fauna propia en ambas galerías (propia=%d, otra=%d)"%[own.size(),foreign.size()])
			if not _live:
				hero.collision_mask=1
				hero.foot_sensor.collision_mask=0
				for enemy in stage.enemies:
					enemy.set_physics_process(false)
					enemy.collision_layer=0
					enemy._stomp.collision_layer=0
					enemy._contact.monitoring=false
			hero.respawn(plan.entry)
			await step(10)
			_tracking=true
			var passed:=await _pass_independent(plan,high)
			_tracking=false
			if not check(passed and not hero.dead and hero.health>=1,"5-%d atraviesa %s y se reúne vivo (salud=%d)"%[number,route.id,hero.health]):
				break
			check(_lane_frames>100 and _foreign_allowed==0 and _wrong_lane_frames==0,"Permanece en su galería; otra fauna no tiene objetivo")
			check(not stage.exit_door.is_open and stage.collected_keys.is_empty(),"El tramo no omite las tres llaves")
			if _live:
				check(not _own_seen.is_empty() and not _own_actions.is_empty(),"Encuentro real y reacción de la fauna elegida")
				check(_foreign_actions==0,"No recibe ataques activos desde la otra galería")
				check(_masks_intact and _heals==0 and _max_invulnerability<=1.51,"Sin máscaras, curas o inmunidad añadidas")
			check(_only_touch and _events>30,"Sólo entradas táctiles reales")
			print("CRISTAL V2 ",number," ",route.id," cuadros en galería=",_lane_frames," fuera=",_wrong_lane_frames," objetivo cruzado=",_foreign_allowed," fauna vista=",_own_seen," acciones=",_own_actions," salud=",hero.health," esquivas=",_dodges)
			_input_clear()
			await _close_route()
		if failures>0:
			break
	if is_instance_valid(main):
		await _close_route()
	for suffix in ["",".collection",".collection.bak",".collection.tmp"]:
		DirAccess.remove_absolute(save_path+suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("CRISTAL DOS GALERIAS: %d comprobaciones, %d fallos, ticks=%d tamaño=%s espejo=%s fauna_viva=%s"%[
		checks,failures,Engine.physics_ticks_per_second,root.size,OS.get_environment("CRISTAL_TOUCH_MIRROR"),_live])
	quit(0 if failures==0 else 1)

func step(count:int)->void:
	for tick in count:
		await super.step(1)
		if not _tracking or not is_instance_valid(hero):
			continue
		_cleared_lane=_cleared_lane or hero.position.x>=_territory.end.x
		if _cleared_lane:
			continue
		if not _territory.has_point(hero.position):
			if hero.position.x>_territory.position.x+20 and hero.position.x<_territory.end.x-20:
				_wrong_lane_frames+=1
			continue
		_lane_frames+=1
		for actor in stage.enemies:
			if not is_instance_valid(actor) or String(actor.fork_route_id).is_empty():
				continue
			var enemy:=actor as BiomeEnemy
			if String(enemy.fork_route_id)==_route_id:
				if enemy.active and absf(enemy.position.x-hero.position.x)<450.0:
					_own_seen[enemy.spawn_index]=enemy.kind
					if enemy.action in [BiomeEnemy.Action.TELL,BiomeEnemy.Action.STRIKE,BiomeEnemy.Action.RECOVER]:
						_own_actions[enemy.spawn_index]=enemy.kind
			else:
				_foreign_allowed+=int(enemy.fork_target_allowed(hero.global_position))
				_foreign_actions+=int(enemy.action in [BiomeEnemy.Action.TELL,BiomeEnemy.Action.STRIKE])
