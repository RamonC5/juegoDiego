extends SceneTree
## Captura de lectura de la SEGUNDA revisión del recorrido. Las abscisas
## son puntos comunes de la etapa antes/después, no una partida completa.
## El punto de apoyo se busca en el terreno físicamente existente.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
# Inicio/tercios y los dos nuevos tramos de cada aventura, más salida.
const POINTS := [
	[Vector2(2145,600),Vector2(5310,600),Vector2(11520,600),Vector2(16900,600),
		Vector2(18380,600),Vector2(33110,600),Vector2(42780,600)],
	[Vector2(2145,600),Vector2(6220,600),Vector2(12320,600),Vector2(16940,600),
		Vector2(27770,600),Vector2(39480,600),Vector2(43040,600)],
	[Vector2(2145,600),Vector2(6220,600),Vector2(13280,600),Vector2(23120,600),
		Vector2(31200,600),Vector2(39480,600),Vector2(43040,600)],
]
const FOCAL := [[3,5],[3,5],[3,5]]
var out := ""
var count := 0
var failures := 0
var _quiet := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out = "user://ruins-v2-arte" if args.is_empty() else args[0]
	_quiet = "quiet" in args
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var profile := CollectionProgress.new("user://ruins-v2-arte-%d" % OS.get_process_id())
	AudioServer.set_bus_mute(0,true)
	var resolutions := [Vector2i(1280,720)] if _quiet else [Vector2i(1280,720),Vector2i(1200,540),Vector2i(640,360)]
	for resolution in resolutions:
		root.size=resolution
		root.content_scale_size=resolution
		for i in 3:
			await physics_frame
		for phase in [1,2,3]:
			var scene := (load("res://game/boot/campaign/world_03/level_%02d.tscn" % phase) as PackedScene).instantiate()
			scene.collection_progress=profile
			root.add_child(scene)
			current_scene=scene
			await _ticks(5)
			scene.player.controls.automatic_run=false
			# La variante de composición deja caducar las indicaciones
			# de entrada por su tiempo NORMAL, sin ocultar el HUD.
			if _quiet:
				await _ticks(420)
			var points:Array=POINTS[phase-1]
			var slots:Array=range(points.size()) if resolution.x==1280 else FOCAL[phase-1]
			for i in slots:
				var target:Vector2=points[i]
				var at:=_support(scene.stage,target)
				# Cámara y cuerpo real: no desactivar fauna, colisiones,
				# daño ni velocidad. No se asigna progreso/llaves.
				scene.player.respawn(at-Vector2(0,20))
				await _ticks(24)
				await _save("%dx%d-3-%d-tramo-%02d" %[resolution.x,resolution.y,phase,i],target,scene.player)
			scene.process_mode=Node.PROCESS_MODE_DISABLED
			_stop_positional(scene)
			await AUDIO.flush(self)
			current_scene=null
			scene.queue_free()
			await _ticks(4)
	print("CAPTURAS RUINAS V2: %d capturas, %d fallos." %[count,failures])
	quit(0 if failures==0 else 1)


func _support(stage:ForestStage,point:Vector2) -> Vector2:
	var chosen:=point
	var best:=INF
	for child in stage.get_children():
		var tile:=child as ForestPlatform
		if tile==null or not tile.visible or tile.collision_layer==0 or tile.dimensions.x<45.0:
			continue
		var x:=clampf(point.x,tile.position.x+20.0,tile.position.x+tile.dimensions.x-20.0)
		var feet:=Vector2(x,tile.position.y)
		# Preferir la abscisa solicitada; en un foso o tramo alterado
		# no fingir que hay apoyo en el aire. Registrar posición real.
		var cost:=absf(feet.x-point.x)+0.23*absf(feet.y-point.y)
		if cost<best:
			best=cost
			chosen=feet
	return chosen


func _ticks(frames:int) -> void:
	for _i in frames:
		await physics_frame
		await process_frame


func _save(label:String,requested:Vector2,hero:DiegoPlayer) -> void:
	var draws:=PackedFloat32Array()
	var ms:=PackedFloat32Array()
	var last:=Time.get_ticks_usec()
	for i in 32:
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		if i>0:
			ms.append(float(now-last)/1000.0)
		last=now
		draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	draws.sort()
	ms.sort()
	var image:=root.get_texture().get_image()
	if image==null or image.save_png(out.path_join(label+".png"))!=OK:
		failures+=1
	else:
		count+=1
		print("Captura ",label," / objetivo=",requested,", pies=",hero.global_position,
			", draws_mediana=",draws[16],", p95_software_ms=",ms[29],
			", texturesMiB=",Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0,
			", vidas=",hero.health)


func _stop_positional(node:Node) -> void:
	if node is AudioStreamPlayer2D:
		(node as AudioStreamPlayer2D).stop()
	elif node is AudioStreamPlayer3D:
		(node as AudioStreamPlayer3D).stop()
	for child in node.get_children():
		_stop_positional(child)
