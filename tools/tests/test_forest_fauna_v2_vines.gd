extends "res://tools/tests/test_forest_route.gd"
## Contrajuego local en las primeras lianas de 1-2 y 1-3. Todos los enemigos
## de las escenas permanecen vivos y procesando, sin cambiar colisiones,
## inmunidad ni reloj. Una única colocación inicial en suelo real, 300 px
## antes de la aproximación. Después, solo mandos y agarres auténticos.
## El objetivo NO es acreditar el recorrido completo: se prueba la ventana
## de espera, el agarre, la permanencia y el rearme al volver a tierra.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var cadence := 60.0


func _initial_ground(at: Vector2) -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = hero.body_collision.shape
	q.transform = Transform2D(0.0,at+hero.body_collision.position-Vector2(0,1))
	q.collision_mask = 1
	q.exclude = [hero.get_rid()]
	var floor_ray := PhysicsRayQueryParameters2D.create(at-Vector2(0,4),at+Vector2(0,5),1)
	var space := stage.get_world_2d().direct_space_state
	return space.intersect_shape(q,1).is_empty() and not space.intersect_ray(floor_ray).is_empty()


func _actions_nearby() -> Dictionary:
	var actions := {}
	for enemy in stage.enemies:
		if is_instance_valid(enemy) and enemy is BiomeEnemy and enemy.active:
			actions[enemy.get_instance_id()]=enemy.action
	return actions


func _new_tell(before: Dictionary, after: Dictionary) -> bool:
	for id in after:
		if after[id]==BiomeEnemy.Action.TELL and before.get(id,BiomeEnemy.Action.ROAM)!=BiomeEnemy.Action.TELL:
			return true
	return false


