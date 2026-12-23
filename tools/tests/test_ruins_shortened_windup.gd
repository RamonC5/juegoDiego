extends "res://tools/tests/test_ruins_tactical_routes.gd"
## V6: mide TELL→STRIKE en plazas reales y comprueba ausencia de daño anticipado.
## COMPACT=1 reduce el lienzo. La prueba nunca fuerza reloj ni el golpe.
func _run()->void:
	root.size=Vector2i(640,360) if OS.has_environment("COMPACT") else Vector2i(1280,720)
	root.content_scale_size=root.size
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):Engine.physics_ticks_per_second=int(arg.trim_prefix("--ticks="))
	var dt:=1.0/float(Engine.physics_ticks_per_second)
	var scratch:="user://ruins-windup-probe-%d"%OS.get_process_id()
	var progress:=LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes",false)
	for phase in [1,2,3]:
		await _open(progress,scratch,phase)
		var fixtures:Array=[[2,100.0],[3,100.0],[6,100.0],[9,140.0]] if phase==1 else ([[3,95.0],[11,105.0],[5,-135.0],[6,140.0],[4,100.0]] if phase==2 else [[11,132.0]])
		for item in fixtures:
			var actor:=stage.enemies[int(item[0])] as BiomeEnemy
			await _isolated_start(actor,float(item[1]))
			if actor.kind=="tablizo" and actor._home.y>400.0:
				hero.respawn(Vector2(actor._home.x+float(item[1]),520),3)
				hero.invulnerability=0.0
				await _step(6)
			if not _check(await _wait_tell(actor),"%d:%d %s inicia preparación"%[phase,actor.spawn_index,actor.kind]):
				print("NO TELL ",phase,":",actor.spawn_index," ",actor.kind," hero=",hero.position," body=",actor.position)
				continue
			var start_du:=actor.duration
			var remaining0:=actor.remaining
			var expected:=_expected_tell_duration(actor)
			var safe:=hero.health==3
			var ticks:=0
			for i in ceili(3.0/dt):
				await _step(1)
				ticks+=1
				if actor.action!=BiomeEnemy.Action.TELL:break
				safe=safe and hero.health==3 and actor._trace.is_empty() and not actor._struck
			print("TIMING ",phase,":",actor.spawn_index," kind=",actor.kind," rank=",actor.design.get("ruins_size_rank","")," size=",actor._height," tactic=",actor._big_tactic," encounter=",actor.encounter_role," windup=",actor.design.windup," dur=",start_du," actual=",ticks*dt+start_du-remaining0," state=",actor.action," hp=",hero.health," strike=",actor.strike_count)
			var measured:=ticks*dt+start_du-remaining0
			_check(absf(start_du-expected)<0.001 and measured>=expected-0.001 and measured<=expected+dt+0.001 and actor.action==BiomeEnemy.Action.STRIKE and actor.strike_count==1 and safe and hero.health==3,"%d:%d duración física %.3fs; objetivo %.3fs, gesto sin daño"%[phase,actor.spawn_index,measured,expected])
		await _close_room()
	await CLEAN.flush(self)
	print("RUINAS V6 · PREPARACIONES: %d comprobaciones, %d fallos"%[checks,failures])
	quit(0 if failures==0 else 1)
