extends SceneTree
## Sonda de arte A/B en escenas reales del quinto mundo. Las muestras son
## encuadres de puntos concretos, NO una partida ni un recorrido completo.
## No altera daño, colisión, progreso, reloj, posiciones de mecanismos ni
## fauna. La reaparición sólo coloca a Diego en el inicio de cada muestra.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
const ROUTES := [[15985.0,16465.0,30605.0,31245.0],
	[13970.0,14540.0,33720.0,34775.0], [1055.0,1580.0,49730.0,50295.0]]
var _dir := "user://crystal-visual"
var count := 0
var failures := 0
var _compact := false
var _fixed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	AudioServer.set_bus_mute(0, true)
	_fixed=OS.get_environment("CRYSTAL_VISUAL_FIXED")=="1"
	if OS.get_environment("CRYSTAL_VISUAL_SCOPE")=="1":
		await _scope()
		print("CRISTAL A/B ALCANCE: ",count," capturas, ",failures," fallos.")
		quit(0 if failures==0 else 1)
		return
	var res_filter := OS.get_environment("CRYSTAL_VISUAL_COMPACT")
	for dims: Vector2i in [Vector2i(1280,720), Vector2i(640,360)]:
		_compact = dims.x == 640
		if (res_filter == "1" and not _compact) or (res_filter == "0" and _compact):
			continue
		root.size = dims
		root.content_scale_size = dims
		for phase in [1,2,3]:
			var phase_filter:=int(OS.get_environment("CRYSTAL_VISUAL_PHASE"))
			if phase_filter in [1,2,3] and phase!=phase_filter:
				continue
			seed(98631+phase*197)
			var save := "user://crystal-visual-%d-%d-%d" % [OS.get_process_id(), dims.x, phase]
			var scene := (load("res://game/boot/campaign/world_05/level_%02d.tscn" % phase) as PackedScene).instantiate()
			scene.collection_progress = CollectionProgress.new(save + ".collection")
			root.add_child(scene)
			current_scene = scene
			scene.progress = LevelProgress.new(save)
			scene.player.controls.automatic_run = false
			scene.settings.menu_reduced_motion = _compact
			scene.settings.left_handed = _compact
			scene._apply_settings()
			scene.touch.refresh()
			await _ticks(38)
			var stage: ForestStage = scene.stage
			var hero: DiegoPlayer = scene.player
			var geode: Node2D = stage.get_node_or_null("CrystalResonance")
			if is_instance_valid(geode):
				# Primer símbolo desde el borde de la losa: contacto real.
				var note := int(geode.get("sequence")[0])
				var pad := geode.position + Vector2(CrystalCaves.PAD_X[note], 0)
				var approach:=pad+Vector2(-74,0)
				if geode.has_method("pad_point"):
					pad=geode.position+Vector2(geode.call("pad_point",note))
				await _arrive(hero, approach)
				await _snap("%dx%d-5-%d-geoda-reposo" % [dims.x,dims.y,phase], hero, approach)
				await _arrive(hero, pad)
				await _ticks(9)
				await _snap("%dx%d-5-%d-geoda-placa" % [dims.x,dims.y,phase], hero, pad)
			var native: Node2D
			if not stage.throw_targets.is_empty():
				native = stage.throw_targets[0]
			if is_instance_valid(native):
				var floor := _support(stage, native.position - Vector2(70,0))
				await _arrive(hero, floor)
				await _snap("%dx%d-5-%d-estacion" % [dims.x,dims.y,phase], hero, floor)
			if not stage.root_gates.is_empty():
				var gate:=stage.root_gates[0]
				var floor:=_support(stage, gate.position - Vector2(120, 0))
				await _arrive(hero, floor)
				await _snap("%dx%d-5-%d-porton" % [dims.x,dims.y,phase], hero, floor)
			if not stage.bridges.is_empty():
				var bridge:=stage.bridges[0]
				var floor:=_support(stage, bridge.position - Vector2(84, 0))
				await _arrive(hero, floor)
				await _snap("%dx%d-5-%d-foso" % [dims.x,dims.y,phase], hero, floor)
			var route_points: Array = ROUTES[phase-1]
			for k in route_points.size():
				if _compact and k % 2 == 0:
					continue
				var at := _support(stage,Vector2(route_points[k],600 if k%2 == 0 else 420))
				await _arrive(hero,at)
				await _snap("%dx%d-5-%d-ruta-%d" % [dims.x,dims.y,phase,k],hero,at)
			await AUDIO.retire_scene(self,scene)
			await _ticks(4)
			print("CRISTAL CIERRE 5-",phase," cacheAtlas=",ResourceLoader.has_cached("res://game/assets/textures/remaster/world5.webp")," huérfanos=",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)," texturasMiB=",Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0)
	print("CRISTAL A/B GL: ",count," capturas, ",failures," fallos.")
	quit(0 if failures == 0 else 1)


