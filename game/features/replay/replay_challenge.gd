extends Node
## Desafíos de dominio y contrarreloj. No modifica la ruta ni genera pickups.
## Integración opcional: stage.get_node_or_null("Dominio").mark_segment(id)
## después de completar una acción propia de un tramo, no al pisar el suelo.
const PROFILE := preload("res://game/features/replay/replay_progress.gd")
const TRIAL_META := &"sd_requested_time_trial"
const TITLES := [
	"Impulso entre copas", "Corrientes del arrecife", "Galerías resueltas",
	"Saltos de la pista", "Pasos del eco", "Piloto del manglar", "Vuelo térmico",
	"Válvulas de obsidiana",
]
const TASKS := [
	"Encadena %d rebotes en ramas distintas. Salta cuando la rama esté cargada.",
	"Da una brazada a favor de %d corrientes distintas.",
	"Supera %d galerías distintas por el paso abierto.",
	"Salta con impulso en %d curvas distintas de la pista.",
	"Cruza %d puentes distintos mientras la onda recorre el cristal.",
	"Guía %d troncos distintos hasta la otra orilla.",
	"Aprovecha %d corrientes ascendentes en vuelos distintos.",
	"Activa una válvula y cruza en %d cámaras distintas.",
]
const SOURCES := [
	["forest_spring_branch.gd"], [],
	["solar_pyramid_room.gd", "solar_sand_room.gd"],
	["ice_descent.gd", "ice_banked_route.gd"],
	["crystal_bridge.gd"], ["root_swamp.gd"], ["sky_flight_course.gd"],
	["obsidian_valve_crossing.gd"],
]

var stage: ForestStage
var hero: DiegoPlayer
var profile: RefCounted
var trial := false
var invalid_trial := false
var elapsed := 0.0
var result_line := ""
var marks := {}
var _sources: Array[Node2D] = []
var _site_x: Array[float] = []
var _armed := {}
var _landward_x := {}
var _zone_time := {}
var _zone_origin := {}
var _world := 0
var _goal := 0
var _finished := false
var _hud: Label
var _description: Label
var _redraw := 0.0


static func request_tree(tree: SceneTree, id: String) -> void:
	tree.root.set_meta(TRIAL_META, id)


static func clear_request(tree: SceneTree) -> void:
	if tree.root.has_meta(TRIAL_META):
		tree.root.remove_meta(TRIAL_META)


static func take_request(tree: SceneTree, id: String, progress: LevelProgress) -> bool:
	var requested: String = str(tree.root.get_meta(TRIAL_META)) if tree.root.has_meta(TRIAL_META) else ""
	clear_request(tree)
	return requested == id and PROFILE.is_adventure(id) and progress.is_completed(id)


static func title_for(id: String) -> String:
	return str(TITLES[int(id.get_slice("_", 1)) - 1]) if PROFILE.is_adventure(id) else ""


func setup(target: ForestStage, time_trial: bool, header: Label, pause_menu: VBoxContainer) -> void:
	stage = target
	hero = target.player
	trial = time_trial
	profile = PROFILE.new()
	_world = int(stage.DEFINITION.world_id.right(2))
	_goal = 2 if stage.DEFINITION.level_number == 1 else 3
	name = "Dominio"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = 24
	stage.add_child(self)
	stage.biome_respawned.connect(_on_respawn)
	hero.health_changed.connect(_on_health_changed)
	_find_sources(stage)
	_description = Label.new()
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.add_theme_font_size_override("font_size", 17)
	_description.add_theme_color_override("font_color", Color("f7dfac"))
	pause_menu.add_child(_description)
	# El reloj no introduce fila ni botones: utiliza el hueco del número de
	# fase solo en contrarreloj; la historia y contadores quedan intactos.
	if trial:
		_hud = header
		_hud.show()
	_refresh()
	_refresh_hud()


func _find_sources(node: Node) -> void:
	for child in node.get_children():
		var script: Variant = child.get_script()
		if child is Node2D and script != null and script.resource_path.get_file() in SOURCES[_world - 1]:
			_sources.append(child)
		# Examinar la estructura una vez, nunca en el reloj físico.
		if child.get_child_count() > 0:
			_find_sources(child)


func _valid() -> bool:
	return not _finished and not stage.completed and not hero.dead and not hero.celebrating and not get_tree().paused


