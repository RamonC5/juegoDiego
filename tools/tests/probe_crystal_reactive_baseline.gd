extends "res://tools/tests/test_crystal_fauna_safety.gd"
## Sonda independiente de propiedades nuevas: ejecutar con --script fuera
## del checkout de referencia #434; compara físicamente el mismo TELL.
func _run() -> void:
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	ProjectSettings.set_setting("super_diego/preview_routes",false)
	Engine.physics_ticks_per_second=60
	for phase in [1,2,3]:
		await _open(phase)
		var fixtures := [[2,-1.0,105.0],[1,-1.0,120.0],[4,-1.0,24.0]] if phase==1 else ([[6,-1.0,120.0]] if phase==2 else [[4,-1.0,65.0]])
		for fixture in fixtures:
			var actor := stage.enemies[int(fixture[0])] as BiomeEnemy
			for run in [false,true]:
				var side:=float(fixture[1])
				var at:=actor._home + Vector2(side*float(fixture[2]),0)
				if actor.is_flyer():
					var query:=PhysicsRayQueryParameters2D.create(at-Vector2(0,40),at+Vector2(0,320),1)
					var hit:=stage.get_world_2d().direct_space_state.intersect_ray(query)
					at.y=float(hit.position.y) if not hit.is_empty() else actor._home.y+115.0
				await _start_at(stage.to_global(at))
				hero.controls.automatic_run=run
				if not await _wait_tell(actor):
					print("BASE ",actor.kind," preparación no vista; run=",run)
					continue
				var previous:=actor.global_position
				var from:=previous
				var mark:=hero.global_position
				var speed:=0.0
				var hero_speed:=0.0
				var samples:=0
				var advance:=0.0
				hero.controls.set_virtual_axis(side)
				for i in 50:
					await _step(1)
					if not actor.active or actor.action!=BiomeEnemy.Action.TELL or hero.dead:break
					samples+=1
					var dx:=side*(actor.global_position.x-previous.x)
					speed=maxf(speed,dx*60.0)
					advance+=maxf(0.0,dx)
					hero_speed=maxf(hero_speed,side*hero.velocity.x)
					previous=actor.global_position
				hero.controls.clear_virtual()
				print("BASE ",actor.kind," run=",run," TELL=",advance," vmax=",speed," hero=",side*(hero.global_position.x-mark.x)," vHero=",hero_speed," samples=",samples)
		await CLEAN.retire_scene(self,main)
		main=null
	for suffix in [".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await CLEAN.flush(self)
	quit()
