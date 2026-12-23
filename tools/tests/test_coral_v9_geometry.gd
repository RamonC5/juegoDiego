extends SceneTree
## Contrato de arte/colisión del recorrido mixto V9. No mide duración ni
## sustituye la partida viva. Se inspecciona el terreno construido por
## las tres escenas reales y se deja el control/IA sin cambios.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)
	else:
		print("OK ", label)

func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	for phase in [1,2,3]:
		var game := (load("res://game/boot/coral_level_%02d.tscn" % phase) as PackedScene).instantiate()
		game.collection_progress = CollectionProgress.new("user://v9-geometry-%d-%d" % [OS.get_process_id(),phase])
		root.add_child(game)
		current_scene = game
		for i in 4:
			await physics_frame
		var stage: CoralStage = game.stage
		var label := "2-%d " % phase
		_check(stage.has_meta(&"coral_v9_dive_spans") and stage.ocean_paths.size() >= 2,
			label+"dos o más sectores profundos de autoría")
		_check(stage.ocean_paths.all(func(w: CoralWater): return is_equal_approx(w.surface_y(),CoralWater.BEACH_SURFACE)),
			label+"superficie horizontal común")
		_check(stage._surface_chapters.size() >= 2 and not stage._surface_pools.is_empty(),
			label+"relieve y pozas de superficie genuinos")
		var submerged_slopes := 0
		var emerged_slopes := 0
		for chapter: Dictionary in stage._relief_chapters:
			var surface: PackedVector2Array = chapter.floor
			var water := stage.water_at((chapter.span.x+chapter.span.y)*0.5)
			if not is_instance_valid(water):
				_check(false,label+str(chapter.id)+" lecho sin volumen de agua")
				continue
			submerged_slopes += _profile(stage,surface,label+str(chapter.id),water)
			for solid: Dictionary in chapter.solids:
				var outline: PackedVector2Array = solid.polygon
				var tris := Geometry2D.triangulate_polygon(outline)
				_check(tris.size()>=3,label+str(chapter.id)+" sólido con triangulación física válida")
		for chapter: Dictionary in stage._surface_chapters:
			var surface: PackedVector2Array = chapter.top
			emerged_slopes += _profile(stage,surface,label+str(chapter.id),null)
			_check(surface.size()>=3 and Array(surface).all(func(point: Vector2): return point.y < CoralWater.BEACH_SURFACE),
				label+str(chapter.id)+" perfil físicamente emergido")
		_check(submerged_slopes >= 1 and emerged_slopes >= 2,
			label+"pendientes jugables comprobadas arriba y abajo")
		# La cota del agua no cambia al cruzar el hueco; existe realmente
		# fondo sumergido, y la zona de plataformas no es un rectángulo seco.
		for span: Vector2 in stage._surface_pools:
			var water := stage.water_at((span.x+span.y)*0.5)
			_check(is_instance_valid(water) and not water.sealed and water.width>180.0
				and water.floor_y_at((span.x+span.y)*0.5)>water.surface_y()+80.0,
				label+"poza física con agua bajo pasos")
		_check(stage.checkpoint_positions().size()==2 and stage.level_keys.size()==3 and not stage.exit_door.is_open,
			label+"dos faroles, tres llaves, portón cerrado")
		# Respawn del farol está a +55 px. Comprobar el apoyo de las tres
		# áreas históricas de autoría (sólo dos muestran un sensor/farol).
		for at: Vector2 in stage.DEFINITION.checkpoints:
			var clear := true
			for dx: float in [-65.0,-32.0,0.0,32.0,65.0]:
				var x:=at.x+55.0+dx
				var ray:=PhysicsRayQueryParameters2D.create(Vector2(x,at.y-15),Vector2(x,at.y+15),1)
				var hit:=stage.get_world_2d().direct_space_state.intersect_ray(ray)
				clear=clear and not hit.is_empty() and absf(float(hit.position.y)-at.y)<=1.0 and hit.normal.y<-.9
			_check(clear and stage.water_at(at.x+55.0)==null,label+"claro seco y apoyo plano del retorno x%.0f"%at.x)

		print("V9 GEOMETRÍA ",phase," tramos secos=",stage._surface_chapters.size()," pozas=",stage._surface_pools.size(),
			" pendientes emergidas=",emerged_slopes," pendientes sumergidas=",submerged_slopes)
		await CLEANUP.retire_scene(self,game)
	await CLEANUP.flush(self)
	print("V9 GEOMETRÍA: ",checks," comprobaciones, ",failures," fallos")
	quit(int(failures>0))

func _profile(stage: CoralStage, points: PackedVector2Array, label: String, water: CoralWater) -> int:
	if points.size()<3:
		_check(false,label+" perfil insuficiente")
		return 0
	var rays := 0
	var hits := 0
	var slope := false
	var monotonic := true
	var error := 0.0
	for i in range(1,points.size()):
		var a := points[i-1]
		var b := points[i]
		monotonic = monotonic and b.x>a.x
		if b.x<=a.x:
			continue
		slope = slope or absf(b.y-a.y)>5.0
		for fraction in [0.3,0.7]:
			var p := a.lerp(b,fraction)
			var start := stage.to_global(p-Vector2(0,5))
			var finish := stage.to_global(p+Vector2(0,5))
			var ray := PhysicsRayQueryParameters2D.create(start,finish,1)
			var hit := stage.get_world_2d().direct_space_state.intersect_ray(ray)
			rays+=1
			if not hit.is_empty() and Vector2(hit.position).distance_to(stage.to_global(p))<=3.0 and hit.normal.y< -0.15:
				hits+=1
			if is_instance_valid(water):
				error=maxf(error,absf(water.floor_y_at(stage.to_global(p).x)-stage.to_global(p).y))
	_check(monotonic and rays>0 and hits==rays and error<=3.0,
		label+" superficie física %d/%d rayos, consulta del lecho error=%.3f"%[hits,rays,error])
	return int(slope)
