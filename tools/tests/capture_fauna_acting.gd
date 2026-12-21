extends SceneTree
## Veinte muestras a intervalos de 1/12 s. En cada columna, las cinco
## especies de un mundo. Se aíslan los gestos de los desplazamientos físicos.
const OUTPUT := "res://builds/fauna-actuacion"
var actors: Array[EnemyVisual] = []


func _initialize() -> void:
	_run.call_deferred()


func _label(words: String, x: int, y: int, width: int, size: int) -> void:
	var label := Label.new()
	label.position = Vector2(x, y)
	label.size.x = width
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.text = words
	root.add_child(label)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	RenderingServer.set_default_clear_color(Color("182838"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	for world in range(1, 9):
		var x := 160 * (world - 1)
		_label("Mundo %d" % world, x, 12, 160, 20)
		var y := 128
		for species in BiomeFauna.roster(world):
			var rig := BiomeEnemy.new()
			rig.design = species
			rig.kind = species.id
			var actor := EnemyVisual.new()
			actor.configure(species.id, species.texture, rig._visual_spec())
			actor.action_tag = species.attack
			rig.free()
			var holder := Node2D.new()
			holder.position = Vector2(x + 80, y)
			root.add_child(holder)
			holder.add_child(actor)
			actor.scale = Vector2.ONE * ((float(species.height) + 8.0) / actor.texture.get_height())
			actors.append(actor)
			_label(species.name, x, y + 6, 160, 17)
			y += 131
	var before: Image
	for frame in 20:
		var tell := frame >= 4 and frame < 12
		var strike := frame >= 12 and frame < 16
		for actor in actors:
			actor.action_tell = smoothstep(3, 11, frame) if tell else 0.0
			actor.action_strike = 1.0 - smoothstep(12, 16, frame) if strike else 0.0
			for i in 5:
				actor.advance(1.0 / 60.0, 0.0 if tell else 85.0, not actor.profile.flying, tell or strike, tell)
			actor.position = Vector2.ZERO
			actor.rotation = 0.0
			actor._mesh.scale = Vector2.ONE
		await process_frame
		if DisplayServer.get_name() == "headless":
			continue
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		if picture == null or picture.save_png(OUTPUT.path_join("fauna_%02d.png" % frame)) != OK:
			push_error("No se pudo guardar la secuencia de fauna")
			quit(1)
			return
		if frame == 0:
			before = picture
		if frame == 10:
			for actor in actors:
				var p := Vector2i(actor.get_parent().position)
				var changed := 0
				for y in range(p.y - 78, p.y):
					for x in range(p.x - 68, p.x + 68):
						if before.get_pixel(x, y) != picture.get_pixel(x, y):
							changed += 1
				if changed < 120:
					push_error("Gesto imperceptible en %s" % actor.texture.atlas.resource_path)
					quit(1)
					return
	print("FAUNA · ", actors.size(), " especies · ", DisplayServer.get_name())
	quit()
