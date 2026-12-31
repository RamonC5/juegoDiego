extends "res://tools/tests/test_boss_arsenal.gd"
## Objetos tal como se crean en cada escena de jefe. Ver test_boss_arsenal.gd para el
## recorrido completo de colección y test_{nudor,corazan}_infantil para aperturas sin fixture.
const PHYSICAL := [&"object_id",&"description",&"display_width",&"collision_radius",&"launch_speed",
	&"launch_lift",&"gravity",&"flight_seconds",&"ground_behavior",&"ground_drag",&"maximum_bounces",
	&"restitution",&"spin_speed",&"break_on_impact"]
var hz := 60
var wanted := 0
var photo_dir := ""
var photos_only := false
var regions := {}
var names := {}
var profile: LevelProgress
var save: CollectionProgress


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="): hz=arg.trim_prefix("--ticks=").to_int()
		if arg.begins_with("--world="): wanted=arg.trim_prefix("--world=").to_int()
		if arg=="--photos-only": photos_only=true
		if arg.begins_with("--capture="): photo_dir=arg.trim_prefix("--capture=")
	if hz not in [30,60]: quit(2); return
	Engine.physics_ticks_per_second=hz
	_run.call_deferred()


func _run() -> void:
	root.size=Vector2i(640,360) if hz==30 else Vector2i(1280,720)
	root.content_scale_size=Vector2i(1280,720)
	if not photo_dir.is_empty(): DirAccess.make_dir_recursive_absolute(photo_dir)
	var collected := {}
	for w in range(1,9):
		for n in range(1,4):
			var id := BossArsenal.stage_id("world_%02d"%w,n)
			for i in BossArsenal.THRESHOLDS[n-1]:
				collected["%s/leaf/%d"%[id,i]]={"level":id,"kind":"leaf"}
	var old := FileAccess.open(scratch+".collection",FileAccess.WRITE)
	old.store_string(JSON.stringify({"schema_version":1,"collected":collected,"equipped":"original","helper_enabled":false}))
	old.close()
	save=CollectionProgress.new(scratch+".collection")
	profile=LevelProgress.new(scratch+".progress")
	for w in range(1,9):
		if wanted==0 or wanted==w: await _world(w)
	if wanted==0:
		check(regions.size()==32 and names.size()==32,"32 diseños y 32 nombres distintos")
	var reopened:=CollectionProgress.new(scratch+".collection")
	var intact:=not reopened.helper_enabled and reopened.equipped=="original"
	for key in collected:
		intact=intact and reopened.has_item(key) and reopened.collected[key]==collected[key]
	check(intact,"todas las entradas archivadas originales intactas al reabrir; recoger en arena puede añadir entradas")

	for suffix in [".collection",".progress",".progress.bak"]:
		DirAccess.remove_absolute(scratch+suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("%s: %d comprobaciones, %d fallos" % ["FOTOGRAFÍA DE ARSENAL" if photos_only else "ARSENAL TEMÁTICO",checks,failures])
	quit(0 if failures==0 else 1)


func _world(w: int) -> void:
	var id := "world_%02d"%w
	var routes := ForestAdventureCatalog.levels_for(id)
	for index in 3: profile.record_completion(routes[index].id,{})
	var path := ForestAdventureCatalog.scene_for(id+"_boss",profile)
	main=(load(path) as PackedScene).instantiate()
	main.collection_progress=save
	root.add_child(main)
	main.progress=profile
	hero=main.player
	stage=main.stage
	await step(4)
	check(stage.pine_stations.size()==2 and stage.object_stations.size()==4, id+" tres básicos y tres premios con guardado v1")
	if stage.pine_stations.size()!=2 or stage.object_stations.size()!=4:
		main.queue_free(); await step(2); return
	var basic:=BossArsenal.basic_for(id)
	check(stage.pine_stations[0].definition==basic and stage.pine_stations[1].definition==basic and stage.object_stations[0].definition==basic,id+" tres puestos básicos del mismo bioma")
	for slot in range(4):
		var item:=stage.pine_stations[0] if slot==0 else stage.object_stations[slot]
		var def:=item.definition
		var role:=&"pina_bosque" if slot==0 else StringName(BossArsenal.REWARDS[id][slot-1])
		var base: ThrowableDefinition
		for original in ThrowableCatalog.DEFINITIONS:
			if original.object_id==role: base=original
		var same_physics := base!=null and def!=base
		if base!=null:
			for field in PHYSICAL:
				same_physics=same_physics and def.get(field)==base.get(field)
		var tag := id+"/"+def.display_name
		check(same_physics,tag+" rol y física históricos intactos sin mutar el entrenamiento")
		var t:=def.make_sprite_texture()
		check(t.atlas==BossArsenal.ART and t.region.size==Vector2(128,128) and not regions.has(t.region) and not names.has(def.display_name),tag+" celda y silueta propias no compartidas")
		regions[t.region]=true
		names[def.display_name]=true
		check(item._visual.texture.atlas==t.atlas and item._visual.texture.region==t.region and (slot==0 or BossArsenal.unlocked(save,id,slot)),tag+" el sprite de la arena coincide con la miniatura y el guardado")
		var contacts := []
		var observe := func(receiver:Node): contacts.append(receiver)
		item.hit_target.connect(observe)
		hero.respawn(_ammo_feet(item))
		hero.invulnerability=99.0
		await step(6)
		await _pulse_throw(maxi(4,roundi(hz*0.43)))
		check(hero.held_object==item and item.state==ThrowableObject.State.HELD and item.is_visible_in_tree(),tag+" recogida física con Acción y arte en la mano")
		if hero.held_object==item:
			if not photo_dir.is_empty():
				await process_frame
				await RenderingServer.frame_post_draw
				var img:=root.get_texture().get_image()
				check(img!=null and not img.is_empty(),tag+" captura GL no vacía")
				if img!=null and not img.is_empty():
					if slot==0:
						check(img.save_webp(photo_dir.path_join("%s-%dhz.webp"%[id,hz]),true,0.89)==OK,tag+" captura real completa")
					var ratio:=Vector2(img.get_size())/root.get_visible_rect().size
					var anchor:=Vector2i(item.get_global_transform_with_canvas().origin*ratio)
					var crop_size:=Vector2i(Vector2(160,150)*ratio)
					var crop:=Rect2i(anchor-crop_size/2,crop_size).intersection(Rect2i(Vector2i.ZERO,img.get_size()))
					check(crop.has_area() and img.get_region(crop).save_png(photo_dir.path_join("%s-%d-%dhz.png"%[id,slot,hz]))==OK,tag+" detalle de la mano sin recomponer")
			if not photos_only:
				var ok:=await _hit_with_reward(stage.boss,item)
				check(ok and contacts.has(stage.boss),tag+" un impacto físico real; cambia la vida en uno")
		item.hit_target.disconnect(observe)
		if item.state!=ThrowableObject.State.HELD:
			item.position.x=-400
			for i in ceili((item.respawn_delay+0.15)*hz):
				await step(1)
				if item.state==ThrowableObject.State.FREE and absf(item.position.x-item._spawn_position.x)<1: break
			check(item.state==ThrowableObject.State.FREE and item.is_visible_in_tree() and absf(item.position.x-item._spawn_position.x)<1,tag+" objeto perdido se repone en su puesto")
		stage.respawn_player()
		await step(5)
	hero.controls.clear_virtual()
	main.queue_free()
	await step(3)
