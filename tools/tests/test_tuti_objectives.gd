extends SceneTree
const GATE_DRIVER := preload("res://tools/tests/exit_gate_driver.gd")
## Las tres llaves siguen siendo el contrato de salida. Se recoge cada llave
## desde el objeto real para comprobar también que el HUD reacciona al juego.

const COPY := preload("res://game/features/story/tuti_copy.json").data
const OBJECTIVES := preload("res://game/features/story/campaign_objectives.gd")
const STORY := preload("res://game/features/story/campaign_story.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		print("FALLO ", label)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://tuti-objectives-%d" % OS.get_process_id()
	var profile := CollectionProgress.new(scratch)
	var arrived := {}
	for world in range(1, 9):
		var id := "world_%02d" % world
		var goal := OBJECTIVES.headline(id + "_boss")
		_check(not goal.is_empty() and not STORY.milestone_for(id).is_empty(), id + ": motivo y avance del guardián")
		for entry: Dictionary in ForestAdventureCatalog.levels_for(id).slice(0, 3):
			var main: Node2D = (load(entry.scene) as PackedScene).instantiate()
			main.collection_progress = profile
			root.add_child(main)
			var stage: ForestStage = main.stage
			await process_frame
			var initial := OBJECTIVES.headline(entry.id)
			_check(not initial.is_empty() and main._objective.text.is_empty() and not main._objective.visible and not arrived.has(initial), entry.id + ": objetivo de diseño conservado, sin instrucciones en HUD")
			arrived[initial] = true
			_check(main._pause_objective.text.contains(COPY.objective) and not main._pause_objective.text.to_lower().contains("abuela") and main._pause_objective.text.contains("0 de 3 llaves insertadas; 0 de 3 recogidas") and not main._pause_objective.text.contains(initial), entry.id + ": la misión también se lee en pausa")
			_check(main._objective.mouse_filter == Control.MOUSE_FILTER_IGNORE and not stage.exit_door.is_open,
				entry.id + ": anuncio compatible con el tacto y puerta cerrada")
			for index in stage.level_keys.size():
				stage.level_keys[index]._on_body_entered(main.player)
				if index < 2:
					_check(main._objective.text.is_empty() and not main._objective.visible and stage.collected_keys.size() == index + 1,
						entry.id + ": el estado real avanza sin mostrar pista")
			_check(stage.collected_keys.size() == 3 and not stage.exit_door.is_open
				and stage.exit_door.get("inserted_slots").is_empty()
				and main._objective.text.is_empty() and not main._objective.visible
				and "0 de 3 llaves insertadas; 3 de 3 recogidas" in main._pause_objective.text,
				entry.id + ": tercera recogida mantiene cierre y no muestra instrucciones")
			var first: bool = entry.id == "world_01_level_01"
			_check(is_instance_valid(main._gate_guide) == first and not stage.exit_door.gate_art.has_node("PistaDeAccion"),
				entry.id + ": solo Bosque 1-1 tiene tutor y ningún portón usa texto flotante")
			if first:
				_check(not main._gate_guide.visible, entry.id + ": Ramón no interrumpe la exploración")
			var player: DiegoPlayer=main.player
			_check(await GATE_DRIVER.fixture_at_approach(self,stage,player),entry.id+": posición de ensayo local en suelo real")
			await process_frame
			if first:
				# La preparación de la escena salta desde el inicio al final,
				# así que la señal de Tuti puede seguir visible. Dejar que
				# finalice naturalmente antes de leer el consejo.
				for frame in 720:
					if main._gate_guide.visible:
						break
					await GATE_DRIVER.tick(self)
				_check(main._gate_guide.visible and "Acción" in main._gate_guide._line.text and main._gate_guide._speaker.text == "Ramón",
					entry.id + ": diálogo breve y retrato de Ramón junto al cierre")
				for dimensions in [Vector2i(1280,720), Vector2i(640,360)]:
					root.size = dimensions
					root.content_scale_size = dimensions
					main.settings.left_handed = dimensions.x == 640
					main._apply_settings()
					for frame in 6:
						await process_frame
					var panel: Rect2 = main._gate_guide.get_global_rect()
					var face := root.get_canvas_transform() * (player.global_position - Vector2(0, 100))
					_check(main._gate_guide.visible and root.get_visible_rect().encloses(panel)
						and not panel.intersects(main._top_panel.get_global_rect())
						and not panel.has_point(face)
						and not panel.intersects(main.touch.control_rect(&"action"))
						and not panel.intersects(main.touch.control_rect(&"jump"))
						and main._gate_guide._portrait.texture != null,
						entry.id + ": tarjeta y retrato legibles, sin interferir, " + str(dimensions))
				paused = true
				await process_frame
				await process_frame
				_check(not main._gate_guide.visible, entry.id + ": pausa esconde el tutorial")
				paused = false
				root.size = Vector2i(1280,720)
				root.content_scale_size = root.size
				main.settings.left_handed = false
				main._apply_settings()
				for frame in 6:
					await process_frame
				_check(main._gate_guide.visible, entry.id + ": volver de pausa conserva ayuda sin capturar controles")
			for slot in 3:
				_check(await GATE_DRIVER.press_slot(self,stage,player), entry.id+": Acción confirma ranura "+str(slot+1))
				await GATE_DRIVER.tick(self,1)
				if slot<2:
					_check(not stage.exit_door.is_open and main._objective.text.is_empty() and not main._objective.visible
						and "%d de 3 llaves insertadas; 3 de 3 recogidas"%(slot+1) in main._pause_objective.text,
						entry.id+": pausa y estado físico distinguen recogida de encaje parcial")
			_check(not stage.completed and not stage.exit_door.is_open and main._objective.text.is_empty() and not main._objective.visible,
				entry.id+": la última inserción no muestra orden ni celebra")
			for i in 150:
				if stage.exit_door.is_open:
					break
				await GATE_DRIVER.tick(self)
			_check(stage.exit_door.is_open and not stage.completed and main._objective.text.is_empty() and not main._objective.visible
				and "3 de 3 llaves insertadas; 3 de 3 recogidas" in main._pause_objective.text,
				entry.id+": vano libre, todavía sin completar ni mostrar órdenes")
			await GATE_DRIVER.tick(self, 3)
			if first:
				_check(main._gate_guide.visible and "cruzar" in main._gate_guide._line.text,
					entry.id + ": Ramón confirma solo con vano físicamente abierto")
			if world == 1 and stage.DEFINITION.level_number == 1:
				var hero: DiegoPlayer = main.player
				hero.position.x = 1700.0
				hero.set_physics_process(false)
				hero.controls.set_virtual_axis(1)
				for i in 28:
					await process_frame
				var ahead: float = main._camera.position.x - hero.position.x
				hero.controls.set_virtual_axis(-1)
				for i in 32:
					await process_frame
				var behind: float = main._camera.position.x - hero.position.x
				_check(ahead > 80.0 and behind < -80.0, "la cámara anticipa por ambos lados sin cambiar la física")
			await preload("res://tools/tests/audio_cleanup.gd").retire_scene(self, main)
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("OBJETIVOS DE TUTI: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)
