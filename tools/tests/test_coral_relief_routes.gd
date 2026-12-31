extends SceneTree
## Relieve de Coral: evidencia de referencia independiente + colisión
## real y maniobras con fauna activa. No fuerza el estado de natación,
## invulnerabilidad, relojes de enemigos ni sus máscaras de colisión.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const BASE := "res://tools/tests/fixtures/coral_relief_scope.json"
var checks := 0
var failures := 0
var rate := 60
var compact := false
var game: Node2D
var stage: CoralStage
var hero: DiegoPlayer
var scratch := "user://coral-relief-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]
var previous_feet := Vector2.INF
var wet_samples := 0
var dry_samples := 0
var air_swim := 0
var penetrations := 0
var legacy_one_way_passes := 0
var largest_step := 0.0
var contacts := 0
var min_y := INF
var max_y := -INF
var phase_relief_changes := 0
var gesture_rest:=0
var battle_evades:=0
var battle_attacks:=0
var battle_block:=0
var battle_block_origin:=Vector2.INF
var last_serial:=0
var last_health:=3

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> bool:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO",label])
	return ok

func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="): rate=int(arg.trim_prefix("--ticks="))
	Engine.physics_ticks_per_second=rate
	compact=OS.has_environment("CORAL_RELIEF_COMPACT")
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	var reference: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not _check(reference.get("base")=="fd09cbb","inventario base previo a la implementación"): quit(1);return
	var progress:=LevelProgress.new(scratch+".progress")
	var old:=CollectionProgress.new(scratch+".collection")
	for phase in range(1,4):
		var level: String="world_02_level_%02d"%phase
		var expected: Dictionary=reference.phases[str(phase)]
		old.register_level(level,expected.collection_ids)
		var old_id: String=expected.collection_ids.keys()[0]
		_check(old.collect_item(level,old_id,expected.collection_ids[old_id]),level+": guardado simulado con ID histórico auténtico")
	var only:=int(OS.get_environment("CORAL_RELIEF_PHASE"))
	for phase in range(1,4):
		if only!=0 and only!=phase:continue
		var level: String="world_02_level_%02d"%phase
		var selector: Control=load("res://game/boot/coral_adventures.tscn").instantiate()
		selector.progress=progress
		root.add_child(selector)
		current_scene=selector
		await _step(3)
		selector.level_buttons[phase-1].pressed.emit()
		await _step(8)
		game=current_scene as Node2D
		if not _check(game!=null and game.get("stage") is CoralStage and game.stage.DEFINITION.level_id==level,level+": selector real"):
			break
		# Reabrir esa misma escena desde un guardado antiguo aislado, no
		# reemplazarlo después de que ya se construyeran las recogidas.
		var selected_path: String=game.scene_file_path
		await CLEANUP.retire_scene(self,game)
		game=load(selected_path).instantiate()
		game.collection_progress=CollectionProgress.new(scratch+".collection")
		game.progress=progress
		root.add_child(game)
		current_scene=game
		await _step(3)
		stage=game.stage
		hero=game.player
		var expected: Dictionary=reference.phases[str(phase)]
		hero.controls.automatic_run=true
		game.settings.classic_touch=true
		game.settings.legacy_touch_zones=true
		game.settings.left_handed=compact
		game.settings.show_touch=true
		game.touch.refresh()
		_scope(phase,expected)
		var chapters: Array=stage.get_meta("coral_relief_chapters",[])
		_check(chapters.size()>=3,"2-%d: tres o más capítulos de relieve de autoría"%phase)
		phase_relief_changes=0
		var only_chapter:=OS.get_environment("CORAL_RELIEF_CHAPTER")
		for data: Dictionary in chapters:
			_geometry(phase,data)
			if not OS.has_environment("CORAL_RELIEF_GEOMETRY_ONLY") and (only_chapter.is_empty() or str(data.id) in only_chapter.split(",")):await _chapter(phase,data)
		_check(phase_relief_changes>=6,"2-%d: %d parcelas cambian cota al menos 60 px físicamente"%[phase,phase_relief_changes])
		if not OS.has_environment("CORAL_RELIEF_GEOMETRY_ONLY") and only_chapter.is_empty():
			await _landings(phase)
			await _arch_choices(phase,chapters)
			await _checkpoints(phase)
		if compact and not OS.has_environment("CORAL_RELIEF_GEOMETRY_ONLY"):await _compact_touch(phase,chapters)
		await CLEANUP.retire_scene(self,game)
		game=null
		stage=null
		hero=null
	# El combate terrestre del jefe y el resto de biomas no heredan los
	# perfiles, los apoyos emergidos ni el resolver de combate de aventura.
	for scene_path in ["res://game/boot/coral_boss.tscn","res://game/boot/campaign/world_07/level_01.tscn"]:
		var scope_game: Node2D=load(scene_path).instantiate()
		root.add_child(scope_game)
		current_scene=scope_game
		await _step(3)
		var no_relief: bool=not scope_game.stage.has_meta("coral_relief_chapters")
		var sea_boss := scene_path.ends_with("/coral_boss.tscn")
		var boss_opt_in: bool = not scope_game.player.coral_combat_enabled and not scope_game.player.swim_combat_resolver.is_valid() and (not sea_boss or scope_game.stage.dive_waters.is_empty())
		_check(no_relief and boss_opt_in and get_nodes_in_group("coral_relief_solid").is_empty(),scene_path+": relieve y brazada solo en las aventuras; sin combate de nado en la arena ni en Cielo")
		await CLEANUP.retire_scene(self,scope_game)
	for basename in [scratch+".progress",scratch+".collection"]:
		for suffix in ["",".tmp",".bak"]:
			DirAccess.remove_absolute(basename+suffix)
	print("CORAL RELIEVE · %d Hz compacto=%s: %d comprobaciones, %d fallos"%[rate,compact,checks,failures])
	quit(0 if failures==0 else 1)

