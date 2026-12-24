extends "res://tools/tests/test_swamp_journey_routes.gd"
## Contraste físico focal, independiente de duración: pisar el rodillo,
## pesar el manto, observar marea real y agarrar liana mediante controles.
## Una colocación inicial en tierra antes de cada ensayo; nunca se traslada
## al jugador mientras usa un mecanismo ni se alteran sus masas o tiempos.
var rate:=60
var compact:=false
var capture_dir:=""

func _run() -> void:
	rate=int(OS.get_environment("PANTANO_V4_HZ")) if not OS.get_environment("PANTANO_V4_HZ").is_empty() else 60
	Engine.physics_ticks_per_second=rate
	compact=OS.get_environment("PANTANO_V4_COMPACT")=="1"
	capture_dir=OS.get_environment("PANTANO_V4_CAPTURE_DIR")
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	var scratch:="user://swamp-v4-mechanics-%d"%Time.get_ticks_usec()
	var entry:=ForestAdventureCatalog.scene_for("world_06_level_01",LevelProgress.new(scratch))
	main=load(entry).instantiate();main.collection_progress=CollectionProgress.new(scratch+".collection")
	root.add_child(main);current_scene=main;main.progress=LevelProgress.new(scratch)
	stage=main.stage;hero=main.player
	hero.controls.automatic_run=true;hero.controls.full_jump=true
	_isolate_fauna();await step(15)
	var cells:Array=stage.get_meta(&"swamp_expansion_v4_cells",[])
	if not check(cells.size()==8,"Los ocho cauces V4 están dentro de la escena auténtica"):
		quit(1);return
	await _roller(cells[0].basin)
	await _tide_cell(cells[1].basin)
	await _sink(cells[5].basin)
	await _vine(cells[4].basin)
	check(stage.collected_keys.is_empty() and not stage.exit_door.is_open and not stage.completed,"Los ensayos no conceden llaves ni victoria")
	hero.controls.clear_virtual();await CLEANUP.flush(self)
	main.process_mode=Node.PROCESS_MODE_DISABLED;current_scene=null;main.queue_free()
	await process_frame;await step(3)
	print("PANTANO MECÁNICAS V4 %dHz compacto=%s: %d comprobaciones, %d fallos"%[rate,compact,checks,failures]);quit(int(failures>0))

func _start_at(basin:Node2D) -> void:
	hero.respawn(Vector2(basin.position.x-46,600));await step(10)

func _capture(label:String) -> void:
	if capture_dir.is_empty():return
	await process_frame;await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if img!=null and not img.is_empty():
		DirAccess.make_dir_recursive_absolute(capture_dir)
		img.save_png(capture_dir.path_join(label+".png"))

func _visible_next(basin:Node2D, next:Node2D) -> bool:
	var feet:=stage.get_global_transform_with_canvas()*hero.position
	var target:=stage.get_global_transform_with_canvas()*_v4_target(next)
	var box:=Rect2(Vector2(4,main._top_panel.size.y),Vector2(root.size)-Vector2(8,main._top_panel.size.y+4))
	print("V4 cámara pies=",feet," apoyo=",target," visible=",box," cuenca=",main._swamp_camera_preview._channels.has(basin))
	return box.has_point(feet) and box.has_point(target) and main._swamp_camera_preview._channels.has(basin)

func _roller(basin:Node2D) -> void:
	await _start_at(basin)
	var disk:Node2D=basin.floats[0]
	if not check(await _v4_jump_to(disk),"Rodillo circular: primer apoyo por el mismo Salto"):
		return
	var max_speed:=0.0;var max_shift:=0.0;var min_omega:=INF;var max_omega:=-INF;var grounded:=0
	for tick in roundi(rate*.85):
		_guide(disk.global_position.x+38.0,.55)
		await step(1)
		if rides_floor(disk):
			grounded+=1
			max_speed=maxf(max_speed,absf(hero.get_platform_velocity().x))
			max_shift=maxf(max_shift,absf(float(disk.get("shift"))))
			min_omega=minf(min_omega,float(disk.get("omega")))
			max_omega=maxf(max_omega,float(disk.get("omega")))
	check(grounded>=roundi(rate*.62) and max_speed>15 and max_shift>2 and max_omega-min_omega>.12,"Rodadura y desplazamiento dependientes de contacto, velocidad física %.1f, corrección %.1f"%[max_speed,max_shift])
	await process_frame
	check(_visible_next(basin,basin.floats[1]),"Desde el rodillo se ve el siguiente apoyo por cámara real")
	await _capture("rodillo-%d-%s"%[rate,"compacto" if compact else "normal"])
	check(await _v4_jump_to(basin.floats[1]),"El jugador salta de forma voluntaria al siguiente rodillo")

