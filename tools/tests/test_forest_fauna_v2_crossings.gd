extends "res://tools/tests/test_forest_route.gd"
## Cruces obligatorios completos por sus siete barrancos reales (1+3+3).
## Una preparación independiente por plaza, 300 px antes de la verdadera
## orilla; cápsula y suelo comprobados. Después solo se usan mandos reales
## del jugador, sin editar reloj de lianas, física, salud ni fauna.
## El conductor muestrea cada paso FÍSICO; 30/60 son cadencias de render.
## No pretende reemplazar una partida de inicio a meta.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")

var label := ""
var seen_rope := {}
var last_vine:Node2D
var last_hp:=3
var hits:=0
var ticks:=0
var observed_defeats: Dictionary = {}

func step(count: int) -> void:
	for i in count:
		await physics_frame
		if not is_instance_valid(hero):
			continue
		ticks+=1
		if hero.health!=last_hp:
			print("HIT ",label," tick=",ticks," p=",hero.global_position," hp=",last_hp,"→",hero.health," action=",hero._action)
			hits+=maxi(0,last_hp-hero.health)
			last_hp=hero.health
		if is_instance_valid(hero.attached_vine) and hero.attached_vine!=last_vine:
			print("GRIP ",label," tick=",ticks," rope=",hero.attached_vine.global_position," p=",hero.global_position," hp=",hero.health)
			seen_rope[hero.attached_vine.get_instance_id()]=true
		last_vine=hero.attached_vine


func _terrain_supported() -> bool:
	if not hero.is_on_floor():
		return false
	for i in hero.get_slide_collision_count():
		var collision:=hero.get_slide_collision(i)
		var floor_body:=collision.get_collider() as CollisionObject2D
		if floor_body!=null and (floor_body.collision_layer & 1)!=0 and collision.get_normal().dot(Vector2.UP)>.60:
			return true
	return false


func _record_defeat(actor: ForestEnemy, by_throw: bool) -> void:
	observed_defeats[actor.spawn_index]={"thrown":by_throw,"p":hero.global_position,"enemy":actor.global_position}


func _cross(crossing: ForestVineCrossing) -> bool:
	var first:ForestSwingingVine=crossing.vines[0]
	var approach:=crossing.global_position.x+ForestVineCrossing.FIRST_VINE_X-85.0
	if not await ground_to(approach): return false
	var grabbed:=false
	for frame in 360:
		var target_x:=minf(first.grip_global_position().x,crossing.global_position.x+1800.0)
		var d:=target_x-hero.global_position.x
		hero.controls.set_virtual_axis(signf(d) if absf(d)>10.0 else 0.0)
		if hero.is_on_floor() and frame%15==0:
			hero.controls.request_tap_jump()
		await step(1)
		if hero.attached_vine==first:
			grabbed=true
			break
		if hero.dead:return false
	if not grabbed: print("FAIL INIT ",label);return false
	hero.controls.set_virtual_axis(1.0)
	for index in range(1,crossing.vines.size()):
		var current:ForestSwingingVine=crossing.vines[index-1]
		var following:ForestSwingingVine=crossing.vines[index]
		var launched:=false
		for f in 480:
			if hero.attached_vine!=current:break
			if hero._vine_jump_lock<=0.0 and hero._vine_attach_offset.length()<2.0 and _rope_intercept(current,following):
				hero.controls.request_tap_jump()
				await step(1)
				launched=true
				break
			await step(1)
		if not launched: print("FAIL LAUNCH ",label," index=",index," p=",hero.global_position);return false
		var caught:=false
		for f in 145:
			await step(1)
			if hero.attached_vine==following:
				caught=true
				break
			if hero.dead:break
		if not caught: print("FAIL TRANSFER ",label," index=",index," p=",hero.global_position," knot=",following.grip_global_position());return false
		hero.controls.set_virtual_axis(1.0)
		await step(14)
	# Trepar físicamente la última cuerda antes de saltar permite superar
	# el labio alto de algunas orillas. Usa la maniobra normal del juego.
	var final_vine:ForestSwingingVine=crossing.vines.back()
	hero.controls.set_virtual_action(&"climb_up",true)
	for f in 140:
		if hero.vine_climb_distance>=160.0 or hero.attached_vine!=final_vine:break
		await step(1)
	hero.controls.set_virtual_action(&"climb_up",false)
	print("FINAL PRE ",label," p=",hero.global_position," climb=",hero.vine_climb_distance," attached=",hero.attached_vine==final_vine)
	if hero.attached_vine!=final_vine:return false
	for f in 480:
		if final_vine.grip_velocity.x>80 and final_vine.angle>.18:break
		await step(1)
	var shore:=crossing.global_position.x+ForestVineCrossing.RAVINE_RIGHT+60.0
	hero.controls.request_tap_jump()
	await step(1)
	var extra:=false
	for f in 220:
		await step(1)
		if hero.is_on_floor() and hero.global_position.x>shore:
			if _terrain_supported():
				hero.controls.clear_virtual()
				return true
			# Un pisotón real puede dar un rebote sobre la criatura;
			# esperamos suelo, no lo contamos como final adelantado.
			hero.controls.set_virtual_axis(0.0)
		if hero.dead:break
		if not extra and not hero.is_on_floor() and hero.jumps_used==1 and hero.global_position.x<shore+90.0 and (hero.velocity.y>100.0 or (f>10 and absf(hero.velocity.x)<50.0)):
			hero.controls.request_tap_jump()
			extra=true
			print("DOUBLE ",label," p=",hero.global_position," v=",hero.velocity)
		if f%20==0:print("FLIGHT ",label," p=",hero.global_position," v=",hero.velocity," grounded=",hero.is_on_floor())
	hero.controls.clear_virtual()
	print("FAIL FINAL ",label," p=",hero.global_position," v=",hero.velocity," hp=",hero.health)
	return false


