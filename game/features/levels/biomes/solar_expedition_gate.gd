extends Node2D
## Hoja de piedra local de la expedición superior. No es una llave
## de campaña: ambos caminos se reúnen antes de la misión histórica.
const ART := preload("res://game/features/levels/biomes/solar_ruins_art.gd")
const HEIGHT := 374.0
const WIDTH := 64.0
var stage: ForestStage
var floor_y := 0.0
var left_pad := Vector2.ZERO
var right_pad := Vector2.ZERO
var symbol := 0
var open_progress := 0.0
var pressure := 0.0
var opened := false
var _shape: RectangleShape2D
var _collision: CollisionShape2D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	var body := StaticBody2D.new()
	body.name = "SolarRoofDoorBody"
	body.collision_layer = 1
	body.collision_mask = 0
	_collision = CollisionShape2D.new()
	_shape = RectangleShape2D.new()
	_shape.size = Vector2(WIDTH,HEIGHT)
	_collision.shape = _shape
	body.add_child(_collision)
	add_child(body)
	z_index = -1
	_update_leaf()
	stage.biome_respawned.connect(_reset_for_respawn)
	queue_redraw()


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		return
	if not opened:
		var at := to_local(hero.global_position)
		var is_pressing := hero.is_on_floor() and hero.controls.held(&"crouch") and (
			(absf(at.x-left_pad.x) <= 55.0 and absf(at.y-left_pad.y) <= 8.0)
			or (absf(at.x-right_pad.x) <= 55.0 and absf(at.y-right_pad.y) <= 8.0))
		var next := move_toward(pressure,1.0 if is_pressing else 0.0,delta * (1.55 if is_pressing else 2.4))
		if next != pressure:
			pressure = next
			queue_redraw()
		if pressure >= 1.0:
			opened = true
	if opened and open_progress < 1.0:
		open_progress = move_toward(open_progress,1.0,delta * 1.30)
		_update_leaf()
		queue_redraw()


func _update_leaf() -> void:
	var remaining := HEIGHT * (1.0-open_progress)
	_shape.size = Vector2(WIDTH,maxf(0.5,remaining))
	_collision.position = Vector2(WIDTH*0.5,floor_y-HEIGHT+remaining*0.5)
	_collision.set_deferred("disabled",open_progress >= 1.0)


func _reset_for_respawn(at: Vector2) -> void:
	if at.x <= position.x:
		opened = false
		pressure = 0.0
		open_progress = 0.0
		_update_leaf()
		queue_redraw()


func _draw() -> void:
	# La guía y la hoja usan la misma altura física. La talla y el
	# indicador del disco se ven también con sonido y color reducidos.
	var anchor := Vector2(WIDTH*0.5,floor_y-open_progress*HEIGHT-13.0)
	var pulley := Vector2(WIDTH*0.5,floor_y-HEIGHT-32.0)
	var weight := Vector2(-64.0,floor_y-HEIGHT*0.80+open_progress*HEIGHT*0.54)
	ART.lens_lift(self,anchor,pulley,weight,open_progress>=1.0,pressure,50.0)
	ART.gate(self,Rect2(0,floor_y-HEIGHT,WIDTH,HEIGHT),open_progress,symbol,opened)
	for pad: Vector2 in [left_pad,right_pad]:
		ART.plate(self,pad,46.0,pressure,opened or pressure>0.0,symbol,&"hold")
