extends "res://tools/tests/test_swamp_reactive_pursuit.gd"
## Compara el intervalo físico entre gesto y salida en el mismo terreno.
## Solo el enemigo examinado queda activo en cada banco, no se escribe
## en su reloj, ni se provoca ataque mediante una llamada privada.
var shortened := false


func _timing(spec:Array)->void:
	var label:="%s h real"%spec[1]
	if not await _start(spec,true):
		await _end()
		return
	if not await _place(spec[3],label) or not _check(await _await_tell(),label+" entra TELL por percepción"):
		await _end()
		return
	var started:=Engine.get_physics_frames()
	var nominal:=enemy.duration
	var old:=maxf(.58,float(enemy.design.windup))
	if enemy.encounter_role==&"practica":old=maxf(.90,old+.16)
	elif enemy.encounter_role==&"cruce":old=maxf(.82,old+.07)
	var safe:=true
	var committed:=false
	for i in ceili(rate*2.0):
		await _ticks(1)
		if enemy.action==BiomeEnemy.Action.STRIKE:
			committed=true
			break
		safe=safe and hero.health==3
		if hero.dead or not enemy.active:break
	var elapsed:=float(Engine.get_physics_frames()-started)/rate
	var bound:=old*.90+.08 if shortened else old+.001
	_check(committed and safe and nominal<=bound and elapsed<=nominal+.15+1.0/rate,label+" · suelta física antes del presupuesto, daño no anticipado")
	print("SWAMP_TIMING ",label," clase=",enemy._height," rol=",enemy.encounter_role," old=",old," nominal=",nominal," real=",elapsed," esperado_acortado=",shortened)
	await _end()


func _timing_surface()->void:
	var label:="Turbiona sobre balsa 6-3"
	if not await _start([3,"turbiona",18552.0],true):
		await _end()
		return
	var channel:=enemy.get("_water_channel") as RootSwamp
	var raft:=channel.raft
	hero.respawn(raft.global_position-Vector2(0,30),3)
	enemy.set_physics_process(true)
	for i in ceili(rate*1.4):
		await _ticks(1)
		if raft.carries(hero):break
	if not _check(raft.carries(hero),label+" · soporte físico"):
		await _end()
		return
	var started:=-1
	var nominal:=0.0
	var elapsed:=INF
	var safe:=true
	var committed:=false
	for i in ceili(rate*7.0):
		var gap:=60.0-(hero.position.x-raft.position.x)
		_axis(signf(gap) if absf(gap)>16.0 else 0.0)
		await _ticks(1)
		if enemy.action==BiomeEnemy.Action.TELL and started<0:
			started=int(Engine.get_physics_frames())
			nominal=enemy.duration
		if enemy.action==BiomeEnemy.Action.STRIKE and started>=0:
			committed=true
			elapsed=float(int(Engine.get_physics_frames())-started)/rate
			break
		safe=safe and hero.health==3
		if hero.dead or not enemy.active:break
	_release()
	var bound:=1.16 if shortened else 1.26
	_check(committed and safe and nominal<=bound and elapsed<=nominal+.15+1.0/rate,label+" · salto sale físicamente tras gesto")
	print("SWAMP_TIMING ",label," old=1.25 nominal=",nominal," real=",elapsed," esperado_acortado=",shortened)
	await _end()


func _run()->void:
	var args:=OS.get_cmdline_user_args()
	root.size=Vector2i(640,360) if args.has("--compacto") else Vector2i(1280,720)
	root.content_scale_size=root.size
	tactile=args.has("--tactil") or args.has("--espejo")
	mirror=args.has("--espejo")
	shortened=args.has("--nuevo")
	for arg in args:
		if arg.begins_with("--fps="):rate=float(arg.trim_prefix("--fps="))
	Engine.physics_ticks_per_second=int(rate)
	scratch="user://swamp-charge-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	for spec in SWAMP_CASES:
		await _timing(spec)
	await _timing_surface()
	await CLEANUP.flush(self)
	print("PANTANO RITMO: %d comprobaciones, %d fallos · %.0f"%[checks,failures,rate])
	quit(int(failures>0))
