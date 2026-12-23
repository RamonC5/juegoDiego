extends SceneTree
## Ensayo focal de los cambios de presentación 05-cristal. No sustituye
## una ruta de juego: para falsar el cierre se activa su entrada pública
## y se muestrea la colisión, pausa y restitución. El test de ruta real
## comprueba los contactos de las estaciones y las llaves.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var checks:=0
var failures:=0
var _draws:=0


func _initialize()->void:
	_run.call_deferred()


func _run()->void:
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	AudioServer.set_bus_mute(0,true)
	var count:=0
	for level in [1,2,3]:
		var save:="user://crystal-visual-contract-%d-%d"%[OS.get_process_id(),level]
		var scene:Node2D=(load("res://game/boot/campaign/world_05/level_%02d.tscn"%level) as PackedScene).instantiate()
		scene.collection_progress=CollectionProgress.new(save+".collection")
		root.add_child(scene)
		current_scene=scene
		scene.progress=LevelProgress.new(save)
		scene.player.controls.automatic_run=false
		await _tick(8)
		var stage:ForestStage=scene.stage
		for gate in stage.root_gates:
			count+=1
			await _gate(gate)
		check(await _station(stage),"5-%d: la última figura caduca incluso con estación resuelta"%level)
		# Dos nodos nuevos de ruta (si la geometría candidata está integrada)
		# no tienen cuerpo ni procesos; sus anclajes pertenecen a los suelos.
		var group:=stage.get_node_or_null("CrystalRouteDecoration")
		if stage.has_meta(&"crystal_route_variation"):
			check(is_instance_valid(group),"5-%d: decoración local instalada"%level)
			if is_instance_valid(group):
				var plans:=0
				for child in group.get_children():
					check(not child is CollisionObject2D and child.get_child_count()==0,"Cada panel es sólo tela pintada")
					if not child.has_meta(&"crystal_art_plan"):
						continue
					plans+=1
					var data:Dictionary=child.get_meta(&"crystal_art_plan")
					for item in data.anchors:
						check(item.top.y+item.length<item.floor.y and _is_floor(stage,item.floor),"Mineral suspendido anclado, termina antes del suelo real")
					if not data.rail.is_empty():
						check(_is_floor(stage,data.rail.root_a) and _is_floor(stage,data.rail.root_b),"Veta diagonal descansa en dos apoyos auténticos")
				check(plans==2,"Dos capítulos pintados, no toda la cueva repetida")
		if level==2:
			await _retention(scene)
		await _close(scene)
		check(not ResourceLoader.has_cached("res://game/assets/textures/remaster/world5.webp"),"5-%d: atlas de capítulos liberado al cerrar escena"%level)
	# Una pasada a los otros consumidores confirma que no se cargan el
	# acabado ni el reloj de dibujo de Cristal en otros mundos.
	for world in [2,3,6]:
		var entry:Dictionary=ForestAdventureCatalog.levels_for("world_%02d"%world)[1]
		var scene:Node2D=(load(entry.scene) as PackedScene).instantiate()
		scene.collection_progress=CollectionProgress.new("user://crystal-visual-guard-%d-%d"%[OS.get_process_id(),world])
		root.add_child(scene)
		current_scene=scene
		await _tick(8)
		var stage:ForestStage=scene.stage
		var valid:=true
		for mover in stage.moving_platforms:
			if "_crystal_art" in mover:
				valid=valid and mover.get("_crystal_art")==null
		for child in stage.find_children("*","AnimatableBody2D",true,false):
			if "_crystal_art" in child:
				valid=valid and child.get("_crystal_art")==null
		check(valid and stage.get_node_or_null("CrystalRouteDecoration")==null,"Mundo %d no carga ninguna decoración ni acabado Crystal"%world)
		await _close(scene)
	print("CRISTAL CIERRES Y ARTE: ",checks," comprobaciones, ",failures," fallos, portones=",count)
	quit(0 if failures==0 else 1)


