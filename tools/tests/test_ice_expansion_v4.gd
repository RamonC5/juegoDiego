extends SceneTree
## Diagnóstico físico del capítulo ampliado: entrada inicial al tramo, sin
## recolocaciones, enemigos reales y pulsaciones del mando; no simula victoria.
var failures:=0
var checks:=0
var stage:ForestStage
var hero:DiegoPlayer
var main:Node
var course:Node
var tick:=60

func _initialize()->void:
	call_deferred("_run")

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
	print("PASS " if ok else "FAIL ",label)

func _run()->void:
	tick=30 if OS.get_cmdline_user_args().has("--30") else 60
	Engine.physics_ticks_per_second=tick
	root.size=Vector2i(640,360) if OS.get_cmdline_user_args().has("--compact") else Vector2i(1280,720)
	root.content_scale_size=root.size
	var only:=int(OS.get_environment("HIELO_SUITE"))
	for p in [1,2,3]:
		if only>0 and p!=only:continue
		await _cross(p)
		await preload("res://tools/tests/audio_cleanup.gd").retire_scene(self,main)
	print("EXPANSION W4 ",checks-failures,"/",checks)
	quit(0 if failures==0 else 1)

func _cross(p:int)->void:
	main=load("res://game/boot/campaign/world_04/level_%02d.tscn"%p).instantiate()
	var path:="user://ice-expansion-%d-%d"%[Time.get_ticks_usec(),p]
	main.collection_progress=CollectionProgress.new(path+".collection")
	root.add_child(main)
	current_scene=main
	main.progress=LevelProgress.new(path+".json")
	stage=main.stage
	hero=main.player
	course=stage.get_node("CordilleraAmpliadaV4")
	var meta:Dictionary=stage.get_meta("campaign_expansion_v4")
	var run:=stage.get_node("IcePeaksRuns") as IcePeaksRuns
	check(course.chapters.size()==7 and course.events.size()==39 and run.snow_bays.size()==4, "4-%d: siete capítulos, 39 células y cuatro nieves originales"%p)
	check(stage.level_keys.size()==3 and stage.checkpoint_positions().size()==2 and stage.enemies.size()==[28,31,32][p-1],"Tres llaves, dos faroles, fauna propia")
	check(stage.DEFINITION.goal.x==meta.goal.x and is_instance_valid(stage.campaign_secret),"Portón desplazado y secreto existente")
	if OS.get_cmdline_user_args().has("--geometry"):
		for e in stage.enemies:e.active=false
	var entry:Vector2=Vector2(meta.start-50,600)
	hero.respawn(entry)
	hero.controls.automatic_run=true
	hero.controls.full_jump=true
	hero.controls.set_virtual_axis(1)
	await physics_frame
	await process_frame
	var inputs:=preload("res://tools/tests/ice_expansion_inputs.gd").new()
	var result:Dictionary=await inputs.cross(self,stage,hero, not OS.get_cmdline_user_args().has("--geometry"),true)
	check(result.complete,"Ruta continua hasta el umbral cerrado")
	check(result.elapsed>=105 and result.elapsed<=135,"Duración activa adicional 105–135s")
	check(not stage.completed and not stage.exit_door.is_open,"No falsea llaves ni victoria")
	check(stage.active_checkpoint_index==1,"Segundo farol real alcanzado")
