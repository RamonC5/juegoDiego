extends "res://tools/tests/test_crystal_touch_routes.gd"
## Medición focal del nuevo capítulo. Se parte del claro de la antigua
## meta; todo el recorrido posterior usa el mismo conductor táctil que
## la campaña. El modo LIVE conserva daño, máscaras y fauna.
func _run()->void:
	var ticks:=int(OS.get_environment("CRISTAL_TICKS"))
	if ticks in [30,60]:Engine.physics_ticks_per_second=ticks
	root.size=_viewport_size()
	root.content_scale_size=root.size
	AudioServer.set_bus_mute(0,true)
	_live=OS.get_environment("CRISTAL_LIVE")=="1"
	save_path="user://cristal-v4-%d.json"%OS.get_process_id()
	var selected:=int(OS.get_environment("CRISTAL_PHASE"))
	for n in [1,2,3]:
		if selected>0 and selected!=n:continue
		if not await _focus(n):break
		await _close_route()
	if is_instance_valid(main):await preload("res://tools/tests/audio_cleanup.gd").retire_scene(self,main)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("CRISTAL EXPANSIÓN: ",checks," comprobaciones, ",failures," fallos")
	quit(0 if failures==0 else 1)


func _focus(n:int)->bool:
	main=load("res://game/boot/campaign/world_05/level_%02d.tscn"%n).instantiate()
	root.add_child(main);current_scene=main
	await step(6)
	stage=main.stage;hero=main.player
	var m:Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
	if not check(not m.is_empty() and stage.level_keys.size()==3 and stage.checkpoint_positions().size()==2 and stage.exit_door.position.is_equal_approx(m.goal),"Fase %d: nueva meta real y slots canónicos"%n):return false
	check(stage.enemies.size()>int(m.old_enemy_count),"Fase %d: fauna adicional"%n)
	if not _live:
		hero.collision_mask=1;hero.foot_sensor.collision_mask=0
		for enemy in stage.enemies:
			enemy.set_physics_process(false);enemy.collision_layer=0;enemy._stomp.collision_layer=0;enemy._contact.monitoring=false
	if OS.get_environment("CRISTAL_ADVERSARIAL")=="1":
		return await _adversarial()
	hero.respawn(Vector2(float(m.start)-35.0,600),3)
	await step(8)
	await _configure_inputs()
	if not await _pass_expansion():return false
	check(not stage.exit_door.is_open and not stage.completed,"Sin llaves, la nueva puerta no deja terminar")
	await _finish_inputs()
	return true


func _adversarial()->bool:
	# Colocaciones iniciales de bancos focales; después, contactos y
	# maniobras reales. No se cuentan para duración de ruta.
	var detail:Dictionary=stage.get_meta(&"crystal_expansion_v4")
	var gate_module:Node2D
	var fracture_module:Node2D
	for module in detail.parts:
		if module.kind=="I" and gate_module==null:gate_module=module
		if module.kind=="F" and fracture_module==null:fracture_module=module
	var gx:float=gate_module.gate.global_position.x
	hero.respawn(Vector2(gx-110,600),3)
	await step(6)
	await _configure_inputs()
	_input_axis(1)
	await step(60)
	_input_clear()
	if not check(hero.position.x<gx-40 and absf(hero.position.y-600)<4 and gate_module.hits==0 and gate_module.gate_progress==0,"Compuerta cerrada realmente bloquea antes del impacto"):return false
	var d:Dictionary=fracture_module.fractures[0]
	var at:Vector2=d.body.global_position
	hero.respawn(Vector2(fracture_module.anchor_x+fracture_module.hole_left-45,600),3)
	await step(8)
	if not await jump_to(at.x,at.y):return check(false,"Losa de rescate: recepción física")
	await step(3)
	if not check(d.state==1 and rides_floor(d.body),"Losa de rescate: fisura comienza en el contacto"):return false
	for tick in 240:
		if hero.is_on_floor() and hero.position.y>=650.0:break
		await step(1)
	var safe_y:=absf(hero.position.y-820)<4 or absf(hero.position.y-735)<4 or absf(hero.position.y-655)<4
	if not check(not hero.dead and hero.health==3 and hero.is_on_floor() and safe_y and fracture_module.fractured_count>=1,"Caída voluntaria: fondo o repisa real recuperable, sin perder corazón"):return false
	var left:float=fracture_module.anchor_x+fracture_module.hole_left
	if hero.position.y>659 and not await jump_to(left+36,655):
		# Si llega a 735, también es una recepción legítima: el segundo
		# salto continúa hacia la repisa superior.
		if not hero.is_on_floor() or absf(hero.position.y-735)>4:return check(false,"Rescate: primer escalón físico")
		if not await jump_to(left+36,655):return check(false,"Rescate: segundo escalón")
	if not await jump_to(left-45,600):return check(false,"Rescate: vuelve a roca firme")
	for tick in 180:
		if int(d.state)==0:break
		await step(1)
	check(int(d.state)==0 and d.body.collision_layer==1 and hero.health==3,"Regenera colisión fuera del cuerpo; regreso sin daño")
	# Reaparición canónica del bioma (la ruta completa ya comprueba
	# activación y guardado de faroles reales).
	stage.respawn_player()
	await step(5)
	return check(int(d.state)==0 and d.body.collision_layer==1,"Estado restaurado por evento de reaparición del bioma")
