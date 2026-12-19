extends SceneTree
## Pulsaciones reales, salida en tamaños compactos y equipo aplicado al jugador.

var failures: int = 0
var checks: int = 0
var storage: String = "user://reward-presentation-%d.json" % OS.get_process_id()

func _initialize() -> void:
	_run.call_deferred()

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(message)

func frames(count: int = 5) -> void:
	for i in count:
		await process_frame
		await physics_frame

func click(button: Button, touch: bool = false) -> void:
	var point: Vector2 = button.get_global_rect().get_center()
	if touch:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = point
		event.pressed = true
		root.push_input(event)
		await process_frame
		event = event.duplicate()
		event.pressed = false
		root.push_input(event)
	else:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = true
		root.push_input(event)
		await process_frame
		event = event.duplicate()
		event.pressed = false
		root.push_input(event)
	await frames()

func cleanup() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(storage + suffix)

func _run() -> void:
	cleanup()
	var main = preload("res://game/boot/main.tscn").instantiate()
	main.collection_progress = CollectionProgress.new(storage)
	root.add_child(main)
	await frames()
	for enemy in main.stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	main.player.set_physics_process(false)
	for dimensions in [Vector2i(1280, 720), Vector2i(960, 540), Vector2i(1024, 768)]:
		root.content_scale_size = Vector2i.ZERO
		root.size = dimensions
		main._open_wardrobe()
		await frames()
		var menu: CollectionMenu = main._collection_menu
		var viewport := Rect2(Vector2.ZERO, dimensions)
		check(viewport.encloses(menu._close_button.get_global_rect()), "Volver está dentro de %s" % dimensions)
		check(viewport.encloses(menu._play_button.get_global_rect()), "Seguir jugando está dentro de %s" % dimensions)
		check(viewport.encloses(menu._body.get_global_rect()), "Catálogo cabe en %s" % dimensions)
		check(menu._actions["forest_explorer"].disabled, "Prenda pendiente bloqueada")
		check(menu._actions["ladybug_hero"].disabled and menu._actions["ladybug_legend"].disabled, "trajes de máxima rareza empiezan bloqueados")
		menu._select("ladybug_legend")
		check(menu._selection_label.text == "Ladybug estelar" and menu._actions["ladybug_legend"].disabled, "es posible previsualizar el traje legendario sin equiparlo")
		menu._select("forest_explorer")
		check(main.collection_progress.equipped == "original", "Probar no equipa una prenda pendiente")
		await click(menu._close_button)
		check(paused and not menu.visible and main._menu.visible, "Clic real vuelve a pausa")
		main._open_wardrobe()
		await frames()
		await click(menu._play_button, true)
		check(not paused and main.player.controls.enabled and not menu.visible, "Toque real continúa la partida")
		check(main.touch._pointers.is_empty(), "Continuar libera los dedos del vestuario")
	main._open_wardrobe()
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(paused and not main._collection_menu.visible and main._menu.visible, "Atrás Android vuelve a pausa")
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not paused, "Atrás Android permite continuar desde pausa")
	for item in main.stage.collectibles:
		if main.collection_progress.count("leaf") >= 12:
			break
		if not item.crystal:
			item._on_body_entered(main.player)
	main._open_wardrobe()
	await frames()
	await click(main._collection_menu._actions["autumn_scarf"])
	check(main.collection_progress.equipped == "autumn_scarf", "Equipar recibe un clic real")
	check(int(main.player.sprite.material.get_shader_parameter("outfit")) == 1, "Equipo aplicado al sprite de la partida")
	check(main.player.sprite.material.get_shader_parameter("scarf_color") == Color("ff4b48"), "Partida usa la paleta del catálogo")
	check(main.player.sprite.material != main._collection_menu._preview.material, "Jugador y vista previa tienen material independiente")
	check(main._wardrobe_button.text == "2/7", "HUD muestra las equipaciones obtenidas")
	check(CollectionProgress.new(storage).equipped == "autumn_scarf", "La equipación elegida sobrevive al cierre")
	main._close_wardrobe()
	main._resume()
	# Ninguna fase contiene 100 piezas comunes. Los premios se obtienen
	# recorriendo varias aventuras y suman conchas igual que hojas.
	for item in main.stage.collectibles:
		if main.collection_progress.count("leaf") >= 36:
			break
		if not item.crystal:
			item._on_body_entered(main.player)
	await _collect_from_another_adventure(main.collection_progress, 100, "res://game/boot/coral_level_01.tscn")
	check(main.collection_progress.is_unlocked("ladybug_hero") and not main.collection_progress.is_unlocked("ladybug_legend"), "100 hojas bastan para Ladybug épica, la estelar sigue bloqueada")
	main._open_wardrobe()
	await frames()
	check(main._collection_menu._requirements["ladybug_legend"].text.contains("100 / 150 coleccionables acumulados"), "el menú muestra una meta de hojas alcanzable")
	check(main._collection_menu._bars["ladybug_legend"].max_value == 150 and main._collection_menu._bars["ladybug_legend"].value == 100, "la barra cuenta únicamente hojas")
	var ladybug_button: Button = main._collection_menu._actions["ladybug_hero"]
	ladybug_button.grab_focus()
	await frames()
	await click(ladybug_button)
	check(main.collection_progress.equipped == "ladybug_hero", "el traje Ladybug responde al toque desde el listado desplazable")
	check(int(main.player.sprite.material.get_shader_parameter("outfit")) == 5, "el estampado Ladybug se aplica a Diego de verdad")
	check(main.player.sprite.material != main._collection_menu._preview.material, "vista previa del traje especial usa su propio material")
	check(CollectionProgress.new(storage).equipped == "ladybug_hero", "el equipamiento épico se conserva al reiniciar")
	main._close_wardrobe()
	main._resume()
	await _collect_from_another_adventure(main.collection_progress, 150, "res://game/boot/coral_level_02.tscn")
	check(main.collection_progress.is_unlocked("ladybug_legend") and not main.collection_progress.helper_unlocked(), "Ladybug estelar se obtiene sin los fragmentos de Luci")
	check(not main.collection_progress.level_complete(CollectionRewards.FOREST_ID), "la colección puede seguir incompleta al obtener todos los trajes")
	main._open_wardrobe()
	await frames()
	var legend_button: Button = main._collection_menu._actions["ladybug_legend"]
	legend_button.grab_focus()
	await frames()
	await click(legend_button, true)
	check(main.collection_progress.equipped == "ladybug_legend" and int(main.player.sprite.material.get_shader_parameter("outfit")) == 6, "toque real equipa el traje estelar en Diego")
	check(CollectionProgress.new(storage).equipped == "ladybug_legend", "el traje estelar persiste al reabrir")
	check(main._collection_menu._summary.text.contains("¡Todos los trajes desbloqueados!"), "el vestuario celebra los trajes sin exigir colección completa")
	main._close_wardrobe()
	main._resume()
	main.stage.completed = true
	main._open_wardrobe()
	check(main._collection_menu._play_button.disabled, "No reanuda un nivel ya completado")
	main.queue_free()
	paused = false
	await frames()
	cleanup()
	print("PRESENTACIÓN DE RECOMPENSAS: %d comprobaciones, %d fallos" % [checks, failures])
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	quit(0 if failures == 0 else 1)



func _collect_from_another_adventure(profile: CollectionProgress, goal: int, scene_path: String) -> void:
	var other: Node2D = (load(scene_path) as PackedScene).instantiate()
	other.collection_progress = profile
	root.add_child(other)
	other.hide()
	other.player.set_physics_process(false)
	for item in other.stage.collectibles:
		if profile.count("leaf") >= goal:
			break
		if not item.crystal:
			item._on_body_entered(other.player)
	other.queue_free()
	await frames()