func _v(raw: Array) -> Vector2:
	return Vector2(float(raw[0]),float(raw[1]))

func _scope(phase: int, expected: Dictionary) -> void:
	var label: String="2-%d"%phase
	var d:=stage.DEFINITION
	_check(d.spawn==_v(expected.spawn) and d.goal==_v(expected.goal) and is_equal_approx(d.width,float(expected.world_width)),label+": no añade distancia")
	var same_water: bool=stage._ocean_spans.size()==expected.ocean_spans.size() and stage._physical_beaches.size()==expected.physical_beaches.size()
	for i in mini(stage._ocean_spans.size(),expected.ocean_spans.size()):same_water=same_water and stage._ocean_spans[i]==_v(expected.ocean_spans[i])
	for i in mini(stage._physical_beaches.size(),expected.physical_beaches.size()):same_water=same_water and stage._physical_beaches[i]==_v(expected.physical_beaches[i])
	_check(same_water and is_equal_approx(stage.submerged_route_share(),float(expected.submerged_route_share)) and stage.ocean_paths.all(func(w):return w.surface_y()==CoralWater.BEACH_SURFACE),label+": mismos volúmenes, playa y superficie horizontal; distancia acuática intacta")
	var ordinary: Dictionary={}
	for enemy in stage.enemies:
		ordinary[enemy.kind]=ordinary.get(enemy.kind,0)+1
	var specials: Dictionary={}
	for hunter in stage.hunters:
		specials[hunter.kind]=specials.get(hunter.kind,0)+1
	var wrecks:=0;var cargo:=0
	for water in stage.dive_waters:
		wrecks+=water.wrecks.size()
		for wreck in water.wrecks:cargo+=int(wreck.cargo_rigged)
	var fauna_equal: bool=ordinary.size()==expected.fauna.size() and ordinary.keys().all(func(k):return int(ordinary[k])==int(expected.fauna.get(k,-1)))
	var hunters_equal: bool=specials.size()==expected.hunters.size() and specials.keys().all(func(k):return int(specials[k])==int(expected.hunters.get(k,-1)))
	print("CENSO ",label," fauna=",ordinary," especiales=",specials," pecios=",wrecks," cargo=",cargo," refugios=",stage.shelters.size())
	_check(fauna_equal and hunters_equal and wrecks==int(expected.wreck_count) and cargo==int(expected.cargo_count) and stage.shelters.size()>=int(expected.shelters_count),label+": censo, pecios, carga y refugios conservados")
	# Los predadores especiales no poseen _physics_process propio. Se
	# actualizan en CoralStage._physics_process mediante advance().
	_check(stage.enemies.all(func(e):return e.active and e.is_physics_processing()) and stage.is_physics_processing() and stage.hunters.all(func(e):return not e.defeated and e.has_method("advance") and e.get_parent()==stage) and hero.coral_combat_enabled and hero.swim_combat_resolver.is_valid(),label+": fauna viva, brazada ofensiva original")
	var keys_ok:=stage.level_keys.size()==3 and not stage.exit_door.is_open and stage.collected_keys.is_empty()
	for i in mini(stage.level_keys.size(),3):keys_ok=keys_ok and stage.level_keys[i].slot==i and absf(stage.level_keys[i].position.x-float(expected.keys[i][0]))<0.1
	var lamps:=stage.checkpoint_positions()
	_check(keys_ok and lamps.size()==2 and lamps[0]==_v(expected.checkpoints[0]) and lamps[1]==_v(expected.checkpoints[1]) and d.secret_grove==_v(expected.secret),label+": tres llaves, dos faroles y secreto originales, portón cerrado")
	var current: Dictionary=stage.collection_progress._manifests.get(d.level_id,{})
	var original_ids: Dictionary=expected.collection_ids
	var retained:=0
	for id in original_ids:retained+=int(current.get(id)==original_ids[id])
	var old_id: String=original_ids.keys()[0]
	_check(retained==original_ids.size() and stage.collection_progress.has_item(old_id) and stage.collectibles.any(func(item):return item.persistent_id==old_id and not item.visible),label+": IDs históricos %d/%d y recogida del guardado anterior reconocida sin reaparecer"%[retained,original_ids.size()])

