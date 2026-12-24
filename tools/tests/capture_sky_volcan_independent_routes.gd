extends SceneTree
## Capturas editoriales reproducibles de ambos brazos V2; el punto de
## apoyo se consulta por colisión y la fauna no se elimina ni recoloca.
## Una colocación diagnóstica inicial no acredita recorrido completo.
const CLEAN:=preload("res://tools/tests/audio_cleanup.gd")
func _initialize()->void:call_deferred("_run")

func _run()->void:
	if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().is_empty():quit(2);return
	var folder:=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	AudioServer.set_bus_mute(0,true)
	var args:=OS.get_cmdline_user_args()
	var selection:Array[int]=[7,8]
	var selected_phases:Array[int]=[]
	for arg in args:
		if arg.begins_with("--world="):
			selection=[int(arg.trim_prefix("--world="))]
		elif arg.begins_with("--phase="):
			selected_phases.append(int(arg.trim_prefix("--phase=")))
	if selected_phases.is_empty():selected_phases=[1,2,3]
	var captures:=0
	for world:int in selection:
		for phase in selected_phases:
			for compact in [false,true]:
				root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
				root.content_scale_size=root.size
				var scene:Node2D=(load("res://game/boot/campaign/world_%02d/level_%02d.tscn"%[world,phase]) as PackedScene).instantiate()
				var scratch:="user://sky-volcan-v2-capture-%d-%d-%d"%[world,phase,Time.get_ticks_usec()]
				scene.collection_progress=CollectionProgress.new(scratch+".collection")
				root.add_child(scene);current_scene=scene
				scene.settings.left_handed=compact
				scene.settings.show_touch=true
				scene.settings.classic_touch=true
				scene.settings.legacy_touch_zones=false
				scene._apply_settings()
				scene.touch.refresh()
				for i in 12:await physics_frame
				var stage:ForestStage=scene.stage
				var forks:Array=stage.get_meta(&"campaign_fork_routes_v2",[])
				for fork:Dictionary in forks:
					for route:Dictionary in fork.routes:
						var ident:=StringName("%s/%s"%[fork.id,route.id])
						var territory:Rect2=route.territory
						var enemies:Array=stage.enemies.filter(func(e):return is_instance_valid(e) and e.active and e.fork_route_id==ident)
						enemies.sort_custom(func(a,b):return absf(a.position.x-territory.get_center().x)<absf(b.position.x-territory.get_center().x))
						var foe:ForestEnemy=enemies[0] if not enemies.is_empty() else null
						var waypoints:Array=route.waypoints
						if waypoints.is_empty():continue
						var foot:Vector2=waypoints[waypoints.size()/2]
						var soaring:bool=world==7 and route.id=="corriente-alta"
						if is_instance_valid(foe):
							foot=foe.position-Vector2(133,0)
							if soaring:
								foot.y=clampf(foot.y+(35.0 if compact else 0.0),territory.position.y+100,territory.end.y-100)
							else:
								var grounded:=false
								for dx:float in [-133,-104,-80,104,133]:
									var px:=foe.position.x+dx
									var start_y:=maxf(territory.position.y+4,foe.position.y-65)
									var end_y:=minf(territory.end.y+2,foe.position.y+75)
									if end_y<=start_y:continue
									var query:=PhysicsRayQueryParameters2D.create(Vector2(px,start_y),Vector2(px,end_y),1,[scene.player.get_rid()])
									var ray:=stage.get_world_2d().direct_space_state.intersect_ray(query)
									if ray.is_empty() or ray.normal.y>-.6:continue
									foot=ray.position-Vector2(0,3);grounded=true;break
								if not grounded:foot=waypoints[waypoints.size()/2]
						scene.player.respawn(foot)
						scene._camera_look_reset=true
						if soaring:
							scene.player.controls.set_virtual_action(&"jump",true)
							scene.player.controls.set_virtual_axis(0.55)
						for i in 16:await physics_frame
						# Si hay entrada nativa en curso, esperar su fin real para
						# mostrar la criatura, no su icono de aparición.
						if not soaring and is_instance_valid(foe) and foe is BiomeEnemy:
							for i in 54:
								if foe.entrance_ready or scene.player.dead:break
								await physics_frame
						# Encuadre editorial posterior al vencimiento del aviso de
						# entrada. Sólo tiempo de la sobreimpresión, sin adelantar
						# las posiciones, IA, física ni contador de la aventura.
						if is_instance_valid(scene._story_trail) and is_instance_valid(scene._story_trail._banner):
							scene._story_trail._banner._process(5.0)
						if is_instance_valid(scene._reward_toast) and scene._intro_toast:
							scene._toast_seconds=0.0
							scene._reward_toast.hide()
						var camera:Camera2D=scene._camera
						scene.set_process(false)
						camera.position_smoothing_enabled=false
						camera.zoom=Vector2(.82,.82) if compact and world==7 else Vector2.ONE
						camera.limit_top=-100000
						camera.limit_bottom=100000
						var y_lead:float=-115.0 if world==8 and route.id=="galeria-baja" else (-120.0 if compact else -80.0) if soaring else -40.0
						camera.position=scene.player.global_position+Vector2(160,y_lead)
						camera.force_update_scroll()
						scene.backdrop.camera_x=camera.get_screen_center_position().x
						scene.backdrop.camera_y=camera.get_screen_center_position().y
						await process_frame;await RenderingServer.frame_post_draw
						var slug:="%d-%d-%s-%s.webp"%[world,phase,str(route.id),"640" if compact else "1280"]
						captures+=int(root.get_texture().get_image().save_webp(folder.path_join(slug),true,.89)==OK)
						print("V2 CAPTURA ",slug," player=",scene.player.position," guardia=",foe.kind if is_instance_valid(foe) else "NO", " guardia_x=",foe.position if is_instance_valid(foe) else Vector2.INF," vuelo=",scene.player.paraglider_pose_active," piso=",scene.player.is_on_floor())
						scene.set_process(true);scene.player.controls.clear_virtual()
				await CLEAN.retire_scene(self,scene)
	await CLEAN.flush(self)
	var expected:=selection.size()*selected_phases.size()*4
	print("CIELO/VOLCAN RUTAS V2 CAPTURAS ",captures,"/",expected)
	quit(int(captures!=expected))
