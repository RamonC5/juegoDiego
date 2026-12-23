extends "res://tools/tests/test_coral_wrecks.gd"
## Pecios 2-2: perfil común de madera, apoyo real de roca y ruta que se
## puede tomar y desandar con los mismos dos pulgares del juego.
## Banco de geometría aislado de fauna como test_coral_wrecks; no toca
## collider/estado de madera, corriente, red, rueda ni premios.
var _thumb_at := Vector2.ZERO

func _run() -> void:
	root.size = Vector2i(640,360) if OS.has_environment("SUPER_DIEGO_CORAL_WRECK_COMPACT") else Vector2i(1280,720)
	root.content_scale_size = root.size
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			Engine.physics_ticks_per_second = int(arg.trim_prefix("--ticks="))
	var scratch := "user://coral-inclined-wreck-%d.json" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	for suffix in ["level_01", "level_02", "level_03", "boss"]:
		progress.record_completion("world_01_" + suffix, {})
	progress.record_completion("world_02_level_01", {})
	if await _open_scene(progress, 2):
		await _verify_relief_wrecks(scratch)
		await AUDIO_CLEANUP.flush(self)
		game.queue_free()
		await _step(3)
	# Un pecio legado, incluso con tablones, no debe cambiar su perfil.
	var old := CoralWreck.new()
	root.add_child(old)
	var legacy := old.get_node("Deck")
	var flat := not old.uses_inclined_deck() and legacy.get_child_count()==3
	for child in legacy.get_children():
		flat=flat and child.shape is RectangleShape2D
	_check(flat,"legado: los tres tablones horizontales siguen siendo rectángulos")
	old.queue_free()
	await _step(2)
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	print("PECIOS INCLINADOS 2-2: %d comprobaciones, %d fallos"%[checks,failures])
	quit(0 if failures==0 else 1)


func _verify_relief_wrecks(scratch:String)->void:
	hero=game.player
	stage=game.stage
	var collection:=CollectionProgress.new(scratch+".collection")
	collection.register_level("world_02_level_02",stage.collection_progress._manifests.get("world_02_level_02",{}))
	stage.collection_progress=collection
	game.settings.classic_touch=true
	game.settings.legacy_touch_zones=true
	game.settings.show_touch=true
	game.settings.gesture_scale=1.0
	game.settings.left_handed=false
	game.touch.refresh()
	print("ENTRADA PECIO ",root.size," area=",game.touch._play_area," touch_size=",game.touch.size," visible=",root.get_visible_rect())
	hero.collision_mask=1
	hero.foot_sensor.collision_mask=0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer=0
		enemy._contact.monitoring=false
	# Este ensayo se declara aislado de fauna: los depredadores ahora
	# patrullan cerca de los pecios V9 y deben aislarse también aquí.
	# La ruta viva V9 conserva todos los ataques y la salud normal.
	for hunter in (stage as CoralStage).hunters:
		hunter.defeated=true
	var count:=0
	for water:CoralWater in stage.ocean_paths:
		for wreck:CoralWreck in water.wrecks:
			count+=1
			await _check_geometry(water,wreck,count)
			await _check_reentrant(water,wreck,count)
	_check(count==3 and stage.checkpoint_positions().size()==2 and stage.level_keys.size()==3
		and stage.collectibles.size()+stage.fragments.size()==80 and stage.collected_keys.is_empty(),
		"2-2: tres pecios, 80 opcionales, tres llaves y dos faroles sin alterar")


func _hit(from:Vector2,to:Vector2)->Dictionary:
	var query:=PhysicsRayQueryParameters2D.create(from,to,1)
	return root.world_2d.direct_space_state.intersect_ray(query)


func _check_geometry(water:CoralWater,wreck:CoralWreck,number:int)->void:
	var label:="Pecio %d"%number
	var frame:=wreck.get_node("Deck") as StaticBody2D
	_check(wreck.uses_inclined_deck() and frame!=null and frame.collision_layer==1
		and wreck._relief_profiles.size()==4,label+": 3 tablones y roca comparten datos de arte/colisión")
	for i in 3:
		var shape:=frame.get_node("InclinedBoard%d"%i) as CollisionShape2D
		var polygon:=shape.shape as ConvexPolygonShape2D
		var points:=wreck._relief_profiles[i]
		var edge:=points[1]-points[0]
		var degrees:=rad_to_deg(edge.angle())
		var center:=wreck.to_global(points[0].lerp(points[1],0.5))
		var hit:=_hit(center-Vector2(0,20),center+Vector2(0,10))
		var ray_ok:bool=not hit.is_empty() and hit.collider==frame and Vector2(hit.position).distance_to(center)<1.0
		if ray_ok:
			ray_ok=Vector2(hit.normal).dot(Vector2(edge.y,-edge.x).normalized())>0.999
		_check(polygon.points==points and absf(degrees+12.4074*wreck.direction)<0.2 and ray_ok,
			label+": tablón %d, normal física inclinada %.2f°, borde visual/físico coincidente; hit=%s"%[i,degrees,str(hit.get("normal","sin contacto"))])
	var rock:=frame.get_node("RockShoulder") as CollisionShape2D
	var rock_polygon:=rock.shape as ConvexPolygonShape2D
	var at:=wreck.position
	var support:=_hit(wreck.to_global(Vector2(-224.0*wreck.direction,70)),wreck.to_global(Vector2(-224.0*wreck.direction,42)))
	_check(rock_polygon.points==wreck._relief_profiles[3] and not support.is_empty() and support.collider==frame,
		label+": apoyo rocoso sólido y anclado bajo el extremo hundido")
	_check(_hit(at+Vector2(0,100),at+Vector2(0,-195)).is_empty()
		and _hit(at+Vector2(-320,166),at+Vector2(320,166)).is_empty(),
		label+": escotilla real y paso inferior no bloqueados por roca")
	_check(is_equal_approx(water.play_surface_y(at.x-200),water.play_surface_y(at.x+200)),
		label+": la inclinación no se aplica al mar")
	var rush:=at+Vector2(-61.0*wreck.direction,23)
	var rib:=float(CoralWreck.RIBS[0 if wreck.direction>0 else 1])
	var lee:=at+Vector2(rib+62.0*wreck.direction,78)
	var fast:=Vector2(water.current_at(rush.y,rush.x),water.vertical_current_at(rush.x,rush.y))
	var slow:=Vector2(water.current_at(lee.y,lee.x),water.vertical_current_at(lee.x,lee.y))
	_check(fast.x*wreck.direction>8.0 and slow.length()<fast.length()*0.62,
		label+": se conserva el contraste chorro/remanso histórico")