func _support(stage: ForestStage, aim: Vector2) -> Vector2:
	var best := INF
	var at := aim
	for child in stage.get_children():
		var body := child as ForestPlatform
		if body == null or not body.visible or body.collision_layer == 0 or body.dimensions.x < 45:
			continue
		var pos := Vector2(clampf(aim.x, body.position.x+20,body.position.x+body.dimensions.x-20),body.position.y)
		var cost := absf(pos.x-aim.x) + 0.35*absf(pos.y-aim.y)
		if cost < best:
			best = cost
			at = pos
	return at


func _arrive(hero:DiegoPlayer, at:Vector2) -> void:
	hero.controls.clear_virtual()
	hero.respawn(at - Vector2(0,14))
	await _ticks(10)


func _ticks(frames:int)->void:
	for i in frames:
		await physics_frame
		await process_frame


func _snap(name:String, hero:DiegoPlayer, at:Vector2, scope:bool=false)->void:
	var scene:Node2D=current_scene
	var cam:Camera2D=scene._camera
	var previous:=cam.zoom
	if _fixed or scope:
		# Sólo encuadre técnico. Misma posición/zoom en base/candidato,
		# sin tocar física ni progreso. Al terminar el control vuelve a
		# la cámara real (la otra serie prueba su composición auténtica).
		scene.set_process(false)
		cam.zoom=Vector2.ONE*(0.56 if root.size.x==640 else 1.0)
		cam.position=Vector2(at.x if scope else at.x+110.0,at.y-100.0 if scope else 415.0)
		cam.force_update_scroll()
		var center:=cam.get_screen_center_position()
		scene.backdrop.camera_x=center.x
		scene.backdrop.camera_y=center.y
	var draws := PackedFloat32Array()
	# Tomar cinco cuadros contiguos para que el número no sea un único pico.
	for i in 5:
		await RenderingServer.frame_post_draw
		draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	draws.sort()
	var img := root.get_texture().get_image()
	if img == null or img.save_png(_dir.path_join(name+".png")) != OK:
		failures += 1
		if _fixed or scope:
			cam.zoom=previous
			scene.set_process(true)
			scene._camera_look_reset=true
		return
	count += 1
	print("CRISTAL ",name," solicitado=",at," pie=",hero.position," salud=",hero.health,
		" centro=",cam.get_screen_center_position()," zoom=",cam.zoom," llamadas_mediana=",draws[2]," textureMiB=",Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0)
	if _fixed or scope:
		cam.zoom=previous
		scene.set_process(true)
		scene._camera_look_reset=true


func _scope()->void:
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	for world in [2,3,6]:
		seed(182736+world)
		var entry:Dictionary=ForestAdventureCatalog.levels_for("world_%02d"%world)[1]
		var scene:Node2D=(load(entry.scene) as PackedScene).instantiate()
		scene.collection_progress=CollectionProgress.new("user://crystal-visual-scope-%d-%d"%[OS.get_process_id(),world])
		root.add_child(scene)
		current_scene=scene
		scene.settings.menu_reduced_motion=true
		scene.player.controls.automatic_run=false
		scene._apply_settings()
		await _ticks(12)
		var stage:ForestStage=scene.stage
		if stage.moving_platforms.is_empty():
			failures+=1
		else:
			var mover:ForestMovingPlatform=stage.moving_platforms[0]
			await _arrive(scene.player,_support(stage,mover.definition.start_position-Vector2(115,0)))
			# Idéntico instante de la plataforma, mismo zoom y punto de apoyo.
			var at:=mover.position
			print("ALCANCE mundo=",world," mover=",mover.definition.platform_id," posición=",at," ciclo=",mover.elapsed)
			await _snap("alcance-mundo-%d"%world,scene.player,at,true)
		await AUDIO.retire_scene(self,scene)
		await _ticks(4)
