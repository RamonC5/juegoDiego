extends "res://game/features/levels/biomes/working_transport.gd"
## Soporte verdadero de las tolvas, losas de peso y tornos V4. El cuerpo,
## la carrera y el canto visible son los mismos durante todo el viaje.
const VIS := preload("res://game/features/levels/biomes/solar_ruins_art.gd")
const V2 := preload("res://game/features/levels/biomes/solar_ruins_v2_art.gd")
var mode := "G"
var phase_offset := 0.0
var group_x := 0.0
var pit_y := 720.0
var progress := 0.0
var pressure := 0.0
var hold := 0.0
var loaded := false
var warning := false
var _reduced := false

func _ready() -> void:
	super._ready()
	reset_cycle()

func reset_cycle() -> void:
	elapsed = phase_offset
	progress = _cyclic_amount() if mode in ["G","E"] else 0.0
	pressure = 0.0
	hold = 0.0
	loaded = false
	position = definition.start_position.lerp(definition.end_position,progress)
	reset_physics_interpolation()
	queue_redraw()

func _cyclic_amount() -> float:
	var low := definition.stop_seconds
	var travel := definition.travel_seconds
	var high := 0.82 if mode == "G" else low
	var t := fposmod(elapsed,low+high+travel*2.0)
	warning = t < low
	if t < low:
		return 0.0
	if t < low+travel:
		return smoothstep(0.0,1.0,(t-low)/travel)
	if t < low+travel+high:
		return 1.0
	return 1.0-smoothstep(0.0,1.0,(t-low-travel-high)/travel)

func _physics_process(delta:float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed or absf(hero.position.x-group_x)>1700.0:
		return
	loaded = carries(hero)
	var host := stage.get_parent()
	_reduced = hero.reduced_actor_motion or (is_instance_valid(host) and "settings" in host and is_instance_valid(host.settings) and host.settings.menu_reduced_motion)
	var before := progress
	var pressing := loaded and hero.controls.held(&"crouch")
	match mode:
		"G","E":
			elapsed += delta
			progress = _cyclic_amount()
		"S":
			# Cede cuando soporta el peso, no al pisar un sensor lejano.
			if loaded:
				hold = 0.34
			else:
				hold=maxf(0.0,hold-delta)
			progress=move_toward(progress,1.0 if loaded or hold>0.0 else 0.0,delta*(0.78 if loaded else 0.60))
		"T":
			pressure=move_toward(pressure,1.0 if pressing else 0.0,delta*3.2)
			if pressing:
				hold=2.7
				progress=move_toward(progress,1.0,delta/definition.travel_seconds)
			else:
				hold=maxf(0.0,hold-delta)
				if hold<=0.0:
					progress=move_toward(progress,0.0,delta/(definition.travel_seconds+0.65))
	position=definition.start_position.lerp(definition.end_position,progress)
	if absf(hero.position.x-position.x)<1250 and (mode in ["G","T"] or not is_equal_approx(before,progress)):
		queue_redraw()

func _draw() -> void:
	if definition==null:
		return
	var w:=definition.width*0.5
	if mode=="G":
		# El chorro no es un rectángulo de arena flotante: nace de
		# una garganta anclada en el fondo, se ensancha irregularmente
		# al bajar y se estrecha en la propia bandeja que transporta.
		var depth:=maxf(48.0,pit_y-position.y)
		var foot:=Rect2(-w-12,depth,w*2+24,18)
		VIS.stone(self,foot,Color("a98269"),0.36)
		ART.prop(self,ART.PISTON,Vector2(0,depth-22),56,Color("bc946a"))
		var plume:=PackedVector2Array([Vector2(-w*.54,22),Vector2(w*.54,22),
			Vector2(w*.49,depth*.34+10),Vector2(w*.67,depth*.56),
			Vector2(w*.86,depth*.78),Vector2(w*1.04,depth),Vector2(-w*1.04,depth),
			Vector2(-w*.81,depth*.81),Vector2(-w*.63,depth*.57),Vector2(-w*.45,depth*.35+8)])
		VIS.sand_surface(self,plume,VIS._bounds(plume),Color("ffe2b7"),Color("a87a57"))
		for i in 12:
			var f:=float(i)/11.0
			var lift:=fposmod(elapsed*(0.6+f*.23)+f,1.0) if not _reduced else f
			var y:=lerpf(depth-10,23,lift)
			var x:=sin(f*TAU*3.0)*lerpf(w*.71,w*.36,lift)
			draw_circle(Vector2(x,y),1.2+f*1.25,Color(1.0,.84,.57,.53))
	_draw_sun(w)
	if mode=="T":
		# Pedal empotrado en la cubierta, con el gesto grabado en el metal.
		VIS.plate(self,Vector2(0,12),minf(w-13,45),pressure,progress>0.01,2,&"hold")
	elif mode=="S":
		ART.prop(self,ART.WEIGHT,Vector2(0,47),40,Color("d4b895") if loaded else Color("aa8870"))
