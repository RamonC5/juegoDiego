extends SceneTree
## Verifica la página ilustrada REAL de la pausa por mundo. No simula ganar
## un jefe; la prueba de resultado es sonda visual de una etapa.
var checks := 0
var failures := 0
var capture_dir := ""
var only_size := 0
var only_world := 0

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="):
			capture_dir=arg.trim_prefix("--capture-dir=")
		if arg.begins_with("--size="):
			only_size=arg.trim_prefix("--size=").to_int()
		if arg.begins_with("--world="):
			only_world=arg.trim_prefix("--world=").to_int()
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func frames(n:=4) -> void:
	for i in n:
		await process_frame

func retire(scene:Node) -> void:
	await preload("res://tools/tests/audio_cleanup.gd").retire_scene(self,scene)

func verify_cards(scene: Node, count:int, tag:String) -> void:
	var panel: Control=scene._arsenal_info
	check(is_instance_valid(panel) and panel.is_visible_in_tree() and panel.cards.size()==count,tag+" fichas visibles")
	if not is_instance_valid(panel):return
	var viewport:=root.get_visible_rect()
	var card_rects: Array[Rect2]=[]
	for i in panel.cards.size():
		var card:Panel=panel.cards[i]
		var rect:=card.get_global_rect()
		card_rects.append(rect)
		check(viewport.grow(1).encloses(rect) and panel.get_global_rect().grow(1).encloses(rect),tag+" ficha entra")
		for btn:Button in [scene._detail_back,scene._detail_prev,scene._detail_next]:
			check(not rect.intersects(btn.get_global_rect()),tag+" no tapa "+btn.text)
		var icon:=card.get_node("Objeto") as TextureRect
		var title:=card.get_node("Nombre") as Label
		var status:=card.get_node("Estado") as Label
		for child:Control in [icon,title,status]:
			check(rect.grow(1).encloses(child.get_global_rect()),tag+" contenido dentro de tarjeta "+child.name+" card="+str(rect)+" child="+str(child.get_global_rect()))
		check(icon.texture!=null and icon.size.x>=24 and not title.text.is_empty() and not status.text.is_empty(),tag+" recurso y nombre reales")
		check(title.get_line_count()<=2 and status.get_line_count()<=2,tag+" texto completo en dos líneas")
	for i in card_rects.size():
		for j in range(i+1,card_rects.size()):
			check(not card_rects[i].intersects(card_rects[j]),tag+" fichas separadas")
	check(not scene._detail_page_label.visible and scene._detail_heading.text.contains("1 /"),tag+" página ilustrada no se mezcla con texto")
	scene._detail_next.pressed.emit()
	await frames()
	check(not panel.visible and scene._detail_page_label.visible and not scene._detail_page_label.text.is_empty(),tag+" guía textual sigue accesible")
	if scene.level_definition.level_id=="world_02_boss":
		var pages:=" ".join(scene._detail_pages).to_lower()
		check(pages.contains("noray") and pages.contains("perla") and not pages.contains("buce") and not pages.contains("brazada"),
			tag+" pausa del faro: pista terrestre y ningún objetivo de nado")
	scene._detail_prev.pressed.emit()
	await frames()
	check(panel.visible,tag+" vuelve a fichas")

func _run() -> void:
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	for dim:Vector2i in [Vector2i(640,360),Vector2i(1280,720)]:
		if only_size>0 and only_size!=dim.x:continue
		root.size=dim
		root.content_scale_size=dim
		await frames()
		for w in range(1,9):
			if only_world>0 and only_world!=w: continue
			var id:="world_%02d" % w
			var path:=ForestAdventureCatalog.scene_for(id+"_boss",LevelProgress.new())
			var scene=(load(path) as PackedScene).instantiate()
			root.add_child(scene)
			current_scene=scene
			await frames()
			scene._open_menu("Pausa",true)
			scene._details_action.pressed.emit()
			await frames()
			await verify_cards(scene,4,id+"/"+str(dim))
			if not capture_dir.is_empty() and DisplayServer.get_name()!="headless":
				await RenderingServer.frame_post_draw
				var img:=root.get_texture().get_image()
				check(img.save_webp(capture_dir.path_join("%s-pausa-%d.webp"%[id,dim.x]),true,0.82)==OK,"captura real")
			scene._detail_back.pressed.emit()
			await frames()
			check(scene._menu.visible and not scene._details_layer.visible,"vuelve a pausa")
			await retire(scene)
		# Sonda de aspecto de recompensa de etapa, no una victoria.
		if only_world==0 or only_world==3:
			var scene=(load("res://game/boot/campaign/world_03/level_01.tscn") as PackedScene).instantiate()
			root.add_child(scene)
			current_scene=scene
			await frames()
			scene.stage.completed=true
			scene._open_menu("Aventura completada",false)
			scene._details_action.pressed.emit()
			await frames()
			await verify_cards(scene,1,"Resultado Ruinas / "+str(dim))
			if not capture_dir.is_empty() and DisplayServer.get_name()!="headless":
				await RenderingServer.frame_post_draw
				check(root.get_texture().get_image().save_webp(capture_dir.path_join("ruinas-resultado-%d.webp"%dim.x),true,0.82)==OK,"captura resultado")
			await retire(scene)
	print("ARSENAL UI: %d comprobaciones, %d fallos."%[checks,failures])
	quit(1 if failures>0 else 0)