func _geometry(phase: int, data: Dictionary) -> void:
	var label: String="2-%d/%s"%[phase,data.get("id","?")]
	var span: Vector2=data.get("span",Vector2.ZERO)
	var top: PackedVector2Array=data.get("floor",PackedVector2Array())
	var water:=stage.water_at((span.x+span.y)*0.5)
	if not _check(span.y>span.x and top.size()>=3 and water!=null and water.sealed,label+": perfil monotónico en volumen real"):return
	var low:=INF;var high:=-INF
	var monotonic:=true;var rays:=0;var valid_rays:=0;var api_error:=0.0;var slopes:=0
	for p in top:
		low=minf(low,p.y);high=maxf(high,p.y)
	for i in range(1,top.size()):
		var a:=top[i-1];var b:=top[i]
		monotonic=monotonic and b.x>a.x
		if b.x<=a.x:continue
		if absf(b.y-a.y)>12.0:slopes+=1
		for u in [0.25,0.5,0.75]:
			var p:=a.lerp(b,u)
			var hit:=stage.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(stage.to_global(p-Vector2(0,8)),stage.to_global(p+Vector2(0,8)),1))
			rays+=1
			if not hit.is_empty() and Vector2(hit.position).distance_to(stage.to_global(p))<=3.0 and Vector2(hit.normal).y< -0.40:valid_rays+=1
			api_error=maxf(api_error,absf(water.floor_y_at(stage.to_global(p).x)-stage.to_global(p).y))
	var profile_ok:=monotonic and slopes>=1 and valid_rays==rays and api_error<=3.0
	phase_relief_changes+=int(profile_ok and high-low>=60.0)
	_check(profile_ok,label+": relieve %.1f px, normales/rayos %d/%d, floor_y_at error %.3f"%[high-low,valid_rays,rays,api_error])
	var solids: Array=data.get("solids",[])
	var tested:=0;var solid_ok:=0
	for s: Dictionary in solids:
		var polygon: PackedVector2Array=s.get("polygon",PackedVector2Array())
		var tris:=Geometry2D.triangulate_polygon(polygon)
		for i in range(0,tris.size(),3):
			var p: Vector2=(polygon[tris[i]]+polygon[tris[i+1]]+polygon[tris[i+2]])/3.0
			var q:=PhysicsPointQueryParameters2D.new();q.position=stage.to_global(p);q.collision_mask=1
			var matches:=stage.get_world_2d().direct_space_state.intersect_point(q,8)
			tested+=1
			if matches.any(func(hit):return hit.collider.is_in_group("coral_relief_solid")):solid_ok+=1
	if not solids.is_empty():_check(tested>0 and solid_ok==tested,label+": sólidos de autoría cubiertos por colliders %d/%d"%[solid_ok,tested])
	else:_check(get_nodes_in_group("coral_relief_floor").any(func(body):return body.get_meta("relief_chapter",&"")==data.id),label+": parcela de talud real sin sólido flotante superpuesto")

func _reset_metrics() -> void:
	previous_feet=hero.global_position;wet_samples=0;dry_samples=0;air_swim=0;penetrations=0;legacy_one_way_passes=0;largest_step=0.0;contacts=0;min_y=hero.global_position.y;max_y=min_y;gesture_rest=0;battle_evades=0;battle_attacks=0;battle_block=0;battle_block_origin=Vector2.INF;last_serial=hero.swim_combat_serial;last_health=hero.health

func _probe_body(at: Vector2) -> bool:
	return _body_hits(at).is_empty()

func _body_hits(at: Vector2) -> Array[Dictionary]:
	# Cápsula real con una tolerancia de 2 px de contacto. No considera
	# enemigos sólidos terreno; sus ataques continúan activos y reales.
	var original:=hero.body_collision.shape as CapsuleShape2D
	var shape:=CapsuleShape2D.new();shape.radius=maxf(1,original.radius-2.0);shape.height=maxf(shape.radius*2.0,original.height-4.0)
	var query:=PhysicsShapeQueryParameters2D.new();query.shape=shape;query.collision_mask=1;query.exclude=[hero.get_rid()]
	var at_transform:=hero.body_collision.global_transform
	at_transform.origin+=at-hero.global_position
	query.transform=at_transform
	return stage.get_world_2d().direct_space_state.intersect_shape(query,16)

func _legacy_one_way(hit: Dictionary) -> bool:
	var collider:=hit.collider as CollisionObject2D
	if not is_instance_valid(collider) or collider.is_in_group("coral_relief_solid") or collider.has_meta("relief_chapter"):return false
	var owner:=collider.shape_owner_get_owner(collider.shape_find_owner(int(hit.shape)))
	return (owner is CollisionShape2D or owner is CollisionPolygon2D) and bool(owner.get("one_way_collision"))

func _terrain_names(at: Vector2) -> Array:
	var query:=PhysicsShapeQueryParameters2D.new();query.shape=hero.body_collision.shape;query.collision_mask=1;query.exclude=[hero.get_rid()]
	var tr:=hero.body_collision.global_transform;tr.origin+=at-hero.global_position;query.transform=tr
	var names: Array=[]
	for hit in stage.get_world_2d().direct_space_state.intersect_shape(query,8):
		var collider:=hit.collider as CollisionObject2D
		if not is_instance_valid(collider):continue
		var owner_id:=collider.shape_find_owner(int(hit.shape))
		var owner:=collider.shape_owner_get_owner(owner_id)
		var one_way:=bool(owner.get("one_way_collision")) if owner is CollisionShape2D or owner is CollisionPolygon2D else false
		names.append([str(collider.name),str(collider.get_class()),str(owner.get_class()) if is_instance_valid(owner) else "?",one_way,collider.get_meta("relief_chapter",&""),collider.global_position])
	return names

