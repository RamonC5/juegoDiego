extends Node2D
## Dos bandas de marea pulsadas en volumen real; ningún movimiento asignado
## a Diego. La misma consulta current_at gobierna partículas y física.
var water: CoralWater
var ranges: Array[Vector4]=[]
var slots: Array[int]=[]
var jet_slots: Array[int]=[]
var clock := 0.0
var cycles := 0
var _phase := 0.0
const PERIOD:=5.6

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_PAUSABLE
	process_physics_priority=-16
	add_to_group(&"coral_expansion_current")
	for band:Vector4 in ranges:
		slots.append(water.flow_bands.size())
		water.flow_bands.append(band)
	_sync()

func _sync() -> void:
	for i in slots.size():
		var band:=ranges[i]
		var strength:=sin(clock*TAU/PERIOD+float(i)*PI+_phase)
		water.flow_bands[slots[i]]=Vector4(band.x,band.y,band.z*strength,band.w*strength)
	for i in jet_slots.size():
		var jet:=water.outlets[jet_slots[i]]
		jet.w=clock+float(i)*1.9-float(water.get("_time"))
		water.outlets[jet_slots[i]]=jet

func _physics_process(delta:float) -> void:
	if not is_instance_valid(water.watcher) or absf(water.watcher.global_position.x-water.global_position.x-water.width*.5)>water.width*.5+1100.0:return
	var before:=fposmod(clock,PERIOD)
	clock+=delta
	if fposmod(clock,PERIOD)<before:cycles+=1
	_sync()

func reset_route(at:Vector2)->void:
	if water.global_position.x+water.width<at.x:return
	clock=0.0
	cycles=0
	_sync()
