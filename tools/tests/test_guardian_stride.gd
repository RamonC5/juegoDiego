extends SceneTree
## Recorrido controlado de la malla de juego a velocidad constante (30/60).
## Se miden vértices pintados locales, no el paseo de la raíz ni solo uniformes.
const ACTOR := preload("res://game/features/bosses/guardian_actor.gd")
# [brazo/ala, pie/pala, apoyo contrario] en la celda base del atlas HD.
const PROBES := {
	"nudor":[Vector2(184,198),Vector2(169,236),Vector2(82,236)],
	"corazan":[Vector2(40,181),Vector2(96,230),Vector2(174,230)],
	"escaral":[Vector2(38,69),Vector2(33,226),Vector2(114,226)],
	"ventisquin":[Vector2(137,155),Vector2(162,230),Vector2(57,232)],
	"amatista":[Vector2(224,147),Vector2(125,227),Vector2(79,227)],
	"manglon":[Vector2(189,194),Vector2(182,238),Vector2(104,236)],
	"alisol":[Vector2(213,207),Vector2(124,229),Vector2(65,227)],
	"calderon":[Vector2(133,188),Vector2(159,236),Vector2(60,234)],
}
var failures := 0
var checks := 0

func _initialize() -> void: _run.call_deferred()

func _test(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _run() -> void:
	var all := {}
	for hz in [30,60]:
		Engine.physics_ticks_per_second = hz
		for id: String in PROBES:
			var body := Node2D.new()
			root.add_child(body)
			var actor := ACTOR.new()
			body.add_child(actor)
			actor.setup(id)
			var end_phase: float = _trial(body,actor,hz,false)
			var reduced_phase: float = _trial(body,actor,hz,true)
			_test(absf(end_phase-reduced_phase)<.004,id+" reduce amplitud, no distancia")
			if hz==30: all[id]=end_phase
			else: _test(absf(all[id]-end_phase)<.006,id+" misma zancada a 30 y 60")
			body.free()
	print("ZANCADA: %d comprobaciones, %d fallos" % [checks,failures])
	quit(1 if failures>0 else 0)

func _trial(body: Node2D,actor: ACTOR,hz: int,reduced: bool) -> float:
	var id := actor.guardian_id
	var dt:=1.0/float(hz)
	body.position=Vector2(100,300)
	actor.perform("idle",1,0,reduced)
	var rig := actor.rig
	var r := str(hz)+"/"+str(reduced)+" "+id
	var span: Array[Rect2]=[]
	for p: Vector2 in PROBES[id]: span.append(Rect2(rig.painted_point(p),Vector2.ZERO))
	var max_gap := 0.
	for i in range(1,2*hz+1):
		# La raíz se mueve en el padre como Nudor, Escaral y Ventisquín.
		body.position.x -= 162.0*dt
		actor.perform("idle",1,float(i)*dt,reduced)
		for j in 3:
			var p: Vector2 = PROBES[id][j]
			span[j]=span[j].expand(rig.painted_point(p))
		var p1: Vector2=PROBES[id][1]
		var p2: Vector2=PROBES[id][2]
		max_gap=maxf(max_gap,absf((rig.painted_point(p1)-rig.painted_point(p2)).y-(p1.y-p2.y)*rig.actor.scale.y))
	var phase := rig.stride.phase
	_test(rig.stride.drive>.5,r+" avance del cuerpo acciona el rig")
	_test(span[1].size.length()>1.5 and span[2].size.length()>1.5,r+" ambos apoyos se mueven en el raster")
	_test(max_gap>.6,r+" despegue y apoyo no son iguales")
	# Voladores: el estímulo funcional de alas es un vuelo, no caminar por el suelo.
	var wing_range := Rect2()
	if id in ["amatista","alisol"]:
		for i in range(1,hz+1):
			body.position += Vector2(-60,-65)*dt
			actor.perform("warn",1,i*dt,reduced,false,"listen",8.0)
			var wing: Vector2=rig.painted_point(PROBES[id][0])
			wing_range=Rect2(wing,Vector2.ZERO) if i==1 else wing_range.expand(wing)
		_test(wing_range.size.length()>2.2,r+" batida localizada con traslación aérea")
	else:
		_test(span[0].size.length()>.55,r+" gesto complementario en brazo/cuernos/pinzas")
	var before := rig.stride.phase
	for i in range(1,hz+1):
		actor.perform("idle",1,2.1+i*dt,reduced)
	_test(is_equal_approx(before,rig.stride.phase) and rig.stride.drive<.01,r+" parado no avanza ni vibra la zancada")
	var snap_a := rig.actor.pose_angles.duplicate()
	var snap_d := rig.actor.pose_offsets.duplicate()
	actor.perform("idle",1,3.1,reduced)
	_test(snap_a==rig.actor.pose_angles and snap_d==rig.actor.pose_offsets,r+" pausa no adelanta el rig")
	actor.scale.x=-1.
	for i in range(1,hz+1):
		body.position.x+=140.0*dt
		actor.perform("idle",1,3.1+i*dt,reduced)
	_test(rig.stride.heading>.95,r+" al andar hacia el espejo conserva el sentido del apoyo")
	body.position+=Vector2(450,-500)
	actor.perform("idle",1,4.2,reduced)
	_test(rig.stride.drive==0 and rig.stride.phase==0,r+" reubicar no inventa pasos")
	actor.perform("open",1,.2,reduced)
	var point :=actor.weak_point_local()
	actor.perform("open",1,.7,reduced)
	_test(point==actor.weak_point_local() and actor.visual_bounds_local().has_point(point),r+" cierre estable y dentro de la silueta")
	return phase