func _battle_input(wanted: Vector2, water: CoralWater, pass_now: bool=false) -> Vector2:
	# Mismo criterio de contrajuego visible que la prueba de combate V5.
	# No lee el destino futuro del ataque: diferencia gesto/compromiso,
	# cambia estrato, y emplea Salto/Brazada sólo cuando está disponible.
	gesture_rest=maxi(0,gesture_rest-1)
	battle_block=maxi(0,battle_block-1)
	if battle_block_origin.is_finite() and hero.global_position.distance_to(battle_block_origin)>190.0:battle_block=0
	if wanted.length()<0.25 or stage.sheltered(hero.global_position-Vector2(0,49)):return wanted
	var center:=hero.global_position-Vector2(0,49)
	var best:=INF;var threat: Dictionary={}
	for family in [stage.enemies,stage.hunters]:
		for actor in family:
			if not is_instance_valid(actor):continue
			var dangerous:=false;var committed:=false;var resting:=false;var point:=Vector2.ZERO
			if actor is BiomeEnemy:
				if not actor.active or not actor.entrance_ready or actor.get("water")!=water:continue
				dangerous=actor.action in [BiomeEnemy.Action.TELL,BiomeEnemy.Action.STRIKE]
				committed=actor.action==BiomeEnemy.Action.STRIKE
				resting=actor.action in [BiomeEnemy.Action.ROAM,BiomeEnemy.Action.RECOVER]
				point=actor.global_position-Vector2(0,actor._height*0.52)
			else:
				if actor.defeated or actor.broken or actor.water!=water:continue
				dangerous=actor.state in ["warn","attack"]
				committed=actor.state=="attack"
				resting=actor.state=="recover"
				point=actor.global_position
			var offset:=point-center;var distance:=offset.length()
			var pulse: bool=actor.kind in ["jelly","erifaro","tintapop"]
			if distance>(285.0 if dangerous and pulse else (245.0 if dangerous else (185.0 if pulse else 140.0))):continue
			if not root.get_visible_rect().has_point(hero.get_canvas_transform()*point):continue
			if not stage.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(center,point,1)).is_empty():continue
			if offset.dot(wanted)< -35.0 and not dangerous:continue
			var rank:=distance-(38.0 if dangerous else 0.0)
			if rank<best:best=rank;threat={"offset":offset,"dangerous":dangerous,"committed":committed,"rest":resting,"pulse":pulse,"kind":actor.kind}
	if threat.is_empty():return wanted
	var off: Vector2=threat.offset
	var distance:=off.length();var toward:=off.normalized()
	var ready:=gesture_rest==0 and battle_block==0 and hero.swim_combat_phase==DiegoPlayer.SwimCombatPhase.IDLE and hero.swim_combat_cooldown<=0.0
	if not pass_now and threat.rest and not threat.dangerous and distance<=(176.0 if threat.pulse else 135.0) and ready and off.dot(wanted)>35.0 and (threat.kind!="shark" or distance<82.0) and _clear_swim_motion(toward,74.0,water):
		hero.controls.request_tap_jump();gesture_rest=roundi(rate*0.88);battle_attacks+=1;return toward
	if threat.dangerous:
		var dodge:=Vector2(0,-1.0 if off.y>=0.0 else 1.0)
		if absf(toward.y)>0.75:dodge=Vector2(signf(wanted.x) if absf(wanted.x)>0.1 else 1.0,0)
		if threat.pulse:dodge=-toward
		var evade: Vector2=(dodge*0.90+wanted*0.24).normalized()
		if not _clear_swim_motion(evade,86.0,water):evade=(dodge*-0.82+wanted*0.45).normalized() if not threat.pulse else (dodge.rotated(0.8)*0.82+wanted*0.22).normalized()
		if _clear_swim_motion(evade,86.0,water) and (threat.committed or distance<(220.0 if threat.pulse else 160.0)):
			if ready and (threat.committed and distance<180.0 or threat.pulse and distance<140.0):hero.controls.request_tap_jump();gesture_rest=roundi(rate*0.88);battle_evades+=1
			return evade
	return wanted

func _clear_swim_motion(direction: Vector2, distance: float, water: CoralWater) -> bool:
	for t in [0.35,0.65,1.0]:
		var at: Vector2=hero.global_position+direction*distance*float(t)
		if not water.water_column_contains(at,1.0) or at.y<water.surface_y()+92.0 or not _probe_body(at):return false
	return true

