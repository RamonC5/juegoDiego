extends "res://tools/tests/capture_revision_diego.gd"
## Sonda independiente de la segunda variante de Volcán. No altera el reloj
## local ni coloca a Diego en los apoyos: aparece en la orilla firme y los
## pisa por salto normal. Las capturas son de lectura, no de rendimiento.
const FIELD := preload("res://game/features/levels/biomes/obsidian_lava_field.gd")
const BANK := [6328.0,6408.0,6488.0,6568.0]
const SPLIT_LEFT := 4042.0
const FIRST := 4285.0
const SECOND := 4538.0
const WARM_LEDGE := Vector2(4175.0,600.0)
const SAFE_LEDGE := Vector2(4410.0,620.0)
var _scene: Node2D
var _stage: ForestStage
var _player: DiegoPlayer
var _errors := 0
var _checks := 0
var _viewport := Vector2i(960,540)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		quit(2)
		return
	out = args[0]
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out)) != OK:
		quit(2)
		return
	results = FileAccess.open(out.path_join("inspeccion.jsonl"), FileAccess.WRITE)
	if results == null:
		quit(2)
		return
	var size := OS.get_environment("RITMO_RESOLUCION").split("x")
	if size.size() == 2 and int(size[0]) > 0 and int(size[1]) > 0:
		_viewport = Vector2i(int(size[0]),int(size[1]))
	root.size = _viewport
	root.content_scale_size = _viewport
	if await _load_scene("world_08_level_02",Vector2(6448,600)):
		await _bank()
		await _free_scene()
	if await _load_scene("world_08_level_03",Vector2(3990,600)):
		await _dual_vent()
		await _free_scene()
	results.close()
	await CLEANUP.flush(self)
	print("LECTURA VOLCÁN: %d comprobaciones, %d fallos, %d capturas." % [_checks,_errors,images])
	quit(int(_errors > 0))


func _load_scene(id: String, local_bank: Vector2) -> bool:
	var profile := LevelProgress.new("user://lectura-vapor-%s-%d.progress" % [id,OS.get_process_id()])
	var path := ForestAdventureCatalog.scene_for(id,profile)
	if not _test(ResourceLoader.exists(path,"PackedScene"),"Catálogo: " + id,{}):
		return false
	_scene = (load(path) as PackedScene).instantiate() as Node2D
	_scene.collection_progress = CollectionProgress.new("user://lectura-vapor-%s-%d.collection" % [id,OS.get_process_id()])
	root.add_child(_scene)
	current_scene = _scene
	_stage = _scene.stage
	_player = _scene.player
	_scene.settings.classic_touch = true
	_scene.settings.legacy_touch_zones = false
	_scene.settings.show_touch = true
	_scene.settings.full_jump = true
	_scene.settings.automatic_run = true
	_scene._apply_settings()
	_scene.touch.refresh()
	if is_instance_valid(_scene._reward_toast):
		_scene._reward_toast.hide()
	_player.collision_mask = 1
	_player.foot_sensor.collision_mask = 0
	for enemy in _stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	_player.respawn(local_bank - Vector2(0,7))
	for i in 12:
		await physics_frame
	return _test(_player.is_on_floor() and _player.position.distance_to(local_bank)<8.0,
		"Comienza en banco real, no en refugio",{"pie":[_player.position.x,_player.position.y]})


func _free_scene() -> void:
	_scene.queue_free()
	for i in 4:
		await process_frame


func _bank() -> void:
	var stamps: Array[Vector2] = []
	var modes := []
	for owner_left: float in [5620.0,6608.0]:
		for route: Node2D in _stage.get_meta(&"obsidian_pressure_crossings", []):
			if not is_equal_approx(float(route.get("left_bank")),owner_left):
				continue
			var holds: Array = route.get("_valves")
			var types: Array = route.get("_valve_modes")
			for i in holds.size():
				var p: Vector2 = holds[i]
				if p.x > 6288 and p.x < 6608:
					stamps.append(p)
					modes.append({"x":p.x,"mode":types[i],"left":owner_left})
	stamps.sort_custom(func(a: Vector2,b: Vector2): return a.x<b.x)
	var xs := stamps.map(func(p: Vector2): return p.x)
	_test(xs == BANK,"Cuatro ruedas físicas separadas; banco 8-2",{"centros":xs,"modos":modes})
	var marks := []
	for p in stamps:
		# Centro del disco visible, no pie en la base de colisión.
		marks.append({"id":"rueda %d" % int(p.x), "pos":p - Vector2(0,29)})
	var info := await _shot("8-2-banco-cuatro-mandos",marks)
	_test(info.get("ill_readable",1) == 0,"Las cuatro ruedas tienen margen y no chocan con el mando",info)


