extends "res://tools/tests/test_ruins_camera_controls.gd"
## La tarjeta introductoria/recompensa no debe interceptar el comienzo
## de un arrastre común en el centro de la mitad de movimiento.
## Se llama a presentación para hacer repetible el mismo aviso al llegar
## al nicho; no se desbloquea ropa ni se altera la colección/óptica.

const NOTICE := "Reúne 12 coleccionables para desbloquear tu primer pañuelo · Colección"
const MOVE_CONTACT := 71
const ACTION_CONTACT := 72

func _gesture_at(at: Vector2, move_contact: bool, label: String) -> void:
	var index := MOVE_CONTACT if move_contact else ACTION_CONTACT
	var original := hero.position
	_touch(index,at,true)
	await _ticks(1)
	var captured := pad._pointers.has(index)
	if move_contact:
		var end := at + Vector2(0.0,pad._jump_threshold * 1.65 + 12.0)
		_drag(index,end,at)
		await _ticks(5)
		var crouch := hero.controls.held(&"crouch") and hero.crouching
		_touch(index,end,false)
		_check(captured and crouch, label + ": el arrastre baja a Diego, no abre la tarjeta")
	else:
		_touch(index,at,false)
		_check(captured, label + ": el toque de Acción comienza en la zona jugable")
	await _ticks(3)
	_check(not paused and not game._collection_menu.visible and not game._menu.visible and hero.position.distance_to(original) < 12.0,
		label + ": sin salto ni apertura accidental de colección")
	if paused:
		game._resume()
	await _ticks(3)


const OUTSIDE := {
	1: [["arranque",Vector2(400,600)],["vigía",Vector2(17470,370)],["patio",Vector2(32908,600)]],
	2: [["arranque",Vector2(400,600)],["cantera",Vector2(17505,418)],["contrafuerte",Vector2(39945,600)]],
	3: [["arranque",Vector2(400,600)],["gradas",Vector2(23810,355)],["losa",Vector2(40080,440)]]
}


