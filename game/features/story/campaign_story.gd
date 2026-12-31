extends RefCounted
## Relato de campaña derivado del nivel y de las victorias existentes.
## El prólogo guarda aparte su propio indicador; la campaña no cambia.

const COPY := preload("res://game/features/story/tuti_copy.json").data

const TRAIL := "res://game/features/story/story_trail.gd"
const PAYOFF := "res://game/features/story/story_payoff.gd"
const RESCUE_ID := "campaign_tuti_rescue"
const PROLOGUE_STATUS_PATH := "user://tuti_story.cfg"

const MILESTONES := {
	"world_01": {"title": "Puente abierto", "line": "Nudor aparta las raíces. El puente vuelve a llevar a la costa.", "next": "Cruzar hacia la costa"},
	"world_02": {"title": "El faro vuelve a brillar", "line": "La campana de Corazán abre el faro. Su luz señala las ruinas.", "next": "Seguir la luz a las ruinas"},
	"world_03": {"title": "El espejo señala las cumbres", "line": "La luz alcanza la señal de Tuti al pie de la montaña.", "next": "Subir hacia las cumbres"},
	"world_04": {"title": "La pista queda libre", "line": "Ventisquín aparta el hielo que tapaba la bajada a las cuevas.", "next": "Bajar hacia las cuevas"},
	"world_05": {"title": "La voz de Tuti", "line": "«Estoy bien, Diego. Sigue las raíces hasta el embarcadero».", "next": "Buscar el embarcadero"},
	"world_06": {"title": "Embarcadero abierto", "line": "Manglón suelta las raíces que retenían la salida a las islas.", "next": "Partir hacia las islas"},
	"world_07": {"title": "El volcán a la vista", "line": "Alisol abre paso entre las nubes. Allí está el farol de Tuti.", "next": "Ir al volcán de Tuti"},
	"world_08": {"title": "Tuti está al otro lado", "line": "Calderón ya no puede cerrar el camino. Tuti va a levantar el portón.", "next": "Rescatar a Tuti"},
}

const TRAIL_LINES := {
	"world_01": "La cinta de Tuti señala el camino. Sigue los faroles que dejó encendidos.",
	"world_02": "Tuti dejó una cinta en la boya. El faro está al otro lado.",
	"world_03": "En la piedra solar está grabada la marca de Tuti.",
	"world_04": "La última señal de Tuti apunta cuesta abajo, hacia las cuevas.",
	"world_05": "Los cristales devuelven un eco distinto: la voz de Tuti.",
	"world_06": "En el agua tranquila aparece el antiguo embarcadero de Tuti.",
	"world_07": "Desde arriba podrás ver qué esconde la nube sobre el volcán.",
	"world_08": "La luz de Tuti se ve entre el vapor. Está cerca.",
}

static var introduction_seen := false


## Evita repetir el secuestro en Bosque 1-1 después de jugar el Mundo 0.
## El indicador nunca se mezcla con los récords ni las llaves de campaña.
static func mark_prologue_seen(storage_path: String = PROLOGUE_STATUS_PATH) -> Error:
	introduction_seen = true
	if _read_prologue_marker(storage_path):
		return OK
	var state := ConfigFile.new()
	state.set_value("story", "prologue_seen", true)
	var temporary := storage_path + ".tmp"
	var error := state.save(temporary)
	if error != OK:
		return error
	return DirAccess.rename_absolute(temporary, storage_path)


static func has_seen_prologue(storage_path: String = PROLOGUE_STATUS_PATH) -> bool:
	return introduction_seen or _read_prologue_marker(storage_path)


static func _read_prologue_marker(storage_path: String) -> bool:
	if not FileAccess.file_exists(storage_path):
		return false
	var state := ConfigFile.new()
	return state.load(storage_path) == OK and state.get_value("story", "prologue_seen", false) == true


static func milestone_for(world_id: String) -> Dictionary:
	return MILESTONES.get(world_id, {})


static func objective_for_map(progress: LevelProgress) -> String:
	for n: int in range(8, 0, -1):
		var id := "world_%02d" % n
		if not progress.is_completed(id + "_boss"):
			continue
		if n == 8:
			return "Tuti está a salvo · Puedes rejugar las aventuras" if progress.is_completed(RESCUE_ID) else (COPY.objective + " · Final disponible")
		return "%s · %s" % [COPY.objective, MILESTONES[id].title]
	return COPY.objective + " · Sigue los faroles"


static func install(main: Node2D, prologue_path: String = PROLOGUE_STATUS_PATH) -> void:
	var stage := main.stage as ForestStage
	if stage == null:
		return
	var id := stage.DEFINITION.level_id
	var world := stage.DEFINITION.world_id
	if not TRAIL_LINES.has(world) or not id.ends_with("_level_01"):
		return
	var force := bool(main.get_meta(&"replay_tuti_opening", false))
	var introduction: bool = world == "world_01" and (force or (
		not main.progress.is_completed("world_01_level_01") and not has_seen_prologue(prologue_path)
	))
	var scene: Node2D = load(TRAIL).new()
	scene.name = "TutiStoryTrail"
	scene.stage = stage
	scene.hero = main.player
	scene.settings = main.settings
	scene.controls = main.touch
	scene.opening = introduction
	scene.line = TRAIL_LINES[world]
	stage.add_child(scene)
	if introduction:
		scene.opening_finished.connect(func(): introduction_seen = true)


static func guardian_victory(main: Node2D) -> void:
	var stage := main.stage as ForestStage
	var world := stage.DEFINITION.world_id
	if not stage.completed or not stage.DEFINITION.level_id.ends_with("_boss") or not MILESTONES.has(world):
		return
	if stage.has_node("TutiStoryPayoff"):
		return
	var payoff: Node2D = load(PAYOFF).new()
	payoff.name = "TutiStoryPayoff"
	payoff.reduced = main.settings.menu_reduced_motion
	payoff.world_number = int(world.get_slice("_", 1))
	payoff.beat = milestone_for(world)
	payoff.position = Vector2(1122, 600 if world != "world_02" else 610)
	stage.add_child(payoff)