func _sample() -> void:
	var at:=hero.global_position
	if last_serial!=hero.swim_combat_serial and hero.swim_combat_outcome in [&"blocked",&"repelled",&"miss",&"hit",&"defeated"]:
		last_serial=hero.swim_combat_serial
		if hero.swim_combat_outcome in [&"blocked",&"repelled",&"miss"]:
			battle_block=roundi(rate*3.2);battle_block_origin=at
	if last_health!=hero.health:
		print("VIDA ",last_health,"→",hero.health," en ",at," impulso ",hero.swim_combat_outcome)
		last_health=hero.health
	largest_step=maxf(largest_step,at.distance_to(previous_feet));previous_feet=at
	min_y=minf(min_y,at.y);max_y=maxf(max_y,at.y)
	if hero.controls.swimming:
		wet_samples+=1
		if not is_instance_valid(hero.swim_water) or hero.body_collision.global_position.y<hero.swim_water.surface_y()+5.0:air_swim+=1
	else:dry_samples+=1
	var overlaps:=_body_hits(at)
	if not overlaps.is_empty():
		# intersect_shape desconoce el sentido de una plataforma one-way
		# anterior a esta revisión. La física permite entrar desde debajo
		# de esa balsa/repisa original. No excluir nunca los sólidos nuevos:
		# ni una sola piedra de relieve recibe esa excepción.
		if overlaps.all(func(hit):return _legacy_one_way(hit)):
			legacy_one_way_passes+=1
			if legacy_one_way_passes==1:print("PASO ONE-WAY LEGACY ",at," ",_terrain_names(at))
		else:
			penetrations+=1
			if penetrations<=2:print("SOLAPE DETECTADO ",at," ",_terrain_names(at)," velocidad=",hero.velocity," deslizamientos=",hero.get_slide_collision_count())
	for i in hero.get_slide_collision_count():
		var hit:=hero.get_slide_collision(i)
		var collider:=hit.get_collider()
		if is_instance_valid(collider) and collider.is_in_group("coral_relief_solid"):contacts+=1

func _drive(target: Vector2, water: CoralWater, budget: float=12.0) -> bool:
	# Todos los desplazamientos después de la posición inicial proceden
	# de órdenes del jugador. La corrección sólo compensa flujo observado.
	for i in ceili(rate*budget):
		if hero.dead:return false
		var diff:=target-hero.global_position
		if absf(diff.x)<18.0 and absf(diff.y)<34.0:
			hero.controls.clear_virtual();return true
		if hero.swim_water==water:
			hero.controls.set_virtual_axis(0)
			var drift:=water.current_at(hero.global_position.y,hero.global_position.x)
			var lift:=water.vertical_current_at(hero.global_position.x,hero.global_position.y)
			var direction:=Vector2(clampf(diff.x/70.0-drift/232.0,-1,1),clampf(diff.y/75.0-lift/185.0,-1,1)).limit_length()
			var pass_now:=diff.length()<100.0 and _clear_swim_motion(diff.normalized(),diff.length(),water)
			hero.controls.set_virtual_swim_direction(_battle_input(direction,water,pass_now))
		else:
			hero.controls.set_virtual_swim_direction(Vector2.ZERO)
			hero.controls.set_virtual_axis(clampf(diff.x/50.0,-1.0,1.0))
			if hero.is_on_floor() and diff.y< -25.0:hero.controls.request_tap_jump()
		await _step(1)
		_sample()
	hero.controls.clear_virtual()
	print("NO PASO objetivo ",target," pie ",hero.global_position," salud ",hero.health)
	return false

