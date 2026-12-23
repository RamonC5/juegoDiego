extends SceneTree
## Compatible con el cierre legado de main y los tres encajes/umbral real
## de la PR de portones. No instala ni fusiona esa PR.
const MODEL := preload("res://game/features/levels/journey_progress_model.gd")
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks:=0
var failures:=0
var scratch:="user://journey-gate-%d"%OS.get_process_id()

func _initialize()->void: _run.call_deferred()

func _check(ok:bool,label:String)->bool:
	checks+=1
	failures+=int(not ok)
	if not ok: print("FALLO ",label)
	return ok

func _step(count:int=1)->void:
	for i in count:
		await physics_frame
		await process_frame

func _run()->void:
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	var physical_count:=0
	for w in range(1,9):
		for n in range(1,4):
			var id:="world_%02d_level_%02d"%[w,n]
			var scene:Node2D=(load(ForestAdventureCatalog.scene_for(id,LevelProgress.new(scratch+".p"))) as PackedScene).instantiate()
			scene.collection_progress=CollectionProgress.new(scratch+".c")
			root.add_child(scene)
			current_scene=scene
			var stage:ForestStage=scene.stage
			var hero:DiegoPlayer=scene.player
			var model:=MODEL.new()
			_check(model.setup(stage),id+" modelo en escenario real")
			for enemy:ForestEnemy in stage.enemies:
				enemy.set_physics_process(false)
			var gate:KeyExitDoor=stage.exit_door
			var physical:bool=model.current_snapshot.get("physical_gate_contract",false)
			for item:LevelKey in stage.level_keys:
				item._on_body_entered(hero)
			await _step(3)
			var collected:=model.sample()
			_check(collected.collected_key_ids.size()==3 and collected.confirmed_inserted_ids.is_empty() and not collected.completed
				and collected.route_position<1.0 and str(collected.gate_state)==("closed" if physical else "open"),id+" tres recogidas no son final")
			if physical:
				physical_count+=1
				var driver:Script=load("res://tools/tests/exit_gate_driver.gd")
				if not _check(await driver.fixture_at_approach(self,stage,hero),id+" acercamiento físico"):
					await CLEANUP.retire_scene(self,scene)
					continue
				for slot in 3:
					_check(await driver.press_slot(self,stage,hero),id+" inserción acción "+str(slot+1))
					await _step(2)
					var snap:=model.sample()
					_check(snap.confirmed_inserted_ids.size()==slot+1 and not snap.completed and snap.route_position<1.0,id+" cada encaje separado de victoria")
				for frame in 150:
					if gate.is_open: break
					await _step()
				var opened:=model.sample()
				_check(gate.is_open and str(opened.gate_state)=="open" and not opened.completed,id+" apertura real sin finalizar")
				_check(await driver.cross(self,stage,hero),id+" cruce auténtico")
				_check(gate.call("crossed_by",hero) and model.current_snapshot.completed and model.current_snapshot.route_position==1.0,id+" solo cruzar marca la salida")
			else:
				hero.global_position=stage.DEFINITION.goal+Vector2(70,-650)
				hero.velocity=Vector2.ZERO
				await _step(4)
				_check(not model.sample().completed,id+" sobrevolar no finaliza")
				hero.respawn(stage.DEFINITION.goal+Vector2(-20,0))
				await _step(8)
				_check(stage.completed and model.current_snapshot.completed and model.current_snapshot.route_position==1.0,id+" contacto legacy legítimo")
			await CLEANUP.retire_scene(self,scene)
			model=null
	print("AVANCE PORTONES: ",checks," comprobaciones, ",failures," fallos, físicas=",physical_count)
	quit(int(failures>0))