func _check_reentrant(water:CoralWater,wreck:CoralWreck,number:int)->void:
	var label:="Pecio %d"%number
	var at:=wreck.position
	var d:=wreck.direction
	var entrance:=at+Vector2(-320*d,166)
	var exit:=at+Vector2(320*d,166)
	hero.respawn(entrance,3)
	await _step(6)
	_touch(MOVE,MOVE_AT,true)
	var across:=await _go(water,exit)
	var back:=await _go(water,entrance)
	var center_below:=await _go(water,at+Vector2(-29*d,166))
	var under:=await _go(water,at+Vector2(-29*d,96))
	var wheel:=await _go(water,wreck.wheel_world()+Vector2(0,50))
	_touch(MOVE,MOVE_AT,false)
	_check(across and back and center_below and under and wheel and hero.swim_water==water,
		label+": ida/vuelta inferior y entrada bajo la escotilla, con mandos reales")
	if not wheel:return
	_touch(MOVE,MOVE_AT,true)
	_touch(MOVE,MOVE_AT,false)
	await _step(ceili(0.8*Engine.physics_ticks_per_second))
	_check(wreck.hatch_routed_low and (not wreck.cargo_rigged or wreck.cargo_center().y < -234.0),
		label+": rueda original desvía caudal y en bodega levanta carga real")
	var shell:ForestCollectible
	for item:ForestCollectible in stage.collectibles:
		if not item.crystal and item.position.distance_squared_to(wreck.reward_points()[0])<0.1:
			shell=item
			break
	_touch(MOVE,MOVE_AT,true)
	var up:=await _go(water,at+Vector2(18*d,-114))
	var high_exit:=await _go(water,at+Vector2(305*d,-114))
	var reentry:=await _go(water,at+Vector2(18*d,-114))
	# La popa hundida tiene otra cota, no un túnel horizontal: bajar
	# voluntariamente antes de salir por su boca y volver por ella.
	var alternate:=await _go(water,at+Vector2(0,-86))
	var rear_exit:=await _go(water,at+Vector2(-305*d,-86))
	var rear_reentry:=await _go(water,at+Vector2(0,-86))
	var down:=await _go(water,at+Vector2(-29*d,96))
	var lower_again:=await _go(water,at+Vector2(-29*d,166))
	var home:=await _go(water,entrance)
	_touch(MOVE,MOVE_AT,false)
	_check(up and high_exit and reentry and alternate and rear_exit and rear_reentry and down and lower_again and home and hero.swim_water==water and hero.health==3,
		label+": subir, recorrer proa y popa a distintas cotas, reentrar y volver por abajo sin recolocar a Diego")
	_check(is_instance_valid(shell) and shell.taken,label+": concha original alcanzable y recogida por ruta superior")
	if wreck.cargo_rigged:
		_check(wreck._cargo_departed,label+": cruzar la carga registra su tramo de dominio")
	wreck.reset_route(at-Vector2(310,0))
	await _step(4)
	_check(not wreck.hatch_routed_low and (not wreck.cargo_rigged or wreck.cargo_center().y>-170.0),
		label+": reinicio histórico devuelve rueda y carga a reposo")


func _touch(which:int,at:Vector2,down:bool)->void:
	# Mismo método de toma de contacto que el catálogo de Coral. El
	# botón de recompensa puede ocupar el centro en pantalla compacta:
	# elegir un punto libre dentro de la zona clásica derecha.
	if which != MOVE:
		super._touch(which,_mapped(at),down)
		return
	if not down:
		super._touch(which,_thumb_at,false)
		return
	var pad := game.touch as HeroTouchControls
	var area: Rect2 = pad._play_area
	for fy:float in [.72,.78,.59,.47,.86]:
		for fx:float in [.75,.70,.80,.66,.85]:
			_thumb_at = area.position + area.size * Vector2(fx,fy)
			if pad.excluded_controls.any(func(control):return is_instance_valid(control) and control.is_visible_in_tree() and control.get_global_rect().has_point(_thumb_at)):
				continue
			super._touch(which,_thumb_at,true)
			if pad._pointers.has(which):return
			super._touch(which,_thumb_at,false)
	print("No se pudo capturar pulgar real en zona libre")


func _steer(heading:Vector2)->void:
	var event:=InputEventScreenDrag.new()
	event.index=MOVE
	event.position=_thumb_at+heading*float(game.touch._travel)
	root.push_input(event,true)


func _mapped(at:Vector2)->Vector2:
	var area:Rect2=game.touch._play_area
	return area.position+at/Vector2(1280,720)*area.size
