extends SceneTree
const CLEAN:=preload("res://tools/tests/audio_cleanup.gd")
var checks:=0
var failures:=0
var capture_dir: String
func _initialize():run.call_deferred()
func check(ok:bool,info:String):
	checks+=1
	if not ok:failures+=1;push_error(info)
func frames(n:=3):
	for i in n:await physics_frame;await process_frame
func tap(button:Button):
	for down in [true,false]:
		var event:=InputEventScreenTouch.new();event.index=0;event.position=button.get_global_rect().get_center();event.pressed=down
		Input.parse_input_event(event);await frames(1)
	await frames(2)
func escape():
	var event:=InputEventKey.new();event.keycode=KEY_ESCAPE;event.physical_keycode=KEY_ESCAPE;event.pressed=true
	Input.parse_input_event(event);await frames(1);event.pressed=false;Input.parse_input_event(event);await frames()
func capture(name:String):
	if capture_dir.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_webp(capture_dir.path_join(name+".webp"),true,0.92)==OK,name+" captura")
func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capturas="):capture_dir=arg.trim_prefix("--capturas=");DirAccess.make_dir_recursive_absolute(capture_dir)
	root.size=Vector2i(640,360);root.content_scale_size=root.size
	var title = load("res://game/boot/entrance.tscn").instantiate();root.add_child(title);current_scene=title;await frames()
	title.settings.storage_path="user://navigation-settings.cfg"
	await tap(title._settings_button)
	var screen=title._settings_panel
	check(screen.visible and not title.play_button.visible and not title._cover.is_processing() and screen.tabs[0].has_focus(),"portada abre controles y suspende")
	await tap(screen.tabs[3]);await tap(screen._switches["menu_reduced_motion"])
	check(title.settings.menu_reduced_motion and screen.visible and not title._replay_button.visible,"movimiento reducido conserva el modal")
	await tap(screen.tabs[4]);await tap(screen._key_buttons[&"move_left"])
	check(screen._modal_kind==&"key","captura de teclado dedicada")
	await escape();check(screen.visible and screen._modal_kind.is_empty() and screen._key_buttons[&"move_left"].has_focus(),"escape cancela solo captura y devuelve foco")
	await escape();check(not screen.visible and title._settings_button.has_focus() and title.play_button.visible,"escape vuelve a portada")
	await tap(title.play_button);check(title.page==&"map","Jugar abre mapa tras ajustes")
	title.queue_free();await frames()
	var scratch:="user://settings-navigation-%d"%Time.get_ticks_usec()
	var progress:=LevelProgress.new(scratch)
	var visuals_only: bool="--solo-visual" in OS.get_cmdline_user_args()
	for world in range(1,2 if visuals_only else 9):
		for phase in range(1,2 if visuals_only else 5):
			var id:="world_%02d_level_%02d"%[world,phase] if phase<4 else "world_%02d_boss"%world
			var game=(load(ForestAdventureCatalog.scene_for(id,progress)) as PackedScene).instantiate()
			game.collection_progress=CollectionProgress.new(scratch+".collection")
			root.add_child(game);current_scene=game;await frames(3)
			game.settings.storage_path=scratch+".cfg"
			await tap(game.touch.excluded_controls[0])
			check(paused and game._menu.visible and game._settings_action.is_visible_in_tree() and root.get_visible_rect().encloses(game._panel.get_global_rect()),id+" pausa compacta íntegra")
			var buttons:Array=[]
			for b in game._actions.get_children():
				if b.is_visible_in_tree():buttons.append(b);check(root.get_visible_rect().encloses(b.get_global_rect()) and b.size.y>=48,id+" acción visible "+b.text)
			check(buttons.size()<=6 and game._menu.find_children("*","ScrollContainer",true,false).is_empty(),id+" máximo seis acciones sin scroll")
			if world==1 and phase==1:await capture("despues-pausa-640")
			var before:Vector2=game.player.position
			await tap(game._settings_action)
			check(paused and not game._menu.visible and game._settings_screen.visible and not game.player.controls.enabled,id+" ajustes desde pausa")
			check(game._settings_screen.category==0 and game._settings_screen.tabs[0].has_focus(),id+" categoría inicial")
			await tap(game._settings_screen.tabs[2])
			check(game._settings_screen.category==2 and game.player.position==before,id+" pestaña no mueve a Diego")
			await tap(game._settings_screen.back_button)
			check(paused and game._menu.visible and not game._settings_screen.visible and game._settings_action.has_focus(),id+" vuelve a pausa y foco")
			await tap(game._details_action)
			check(paused and game._details_layer.visible and game._detail_pages.size()>0 and game._details_layer.find_children("*","ScrollContainer",true,false).is_empty(),id+" información paginada")
			await tap(game._detail_back)
			check(paused and game._menu.visible and not game._details_layer.visible,id+" información vuelve a pausa")
			await tap(game._resume_button)
			check(not paused and not game._menu.visible and game.player.controls.enabled,id+" reanuda intento intacto")
			if world==1 and phase==1:
				game.player.dead=true
				game._open_menu("¡Otra oportunidad!",true);await frames()
				check(game._resume_button.text=="Volver al farol" and paused,"derrota conserva retorno al farol")
				await capture("despues-derrota-640")
				await tap(game._settings_action);await tap(game._settings_screen.back_button)
				check(paused and game.player.dead,"ajustes no reaniman al personaje")
				await tap(game._resume_button);check(not paused and not game.player.dead,"farol reanuda intento")
				game.stage.completed=true
				game._next_level_button.show()
				game._open_menu("¡Aventura completada!",false);await frames()
				check(paused and not game._resume_button.visible and game._next_level_button.is_visible_in_tree() and root.get_visible_rect().encloses(game._next_level_button.get_global_rect()),"victoria conserva siguiente acción")
				await capture("despues-victoria-640")
				await tap(game._settings_action);await tap(game._settings_screen.back_button)
				check(paused and game.stage.completed and not game._resume_button.visible,"ajustes no alteran victoria")
				game.stage.completed=false;game._next_level_button.hide();game._resume()
				root.size=Vector2i(1280,720);root.content_scale_size=root.size;await frames()
				game._open_menu("Pausa");await frames();await capture("despues-pausa-1280");game._resume()
				root.size=Vector2i(640,360);root.content_scale_size=root.size;await frames()
			await CLEAN.retire_scene(self,game)
	await CLEAN.flush(self)
	print("SETTINGS NAVIGATION ",checks," checks ",failures," failures")
	quit(int(failures>0))
