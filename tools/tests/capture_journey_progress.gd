extends SceneTree
## Captura comparativa de interfaz a idéntico punto de autoría. No simula
## haber jugado el trayecto. Desactiva solo overlays ajenos durante la foto.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var failures := 0
var count := 0

func _initialize() -> void:
	_run.call_deferred()

func _tick(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame
		await RenderingServer.frame_post_draw

func _run() -> void:
	var out := OS.get_environment("JOURNEY_CAPTURE_DIR")
	if out.is_empty() or DisplayServer.get_name() == "headless":
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out)
	var compact := OS.get_environment("JOURNEY_CAPTURE_COMPACT") == "1"
	root.size = Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size = root.size
	AudioServer.set_bus_mute(0,true)
	if compact:
		var mono := CanvasLayer.new()
		mono.layer = 200
		root.add_child(mono)
		var overlay := ColorRect.new()
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mono.add_child(overlay)
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var material := ShaderMaterial.new()
		var shader := Shader.new()
		shader.code = "shader_type canvas_item; render_mode unshaded; uniform sampler2D screen_texture : hint_screen_texture, filter_nearest; void fragment(){vec3 c=texture(screen_texture,SCREEN_UV).rgb; float l=dot(c,vec3(0.299,0.587,0.114)); COLOR=vec4(vec3(l),1.0);}"
		material.shader = shader
		overlay.material = material
	var scratch := "user://journey-capture-%d" % OS.get_process_id()
	var profile := CollectionProgress.new(scratch)
	var only := OS.get_environment("JOURNEY_CAPTURE_ONLY")
	for w in range(1,9):
		for n in range(1,4):
			var id := "world_%02d_level_%02d" % [w,n]
			if not only.is_empty() and not id.begins_with(only):
				continue
			var scene: Node2D = (load(ForestAdventureCatalog.scene_for(id,LevelProgress.new(scratch+".p"))) as PackedScene).instantiate()
			scene.collection_progress = profile
			root.add_child(scene)
			current_scene = scene
			var hero: DiegoPlayer = scene.player
			var stage: ForestStage = scene.stage
			scene.settings.classic_touch = true
			scene.settings.legacy_touch_zones = false
			scene.settings.left_handed = compact
			scene.settings.show_touch = true
			scene.settings.menu_reduced_motion = compact
			scene._apply_settings()
			scene.touch.refresh()
			for e: ForestEnemy in stage.enemies:
				e.set_physics_process(false)
			var story := stage.get_node_or_null("TutiStoryTrail")
			if is_instance_valid(story):
				story.set_physics_process(false)
				story._banner.panel.hide()
				story._banner.dismiss_skip()
			scene._reward_toast.hide()
			scene._toast_seconds = 0.0
			hero.set_physics_process(false)
			var p := stage.checkpoint_positions()[0]
			hero.global_position = p - Vector2(70,0)
			hero.velocity = Vector2.ZERO
			scene._camera_look_reset = true
			await _tick(15)
			var frame := root.get_texture().get_image()
			var path := out.path_join(id+".webp")
			if frame == null or frame.save_webp(path,true,0.86) != OK:
				failures += 1
			else:
				count += 1
			print("JOURNEY_CAPTURE ",id," ",hero.position," camera=", scene._camera.get_screen_center_position()," viewport=",root.size)
			await AUDIO.retire_scene(self,scene)
	print("JOURNEY CAPTURES ", count, " fallos=",failures)
	quit(int(failures > 0))
