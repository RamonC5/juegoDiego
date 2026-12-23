extends SceneTree
## Herramienta de autoría offline: exporta las rutas de auditoría calculadas
## una vez desde cada aventura instanciada. El cliente normal usa las
## coordenadas horneadas, no ejecuta búsqueda de caminos.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const LAYOUT := preload("res://game/features/levels/coral/coral_relief_layout.gd")
# -1 = alternativa superior, +1 = inferior. Selección de encuentros
# centrales y una reserva por fase; no se fuerzan rutas inexistentes.
const ALT_PREFERENCES := {
	&"paso_de_coral":-1, &"jardin_del_arco":1, &"jardin_orilla":-1,
	&"gruta_del_sotavento":1,
	&"costillas_del_pecio":-1, &"bodega_remanso":-1, &"arco_del_puerto":1,
	&"muelles_escalonados":1,
	&"valle_de_abanicos":1, &"espolon_del_tiburon":1,
	&"escalon_del_canon":1, &"boca_del_desfiladero":-1,
	&"repisa_del_faro":1,
}


func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var result: Dictionary={}
	var alternates: Dictionary={}
	var failures:=0
	var alt_out:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--alt-out="):alt_out=arg.trim_prefix("--alt-out=")
	var verify:=OS.get_cmdline_user_args().has("--verify")
	for phase in [1,2,3]:
		var scene: PackedScene=load("res://game/boot/coral_level_%02d.tscn"%phase)
		var game: Node2D=scene.instantiate()
		game.collection_progress=CollectionProgress.new("user://probe-relief-bake-%d-%d"%[Time.get_ticks_usec(),phase])
		var start:=Time.get_ticks_usec()
		root.add_child(game)
		current_scene=game
		var mount_ms:=float(Time.get_ticks_usec()-start)/1000.0
		await physics_frame
		await process_frame
		var stage: CoralStage=game.stage
		var navigation:=LAYOUT._navigation_obstacles(stage)
		var solve_ms:=0.0
		var alt_count:=0
		for data: Dictionary in stage.get_meta(&"coral_relief_chapters",[]):
			var t:=Time.get_ticks_usec()
			var intent: Array[Vector2]=[]
			intent.assign(data.get("route_intent",data.points))
			var route:=LAYOUT._route_points(data.span,intent,data.floor,data.solids,navigation)
			solve_ms+=float(Time.get_ticks_usec()-t)/1000.0
			var points:=Array()
			for p: Vector2 in route:
				points.append([p.x,p.y])
			result[str(data.id)]=points
			failures+=int(points.size()<2)
			if verify:
				var baked: Array=data.route_points
				var matches:=baked.size()==route.size()
				for i in mini(baked.size(),route.size()):
					matches=matches and Vector2(baked[i]).distance_to(route[i])<0.015
				failures+=int(not matches)
			print("BAKE ",data.id," ruta=",points.size())
			var v9:=stage.has_meta(&"coral_v9_dive_spans")
			if not alt_out.is_empty() and (v9 or ALT_PREFERENCES.has(data.id)):
				# En V9 las parcelas cambiaron; ensayar también las nuevas,
				# comenzando por el carril superior que es recuperable desde
				# la playa y sin exigir un segundo camino inexistente.
				var preferred: int = -1 if v9 else int(ALT_PREFERENCES[data.id])
				var selected:=_alternate(data,route,navigation,game.player,stage,preferred)
				if selected.is_empty():
					print("BAKE ALT ",data.id," · no existe ruta separada con margen")
				else:
					var coordinates: Array=[]
					for p: Vector2 in selected.route:
						coordinates.append([p.x,p.y])
					alternates[str(data.id)]=coordinates
					alt_count+=1
					if verify and v9:
						var baked_alt:Array=data.alternate_route_points
						var alt_matches:=baked_alt.size()==coordinates.size()
						for i in mini(baked_alt.size(),coordinates.size()):
							alt_matches=alt_matches and Vector2(baked_alt[i]).distance_to(Vector2(coordinates[i][0],coordinates[i][1]))<0.015
						failures+=int(not alt_matches)
					print("BAKE ALT ",data.id," ruta=",coordinates.size()," separación=",selected.mean,
						" muestras>=110 ",selected.count," sentido=",selected.direction)
		if not alt_out.is_empty():
			failures+=int(alt_count<2)
			print("BAKE ALT FASE ",phase," rutas=",alt_count)
		print("BAKE FASE ",phase," montaje_ms=",mount_ms," calculo_rutas_ms=",solve_ms)
		await CLEANUP.retire_scene(self,game)
	var output:="user://coral-relief-routes-bake.json"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):output=arg.trim_prefix("--out=")
	var file:=FileAccess.open(output,FileAccess.WRITE)
	if file==null:
		failures+=1
	else:
		file.store_string(JSON.stringify(result))
		file.close()
	if not alt_out.is_empty():
		var alt_file:=FileAccess.open(alt_out,FileAccess.WRITE)
		if alt_file==null:
			failures+=1
		else:
			alt_file.store_string(JSON.stringify(alternates))
			alt_file.close()
		print("BAKE ALT ",alternates.size()," rutas · ",alt_out)
	print("BAKE ",result.size()," rutas · ",failures," fallos · ",output)
	await CLEANUP.flush(self)
	quit(int(failures>0))