func _gate(gate:ForestRootGate)->void:
	var label:=str(gate.definition.gate_id)
	gate.reset_closed()
	await _tick(3)
	check(_aligned(gate) and _wall(gate,-40) and not gate.is_open,label+" cerrado: muro real igual a su canto")
	gate.activate_station(&"__visual_contract_unknown__")
	check(gate.activated.is_empty(),label+" no abre con estación ajena")
	for s in gate.definition.stations:
		gate.activate_station(s.mechanism_id)
	await _tick(2)
	var previous:=gate._roots.position.y
	var valid:=_aligned(gate)
	var states:=0
	for i in 100:
		if gate._shape.disabled:
			break
		await _tick(1)
		states+=1
		valid=valid and _aligned(gate) and gate._roots.position.y<=previous+0.001
		previous=gate._roots.position.y
		if i==2 and not gate._shape.disabled:
			paused=true
			await _tick(7)
			valid=valid and is_equal_approx(gate._roots.position.y,previous)
			paused=false
	check(valid and states>0,label+" retira una sola hoja, colisión igual y pausa real")
	check(gate.is_open and gate._shape.disabled and not _wall(gate,-40),label+" hueco realmente libre")
	var ids:Array[StringName]=[]
	for s in gate.definition.stations:
		ids.append(s.mechanism_id)
	gate.restore_state(ids)
	await _tick(3)
	check(gate.is_open and gate._shape.disabled and _aligned(gate) and not _wall(gate,-40),label+" guardado abierto sin hoja falsa")
	gate.restore_state([])
	await _tick(3)
	check(not gate.is_open and not gate._shape.disabled and _aligned(gate) and _wall(gate,-40),label+" restitución cerrada exacta")
	for s in gate.definition.stations:
		gate.activate_station(s.mechanism_id)
	await _tick(3)
	gate.reset_closed()
	await _tick(40)
	check(not gate.is_open and not gate._shape.disabled and _aligned(gate) and is_zero_approx(gate._roots.position.y),label+" rearmar durante una retirada cancela el tween")


func _aligned(gate:ForestRootGate)->bool:
	var shape:=gate._shape.shape as RectangleShape2D
	return shape.size==Vector2(76,1280) and gate._roots.scale.is_equal_approx(Vector2.ONE) \
		and gate._roots.modulate.is_equal_approx(Color.WHITE) and absf(gate._shape.position.y+shape.size.y*0.5-gate._roots.position.y)<0.001


func _wall(gate:ForestRootGate,y:float)->bool:
	var query:=PhysicsRayQueryParameters2D.create(gate.global_position+Vector2(-45,y),gate.global_position+Vector2(45,y),1)
	var hit:=gate.get_world_2d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit.get("collider")==gate


func _station(stage:ForestStage)->bool:
	if stage.throw_targets.is_empty():
		return false
	var target:Node2D=stage.throw_targets[0]
	var seq:Array=target.get("sequence")
	if seq.is_empty() or not "_visual_note" in target:
		return false
	target.reset_to_intact()
	for note in seq:
		target.call("_play_note",note)
	if target.get("active") or target.get("_visual_note")!=seq[-1] or target.get("_strike")<=0.0:
		return false
	var clock:float=target.get("_strike")
	paused=true
	await _tick(8)
	var same:=is_equal_approx(clock,float(target.get("_strike")))
	paused=false
	await _tick(50)
	return same and is_zero_approx(float(target.get("_strike")))


func _is_floor(stage:ForestStage,p:Vector2)->bool:
	for r:Rect2 in stage.DEFINITION.ground_sections+stage.DEFINITION.recovery_platforms:
		if is_equal_approx(p.y,r.position.y) and p.x>r.position.x and p.x<r.end.x:
			return true
	return false


func _retention(scene:Node2D)->void:
	var stage:ForestStage=scene.stage
	var mover:ForestMovingPlatform
	for platform in stage.moving_platforms:
		if platform.definition.platform_id==&"cuevas_02_lift11":
			mover=platform
			break
	if not is_instance_valid(mover):
		check(false,"Falta geoda histórica cuevas_02_lift11")
		return
	# La orilla de lanzamiento, en terreno real y fuera de la cubierta.
	scene.player.respawn(Vector2(mover.definition.start_position.x-140.0,585.0))
	await _tick(20)
	_draws=0
	mover.draw.connect(_count_draw)
	var start:=mover.position
	var travel:=0.0
	for i in 90:
		await _tick(1)
		travel=maxf(travel,start.distance_to(mover.position))
	check(travel>10.0 and float(mover.get("_charge"))<0.01 and _draws<=1,"Viaje sin carga conserva movimiento y no recompone pintura")
	print("GEODA HISTÓRICA travel=",travel," redibujos=",_draws," ventana=90 ticks renderer=",DisplayServer.get_name())


func _count_draw()->void:
	_draws+=1


func _close(scene:Node2D)->void:
	await AUDIO.retire_scene(self,scene)
	await _tick(5)


func _tick(n:int)->void:
	for i in n:
		await physics_frame
		await process_frame


func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
	print("OK " if ok else "FALLO ",label)
