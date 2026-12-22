extends ForestThrowTarget
## Pedal de heliostato: un aterrizaje orienta el espejo. No usa diana, golpes,
## munición ni colisión de proyectil; solo se conserva el ID de la estación.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const VIS := preload("res://game/features/levels/biomes/solar_ruins_art.gd")
const HALF := 45.0
const GATE := preload("res://game/features/levels/biomes/sun_gate.gd")
const EDGE := Color("74483b")
const BRASS := Color("d6954b")
const SUN := Color("ffe6a0")
const LENS := preload("res://game/features/levels/biomes/solar_lens.gd")
const CENTER := Vector2(25, -77)
var _face: LENS

var stage: ForestStage
var _receiver := Vector2.ZERO
var _above := false
var _seen := false
var _mirror := 0.0


func _ready() -> void:
	position = definition.pine_position + Vector2(0, 26)
	collision_layer = 0
	collision_mask = 0
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_face = LENS.new(stage, CENTER, 0)
	add_child(_face)
	# La práctica conserva la lente histórica. En las aventuras reales
	# mostramos el mismo espejo raster que en las cámaras ópticas.
	if _ruins_finish():
		_face.hide()
		_face.set_process(false)
	for gate in stage.DEFINITION.root_gates:
		for station in gate.stations:
			if station.mechanism_id == definition.mechanism_id:
				_receiver = gate.position + GATE.SOCKET - position
				break
	queue_redraw()


func _ruins_finish() -> bool:
	return is_instance_valid(stage) and stage._authored_campaign \
		and stage.DEFINITION.world_id == "world_03" and stage.DEFINITION.level_number in [1,2,3]


func _reduced_finish() -> bool:
	var hero := stage.player
	var host := stage.get_parent()
	return (is_instance_valid(hero) and hero.reduced_actor_motion) or \
		(is_instance_valid(host) and "settings" in host and is_instance_valid(host.settings) and host.settings.menu_reduced_motion)


func _physics_process(delta: float) -> void:
	if not active:
		if _mirror < 1.0:
			_mirror = minf(1.0, _mirror + delta * 4.0)
			queue_redraw()
		return
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		_above = false
		return
	if absf(hero.position.x - position.x) < 225.0 and absf(hero.position.y - position.y) < 175.0 and not _seen:
		_seen = true
		stage.hint_requested.emit("HELIOSTATO · Salta y aterriza sobre el pedal de bronce para girar el espejo.")
	var in_column := absf(hero.position.x - position.x) <= HALF
	if not in_column:
		_above = false
		return
	var height := position.y - hero.position.y
	if not hero.is_on_floor():
		if height > 27.0:
			_above = true
		return
	if _above and absf(height) < 6.0:
		break_apart()
		activated.emit(definition.mechanism_id)
	_above = false


func receive_thrown_hit(_object: ThrowableObject) -> void:
	# El peso de Diego sobre el pedal acciona el espejo; lanzar no hace nada.
	pass


func break_apart() -> void:
	active = false
	_above = false
	queue_redraw()


func reset_to_intact() -> void:
	active = true
	_above = false
	_seen = false
	_mirror = 0.0
	queue_redraw()


func restore_activated() -> void:
	break_apart()
	_mirror = 1.0


func _draw() -> void:
	var pedal_y := -10.0 + 8.0 * _mirror
	var lens := CENTER
	# Pieza baja, con remaches legibles sobre arena, y espejo engastado en latón.
	var stalk := PackedVector2Array([Vector2(12, pedal_y + 4), Vector2(20, -70),
		Vector2(31, -71), Vector2(35, pedal_y + 4)])
	ART.facet(self, stalk, Rect2(11, -71, 24, 76), ART.BRONZE, Color("e7bc6c"), Color("764f41"))
	ART.slab(self, Rect2(-HALF, -4.0, HALF * 2.0, 5.0), ART.BRONZE, Color("885843"))
	var tread := PackedVector2Array([Vector2(-HALF + 5, pedal_y), Vector2(HALF - 5, pedal_y),
		Vector2(HALF - 11, pedal_y - 10), Vector2(-HALF + 11, pedal_y - 10)])
	ART.facet(self, tread, Rect2(-HALF + 5, pedal_y - 10, (HALF - 5) * 2.0, 10.0),
		ART.BRONZE, Color("fff3ca"), Color("ad6d43"))
	draw_line(Vector2(-HALF + 12.0, pedal_y - 8), Vector2(HALF - 12.0, pedal_y - 8), SUN, 1.7, true)
	ART.prop(self, ART.PEDAL, Vector2(-15, pedal_y - 10), 42,
		Color.WHITE if active else Color("c0a08c"))
	_face.indicate(active, not active, 0.0)
	if _ruins_finish():
		var normal := (_receiver-lens).angle() - (1.0-_mirror)*0.38 if _receiver != Vector2.ZERO else -PI/2.0
		VIS.mirror(self,lens,normal,0,not active,0.0,active,lens.y)
	if not active and _receiver != Vector2.ZERO:
		var lit := lens.lerp(_receiver, _mirror)
		if _mirror > 0.02:
			if _ruins_finish():
				VIS.beam(self,lens,lit,0.0 if _reduced_finish() else _mirror*2.0,true,1.0,false,false)
			else:
				draw_line(lens, lit, Color(1.0, 0.74, 0.33, 0.30), 14.0, true)
				draw_line(lens, lit, SUN, 3.0, true)
