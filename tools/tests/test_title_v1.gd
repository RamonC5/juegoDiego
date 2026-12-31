extends SceneTree
## Contrato de la portada real: medidas, acciones y estados, no un mockup.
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
		check(title.page==&"intro" and title._cover.visible and not title.intro.is_processing() and not title.world_map.visible,
			label+"portada estática desde entrada; no ejecuta avance oculto")
		check(title._hero_title.visible and title._hero_title.accessibility_name=="Super Diego y los faroles de Tuti" and title.play_button.has_focus(),label+"marca accesible y foco en Jugar")
		var items:Array[Control]=[title._eyebrow,title._hero_title,title._subtitle,title.play_button,title._replay_button,title.motion_button]
		for item in items:
			check(title._safe.encloses(item.get_global_rect()),label+str(item.name)+" dentro del área segura")
		var clear:=true
		for i in items.size():
			for j in range(i+1,items.size()):
				clear=clear and not items[i].get_global_rect().intersects(items[j].get_global_rect())
		check(clear,label+"logo, textos y controles sin solaparse")
		var buttons:Array[Button]=[title.play_button,title._replay_button,title.motion_button]
		for i in buttons.size():
			var b:=buttons[i]
			check(b.get_node_or_null(b.focus_next)==buttons[(i+1)%buttons.size()] and b.get_node_or_null(b.focus_previous)==buttons[posmod(i-1,buttons.size())],label+str(b.name)+" ciclo de foco teclado/mando")
		for b in buttons:
			check(b.size.y>=48.0 and b.visible and not b.disabled and not b.accessibility_name.is_empty(),label+str(b.name)+" accionable ≥48 px")
			var font:Font = b.get_theme_font("font")
			var required:=font.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size")).x
			var icon_width:=float(b.get_theme_constant("icon_max_width")) if b.icon!=null else 0.0
			check(required+icon_width+24.0<=b.size.x,label+str(b.name)+" texto e icono caben")
		var art:Rect2=title._cover.hero_rect
		check(title._safe.encloses(art) and art.position.x>title.play_button.get_global_rect().end.x-5.0,label+"Diego entero separado de la interacción")
		check(is_equal_approx(art.size.x/art.size.y,468.0/1150.0),label+"proporción del retrato original sin estirar")
		var boxes:Array[Rect2]=[]
		for b in buttons:boxes.append(b.get_global_rect())
		title._process(12.1)
		check(title._showcase and not title._cover.visible and title.intro.is_processing(),label+"el avance decorativo aparece después del reposo")
		var unchanged:=true
		for i in buttons.size():unchanged=unchanged and boxes[i]==buttons[i].get_global_rect()
		check(unchanged,label+"avance no mueve ni bloquea acciones")
		title._process(32.1)
		check(not title._showcase and title._cover.visible and not title.intro.is_processing(),label+"retorno al héroe tras un ciclo")
		# La reducción se activa con toque real y se guarda por el servicio actual.
		title._process(12.1)
		await tap(title.motion_button)
		check(title.settings.menu_reduced_motion and title._cover.visible and not title.intro.is_processing(),label+"toque reduce movimiento y cancela el avance")
		var clock:float=title._cover_clock
		title._process(60.0)
		check(title._cover_clock==clock and title._cover.visible,label+"modo reducido mantiene portada, sin bucle")
		var prefs:=ControlSettings.new()
		root.add_child(prefs)
		check(prefs.menu_reduced_motion,label+"preferencia guardada")
		prefs.queue_free()
		await tap(title.play_button)
		check(title.page==&"map" and title.world_map.visible and not title._cover.visible and title._film==null,label+"toque Jugar abre mapa sin reproducir película")
		check(title.world_map.world_buttons.size()==8 and title.world_map._unlocked.count(true)==8,label+"ocho mundos intactos")
		title.show_intro()
		check(title._cover.visible and title.play_button.has_focus(),label+"retorno a portada con foco")
		title.queue_free()
		await frames(4)
	print("PORTADA V1: ",checks," comprobaciones, ",failures," fallos")
	quit(int(failures>0))
