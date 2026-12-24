extends SceneTree
## Verifica el nuevo reparto físico de la fauna sobre el mapa real.
## Ningún actor se recoloca en este banco; se inspecciona el spawn de juego.
const CLEANUP:=preload("res://tools/tests/audio_cleanup.gd")
const SITES:=preload("res://game/features/enemies/fauna/coral_v9_fauna_sites.gd")
var checks:=0
var failures:=0
var rate:=60.0

func _initialize()->void:
	_run.call_deferred()

func _check(ok:bool,label:String)->void:
	checks+=1
	failures+=int(not ok)
	if not ok:
		print("FALLO ",label)

func _ticks(count:int)->void:
	for i in count:
		await physics_frame
		await process_frame

func _body_clear(stage:CoralStage,enemy:ForestEnemy)->bool:
	var collider:=enemy.get_child(0) as CollisionShape2D
	var box:=RectangleShape2D.new()
	box.size=(collider.shape as RectangleShape2D).size-Vector2(2,2)
	var query:=PhysicsShapeQueryParameters2D.new()
	query.shape=box
	query.transform=collider.global_transform
	query.collision_mask=1
	query.exclude=[enemy.get_rid()]
	var collisions:=stage.get_world_2d().direct_space_state.intersect_shape(query,2)
	if not collisions.is_empty():
		for collision:Dictionary in collisions:
			print("COLLISION ",enemy.kind," home=",enemy._home," pos=",enemy.position," shape=",collider.global_position," collider=",collision.collider.name," collider pos=",collision.collider.position," sample floor=",stage.surface_floor_at(enemy.position.x))
	return collisions.is_empty()