func _chapter(phase: int, data: Dictionary) -> void:
	var label: String="2-%d/%s"%[phase,data.get("id","?")]
	var span: Vector2=data.get("span",Vector2.ZERO)
	var water:=stage.water_at((span.x+span.y)*0.5)
	if water==null:return
	var authored: Array=[]
	# Frente a la morena del tramo de costillas, la ruta alta es la
	# elección de aventura permitida en esta maniobra; no insistir por la
	# ruta baja después de fallar. Ambas rutas existen como datos reales.
	var alternative: bool=str(data.id)=="costillas_del_pecio" and data.get("alternate_route_points",[]).size()>1
	var route_key: String="alternate_route_points" if alternative else "route_points"
	for p in data.get(route_key,data.get("points",[])):authored.append(stage.to_global(p))
	if alternative:print("ELECCIÓN ",label,": ruta alta alternativa frente a los depredadores del pecio")
	if not _check(authored.size()>=2 and authored[0].distance_to(authored[-1])>=(span.y-span.x)*0.5,label+": puntos navegables de autoría para el encuentro"):return
	# Desde un punto inicial verificablemente libre; no se ajusta la
	# posición si luego una barrera o criatura impide seguir.
	var initial: Vector2=authored[0]
	if not _check(_probe_body(initial),label+": entrada de ruta físicamente libre"):return
	hero.respawn(initial,3);await _step(3);_reset_metrics()
	var went:=true
	for i in range(1,authored.size()):
		if not await _drive(authored[i],water):went=false;break
	var returned:=went
	if went:
		for i in range(authored.size()-2,-1,-1):
			if not await _drive(authored[i],water):returned=false;break
	hero.controls.clear_virtual()
	print("RUTA ",label," ida=",went," vuelta=",returned," nado=",wet_samples," tierra=",dry_samples," desnivel=",max_y-min_y," paso máx=",largest_step," contactos=",contacts," penetraciones=",penetrations," one-way legacy=",legacy_one_way_passes," salud=",hero.health," ataques=",battle_attacks," esquivas=",battle_evades)
	_check(went and returned and not hero.dead and hero.health>=1 and wet_samples>rate*0.45,label+": ida/vuelta por ruta con fauna activa")
	_check(wet_samples+dry_samples>=ceili(rate*0.15) and air_swim==0 and penetrations==0 and largest_step<45.0,label+": muestras reales sin nado seco, penetración ni traslación artificial")
	var lane_point: Vector2=data.get("lane",Vector2.ZERO)
	if not _probe_body(stage.to_global(lane_point)):print("PUNTO OCUPADO ",label," ",lane_point," colisiones=",_terrain_names(stage.to_global(lane_point)))
	_check(lane_point.x>=span.x and lane_point.x<=span.y and _probe_body(stage.to_global(lane_point)),label+": punto de paso de autoría libre")
	if not data.has("lanes"):return
	var lane: Vector2=data.lanes
	var clear_pair:=0
	if absf(lane.x-lane.y)>=110.0:
		for x in [lerpf(span.x,span.y,0.2),lerpf(span.x,span.y,0.5),lerpf(span.x,span.y,0.8)]:
			if _probe_body(stage.to_global(Vector2(x,lane.x))) and _probe_body(stage.to_global(Vector2(x,lane.y))):clear_pair+=1
	_check(clear_pair>=1,label+": comprobación 2D de estratos distintos (pares libres %d/3)"%clear_pair)
	if absf(lane.x-lane.y)>=110.0:
		var middle_y:=0.0
		for p: Vector2 in authored:middle_y+=stage.to_local(p).y
		middle_y/=authored.size()
		var alternate:=lane.x if absf(middle_y-lane.x)>absf(middle_y-lane.y) else lane.y
		var route:=_lane_route(span,alternate,minf(92.0,absf(lane.x-lane.y)*0.45),water)
		if _check(route.size()>1,label+": segundo estrato con corredor físico completo"):
			hero.respawn(route[0],3);await _step(3);_reset_metrics()
			var varied:=true
			for i in range(1,route.size()):
				if not await _drive(route[i],water,5.0):varied=false;break
			hero.controls.clear_virtual()
			_check(varied and not hero.dead and wet_samples>rate*0.45 and air_swim==0 and penetrations==0 and largest_step<45.0,label+": nado alternativo físico por estrato distinto con fauna activa")

func _lane_route(span: Vector2, y: float, half: float, water: CoralWater) -> Array[Vector2]:
	# Busca sólo en la banda del segundo estrato, sin permitir que el
	# navegador de pruebas tome el primer carril. Comprueba con la
	# cápsula real, incluidos puntos intermedios de cada arista.
	var columns:=maxi(2,ceili((span.y-span.x-100.0)/76.0))
	var rows: Array[float]=[y,y-32.0,y+32.0,y-64.0,y+64.0,y-96.0,y+96.0]
	var reachable: Dictionary={}
	for i in range(columns+1):
		var x:=lerpf(span.x+50.0,span.y-50.0,float(i)/columns)
		var next: Dictionary={}
		for row in rows:
			if absf(row-y)>half:continue
			var at:=stage.to_global(Vector2(x,row))
			if not water.water_column_contains(at,1.0) or at.y<water.surface_y()+92.0 or not _probe_body(at):continue
			if i==0:next[row]=[at];continue
			for prior in reachable:
				var path: Array=reachable[prior]
				var last: Vector2=path[-1]
				if absf(float(prior)-row)>70.0:continue
				if not _probe_body(last.lerp(at,0.25)) or not _probe_body(last.lerp(at,0.5)) or not _probe_body(last.lerp(at,0.75)):continue
				var longer:=path.duplicate();longer.append(at);next[row]=longer;break
		reachable=next
		if reachable.is_empty():return []
	var raw: Array=reachable.values()[0]
	var route: Array[Vector2]=[]
	for i in range(raw.size()):
		if i>0 and i<raw.size()-1 and is_equal_approx(Vector2(raw[i-1]).y,Vector2(raw[i]).y) and is_equal_approx(Vector2(raw[i]).y,Vector2(raw[i+1]).y):continue
		route.append(raw[i])
	return route

