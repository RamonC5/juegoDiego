extends Node2D
## Planeo opcional de Islas del Cielo. Solo se abre al saltar de una aerolita;
## las cintas nunca alteran el camino de tierra, las llaves o los ascensores.
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const SINK_SPEED := 92.0
const GLIDE_SECONDS := 2.1
const CORD := Color("684c40")
const LINEN := Color("ffe7bd")
const ROSE := Color("d57452")
const STEEL := Color("718a9f")

var stage: ForestStage
var school: ForestMovingPlatform
var flow: Array[Rect2] = []
var landing := Rect2()
var plume := Vector2.ZERO
var hero: DiegoPlayer
var _canopy: Node2D
var opened := false
var _remaining := 0.0
var _age := 0.0
var _visited := 0
var _taught := false
var _clock := 0.0
var _bank := 0.0


static func install(level: ForestStage) -> void:
	var course := new()
	course.name = "SkyKiteCourse"
	course.stage = level
	if level.DEFINITION.level_number == 1:
		for deck in level.moving_platforms:
			if deck.visible and deck.get("profile") == &"sail":
				course.school = deck
				break
	else:
		for item in level.get_children():
			if item is ForestMovingPlatform and item.is_in_group("route_choice_support"):
				course.school = item
				break
	if not is_instance_valid(course.school):
		course.free()
		return
	var end_x := course.school.definition.end_position.x
	match level.DEFINITION.level_number:
		1:
			# Sobre la isla inicial: un fallo devuelve a tierra desde poca altura.
			course.landing = Rect2(end_x + 356, 514, 200, 30)
			course.plume = Vector2(end_x + 321, 409)
		2:
			# Dos corrientes pequeñas entre las cubiertas existentes y la orilla.
			course.flow.assign([Rect2(end_x + 58, 258, 105, 166),
				Rect2(end_x + 176, 236, 97, 158)])
			course.landing = Rect2(end_x + 245, 408, 113, 26)
			course.plume = Vector2(end_x + 261, 220)
		3:
			# La segunda ráfaga corta pasa por encima de la repisa de 7-3.
			course.flow.assign([Rect2(end_x + 83, 242, 98, 147),
				Rect2(end_x + 222, 189, 113, 130)])
			course.landing = Rect2(end_x + 369, 335, 140, 18)
			course.plume = Vector2(end_x + 365, 188)
	level._add_platform(course.landing, false)
	level.add_child(course)
	level.set_meta(&"route_feature_preview", Vector2(end_x + 45.0, 600.0))
	# El planificador reasigna un ID histórico: no añade una pieza a la fase.
	var rewards: Dictionary = level.get_meta(&"route_feature_pickups", {})
	rewards[course.plume] = "planeo" if course.flow.is_empty() else "ráfaga de cometa"
	level.set_meta(&"route_feature_pickups", rewards)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# Después de la columna y de su plataforma, antes de la gravedad de Diego.
	process_physics_priority = -4
	z_index = -2
	_canopy = Node2D.new()
	_canopy.z_index = 4
	_canopy.draw.connect(_draw_canopy)
	add_child(_canopy)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(hero):
		if not is_instance_valid(stage.player):
			return
		hero = stage.player
		hero.jumped.connect(_from_platform)
		hero.controls.virtual_reset.connect(_finish)
		stage.biome_respawned.connect(func(_at: Vector2): _finish())
	var at := stage.to_local(hero.global_position)
	var near := absf(at.x - school.position.x) < 875.0 or absf(at.x - landing.get_center().x) < 820.0
	if near:
		_clock = fposmod(_clock + delta, TAU * 8.0)
		queue_redraw()
		if not _taught and at.x >= school.position.x - 150.0 and at.x <= school.position.x + 80.0 				and absf(at.y - school.position.y) < 145.0:
			_taught = true
			var tip := "COMETA · Salta desde la vela y mantén el salto para planear. Suelta para bajar."
			if not flow.is_empty():
				tip += " Sigue las cintas para ganar altura."
			stage.hint_requested.emit(tip)
	if _remaining <= 0.0:
		return
	var stop := hero.dead or hero.celebrating or hero.is_on_floor() or hero.is_on_ceiling() 		or hero.controls.swimming or is_instance_valid(hero.attached_vine) 		or is_instance_valid(hero.held_object) or hero.motion_state == &"hurt"
	if stop or not hero.controls.jump_hold():
		_finish()
		return
	_age += delta
	_remaining -= delta
	if _remaining <= 0.0:
		_finish()
		return
	opened = _age >= 0.18
	if not opened:
		return
	var target := SINK_SPEED
	for index in flow.size():
		var jet := flow[index]
		if not jet.has_point(at):
			continue
		var side := smoothstep(0.0, 25.0, minf(at.x - jet.position.x, jet.end.x - at.x))
		var top := smoothstep(jet.position.y, jet.position.y + 44.0, at.y)
		target = minf(target, lerpf(SINK_SPEED, -196.0, top * side))
		if (_visited & (1 << index)) == 0:
			_visited |= 1 << index
			_remaining += 0.45
	# No borra el impulso del salto ni teletransporta. La vela solo recorta
	# la caída cada paso; al salir de una corriente conserva la velocidad.
	var pre_gravity := target - hero.tuning.gravity * delta
	if hero.velocity.y > pre_gravity:
		hero.velocity.y = move_toward(hero.velocity.y, pre_gravity, delta * 4800.0)
	_bank = move_toward(_bank, hero.controls.horizontal(), delta * 6.0)
	_canopy.position = at
	_canopy.queue_redraw()


