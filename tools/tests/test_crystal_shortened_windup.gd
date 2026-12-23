extends "res://tools/tests/test_crystal_fauna_safety.gd"
## V6. Mide la duración física TELL→STRIKE en plazas auténticas.
## Mismo guion en referencia y candidato, no escribe estados, salud ni IA.
var dt := 1.0 / 60.0
var baseline := OS.has_environment("CRYSTAL_WINDUP_BASELINE")


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			Engine.physics_ticks_per_second = int(arg.trim_prefix("--ticks="))
	dt = 1.0 / float(Engine.physics_ticks_per_second)
	root.size = Vector2i(640, 360) if OS.has_environment("CRYSTAL_FAUNA_COMPACT") else Vector2i(1280,720)
	root.content_scale_size = root.size
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	for phase in [1,2,3]:
		await _open(phase)
		var fixtures := [[2,-105.0,0.0],[1,-120.0,115.0],[4,-24.0,115.0]] if phase==1 else ([[6,-85.0,0.0]] if phase==2 else [[4,-65.0,0.0]])
		for fixture in fixtures:
			var actor := stage.enemies[int(fixture[0])] as BiomeEnemy
			await _start_at(actor._home + Vector2(float(fixture[1]),float(fixture[2])))
			await _measure(actor)
		if phase==1:
			var medium := stage.enemies[int(stage.get_meta(MEDIUM,-1))] as BiomeEnemy
			await _start_at(medium._home + Vector2(-145.0,0))
			await _measure(medium)
		if phase==2:
			var large := stage.enemies[int(stage.get_meta(&"big_fauna_index",-1))] as BiomeEnemy
			await _start_at(large._home + Vector2(-175.0,0))
			await _measure(large)
			var bridge := stage.bridges[0]
			await _start_at(bridge.to_global(bridge.call("shore_point", 1)))
			bridge.restore_open()
			# Wait from the first observed TELL, not after a partial timer.
			await _measure(stage.enemies[int(stage.get_meta(BIRD,-1))])
		await CLEAN.retire_scene(self,main)
		main=null
		stage=null
		hero=null
	for suffix in [".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await CLEAN.flush(self)
	print("CRISTAL CARGA · %d comprobaciones, %d fallos, %.1fHz, %s" % [checks,failures,1.0/dt,str(root.size)])
	quit(0 if failures==0 else 1)


func _measure(actor: BiomeEnemy) -> void:
	var label := "%s #%d%s" % [actor.kind,actor.spawn_index," eco" if bool(actor.design.get("echo_crossing",false)) else ""]
	if not _check(await _wait_tell(actor),label+": empieza preparando con Diego visible y vivo"):
		return
	var initial := actor.duration
	var remaining_start := actor.remaining
	var ticks := 0
	var no_damage := hero.health==3
	var seen := true
	while actor.action==BiomeEnemy.Action.TELL and ticks<ceili(3.0/dt):
		await _step(1)
		ticks+=1
		no_damage = no_damage and hero.health==3 and not actor._struck
		if not bool(actor.design.get("echo_crossing",false)):
			seen = seen and bool(actor.get("reactive_seen"))
	var measured := ticks * dt
	print("CARGA ",label," diseño=",initial," desde=",remaining_start," ticks=",ticks," real=",measured,
		" estado=",actor.action," vida=",hero.health," vista=",seen)
	_check(actor.action==BiomeEnemy.Action.STRIKE and no_damage and seen,label+": suelta real, sin daño anticipado")
	if not baseline:
		var old := 1.14 if bool(actor.design.get("echo_crossing",false)) else maxf(0.58,float(actor.design.windup))
		if actor.encounter_role==&"practica": old=maxf(.90,old+.16)
		elif actor.encounter_role==&"cruce": old=maxf(.82,old+.07)
		# La caza puede continuar por alcance/LOS; en estas cinco plazas
		# estacionarias se exige una salida efectiva y más rápida.
		_check(measured < old-0.18 and measured >= 0.39,label+": reducción real de la preparación sin salto directo a STRIKE")
	await _wait_recover(actor)
	if bool(actor.design.get("echo_crossing",false)):
		_check(hero.health==3 and int(actor.get("echo_crossings"))==1,label+": vuelo ligado al pulso, libre recepción")
	else:
		await _step(ceili(.55/dt) if actor.kind=="resonajo" else 1)
		_check(hero.health==2,label+": quedarse quieto permite el daño real de un solo corazón")
