extends SceneTree
## Contrato de presentación en las tres escenas reales de W2. Ver también
## test_coral_surface_mechanics_v9 y test_corazan_wave_counter (física de juego).
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
const ART := preload("res://game/features/levels/coral/coral_shelter_art.gd")
var checks := 0
var errors := 0

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		push_error(label)
		errors += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var compact := OS.get_cmdline_user_args().has("--compact")
	Engine.physics_ticks_per_second = 30 if compact else 60
	root.size = Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size = root.size
	_check(ART.ATLAS.get_size() == Vector2(768,512),"Seis celdas iguales y proporción 3×2")
	var join_count := 0
	for phase in range(1,4):
		var save := "user://coral-arte-v3-%d-%d-%d" % [OS.get_process_id(),phase,root.size.x]
		var scene: Node2D = (load("res://game/boot/coral_level_%02d.tscn" % phase) as PackedScene).instantiate()
		scene.progress = LevelProgress.new(save)
		scene.collection_progress = CollectionProgress.new(save + ".collection")
		root.add_child(scene)
		current_scene = scene
		scene.settings.menu_reduced_motion = compact
		scene.settings.left_handed = compact
		scene._apply_settings()
		for i in range(8):
			await physics_frame
			await process_frame
		var stage := scene.stage as CoralStage
		var sites := stage.get_tree().get_nodes_in_group(&"coral_v3_painted_shelter")
		_check(sites.size() == [7,5,6][phase-1] and sites.size() == stage.shelters.size(),"Censo real V9+V4 de 2-%d"%phase)
		for item: Node2D in sites:
			var node := item as ART
			_check(node != null and stage.is_ancestor_of(node) and stage.shelters.has(node.position),"Sólo refugios reales de la etapa")
			_check(node.phase == phase and node.feet.size() == 2 and node.ring_roots.size() == 2,"Dos anclajes para la familia de esta fase")
			_check(not node.is_physics_processing() and not node.is_processing() and node.get_child_count()==0,"Sin reloj, colisiones, sensores ni nodos por partícula")
			_check(stage.sheltered(node.position) and stage.sheltered(node.position+Vector2(77,64)) and not stage.sheltered(node.position+Vector2(85,71)),"Límite histórico exacto, no un círculo gráfico")
			if node.feet.size() < 2: continue
			_check(node.ring_roots[0].x <= -77 and node.ring_roots[1].x >= 77,"Paso abierto para nadador, rueda y presa")
			for side in range(2):
				var hi:Vector2=node.ring_roots[side];var lo:Vector2=node.feet[side]
				_check(is_equal_approx(hi.x,lo.x) and lo.y>=hi.y-0.01,"El cabo baja a un apoyo")
				var from:=node.to_global(lo-Vector2(0,8))
				var to:=node.to_global(lo+Vector2(0,8))
				var query:=PhysicsRayQueryParameters2D.create(from,to,1)
				query.hit_from_inside=true
				var hit:=node.get_world_2d().direct_space_state.intersect_ray(query)
				_check(not hit.is_empty() and hit.collider is StaticBody2D,"El terminal toca hábitat real, no el vacío")
		for item: Polygon2D in stage.get_tree().get_nodes_in_group(&"coral_v3_limestone_contact"):
			var bank:=item.get_parent() as ForestPlatform
			var face:=bank.get_node("OrganicLimestone") as Polygon2D
			var tag:Vector2=(item.material as ShaderMaterial).get_shader_parameter("limestone_contact")
			_check(stage.is_ancestor_of(item) and absf(tag.y)==1 and bank.is_ground,"Sólo unión sólida de arena y caliza")
			var bounds:=Rect2(item.polygon[0],Vector2.ZERO)
			for point:Vector2 in item.polygon: bounds=bounds.expand(point)
			_check(bounds.size.x<=160.01 and item.get_child_count()==0 and face != null,"Veta limitada al interior del banco, sin cuerpo ni pendiente nuevos")
			if phase==2 and absf(tag.x-28000.0)<1.0:join_count+=1
		await CLEAN.retire_scene(self,scene)
	_check(join_count==1,"La unión demostrada x28000 se corrige una sola vez")
	await CLEAN.flush(self)
	print("CORAL ARTE V3 ",checks-errors,"/",checks," / ",Engine.physics_ticks_per_second," Hz; compact=",compact)
	quit(0 if errors==0 else 1)
