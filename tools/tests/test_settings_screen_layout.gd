extends SceneTree
const SCREEN := preload("res://game/ui/menus/settings_screen.gd")
var checks:=0
var failures:=0
var capture_dir: String
func _initialize():run.call_deferred()
func check(ok:bool,info:String):
	checks+=1
	if not ok:failures+=1;push_error(info)
func frames(n:=3):
	for i in n:await process_frame
func capture(name:String):
	if capture_dir.is_empty() or DisplayServer.get_name()=="headless":return
	await create_timer(.18,true).timeout
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_webp(capture_dir.path_join(name+".webp"),true,0.92)==OK,name+" captura")
func audit(screen:Control,label:String):
	var safe:Rect2=screen._safe
	var visible_controls:Array[Control]=[]
	var buttons:Array[Control]=[]
	for n in screen.find_children("*","Control",true,false):
		if not n.is_visible_in_tree():continue
		if n is ScrollContainer:check(false,label+" scroll")
		if n is Button or n is HSlider:
			buttons.append(n)
			check(safe.grow(.5).encloses(n.get_global_rect()) and n.size.x>=47.9 and n.size.y>=47.9,label+" objetivo "+str(n.name)+" "+str(n.get_global_rect()))
		elif n is Label and not n.text.is_empty():
			check(safe.grow(.5).encloses(n.get_global_rect()),label+" texto "+n.text+" "+str(n.get_global_rect()))
			var f: Font=n.get_theme_font("font");var fs: int=n.get_theme_font_size("font_size")
			if n.autowrap_mode==TextServer.AUTOWRAP_OFF:
				for line in n.text.split("\n"):
					check(f.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x<=n.size.x+1,label+" texto recortado: "+line)
			else:check(n.get_minimum_size().y<=n.size.y+.5,label+" texto vertical "+n.text)
	for i in buttons.size():
		for j in range(i+1,buttons.size()):
			check(not buttons[i].get_global_rect().grow(-.1).intersects(buttons[j].get_global_rect().grow(-.1)),label+" solape "+str(buttons[i].name)+" "+str(buttons[j].name))
func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capturas="):capture_dir=arg.trim_prefix("--capturas=");DirAccess.make_dir_recursive_absolute(capture_dir)
	var settings:=ControlSettings.new();settings.storage_path="user://settings-layout.cfg";root.add_child(settings)
	var screen:=SCREEN.new();screen.settings=settings;root.add_child(screen)
	for dim in [Vector2i(1280,720),Vector2i(1600,720),Vector2i(1920,1080),Vector2i(1024,768),Vector2i(640,360),Vector2i(800,360),Vector2i(1200,540)]:
		root.size=dim;root.content_scale_size=dim;await frames()
		for inset in [false,true] if dim in [Vector2i(1280,720),Vector2i(640,360)] else [false]:
			screen.safe_override=Rect2(Vector2(15,12),Vector2(dim)-Vector2(35,26)) if inset else Rect2()
			screen.open();await frames()
			for tab in 5:
				screen.select_tab(tab);await frames()
				for pg in screen._page_count():
					screen._select_page(pg);await frames()
					var label:="%dx%d-%s-%d-%d"%[dim.x,dim.y,"inset" if inset else "normal",tab,pg]
					audit(screen,label)
					if not inset and dim in [Vector2i(1280,720),Vector2i(640,360),Vector2i(1024,768),Vector2i(1600,720)]:await capture(label)
			screen.close();await frames()
	print("SETTINGS LAYOUT ",checks," checks ",failures," failures")
	quit(int(failures>0))
