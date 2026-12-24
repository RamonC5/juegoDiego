extends "res://tools/tests/test_volcan_reactive_pursuit.gd"
## V8: cronometra un gesto real, no llama a _begin_tell ni cambia el
## reloj del actor. Los bancos son plazas reales y una llegada lícita.
var legacy := false


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):Engine.physics_ticks_per_second=int(arg.trim_prefix("--ticks="))
		if arg=="--legacy":legacy=true
	dt=1.0/float(Engine.physics_ticks_per_second)
	root.size = Vector2i(640,360) if OS.has_environment("SUPER_DIEGO_VOLCAN_REACTIVE_COMPACT") else Vector2i(1280,720)
	root.content_scale_size=root.size
	var scratch:="user://volcan-charge-%d"%OS.get_process_id()
	var progress:=LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes",false)
	for phase in [1,2,3]:
		await _open(progress,scratch,phase)
		var fixtures: Array = [[0,100.0],[1,100.0],[5,135.0]] if phase==1 else ([[6,105.0],[1,-110.0]] if phase==2 else [[2,95.0]])
		for f in fixtures:
			await _charge_duration(stage.enemies[int(f[0])],float(f[1]))
		await _close_room()
	await CLEAN.flush(self)
	print("VOLCÁN V8 CARGA: ",checks," comprobaciones, ",failures," fallos · ",Engine.physics_ticks_per_second," Hz")
	quit(int(failures>0))


func _expected(actor:BiomeEnemy)->float:
	var old:=maxf(.58,float(actor.design.windup))
	if actor.encounter_role==&"practica":old=maxf(.90,old+.16)
	elif actor.encounter_role==&"cruce":old=maxf(.82,old+.07)
	if legacy:return old
	var giant:=actor._height>=88.0 or int(actor.design.get("forest_combat_tier",0))>=2
	var heavy:=actor._height>=65.0 or str(actor.design.attack) in ["slam","stomp","spikes","ink","drop","beam","charge","breach"] or actor._big_tactic!=&""
	var lower:=.60 if giant else (.52 if heavy else .42)
	if actor.encounter_role==&"practica":lower=maxf(lower,.58)
	elif actor.encounter_role==&"cruce":lower=maxf(lower,.52)
	return minf(old,minf(old,maxf(lower,old*(.72 if giant else .66)))*1.20)


func _charge_duration(actor:BiomeEnemy,offset:float)->void:
	await _isolated_start(actor,offset)
	if actor.is_flyer():
		hero.respawn(Vector2(actor._home.x+offset,600),3)
		hero.invulnerability=0.0
		await _step(6)
	var label:="%s h%.0f #%d"%[actor.kind,actor._height,actor.spawn_index]
	if not _check(await _wait_live(actor),label+" entra en gesto real"):return
	var before:=actor.strike_count
	var nominal:=actor.duration
	var elapsed:=0.0
	var stable:=true
	var committed:=false
	var samples:=0
	for i in ceili(2.5/dt):
		if actor.action!=BiomeEnemy.Action.TELL:
			committed=actor.action==BiomeEnemy.Action.STRIKE and actor.strike_count==before+1
			break
		stable=stable and hero.health==3 and actor._trace.is_empty() and not actor._struck
		await _step(1)
		elapsed+=dt
		samples+=1
	var expected:=_expected(actor)
	print("VOLCAN_CARGA ",label," nominal=",nominal," real=",elapsed," esperado=",expected," muestras=",samples," compromiso=",committed," vida=",hero.health)
	_check(absf(nominal-expected)<.001,label+" duración coincide con contrato y talla")
	_check(committed and stable and elapsed>=nominal-dt*1.1 and elapsed<=nominal+.32,
		label+" cambia a STRIKE por física real, sin golpe anticipado ni puntería futura")
