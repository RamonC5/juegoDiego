extends Node2D
## Dos geodas recorren una veta con el compás de «Rebote de geodas». Se puede
## ver todo el ciclo desde la repisa, cruzar durante el encaje o seguir abajo.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const DECK := preload("res://game/features/levels/biomes/mineral_route_deck.gd")
const TONE := preload("res://game/assets/audio/sfx/corazan_bell_v001.wav")
const BEAT_SECONDS := 60.0 / 156.0
const CYCLE_BEATS := 8.0
const ALIGN_IN := 3.0
const AQUA := Color("bae9ec")
const LILAC := Color("d6b8eb")

var stage: ForestStage
var first: AnimatableBody2D
var second: AnimatableBody2D
var first_origin: Vector2
var second_origin: Vector2
var midpoint: Vector2
var align_out: float
var high_bank: Rect2
var cycle := 0.0
var alignment := 0.0
var _seen := false
var _previous_aligned := false
var _display_clock := 0.0
var _cue: AudioStreamPlayer2D


func _ready() -> void:
	name = "CrystalEchoFork"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = -10
	z_index = -2
	var level := stage.DEFINITION.level_number
	midpoint = Vector2(365.0 + (level - 1) * 9.0, 413.0 - (level - 1) * 12.0)
	first_origin = Vector2(226.0 - (level - 1) * 11.0, 482.0 + (level - 1) * 4.0)
	second_origin = Vector2(514.0 + (level - 1) * 14.0, 350.0 - (level - 1) * 10.0)
	align_out = [6.8, 6.35, 6.0][level - 1]
	high_bank = Rect2(614.0 + (level - 1) * 20.0, 242.0 - (level - 1) * 13.0, 158, 25)
	_ledge(Rect2(7, 523.0, 151.0, 27.0))
	_ledge(high_bank)
	first = _deck(first_origin, 140.0)
	second = _deck(second_origin, 140.0)
	_cue = AudioStreamPlayer2D.new()
	_cue.name = "VetaSonora"
	_cue.position = midpoint
	_cue.stream = TONE
	_cue.pitch_scale = 1.24
	_cue.volume_db = -17.5
	_cue.bus = &"Music"
	_cue.max_distance = 660.0
	add_child(_cue)
	stage.set_meta("route_feature_preview", position + Vector2(325, 600))
	stage.set_meta("route_choice_bounds", Rect2(position.x, high_bank.position.y, high_bank.end.x, 600 - high_bank.position.y))
	var sites: Dictionary = stage.get_meta("route_feature_pickups", {})
	sites[to_global(high_bank.position + Vector2(42.0, -49.0))] = "geoda"
	sites[to_global(high_bank.position + Vector2(124.0, -49.0))] = "eco de notas"
	stage.set_meta("route_feature_pickups", sites)
	stage.biome_respawned.connect(_on_respawn)


func _ledge(rect: Rect2) -> void:
	stage._add_platform(Rect2(position + rect.position, rect.size), false)
	var deck := stage.get_child(-1) as ForestPlatform
	deck.add_to_group("route_choice_support")
	# La repisa fija de observación precede a las piezas móviles en la ruta.
	stage.move_child(deck, get_index())


func _deck(at: Vector2, width: float) -> AnimatableBody2D:
	var deck := DECK.new()
	deck.amethyst = true
	deck.width = width
	deck.position = at
	add_child(deck)
	return deck


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or stage.completed:
		return
	var near := absf(to_local(hero.global_position).x - midpoint.x) < 730.0
	if not _seen and absf(hero.position.x - position.x) < 218.0 and absf(hero.position.y - 585.0) < 234.0:
		_seen = true
		stage.hint_requested.emit("La luz recorre la veta y junta las dos geodas. Mira el ciclo desde la repisa y cruza al encajar.")
	cycle = fposmod(cycle + delta / BEAT_SECONDS, CYCLE_BEATS)
	if not near:
		# El reloj musical no se sale de fase, pero no se animan cuerpos
		# ni se reconstruye el dibujo en cada fotograma lejos de Diego.
		_previous_aligned = false
		return
	_update_alignment()
	var aligned := alignment >= 0.999
	if aligned and not _previous_aligned and not hero.dead:
		_cue.play()
	_previous_aligned = aligned
	_display_clock -= delta
	if _display_clock <= 0.0:
		_display_clock = 1.0 / 20.0
		first.set_shine(alignment)
		second.set_shine(alignment)
		queue_redraw()