func _episode(number: int, scratch: String) -> void:
	var label := "1-%d primera liana real" % number
	var path := ForestAdventureCatalog.scene_for("world_01_level_%02d"%number,LevelProgress.new(scratch+".p"))
	main=(load(path) as PackedScene).instantiate()
	main.collection_progress=CollectionProgress.new(scratch+".c")
	root.add_child(main)
	current_scene=main
	stage=main.stage
	hero=main.player
	await step(8)
	var crossing:ForestVineCrossing=stage.vine_crossings[0]
	var first:ForestSwingingVine=crossing.vines[0]
	var approach:=crossing.global_position.x+ForestVineCrossing.FIRST_VINE_X-85.0
	var foe:BiomeEnemy
	for e in stage.enemies:
		if e is BiomeEnemy and e.kind=="velaluz" and absf(e._home.x-approach)<90:
			foe=e
			break
	var begin:=Vector2(approach-300,600)
	if not check(is_instance_valid(foe) and _initial_ground(begin),label+" · plaza auténtica, cápsula y suelo libres"):
		await CLEANUP.retire_scene(self,main)
		return
	var initial_mask:=hero.collision_mask
	var initial_feet_mask:=hero.foot_sensor.collision_mask
	var initial_count:=stage.enemies.size()
	hero.respawn(begin)
	await step(6)
	hero.controls.full_jump=true
	hero.controls.automatic_run=true
	check(hero.is_on_floor() and hero.global_position.distance_to(begin)<3 and hero.health==3 and hero.invulnerability==0.0
		and initial_mask!=1 and stage.enemies.all(func(e):return is_instance_valid(e) and e.is_physics_processing()),
		label+" · aproximación con salud, daño, máscaras y todos los enemigos reales")
	var near_x:=approach-100.0
	check(await walk_to(near_x) and hero.is_on_floor(),label+" · camina hasta la orilla anterior sin saltar al aviso")
	for n in ceili(cadence*3.0):
		if foe.action==BiomeEnemy.Action.STRIKE and foe.forest_plan_locked:
			break
		await step(1)
	var at:=hero.global_position
	check(foe.action==BiomeEnemy.Action.STRIKE and foe.forest_plan_locked and hero.health==3
		and not is_instance_valid(hero.attached_vine),label+" · espera picado físico sobre orilla antes de agarrar")
	var lock_target:Vector2=foe.forest_attack_plan.get("target",Vector2.INF)
	var old_count:=foe.strike_count
	for n in ceili(cadence*3.0):
		if foe.action==BiomeEnemy.Action.RECOVER:
			break
		hero.controls.set_virtual_axis(-1.0 if hero.global_position.x>at.x-100.0 else 0.0)
		await step(1)
	hero.controls.clear_virtual()
	check(foe.action==BiomeEnemy.Action.RECOVER and foe.strike_count==old_count and hero.health==3
		and hero.global_position.x<at.x-90.0 and foe.forest_attack_plan.get("target",Vector2.ZERO)==lock_target,
		label+" · esquiva el picado comprometido en tierra, no lo elimina por el agarre")
	# Aprovecha la recuperación real (no se acelera el reloj).
	check(await walk_to(approach),label+" · llega a la primera cuerda en recuperación")
	for n in ceili(cadence*3.0):
		var target_x:=minf(first.grip_global_position().x,crossing.global_position.x+1800.0)
		var dx:=target_x-hero.global_position.x
		hero.controls.set_virtual_axis(signf(dx) if absf(dx)>10.0 else 0.0)
		if hero.is_on_floor() and n%maxi(1,roundi(cadence/6.0))==0 				and not (foe.action==BiomeEnemy.Action.STRIKE and foe.forest_plan_locked):
			hero.controls.request_tap_jump()
		await step(1)
		if hero.attached_vine==first:
			break
	hero.controls.clear_virtual()
	var grabbed:=hero.attached_vine==first
	check(grabbed and hero.health==3 and hero.invulnerability==0.0,label+" · agarre auténtico sin perder vida")
	if not grabbed:
		await CLEANUP.retire_scene(self,main)
		paused=false
		return
	var count_begin:=foe.strike_count
	var previous:=_actions_nearby()
	var no_new_warning:=true
	var still_attached:=true
	var seen_during:=false
	var first_feet:=hero.global_position
	var max_shift:=0.0
	var began:=Engine.get_physics_frames()
	for n in ceili(cadence*3.0):
		await step(1)
		var current:=_actions_nearby()
		no_new_warning=no_new_warning and not _new_tell(previous,current)
		previous=current
		still_attached=still_attached and hero.attached_vine==first
		seen_during=seen_during or foe.forest_seen
		max_shift=maxf(max_shift,hero.global_position.distance_to(first_feet))
		if hero.dead or not still_attached:
			break
	var elapsed:=float(Engine.get_physics_frames()-began)/float(Engine.physics_ticks_per_second)
	check(still_attached and max_shift>20.0 and elapsed>=2.9,label+" · cuerda oscila físicamente ≥3s con Diego agarrado")
	check(foe.strike_count==count_begin and no_new_warning and seen_during and hero.health==3 and hero.invulnerability==0.0,
		label+" · sin NUEVO ataque mientras lo ve en transferencia obligatoria, no inmunidad")
	if is_instance_valid(hero.attached_vine):
		hero.controls.set_virtual_axis(-1.0)
		for n in ceili(cadence*2.5):
			if first.grip_velocity.x < -70.0:
				break
			await step(1)
		hero.controls.request_tap_jump()
		await step(1)
		for n in ceili(cadence*2.5):
			var target_x:=approach-160.0
			var stopping:=hero.velocity.x*absf(hero.velocity.x)/2200.0
			hero.controls.set_virtual_axis(clampf((target_x-hero.global_position.x-stopping)/28.0,-1.0,1.0))
			await step(1)
			if hero.is_on_floor() and hero.global_position.x<crossing.global_position.x+ForestVineCrossing.RAVINE_LEFT:
				break
	hero.controls.clear_virtual()
	check(hero.is_on_floor() and not is_instance_valid(hero.attached_vine) and hero.health==3,label+" · suelta, vuelo y aterrizaje reales en orilla")
	await walk_to(near_x)
	for n in ceili(cadence*3.0):
		if foe.action==BiomeEnemy.Action.TELL:
			break
		await step(1)
	check(foe.action==BiomeEnemy.Action.TELL and hero.is_on_floor() and hero.health==3,
		label+" · desde tierra vuelve a avisar; no es refugio permanente")
	check(hero.collision_mask==initial_mask and hero.foot_sensor.collision_mask==initial_feet_mask
		and stage.enemies.size()==initial_count and stage.defeated_enemies==0 and hero.invulnerability==0.0,
		label+" · se conservan todas las criaturas, salud y máscaras de contacto")
	print("LÍNEA Liana ",number," retenida ",elapsed," s; mueve ",max_shift," px; strikes durante agarre ",count_begin,"→",foe.strike_count,"; salud ",hero.health)
	await CLEANUP.retire_scene(self,main)
	paused=false
	await process_frame
	hero=null


func _run() -> void:
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fps="):
			cadence=float(arg.trim_prefix("--fps="))
	var scratch:="user://forest-qa-vines-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	for number in [2,3]:
		await _episode(number,scratch)
	await CLEANUP.flush(self)
	for suffix in [".p",".c",".p.bak",".c.bak",".p.tmp",".c.tmp"]:
		if FileAccess.file_exists(scratch+suffix):
			DirAccess.remove_absolute(scratch+suffix)
	print("FAUNA BOSQUE · LÍNEA DE LIANAS: %d comprobaciones, %d fallos."%[checks,failures])
	quit(int(failures>0))
