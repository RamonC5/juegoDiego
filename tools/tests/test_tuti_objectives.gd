extends SceneTree
const GATE_DRIVER := preload("res://tools/tests/exit_gate_driver.gd")
## Las tres llaves siguen siendo el contrato de salida. Se recoge cada llave
## desde el objeto real para comprobar también que el HUD reacciona al juego.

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
			_check(not initial.is_empty() and main._objective.text == initial and not arrived.has(initial), entry.id + ": objetivo específico en la escena real")
			arrived[initial] = true
			_check(main._pause_objective.text.contains("Rescata a la abuela Tuti") and main._pause_objective.text.contains(initial), entry.id + ": la misión también se lee en pausa")
			_check(main._objective.mouse_filter == Control.MOUSE_FILTER_IGNORE and not stage.exit_door.is_open,
				entry.id + ": anuncio compatible con el tacto y puerta cerrada")
			for index in stage.level_keys.size():
				stage.level_keys[index]._on_body_entered(main.player)
				if index < 2:
					_check(main._objective.text == OBJECTIVES.step(entry.id, index + 1),
						entry.id + ": la pista específica avanza al recuperar una llave real")
			_check(stage.collected_keys.size() == 3 and not stage.exit_door.is_open
				and stage.exit_door.get("inserted_slots").is_empty()
				and main._objective.text == "Introduce tus llaves en el cierre" and main._objective.text != initial
				and "0 de 3 llaves insertadas; 3 de 3 recogidas" in main._pause_objective.text,
				entry.id + ": tercera recogida anuncia introducir, no cruzar")
			var player: DiegoPlayer=main.player
			_check(await GATE_DRIVER.fixture_at_approach(self,stage,player),entry.id+": posición de ensayo local en suelo real")
			for slot in 3:
				_check(await GATE_DRIVER.press_slot(self,stage,player), entry.id+": Acción confirma ranura "+str(slot+1))
				await GATE_DRIVER.tick(self,1)
				if slot<2:
					_check(not stage.exit_door.is_open and main._objective.text=="Introduce tus llaves en el cierre"
						and "%d de 3 llaves insertadas; 3 de 3 recogidas"%(slot+1) in main._pause_objective.text,
						entry.id+": HUD y pausa distinguen recogida de encaje parcial")
			_check(not stage.completed and not stage.exit_door.is_open and main._objective.text=="El portón se está abriendo",
				entry.id+": la última inserción avisa apertura pendiente, sin celebrar")
			for i in 150:
				if stage.exit_door.is_open:
					break
				await GATE_DRIVER.tick(self)
			_check(stage.exit_door.is_open and not stage.completed and main._objective.text=="Puerta abierta: atraviesa el portón"
				and "3 de 3 llaves insertadas; 3 de 3 recogidas" in main._pause_objective.text,
				entry.id+": vano libre anuncia cruzar, aún sin completar")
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
			main.queue_free()
			await process_frame
			await physics_frame
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("OBJETIVOS DE TUTI: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)
