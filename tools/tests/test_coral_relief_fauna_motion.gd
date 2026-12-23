extends "res://tools/tests/test_coral_relief_fauna.gd"
## Llegada física a enemigos de capítulos, con brazada real; no modifica
## la posición de las criaturas ni su estado de combate/temporizadores.
func _motion_case(stage:CoralStage,hero:DiegoPlayer,kind:String)->bool:
	for actor:ForestEnemy in stage.enemies:
		if actor.kind!=kind or not LAYOUT._relief_at(stage,actor._home.x,actor._half_width):continue
		var enemy:=actor as BiomeEnemy
		var water:=enemy.get("water") as CoralWater
		if not is_instance_valid(water):continue
		var support:=_ground_hit(stage,enemy.global_position,enemy._half_width) if not enemy.is_flyer() else {}
		if not enemy.is_flyer():print("CORAL_CANDIDATO ",kind," home=",enemy._home," soporte=",support.get("normal",Vector2.ZERO))
		if kind in ["pinzamarea","erifaro"] and (support.is_empty() or absf(Vector2(support.normal).x)<(sin(deg_to_rad(10.0)) if kind=="erifaro" else .12)):continue
		var side:=signf(Vector2(support.get("normal",Vector2.RIGHT)).x)
		if is_zero_approx(side):side=1.0
		var station:=Vector2.INF
		var distances:Array=[80.0,95.0,115.0,145.0] if kind=="erifaro" else [160.0,145.0,120.0,100.0]
		for distance in distances:
			for dy:float in [-14.0,-45.0,-72.0]:
				var foot:=enemy.global_position+Vector2(side*distance,dy)
				if not water.covers_x(foot.x) or foot.y>water.floor_y_at(foot.x)-12.0 or foot.y<water.play_surface_y(foot.x)+110.0:continue
				var query:=PhysicsShapeQueryParameters2D.new()
				query.shape=hero.body_collision.shape
				query.transform=Transform2D(0.0,foot+hero.body_collision.position)
				query.collision_mask=1
				query.exclude=[hero.get_rid(),enemy.get_rid()]
				if stage.get_world_2d().direct_space_state.intersect_shape(query,1).is_empty() and enemy._clear(enemy._source(),foot-Vector2(0,49)):
					station=foot
					break
			if station.is_finite():break
		if not station.is_finite():continue
		for other in stage.enemies:
			if other==enemy:continue
			other.set_physics_process(false)
			other.collision_layer=0
			other._stomp.enabled=false
			other._contact.monitoring=false
		for hunter in stage.hunters:hunter.defeated=true
		hero.respawn(station,3)
		hero.invulnerability=0.0
		await _ticks(4)
		_check(hero.swim_water==water,kind+" · entrada al mismo medio mediante física")
		var origin:=enemy.global_position
		var advanced:=0.0
		var tells:=0
		var strike:=false
		var roll:=false
		var roll_distance:=0.0
		var roll_start:=Vector2.ZERO
		var solid_clear:=true
		var committed:=false
		for i in ceili(rate*4.5):
			# Mantener al jugador en la estación con su control, luego
			# esquivar hacia arriba tras la suelta.
			var destination:=station-Vector2(0,150.0) if committed else station
			hero.controls.set_virtual_swim_direction(((destination-hero.global_position)/45.0).limit_length())
			await _ticks(1)
			advanced=maxf(advanced,enemy.global_position.distance_to(origin))
			var collider:=enemy.get_child(0) as CollisionShape2D
			solid_clear=solid_clear and _box_clear(stage,collider.global_position,(collider.shape as RectangleShape2D).size-Vector2(3,3),[enemy.get_rid()])
			if enemy.action==BiomeEnemy.Action.TELL:tells+=1
			if enemy.action==BiomeEnemy.Action.STRIKE:
				strike=true
				committed=true
				if not is_zero_approx(float(enemy.get("_roll_face"))):
					if not roll:roll_start=enemy.global_position
					roll=true
					roll_distance=maxf(roll_distance,absf(enemy.global_position.x-roll_start.x))
			if strike and enemy.action==BiomeEnemy.Action.RECOVER:break
			if hero.dead:break
		hero.controls.clear_virtual()
		_check(tells>0 and strike and hero.health==3 and not hero.dead,kind+" · persecución y golpe reales")
		_check(advanced>5.0 and solid_clear,kind+" · cuerpo se mueve sin penetrar relieve")
		if kind=="erifaro":
			_check(roll and roll_distance>3.0 and roll_distance<82.0,kind+" · rodar comprometido corto sobre apoyo real")
		print("CORAL_MOVIMIENTO ",kind," home=",enemy._home," station=",station," desplazamiento=",advanced," tell=",tells," strike=",strike," roll=",roll," roll_distance=",roll_distance," sin_solape=",solid_clear," vida=",hero.health)
		return true
	return false

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--fps="):rate=float(arg.trim_prefix("--fps="))
	Engine.physics_ticks_per_second=int(rate)
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	var scratch:="user://coral-relief-fauna-motion-%d"%Time.get_ticks_usec()
	for phase in [1,2,3]:
		var path:=ForestAdventureCatalog.scene_for("world_02_level_%02d"%phase,LevelProgress.new(scratch+".p"))
		var game:Node=(load(path) as PackedScene).instantiate()
		game.collection_progress=CollectionProgress.new(scratch+".c")
		root.add_child(game)
		current_scene=game
		await _ticks(4)
		var kind:="pinzamarea" if phase==1 else ("erifaro" if phase==2 else "rayaleta")
		_check(await _motion_case(game.stage,game.player,kind),"plaza física apta para "+kind)
		await CLEANUP.retire_scene(self,game)
	await CLEANUP.flush(self)
	print("CORAL FAUNA MOVIMIENTO: %d comprobaciones, %d fallos · %.0f"%[checks,failures,rate])
	quit(int(failures>0))
