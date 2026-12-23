extends RefCounted
## Conductor de pruebas compartido: usa el mismo PlayerInput que teclado/tacto.
## No modifica estado de la puerta, posición ni salud al FINALIZAR.
## Los bancos de prueba que empiezan en una plaza ya preparada pueden usar
## fixture_at_approach; las pruebas de recorrido deben caminar hasta ella.
const ACTION := &"grab_throw"


static func approach_x(stage: ForestStage) -> float:
	var door: Node2D=stage.exit_door
	if is_instance_valid(door) and door.has_method("approach_point_world"):
		return Vector2(door.call("approach_point_world")).x
	return stage.DEFINITION.goal.x-145.0


static func tick(tree: SceneTree, count: int=1) -> void:
	if tree.has_method("step"):
		await tree.call("step",count)
		return
	for i in count:
		await tree.physics_frame


static func _axis(hero: DiegoPlayer, value: float, y:=0.0) -> void:
	if hero.controls.swimming:
		hero.controls.set_virtual_axis(0)
		hero.controls.set_virtual_swim_direction(Vector2(value,y))
	else:
		hero.controls.set_virtual_axis(value)


class InputPort extends RefCounted:
	var tree: SceneTree
	var hero: DiegoPlayer
	var pad: HeroTouchControls
	var mode: String
	var finger:=false
	var thumb:=Vector2.ZERO
	var last_axis:=0.0
	var last_y:=0.0
	var key_dir:=0
	var key_vertical:=0
	var action_down:=false

	func _init(t: SceneTree, stage: ForestStage, h: DiegoPlayer, input_mode: String) -> void:
		tree=t
		hero=h
		mode=input_mode
		if mode=="touch":
			pad=stage.get_parent().get("touch") as HeroTouchControls
			pad.release_all()
			var area: Rect2=pad._play_area
			thumb=area.position+area.size*Vector2(.75 if pad.settings.left_handed != pad.settings.legacy_touch_zones else .25,.47)

	func _touch(index: int, p: Vector2, down: bool) -> void:
		var event:=InputEventScreenTouch.new()
		event.index=index
		event.position=p
		event.pressed=down
		tree.root.push_input(event,true)

	func _key(code: Key, down: bool) -> void:
		var event:=InputEventKey.new()
		event.physical_keycode=code
		event.pressed=down
		Input.parse_input_event(event)

	func axis(value: float,y:=0.0) -> void:
		if mode=="virtual":
			if hero.controls.swimming:
				hero.controls.set_virtual_axis(0)
				hero.controls.set_virtual_swim_direction(Vector2(value,y))
			else:
				hero.controls.set_virtual_axis(value)
			return
		if mode=="keyboard":
			var desired:=int(signf(value)) if absf(value)>=.12 else 0
			if desired!=key_dir:
				if key_dir!=0:
					_key(KEY_D if key_dir>0 else KEY_A,false)
				key_dir=desired
				if key_dir!=0:
					_key(KEY_D if key_dir>0 else KEY_A,true)
			var vy:=int(signf(y)) if hero.controls.swimming and absf(y)>.12 else 0
			if vy!=key_vertical:
				if key_vertical!=0:
					_key(KEY_S if key_vertical>0 else KEY_W,false)
				key_vertical=vy
				if key_vertical!=0:
					_key(KEY_S if key_vertical>0 else KEY_W,true)
			return
		# Tacto real: la mitad de movimiento jamás genera Acción.
		if not hero.controls.swimming:
			y=0.0
		if Vector2(value,y).length()<.09:
			if finger:
				_touch(93,thumb,false)
			finger=false
			last_axis=0.0
			last_y=0.0
			return
		# Un arrastre clásico puede desplazar su origen al invertir. Para
		# correcciones precisas, levantar y volver a apoyar el dedo en
		# lugar de fingir que ese origen dinámico no existe.
		var changed:=not is_equal_approx(last_axis,value) or not is_equal_approx(last_y,y)
		if finger and changed:
			_touch(93,thumb,false)
			finger=false
		if not finger:
			_touch(93,thumb,true)
			finger=true
		if changed:
			var event:=InputEventScreenDrag.new()
			event.index=93
			if hero.controls.swimming:
				event.position=thumb+Vector2(value,y).limit_length()*pad._travel
			else:
				event.position=thumb+Vector2(signf(value)*maxf(pad._tap_slop+1.0,absf(pad._axis_offset(value,pad.WALK_RESPONSE))),0)
			tree.root.push_input(event,true)
			last_axis=value
			last_y=y

	func action(down: bool) -> void:
		if mode=="virtual":
			hero.controls.set_virtual_action(&"grab_throw",down)
		elif mode=="keyboard":
			if action_down!=down:
				_key(KEY_E,down)
		elif action_down!=down:
			_touch(94,thumb if pad.settings.legacy_touch_zones else pad.control_rect(&"action").get_center(),down)
		action_down=down

	func clear() -> void:
		action(false)
		axis(0,0)
		if mode=="touch" and is_instance_valid(pad):
			pad.release_all()
		hero.controls.clear_virtual()


