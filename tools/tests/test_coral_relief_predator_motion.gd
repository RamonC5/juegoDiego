extends "res://tools/tests/test_coral_relief_fauna.gd"
const HUNTER:=preload("res://game/features/levels/coral/coral_predator.gd")
## El espada de la rompiente se prueba en su escena real. La posición
## inicial y el estado del predador son los de autoría; sólo se mueve
## Diego mediante mandos al llegar a una plaza libre.
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--fps="):rate=float(arg.trim_prefix("--fps="))
	Engine.physics_ticks_per_second=int(rate)
	root.size=Vector2i(640,360) if args.has("--compacto") else Vector2i(1280,720)
	root.content_scale_size=root.size
	var scratch:="user://coral-relief-sword-%d"%Time.get_ticks_usec()
	var path:=ForestAdventureCatalog.scene_for("world_02_level_01",LevelProgress.new(scratch+".p"))
	var game:Node=(load(path) as PackedScene).instantiate()
	game.collection_progress=CollectionProgress.new(scratch+".c")
	root.add_child(game)
	current_scene=game
	await _ticks(4)
	var stage:CoralStage=game.stage
	var hero:DiegoPlayer=game.player
	var sword:HUNTER
	for hunter in stage.hunters:
		if hunter.kind=="sword" and absf(hunter.home.x-8440.0)<1.0:
			sword=hunter
		else:hunter.defeated=true
	if _check(is_instance_valid(sword),"espada de autoría x8440"):
		if _check(sword.limits.x<=7500.1,"corredor ampliado sólo tras consulta anatómica libre"):
			for enemy in stage.enemies:
				enemy.active=false
				enemy.set_physics_process(false)
				enemy.collision_layer=0
				enemy._contact.monitoring=false
			var station:=Vector2(8190.0,1109.0)
			var query:=PhysicsShapeQueryParameters2D.new()
			query.shape=hero.body_collision.shape
			query.transform=Transform2D(0.0,station+hero.body_collision.position)
			query.collision_mask=1
			query.exclude=[hero.get_rid()]
			if _check(stage.get_world_2d().direct_space_state.intersect_shape(query,1).is_empty(),"Diego entra en plaza libre"):
				hero.respawn(station,3)
				hero.invulnerability=0.0
				await _ticks(4)
				_check(hero.swim_water==sword.water,"Diego y espada dentro del agua real")
				# En formato compacto la adquisición debe ocurrir antes de
				# alejarse de la ventana visible. Espera con mandos reales,
				# no cambia visión ni estado del enemigo.
				for i in ceili(rate*2.0):
					hero.controls.set_virtual_swim_direction(((station-hero.global_position)/35.0).limit_length())
					await _ticks(1)
					if sword.seen:break
				_check(sword.seen,"adquisición visible antes de retirarse")
				var told:=false
				var committed:=false
				var fixed:=true
				var target:=Vector2.ZERO
				var dir:=Vector2.ZERO
				var crossed:=false
				var clear:=true
				var nx:=sword.global_position.x
				for i in ceili(rate*7.0):
					var destination:=Vector2(7505,1109) if not committed else Vector2(7430,920)
					hero.controls.set_virtual_swim_direction(((destination-hero.global_position)/42.0).limit_length())
					await _ticks(1)
					told=told or sword.state=="warn"
					if sword.state=="attack":
						if not committed:
							committed=true
							target=sword.target
							dir=sword.direction
						else:
							fixed=fixed and sword.target.is_equal_approx(target) and sword.direction.is_equal_approx(dir)
					var point:=sword.global_position
					nx=minf(nx,point.x)
					crossed=crossed or LAYOUT._relief_at(stage,point.x)
					clear=clear and sword._pose_fits(point,sword.direction)
					if committed and sword.state=="recover" and crossed:break
					if hero.dead:break
				hero.controls.clear_virtual()
				_check(told and committed and fixed,"estocada real, rumbo fijado sólo al soltar")
				_check(crossed and clear,"entra en el relieve sin atravesarlo")
				_check(hero.health==3 and not hero.dead,"esquiva física en otra profundidad")
				print("CORAL_ESPADA_RELIEVE minx=",nx," told=",told," strike=",committed," fijo=",fixed," entra=",crossed," cápsula_libre=",clear," vida=",hero.health)
	await CLEANUP.retire_scene(self,game)
	await CLEANUP.flush(self)
	print("CORAL DEPREDADOR RELIEVE: %d comprobaciones, %d fallos · %.0f"%[checks,failures,rate])
	quit(int(failures>0))
