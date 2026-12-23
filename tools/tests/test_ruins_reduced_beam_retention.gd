extends "res://tools/tests/test_ruins_optical_stress.gd"
## Retener las motas en movimiento reducido no significa retener una luz
## que ya no llega al mismo punto. Ensayo focal de colisión, sin escribir
## orientación, reloj, carga ni receptor. En GL se observa la señal draw
## después de los cuadros efectivamente dibujados; headless comprueba la
## invalidación del estado además de la geometría física.
var _draws:=0


func _frame_settle(n:int)->void:
	for i in n:
		await process_frame
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw


func _mark()->void:
	_draws+=1


func _run()->void:
	root.size=Vector2i(1200,540)
	root.content_scale_size=root.size
	_profile="user://reduced-beam-regression-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	for phase in [1,2,3]:
		await _open(phase)
		if phase in [2,3]:
			await _beam_geometry(phase,true)
		await _beam_geometry(phase)
		await _close()
	for n in [1,2,3]:
		for suffix in ["", ".tmp", ".bak"]:
			var path:String=_profile+"-%d.collection"%n+suffix
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(path)
	print("RUINAS · RETENCIÓN HACES REDUCIDA: %d comprobaciones, %d fallos, renderer=%s"%[checks,failures,DisplayServer.get_name()])
	quit(int(failures>0))


func _receiver_dark(room:Node2D,relay:bool)->bool:
	if relay:
		return not room.relay_hits.is_empty() and not room.relay_hits[0] and room.aligned==0 and not room.is_open
	return not room.receiver_lit


func _beam_geometry(phase:int,relay:=false)->void:
	main.settings.menu_reduced_motion=true
	main._apply_settings()
	var room:Node2D
	if phase==1 or relay:
		room=stage.get_node_or_null("SunRuinsStation")
	elif phase==2:
		room=stage.get_meta(&"ruins_sand_decision")
	else:
		room=stage.get_meta(&"ruins_weight_ascent")
	var label:="3-%d%s"%[phase," relé entrada" if relay else " óptica"]
	if not check(is_instance_valid(room),label+" cámara real"):
		return
	var from:Vector2=room.relay_source(0) if relay else (room.source_center() if phase==1 else (room.SAND_SOURCE if phase==2 else room.WEIGHT_SOURCE_LOW))
	var mirror:Vector2=room.relay_mirror(0) if relay else (room.mirror_center() if phase==1 else (room.SELECTOR if phase==2 else room.mirror_positions()[0]))
	# En la óptica de arena, observar desde el umbral anterior al inicio
	# del derrame para que no cambie simultáneamente otra variable.
	await _place(room.to_global(Vector2(-350.0 if phase==2 and not relay else mirror.x-145.0,600.0)))
	var stone:=StaticBody2D.new()
	stone.collision_layer=1
	stone.collision_mask=0
	stone.position=from.lerp(mirror,0.26)
	var rect:=RectangleShape2D.new()
	rect.size=Vector2(12,12)
	var shape:=CollisionShape2D.new()
	shape.shape=rect
	stone.add_child(shape)
	room.add_child(stone)
	_draws=0
	room.draw.connect(_mark)
	await _frame_settle(6)
	# Control positivo y ancla del cuadro inicial real: probar DOS
	# geometrías ya obstruidas, sin depender de un cambio de receptor.
	room.queue_redraw()
	await _frame_settle(4)
	var paths:Array=room.beam_paths.duplicate(true)
	if not check(not paths.is_empty() and paths[0].kind==&"stone" and _receiver_dark(room,relay),
		label+" A es una oclusión física con receptor apagado"):
		room.draw.disconnect(_mark)
		stone.queue_free()
		return
	if phase==2 and not relay:
		check(not room.sand_started,"3-2 la arena permanece quieta durante la sonda")
	var hash_key:=&"_optical_draw_state" if phase==1 or relay else &"_draw_state"
	var first_hash:int=room.get(hash_key)
	var first_draws:=_draws
	var first_end:Vector2=paths[0].to
	check(DisplayServer.get_name()=="headless" or first_draws>0,label+" control positivo de la señal de dibujo GL")
	stone.position=from.lerp(mirror,0.70)
	await _frame_settle(7)
	var current:Array=room.beam_paths.duplicate(true)
	var second_hash:int=room.get(hash_key)
	var second_draws:=_draws
	var second_end:Vector2=current[0].to if not current.is_empty() else Vector2.INF
	check(not current.is_empty() and current[0].kind==&"stone" and _receiver_dark(room,relay) and second_end.distance_to(first_end)>20.0,
		"%s cambia el extremo consultado de la luz sin conceder receptor (Δ=%.2fpx)"%[label,second_end.distance_to(first_end)])
	var redrawn:=second_hash!=first_hash if DisplayServer.get_name()=="headless" else second_draws>first_draws
	check(redrawn,"%s la nueva oclusión invalida el dibujo reducido: hash %d→%d, draw %d→%d"%[label,first_hash,second_hash,first_draws,second_draws])
	await _frame_settle(10)
	check(room.get(hash_key)==second_hash and (DisplayServer.get_name()=="headless" or _draws==second_draws),
		label+" no repite invalidación con misma piedra y mismo haz")
	stone.position=from.lerp(mirror,0.26)
	await _frame_settle(7)
	var returned:Array=room.beam_paths
	check(not returned.is_empty() and returned[0].to.distance_to(first_end)<0.5 and _receiver_dark(room,relay),
		label+" volver a A restaura el segmento físico")
	check(room.get(hash_key)!=second_hash if DisplayServer.get_name()=="headless" else _draws>second_draws,
		label+" también invalida al volver a la oclusión anterior")
	stone.queue_free()
	await _frame_settle(6)
	check(not room.beam_paths.is_empty() and int(room.beam_paths[0].hit)==0,
		label+" retirar piedra restaura paso libre hasta espejo")
	room.draw.disconnect(_mark)