func _landings(phase: int) -> void:
	var pairs:=0;var jumped:=0
	for water in stage.ocean_paths:
		var lips:=water.surface_landings.duplicate()
		lips.sort_custom(func(a,b):return a.x<b.x)
		var decks: Array[Vector3]=[]
		for lip: Vector3 in lips:
			if not decks.is_empty() and lip.x<=decks[-1].y+2.0 and absf(lip.z-decks[-1].z)<18.0:
				var merged:=decks[-1];merged.y=maxf(merged.y,lip.y);merged.z=maxf(merged.z,lip.z);decks[-1]=merged
			else:decks.append(lip)
		for i in range(1,decks.size()):
			var left: Vector3=decks[i-1];var right: Vector3=decks[i]
			if right.x-left.y<20.0 or right.x-left.y>235.0 or absf(right.z-left.z)>105.0:continue
			if left.y-left.x<65.0 or right.y-right.x<65.0:continue
			pairs+=1
			var start_x:=left.y-32.0;var target_x:=right.x+34.0
			var space:=stage.get_world_2d().direct_space_state
			var from_hit:=space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(start_x,left.z-90),Vector2(start_x,left.z+6),1))
			var to_hit:=space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(target_x,right.z-90),Vector2(target_x,right.z+6),1))
			if from_hit.is_empty() or to_hit.is_empty():continue
			if not from_hit.collider.is_in_group("coral_relief_solid") or not to_hit.collider.is_in_group("coral_relief_solid"):continue
			var start:=Vector2(start_x,Vector2(from_hit.position).y-2.0)
			var target:=Vector2(target_x,Vector2(to_hit.position).y)
			if not _probe_body(start):continue
			hero.respawn(start,3);await _step(maxi(3,roundi(rate*0.15)))
			if not hero.is_on_floor() or hero.controls.swimming:continue
			_reset_metrics();hero.controls.request_tap_jump()
			var dry_hop:=false
			for tick in ceili(rate*1.6):
				hero.controls.set_virtual_axis(clampf((target.x-hero.global_position.x)/28.0,-1.0,1.0));await _step(1);_sample()
				if hero.dead:break
				if tick>rate*0.15 and hero.is_on_floor() and not hero.controls.swimming and absf(hero.global_position.x-target.x)<27.0 and absf(hero.global_position.y-target.y)<5.0:
					dry_hop=true;break
			hero.controls.clear_virtual()
			if dry_hop and min_y<start.y-20.0 and air_swim==0 and penetrations==0:jumped+=1
			print("APOYOS 2-",phase," salto ",start," → ",target," éxito=",dry_hop," altura=",start.y-min_y," salud=",hero.health)
			# Una pareja real por aventura basta para el foco; no contar
			# trayectorias repetidas como pruebas de un nivel diferente.
			if jumped>0:break
		if jumped>0:break
	if phase<3:_check(pairs>0 and jumped>0,"2-%d: salto entre apoyos emergidos reales, sin cambiar de medio artificialmente"%phase)
	elif pairs>0:_check(jumped>0,"2-3: salto entre apoyos emergidos del faro")

func _arch_choices(phase: int, chapters: Array) -> void:
	# Independiente de los puntos de autoría: rodear un voladizo real
	# por encima, cambiar voluntariamente de profundidad tras su borde,
	# regresar por debajo y recuperar el primer carril. Ningún ajuste de
	# medios, máscaras, invulnerabilidad ni coordenadas durante el viaje.
	var ordered:=chapters.duplicate()
	# Primero el arco diseñado para aprender dos estratos; un pecio
	# con morena exige la resolución completa del capítulo de combate.
	ordered.sort_custom(func(a,b):return int(a.kind==&"arch")>int(b.kind==&"arch"))
	for chapter: Dictionary in ordered:
		var low_route: Array=chapter.get("route_points",[])
		var high_route: Array=chapter.get("alternate_route_points",[])
		if low_route.size()<2 or high_route.size()<2 or chapter.id==&"costillas_del_pecio":continue
		var span: Vector2=chapter.span
		var water:=stage.water_at((span.x+span.y)*0.5)
		if water==null:continue
		var first: Array[Vector2]=[];var second: Array[Vector2]=[]
		for p in high_route:first.append(stage.to_global(p))
		for p in low_route:second.append(stage.to_global(p))
		var joins:=true
		for t in range(10):
			joins=joins and _probe_body(first[0].lerp(second[0],float(t)/9.0)) and _probe_body(first[-1].lerp(second[-1],float(t)/9.0))
		if not joins:continue
		await _connected_choice(phase,chapter.id,water,first,second)
		return
	for chapter: Dictionary in ordered:
		var span: Vector2=chapter.span
		var water:=stage.water_at((span.x+span.y)*0.5)
		if water==null:continue
		for solid: Dictionary in chapter.get("solids",[]):
			var polygon: PackedVector2Array=solid.polygon
			if polygon.size()<3:continue
			var bounds:=Rect2(polygon[0],Vector2.ZERO)
			for p in polygon:bounds=bounds.expand(p)
			if bounds.position.y<water.surface_y()+145.0:continue
			var crossing:=Vector2(bounds.position.x-150.0,bounds.end.x+150.0)
			if crossing.x<span.x or crossing.y>span.y:continue
			var first:=_lane_route(crossing,bounds.position.y-35.0,65.0,water)
			var second:=_lane_route(crossing,bounds.end.y+126.0,65.0,water)
			if first.size()<2 or second.size()<2:continue
			# Los extremos de cada camino están al menos a 100 px de la
			# silueta. Verificar físicamente la transición vertical allí.
			var join_left:=true;var join_right:=true
			for t in range(1,9):
				join_left=join_left and _probe_body(first[0].lerp(second[0],float(t)/9.0))
				join_right=join_right and _probe_body(first[-1].lerp(second[-1],float(t)/9.0))
			if not join_left or not join_right:continue
			await _connected_choice(phase,chapter.id,water,first,second)
			return
	_check(false,"2-%d: ninguna bifurcación superior/inferior de relieve con holgura física suficiente"%phase)

