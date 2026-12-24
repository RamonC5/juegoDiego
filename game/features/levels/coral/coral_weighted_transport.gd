extends "res://game/features/levels/coral/coral_surface_transport.gd"
## Cubierta física de boya o contrapeso unido a una segunda cesta.
## Los pies transportados por Godot son la única fuente de carga.
const ANCHOR_ART := preload("res://game/assets/textures/environments/costa_de_coral/ancla_v002.webp")
var companion: Node2D
var amplitude := 15.0
var displacement := 0.0
var load_rate := 0.0
var load_samples := 0
var _tether: Line2D
var _anchor: Sprite2D
var _anchor_at := Vector2.ZERO

func _ready() -> void:
	super._ready()
	add_to_group(&"coral_expansion_weighted")
	if floats:
		# La embarcación nunca se eleva por encima del agua. El cabo queda
		# anclado al lecho físico (plano posterior, no un obstáculo falso).
		_anchor_at = Vector2(global_position.x, _floor_at(global_position.x)-27.0)
		_anchor = Sprite2D.new()
		_anchor.texture=ANCHOR_ART
		_anchor.scale=Vector2.ONE*94.0/float(ANCHOR_ART.get_height())
		_anchor.z_index=-5
		_anchor.modulate=Color(.44,.67,.67,.88)
		add_child(_anchor)
		_anchor.top_level=true
		_anchor.global_position=_anchor_at-Vector2(0,42)
		_tether=Line2D.new()
		_tether.top_level=true
		_tether.z_index=-4
		_tether.width=4.0
		_tether.default_color=Color(.46,.51,.40,.86)
		add_child(_tether)
		_update_tether()

func _update_tether() -> void:
	if not is_instance_valid(_tether):return
	var bow:=to_global(Vector2(0,18))
	var anchor:=_anchor_at-Vector2(0,75)
	_tether.points=PackedVector2Array([bow,bow.lerp(anchor,.50)+Vector2(9,0),anchor])

func _physics_process(delta:float) -> void:
	if not is_instance_valid(stage) or not is_instance_valid(stage.player):return
	var hero:=stage.player
	if absf(hero.global_position.x-global_position.x)>1600.0 and absf(displacement)<.05:return
	var loaded:=carries(hero)
	var other_loaded:bool=is_instance_valid(companion) and (companion as ForestMovingPlatform).carries(hero)
	var target:=1.0 if loaded else (-1.0 if other_loaded and not floats else 0.0)
	if loaded:load_samples+=1
	load_rate=move_toward(load_rate,target,delta*2.35)
	displacement=move_toward(displacement,load_rate*amplitude,delta*(42.0 if floats else 125.0))
	heave_clock=fposmod(heave_clock+delta,TAU*8.0)
	var contact_offset:=clampf((hero.global_position.x-global_position.x)/maxf(1.0,definition.width*.5),-1.0,1.0) if loaded else 0.0
	trim=move_toward(trim,contact_offset,delta*2.8)
	var angle:=0.0
	var y:=definition.start_position.y+displacement
	if floats:
		angle=clampf(trim*.034+sin(heave_clock*1.72)*.007,-.041,.041)
		y=minf(CoralWater.BEACH_SURFACE-4.0,y+sin(heave_clock*1.72)*1.5)
	transform=Transform2D(angle,Vector2(definition.start_position.x,y))
	_update_landings()
	_update_tether()
	queue_redraw()

func reset_cycle() -> void:
	super.reset_cycle()
	displacement=0.0
	load_rate=0.0
	load_samples=0
	_update_tether()