func _alternate(data: Dictionary, primary: Array[Vector2], navigation: Array[Rect2],
		hero: DiegoPlayer, stage: CoralStage, preferred: int) -> Dictionary:
	if primary.size()<2:
		return {}
	var span: Vector2=data.span
	var floor: PackedVector2Array=data.floor
	var winner: Dictionary={}
	for direction: int in [preferred,-preferred]:
		for offset: float in [122.0,170.0,218.0]:
			var intent: Array[Vector2]=[]
			for t: float in [.18,.47,.79]:
				var x:=lerpf(span.x,span.y,t)
				var y:=CoralWater.BEACH_SURFACE+offset if direction<0 else LAYOUT._height_at(floor,x)-offset
				intent.append(Vector2(x,y))
			var alt:=LAYOUT._route_points(span,intent,floor,data.solids,navigation)
			if alt.size()<2:
				continue
			var total:=0.0
			var count:=0
			for i in range(1,8):
				var x:=lerpf(span.x+48.0,span.y-48.0,float(i)/8.0)
				var separation:=(_y_at(alt,x)-_y_at(primary,x))*direction
				total+=separation
				count+=int(separation>=110.0)
			var mean:=total/7.0
			if mean<110.0 or count<4 or not _live_clear(alt,hero,stage):
				continue
			var score:=mean+50.0*int(direction==preferred)
			if winner.is_empty() or score>float(winner.score):
				winner={"route":alt,"mean":mean,"count":count,"direction":direction,"score":score}
		# La preferencia de diseño prevalece si existe geometría real.
		if not winner.is_empty():
			break
	return winner


func _y_at(points: Array[Vector2], x: float) -> float:
	for i in range(1,points.size()):
		if x<=points[i].x:
			return lerpf(points[i-1].y,points[i].y,clampf(inverse_lerp(points[i-1].x,points[i].x,x),0.0,1.0))
	return points[-1].y


func _live_clear(route: Array[Vector2], hero: DiegoPlayer, stage: CoralStage) -> bool:
	var query:=PhysicsShapeQueryParameters2D.new()
	query.shape=hero.body_collision.shape
	query.collision_mask=1
	query.exclude=[hero.get_rid()]
	var base_transform:=hero.body_collision.global_transform
	for i in range(1,route.size()):
		var a:=route[i-1]
		var b:=route[i]
		var steps:=maxi(2,ceili(a.distance_to(b)/24.0))
		for q in range(steps+1):
			var sample:=stage.to_global(a.lerp(b,float(q)/steps))
			var transform:=base_transform
			transform.origin+=sample-hero.global_position
			query.transform=transform
			if not stage.get_world_2d().direct_space_state.intersect_shape(query,1).is_empty():
				return false
	return true