func _outside_six(scratch: String, progress: LevelProgress) -> void:
	root.size = Vector2i(640,360)
	root.content_scale_size = root.size
	for phase: int in [1,2,3]:
		for mode: String in ["normal","espejo"]:
			game = (load(ForestAdventureCatalog.scene_for("world_03_level_%02d" % phase,progress)) as PackedScene).instantiate()
			game.collection_progress = CollectionProgress.new(scratch+"-outside-%d-%s.collection" % [phase,mode])
			root.add_child(game)
			current_scene = game
			stage = game.stage
			hero = stage.player
			pad = game.touch
			game.settings.classic_touch = true
			game.settings.legacy_touch_zones = false
			game.settings.left_handed = mode == "espejo"
			game.settings.show_touch = true
			game._apply_settings()
			pad.refresh()
			hero.collision_mask = 1
			hero.foot_sensor.collision_mask = 0
			for enemy in stage.enemies:
				enemy.set_physics_process(false)
				enemy.collision_layer = 0
				enemy._contact.monitoring = false
			await _ticks(8)
			for case: Array in OUTSIDE[phase]:
				var point: Vector2 = case[1]
				_tag = "3-%d %s %s" % [phase,mode,case[0]]
				_take_capture = phase == 2 and mode == "normal" and case[0] == "cantera"
				await _place(point)
				_check(hero.is_on_floor() and absf(hero.position.y-point.y) < 6.0,
					"banco fuera de óptica sobre apoyo físico")
				for i in 420:
					if not game._story_notice_visible:
						break
					await _ticks(1)
				game._show_reward_toast(NOTICE,true)
				await _ticks(5)
				var card: Rect2 = game._reward_toast.get_global_rect()
				var move_at := pad._play_area.position + pad._play_area.size * Vector2(0.74 if mode == "espejo" else 0.26,0.48)
				var act_at := pad._play_area.position + pad._play_area.size * Vector2(0.26 if mode == "espejo" else 0.74,0.48)
				print("FUERA ÓPTICA ",_tag," ",card," puzzle=",game._ruins_puzzle_notice," pasivo=",game._ruins_toast_passive," visible=",game._reward_toast.visible)
				_check(game._reward_toast.visible and game._reward_toast.accessibility_name == NOTICE
					and game._ruins_toast_passive and not pad.excluded_controls.has(game._reward_toast),
					"aviso informativo completo también fuera de la cámara")
				_check(not card.has_point(move_at) and not card.has_point(act_at),"ambos pulgares libres")
				await _capture("cantera-aviso-fuera")
				await _gesture_at(move_at,true,"gesto fuera de óptica")
				await _gesture_at(act_at,false,"Acción fuera de óptica")
				var over: Vector2 = game._reward_toast.get_global_rect().get_center()
				await _gesture_at(over,pad._is_classic_movement_side(over),"gesto que empieza en el aviso exterior")
			# Resizing the actual view (not modifying touch settings) restores
			# the historical, clickable notice and full visual text.
			root.size = Vector2i(1200,540)
			root.content_scale_size = root.size
			await _ticks(9)
			game._show_reward_toast(NOTICE,true)
			await _ticks(4)
			_check(not game._ruins_toast_passive and pad.excluded_controls.has(game._reward_toast)
				and game._reward_toast.mouse_filter != Control.MOUSE_FILTER_IGNORE and game._reward_toast.accessibility_live == AccessibilityServer.LIVE_OFF
				and game._reward_toast.text == NOTICE,
				"al ampliar vuelve la tarjeta original interactiva")
			var tap: Vector2 = game._reward_toast.get_global_rect().get_center()
			_touch(75,tap,true)
			await _ticks(1)
			_touch(75,tap,false)
			await _ticks(5)
			_check(paused and game._collection_menu.visible,"toque intencionado de tarjeta ampliada abre Colección")
			if paused:
				game._resume()
			_stop_input()
			game.process_mode = Node.PROCESS_MODE_DISABLED
			_stop_positional_audio(game)
			await CLEANUP.flush(self)
			current_scene = null
			game.queue_free()
			await physics_frame
			await physics_frame
			root.size = Vector2i(640,360)
			root.content_scale_size = root.size
	for phase in [1,2,3]:
		for mode in ["normal","espejo"]:
			for suffix in [".collection",".collection.bak",".collection.tmp"]:
				var path: String = scratch+"-outside-%d-%s" % [phase,mode] + suffix
				if FileAccess.file_exists(path):
					DirAccess.remove_absolute(path)


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capturas="):
			_captures = arg.trim_prefix("--capturas=")
	if not _captures.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_captures))
	var scratch := "user://ruins-v2-notices-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	var orphan_start := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var only_size := int(OS.get_environment("RUINS_NOTICE_HEIGHT"))
	var only_outside := OS.get_environment("RUINS_NOTICE_OUTSIDE_ONLY") == "1"
	for size in [Vector2i(640,360),Vector2i(1200,540)]:
		if only_outside or (only_size > 0 and size.y != only_size):
			continue
		root.size = size
		root.content_scale_size = size
		for mode in ["normal","espejo"]:
			_tag = "%dx%d %s" % [size.x,size.y,mode]
			_take_capture = mode == "normal"
			game = (load(ForestAdventureCatalog.scene_for("world_03_level_02",progress)) as PackedScene).instantiate()
			game.collection_progress = CollectionProgress.new(scratch + "-%d-%s.collection" % [size.y,mode])
			root.add_child(game)
			current_scene = game
			stage = game.stage
			hero = stage.player
			pad = game.touch
			game.settings.classic_touch = true
			game.settings.legacy_touch_zones = false
			game.settings.left_handed = mode == "espejo"
			game.settings.show_touch = true
			game.settings.full_jump = true
			game._apply_settings()
			pad.refresh()
			hero.collision_mask = 1
			hero.foot_sensor.collision_mask = 0
			for e in stage.enemies:
				e.set_physics_process(false)
				e.collision_layer = 0
				e._contact.monitoring = false
			await _ticks(8)
			var room: Node2D = stage.get_meta(&"ruins_sand_decision")
			await _place(_world(room,Vector2(-32,600)))
			var niche: Rect2 = room.get("niche_rect")
			var bank := _world(room,Vector2(niche.get_center().x,niche.position.y))
			_check(await _land_on(bank,34.0) and await _walk(bank.x),"nicho real")
			for i in 200:
				if not game._story_notice_visible:
					break
				await _ticks(1)
			game._show_reward_toast(NOTICE,true)
			await _ticks(4)
			var toast: Rect2 = game._reward_toast.get_global_rect()
			var move_at := pad._play_area.position + pad._play_area.size * Vector2(0.74 if mode == "espejo" else 0.26,0.48)
			var act_at := pad._play_area.position + pad._play_area.size * Vector2(0.26 if mode == "espejo" else 0.74,0.48)
			print("AVISO ",_tag," ",toast," inicio movimiento=",move_at," acción=",act_at," texto=",game._reward_toast.text)
			_check(game._reward_toast.visible and game._reward_toast.accessibility_name == NOTICE and toast.size.y >= 48.0,
				"el aviso de colección completo sigue accesible")
			_check(not toast.has_point(move_at) and not toast.has_point(act_at),
				"el aviso deja libres ambos comienzos comunes del gesto")
			await _capture("3-2-aviso-gesto")
			await _gesture_at(move_at,true,"gesto con aviso")
			await _gesture_at(act_at,false,"Acción con aviso")
			if size.y == 360:
				var over: Vector2 = game._reward_toast.get_global_rect().get_center()
				_check(game._ruins_toast_passive and not pad.excluded_controls.has(game._reward_toast)
					and game._reward_toast.mouse_filter == Control.MOUSE_FILTER_IGNORE
					and game._reward_toast.accessibility_live == AccessibilityServer.LIVE_POLITE,
					"aviso informativo en sala compacta; no se excluye zona jugable")
				await _gesture_at(over,pad._is_classic_movement_side(over),"gesto que empieza sobre el aviso")
			game._on_reward_unlocked("fern_vest")
			var outfit: Dictionary = CollectionRewards.outfit("fern_vest")
			# Si la introducción/recompensa anterior aún tiene reloj,
			# esperar la cola normal; nunca forzar el texto desde el test.
			for i in 470:
				if game._reward_toast.visible and game._reward_toast.accessibility_name.contains(str(outfit.name)):
					break
				await _ticks(1)
			var full: String = game._reward_toast.accessibility_name
			print("PREMIO ",_tag," ",full," / ",game._reward_toast.text," cola=",game._reward_queue.size()," visible=",game._reward_toast.visible)
			var actual: Rect2 = game._reward_toast.get_global_rect()
			_check(game._reward_toast.visible and full.contains(str(outfit.name)) and game._reward_toast.text.contains(str(outfit.name)),
				"premio de vestuario visible con nombre y texto completo accesible")
			_check(not actual.has_point(move_at) and not actual.has_point(act_at),"el premio también deja libres los dos comienzos de gesto")
			await _gesture_at(move_at,true,"gesto con premio")
			await _gesture_at(act_at,false,"Acción con premio")
			var upper: Vector2 = game._wardrobe_button.get_global_rect().get_center()
			_touch(73,upper,true)
			await _ticks(1)
			_touch(73,upper,false)
			await _ticks(5)
			_check(paused and game._collection_menu.visible,"toque intencionado del botón superior abre Colección")
			if paused:
				game._resume()
				await _ticks(4)
			game._show_reward_toast("No se pudo guardar la colección. El objeto sigue disponible.")
			await _ticks(4)
			_check(game._reward_toast.text == "No se pudo guardar la colección. El objeto sigue disponible."
				and game._reward_toast.accessibility_name == game._reward_toast.text,
				"el error de guardado no se recorta")
			if size.y == 360:
				var over_error: Vector2 = game._reward_toast.get_global_rect().get_center()
				await _gesture_at(over_error,pad._is_classic_movement_side(over_error),"gesto con error completo")
				await _place(Vector2(400,600))
				game._show_reward_toast(NOTICE,true)
				await _ticks(4)
				_check(game._ruins_toast_passive and not pad.excluded_controls.has(game._reward_toast)
					and game._reward_toast.mouse_filter == Control.MOUSE_FILTER_IGNORE
					and game._reward_toast.accessibility_live == AccessibilityServer.LIVE_POLITE
					and game._reward_toast.accessibility_name == NOTICE,
					"fuera de cámara óptica también se conserva el gesto en el lienzo compacto")
			_stop_input()
			await _ticks(4)
			game.process_mode = Node.PROCESS_MODE_DISABLED
			_stop_positional_audio(game)
			await CLEANUP.flush(self)
			current_scene = null
			game.queue_free()
			await physics_frame
			await physics_frame
	if only_size == 0 or only_size == 360 or only_outside:
		await _outside_six(scratch,progress)
	for height in [360,540]:
		for mode in ["normal","espejo"]:
			for suffix in [".collection",".collection.bak",".collection.tmp"]:
				var path: String = scratch + "-%d-%s" % [height,mode] + suffix
				if FileAccess.file_exists(path):
					DirAccess.remove_absolute(path)
	await CLEANUP.flush(self)
	_check(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) <= orphan_start,"sin huérfanos")
	print("RUINAS AVISO Y TACTO V2: %d comprobaciones, %d fallos" % [checks,failures])
	quit(0 if failures == 0 else 1)
