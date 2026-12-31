extends SceneTree
# Portada B: navegación real, continuidad, pausa modal y accesibilidad.
var checks:=0
var failures:=0
func _initialize()->void:
	_run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)
	else:
		print("OK ",label)
func frames(n:=3)->void:
	for i in n: await process_frame
func tap(button:Button)->void:
	for down in [true,false]:
		var event:=InputEventScreenTouch.new()
		event.index=0
		event.position=button.get_global_rect().get_center()
		event.pressed=down
		Input.parse_input_event(event)
		await frames(1)
	await frames()
func _run()->void:
	for dim:Vector2i in [Vector2i(1280,720),Vector2i(640,360),Vector2i(1440,648),Vector2i(1024,768)]:
		root.size=dim
		root.content_scale_size=dim
		var title:Control=load("res://game/boot/entrance.tscn").instantiate()
		root.add_child(title)
		current_scene=title
		title.settings.menu_reduced_motion=false
		title._apply_motion()
		await frames(5)
		var label:="%s: "%dim
		check(title.page==&"intro" and title._cover.visible and not title.intro.is_processing() and not title.world_map.visible,label+"escena continua sin nivel ni montaje rotatorio")
		check(title._hero_title.visible and title._hero_title.accessibility_name=="Super Diego y los faroles de Tuti" and title.play_button.has_focus(),label+"marca accesible y foco JUGAR")
		check(title.play_button.text=="JUGAR" and title._replay_button.text.is_empty() and title._settings_button.text.is_empty() and not title.motion_button.visible and not title._eyebrow.visible and not title._subtitle.visible and title._hero_title.subtitle_text == "y los faroles de Tuti" and title._hero_title.visible_subtitle_rect().has_area(),label+"marca, subtítulo y tres acciones; sin eslogan duplicado")
		var items:Array[Control]=[title._hero_title,title.play_button,title._replay_button,title._settings_button]
		for item in items:
			check(title._safe.encloses(item.get_global_rect()),label+str(item.name)+" dentro del área segura")
		var clear:=true
		for i in items.size():
			for j in range(i+1,items.size()):
				clear=clear and not items[i].get_global_rect().intersects(items[j].get_global_rect())
		check(clear,label+"controles sin solapar")
		var buttons:Array[Button]=[title._replay_button,title.play_button,title._settings_button]
		for i in buttons.size():
			var b:=buttons[i]
			check(b.size.y>=48.0 and b.size.x>=48.0 and b.visible and not b.disabled and not b.accessibility_name.is_empty(),label+str(b.name)+" accionable ≥48 px")
			check(b.get_node_or_null(b.focus_next)==buttons[(i+1)%buttons.size()],label+str(b.name)+" navegación de foco")
		var boxes:Array[Rect2]=[]
		for b in buttons: boxes.append(b.get_global_rect())
		var cover:Control=title._cover
		cover.clock=0.0
		cover._arrange()
		var frames_seen:Dictionary={}
		var valid_poses:=true
		var support:=true
		var title_clear:=true
		var previous:Vector2=cover.diego.position
		var continuity:=true
		# Muestrear un ciclo de 16 segundos a paso 1/60 sin carga de niveles.
		for tick in range(961):
			cover.clock=fposmod(tick/60.0,16.0)
			cover._arrange()
			frames_seen["%s:%d"%[cover.diego.animation,cover.diego.frame]]=true
			valid_poses=valid_poses and title._safe.encloses(cover.hero_rect) and title._safe.encloses(cover.ramon_rect) and title._safe.encloses(cover.tuti_rect)
			title_clear=title_clear and not cover.hero_rect.intersects(title._hero_title.get_global_rect().grow(-2.0))
			support=support and is_equal_approx(cover._base_ramon.y,cover._ground_y(cover._base_ramon.x)) and is_equal_approx(cover._base_hero.y,cover._ground_y(cover._base_hero.x))
			if tick>0: continuity=continuity and previous.distance_to(cover.diego.position)<4.0
			previous=cover.diego.position
		check(frames_seen.size()>=4,label+"salto, caída, aterrizaje y saludo reales")
		check(valid_poses,label+"personajes dentro de zona segura durante ciclo entero")
		cover.clock=0.45
		cover._arrange()
		check(cover.diego.animation==&"jump_up" and cover.hero_rect.size.y>cover.ramon_rect.size.y and cover.diego.position.y<cover._base_hero.y,label+"Diego es protagonista en salto, mayor que Ramón y separado del suelo")
		check(support and continuity,label+"contactos y movimiento continuo")
		check(title_clear,label+"Diego no tapa el logo aprobado durante todo el ciclo")
		var unchanged:=true
		for i in buttons.size(): unchanged=unchanged and boxes[i]==buttons[i].get_global_rect()
		check(unchanged and cover.visible and not title.intro.is_processing(),label+"controles inmóviles durante ciclo completo")
		await tap(title._settings_button)
		var settings_screen = title._settings_panel
		check(settings_screen.visible and settings_screen.tabs[0].has_focus() and not title.play_button.visible and not cover.is_processing(),label+"ajustes modal pausa portada")
		check(title._safe.encloses(settings_screen.tabs[0].get_global_rect()) and title._safe.encloses(settings_screen.back_button.get_global_rect()),label+"ajustes y retorno dentro del área segura")
		await tap(settings_screen.tabs[3])
		await tap(settings_screen._switches["menu_reduced_motion"])
		check(title.settings.menu_reduced_motion and cover.reduced_motion and not cover.is_processing(),label+"movimiento reducido desde modal")
		await tap(settings_screen.back_button)
		check(not title._settings_panel.visible and title._settings_button.has_focus() and cover.visible and not cover.is_processing(),label+"retorno al icono y escena estática")
		var clock:float=cover.clock
		await frames(20)
		check(cover.clock==clock,label+"preferencia impide animación")
		var prefs:=ControlSettings.new()
		root.add_child(prefs)
		check(prefs.menu_reduced_motion,label+"preferencia guardada")
		prefs.queue_free()
		await tap(title.play_button)
		check(title.page==&"map" and title.world_map.visible and not cover.visible and not cover.is_processing(),label+"JUGAR abre mapa y suspende portada")
		check(title.world_map.world_buttons.size()==8 and title.world_map._unlocked.count(true)==8,label+"ocho mundos intactos")
		title.show_intro()
		check(cover.visible and title.play_button.has_focus(),label+"retorno de mapa")
		title.queue_free()
		await frames(4)
	print("PORTADA V2: ",checks," comprobaciones, ",failures," fallos")
	quit(int(failures>0))
