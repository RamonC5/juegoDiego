extends SceneTree
## Contrato de presentación en las 24 aventuras reales. Se posiciona a
## Diego una vez por muestra para comprobar la composición, no se afirma
## que estos saltos diagnósticos sean recorridos jugados.
const AUDIO:=preload("res://tools/tests/audio_cleanup.gd")
var checks:=0
var failures:=0
var hz:=60
var compact:=false
var forks_total:=0
var signs_total:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		print("FALLO ",label)

func tick(n:int=3)->void:
	for i in n:
		await physics_frame
		await process_frame

func run()->void:
	for arg in OS.get_cmdline_user_args():
		if arg=="--compact":compact=true
		elif arg.begins_with("--ticks="):hz=int(arg.trim_prefix("--ticks="))
	Engine.physics_ticks_per_second=hz
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	for w in range(1,9):
		for level in [1,2,3]:
			var id:="world_%02d_level_%02d"%[w,level]
			var game:Node2D=load(ForestAdventureCatalog.scene_for(id,LevelProgress.new("user://v3scope-%d"%Time.get_ticks_usec()))).instantiate()
			game.collection_progress=CollectionProgress.new("user://v3collection-%d"%Time.get_ticks_usec())
			root.add_child(game)
			current_scene=game
			var stage:ForestStage=game.stage
			var hero:DiegoPlayer=game.player
			hero.set_physics_process(false)
			var presenter:Node2D=stage.get_meta(&"campaign_fork_presentation_v3",null)
			var forks:Array=stage.get_meta(&"campaign_fork_routes_v2",[])
			check(is_instance_valid(presenter) and forks.size()==(2 if w==2 else 1),id+" presentación real")
			if not is_instance_valid(presenter):
				game.queue_free()
				await process_frame
				continue
			forks_total+=forks.size()
			signs_total+=presenter.signs.size()
			check(presenter.signs.size()==2*forks.size(),id+" dos bocas de cada expedición")
			await tick(4) # Registrar colliders de la escena antes del primer rayo.
			for sign in presenter.signs:
				# El anclaje es el pie real del hito común.
				var at:Vector2=sign.position
				var fork:Dictionary=forks.filter(func(f):return StringName(f.id)==sign.fork_id)[0]
				check(at.is_equal_approx(fork.start) or at.is_equal_approx(fork.merge),id+" anclaje de boca "+str(sign.fork_id))
				var ray:=PhysicsRayQueryParameters2D.create(stage.to_global(at-Vector2(0,35)),stage.to_global(at+Vector2(0,70)),1)
				var hit:=stage.get_world_2d().direct_space_state.intersect_ray(ray)
				check(not hit.is_empty() and absf(Vector2(hit.get("position",Vector2.INF)).y-stage.to_global(at).y)<33.0,id+" pie del hito sobre apoyo físico "+str(at)+" hit "+str(hit.get("position",Vector2.INF)))

				check(sign.badge_high!=sign.badge_low and sign.sheet!=null and sign.sheet.get_size()==Vector2(240,64),id+" dos símbolos del bioma")
				hero.position=at
				await tick(hz/2)
				check(presenter.active_strength==0.0 and not presenter._screen.visible,id+" entrada/regreso muestran ambas")
				var screen:Vector2=sign.get_global_transform_with_canvas()*Vector2(0,-95)
				var vp:=root.get_visible_rect()
				check(vp.grow(6.0).has_point(screen),id+" placa legible dentro lienzo "+str(screen))
				var top:Vector2=sign.get_global_transform_with_canvas()*Vector2(0,-153)
				var hud_y:float=game._top_panel.get_global_rect().end.y
				check(top.y>=hud_y-2.0,id+" flecha superior fuera de HUD "+str(top.y)+" / "+str(hud_y))
			for record in presenter.records:
				for high in [true,false]:
					var own:Rect2=record.upper if high else record.lower
					var other:Rect2=record.lower if high else record.upper
					var route:StringName=record.high_id if high else record.low_id
					var contrary:StringName=record.low_id if high else record.high_id
					var midpoint:=Vector2((record.overlap.x+record.overlap.y)*.5,own.get_center().y)
					# Usar una plaza real en el núcleo de la propia vía para la composición.
					var native:=stage.enemies.filter(func(e):return e.fork_route_id==route and own.has_point(e.position))
					var peers:=stage.enemies.filter(func(e):return e.fork_route_id==contrary)
					if not native.is_empty():
						midpoint.y=native[0].position.y
					hero.position=midpoint
					await tick(4)
					check(presenter.active_route==route and presenter.opposite_route==contrary and presenter.active_strength>=.99 and presenter._screen.visible==(w!=1),id+" "+str(route)+" aislamiento núcleo (Bosque sin telón)")
					check(not native.is_empty() and not peers.is_empty(),id+" fauna propia y contraria existente")
					check(native.all(func(e):return e.visibility_layer!=0 and e.active) and peers.all(func(e):return e.visibility_layer==0 and e.active),id+" sólo otra fauna invisible, colisión/IA conserva")
					check((presenter.active_direction>0 and presenter.active_lip>=hero.position.y+50.0) if high else (presenter.active_direction<0 and presenter.active_lip<=hero.position.y-120.0),id+" máscara no cubre cuerpo propio")
					var far_y:float=other.get_center().y
					check((far_y-presenter.active_lip)*presenter.active_direction>24.0,id+" centro contrario recortado completamente")
					check(stage.level_keys.size()==3 and stage.checkpoint_positions().size()==2,id+" misión intacta")
					hero.position=record.merge
					await tick(4)
					check(not presenter._screen.visible and peers.all(func(e):return e.visibility_layer!=0),id+" restitución física y visual al reunirse")
			await AUDIO.flush(self)
			current_scene=null
			game.queue_free()
			await process_frame
	check(forks_total==27 and signs_total==54,"27 expediciones, 54 bocas")
	print("ENTRADAS V3 %d Hz compacto=%s: %d comprobaciones, %d fallos, %d bifurcaciones %d bocas"%[hz,compact,checks,failures,forks_total,signs_total])
	quit(0 if failures==0 else 1)
