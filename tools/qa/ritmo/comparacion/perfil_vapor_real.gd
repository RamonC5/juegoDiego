extends "volcan_ruedas_y_vapor.gd"
## Escena en reloj real. La estación común es una orilla jugable y equivalente
## en ambas copias. Solo la candidata pisa su refugio nuevo con dos saltos.
## Agrupa intervalos entre cuadros del render por el estado físico que ve ese frame:
## cámara fija real, tiempo local original, sin intervenir en el cauce.

const COMMON := Vector2(3990.0,600.0)
var _raw: FileAccess
var _wanted := "orilla"
var _cycles := 2

func _run() -> void:
	if _forced_clock_requested() or DisplayServer.get_name() == "headless":
		push_error("Perfil de vapor exige reloj real con render y no write-movie.")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		quit(2)
		return
	out = args[0]
	results = FileAccess.open(out.path_join("reloj.jsonl"),FileAccess.WRITE)
	_raw = FileAccess.open(out.path_join("cuadros.jsonl"),FileAccess.WRITE)
	if results == null or _raw == null:
		quit(2)
		return
	_wanted = OS.get_environment("RITMO_VAPOR_ESTACION")
	if _wanted.is_empty():
		_wanted = "orilla"
	if _wanted not in ["orilla","refugio"]:
		push_error("RITMO_VAPOR_ESTACION debe ser orilla o refugio.")
		quit(2)
		return
	var cycles_env := OS.get_environment("RITMO_VAPOR_CICLOS")
	_cycles = clampi(int(cycles_env),2,8) if not cycles_env.is_empty() else 2
	var dims := OS.get_environment("RITMO_RESOLUCION").split("x")
	if dims.size() == 2:
		_viewport = Vector2i(int(dims[0]),int(dims[1]))
	root.size = _viewport
	root.content_scale_size = _viewport
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	seed(REPEATABLE_SEED)
	if await _load_scene("world_08_level_03",COMMON):
		var field := _stage.get("volcano_lava") as Node2D
		if _test(is_instance_valid(field),"Cauce activo",{}):
			var p := _focus_pool(field)
			if _test(not p.is_empty(),"Localiza el cruce x4042",{}):
				var schedule := _times(p)
				if _wanted == "orilla":
					await _sample(field,p,schedule)
				elif _test(schedule.size()==2,"Solo candidata: dos respiraderos en el refugio nuevo",{}):
					if _test(await _enter_refuge(field,p),"Refugio realmente pisado desde la orilla",_player_row()):
						await _sample(field,p,schedule)
		await _free_scene()
	_raw.close()
	results.close()
	await CLEANUP.flush(self)
	print("VAPOR REAL (%s): %d comprobaciones, %d fallos." % [_wanted,_checks,_errors])
	quit(int(_errors > 0))


func _focus_pool(field: Node2D) -> Dictionary:
	for p: Dictionary in field.get("pools"):
		if is_equal_approx(float(p.get("left")),SPLIT_LEFT):
			return p
	return {}


func _times(p: Dictionary) -> Array[Vector2]:
	var seq: Array[Vector2] = []
	if p.has("schedule"):
		seq.assign(p.schedule)
	else:
		seq.append(Vector2(float(p.vent),float(p.period)-float(p.offset)))
	return seq


