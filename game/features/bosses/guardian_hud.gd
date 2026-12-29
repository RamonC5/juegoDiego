extends Label
## Indicación en la misma fila que el nombre. No tapa la trayectoria de salto.
const HELP := [
	"Salta el barrido y atrae la raíz a cada horquilla. Lanza a la bellota tras la primera. Esquiva el barrido de vuelta; tira de la liana a la izquierda y después a la derecha.",
	"Salta la ola desde tierra, cambia de profundidad o usa el remanso bajo el agua. Bucea para activar la rueda, lanza a la perla desde tierra y cruza las tomas para invertir el agua.",
	"Aterriza en el pedal del medio sol y salta la ráfaga. Lanza al cierre. Orienta los dos espejos hasta unir el sol y sal del haz.",
	"Deslízate, frena en nieve y salta. Lanza a la hebilla. En la segunda carga invierte el sentido y salta a la repisa.",
	"Busca el hueco, repite las figuras aterrizando en orden y lanza al engaste. Esquiva el picado y responde a las tres notas.",
	"Pisa el lado opuesto a la cesta hundida y lanza al broche. Atrae la cola a la cesta, cruza el pivote y salta al pestillo.",
	"Evita el picado, cruza el aro y usa las rocas o el viento de rescate si caes. Lanza al arnés, enlaza las dos térmicas y agarra la anilla; baja con ella.",
	"Salta las brasas y los cauces de lava. Carga el puente, usa las repisas inferiores si caes. Lanza al cierre, agáchate y gira la válvula; cierra las tres tapas y acciona el agua."
]
var rival: Variant
var music: LevelMusic
var count: int
var current := 0
var voice := AudioStreamPlayer.new()


func setup(boss: Node, world: int, track: LevelMusic) -> void:
	rival = boss
	count = 3 if world == 8 else 2
	music = track
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	max_lines_visible = 2
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color("102538ec")
	plate.set_corner_radius_all(18)
	plate.content_margin_left = 12
	plate.content_margin_right = 12
	add_theme_stylebox_override("normal",plate)
	add_theme_font_size_override("font_size", 20)
	add_theme_color_override("font_color", Color("fff5d5"))
	voice.process_mode = Node.PROCESS_MODE_PAUSABLE
	voice.bus = &"Music"
	add_child(voice)
	var audio := "res://game/assets/audio/guardians/%d.wav" % world
	if ResourceLoader.exists(audio):
		voice.stream = load(audio)
	boss.cue_played.connect(_cue)
	refresh()


func _cue(kind: String) -> void:
	if not voice.stream:
		return
	voice.volume_db = maxf(-80, music.volume_db - 4)
	voice.pitch_scale = {"arch":1.0,"diamond":1.26,"star":1.5,"warn":1.0,"success":1.34,"error":0.69,"victory":1.75}.get(kind, 1.0)
	voice.play()


func refresh() -> void:
	var phase: int = rival.combat_phase()
	if current != phase:
		current = phase
		if music.pulse:
			music.pulse.volume_db = maxf(-80, music.volume_db - 14 + 3 * phase)
	var instruction: String = rival.objective_hint()
	var description := "Fase %d de %d. %s" % [phase,count,instruction]
	if accessibility_name != description:
		text = "◆".repeat(phase) + "◇".repeat(count-phase) + "   " + instruction
		accessibility_name = description
