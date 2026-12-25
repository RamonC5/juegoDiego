extends SceneTree
## Diagnóstico visual reproducible de las plazas reales, sin cambiar IA.
## A/B comparten escena, cámara, raster, art, pose y posición. El reloj se
## congela y se alterna únicamente el material. Un tercer fotograma retira
## el raster, dejando escenario y efectos. No es un recorrido humano.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const HUNTER := preload("res://game/features/levels/coral/coral_predator.gd")
const PALETTES := preload("res://game/features/enemies/fauna/enemy_palette.gd")
var out := ""
var seen: Dictionary = {}
var counts: Dictionary = {}
var failures := 0
var checks := 0
var snapshots := 0
var size_px := Vector2i(1280,720)
var scratch := ""
var profiles: Array[Dictionary] = []
var filters := PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(detail)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		quit(2)
		return
	out = args[0]
	if args.size() > 1 and args[1] == "compact":
		size_px = Vector2i(640, 360)
	if args.size() > 2:
		filters = args[2].split(",")
	root.size = size_px
	root.content_scale_size = Vector2i(1280,720)
	DirAccess.make_dir_recursive_absolute(out)
	scratch = "user://palette-v9-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch)
	for w in range(1,9):
		if not filters.is_empty() and not filters.has("world_%02d" % w):
			continue
		for level in range(1,4):
			var id := "world_%02d_level_%02d" % [w,level]
			var scene := ForestAdventureCatalog.scene_for(id,progress,true)
			var m := (load(scene) as PackedScene).instantiate()
			m.collection_progress = CollectionProgress.new(scratch+".c")
			root.add_child(m)
			current_scene = m
			for i in 3:
				await physics_frame
			var story: Node = m.stage.get_node_or_null("TutiStoryTrail")
			if is_instance_valid(story) and bool(story.get("opening")):
				story.call("skip_opening")
			var actors: Array = []
			for enemy in m.stage.enemies:
				if enemy is BiomeEnemy:
					actors.append(enemy)
			if m.stage is CoralStage:
				for hunter in m.stage.hunters:
					actors.append(hunter)
			counts[id] = actors.size()
			for e in actors:
				var vis: CanvasItem = e._visual if e is BiomeEnemy else e._skin_layer
				var material: ShaderMaterial = e._visual._motion_material if e is BiomeEnemy else vis.material
				var pid: String = e._visual.palette_id if e is BiomeEnemy else "coral_"+e.kind
				_check(PALETTES.MATERIALS.has(pid) and bool(material.get_shader_parameter("palette_enabled")) == PALETTES.is_recolored(pid),
					"Material incorrecto %s %s" % [id,pid])
				if not filters.is_empty() and not filters.has(pid):
					continue
				if seen.has(pid):
					continue
				seen[pid] = id
				await _capture(m,e,vis,material,pid)
			paused = false
			await CLEANUP.flush(self)
			current_scene = null
			m.queue_free()
			await process_frame
			await physics_frame
	var expected := PALETTES.MATERIALS.size() if filters.is_empty() else filters.size()-1
	_check(seen.size() == expected,
		"Inventario=%d/%d" % [seen.size(),expected])
	var file := FileAccess.open(out.path_join("inventory.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify({"seen":seen,"counts":counts,"profiles":profiles}, "\t"))
	print("PALETA V9: %d especies/variantes; %d comprobaciones; %d fallos; %d capturas" % [seen.size(),checks,failures,snapshots])
	quit(1 if failures else 0)


func _capture(m: Node2D, e: Node2D, vis: CanvasItem, material: ShaderMaterial, pid: String) -> void:
	paused = false
	# El sujeto conserva su plaza; posicionamos a Diego a una distancia
	# razonable, también en galerías, rutas altas y brazos submarinos.
	var center := e.position
	var hero: DiegoPlayer = m.player
	hero.respawn(center + Vector2(-105,0))
	hero.invulnerability = 99.
	for i in 4:
		await physics_frame
	hero.invulnerability = 99.
	# Cámara de auditoría centrada en la plaza (no se modifica la
	# lógica del juego). Mantiene el zoom del bioma y el paralaje normal.
	m.set_process(false)
	m._camera.global_position = e.global_position + Vector2(0,-95)
	m._camera.force_update_scroll()
	if is_instance_valid(m._fork_presentation):
		m._fork_presentation.present(m._camera, 0.0)
	var camera_center: Vector2 = m._camera.get_screen_center_position()
	m.backdrop.camera_x = camera_center.x
	m.backdrop.camera_y = camera_center.y
	paused = true
	e.show()
	await process_frame
	await RenderingServer.frame_post_draw
	# El ensayo de pose no consume vida ni modifica la colocación.
	if e is BiomeEnemy:
		vis.modulate = Color.WHITE
		vis.show()
		vis.action_tell = 0.0
		vis.action_strike = 0.0
		vis.reduced_motion = true
		vis.advance(0.0,0.0,not e.is_flyer())
	elif e is HUNTER:
		e.state = "idle"
		e.elapsed = 0.0
		e.queue_redraw()
	for state in ["reposo","preparacion"]:
		if state == "preparacion":
			if e is BiomeEnemy:
				vis.action_tell = .85
				vis.advance(0.0,0.0,not e.is_flyer(),true,true)
			elif e is HUNTER:
				e.state = "warn"
				e.duration = 1.0
				e.elapsed = .8
				e.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var candidate := root.get_texture().get_image()
		material.set_shader_parameter("palette_enabled",false)
		await process_frame
		await RenderingServer.frame_post_draw
		var before := root.get_texture().get_image()
		vis.hide()
		await process_frame
		await RenderingServer.frame_post_draw
		var background := root.get_texture().get_image()
		vis.show()
		material.set_shader_parameter("palette_enabled",PALETTES.is_recolored(pid))
		var transform := e.get_global_transform_with_canvas()
		var ratio := Vector2(candidate.get_size())/root.get_visible_rect().size
		var p := transform.origin*ratio
		var extent := Vector2(220,190)*ratio
		var crop := Rect2i(Vector2i(p-Vector2(extent.x,extent.y*1.35)), Vector2i(Vector2(extent.x*2.0,extent.y*1.75)))
		crop = crop.intersection(Rect2i(Vector2i.ZERO,candidate.get_size()))
		_check(crop.size.x>20 and crop.size.y>20,pid+" recorte visible")
		if crop.size.x > 20 and crop.size.y > 20:
			var mask := await _mask(e, vis, ratio, crop)
			mask.save_png(out.path_join("%s-%s-alfa.png" % [pid,state]))
			for sample in [[before,"base"],[candidate,"v9"],[background,"fondo"]]:
				sample[0].get_region(crop).save_png(out.path_join("%s-%s-%s.png" % [pid,state,sample[1]]))
				snapshots += 1
			if state=="reposo" and pid in ["lenguin","rayaleta","tablizo","copalud","geodin","nenuflig","paracaidita","obsidionte"]:
				before.save_webp(out.path_join("%s-full-base.webp"%pid),false,.90)
				candidate.save_webp(out.path_join("%s-full-v9.webp"%pid),false,.90)
			profiles.append({"id":pid,"state":state,"level":m.stage.DEFINITION.level_id,
				"world_position":[e.position.x,e.position.y],"crop":[crop.position.x,crop.position.y,crop.size.x,crop.size.y],
				"visible":e.is_visible_in_tree(),"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)})
	paused = false
	m.set_process(true)

## Proyectar el mismo mesh/material (incluidas las deformaciones) sobre
## viewport transparente con exactamente el encuadre del recorte.
func _mask(e: Node2D, vis: CanvasItem, ratio: Vector2, crop: Rect2i) -> Image:
	var viewport := SubViewport.new()
	viewport.size = crop.size
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(viewport)
	var pixel_transform := Transform2D(Vector2(ratio.x,0),Vector2(0,ratio.y),-Vector2(crop.position))
	if e is BiomeEnemy:
		var mesh := MeshInstance2D.new()
		mesh.mesh = vis._mesh.mesh
		mesh.texture = vis._mesh.texture
		mesh.material = vis._mesh.material
		mesh.transform = pixel_transform * vis._mesh.get_global_transform_with_canvas()
		viewport.add_child(mesh)
	else:
		var node := Node2D.new()
		node.transform = pixel_transform * vis.get_global_transform_with_canvas()
		node.material = vis.material
		node.draw.connect(func():
			var face := -1.0 if e.direction.x < 0.0 else 1.0
			var pitch := atan2(e.direction.y,absf(e.direction.x))*face if e.kind != "jelly" else 0.0
			node.draw_set_transform(Vector2.ZERO,pitch,Vector2(face,1.0))
			HUNTER.ART.paint(node, e.kind, e.state, e.clock, minf(1.0,e.elapsed/e.duration))
			node.draw_set_transform(Vector2.ZERO))
		viewport.add_child(node)
	await process_frame
	await RenderingServer.frame_post_draw
	var picture := viewport.get_texture().get_image()
	viewport.queue_free()
	return picture
