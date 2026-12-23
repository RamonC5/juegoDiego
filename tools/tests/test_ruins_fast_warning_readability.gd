extends "res://tools/tests/test_ruins_scarab_touch.gd"
## Lectura a velocidad real con entradas táctiles de la interfaz, fauna
## completa y encuadre 640. No se fuerza TELL ni modifica ninguna posición
## de enemigo. El inicio de cada prueba es un banco físico próximo.

var _captures := ""


func _run() -> void:
	root.size = Vector2i(640,360) if not OS.has_environment("SUPER_DIEGO_RUINS_FAST_NORMAL") else Vector2i(1280,720)
	root.content_scale_size = root.size
	_captures=OS.get_environment("SUPER_DIEGO_RUINS_FAST_CAPTURE")
	var scratch := "user://ruins-fast-warning-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	# Bancos independientes, todos sobre el recorrido jugable real.
	for mirror in [false,true]:
		for item in [[1,6,320.0,"zorro"],[1,5,320.0,"rayo"],[1,3,300.0,"polvo-raso"],[2,16,300.0,"polvo-alto"], [2,3,320.0,"onda-gigante"],[3,11,310.0,"rueda"]]:
			var filter:=OS.get_environment("SUPER_DIEGO_RUINS_FAST_CASE")
			if not filter.is_empty() and String(item[3])!=filter: continue
			var phase:int=item[0]
			var offset:float=item[2]
			main=(load(ForestAdventureCatalog.scene_for("world_03_level_%02d"%phase,progress)) as PackedScene).instantiate()
			main.collection_progress=CollectionProgress.new(scratch+".collection")
			root.add_child(main)
			current_scene=main
			stage=main.stage
			hero=stage.player
			main.settings.classic_touch=true
			main.settings.legacy_touch_zones=false
			main.settings.show_touch=true
			main.settings.left_handed=mirror
			main.settings.menu_reduced_motion=mirror
			main._apply_settings()
			main.touch.refresh()
			await _step(6)
			var actor:=stage.enemies[int(item[1])] as BiomeEnemy
			var start:=Vector2(actor._home.x-offset,600.0)
			var label: String=String(item[3])+ ("-reducido" if mirror else "-normal")
			await _approach(actor,start,label,mirror)
			main.process_mode=Node.PROCESS_MODE_DISABLED
			await CLEAN.flush(self)
			current_scene=null
			main.queue_free()
			await _step(4)
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch+suffix)
	await CLEAN.flush(self)
	print("RUINAS · AVISOS EN CARRERA: %d comprobaciones, %d fallos"%[checks,failures])
	quit(0 if failures==0 else 1)


