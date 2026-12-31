extends SceneTree
## Captura de la entrada real del guardián, con foco, tres retos y salida.
var size_to_test := Vector2i(1280,720)
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var user := OS.get_cmdline_user_args()
	if "--compact" in user: size_to_test = Vector2i(640,360)
	root.size = size_to_test
	root.content_scale_size = size_to_test
	var menu = load("res://game/boot/forest_adventures.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	for i in 6: await process_frame
	menu.level_buttons[3].pressed.emit()
	for i in 6: await process_frame
	var focus := root.gui_get_focus_owner()
	if not is_instance_valid(focus) or focus.name != "GuardianTier1":
		failures += 1
	var area := Rect2(Vector2.ZERO,Vector2(size_to_test))
	for i in 3:
		var b:Button = menu.find_child("GuardianTier%d" % (i+1),true,false)
		if not area.encloses(b.get_global_rect()) or b.size.y < 48:
			failures += 1
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var path := "res://docs/pruebas/jefes-infantiles-v2/selector-%d.webp" % size_to_test.x
		var err := root.get_texture().get_image().save_webp(path,false,0.88)
		if err != OK: failures += 1
	menu._close_guardian_picker()
	for i in 3: await process_frame
	if root.gui_get_focus_owner() != menu.level_buttons[-1]:
		failures += 1
	print("GUARDIAN SELECTOR ",size_to_test,": ",failures," failures")
	current_scene = null
	menu.queue_free()
	await process_frame
	quit(failures)