func mark_segment(id: StringName) -> void:
	if not _valid() or marks.size() >= _goal or id.is_empty() or marks.has(id):
		return
	# La misma maniobra puede anunciarse desde el tramo nuevo y el
	# observador original. No premiar el mismo sitio con dos claves.
	var x := hero.global_position.x
	for previous in _site_x:
		if absf(x - previous) < 154.0:
			return
	_site_x.append(x)
	marks[id] = true
	_refresh()


func _physics_process(delta: float) -> void:
	if not _valid():
		return
	if trial and not invalid_trial:
		elapsed += delta
		_redraw += delta
		if _redraw >= 0.10:
			_redraw = 0.0
			_refresh_hud()
	if marks.size() >= _goal:
		return
	match _world:
		1: _branches()
		2: _swim(delta)
		3: _ruins()
		4: _ice()
		5: _crystal()
		6: _swamp()
		7: _sky(delta)
		8: _lava()


func _branches() -> void:
	for branch in _sources:
		if absf(branch.global_position.x - hero.global_position.x) < 140.0 and branch._boosted \
				and branch._release > 0.20 and hero.velocity.y < -250.0:
			mark_segment(branch.name)


func _swim(delta: float) -> void:
	var water: CoralWater = hero.swim_water
	if not hero.controls.swimming or not is_instance_valid(water):
		_zone_time.clear()
		_zone_origin.clear()
		return
	var swim_x := hero.global_position.x
	var swim_y := hero.global_position.y
	var drift := water.current_at(swim_y, swim_x)
	var direction: Vector2 = hero.controls.swim_direction()
	# Brazada activa, avance en la misma dirección y desplazamiento real.
	# Cada banda de un mismo corredor cuenta como máximo una vez.
	var sector := roundi((swim_x - water.global_position.x) / 650.0)
	var token := StringName("oleaje_%s_%d" % [water.name, sector])
	var qualifies: bool = hero._swim_kick_seconds > 0.0 and absf(drift) > 24.0 \
		and direction.x * signf(drift) > 0.42 and hero.velocity.x * direction.x > 54.0
	_dwell(token, qualifies, delta, 0.19, 42.0)


func _ruins() -> void:
	for room in _sources:
		var at: Vector2 = room.to_local(hero.global_position)
		if room.passage != 0 and at.x > 535.0 and at.x < 725.0 and at.y < 552.0 and hero.velocity.x > 0.0:
			mark_segment(room.name)


func _ice() -> void:
	# La aceleración de pista sola no cuenta: hace falta salir por el
	# labio con el impulso del mecanismo y atravesar una grieta en vuelo.
	if hero.is_on_floor() or absf(hero.velocity.x) < 440.0 or hero.velocity.y > -100.0:
		return
	for curve in _sources:
		if absf(hero.global_position.x - curve.global_position.x) < 850.0:
			var at: Vector2 = curve.to_local(hero.global_position)
			if "jump_gaps" in curve:
				for gap: Vector2 in curve.jump_gaps:
					if minf(absf(at.x - gap.x), absf(at.x - gap.y)) < 120.0:
						mark_segment(curve.name)
			elif at.x > 0.0 and at.x < curve.profile[-1].x + 125.0:
				mark_segment(curve.name)


func _crystal() -> void:
	for bridge in _sources:
		var at: Vector2 = bridge.to_local(hero.global_position)
		var width: float = bridge.definition.bridge_rect.size.x
		var token: StringName = bridge.name
		if bridge.wave_age >= 0.0 and at.x > width * 0.28 and at.x < width * 0.65 \
				and at.y < 72.0 and hero.velocity.x > 0.0:
			_armed[token] = true
		if _armed.has(token) and bridge.wave_age >= 0.0 and at.x > width * 0.72 and at.x < width + 76.0 \
				and at.y < 72.0 and hero.velocity.x > 0.0:
			mark_segment(token)
			_armed.erase(token)
		elif _armed.has(token) and (bridge.wave_age < 0.0 or at.x < -80.0 or at.y > 105.0):
			_armed.erase(token)


func _swamp() -> void:
	for root in _sources:
		if not is_instance_valid(root.raft):
			continue
		var token: StringName = root.name
		var aboard: bool = root.raft.carries(hero)
		if aboard and root.travel > 0.28 and root.travel < 0.68 and root.heading > 0.0:
			_armed[token] = true
		if _armed.has(token) and root.travel > 0.82 and (aboard or hero.global_position.x >= root.far_bank.x - 100.0):
			mark_segment(token)
			_armed.erase(token)


