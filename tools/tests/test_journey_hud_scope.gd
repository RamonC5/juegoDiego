extends SceneTree
## Contrato de presentación entre las 24 aventuras; pruebas de entrada real
## al sensor de farol, no pruebas de recorrido completo.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const MARKERS := preload("res://game/features/levels/mechanisms/biome_marker_art.gd")
var checks := 0
var failures := 0
var scratch := "user://journey-hud-%d" % OS.get_process_id()

func _initialize() -> void: _run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	if not ok:
		print("FALLO ",label)

func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame

func _run() -> void:
	for w in range(1,9):
		for n in range(1,4):
			root.size = Vector2i(1280,720)
			root.content_scale_size = root.size
			var id := "world_%02d_level_%02d" % [w,n]
			var scene: Node2D = (load(ForestAdventureCatalog.scene_for(id,LevelProgress.new(scratch+".p"))) as PackedScene).instantiate()
			scene.collection_progress = CollectionProgress.new(scratch+".c")
			root.add_child(scene)
			current_scene = scene
			var hero: DiegoPlayer=scene.player
			var stage: ForestStage=scene.stage
			for enemy: ForestEnemy in stage.enemies:
				enemy.set_physics_process(false)
			await _step(6)
			var hud = scene._journey_hud
			_check(is_instance_valid(hud) and is_instance_valid(scene._phase_plate) and not scene._distance.visible,id+": ruta/placa únicas, barra obsoleta oculta")
			if not is_instance_valid(hud):
				await CLEANUP.retire_scene(self,scene)
				continue
			_check(hud.beacon is AtlasTexture and hud.beacon.atlas == MARKERS.BEACONS
				and hud.beacon.region == MARKERS.texture_for(stage.DEFINITION.world_id,false).region,id+": miniatura exacta del farol real")
			_check(scene._phase_plate.artwork.resource_path.ends_with("plate_%02d.webp"%w)
				and scene._hud_title.text=="%d–%d"%[w,n],id+": identidad ilustrada y numeral real")
			_check(int(hud.snapshot.get("checkpoint_active_index",-2))==-1 and not stage.completed and not scene._objective.visible
				and hud.snapshot.get("visited_checkpoints")==[false,false],id+": empieza sin faroles ni instrucciones")
			_check(hud.marker.mouse_filter==Control.MOUSE_FILTER_IGNORE and hud.mouse_filter==Control.MOUSE_FILTER_IGNORE
				and scene._phase_plate.mouse_filter==Control.MOUSE_FILTER_IGNORE,id+": no intercepta gestos")
			for dimensions: Vector2i in [Vector2i(1280,720),Vector2i(640,360),Vector2i(1200,540)]:
				root.size=dimensions
				root.content_scale_size=dimensions
				scene.settings.classic_touch=true
				scene.settings.legacy_touch_zones=false
				scene.settings.left_handed=dimensions.x==640
				scene.settings.show_touch=true
				scene.settings.menu_reduced_motion=dimensions.x==640
				scene._apply_settings()
				scene.touch.refresh()
				await _step(8)
				var safe := root.get_visible_rect()
				var panel: Rect2=scene._top_panel.get_global_rect()
				var route: Rect2=hud.get_global_rect()
				var phase_rect: Rect2=scene._phase_plate.get_global_rect()
				var stats_ok:=true
				for counter: HudCounter in [scene._health_counter,scene._keys_card,scene._leaves_counter,scene._crystals_counter]:
					stats_ok=stats_ok and safe.grow(0.5).encloses(counter.get_global_rect()) and counter.get_global_rect().grow(0.5).encloses(counter.value_label.get_global_rect())
				var pause_ok:=false
				for btn: Control in scene.touch.excluded_controls:
					if btn.accessibility_name=="Pausa y opciones":
						pause_ok=safe.grow(0.5).encloses(btn.get_global_rect()) and btn.size.x>=48 and btn.size.y>=48
				var fit_ok := safe.grow(0.5).encloses(panel) and panel.grow(0.5).encloses(route) and panel.grow(0.5).encloses(phase_rect) and stats_ok and pause_ok
				_check(fit_ok,id+": HUD completo "+str(dimensions)+" panel="+str(panel)+" placa="+str(phase_rect))
				_check(not route.intersects(scene.touch.control_rect(&"action")) and not route.intersects(scene.touch.control_rect(&"jump"))
					and scene._hud_title.get_theme_font_size("font_size")>=16 and hud._marker_size>=16,id+": controles y lectura "+str(dimensions))
				scene._camera.force_update_scroll()
				var foot:=root.get_canvas_transform()*hero.global_position
				var head:=root.get_canvas_transform()*(hero.global_position-Vector2(0,100))
				_check(safe.grow(0.5).has_point(foot) and safe.grow(0.5).has_point(head)
					and head.y>=panel.end.y-1.0,id+": Diego visible sin taparlo la ruta "+str(dimensions)+" cabeza="+str(head)+" pie="+str(foot))
			# Dos contactos físicos reales en los sensores existentes; ubicamos
			# al actor al lado para aislar el HUD del recorrido previo.
			for i in 2:
				var p:Vector2=stage.checkpoint_positions()[i]
				hero.global_position=p-Vector2(45,0)
				hero.velocity=Vector2.ZERO
				await _step(15)
				_check(stage.active_checkpoint_index==i and hud.snapshot.get("checkpoint_active_index")==i
					and hud.snapshot.get("visited_checkpoints")[i],id+": farol "+str(i+1)+" activado por contacto")
			# El sensor final y la animación de llaves no son victoria hasta
			# el evento de finalización. Se recoge en fixture, sin forzar paso.
			for item in stage.level_keys:
				item._on_body_entered(hero)
			await _step(5)
			var physical: bool = hud.snapshot.get("physical_gate_contract",false)
			_check(stage.exit_door.is_open != physical and not stage.completed and not hud.snapshot.get("completed")
				and float(hud.snapshot.get("route_position"))<1.0 and str(hud.snapshot.get("gate_state"))==("closed" if physical else "open")
				and hud.snapshot.get("confirmed_inserted_ids",[]).is_empty(),id+": las tres recogidas no equivalen a encajes ni victoria")
			var before:Dictionary=hud.snapshot.duplicate(true)
			paused=true
			for frame in 5: await process_frame
			_check(hud.snapshot==before,id+": pausa conserva snapshot")
			paused=false
			await CLEANUP.retire_scene(self,scene)
	for w in range(1,9):
		var id := "world_%02d_boss"%w
		var scene: Node2D = (load(ForestAdventureCatalog.scene_for(id,LevelProgress.new(scratch+".p"))) as PackedScene).instantiate()
		scene.collection_progress=CollectionProgress.new(scratch+".c")
		root.add_child(scene)
		current_scene=scene
		await _step(3)
		_check(not is_instance_valid(scene._journey_hud) and not is_instance_valid(scene._phase_plate),id+": arena sin ruta de aventura")
		await CLEANUP.retire_scene(self,scene)
	print("AVANCE HUD ",checks," comprobaciones, ",failures," fallos")
	quit(int(failures>0))
