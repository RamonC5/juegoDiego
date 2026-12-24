extends SceneTree
## Referencia capturada ANTES de V4, en afe39f6. No regenerar la
## referencia al corregir un fallo. Prueba de carga/contrato, no recorrido.
const CLEAN:=preload("res://tools/tests/audio_cleanup.gd")
const REPLAY:=preload("res://game/features/replay/replay_progress.gd")
const BASE:="res://tools/tests/fixtures/campaign_expansion_v4_base.json"
var checks:=0
var failures:=0
var scratch:="user://v4-scope-%d"%Time.get_ticks_usec()
func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	failures+=int(not ok)
	if not ok:push_error(label)

func xy(p:Vector2,xy_row:Array)->bool:
	return absf(p.x-float(xy_row[0]))<0.051 and absf(p.y-float(xy_row[1]))<0.051

func run()->void:
	root.size=Vector2i(640,360)
	root.content_scale_size=root.size
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	var progress:=LevelProgress.new(scratch)
	for w in range(1,9):
		for n in range(1,5):
			var id:="world_%02d_level_%02d"%[w,n] if n<4 else "world_%02d_boss"%w
			var before:Dictionary=data[id]
			var scene:Node2D=(load(ForestAdventureCatalog.scene_for(id,progress,true)) as PackedScene).instantiate()
			scene.collection_progress=CollectionProgress.new(scratch+".collection")
			root.add_child(scene)
			current_scene=scene
			await physics_frame
			await physics_frame
			var stage:ForestStage=scene.stage
			var d:=stage.DEFINITION
			var ids:Array=[]
			for item in stage.collectibles+stage.fragments:ids.append(item.persistent_id)
			ids.sort()
			check(ids==before.ids,id+" todos los IDs originales")
			check(xy(d.spawn,before.spawn),id+" aparición histórica")
			if n==4:
				check(not stage.has_meta(&"campaign_expansion_v4") and is_equal_approx(d.width,float(before.width)) and xy(d.goal,before.goal),id+" arena sin ampliación")
				await CLEAN.retire_scene(self,scene)
				continue
			var ext:Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
			check(not ext.is_empty(),id+" módulo de ampliación")
			if ext.is_empty():
				await CLEAN.retire_scene(self,scene)
				continue
			check(is_equal_approx(float(ext.start),float(before.width)) and xy(ext.old_goal,before.goal) and d.width>float(before.width)+15000,id+" extensión real")
			check(stage.exit_door.position==d.goal and stage.player.exit_gate==stage.exit_door and not stage.exit_door.is_open
				and stage.get_children().filter(func(node):return node is KeyExitDoor).size()==1,id+" único portón cerrado trasladado")
			check(is_instance_valid(scene._journey_model) and scene._journey_model.corridor.anchors[3]==d.goal,id+" HUD anclado al final nuevo")
			var keys_ok:bool=stage.level_keys.size()==before.keys.size()
			for i in stage.level_keys.size():
				var k:=stage.level_keys[i]
				keys_ok=keys_ok and k.slot==int(before.keys[i][0]) and xy(k.position,before.keys[i].slice(1))
			check(keys_ok,id+" tres llaves intactas")
			var points:=stage.checkpoint_positions()
			check(points.size()==2 and stage.checkpoint_beacons.size()==2 and stage.checkpoint_sensors.size()==2,id+" exactamente dos faroles")
			check(stage.authored_rest_positions().size()==3,id+" tres claros históricos")
			for i in stage.authored_rest_positions().size():
				check(xy(stage.authored_rest_positions()[i],before.rest[i]),id+" claro histórico "+str(i))
			for i in points.size():
				var at:=points[i]
				var q:=PhysicsRayQueryParameters2D.create(at-Vector2(0,20),at+Vector2(0,40),1,[stage.player.get_rid()])
				var hit:=stage.get_world_2d().direct_space_state.intersect_ray(q)
				check(not hit.is_empty() and absf(hit.position.y-at.y)<5 and stage.checkpoint_beacons[i].position==at
					and stage.checkpoint_sensors[i].position==at-Vector2(0,80),id+" sensor y apoyo real "+str(i))
			check(points[0].x>0.20*d.goal.x and points[1].x<0.85*d.goal.x and points[1].x>points[0].x+500,id+" guardados interiores distribuidos")
			check(ext.chapters.size()>=5 and ext.chapters.size()<=8,id+" capítulos sustanciales")
			var history: Array=before.foes
			var old_ok:=int(ext.old_enemy_count)==history.size() and d.enemy_spawns.size()>=history.size()
			for i in history.size():
				var p:Vector4=d.enemy_spawns[i];var old:Array=history[i]
				old_ok=old_ok and d.enemy_kinds[i]==old[0] and absf(p.x-old[1])<.051 and absf(p.y-old[2])<.051 and absf(p.z-old[3])<.051 and absf(p.w-old[4])<.051
			check(old_ok,id+" slots y plazas antiguas")
			var species:Dictionary={}
			for kind in d.enemy_kinds:species[kind]=true
			check(species.size()==n+2 and stage.enemies.size()==d.enemy_spawns.size(),id+" progresión 3/4/5 y plazas instanciadas")
			var old_pieces:Dictionary={}
			for item:Array in before.collectibles:old_pieces[item[0]]=item
			var moved:=0
			var protected_ok:=true
			for item in stage.collectibles:
				if not old_pieces.has(item.persistent_id):continue
				var old:Array=old_pieces[item.persistent_id]
				if not xy(item.position,old.slice(1,3)):
					moved+=1
					if not item.has_meta(&"expansion_v4_old_position"):
						print("PREEXISTING SHIFT ",id," ",item.persistent_id," ",old," -> ",item.position)
					protected_ok=protected_ok and not item.crystal and old[3] in ["salto","derrape"] and item.position.x>float(before.width)
			check(moved<=6 and moved==int(ext.get("moved_rewards",0)) and protected_ok,id+" sólo redistribuye premios ordinarios con mismo ID")
			check(xy(d.secret_grove,before.secret) and xy(d.canopy_secret,before.canopy),id+" secretos históricos")
			if before.has("campaign_secret"):
				check(is_instance_valid(stage.campaign_secret) and xy(stage.campaign_secret.position,before.campaign_secret),id+" cámara secreta intacta")
			var forks:Array=stage.get_meta(&"campaign_fork_routes_v2",[])
			var same:bool=forks.size()==before.forks.size()
			for i in forks.size():
				var f:Dictionary=forks[i]
				same=same and str(f.id)==before.forks[i][0] and xy(f.start,before.forks[i][1]) and xy(f.merge,before.forks[i][2])
			check(same,id+" entradas y uniones V3")
			var walls:=stage.get_children().filter(func(node):return node is ForestPlatform and not node.visible and node.is_ground and absf(node.position.x-d.width)<1 and node.dimensions.y>=1900)
			check(walls.size()==1,id+" pared final trasladada")
			print("V4 SCOPE ",id," ancho=",d.width," capítulos=",ext.chapters.size()," fauna=",stage.enemies.size()," trasladadas=",moved," faroles=",points)
			await CLEAN.retire_scene(self,scene)
	# Compatibilidad de las marcas de otro trazado.
	var path:=scratch+".replay"
	var f:=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema_version":1,"levels":{"world_01_level_01":{"mastery":true,"time_cs":850}}}))
	f.close()
	var record:=REPLAY.new(path)
	check(record.medal("world_01_level_01") and record.historical_cs("world_01_level_01")==850 and record.best_cs("world_01_level_01")==0,"marca anterior preservada sin impedir nuevo récord")
	check(record.record("world_01_level_01",false,2000)==OK,"persistir marca V4")
	record=REPLAY.new(path)
	check(record.medal("world_01_level_01") and record.best_cs("world_01_level_01")==2000 and record.historical_cs("world_01_level_01")==850,"medalla anterior y ambas marcas conservadas")
	await CLEAN.flush(self)
	print("EXPANSIÓN V4 SCOPE ",checks," comprobaciones, ",failures," fallos")
	quit(int(failures>0))