func _dual_vent() -> void:
	var route: Node2D = null
	for node: Node2D in _stage.get_meta(&"obsidian_pressure_crossings", []):
		if is_equal_approx(float(node.get("left_bank")),SPLIT_LEFT):
			route = node
			break
	if not _test(is_instance_valid(route) and route.has_method("alternate_nozzles"),"Fase 8-3: cruce nuevo físico",{}):
		return
	var nozzles: Array = route.call("alternate_nozzles")
	_test(nozzles.size()==2 and is_equal_approx(float(nozzles[0]),FIRST) and is_equal_approx(float(nozzles[1]),SECOND),
		"Dos bocas distintas en el mismo cruce",{"bocas":nozzles})
	var field := _stage.get("volcano_lava") as Node2D
	if not _test(is_instance_valid(field),"Cauce real en la fase",{}):
		return
	if not _test(await _jump(WARM_LEDGE,140),"Salto real de orilla a apoyo previo, no recolocado",_player_row()):
		return
	_player.controls.clear_virtual()
	var first_cue := false
	for i in 430:
		await physics_frame
		var p: Dictionary = _pool(field,route)
		if p.is_empty() or not p.has("schedule"):
			break
		var warnings := _warning_now(p)
		if warnings == [FIRST] and _warning_fraction(p,FIRST) >= 0.42:
			first_cue = true
			var info := await _shot("8-3-aviso-primero-desde-apoyo",[{"id":"boca activa", "pos":Vector2(FIRST,field.call("surface",p)-10.0)}, {"id":"refugio siguiente", "pos":SAFE_LEDGE}])
			info["carga_aviso"] = _warning_fraction(p,FIRST)
			_test(info.get("ill_readable",1)==0,"Primer aviso y refugio se ven antes del salto", info)
			break
	if not _test(first_cue,"Aviso nace solo en la primera salida en su turno",_player_row()):
		return
	var first_ball := false
	for i in 280:
		await physics_frame
		var p := _pool(field,route)
		var at: Vector2 = field.call("ball_at",p,float(p.clock))
		if at.is_finite() and absf(at.x-FIRST)<=3.0:
			first_ball = true
		elif first_ball and not at.is_finite():
			break
	if not _test(first_ball and _player.health==3,"Usuario puede esperar el primer vuelo en apoyo seguro", _player_row()):
		return
	if not _test(await _jump(SAFE_LEDGE,150),"Cruza el primer hueco con salto y alcanza refugio real y620",_player_row()):
		return
	_player.controls.clear_virtual()
	# Referencia con los mismos pies y ambas bocas en reposo, para una
	# comparación local de contraste que no confunda el brillo con un
	# encuadre distinto. No se toca el reloj ni el modo de las ruedas.
	for i in 12:
		await physics_frame
	var quiet := false
	for i in 430:
		await physics_frame
		var p := _pool(field,route)
		var ball: Vector2 = field.call("ball_at",p,float(p.clock))
		if _warning_now(p).is_empty() and not ball.is_finite():
			quiet = true
			var y: float = field.call("surface",p) - 10.0
			var info := await _shot("8-3-bocas-en-reposo-desde-refugio",[
				{"id":"boca primero", "pos":Vector2(FIRST,y)},
				{"id":"boca segundo", "pos":Vector2(SECOND,y)}, {"id":"refugio ocupado", "pos":SAFE_LEDGE}])
			_test(info.get("ill_readable",1)==0,"Ambas bocas quietas quedan en cuadro y fuera del HUD",info)
			break
	if not _test(quiet,"Turno en reposo real desde el refugio",_player_row()):
		return
	var seen_cues := {}
	var seen_balls := {}
	var multi := false
	for i in 495:
		await physics_frame
		var p := _pool(field,route)
		var warnings := _warning_now(p)
		multi = multi or warnings.size()>1
		for x: float in warnings:
			if not seen_cues.has(x) and _warning_fraction(p,x) >= 0.42:
				seen_cues[x] = p.clock
				var name := "primero" if x==FIRST else "segundo"
				var info := await _shot("8-3-aviso-"+name+"-desde-refugio",
					[{"id":"boca "+name, "pos":Vector2(x,field.call("surface",p)-10.0)}, {"id":"refugio ocupado", "pos":SAFE_LEDGE}])
				info["carga_aviso"] = _warning_fraction(p,x)
				_test(info.get("ill_readable",1)==0,"Aviso "+name+" y apoyo seguro en cuadro",info)
		var ball_at: Vector2 = field.call("ball_at",p,float(p.clock))
		if ball_at.is_finite():
			for source: float in nozzles:
				if absf(ball_at.x-source)<=3.0:
					seen_balls[source] = true
		if seen_cues.size() == 2 and seen_balls.size() == 2:
			break
	_test(seen_cues.size()==2 and seen_balls.size()==2 and not multi and _player.health==3 and _player.is_on_floor(),
		"Desde el mismo refugio: dos avisos no simultáneos, dos vuelos físicos y sin daño", {"cues":seen_cues,"balls":seen_balls,"estado":_player_row()})


