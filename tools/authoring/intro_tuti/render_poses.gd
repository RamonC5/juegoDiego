extends SceneTree
# Export production meshes, alpha and deformed grip pixels; no hand-drawn doubles.
const RIG := preload("res://game/features/player/swim_rig.gd")

const GUARDIAN := preload("res://game/features/bosses/guardian_actor.gd")
const CAPTURE := preload("res://game/features/story/prologue_capture.gd")

func _initialize() -> void:
	render.call_deferred()

func render() -> void:
	var surface := SubViewport.new()
	surface.size = Vector2i(320,192)
	surface.transparent_bg = true
	surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(surface)
	var rig = RIG.new()
	surface.add_child(rig)
	rig.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	rig.scale = Vector2(1.3,1.3)
	for glider in [false, true]:
		for i in 36:
			var cycle := float(i) * TAU / 36.0
			rig.rotation = (1.51 if glider else 1.57) + sin(cycle * (1.0 if glider else 0.0)) * 0.075
			rig.position = Vector2(91,98)
			if glider:
				rig.show_paraglider_pose(cycle, 0.0, null)
			else:
				rig.show_pose(cycle, 1.0, false, null, 0.8)
			await RenderingServer.frame_post_draw
			var image := surface.get_texture().get_image()
			var name := ("glide" if glider else "swim") + "-%02d.png" % i
			image.save_png(OS.get_environment("SUPER_DIEGO_POSES").path_join(name))
			if glider:
				var p0: Vector2 = rig.to_global(rig.palm_positions[0])
				var p1: Vector2 = rig.to_global(rig.palm_positions[1])
				print("GRIP ", i, " ", p0.x, " ", p0.y, " ", p1.x, " ", p1.y)
	rig.hide()
	await _render_guards(surface)
	quit()


func _render_guards(surface: SubViewport) -> void:
	surface.size = Vector2i(256,256)
	for info: Dictionary in CAPTURE.ROSTER:
		var id: String = info.id
		if id not in ["nudor","calderon"]:
			continue # sólo estos dos tienen primeros planos en la película corta
		var art := GUARDIAN.new()
		surface.add_child(art)
		art.setup(id)
		# La cámara acompaña al rig, no se mueven sus pies en coordenadas
		# locales de forma artificial. Un cuadro conserva siempre la misma caja.
		art.scale = Vector2.ONE / art.sprite.scale.x * 0.94
		var foot := Vector2(128,244)
		art.position = foot
		surface.canvas_transform = Transform2D.IDENTITY
		art.perform("idle",1,0,false)
		await _save_guard(surface,art,info,0)
		var pace: Vector3 = art.rig.stride.PACES[id]
		var step := pace.x / 12.0
		var dt := (pace.x/pace.y)/12.0
		for i in 36:
			art.position.x += step
			surface.canvas_transform = Transform2D(0.0,foot-art.position)
			art.perform("idle",1,(i+1)*dt,false)
			if i>=24: await _save_guard(surface,art,info,1+i%12)
		if id=="calderon":
			art.perform("idle",1,0,false)
			for i in 12:
				var age := float(i)*0.12
				if age < .84: art.perform("warn",1,age,false,false,"strike",0.86)
				else: art.perform("attack",1,age-.84,false,false,"strike")
				await _save_guard(surface,art,info,13+i)
		art.hide()
		art.queue_free()
		await process_frame


func _save_guard(surface: SubViewport, art: GUARDIAN, info: Dictionary, frame: int) -> void:
	await RenderingServer.frame_post_draw
	var pic := surface.get_texture().get_image()
	var target := OS.get_environment("SUPER_DIEGO_POSES").path_join("%s-%02d.png" % [info.id,frame])
	if pic.is_empty() or pic.save_png(target)!=OK: push_error("No se pudo exportar "+target)
	var palm := surface.canvas_transform * CAPTURE.grip_global(art,info.grip)
	print("GUARD_GRIP %s %d %.4f %.4f" % [info.id,frame,palm.x,palm.y])
