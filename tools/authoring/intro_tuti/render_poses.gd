extends SceneTree
# Rasterise the actual swim/glider rig with alpha for render_intro.py.
const RIG := preload("res://game/features/player/swim_rig.gd")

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
	quit()
