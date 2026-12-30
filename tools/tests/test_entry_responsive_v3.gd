extends SceneTree
## Resolución lógica real — no se simula un teléfono con un lienzo 1280×720.
var checks := 0
var failures := 0
func _initialize(): _run.call_deferred()
func _frames(n:=5):
	for i in n: await process_frame
func check(ok:bool, label:String):
	checks += 1
	if not ok:
		failures += 1
		print("FALLO ",label)
func _run():
	for dim:Vector2i in [Vector2i(640,360), Vector2i(1280,720), Vector2i(1440,648), Vector2i(1024,768)]:
		root.content_scale_size = dim
		root.size = dim
		await _frames()
		var tag := str(dim)
		var title = load("res://game/boot/entrance.tscn").instantiate()
		root.add_child(title)
		current_scene = title
		title.show_map()
		await _frames()
		var visible := root.get_visible_rect()
		var controls:Array[Control] = [title.back_button,title.motion_button,title._title,title._prologue_button,title._status]
		if title._eyebrow.visible: controls.append(title._eyebrow)
		if title._map_final_button.visible: controls.append(title._map_final_button)
		for c in controls:
			check(visible.encloses(c.get_global_rect()),tag+" mapa dentro: "+c.name)
		for i in controls.size():
			for j in range(i+1,controls.size()):
				check(not controls[i].get_global_rect().intersects(controls[j].get_global_rect()),tag+" mapa controles no se pisan "+controls[i].name+"/"+controls[j].name)
		var map:AdventureWorldMap=title.world_map
		check(map.world_buttons.size()==8 and map._unlocked.count(true)==8,tag+" ocho destinos libres")
		for i in map.world_buttons.size():
			var box:=map.world_buttons[i].get_global_rect()
			var label:=map._world_labels[i]
			check(box.size.x>=48 and box.size.y>=48 and visible.encloses(box),tag+" mundo %d tacto 48"%i)
			check(box.encloses(label.get_global_rect()) and label.text.contains(WorldCatalog.WORLDS[i].name),tag+" mundo %d nombre completo en su tarjeta"%i)
			var label_width:=label.get_theme_default_font().get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x
			check(label_width<=label.size.x-3.0,tag+" mundo %d rótulo medido sin truncar"%i)
			check(not box.intersects(title._prologue_button.get_global_rect()) and not box.intersects(title._status.get_global_rect()),tag+" mundo %d fuera de las filas ajenas"%i)
			for j in range(i+1,map.world_buttons.size()):
				check(not box.intersects(map.world_buttons[j].get_global_rect()),tag+" mundos %d,%d no se pisan"%[i,j])
		# Perfil efímero completado: el final no tapa mapa, prólogo o estado.
		title.world_map.progress.levels["world_08_boss"]={"completed":true}
		title.show_map()
		await _frames()
		check(title._map_final_button.visible and visible.encloses(title._map_final_button.get_global_rect()),tag+" desenlace en su propia fila")
		check(not title._status.get_global_rect().intersects(title._map_final_button.get_global_rect()),tag+" desenlace no tapa estado")
		for b in map.world_buttons:
			check(not b.get_global_rect().intersects(title._map_final_button.get_global_rect()),tag+" desenlace no tapa isla")
		title.queue_free()
		await _frames()
		for world in range(1,9):
			var id:="world_%02d"%world
			var selector:=ForestAdventureMenu.new()
			selector.world_id=id
			selector.progress=LevelProgress.new("user://entry-responsive-"+str(world)+"-"+tag)
			# Perfil efímero con medalla/contrarreloj disponible, no se escribe.
			if world==1:
				selector.progress.levels[id+"_level_01"]={"completed":true}
			root.add_child(selector)
			current_scene=selector
			await _frames()
			check(selector.level_buttons.size()==4 and not selector.status.visible,tag+" "+id+" cuatro tarjetas")
			var grid:=selector._scroll.get_global_rect()
			check(visible.encloses(selector._panel.get_global_rect()) and visible.encloses(selector._back.get_global_rect()),tag+" "+id+" marco y retorno visibles")
			check(not selector._scroll.get_v_scroll_bar().visible,tag+" "+id+" sin desplazamiento obligatorio")
			if world==1:
				var clock_button:=selector._entries.find_child("Contrarreloj1",true,false) as Button
				check(is_instance_valid(clock_button) and clock_button.is_visible_in_tree() and grid.encloses(clock_button.get_global_rect()),tag+" contrarreloj accesible sin desplazamiento")
			for i in selector.level_buttons.size():
				var b:=selector.level_buttons[i]
				var box:=b.get_global_rect()
				var art:=b.get_node("ImagenFase") as Control
				check(box.size.x>=48 and box.size.y>=48 and grid.encloses(box) and visible.encloses(box),tag+" "+id+" fase %d totalmente pulsable"%i)
				check(box.encloses(art.get_global_rect()) and art.size.y>=36 and b.text==ForestAdventureCatalog.levels_for(id)[i].name and not b.disabled,tag+" "+id+" fase %d ilustración, nombre, acceso"%i)
				for j in range(i+1,selector.level_buttons.size()):
					check(not box.intersects(selector.level_buttons[j].get_global_rect()),tag+" "+id+" fases no solapadas")
			selector.queue_free()
			await _frames()
	print("ENTRADA RESPONSIVA V3: %d comprobaciones, %d fallos."%[checks,failures])
	quit(int(failures!=0))