func _from_platform() -> void:
	if not hero.controls.jump_hold() or hero.jumps_used != 1 or is_instance_valid(hero.held_object):
		return
	# Solo las velas señalizadas de la ruta opcional entregan la cometa.
	# Así las aerolitas del recorrido de llaves conservan su curva de salto.
	if school.carries(hero):
		_age = 0.0
		_remaining = GLIDE_SECONDS
		_visited = 0


func _finish() -> void:
	_remaining = 0.0
	_age = 0.0
	_bank = 0.0
	opened = false
	if is_instance_valid(_canopy):
		_canopy.queue_redraw()


func _draw_canopy() -> void:
	if not opened:
		return
	# Dos paños triangulares de la misma tela pintada que la aerolita.
	var center := Vector2(_bank * 17.0, -169.0)
	var peak := center + Vector2(_bank * 12.0, -30)
	var right := center + Vector2(63, 10 + _bank * 10.0)
	var left := center + Vector2(-64, 10 - _bank * 10.0)
	var body := center + Vector2(0, 19)
	var area := Rect2(center.x - 68, center.y - 30, 136, 55)
	ART.facet(_canopy, PackedVector2Array([peak, left, body]), area, ART.SAILCLOTH,
		LINEN, Color("c1885f"))
	ART.facet(_canopy, PackedVector2Array([peak, body, right]), area, ART.SAILCLOTH,
		Color("fff3d4"), Color("d4a777"))
	_canopy.draw_polyline(PackedVector2Array([left, peak, right, body, left]), CORD, 2.7, true)
	_canopy.draw_line(peak, body, Color("b27951"), 1.9, true)
	# Las líneas llegan a las manos abiertas de la pose aérea, no a la
	# cabeza. Desplazar levemente el apoyo al cambiar el lado de Diego.
	var hand_left := Vector2(-32, -53.0 - hero.facing * 6.0)
	var hand_right := Vector2(32, -53.0 + hero.facing * 6.0)
	_canopy.draw_line(left, hand_left, Color("9b7256"), 1.9, true)
	_canopy.draw_line(right, hand_right, Color("9b7256"), 1.9, true)
	_canopy.draw_circle(hand_left, 2.3, CORD, true, -1.0, true)
	_canopy.draw_circle(hand_right, 2.3, CORD, true, -1.0, true)

	var tail := PackedVector2Array([right, right + Vector2(15, 3), right + Vector2(30, 7 + sin(_clock * 2.0) * 7.0),
		right + Vector2(44, 13 + sin(_clock * 2.0 + 1.1) * 7.0)])
	_canopy.draw_polyline(tail, ROSE, 4.2, true)


func _draw() -> void:
	if not is_instance_valid(school):
		return
	var end := school.definition.end_position
	_windsock(Vector2(end.x + 101, 600), -66.0, 0.0)
	_windsock(Vector2(landing.end.x - 18.0, landing.position.y), -53.0, 1.25)
	for index in flow.size():
		var jet := flow[index]
		var floor_x := jet.get_center().x - 23.0
		# Bocas visibles ancladas a la bancada. Solo el cauce superior
		# sostiene tela; no empuja al personaje que anda por debajo.
		ART.slab(self, Rect2(floor_x - 17, 586, 34, 13), ART.IRON, STEEL)
		draw_arc(Vector2(floor_x, 594), 14, PI, TAU, 15, Color("c5d6e0"), 2.2, true)
		for j in 3:
			draw_line(Vector2(floor_x + j * 7 - 8, 586), Vector2(floor_x + j * 7 - 8, 593), Color("526076"), 2.0, true)
		for strand in 3:
			var ribbon := PackedVector2Array()
			for i in 14:
				var p := float(i) / 13.0
				var x := lerpf(floor_x, jet.get_center().x + 5.0, p)
				ribbon.append(Vector2(x + (strand - 1) * 24.0 * p
					+ sin(_clock * 2.2 + p * 8.0 + strand * 2.5) * 9 * p,
					lerpf(581.0, jet.position.y + strand * 15.0, p)))
			draw_polyline(ribbon, Color("ebfbff86"), 2.4, true)
		for i in 5:
			var phase := fposmod(_clock * 0.6 + i * 0.257, 1.0)
			var at := Vector2(floor_x + phase * 25.0 + 19.0 * sin(i * 5 + phase * 6.0), lerpf(565.0, jet.position.y, phase))
			draw_line(at + Vector2(-3, 10), at, Color(0.95, 0.98, 1.0, sin(phase * PI) * 0.78), 2.0, true)


func _windsock(base: Vector2, height: float, phase: float) -> void:
	var top := base + Vector2(0, height)
	draw_line(base, top, CORD, 4.3, true)
	draw_line(base - Vector2(1.7, 0), top - Vector2(1.7, 0), Color("c0a08a"), 1.2, true)
	ART.rivet(self, top, 3.4, LINEN)
	var end := top + Vector2(45, 10.0 + sin(_clock * 3.0 + phase) * 6)
	var textile := PackedVector2Array([top + Vector2(2, 1), end,
		end + Vector2(-2, 10), top + Vector2(2, 15)])
	ART.facet(self, textile, Rect2(top.x, top.y, 47, 28), ART.SAILCLOTH, ROSE, Color("b26453"))