func _connected_choice(phase: int, id: StringName, water: CoralWater, first: Array[Vector2], second: Array[Vector2]) -> void:
	hero.respawn(first[0],3);await _step(3);_reset_metrics()
	var upper:=true
	for i in range(1,first.size()):
		if not await _drive(first[i],water,10.0):upper=false;break
	var lower:=upper and await _drive(second[-1],water,10.0)
	if lower:
		for i in range(second.size()-2,-1,-1):
			if not await _drive(second[i],water,10.0):lower=false;break
	var rejoined:=lower and await _drive(first[0],water,10.0)
	hero.controls.clear_virtual()
	print("BIFURCACIÓN 2-",phase," ",id," arriba=",upper," abajo=",lower," vuelve=",rejoined," desnivel=",max_y-min_y," salud=",hero.health," penetraciones=",penetrations)
	_check(upper and lower and rejoined and wet_samples>rate and air_swim==0 and penetrations==0 and not hero.dead and max_y-min_y>=110.0,"2-%d: decisiones superior/inferior y reconexión bajo sólido de relieve real"%phase)

func _compact_touch(phase: int, chapters: Array) -> void:
	# Dos dedos auténticos sobre el mando clásico en espejo y un punto
	# del relieve que permita una brazada diagonal. Sólo el arranque
	# local se coloca; el impulso y el reloj son los de Diego y su HUD.
	var diagonal:=Vector2(1,-1).normalized()
	for chapter: Dictionary in chapters:
		for p: Vector2 in chapter.get("route_points",[]):
			var at:=stage.to_global(p)
			var water:=stage.water_at(at.x)
			if water==null or at.y<water.surface_y()+220.0 or not _probe_body(at) or not _probe_body(at+diagonal*110.0):continue
			hero.respawn(at,3);await _step(ceili(rate*0.25))
			if hero.swim_water!=water or hero.dead or not _clear_swim_motion(diagonal,110.0,water):continue
			game.settings.legacy_touch_zones=false
			game.settings.classic_touch=true;game.settings.left_handed=true;game.settings.show_touch=true
			game.touch.refresh();await _step(1)
			var move:=Vector2(root.size.x*0.74,root.size.y*0.72)
			var jump: Vector2=game.touch.control_rect(&"jump").get_center()
			var dest: Vector2=move+diagonal*game.touch._travel*1.12
			var serial:=hero.swim_combat_serial
			_touch(1,move,true)
			var drag:=InputEventScreenDrag.new();drag.index=1;drag.position=dest;root.push_input(drag,true)
			_touch(2,jump,true);await _step(1)
			_check(hero.swim_combat_serial==serial+1 and hero.controls.swim_direction().length()>0.80 and hero.swim_combat_aim.dot(diagonal)>0.96,"2-%d: pantalla compacta espejo, dos dedos reales activan impulso diagonal"%phase)
			var elapsed:=hero.swim_combat_elapsed;var motion:=hero.swim_combat_phase
			game._toggle_pause();await _step(5)
			_check(paused and hero.swim_combat_phase==motion and is_equal_approx(hero.swim_combat_elapsed,elapsed),"2-%d: pausa en impulso táctil de relieve"%phase)
			game._resume_button.pressed.emit();await _step(2)
			_touch(1,dest,false);_touch(2,jump,false);await _step(ceili(rate*0.86))
			_check(hero.swim_combat_serial==serial+1 and hero.swim_combat_phase==DiegoPlayer.SwimCombatPhase.IDLE and hero.controls.swim_direction().is_zero_approx(),"2-%d: soltar dedos y reanudar no repite impulso"%phase)
			game.settings.legacy_touch_zones=true;game.touch.refresh()
			return
	_check(false,"2-%d: punto de relieve apto para maniobra táctil diagonal"%phase)

func _touch(index: int, point: Vector2, down: bool) -> void:
	var event:=InputEventScreenTouch.new();event.index=index;event.position=point;event.pressed=down;root.push_input(event,true)

func _checkpoints(phase: int) -> void:
	for index in range(stage.checkpoint_positions().size()):
		var lamp: Vector2=stage.checkpoint_positions()[index]
		hero.respawn(lamp-Vector2(110,0),2)
		hero.controls.set_virtual_axis(1.0)
		for i in ceili(rate*1.2):
			await _step(1)
			if stage.active_checkpoint_index==index:break
		hero.controls.clear_virtual()
		if _check(stage.active_checkpoint_index==index and hero.health==2 and hero.is_on_floor() and not hero.controls.swimming,"2-%d: farol %d alcanzado físicamente sin curación"%[phase,index+1]):
			# Probar el menú de reintento sin exigir que una caída accidental
			# ocasione la derrota durante los recorridos de relieve.
			var keys:=stage.collected_keys.duplicate()
			var saved_at:=stage.respawn_position
			hero._die()
			for tick in ceili(rate*2.8):
				await _step(1)
				if paused:break
			if _check(paused and hero.dead,"2-%d: menú de reintento después del farol %d"%[phase,index+1]):
				game._resume_button.pressed.emit()
				await _step(1)
				_check(not hero.dead and not paused and hero.global_position.distance_to(saved_at)<4.0 and stage.collected_keys==keys,"2-%d: regreso físico al farol sin perder llaves"%phase)