func _approach(actor:BiomeEnemy,start:Vector2,label:String,mirror:bool,revisit:=false)->void:
	if not revisit:
		var floor_ray:=PhysicsRayQueryParameters2D.create(start-Vector2(0,8),start+Vector2(0,20),1)
		var floor_hit:=root.world_2d.direct_space_state.intersect_ray(floor_ray)
		if not _check(not floor_hit.is_empty() and absf(floor_hit.position.y-start.y)<3.0,label+": suelo físico inicial"): return
		hero.respawn(start,3)
		hero.invulnerability=0.0
		await _step(8)
	else:
		if not _check(hero.is_on_floor() and actor.entrance_ready and actor.action==BiomeEnemy.Action.ROAM,
			label+": reaproximación desde suelo real tras la recuperación, sin recolocar cuerpos"): return
	var point:=_movement_point(mirror)+Vector2(14,8)
	var drag:=point+Vector2(main.touch._travel*1.35,0)
	_touch_event(2,point,true)
	_drag_event(2,drag)
	var fast:=0.0
	var seen:=false
	var hidden:=not actor.entrance_ready
	var visible_entrance:=false
	var became_solid_on_run:=false
	var entry_capture:=false
	for tick in 220:
		await _step(1)
		fast=maxf(fast,absf(hero.velocity.x))
		if hidden and not actor.entrance_ready and actor.entrance_progress>0.30 and actor.entrance_progress<0.88:
			var center:=actor.get_canvas_transform()*(actor.global_position-Vector2(0,actor._height*.65))
			if root.get_visible_rect().has_point(center) and absf(hero.velocity.x)>=280.0 and hero.health==3:
				visible_entrance=true
				if not entry_capture and not _captures.is_empty() and DisplayServer.get_name()!="headless":
					entry_capture=true
					await RenderingServer.frame_post_draw
					_check(root.get_texture().get_image().save_webp(_captures.path_join(label+"-entrada.webp"),false,0.9)==OK,label+": captura de entrada en carrera")
		if hidden and actor.entrance_ready and float(actor.get("_enter_grace"))>0.25 and absf(hero.velocity.x)>=280.0:
			became_solid_on_run=true
		if actor.action==BiomeEnemy.Action.TELL:
			seen=true
			break
		if hero.health<3 or hero.dead or hero.position.x>actor._home.x+80.0: break
	var entry_stop:=hidden and visible_entrance and became_solid_on_run and absf(hero.velocity.x)<280.0
	var capsule := hero.body_collision.shape as CapsuleShape2D
	var body_stop := absf(hero.position.x-actor.position.x) <= actor._half_width + (capsule.radius if capsule != null else 19.0) + 10.0
	if not _check(seen and hero.health==3 and fast>=300.0 and (absf(hero.velocity.x)>=280.0 or entry_stop or body_stop) and hero.controls.horizontal()>0.65,
		label+": "+("entrada visible a %.1fpx/s, cuerpo se consolida con gracia y parada inocua"%fast if entry_stop else "aviso real entrando a %.1fpx/s (máxima %.1f), sin golpe"%[absf(hero.velocity.x),fast])):
		print("DEBUG ",label," seen ",seen," hero ",hero.position," health ",hero.health," actor ",actor.position," state ",actor.action," hidden ",hidden," visible ",visible_entrance," solid ",became_solid_on_run)
		_touch_event(2,drag,false)
		return
	var path:=_body_points(actor)
	var rect:=root.get_visible_rect()
	var action:Rect2=main.touch.control_rect(&"action")
	var jump:Rect2=main.touch.control_rect(&"jump")
	var on_screen:=0
	var outside_buttons:=0
	for at in path:
		var screen:=actor.get_canvas_transform()*at
		on_screen+=int(rect.has_point(screen))
		outside_buttons+=int(not action.has_point(screen) and not jump.has_point(screen))
	_check(path.size()>=2 and on_screen==path.size() and outside_buttons==path.size() and action.has_area() and jump.has_area()
		and _valid_tell_duration(actor) and hero.health==3 and actor._visual.reduced_motion==mirror
		and actor.call("_natural_tell") and actor._trace.is_empty(),
		label+": cuerpo %d/%d muestras visibles, %d fuera de Acción/Salto, gesto %.2fs sin predictor"%[on_screen,path.size(),outside_buttons,actor.duration])
	var center:=hero.position.x
	if not _captures.is_empty() and OS.has_environment("SUPER_DIEGO_RUINS_FAST_CAPTURE_ONSET") and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_webp(_captures.path_join(label+"-inicio.webp"),false,0.9)==OK,
			label+": captura inicial de la trayectoria durante carrera")
	# Tiempo de reacción imperfecto: seguir acelerando ocho ticks antes
	# de invertir la dirección. No soltar/recrear el toque para engañar
	# la entrada. La salida real usa el mismo dedo.
	var reaction_visible:=true
	for tick in 8:
		await _step(1)
		for at in _body_points(actor):
			var screen:=actor.get_canvas_transform()*at
			reaction_visible=reaction_visible and rect.has_point(screen) and not action.has_point(screen) and not jump.has_point(screen)
	var read:=hero.position.x
	if revisit and label.begins_with("zorro"):
		_verify_totem_overlap(actor,path,label)
	if not _captures.is_empty() and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_webp(_captures.path_join(label+".webp"),false,0.9)==OK,label+": captura de aviso durante carrera")
	var reverse:=point-Vector2(main.touch._travel*1.10,0)
	_drag_event(2,reverse)
	var retreat:=false
	var locked:=true
	var committed := Vector2.ZERO
	var committed_set := false
	for tick in 125:
		await _step(1)
		if actor.action == BiomeEnemy.Action.STRIKE:
			if not committed_set:
				committed = actor.aimed_at
				committed_set = true
			else:
				locked = locked and actor.aimed_at == committed
		elif actor.action == BiomeEnemy.Action.TELL:
			locked = locked and actor._trace.is_empty() and actor.call("_natural_tell")
		if hero.position.x<center-95.0:
			retreat=true
			break
		if hero.dead or hero.health<3: break
	_touch_event(2,reverse,false)
	var before:=actor.strike_count
	for tick in 130:
		await _step(1)
		if actor.action==BiomeEnemy.Action.RECOVER or actor.strike_count>before: break
	_check(hero.health==3 and not hero.dead and retreat and locked and reaction_visible and hero.controls.horizontal()==0.0,
		label+": reacción tardía, %.1fpx antes de invertir; retirada %.1fpx, gesto íntegro, rumbo comprometido al actuar y 3/3"%[read-center,center-hero.position.x])
	if entry_stop and not revisit and hero.health==3:
		# La retirada anterior abrió espacio. En v5 no exigir que el
		# animal vuelva a A/B ni que Diego espere quieto varios segundos
		# si todavía le sigue. Medir un segundo tramo real del mismo
		# encuentro: correr/evadir durante la aproximación y solo reposar
		# si ha perdido visión, sin colocar ni desactivar actores.
		var old_x := actor.position.x
		_touch_event(4,point,true)
		_drag_event(4,reverse)
		var jump_point: Vector2 = main.touch.control_rect(&"jump").get_center()
		var jumped := false
		var continued := false
		for tick in 78:
			await _step(1)
			if not is_instance_valid(actor) or hero.dead or hero.health<3:
				break
			if bool(actor.get("ruins_seen")) and actor.behaviour==ForestEnemy.Behaviour.CHASE:
				continued = continued or absf(actor.position.x-old_x)>20.0
			if actor.action==BiomeEnemy.Action.STRIKE and not jumped:
				_touch_event(5,jump_point,true)
				jumped=true
			if not bool(actor.get("ruins_seen")) and float(actor.get("ruins_memory"))<=0.0:
				break
		_touch_event(4,reverse,false)
		if jumped:
			_touch_event(5,jump_point,false)
		var lost := not bool(actor.get("ruins_seen")) if is_instance_valid(actor) else false
		_check(hero.health==3 and not hero.dead and (continued or lost),
			label+": retirada física adicional/loss de visión sin golpe; no se espera regreso prefijado")
		# Si la retirada realmente perdió visión, permitir que el cuerpo
		# se asiente en su apoyo antes de la reaproximación histórica.
		if lost and is_instance_valid(actor):
			for tick in 70:
				await _step(1)
				if hero.health<3 or bool(actor.get("ruins_seen")):break
				if actor.action==BiomeEnemy.Action.ROAM and actor._rest<=0.01 and hero.is_on_floor():break
			if hero.health==3 and actor.action==BiomeEnemy.Action.ROAM and actor._rest<=0.01 and hero.is_on_floor() and not bool(actor.get("ruins_seen")):
				await _approach(actor,hero.position,label+"-reaproximacion",mirror,true)


