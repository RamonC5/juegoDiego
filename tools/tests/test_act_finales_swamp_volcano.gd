extends "res://tools/tests/test_swamp_navigation.gd"
## Diferencias de los seis actos en escenas publicadas; tramos físicos,
## pruebas con controles clásicos y sin la fauna para aislar las colisiones.

const ROOT_WIDTH := 1280
const ROOT_HEIGHT := 720


class MasteryProbe extends Node:
	var marks := {}

	func mark_segment(id: StringName) -> void:
		marks[id] = true


func _run() -> void:
	root.size = Vector2i(ROOT_WIDTH, ROOT_HEIGHT)
	root.content_scale_size = root.size
	var scratch := "user://act-finale-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	for world in [6, 8]:
		for number in [1, 2, 3]:
			var scene_path := "res://game/boot/campaign/world_%02d/level_%02d.tscn" % [world, number]
			main = (load(scene_path) as PackedScene).instantiate()
			main.collection_progress = CollectionProgress.new(scratch)
			root.add_child(main)
			current_scene = main
			stage = main.stage
			hero = main.player
			main.settings.classic_touch = true
			main.settings.legacy_touch_zones = true
			main.settings.left_handed = false
			main.settings.show_touch = true
			main.settings.gesture_scale = 1.0
			main.touch.refresh()
			hero.controls.full_jump = true
			for enemy in stage.enemies:
				enemy.set_physics_process(false)
				enemy.collision_layer = 0
				enemy._contact.monitoring = false
			check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2,
				"%d-%d: tres llaves y dos faroles conservados" % [world, number])
			if world == 6 and number == 2:
				await _check_moorings()
			elif world == 6:
				await _check_mangrove(number)
			else:
				await _check_forge(number)
			main.queue_free()
			await step(5)
	for suffix in ["", ".bak"]:
		DirAccess.remove_absolute(scratch + suffix)
	print("FINALES PANTANO Y VOLCÁN: %d comprobaciones, %d fallos" % [checks, failures])
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	quit(0 if failures == 0 else 1)


func _check_mangrove(number: int) -> void:
	var channel: RootSwamp = stage.get_meta(&"mangrove_refuge", null)
	if not check(is_instance_valid(channel) and channel.refuge_kind == (1 if number == 1 else 2),
			"6-%d: el reto está colocado en un canal real" % number):
		return
	var mastery := stage.get_node_or_null("Dominio")
	if mastery == null:
		mastery = MasteryProbe.new()
		mastery.name = &"Dominio"
		stage.add_child(mastery)
	var beginning := channel.near_bank + Vector2(-32.0, -15.0)
	var end := channel.far_bank + Vector2(49.0, -15.0)
	var ledge := channel.position + Vector2(channel.refuge_rect.get_center().x, channel.refuge_rect.position.y)
	stage.respawn_position = beginning
	stage.respawn_player()
	await step(7)
	if not check(await _board_touch(channel.raft), "6-%d: embarca con mando clásico" % number):
		return
	var trim := 48.0 if number == 1 else 84.0
	var armed := false
	for i in 490:
		_trim(channel.raft, trim)
		await step(1)
		var distance := ledge.x - hero.position.x
		if number == 1 and distance < 96.0 and channel.travel > 0.1:
			armed = true
			break
		if number == 3 and distance < 164.0 and channel._launch_charge > 0.55:
			armed = true
			break
		if hero.dead or channel.travel >= 1.0:
			break
	if not check(armed, "6-%d: llega a la ventana desde su propio tronco" % number):
		return
	if not check(await _jump_ashore(ledge) and channel._standing_on_refuge(hero),
			"6-%d: salta a una raíz con colisión real" % number):
		return
	await step(1)
	var marks: Dictionary = mastery.get("marks")
	check(marks.has(StringName(channel.name)), "6-%d: el salto desde el tronco real acredita el mismo tramo" % number)
	if number == 1:
		_vertical(1)
		await step(138)
		touch(11, MOVE, false)
		check(absf(channel.raft.position.x - ledge.x) < 14.0, "6-1: la raíz permite volver a llamar al tronco")
	else:
		check(await _jump_ashore(end), "6-3: el ramal permite saltar a la orilla sin llevar el tronco hasta el final")
		check(channel.travel < 0.98, "6-3: toma el desembarco prematuro, no el amarre de siempre")


func _check_moorings() -> void:
	var tide := stage.get_node_or_null("MuelleBajamar") as TIDE
	if not check(is_instance_valid(tide) and tide._floats.size() == 2, "6-2: muelles flotantes físicos en ambas orillas"):
		return
	stage.respawn_position = tide.position + Vector2(-tide.PAD_CENTER, 0)
	stage.respawn_player()
	await step(8)
	var before := tide._floats[0].position
	check(tide._floats[0].collision_layer == 0, "6-2: antes de drenar no hay un atajo invisible")
	_vertical(1)
	await step(36)
	touch(11, MOVE, false)
	var after := tide._floats[0].position
	check(tide.low_tide and after.x < before.x - 67.0 and after.y > before.y + 16.0
		and tide._floats[0].rotation > 0.15 and tide._floats[0].collision_layer == 1,
		"6-2: el muelle encalla inclinado hacia el barro y se vuelve transitable")
	check(await _tide_route(tide, true, 1) and await _tide_route(tide, true, -1), "6-2: el nuevo vado funciona en ambos sentidos")


func _check_forge(number: int) -> void:
	var forge: ObsidianVolcano = stage.get_meta(&"obsidian_act_finale", null)
	if not check(is_instance_valid(forge) and forge.get("finale"), "8-%d: gran fragua en el recorrido real" % number):
		return
	var basic: Array[Rect2] = forge.call("supports_for", 1)
	if number == 1:
		check(basic.size() == 6 and basic[2].size.x > 166.0 and basic[2].position.y < basic[0].position.y - 60.0,
			"8-1: cámara de refrigeración escalonada con descansillo ancho")
	elif number == 2:
		check(forge.call("steam_indices") == [1, 4], "8-2: dos chimeneas activadas por peso abrazan la pasarela")
	else:
		check(forge.call("steam_indices") == [2] and basic[2].position.y > basic[0].position.y + 45.0,
			"8-3: el desagüe revela un cauce hundido y la otra válvula alimenta una chimenea")
	var circuit := 2 if number == 2 else 1
	var handle: Vector2 = forge.call("valve_position", circuit)
	stage.respawn_position = handle
	stage.respawn_player()
	await step(8)
	_vertical(1)
	await step(58)
	touch(11, MOVE, false)
	check(forge.call("settled") and forge.get("mode") == circuit, "8-%d: se abre desde tierra con el gesto original" % number)
	if number == 3:
		check(forge.call("lava_surface") >= 880.0, "8-3: la lava que se ve deja el nuevo fondo físicamente descubierto")
