extends Node2D
## Prensa de sillería con volumen sólido y retén de seguridad. Si la
## trayectoria de cierre toca la cápsula, conserva el hueco; jamás aplasta.
const VIS:=preload("res://game/features/levels/biomes/solar_ruins_art.gd")
const H:=318.0
const W:=64.0
var stage:ForestStage
var manual:=false
var offset:=0.0
var open_progress:=0.0
var pressure:=0.0
var clock:=0.0
var hold:=0.0
var collision:CollisionShape2D
var _shape:RectangleShape2D
var _sweep:=RectangleShape2D.new()

func _ready()->void:
	process_mode=Node.PROCESS_MODE_PAUSABLE
	process_physics_priority=-12
	z_index=-1
	var body:=StaticBody2D.new()
	body.collision_layer=1
	body.collision_mask=0
	collision=CollisionShape2D.new()
	_shape=RectangleShape2D.new()
	collision.shape=_shape
	body.add_child(collision)
	add_child(body)
	stage.biome_respawned.connect(_reset)
	_reset(Vector2.ZERO)

func _reset(_at:Vector2)->void:
	clock=offset
	hold=0.0
	pressure=0.0
	open_progress=0.0
	_sync_leaf()
	queue_redraw()

func _sync_leaf()->void:
	var remaining:=H*(1.0-open_progress)
	_shape.size=Vector2(W,maxf(0.5,remaining))
	collision.position=Vector2(0,-H+remaining*0.5)
	collision.set_deferred("disabled",remaining<1.0)

func _blocked(next:float)->bool:
	var depth:=H*(1.0-next)
	_sweep.size=Vector2(W+10,depth+6.0)
	var query:=PhysicsShapeQueryParameters2D.new()
	query.shape=_sweep
	query.collision_mask=2
	query.transform=Transform2D(0.0,to_global(Vector2(0,-H+depth*0.5)))
	return not get_world_2d().direct_space_state.intersect_shape(query,4).is_empty()

func _physics_process(delta:float)->void:
	var hero:=stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed or absf(hero.global_position.x-global_position.x)>1100:
		return
	clock+=delta
	var at:=to_local(hero.global_position)
	var want:=0.0
	if manual:
		var pressed:=hero.is_on_floor() and hero.controls.held(&"crouch") and absf(at.y)<9.0 and absf(absf(at.x)-108.0)<=45.0
		pressure=move_toward(pressure,1.0 if pressed else 0.0,delta*(1.65 if pressed else 2.4))
		if pressure>=1.0:
			hold=3.6
		else:
			hold=maxf(0.0,hold-delta)
		want=1.0 if hold>0.0 else 0.0
	else:
		var cycle:=fposmod(clock,4.6)
		want=1.0 if cycle>=1.25 and cycle<3.65 else 0.0
		pressure=clampf(cycle/1.25,0,1) if cycle<1.25 else 1.0-want
	var next:=move_toward(open_progress,want,delta*1.25)
	if next<open_progress and _blocked(next):
		next=open_progress
	if not is_equal_approx(next,open_progress):
		open_progress=next
		_sync_leaf()
	queue_redraw()

func _draw()->void:
	VIS.lens_lift(self,Vector2(0,-open_progress*H-13),Vector2(0,-H-34),Vector2(-74,-H*.80+open_progress*H*.54),open_progress>0.98,pressure,55)
	VIS.gate(self,Rect2(-W*.5,-H,W,H),open_progress,2,open_progress>0.98)
	if manual:
		for x:float in [-108.0,108.0]:
			VIS.plate(self,Vector2(x,0),43.0,pressure,hold>0.0,2,&"hold")
