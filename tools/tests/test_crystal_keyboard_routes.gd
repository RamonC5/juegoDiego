extends "res://tools/tests/test_world_05_routes.gd"
## El mismo viaje con teclas físicas registradas por InputMap, sin tocar el
## eje virtual. Las aproximaciones se convierten en teclas digitales.
var direction := 0
var jumping := false
var down := false
var _running := false
var _events := 0
var _observe := false
var _only_physical := true
var _last_health := 0
var _hits := 0
var _heals := 0
var _max_invulnerability := 0.0
var _mask := 0
var _sensor_mask := 0
var _masks_intact := true
var _last_action:Dictionary={}
var _tell_at:Dictionary={}


func _run() -> void:
	_live = OS.get_environment("CRISTAL_KEYBOARD_ISOLATE")!="1"
	await super._run()


func _configure_inputs() -> void:
	await super._configure_inputs()
	direction = 0
	jumping = false
	down = false
	_running = false
	_events=0
	_only_physical=true
	_last_health=hero.health
	_hits=0
	_heals=0
	_max_invulnerability=hero.invulnerability
	_mask=hero.collision_mask
	_sensor_mask=hero.foot_sensor.collision_mask
	_masks_intact=true
	_last_action.clear()
	_tell_at.clear()
	_observe=true


func _key(action:StringName, pressed:bool)->void:
	for mapping in InputMap.action_get_events(action):
		if mapping is InputEventKey:
			var event:=mapping.duplicate() as InputEventKey
			event.pressed=pressed
			event.echo=false
			Input.parse_input_event(event)
			_events+=1
			return
	push_error("Ausente tecla de "+str(action))
	_only_physical=false


func _input_axis(value:float)->void:
	# El control digital no tiene posiciones intermedias. Cerca del apoyo
	# deja unos ticks de inercia antes de volver a pulsar la tecla.
	var next:=signi(roundi(value*1000.0)) if absf(value)>0.21 else 0
	var want_run:=absf(value)>0.75
	if want_run!=_running:
		_running=want_run
		_key(&"run",_running)
	if next!=direction:
		if direction!=0:
			_key(&"move_right" if direction>0 else &"move_left",false)
		direction=next
		if direction!=0:
			_key(&"move_right" if direction>0 else &"move_left",true)


func _input_jump()->void:
	if jumping:
		_key(&"jump",false)
	jumping=true
	_key(&"jump",true)


func _input_down(pressed:bool)->void:
	if down!=pressed:
		down=pressed
		_key(&"crouch",pressed)


func step(count:int)->void:
	for frame in count:
		await super.step(1)
		if _observe and is_instance_valid(hero):
			_only_physical=_only_physical and is_zero_approx(hero.controls._virtual_axis) and hero.controls._held.is_empty() and is_zero_approx(hero.controls._touch_axis) and hero.controls._touch_held.is_empty()
		if _observe and _live and is_instance_valid(hero) and not stage.completed:
			# Auditar avisos visibles ante daño normal: no se elimina un
			# enemigo sólo para convertir la prueba en una partida perfecta.
			for enemy in stage.enemies:
				if not is_instance_valid(enemy):
					continue
				var id:=enemy.get_instance_id()
				if _last_action.get(id,-1)!=enemy.action:
					_last_action[id]=enemy.action
					if enemy.action==BiomeEnemy.Action.TELL:
						_tell_at[id]=stage.seconds
			if hero.health<_last_health:
				print("TECLADO GOLPE tiempo=",stage.seconds," pie=",hero.position," salud=",hero.health)
				for enemy in stage.enemies:
					if is_instance_valid(enemy) and absf(hero.position.x-enemy.position.x)<350.0:
						var at:float=_tell_at.get(enemy.get_instance_id(),-1.0)
						print("TECLADO FAUNA ",enemy.kind," #",enemy.spawn_index," pos=",enemy.position," estado=",enemy.action," hit=",enemy._struck," tiempo_desde_aviso=",stage.seconds-at," visible=",enemy._point_visible(enemy._source()))
			_hits+=maxi(_last_health-hero.health,0)
			_heals+=maxi(hero.health-_last_health,0)
			_last_health=hero.health
			_max_invulnerability=maxf(_max_invulnerability,hero.invulnerability)
			_masks_intact=_masks_intact and hero.collision_mask==_mask and hero.foot_sensor.collision_mask==_sensor_mask
		if jumping:
			_key(&"jump",false)
			jumping=false


