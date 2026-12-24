extends SceneTree
const SCREEN := preload("res://game/ui/menus/settings_screen.gd")
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,info:String):
	checks+=1
	if not ok:failures+=1;push_error(info)
func frames(n:=3):
	for i in n:await process_frame
func run():
	root.size=Vector2i(1280,720);root.content_scale_size=root.size
	var path:="user://settings-persistence.cfg"
	var config:=ConfigFile.new()
	config.set_value("controls","button_scale",1.3);config.set_value("controls","classic_touch",false)
	config.set_value("controls","touch_layout_revision",0);config.set_value("unknown","keep","conservar")
	config.set_value("audio","music_volume",0.35);config.set_value("keys","jump",[KEY_J]);config.save(path)
	var settings:=ControlSettings.new();settings.storage_path=path;root.add_child(settings)
	check(is_equal_approx(settings.gesture_scale,1.3) and settings.classic_touch and settings.music_volume==.35,"migración de perfil antiguo y música")
	var screen:=SCREEN.new();screen.settings=settings;root.add_child(screen);screen.open();await frames()
	for i in 3:
		screen._modes[i].pressed.emit();check(settings.classic_touch==(i!=1) and (i==1 or settings.legacy_touch_zones==(i==2)),"modo "+str(i))
	screen._switches["left_handed"].pressed.emit();check(settings.left_handed,"mano cambiada")
	if screen._switches.has("show_touch"):
		screen._switches["show_touch"].pressed.emit();check(not settings.show_touch,"visibilidad en escritorio")
	screen._sliders["gesture_scale"].value=80;check(is_equal_approx(settings.gesture_scale,.8),"tamaño mínimo")
	screen._sliders["gesture_scale"].value=140;check(is_equal_approx(settings.gesture_scale,1.4),"tamaño máximo")
	screen.select_tab(1);screen._switches["automatic_run"].pressed.emit();screen._switches["full_jump"].pressed.emit();check(not settings.automatic_run and settings.full_jump,"preferencias de juego")
	screen.select_tab(2)
	for value in [0,5,60,100]:
		screen._sliders["music_volume"].value=value;check(is_equal_approx(settings.music_volume,value/100.0),"volumen "+str(value))
	var mute:=screen.find_child("Mute",true,false) as Button;mute.pressed.emit();check(settings.music_volume==0,"silencio")
	mute.pressed.emit();check(settings.music_volume==1,"restaurar volumen")
	screen.select_tab(3);screen._switches["menu_reduced_motion"].pressed.emit();check(settings.menu_reduced_motion,"movimiento reducido")
	screen.select_tab(4)
	var joy_before:=InputMap.action_get_events(&"jump").filter(func(e):return e is InputEventJoypadButton or e is InputEventJoypadMotion).size()
	check(not settings.rebind(&"jump",KEY_A) and settings.key_label(&"jump")=="J","conflicto no modifica teclas")
	for index in ControlSettings.ACTIONS.size():
		var action:=ControlSettings.ACTIONS[index]
		check(settings.rebind(action,KEY_F1+index),"reasignar "+String(action))
	var verify:=ControlSettings.new();verify.storage_path=path;root.add_child(verify)
	check(verify.left_handed and (DisplayServer.is_touchscreen_available() or not verify.show_touch) and verify.classic_touch and verify.legacy_touch_zones and verify.menu_reduced_motion and verify.full_jump and not verify.automatic_run and verify.music_volume==1 and is_equal_approx(verify.gesture_scale,1.4),"reabrir perfil conserva todos los valores")
	config=ConfigFile.new();config.load(path);check(config.get_value("unknown","keep")=="conservar","clave desconocida preservada")
	verify.reset_keys();check(verify.key_label(&"jump").contains("Space") and verify.left_handed and verify.music_volume==1,"restaurar teclas de proyecto, no ajustes")
	check(InputMap.action_get_events(&"jump").filter(func(e):return e is InputEventJoypadButton or e is InputEventJoypadMotion).size()==joy_before,"mando intacto")
	settings.storage_path="user://missing-dir/controls.cfg"
	var err:=settings.save();check(err!=OK and settings.last_save_error!=OK and screen._status.visible and screen._status.text.contains("Reintentar"),"error de escritura no indica guardado")
	settings.storage_path=path;screen._status.pressed.emit();check(settings.last_save_error==OK and not screen._status.visible,"reintento correcto")
	screen.close();await frames()
	print("SETTINGS PERSISTENCE ",checks," checks ",failures," failures")
	quit(int(failures>0))