func _sky(delta: float) -> void:
	for course in _sources:
		if course.active < 0 or not course.opened:
			_zone_time.clear()
			_zone_origin.clear()
			continue
		var token := StringName("termica_%d" % course.active)
		_dwell(token, course.lift > 0.26 and hero.controls.horizontal() > 0.30 \
			and hero.velocity.x > 65.0, delta, 0.24, 50.0)


func _lava() -> void:
	for bridge in _sources:
		if bridge.practice:
			continue
		var token: StringName = bridge.name
		var x := hero.position.x
		if bridge.mode != 0 and x >= bridge.left_bank - 190.0 and x <= bridge.left_bank + 70.0:
			_armed[token] = true
		if _armed.has(token) and x >= bridge.right_bank - 65.0 and x <= bridge.right_bank + 130.0 \
				and hero.position.y <= 634.0 and hero.velocity.x > 0.0:
			mark_segment(token)
			_armed.erase(token)


func _dwell(token: StringName, eligible: bool, delta: float, seconds: float, distance: float) -> void:
	if not eligible:
		_zone_time.clear()
		_zone_origin.clear()
		return
	if not _zone_time.has(token):
		_zone_time.clear()
		_zone_origin.clear()
		_zone_time[token] = 0.0
		_zone_origin[token] = hero.global_position.x
	_zone_time[token] = float(_zone_time[token]) + delta
	if float(_zone_time[token]) >= seconds and absf(hero.global_position.x - float(_zone_origin[token])) >= distance:
		mark_segment(token)


func _on_health_changed(health: int) -> void:
	if health > 0:
		return
	if trial:
		invalid_trial = true
	_refresh()


func invalidate_fall() -> void:
	if trial:
		invalid_trial = true
		_refresh()
		_refresh_hud()


func _on_respawn(_at: Vector2) -> void:
	_armed.clear()
	_zone_time.clear()
	_zone_origin.clear()
	_refresh()
	_refresh_hud()


func _refresh() -> void:
	var id := stage.DEFINITION.level_id
	var line := "Dominio · %s %d/%d\n%s" % [
		title_for(id), marks.size(), _goal, str(TASKS[_world - 1]) % _goal]
	if profile.medal(id):
		line += "\nMedalla conseguida."
	if trial:
		line += "\nMarca anulada por caída. Puedes continuar o volver a empezar." if invalid_trial else "\nContrarreloj local. La pausa detiene el reloj; una caída anula la marca."
	elif profile.best_cs(id) > 0:
		line += "\nRécord local: " + PROFILE.format_time(profile.best_cs(id))
	if not trial and profile.historical_cs(id)>0:
		line += "\nMarca de la ruta anterior: " + PROFILE.format_time(profile.historical_cs(id))
	_description.text = line


func _refresh_hud() -> void:
	if not is_instance_valid(_hud):
		return
	_hud.text = "Reloj · sin marca" if invalid_trial else "Reloj · " + PROFILE.format_time(floori(elapsed * 100.0))


func finish(result: Dictionary) -> void:
	if _finished:
		return
	_finished = true
	var id := stage.DEFINITION.level_id
	var old_medal: bool = profile.medal(id)
	var old_time: int = profile.best_cs(id)
	var mastered := marks.size() >= _goal
	var time := maxi(1, floori(elapsed * 100.0)) if trial and not invalid_trial else 0
	if time > PROFILE.RECORD_LIMIT:
		time = 0
	if profile.record(id, mastered, time) != OK:
		result_line = "No se pudo guardar la medalla o la marca local."
		return
	if mastered and not old_medal:
		result_line = "Medalla ganada: %s." % title_for(id)
	elif not old_medal:
		result_line = "Dominio del mundo: %d / %d." % [marks.size(), _goal]
	if trial:
		var stamp := "Sin marca por caída."
		if not invalid_trial:
			if time == 0:
				stamp = "Tiempo fuera del rango de marcas."
			else:
				stamp = ("Récord: " if old_time == 0 or time < old_time else "Contrarreloj: ") + PROFILE.format_time(time)
		result_line += (" " if not result_line.is_empty() else "") + stamp
		# No reutilizar el tiempo del viaje normal como marca física.
		result["trial_cs"] = time
