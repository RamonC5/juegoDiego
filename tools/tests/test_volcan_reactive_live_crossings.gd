extends "res://tools/tests/test_world_08.gd"
## Sectores de puente con toda la población real y colisiones intactas.
## Reposición inicial al acceso; después solo mando, saltos y válvula.
## Reloj físico de 60 Hz del conductor de puentes heredado.

func _run() -> void:
	root.size = Vector2i(640,360) if OS.has_environment("SUPER_DIEGO_VOLCAN_REACTIVE_COMPACT") else Vector2i(1280,720)
	root.content_scale_size = root.size
	for phase in [1,2,3]:
		main = ADVENTURES[phase-1].instantiate()
		main.collection_progress = CollectionProgress.new("user://volcan-live-cross-v5-%d-%d" % [OS.get_process_id(),phase])
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = main.player
		await step(10)
		var crossing: ObsidianVolcano
		for candidate in stage.get_meta(&"obsidian_pressure_crossings"):
			if is_instance_valid(candidate.get("bridge_route")):
				crossing = candidate
				break
		if not check(is_instance_valid(crossing),"8-%d: cruce basculante real" % phase):
			main.queue_free()
			await step(5)
			continue
		var route: Node2D = crossing.get("bridge_route")
		var initial := Vector2(crossing.left_bank-320.0,600.0)
		if phase==3:
			initial = crossing.valve_position(1)-Vector2(220.0,0.0)
		hero.respawn(initial,2)
		hero.invulnerability=0.0
		await step(8)
		var count:=0
		for enemy in stage.enemies:
			if is_instance_valid(enemy) and enemy.active:
				count+=1
		check(count==stage.enemies.size(),"8-%d: censo completo %d, sin desactivar enemigos" % [phase,count])
		var crossed := await _cross_bridge_finale(crossing,route)
		check(crossed and hero.health==2 and hero.position.x>crossing.right_bank,
			"8-%d: cruce completo con fauna, dos corazones, tablero y salida reales" % phase)
		main.queue_free()
		await step(5)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("VOLCÁN V5 · PUENTES CON FAUNA ACTIVA: %d comprobaciones, %d fallos" % [checks,failures])
	quit(int(failures>0))


func _jump_landing(at: Vector2, deck: AnimatableBody2D = null, allow_double := true) -> bool:
	# La caza activa permite aterrizar sobre el Obsidionte y rebotar.
	# Esperar el final de ese rebote natural en lugar de exigir que ya
	# esté apoyado a los 108 ticks del conductor sin fauna.
	hero.controls.set_virtual_action(&"jump",false)
	await physics_frame
	hero.controls.set_virtual_action(&"jump",true)
	var health_at_takeoff := hero.health
	for i in 190:
		var diff := at.x-hero.position.x
		hero.controls.set_virtual_axis(clampf(diff/37.0,-1.0,1.0))
		await physics_frame
		if hero.dead or hero.health<health_at_takeoff:
			break
		if allow_double and i==30 and absf(diff)>85.0 and not hero.is_on_floor():
			hero.controls.set_virtual_action(&"jump",false)
			await physics_frame
			hero.controls.set_virtual_action(&"jump",true)
		if i>5 and hero.is_on_floor() and absf(hero.position.x-at.x)<70.0 and (
				_floor_is(deck) if deck!=null else absf(hero.position.y-at.y)<5.0):
			hero.controls.clear_virtual()
			return true
	hero.controls.clear_virtual()
	print("Fallo de aterrizaje ",at," · posición ",hero.position," · salud ",hero.health)
	return false


func _advance_on_bridge(deck: AnimatableBody2D, x: float) -> bool:
	# Si el propio tablero supera 20°, saltar al próximo apoyo antes de
	# la pérdida de pie. No se toca el ángulo, velocidad, masa ni collider.
	if _floor_is(deck) and absf(deck.rotation_degrees)>20.0:
		print("Salto temprano por pendiente %.1f°" % deck.rotation_degrees)
		return true
	return await super._advance_on_bridge(deck,x)
