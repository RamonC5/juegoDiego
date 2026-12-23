extends SceneTree
## Contacto físico de los contornos naturales de Coral. Mantiene el suelo
## central y el perfil visible dentro de su antiguo sólido de autoría.
var checks:=0
var errors:=0
func _initialize(): _run.call_deferred()
func check(ok:bool, title:String):
	checks+=1
	if not ok:
		errors+=1
		print('FALLO ',title)
func _run():
	for phase in [1,2,3]:
		var scene=load('res://game/boot/coral_level_%02d.tscn'%phase).instantiate();root.add_child(scene);await process_frame;await physics_frame
		var stage=scene.stage;var ent=stage.DEFINITION.secret_grove
		var solids:=0;var ledges:=0;var cliffs:=0
		for n in stage.get_children():
			if not n is ForestPlatform or not (n.has_meta(&'coral_secret_rock') or n.has_meta(&'coral_trench_lip')):continue
			if n.is_ground:
				var trench:bool=n.has_meta(&'coral_trench_lip');cliffs+=int(trench);solids+=int(not trench)
				var art:Polygon2D=n.get_node('RoundedSeabedLip' if trench else 'OrganicLimestone')
				var c:CollisionShape2D=n.get_child(0)
				check(c.shape is ConvexPolygonShape2D and c.position==Vector2.ZERO,'type/position')
				check(c.shape.points==art.polygon,'same physical/art points')
				var rect:=Rect2(Vector2.ZERO,n.dimensions).grow(0.001)
				check(Array(art.polygon).all(func(p):return rect.has_point(p)), 'inside old solid')
				check(Geometry2D.triangulate_polygon(art.polygon).size()>0,'valid polygon')
				# Interior de cada cornisa: conservación del apoyo y del cuerpo sólido.
				var midpoint:=Vector2(n.dimensions.x*0.5,2.0)
				check(Geometry2D.is_point_in_polygon(midpoint,art.polygon),'central support')
				var excluded:Array[RID]=[]
				for other in stage.get_children():
					if other is CollisionObject2D and other!=n: excluded.append(other.get_rid())
				var qry:=PhysicsRayQueryParameters2D.create(n.global_position+midpoint-Vector2(0,35),n.global_position+midpoint+Vector2(0,16),1,excluded)
				var hit:Dictionary=stage.get_world_2d().direct_space_state.intersect_ray(qry)
				check(hit.get('collider')==n and absf(hit.position.y-n.position.y)<0.1,'actual ray contact')
				print('CORTE ',phase,' ',n.position-ent,' ',n.dimensions,' puntos=',art.polygon.size(), ' trench=',trench)
			else:
				ledges+=1;check(n.get_child(0).one_way_collision, 'unilateral exact contact')
				check(n.get_child(0).shape is RectangleShape2D and n.get_child(0).shape.size==n.dimensions,'unchanged ledge shape')
		print('FASE ',phase,' sólidos=',solids,' repisas=',ledges,' cantos=',cliffs)
		check(solids==[4,3,3][phase-1], 'exact secret solids')
		check(ledges==[4,6,2][phase-1], 'exact ledges')
		# V9 reduce la longitud submarina y reasigna zanjas dentro de los
		# nuevos sectores; exigir contornos comprobados en 2-3, no el
		# número de labios de un trazado que ya no existe.
		check(cliffs==0 if phase!=3 else cliffs>=2 and not stage._trenches.is_empty(), 'cliff scope V9')
		await preload('res://tools/tests/audio_cleanup.gd').retire_scene(self,scene)
	print('CORAL CONTORNO FÍSICO ',checks,' comprobaciones, ',errors,' fallos')
	quit(0 if errors==0 else 1)