static func reach_console(tree: SceneTree, stage: ForestStage, hero: DiegoPlayer, mode: String="virtual") -> bool:
	var door: Node2D=stage.exit_door
	var point: Vector2=door.call("approach_point_world")
	var input:=InputPort.new(tree,stage,hero,mode)
	input.clear()
	# Las rutas preexistentes han llegado físicamente hasta la orilla;
	# este controlador solo afina la posición local frente al cierre.
	var initial_x:=hero.global_position.x
	var descending:=false
	for i in 300:
		if hero.dead or stage.completed:
			input.clear()
			return false
		if bool(door.call("can_insert",hero)):
			input.clear()
			return true
		var distance:=point-hero.global_position
		# La última rama/plataforma de una ruta puede dejar a Diego 84px
		# por encima del terminal. Salir por el borde de llegada a la
		# izquierda, caer al camino real, y acercarse desde abajo.
		# No teletransportar ni mirar a través de un sólido.
		if not hero.controls.swimming and distance.y>42.0 and absf(distance.x)<145.0 and hero.is_on_floor():
			descending=true
		if descending and distance.y>24.0:
			if hero.global_position.x<initial_x-255.0:
				input.clear()
				return false
			input.axis(-.85)
			await tick(tree)
			continue
		descending=false
		var braking:=hero.velocity.x*absf(hero.velocity.x)/2200.0
		input.axis(clampf((distance.x-braking)/28.0,-1.0,1.0),
			clampf(distance.y/55.0,-1.0,1.0))
		await tick(tree)

		if absf(distance.x)<6.0 and hero.facing<0:
			# Mirar a la cerradura con un paso breve, no retocar la orientación.
			input.axis(.5)
			await tick(tree,4)
			input.axis(0)
	input.clear()
	print("PORTÓN: no llega al cierre ",stage.DEFINITION.level_id," pie=",hero.global_position," cierre=",point)
	return false


static func press_slot(tree: SceneTree, stage: ForestStage, hero: DiegoPlayer, mode: String="virtual") -> bool:
	var door: Node2D=stage.exit_door
	if not await reach_console(tree,stage,hero,mode):
		return false
	var count: int=door.get("inserted_slots").size()
	var input:=InputPort.new(tree,stage,hero,mode)
	input.action(false)
	await tick(tree,2)
	input.action(true)
	await tick(tree,2)
	input.action(false)
	for i in 120:
		await tick(tree)
		if hero.dead or stage.completed:
			return false
		if door.get("inserted_slots").size()==count+1:
			return true
		if door.get("inserted_slots").size()>count+1:
			return false
	print("PORTÓN: gesto real sin encaje ",stage.DEFINITION.level_id," pie=",hero.global_position,
		" estado=",door.get("state")," ranura=",door.get("pending_slot"))
	return false


