extends "res://tools/tests/test_swamp_full_touch.gd"
## Ensayo táctil compacto del primer cauce V4: eventos reales de pantalla
## (arrastre + pulsaciones Salto), sin eje virtual/teclas/inmunidad añadida.
## Una sola colocación inicial en tierra antes de la ampliación; la fauna
## se mantiene activa. No afirma una partida completa de 6-1 con toque.
func _run() -> void:
	Engine.physics_ticks_per_second=30
	root.size=Vector2i(640,360);root.content_scale_size=root.size
	var mirror:=OS.get_environment("PANTANO_V4_TOUCH_MIRROR")=="1"
	var scratch:="user://swamp-v4-touch-%d-%d"%[Time.get_ticks_usec(),int(mirror)]
	var scene:=ForestAdventureCatalog.scene_for("world_06_level_01",LevelProgress.new(scratch))
	main=load(scene).instantiate();main.collection_progress=CollectionProgress.new(scratch+".collection")
	root.add_child(main);current_scene=main;main.progress=LevelProgress.new(scratch)
	stage=main.stage;hero=main.player
	main.settings.classic_touch=true;main.settings.legacy_touch_zones=false;main.settings.left_handed=mirror
	main.settings.show_touch=true;main.settings.gesture_scale=1.0;main.settings.automatic_run=true;main.settings.full_jump=true
	main._apply_settings();main.touch.refresh();await process_frame;await step(12)
	_move_at=Vector2(480 if mirror else 160,315)
	_jump_at=main.touch.control_rect(&"jump").get_center()
	var cells:Array=stage.get_meta(&"swamp_expansion_v4_cells",[])
	if not check(not cells.is_empty() and _jump_at.distance_to(_move_at)>140,"Mandos en regiones distintas, 640×360"):
		quit(1);return
	var cell:Dictionary=cells[0]
	hero.respawn(Vector2(float(cell.left)-80,600));await step(12)
	_route_pause_done=true;_track_damage();_observe=true
	var health:=hero.health
	var result:=await _cross_gap(float(cell.left),float(cell.right),1)
	check(result and hero.is_on_floor() and hero.position.x>=float(cell.right),"Rodillos V4 y orilla real únicamente mediante eventos táctiles")
	check(_only_touch and _event_count>100 and is_zero_approx(hero.controls._virtual_axis),"No utiliza eje virtual ni pulsaciones directas")
	check(_masks_intact and hero.health>0 and _max_immunity<=hero.tuning.invulnerability_seconds+.02,"Fauna y daño naturales")
	print("TACTIL V4 espejo=%s eventos=%d salud=%d→%d pie=%s"%[mirror,_event_count,health,hero.health,hero.position])
	_observe=false;_set_axis(0.0);hero.controls.clear_virtual();await CLEANUP.flush(self)
	main.process_mode=Node.PROCESS_MODE_DISABLED;current_scene=null;main.queue_free();await process_frame;await step(3)
	print("PANTANO TACTIL V4: %d comprobaciones, %d fallos"%[checks,failures]);quit(int(failures>0))
