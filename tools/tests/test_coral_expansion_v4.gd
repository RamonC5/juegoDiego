extends "res://tools/tests/test_coral_v9_route.gd"
## V4: misma entrada/mandos, fauna, puerta y medidor V9; medir además la
## ampliación, excluyendo repeticiones de muerte con el mismo farol real.
var added_seconds:=0.0
var added_wet:=0.0
var reached:Dictionary={}
var saved_extension:Dictionary={}

func _reset_measurement()->void:
	added_seconds=0.0;added_wet=0.0;reached.clear();saved_extension.clear()
	super._reset_measurement()

func _save_meter()->void:
	super._save_meter()
	saved_extension={"total":added_seconds,"wet":added_wet,"reached":reached.duplicate()}

func _restore_measurement()->void:
	super._restore_measurement()
	added_seconds=float(saved_extension.get("total",0.0))
	added_wet=float(saved_extension.get("wet",0.0))
	reached=saved_extension.get("reached",{}).duplicate()

func _sample()->void:
	var old_elapsed:=float(_meter.get("elapsed",0.0))
	var old_wet:=float(_meter.get("dive",0.0))+float(_meter.get("swim_shallow",0.0))
	super._sample()
	if not _measure or not is_instance_valid(hero) or not is_instance_valid(stage):return
	var ext:Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
	if ext.is_empty() or hero.global_position.x<float(ext.start) or hero.dead:return
	var delta:=maxf(0.0,float(_meter.elapsed)-old_elapsed)
	added_seconds+=delta
	added_wet+=maxf(0.0,float(_meter.dive)+float(_meter.swim_shallow)-old_wet)
	for chapter:Dictionary in ext.chapters:
		if hero.global_position.x>=float(chapter.start) and hero.global_position.x<float(chapter.end):
			reached[chapter.id]=float(reached.get(chapter.id,0.0))+delta

func _full_reef_route(id:String,path:String)->void:
	await super._full_reef_route(id,path)
	var n:int=stage.DEFINITION.level_number
	var reference:Array=[250.616666666728,245.133333333421,218.366666666733]
	var compact:=OS.has_environment("CORAL_ROUTE_COMPACT")
	if Engine.physics_ticks_per_second==30:
		reference=[250.933333333358,243.733333333322,227.066666666656] if compact else [247.466666666655,256.366666666655,232.366666666719]
	elif compact:reference=[249.183333333333,245.133333333421,224.983333333405]
	var extra:=float(_meter.elapsed)-float(reference[n-1])
	var expected:Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
	var foes:Array=stage.get_meta(&"coral_expansion_v4_foes",[])
	var counts:Dictionary={}
	for e:Dictionary in foes:counts[e.kind]=int(counts.get(e.kind,0))+1
	var expected_counts:Array=[[3,3,2,0,0],[2,2,2,4,0],[1,1,2,2,4]][n-1]
	var species:=["pinzamarea","brincamar","rayaleta","erifaro","tintapop"]
	var check_count:=true
	for i in species.size():
		check_count=check_count and int(counts.get(species[i],0))==int(expected_counts[i])
	_check(check_count and stage.enemies.size()==int(expected.old_enemy_count)+foes.size(),id+": censo exacto del añadido por especie")
	_check(stage.completed and reached.size()==6 and reached.values().all(func(v):return float(v)>3.0),
		id+": seis capítulos transitados con física real")
	_check(stage.completed and added_seconds>=105.0 and added_seconds<=135.0,
		"%s: %.2f segundos activos nuevos (objetivo 120 ±15)"%[id,added_seconds])
	_check(stage.completed and extra>=105.0 and extra<=135.0,
		"%s: delta completa comparable %.2f s respecto a la base %.2f"%[id,extra,reference[n-1]])
	print("CORAL EXPANSION RESULTADO ",id," ",JSON.stringify({"extension_seconds":added_seconds,
		"extension_wet":added_wet,"extension_surface_share":1.0-added_wet/maxf(1,added_seconds),
		"base_seconds":reference[n-1],"whole_delta":extra,"chapters":reached,"foes":counts}))