func _free_shore(at: Vector2) -> bool:
	var q:=PhysicsShapeQueryParameters2D.new()
	q.shape=hero.body_collision.shape
	q.transform=Transform2D(0.0,at+hero.body_collision.position-Vector2(0,1.0))
	q.collision_mask=1
	q.exclude=[hero.get_rid()]
	var floor_ray:=PhysicsRayQueryParameters2D.create(at-Vector2(0,4),at+Vector2(0,5),1)
	var space:=stage.get_world_2d().direct_space_state
	return space.intersect_shape(q,1).is_empty() and not space.intersect_ray(floor_ray).is_empty()


func _run() -> void:
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	var scratch:="user://forest-qa-crossings-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	var only_phase:=int(OS.get_environment("QA_PHASE"))
	var only_cross:=int(OS.get_environment("QA_CROSS"))
	var passed_total:=0
	var expected_total:=0
	for phase in [1,2,3]:
		if only_phase and phase!=only_phase:
			continue
		var expected:=1 if phase==1 else 3
		for index in range(expected):
			if only_cross and index+1!=only_cross:
				continue
			expected_total+=1
			label="1-%d liana %d"%[phase,index+1]
			var path:=ForestAdventureCatalog.scene_for("world_01_level_%02d"%phase,LevelProgress.new(scratch+".p"))
			main=(load(path) as PackedScene).instantiate()
			main.collection_progress=CollectionProgress.new(scratch+".c")
			root.add_child(main)
			current_scene=main
			stage=main.stage
			hero=main.player
			seen_rope.clear()
			last_vine=null
			last_hp=hero.health
			hits=0
			ticks=0
			await step(8)
			if not check(stage.vine_crossings.size()==expected,label+" · barrancos de autoría conservados"):
				await CLEANUP.retire_scene(self,main)
				hero=null
				continue
			var crossing:ForestVineCrossing=stage.vine_crossings[index]
			var begin:=crossing.global_position+Vector2(ForestVineCrossing.FIRST_VINE_X-85.0-300.0,600.0)
			if not check(_free_shore(begin),label+" · cápsula y apoyo inicial real antes de la orilla"):
				await CLEANUP.retire_scene(self,main)
				hero=null
				continue
			var initial_mask:=hero.collision_mask
			var initial_feet_mask:=hero.foot_sensor.collision_mask
			var old_count:=stage.enemies.size()
			observed_defeats.clear()
			for actor in stage.enemies:
				actor.defeated.connect(_record_defeat)
			hero.respawn(begin)
			hero.controls.full_jump=true
			hero.controls.automatic_run=true
			await step(6)
			check(hero.is_on_floor() and hero.global_position.distance_to(begin)<3 and hero.health==3
				and hero.invulnerability==0.0 and initial_mask!=1 and old_count>0
				and stage.enemies.all(func(e):return is_instance_valid(e) and e.is_physics_processing()),
				label+" · salud y todas las criaturas de escena activa; sin máscara ni inmunidad de prueba")
			var passed:=await _cross(crossing)
			var full:=passed and seen_rope.size()==crossing.vines.size() and _terrain_supported() and not hero.dead
			check(full,label+" · cinco agarres distintos y aterrizaje real más allá del barranco")
			check(hits==0 and hero.health==3 and hero.invulnerability==0.0,label+" · contrajuego sin perder corazones ni recibir curación")
			check(hero.collision_mask==initial_mask and hero.foot_sensor.collision_mask==initial_feet_mask
				and stage.enemies.size()==old_count and stage.defeated_enemies==observed_defeats.size()
				and observed_defeats.size()<old_count and observed_defeats.values().all(func(e):return not e.thrown),
				label+" · censo y máscaras íntegros; solo derrotas físicas observadas por señal normal")
			print("DERROTAS REALES ",label," ",observed_defeats)
			passed_total+=int(full and hits==0 and hero.health==3)
			print("RESULT ",label," passed=",passed," hp=",hero.health," hits=",hits," grips=",seen_rope.size()," p=",hero.global_position)
			await CLEANUP.retire_scene(self,main)
			paused=false
			await process_frame
			hero=null
			last_vine=null
	check(passed_total==expected_total and expected_total>0,"Cruces físicos completos "+str(passed_total)+"/"+str(expected_total))
	await CLEANUP.flush(self)
	for suffix in [".p",".c",".p.bak",".c.bak",".p.tmp",".c.tmp"]:
		if FileAccess.file_exists(scratch+suffix):
			DirAccess.remove_absolute(scratch+suffix)
	print("BOSQUE · SIETE BARRANCOS VIVOS: %d comprobaciones, %d fallos, %d/%d cruces."%[checks,failures,passed_total,expected_total])
	quit(int(failures>0))
