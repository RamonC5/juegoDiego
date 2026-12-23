extends "res://tools/tests/test_volcan_reactive_pursuit.gd"
## V7: jump input, actual pursuit, no artificial damage, position or AI.
func _run() -> void:
	root.size = Vector2i(640,360) if OS.has_environment("SUPER_DIEGO_VOLCAN_REACTIVE_COMPACT") else Vector2i(1280,720)
	root.content_scale_size = root.size
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="): Engine.physics_ticks_per_second = int(arg.trim_prefix("--ticks="))
	dt = 1.0/float(Engine.physics_ticks_per_second)
	var scratch := "user://volcan-v7-air-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	for phase in [1,2,3]:
		await _open(progress,scratch,phase)
		var flyer: BiomeEnemy
		for enemy in stage.enemies:
			if enemy is BiomeEnemy and enemy.kind == "cenizal":
				flyer = enemy
				break
		if _check(is_instance_valid(flyer), "8-%d: plaza Cenizal real" % phase):
			await _encounter(flyer,phase)
		await _close_room()
	await CLEAN.flush(self)
	print("VOLCÁN V7 ALTURA: %d comprobaciones, %d fallos · %d Hz" % [checks,failures,Engine.physics_ticks_per_second])
	quit(int(failures > 0))


func _encounter(actor: BiomeEnemy, phase: int) -> void:
	var label := "Cenizal 8-%d" % phase
	await _isolated_start(actor,135.0)
	# Colocación inicial en suelo de autoría; a partir de aquí solo mandos.
	var floor_x := actor._home.x+135.0
	var probe := PhysicsRayQueryParameters2D.create(stage.to_global(Vector2(floor_x,actor._home.y-10.0)),stage.to_global(Vector2(floor_x,actor._home.y+310.0)),actor.TERRAIN_MASK)
	var hit := stage.get_world_2d().direct_space_state.intersect_ray(probe)
	if not _check(not hit.is_empty(),label+" · apoyo auténtico bajo Diego"):return
	hero.respawn(stage.to_local(Vector2(hit.position)),3)
	hero.invulnerability=0.0
	await _step(8)
	var acquired := false
	for i in ceili(3.0/dt):
		await _step(1)
		if _seen(actor) and is_finite(float(actor.get("reactive_air_ceiling_y"))):
			acquired=true
			break
	if not _check(acquired,label+" · adquiere visión real y techo"):return
	var ceiling := float(actor.get("reactive_air_ceiling_y"))
	var original := actor.position
	var top := actor.position.y
	var rise := 0.0
	var travel := 0.0
	var samples := 0
	var reachable := false
	var second := false
	var min_hero := hero.global_position.y
	var start_hero := hero.global_position.y
	hero.controls.automatic_run = false
	hero.controls.set_virtual_action(&"jump", true)
	for i in ceili(2.4/dt):
		var prev := actor.position
		var old_action := actor.action
		var dx := actor.global_position.x-hero.global_position.x
		hero.controls.set_virtual_axis(signf(dx) if absf(dx)>23.0 else 0.0)
		if i==ceili(.12/dt):hero.controls.set_virtual_action(&"jump",false)
		if not second and not hero.is_on_floor() and hero.jumps_used==1 and hero.velocity.y>10:
			hero.controls.set_virtual_action(&"jump",true)
			second=true
		await _step(1)
		min_hero=minf(min_hero,hero.global_position.y)
		if not actor.active:break
		if _seen(actor) or float(actor.get("reactive_memory"))>0.0:
			samples+=1
			top=minf(top,actor.position.y)
			travel=maxf(travel,absf(actor.position.x-original.x))
			if old_action in [BiomeEnemy.Action.ROAM,BiomeEnemy.Action.TELL] and actor.action in [BiomeEnemy.Action.ROAM,BiomeEnemy.Action.TELL]:
				rise=maxf(rise,prev.y-actor.position.y)
			reachable=reachable or (hero.global_position.y <= actor.global_position.y-actor._stomp_height+actor._stomp.top_tolerance and absf(hero.global_position.x-actor.global_position.x)<=actor._stomp.half_width+10.0)
		if hero.dead:break
	hero.controls.clear_virtual()
	_check(samples>=ceili(.2/dt) and top>=ceiling-1.0 and rise<1.01,label+" · no aumenta altura al perseguir ni preparar")
	_check(travel>10.0,label+" · continúa persecución lateral")
	_check((second and start_hero-min_hero>145.0) or not actor.active,label+" · saltos de física real")
	_check(not actor.active and hero.health == 3 and not hero.dead,label+" · pisotón real, derrota sin perder un corazón")
	print("V7_VOLCAN ",label," techo=",ceiling," menor_y=",top," ascenso=",rise," avance=",travel," salto=",start_hero-min_hero," sensor=",reachable," eliminado=",not actor.active," vida=",hero.health)