static func insert_all(tree: SceneTree, stage: ForestStage, hero: DiegoPlayer, mode: String="virtual") -> bool:
	var door: Node2D=stage.exit_door
	if stage.collected_keys.size()!=3 or stage.completed:
		return false
	for i in range(door.get("inserted_slots").size(),3):
		if not await press_slot(tree,stage,hero,mode):
			return false
		if i<2 and (door.get("is_open") or stage.completed):
			return false
	hero.controls.clear_virtual()
	for i in 150:
		await tick(tree)
		if hero.dead or stage.completed:
			return false
		if bool(door.get("is_open")):
			return door.get("inserted_slots").size()==3
	print("PORTÓN: no libera vano tras tres encajes ",stage.DEFINITION.level_id," estado=",door.get("state"))
	return false


static func cross(tree: SceneTree, stage: ForestStage, hero: DiegoPlayer, mode: String="virtual") -> bool:
	var door: Node2D=stage.exit_door
	if not bool(door.get("is_open")) or stage.completed:
		return false
	var input:=InputPort.new(tree,stage,hero,mode)
	input.clear()
	for i in 220:
		input.axis(1.0)
		await tick(tree)
		if stage.completed:
			input.clear()
			return bool(door.call("crossed_by",hero)) and not hero.dead
		if hero.dead:
			break
	input.clear()
	print("PORTÓN: no completa tras cruce físico ",stage.DEFINITION.level_id," pie=",hero.global_position,
		" vano=",door.call("passage_rect_world")," vivo=",not hero.dead)
	return false


static func finish(tree: SceneTree, stage: ForestStage, hero: DiegoPlayer, mode: String="virtual") -> bool:
	if not await insert_all(tree,stage,hero,mode):
		return false
	# Estar tras el último encaje y dentro del área de aproximación no es victoria.
	await tick(tree,12)
	if stage.completed or hero.dead:
		return false
	return await cross(tree,stage,hero,mode)


static func fixture_at_approach(tree: SceneTree, stage: ForestStage, hero: DiegoPlayer) -> bool:
	# Los bancos focales preparan una sola posición de partida local. No usar
	# para certificar un recorrido continuo desde el inicio del mundo.
	var point: Vector2=stage.exit_door.call("approach_point_world",0)
	var at:=point-Vector2(24,0)
	var query:=PhysicsShapeQueryParameters2D.new()
	query.shape=hero.body_collision.shape
	query.collision_mask=1
	query.exclude=[hero.get_rid()]
	var space:=hero.get_world_2d().direct_space_state
	var clear:=false
	for offset in range(24,97,8):
		at=point-Vector2(offset,0)
		query.transform=Transform2D(0.0,at+hero.body_collision.position-Vector2(0,1.0))
		# intersect_shape informa también plataformas unidireccionales
		# vistas desde abajo. Como move_and_slide real, ignorar únicamente
		# esa cara no bloqueante si el pie está bajo su cara de apoyo.
		var blocked:=false
		for hit:Dictionary in space.intersect_shape(query,16):
			var collider:=hit.collider as CollisionObject2D
			var owner:=collider.shape_owner_get_owner(collider.shape_find_owner(hit.shape)) as CollisionShape2D
			if is_instance_valid(owner) and owner.one_way_collision and owner.shape is RectangleShape2D:
				var top:float=owner.global_position.y-owner.shape.size.y*.5
				if at.y>top+owner.one_way_collision_margin:
					continue
			blocked=true
		if not blocked:
			clear=true
			break
	if not clear:
		print("PORTÓN: preparación local solaparía sólido ",stage.DEFINITION.level_id," ",at)
		return false
	hero.respawn(at,hero.health)
	await tick(tree,7)
	return not hero.dead and hero.global_position.distance_to(at)<8.0


static func collect_fixture_keys(tree: SceneTree, stage: ForestStage, hero: DiegoPlayer) -> bool:
	# Recogida por contacto efectivo en las plazas existentes, no se invoca
	# _on_goal ni se cambia el inventario a mano. Solo bancos de guardado local.
	for key in stage.level_keys:
		if key.taken:
			continue
		hero.respawn(key.global_position+Vector2(0,49),hero.health)
		await tick(tree,8)
		if not key.taken or hero.dead:
			print("PORTÓN: la llave de fixture no se recogió físicamente ",stage.DEFINITION.level_id," ",key.position)
			return false
	return stage.collected_keys.size()==3
