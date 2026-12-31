extends "res://tools/tests/test_boss_arsenal.gd"
## Llegar a la arena sin objetos, recoger siempre con Acción, esquivar,
## lanzar y vencer por las tres estrellas. Sin recolocar ni proteger a Diego.
const ADVENTURE:=preload("res://game/features/bosses/guardian_adventure.gd")
const S:=CorazanBoss.State
var actual_rate:=60

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--hz="): actual_rate=clampi(int(arg.substr(5)),30,60)
	Engine.physics_ticks_per_second=actual_rate
	var stats:=[]
	for tier in [1,2,3]:
		ADVENTURE.request(self,"world_02",tier)
		var fresh:="user://conchas-v3-%d-%d-%d"%[OS.get_process_id(),actual_rate,tier]
		main=preload("res://game/boot/coral_boss.tscn").instantiate()
		main.collection_progress=CollectionProgress.new(fresh+"-c")
		root.add_child(main)
		main.progress=LevelProgress.new(fresh+"-p")
		stage=main.stage
		hero=main.player
		hero.controls.full_jump=true
		hero.controls.automatic_run=true
		var b:Node2D=stage.boss
		var hits:=0
		var started:=stage.seconds
		await step(5)
		for index in tier+2:
			var held:=await _get_shell(stage as CoralBossStage)
			if not check(held!=null and held==hero.held_object and not hero.dead,"★%d / %d: concha recogida con Acción"%( [tier,index+1] )): break
			if not check(await _hit_mixed_reward(b,held),"★%d / %d: tiro desde suelo y colisión de joya"%( [tier,index+1] )): break
			hits+=1
		for i in actual_rate*5:
			if stage.completed or hero.dead: break
			await step(1)
		check(stage.completed and hits==tier+2 and hero.health>0 and hero.swim_water==null,"Victoria con %d lanzamientos reales: grado %d"%[hits,tier])
		stats.append([tier,hits,hero.health,snappedf(stage.seconds-started,.01)])
		await preload("res://tools/tests/audio_cleanup.gd").flush(self)
		main.queue_free()
		await step(3)
	print("CORAZÁN CONCHAS V3 ",actual_rate," Hz: ",checks," pruebas, ",failures," fallos ",JSON.stringify(stats))
	quit(0 if failures==0 else 1)

func _get_shell(arena: CoralBossStage) -> ThrowableObject:
	var b:=arena.boss
	var rest:=-1000
	for tick in actual_rate*20:
		if hero.dead or arena.completed: return null
		if hero.held_object!=null:
			hero.controls.set_virtual_axis(0)
			return hero.held_object
		var chosen:ThrowableObject=null
		var best:=INF
		for item in arena.pine_stations+arena.object_stations:
			if item.state!=ThrowableObject.State.FREE: continue
			var d:float=absf(item.position.x-hero.position.x)
			if d<best:
				best=d
				chosen=item
		if chosen!=null:
			var dx:float=chosen.position.x-hero.position.x
			hero.controls.set_virtual_axis(clampf((dx-hero.velocity.x*.058)/17.,-1.,1.))
			if best<30 and hero.is_on_floor() and tick-rest>actual_rate*.4:
				await _pulse_throw(maxi(1,actual_rate/3))
				rest=tick
		if b.state==S.WAVE and (hero.position.x-b.wave_x)*b._heading<110 and (hero.position.x-b.wave_x)*b._heading>0 and hero.is_on_floor():
			hero.controls.request_tap_jump()
		await step(1)
	return null