func _update_alignment() -> void:
	alignment = smoothstep(1.0, ALIGN_IN, cycle) * (1.0 - smoothstep(align_out, CYCLE_BEATS, cycle))
	var left_join := midpoint - Vector2(70.0, 0)
	var right_join := midpoint + Vector2(70.0, 0)
	first.position = first_origin.lerp(left_join, alignment)
	second.position = second_origin.lerp(right_join, alignment)


func _on_respawn(at: Vector2) -> void:
	if at.x <= position.x:
		_seen = false
	# El compás no se reinicia al reaparecer: evita separar música y veta.
	_cue.stop()
	_previous_aligned = alignment >= 0.999


func _draw() -> void:
	var seed := Vector2(167, 544)
	var prism := Vector2(midpoint.x, midpoint.y + 9.0)
	var far := Vector2(high_bank.position.x + 41.0, high_bank.position.y + 91.0)
	var trail := PackedVector2Array([seed, Vector2(first_origin.x, first_origin.y + 15.0),
		prism, Vector2(second_origin.x, second_origin.y + 15.0), far])
	draw_polyline(trail, Color("46335b"), 10.0, true)
	draw_polyline(trail, Color("9778b8"), 4.0, true)
	_crystal(seed + Vector2(0, 24), 47.0, 16.0, -0.22, AQUA)
	_crystal(seed + Vector2(-14, 29), 28.0, 10.0, 0.30, LILAC)
	_crystal(far + Vector2(0, 11), 38.0, 12.0, 0.19, LILAC)
	# Dos crestas recorren el mineral, independientemente del color. La
	# coincidencia deja un filo blanco entre las cubiertas y suena una nota.
	var length := 0.0
	for i in range(1, trail.size()):
		length += trail[i - 1].distance_to(trail[i])
	for offset: float in [0.0, 0.16]:
		var fraction := clampf((cycle - 0.55) / (ALIGN_IN - 0.55) - offset, 0.0, 1.0)
		if fraction > 0.0 and fraction < 1.0:
			var crest := _trail_point(trail, fraction * length)
			draw_circle(crest, 11.0, Color(AQUA, 0.27), true, -1.0, true)
			draw_circle(crest, 3.7, Color("edffff"), true, -1.0, true)
	if alignment > 0.94:
		draw_line(midpoint - Vector2(25, 1), midpoint + Vector2(25, -1), Color("e6ffff"),
			3.0, true)
		_crystal(prism + Vector2(0, 19), 17.0, 9.0, 0.0, AQUA)


func _crystal(at: Vector2, height: float, width: float, tilt: float, tint: Color) -> void:
	var crown := at + Vector2.from_angle(tilt - PI / 2.0) * height
	var face := PackedVector2Array([at + Vector2(-width * 0.72, 0), crown + Vector2(-width, 12),
		crown, crown + Vector2(width * 0.83, height * 0.26), at + Vector2(width * 0.81, -2.0)])
	var bounds := Rect2(at.x - width * 2.0, crown.y, width * 4.0, height + 1.0)
	ART.facet(self, face, bounds, ART.AMETHYST, tint.lightened(0.23), tint.darkened(0.52))
	draw_line(crown, at, Color(tint, 0.72), 1.7, true)


func _trail_point(trail: PackedVector2Array, remaining: float) -> Vector2:
	for i in range(1, trail.size()):
		var distance := trail[i - 1].distance_to(trail[i])
		if remaining <= distance:
			return trail[i - 1].lerp(trail[i], remaining / distance)
		remaining -= distance
	return trail[-1]