func _body_points(actor:BiomeEnemy)->PackedVector2Array:
	var at := actor.global_position
	return PackedVector2Array([at-Vector2(0,actor._height*.65), at-Vector2(0,actor._height*.32)])


func _draw_z(item:CanvasItem)->int:
	var z:=item.z_index
	var child:=item
	while child.z_as_relative and child.get_parent() is CanvasItem:
		child=child.get_parent() as CanvasItem
		z+=child.z_index
	return z


func _verify_totem_overlap(actor:BiomeEnemy,path:PackedVector2Array,label:String)->void:
	# Las nuevas posiciones de persecución ya no garantizan la misma
	# intersección prefijada en este fotograma. La profundidad efectiva
	# sigue garantizando que el tótem no tape al héroe ni criatura.
	var marker:ForestSecretTotem=stage.campaign_secret._totem
	var width:=marker.height*float(marker.texture.get_width())/float(marker.texture.get_height())
	var bounds:=Rect2(marker.global_position+Vector2(-width*.5,4.0-marker.height),Vector2(width,marker.height))
	var chest:=hero.global_position-Vector2(0,44.0)
	var crosses:=false
	for at in path:
		crosses=crosses or bounds.has_point(at)
	_check(marker.is_visible_in_tree() and marker.texture!=null
		and marker.height==146.0 and marker.position==Vector2(-66,600) and _draw_z(marker)<_draw_z(hero)
		and _draw_z(marker)<_draw_z(actor) and marker.find_children("*","CollisionObject2D",true,false).is_empty(),
		label+": héroe y criatura siempre dibujados delante del tótem vivo, mismo arte y marcador sin colisión")
