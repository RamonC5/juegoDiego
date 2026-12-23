extends SceneTree
## Censo exacto del APK base y geometría real de las nuevas formaciones.
## No ajusta estados ni cuerpos de enemigos para fabricar un emplazamiento.
const CLEANUP:=preload("res://tools/tests/audio_cleanup.gd")
const LAYOUT:=preload("res://game/features/enemies/fauna/coral_fauna_layout.gd")
var checks:=0
var failures:=0
var rate:=60.0

func _initialize()->void:
	_run.call_deferred()

func _check(ok:bool,label:String)->bool:
	checks+=1
	failures+=int(not ok)
	if not ok:print("FALLO ",label)
	return ok

func _ticks(count:int)->void:
	for i in count:
		await physics_frame
		await process_frame

func _box_clear(stage:CoralStage,at:Vector2,size:Vector2,excluded:Array[RID]=[])->bool:
	var shape:=RectangleShape2D.new()
	shape.size=size
	var query:=PhysicsShapeQueryParameters2D.new()
	query.shape=shape
	query.transform=Transform2D(0.0,at)
	query.collision_mask=1
	query.exclude=excluded
	return stage.get_world_2d().direct_space_state.intersect_shape(query,1).is_empty()

func _ground_hit(stage:CoralStage,at:Vector2,half:float)->Dictionary:
	for dx:float in [0.0,-half*.9,half*.9]:
		var ray:=PhysicsRayQueryParameters2D.create(at+Vector2(dx,-3),at+Vector2(dx,65),1)
		var result:=stage.get_world_2d().direct_space_state.intersect_ray(ray)
		if not result.is_empty() and Vector2(result.normal).y<-.55:return result
	return {}

func _same_census(a:Dictionary,b:Dictionary)->bool:
	if a.size()!=b.size():return false
	for kind in a:
		if not b.has(kind) or int(a[kind])!=int(b[kind]):return false
	return true

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--fps="):rate=float(arg.trim_prefix("--fps="))
	Engine.physics_ticks_per_second=int(rate)
	root.size=Vector2i(640,360) if args.has("--compacto") else Vector2i(1280,720)
	root.content_scale_size=root.size
	var baseline:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tools/tests/fixtures/coral_relief_scope.json"))
	var scratch:="user://coral-relief-fauna-%d"%Time.get_ticks_usec()
	for phase in [1,2,3]:
		var id:="world_02_level_%02d"%phase
		var path:=ForestAdventureCatalog.scene_for(id,LevelProgress.new(scratch+".p"))
		var game:Node=(load(path) as PackedScene).instantiate()
		game.collection_progress=CollectionProgress.new(scratch+".c")
		root.add_child(game)
		current_scene=game
		await _ticks(4)
		var stage:CoralStage=game.stage
		var fauna:Dictionary={}
		var predators:Dictionary={}
		var wet_count:=0
		var ground_count:=0
		var slope_count:=0
		var predator_count:=0
		for enemy:ForestEnemy in stage.enemies:
			fauna[enemy.kind]=int(fauna.get(enemy.kind,0))+1
			var native:=enemy as BiomeEnemy
			if not LAYOUT._relief_at(stage,enemy.global_position.x,enemy._half_width+10.0):continue
			var collider:=enemy.get_child(0) as CollisionShape2D
			var box:=collider.shape as RectangleShape2D
			var clear:=_box_clear(stage,collider.global_position,box.size-Vector2(2,2),[enemy.get_rid()])
			_check(clear,"%s %s x%.0f cuerpo no enterrado pos=%s"%[id,enemy.kind,enemy._home.x,enemy.global_position])
			if enemy.is_flyer():
				wet_count+=1
				var water:=native.get("water") as CoralWater
				_check(is_instance_valid(water) and native.global_position.y<=water.floor_y_at(native.global_position.x)+2.0 and collider.global_position.y>=water.play_surface_y(collider.global_position.x)," %s %s x%.0f permanece en medio nadable"%[id,enemy.kind,enemy._home.x])
			else:
				ground_count+=1
				var hit:=_ground_hit(stage,enemy.global_position,enemy._half_width)
				_check(not hit.is_empty(),"%s %s x%.0f apoyo real bajo patas"%[id,enemy.kind,enemy._home.x])
				if not hit.is_empty() and absf(Vector2(hit.normal).x)>.12:slope_count+=1
		for hunter in stage.hunters:
			predators[hunter.kind]=int(predators.get(hunter.kind,0))+1
			if not LAYOUT._relief_at(stage,(hunter.limits.x+hunter.limits.y)*.5,(hunter.limits.y-hunter.limits.x)*.5+70.0):continue
			predator_count+=1
			_check(hunter._pose_fits(hunter.global_position,hunter.direction),"%s %s x%.0f cápsula anatómica libre"%[id,hunter.kind,hunter.home.x])
			_check(hunter._domain(hunter.global_position,hunter.direction).distance_to(hunter.global_position)<3.0,"%s %s x%.0f dominio físico"%[id,hunter.kind,hunter.home.x])
		var expect:Dictionary=baseline.phases[str(phase)]
		_check(_same_census(fauna,expect.fauna),id+" censo exacto "+str(fauna)+" vs "+str(expect.fauna))
		_check(_same_census(predators,expect.hunters),id+" predadores exactos "+str(predators)+" vs "+str(expect.hunters))
		print("CORAL_FAUNA_RELIEVE ",phase," fauna=",fauna," predadores=",predators," puestos_agua=",wet_count," apoyos=",ground_count," pendientes=",slope_count," predadores_relieve=",predator_count)
		await CLEANUP.retire_scene(self,game)
	await CLEANUP.flush(self)
	print("CORAL FAUNA RELIEVE: %d comprobaciones, %d fallos · %.0f"%[checks,failures,rate])
	quit(int(failures>0))