func _sample(field: Node2D, p: Dictionary, schedule: Array[Vector2]) -> void:
	for i in WARMUP_FRAMES:
		await RenderingServer.frame_post_draw
	var deadline := Time.get_ticks_usec() + 14_000_000
	# Esperar una vuelta completa real para medir ciclos, sin editar clock.
	var last_clock := float(p.clock)
	var reached_zero := false
	while Time.get_ticks_usec() < deadline and bool(field.call("vents_open",p)):
		await RenderingServer.frame_post_draw
		var clock: float = float(p.clock)
		if clock < last_clock:
			reached_zero = true
			break
		last_clock = clock
	if not _test(reached_zero,"Respiradero activo y reloj local sin editar",{"clock":p.get("clock"),"mode":int(p.cross.get("mode")) if is_instance_valid(p.cross) else -1}):
		return
	last_clock = float(p.clock)
	var ticks := Time.get_ticks_usec()
	var begin := ticks
	var begin_sim := _stage.seconds
	var hp := _player.health
	var anchor := _player.position
	var camera_at: Vector2 = _scene._camera.position
	var ncycles := 0
	var rows: Array[Dictionary] = []
	var series := {}
	while ncycles < _cycles and Time.get_ticks_usec() - begin < 55_000_000:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var clock: float = float(p.clock)
		var stage_ball: Vector2 = field.call("ball_at",p,clock)
		if clock < last_clock:
			ncycles += 1
		var phase := "reposo"
		var nozzle := -1
		for data in schedule:
			if clock >= data.y - FIELD.WARNING and clock < data.y:
				phase = "aviso"
				nozzle = int(roundf(data.x))
		if stage_ball.is_finite():
			phase = "vuelo"
			nozzle = int(roundf(stage_ball.x))
		var bucket := "%s@%d" % [phase,nozzle] if nozzle >= 0 else phase
		var interval := (now-ticks) / 1000.0
		var calls := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		series.get_or_add(bucket, []).append(interval)
		series.get_or_add("todos", []).append(interval)
		rows.append({"ms":interval, "estado":phase,"origen_x":nozzle,"reloj_local_s":clock,
			"vuelta":ncycles,"drawcalls":calls,"s_sim":_stage.seconds-begin_sim})
		ticks = now
		last_clock = clock
		if _player.dead or _player.health != hp or not _player.is_on_floor():
			break
	for d in rows:
		_raw.store_line(JSON.stringify(d))
	_raw.flush()
	var packed := {}
	for key in series:
		var times: Array = series[key]
		times.sort()
		var num := times.size()
		packed[key] = {"n":num,"p50":snappedf(float(times[ceili(0.50*num)-1]),0.01),
			"p95":snappedf(float(times[ceili(0.95*num)-1]),0.01),"max":snappedf(float(times[-1]),0.01)}
	var nozzle_defs := []
	for d in schedule:
		nozzle_defs.append([d.x,d.y])
	var cycle_s: float = float(p.cycle) if p.has("cycle") else float(p.period)-float(p.offset)+2.0*float(p.velocity)/FIELD.GRAVITY+0.085
	var sums := {"muestras":rows.size(),"vueltas":ncycles,"segundos_sim":_stage.seconds-begin_sim,
		"segundos_reloj":(ticks-begin)/1_000_000.0,"boquillas":nozzle_defs,"periodo_local":cycle_s,
		"pos_inicio":[anchor.x,anchor.y],"pos_fin":[_player.position.x,_player.position.y],
		"camera_inicio":[camera_at.x,camera_at.y],"salud":[hp,_player.health],"reparto":packed,
		"modo":int(p.cross.get("mode")) if is_instance_valid(p.cross) else -1,
		"fase":_wanted,"resolucion":[root.size.x,root.size.y],"render":RenderingServer.get_video_adapter_name()}
	var enough := ncycles == _cycles and _player.is_on_floor() and _player.health == hp and _player.position.distance_to(anchor) < 4.0
	for d in schedule:
		for label in ["aviso","vuelo"]:
			enough = enough and packed.get("%s@%d" % [label,int(roundf(d.x))],{}).get("n",0) >= 16
	_test(enough,"Misma postura/salud, vueltas y muestras en cada estado local",sums)


func _enter_refuge(field: Node2D, p: Dictionary) -> bool:
	if not await _jump(WARM_LEDGE,140):
		return false
	var fired := false
	for i in 430:
		await physics_frame
		var ball: Vector2 = field.call("ball_at",p,float(p.clock))
		if ball.is_finite() and absf(ball.x-FIRST)<=3.0:
			fired = true
		elif fired and not ball.is_finite():
			return await _jump(SAFE_LEDGE,150)
	return false