func _pool(field: Node2D, route: Node2D) -> Dictionary:
	for p: Dictionary in field.get("pools"):
		if p.get("cross") == route:
			return p
	return {}


func _warning_now(p: Dictionary) -> Array[float]:
	var values: Array[float] = []
	if p.is_empty():
		return values
	for item: Vector2 in p.get("schedule", []):
		var dt := float(p.clock) - item.y + FIELD.WARNING
		if dt >= 0.0 and dt < FIELD.WARNING:
			values.append(item.x)
	return values


func _warning_fraction(p: Dictionary, x: float) -> float:
	for item: Vector2 in p.get("schedule", []):
		if is_equal_approx(x,item.x):
			return (float(p.clock) - item.y + FIELD.WARNING) / FIELD.WARNING
	return -1.0


func _jump(target: Vector2, max_ticks: int) -> bool:
	_player.controls.request_tap_jump()
	var rose := false
	for i in max_ticks:
		var remaining := target.x - _player.position.x
		_player.controls.set_virtual_axis(clampf((remaining - 0.10 * _player.velocity.x) / 36.0, -0.85, 1.0))
		await physics_frame
		if not _player.is_on_floor():
			rose = true
		if _player.dead:
			break
		if rose and _player.is_on_floor() and absf(_player.position.y - target.y) < 6.0 and absf(_player.position.x-target.x)<13.0:
			_player.controls.clear_virtual()
			return true
	_player.controls.clear_virtual()
	return false


func _shot(name: String, markers: Array) -> Dictionary:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	var canvas := _stage.get_global_transform_with_canvas()
	var view_rect := Rect2(Vector2.ZERO,Vector2(root.size))
	var hud: Control = _scene._top_panel
	var touched := []
	var lost := 0
	for d: Dictionary in markers:
		var hit: Vector2 = canvas * d.pos
		var margin := minf(minf(hit.x,view_rect.end.x-hit.x),minf(hit.y,view_rect.end.y-hit.y))
		var overlap := hud.get_global_rect().grow(8).has_point(hit)
		for control: StringName in [&"action",&"jump",&"pad"]:
			var rect: Rect2 = _scene.touch.control_rect(control)
			overlap = overlap or rect.grow(8).has_point(hit)
		if margin<12.0 or overlap:
			lost += 1
		touched.append({"id":d.id,"px":[hit.x,hit.y],"margen":margin,"ocultacion_hud":overlap})
	if DisplayServer.get_name() != "headless":
		var image := root.get_texture().get_image()
		if image != null and image.save_webp(out.path_join(name+".webp"),true,0.87)==OK:
			images += 1
			image.adjust_bcs(1.0,1.0,0.0)
			if image.save_webp(out.path_join(name+"-gris.webp"),true,0.87)==OK:
				images += 1
		else:
			_test(false,"Imagen requerida: "+name,{})
	return {"foto":name,"ill_readable":lost,"marcadores":touched,"estado":_player_row()}


func _player_row() -> Dictionary:
	return {"pos":[_player.position.x,_player.position.y],"salud":_player.health,"suelo":_player.is_on_floor(),
		"t_sim":_stage.seconds,"resolucion":[root.size.x,root.size.y]}


func _test(ok: bool, label: String, payload: Dictionary) -> bool:
	_checks += 1
	_errors += int(not ok)
	results.store_line(JSON.stringify({"ok":ok,"criterio":label,"dato":payload}))
	results.flush()
	print("%s %s %s" % ["OK" if ok else "FALLO",label,payload])
	return ok