func _tide_cell(basin:Node2D) -> void:
	await _start_at(basin)
	var body:Node2D=basin.floats[0]
	var water_before:float=basin.water_surface()
	var top_before:float=body.surface_y()
	var lo:=water_before;var hi:=water_before
	var top_lo:=top_before;var top_hi:=top_before
	for i in rate*3:
		await step(1)
		lo=minf(lo,basin.water_surface());hi=maxf(hi,basin.water_surface())
		top_lo=minf(top_lo,body.surface_y());top_hi=maxf(top_hi,body.surface_y())
	var water_after:float=basin.water_surface()
	var top_after:float=body.surface_y()
	check(hi-lo>8 and top_hi-top_lo>8,"Cota de marea %.1f→%.1f y collider %.1f→%.1f"%[water_before,water_after,top_before,top_after])
	check(await _v4_jump_to(body) and rides_floor(body),"Se embarca sobre el apoyo animado real")
	await _capture("marea-%d-%s"%[rate,"compacto" if compact else "normal"])
	check(await _v4_jump_to(basin.floats[1]),"Se cambia de brote sin retirar el apoyo anterior")

func _sink(basin:Node2D) -> void:
	await _start_at(basin)
	var mantle:Node2D=basin.floats[0]
	if not check(await _v4_jump_to(mantle),"Manto: aterriza con colisión real antes de cargar el peso"):return
	var deep:float=mantle.get("dip")
	var floor_ticks:=0
	for tick in roundi(rate*1.12):
		_guide(mantle.global_position.x,.45)
		await step(1)
		if rides_floor(mantle):floor_ticks+=1
	var loaded:float=mantle.get("dip")
	check(loaded-deep>35.0 and floor_ticks>=rate*.90,"El peso desciende %.1f→%.1f con suelo bajo Diego %d ticks"%[deep,loaded,floor_ticks])
	await _capture("manto-%d-%s"%[rate,"compacto" if compact else "normal"])
	if check(await _v4_jump_to(basin.floats[1]),"Salta a la raíz contigua tras el hundimiento"):
		for tick in rate:
			_guide(basin.floats[1].global_position.x,.45);await step(1)
		check(float(mantle.get("dip"))<4.0,"El manto descargado recupera flotación en su collider")

func _vine(basin:Node2D) -> void:
	await _start_at(basin)
	var vine:ForestSwingingVine=basin.vines[0]
	var support:Node2D
	for body:Node2D in basin.sequence:
		if not await _v4_jump_to(body,Vector2.ZERO,false):break
		if absf(hero.position.x-vine.global_position.x)<150:
			support=body;break
	if not check(is_instance_valid(support),"Llega con saltos a la rama junto a la liana"):return
	hero.controls.set_virtual_action(&"climb_up",true)
	# La mano real de Diego está 118.56 px por encima del pie.
	# Colocarse con el mismo eje cerca del nudo antes de saltar.
	for i in rate/2:
		if absf(hero.position.x-vine.grip_global_position().x)<48.0:break
		_guide(vine.grip_global_position().x,.65);await step(1)
	_v4_tap()
	var seized:=false
	for tick in rate*2:
		_guide(vine.grip_global_position().x,.85)
		await step(1)
		if hero.attached_vine==vine:
			seized=true;break
		if hero.dead:break
	check(seized,"El agarre deliberado usa la liana física y no un transporte automático")
	if seized:
		var from:=hero.position
		for tick in roundi(rate*.35):
			_guide(vine.grip_global_position().x+100);await step(1)
		check(hero.position.distance_to(from)>8,"El péndulo mueve al jugador por su agarre real")
		await _capture("liana-%d-%s"%[rate,"compacto" if compact else "normal"])
		hero.controls.clear_virtual();_v4_tap();await step(rate/3)
		check(hero.attached_vine!=vine and not hero.dead,"Salta para soltarse de la liana sin teleportación")
	hero.controls.clear_virtual()