func _has_floor(stage:CoralStage,enemy:ForestEnemy)->bool:
	for dx:float in [0.0,-enemy._half_width*.82,enemy._half_width*.82]:
		var foot:=enemy.global_position+Vector2(dx,0)
		var ray:=PhysicsRayQueryParameters2D.create(foot+Vector2(0,-4),foot+Vector2(0,100),1)
		ray.exclude=[enemy.get_rid()]
		var hit:=stage.get_world_2d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty() and Vector2(hit.normal).y<-.55:
			return true
	return false

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--fps="):rate=float(arg.trim_prefix("--fps="))
	Engine.physics_ticks_per_second=int(rate)
	root.size=Vector2i(640,360) if args.has("--compacto") else Vector2i(1280,720)
	root.content_scale_size=root.size
	var scratch:="user://coral-v9-fauna-%d"%Time.get_ticks_usec()
	for phase in [1,2,3]:
		var id:="world_02_level_%02d"%phase
		var path:=ForestAdventureCatalog.scene_for(id,LevelProgress.new(scratch+".p"))
		var game:Node=(load(path) as PackedScene).instantiate()
		game.collection_progress=CollectionProgress.new(scratch+".c")
		var before:=Time.get_ticks_msec()
		root.add_child(game)
		current_scene=game
		await _ticks(4)
		var stage:CoralStage=game.stage
		_check(SITES.active(stage),id+" V9 real")
		var habitats:Dictionary=stage.get_meta(&"coral_v9_enemy_habitats",{})
		var census:Dictionary={}
		var pred_count:Dictionary={}
		var surfaces:=0
		var dives:=0
		var breaches:=0
		var breach_volumes: Dictionary = {}
		var giants:=0
		var ext:Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
		var threshold:=stage.DEFINITION.spawn.x+(stage.DEFINITION.goal.x-stage.DEFINITION.spawn.x)*.2
		var old_threshold:float=threshold
		if not ext.is_empty():
			old_threshold=stage.DEFINITION.spawn.x+(Vector2(ext.old_goal).x-stage.DEFINITION.spawn.x)*.2
		for enemy:ForestEnemy in stage.enemies:
			var kind:=enemy.kind
			census[kind]=int(census.get(kind,0))+1
			var h:String=habitats.get(enemy.spawn_index,"")
			var native:=enemy as BiomeEnemy
			var label:="%s %s %.0f [%s]"%[id,kind,enemy.position.x,h]
			_check(not h.is_empty(),label+" hábitat registrado")
			_check(_body_clear(stage,enemy),label+" cuerpo sin penetración")
			if enemy.is_flyer():
				var water:=native.get("water") as CoralWater
				_check(is_instance_valid(water) and water.water_column_contains(native._source(),1.0),label+" agua real")
				if h=="rompiente":
					breaches+=1
					breach_volumes[water.get_instance_id()]=true
					_check(kind=="brincamar" and not bool(native.get("deep_ambush")),label+" salida aérea")
				else:
					dives+=1
					_check(is_instance_valid(water) and water.sealed,label+" refugio submarino")
			else:
				_check(_has_floor(stage,enemy),label+" apoyo real")
				var water:=stage.water_at(enemy.global_position.x)
				if h=="superficie":
					surfaces+=1
					_check(water==null or native._source().y<water.surface_y(),label+" cuerpo seco")
				else:
					dives+=1
					_check(is_instance_valid(water) and water.water_column_contains(native._source(),1.0),label+" suelo bajo agua")
				if enemy._height>=100.0:
					giants+=1
			if (phase==2 and kind=="erifaro") or (phase==3 and kind=="tintapop"):
				# Las plazas V9/V2 conservan la introducción de su aventura
				# original; no reproyectar el 20% después de añadir capítulos.
				var gate:float=old_threshold if not ext.is_empty() and enemy.spawn_index<int(ext.old_enemy_count) else threshold
				_check(enemy.patrol.x-float(native.design.reach)>=gate,label+" ni el alcance nuevo empieza antes del 20% de su autoría")
		for hunter in stage.hunters:
			pred_count[hunter.kind]=int(pred_count.get(hunter.kind,0))+1
			var label:="%s %s %.0f"%[id,hunter.kind,hunter.position.x]
			var free := hunter._pose_fits(hunter.global_position,hunter.direction)
			if not free:
				for contact:Dictionary in stage.get_world_2d().direct_space_state.intersect_shape(hunter._shape_query(hunter.global_position,hunter.direction),2):
					print("PRED_COLLISION ",hunter.kind," home=",hunter.home," pos=",hunter.global_position," collider=",contact.collider.name," collider pos=",contact.collider.position)
			_check(free,label+" cápsula física")
			_check(hunter._domain(hunter.global_position,hunter.direction).distance_to(hunter.global_position)<3.0,label+" dominio agua real")
		_check(census.size()==phase+2,id+" repertorio 3/4/5")
		_check(surfaces>0 and dives>0 and breaches>=2 and breach_volumes.size()>=2,id+" alternancia real en distintos canales")
		if phase>1:
			var newcomer:String=SITES.SPECIES[3 if phase==2 else 4]
			for kind:String in census:
				if kind!=newcomer:
					_check(int(census[newcomer])>int(census[kind]),id+" predominio real de "+newcomer+" sobre "+kind)
		# Delta explícita: cuatro guardias de las dos bifurcaciones V2,
		# más los índices adicionales declarados por Costa V4.
		var forks:Array=[4,0,0,0,0] if phase==1 else [3,0,0,1,0] if phase==2 else [2,0,0,2,0]
		var additions:Array=[[3,3,2,0,0],[2,2,2,4,0],[1,1,2,2,4]][phase-1]
		for i in 5:
			var wanted:int=int(SITES.CENSUS[phase-1][i])+int(forks[i])+(int(additions[i]) if not ext.is_empty() else 0)
			_check(int(census.get(SITES.SPECIES[i],0))==wanted,id+" censo V9 + V2 + V4 "+str(SITES.SPECIES[i]))
		var added_hunters:Array=stage.get_meta(&"coral_expansion_v4_hunters",[])
		_check(added_hunters.size()<=1 and added_hunters.all(func(row:Dictionary)->bool:return (phase==2 and row.kind=="jelly") or (phase==3 and row.kind=="shark")),
			id+" no introduce otro tipo de depredador")
		for kind:String in SITES.HUNTERS[phase-1]:
			var amount:=added_hunters.filter(func(row:Dictionary)->bool:return row.kind==kind).size()
			_check(int(pred_count.get(kind,0))==int(SITES.HUNTERS[phase-1][kind])+amount,id+" predadores "+kind)
		if phase==2:_check(giants==1,id+" pinza gigante preservada")
		print("CORAL_V9_FAUNA ",phase," fauna=",census," predadores=",pred_count," superficie=",surfaces," buceo=",dives," rompientes=",breaches," gigantes=",giants," refugios=",stage.shelters.size()," carga_ms=",Time.get_ticks_msec()-before)
		await CLEANUP.retire_scene(self,game)
	await CLEANUP.flush(self)
	print("CORAL V9 FAUNA: %d comprobaciones, %d fallos · %.0f"%[checks,failures,rate])
	quit(int(failures>0))