func _input_clear()->void:
	_input_axis(0.0)
	_input_down(false)
	if jumping:
		_key(&"jump",false)
		jumping=false


func _finish_inputs()->void:
	_input_clear()
	check(_only_physical and _events>200,"Teclado físico registrado; sin eje, pulsaciones virtuales ni táctiles")
	print("TECLADO CRISTAL ",stage.DEFINITION.level_id," eventos=",_events," (automatizados)")
	if _live:
		check(not hero.dead and hero.health>=1 and _heals==0 and _max_invulnerability<=hero.tuning.invulnerability_seconds+0.01 and _masks_intact,
			"Teclado vivo: supera el reto sin curación artificial, inmunidad añadida ni cambios de máscara")
		print("TECLADO CONTACTOS ",stage.DEFINITION.level_id," golpes=",_hits," curas=",_heals," max_inv=",_max_invulnerability)
	_observe=false


func _jump_crystal(x: float, collider: CollisionShape2D) -> bool:
	# El murciélago del primer puente de 5-2 anuncia un cruce (línea
	# y alas) desde roca firme. El teclado permite la decisión de
	# esperar, incluso con ritmo diferente del pulgar de pantalla.
	if _live and stage.DEFINITION.level_number==2 and stage.has_meta(&"crystal_echo_bird"):
		var bridge:=stage.bridges[0] as CRYSTAL_CROSSING
		var index:=int(stage.get_meta(&"crystal_echo_bird"))
		var actor:=stage.enemies[index] as BiomeEnemy
		if collider in [bridge.decks[0],bridge.decks[-1]] and actor.active and actor.action in [BiomeEnemy.Action.TELL,BiomeEnemy.Action.STRIKE]:
			_input_clear()
			var before:=hero.position
			var life:=hero.health
			var warn:=int(actor.get("echo_warnings"))
			var waited:=0
			for tick in 220:
				if actor.action in [BiomeEnemy.Action.ROAM,BiomeEnemy.Action.RECOVER]:
					break
				await step(1)
				waited+=1
			if not check(hero.is_on_floor() and hero.health==life and before.distance_to(hero.position)<12.0 and warn>0 and waited>0 and int(actor.get("echo_crossings"))>0,
				"Teclado: espera el cruce anunciado de Prismaleta sin abandonar el apoyo"):
				return false
			print("TECLADO ECO espera=",waited," ticks, corazon=",hero.health," aviso=",warn," estado=",actor.action)
	# Para bajar a la losa contigua basta caminar hasta su borde y
	# dejarse caer por la junta de 15 px, sin exponer la cabeza a la
	# percha alta. Validar contacto, no asumir que un X equivale a piso.
	if hero.is_on_floor() and collider.shape is RectangleShape2D:
		var shape:=collider.shape as RectangleShape2D
		var target_y:=collider.global_position.y-shape.size.y*0.5
		if target_y-hero.position.y>16.0 and target_y-hero.position.y<130.0 and absf(x-hero.position.x)<180.0:
			if not await move_along(x):
				return false
			for tick in 55:
				if rides_floor(collider.get_parent()) and absf(hero.position.y-(collider.global_position.y-shape.size.y*0.5))<5.0:
					return true
				await step(1)
			print("TECLADO DESCENSO fallo=",hero.position," suelo=",hero.is_on_floor()," vida=",hero.health," shape=",collider.global_position," enabled=",not collider.disabled)
			return false
	return await super._jump_crystal(x,collider)


func _gate_input_mode() -> String:
	return "keyboard"
