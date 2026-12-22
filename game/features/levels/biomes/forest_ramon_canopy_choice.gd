extends Node2D
## Ruta opcional de 1-2. El rearme es local al salto; no toca el guardado.

const FINISH := preload("res://game/features/levels/biomes/forest_mechanism_finish.gd")
const LANDING := preload("res://game/features/levels/biomes/forest_canopy_landing.gd")
const WAIT_RECT := Rect2(477, 408, 148, 29)
const RETRY_DELAY := 0.25
const UPPER_EXIT_X := 651.0

var stage: ForestStage
var fruit: Node2D
var branch: RootBridge
var wait_deck: ForestCanopyBranch
var patrol_home_x := 0.0
var _patrol: BiomeEnemy
var _began := false
var _finished := false
var _retry_elapsed := 0.0
var _wait_briefed := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = 12
	z_index = -2
	wait_deck = LANDING.new()
	wait_deck.set("timber_light", Color("e4d6a5"))
	wait_deck.name = "TroncoSeguro"
	wait_deck.position = WAIT_RECT.position
	wait_deck.dimensions = WAIT_RECT.size
	add_child(wait_deck)
	wait_deck.add_to_group("route_choice_support")
	fruit.plucked.connect(_on_plucked)
	queue_redraw()


func _on_plucked() -> void:
	_began = true
	stage.hint_requested.emit("La rama se suelta: salta a la copa o espera en el tronco hasta que Bananeco se aleje.")


func reset_attempt() -> void:
	_began = false
	_finished = false
	_retry_elapsed = 0.0
	_wait_briefed = false
	fruit.reset_fruit()
	branch.reset_closed()


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or hero.celebrating or stage.completed:
		return
	var feet := to_local(hero.global_position)
	if absf(feet.x - WAIT_RECT.get_center().x) > 950.0 and not _began:
		return
	_find_patrol()
	if not _wait_briefed and absf(feet.x - WAIT_RECT.get_center().x) < 70.0 and absf(feet.y - WAIT_RECT.position.y) < 9.0:
		_wait_briefed = true
		stage.hint_requested.emit("Tronco seguro · Mira por dónde se balancea Bananeco. Avanza cuando se aleje.")
	if not _began or _finished:
		return
	if feet.x >= UPPER_EXIT_X and feet.y <= 476.0 and hero.is_on_floor():
		_finished = true
		return
	# Cuando el intento queda abajo, el fruto vuelve a crecer. Esperar en el
	# tronco conserva la rama todo el tiempo y no reinicia enemigos ni premios.
	if hero.is_on_floor() and feet.y >= 490.0:
		_retry_elapsed += delta
		if _retry_elapsed >= RETRY_DELAY:
			reset_attempt()
			if absf(feet.x - to_local(fruit.global_position).x) <= 740.0:
				stage.hint_requested.emit("La fruta vuelve a tensar la rama. Puedes probar el salto otra vez.")
	else:
		_retry_elapsed = 0.0


func _find_patrol() -> void:
	if is_instance_valid(_patrol):
		return
	for enemy: ForestEnemy in stage.enemies:
		# La lista conserva la plaza de un enemigo derrotado hasta el farol.
		if not is_instance_valid(enemy):
			continue
		var watcher := enemy as BiomeEnemy
		if not is_instance_valid(watcher) or watcher.kind != "bananeco":
			continue
		if absf(watcher.patrol.x + watcher.patrol.y - patrol_home_x * 2.0) > 32.0:
			continue
		_patrol = watcher
		# La protección actúa solo para el patrullero existente y no altera
		# activaciones, colocación ni número de enemigos de otros tramos.
		var rest := to_global(Vector2(WAIT_RECT.get_center().x, WAIT_RECT.position.y + 44.0))
		if not watcher.sanctuaries.has(rest):
			watcher.sanctuaries.append(rest)
		return


func _draw() -> void:
	# Contrafuerte arraigado en el pie del árbol. El extremo superior
	# se apoya justo bajo la copa de espera que tiene la colisión real.
	FINISH.stamp(self, FINISH.BRACE, Vector2(306, 411), 284, Color("c3bd98"))
