extends "res://tools/tests/test_forest_fauna_v5_pursuit.gd"
## V8: margen de reacción real sobre la reducción V6. Contrastar el mismo conductor
## y las mismas plazas en el árbol de referencia y el candidato, sin
## invocar métodos privados de comienzo de ataque ni cambiar reloj o IA.
const TIMING_CASES := [
	[1,"lenguin",8640.0,Vector2(8510,600),-1.0],
	[1,"velaluz",16640.0,Vector2(16460,600),-1.0],
	[1,"bananeco",9430.0,Vector2(9630,345),1.0],
	[2,"avellanin",21100.0,Vector2(20930,600),-1.0],
	[3,"trompiz",29360.0,Vector2(29185,600),-1.0],
	[3,"trompiz",32695.0,Vector2(32415,600),-1.0],
	[2,"lenguin",470.0,Vector2(600,600),1.0],
]


func _old_duration() -> float:
	var old := maxf(.58,float(enemy.design.windup))
	if enemy.encounter_role==&"practica":
		old=maxf(.90,old+.16)
	elif enemy.encounter_role==&"cruce":
		old=maxf(.82,old+.07)
	return maxf(old,float(enemy.design.get("fixed_warning",.42))+.20)


func _v6_duration(old: float) -> float:
	var large := enemy._height>=88 or int(enemy.design.get("forest_combat_tier",0))>=2
	var heavy := enemy._height>=65 or str(enemy.design.attack) in ["slam","stomp","spikes","ink","drop","beam","charge","breach"] or enemy._big_tactic!=&""
	var floor_time := .60 if large else (.52 if heavy else .42)
	if enemy.encounter_role==&"practica":
		floor_time=maxf(floor_time,.58)
	elif enemy.encounter_role==&"cruce":
		floor_time=maxf(floor_time,.52)
	return minf(old,maxf(floor_time,old*(.72 if large else .66)))


func _timing(spec: Array) -> void:
	var label := "v6 1-%d %s %.0f"%spec.slice(0,3)
	# Aislar el reloj de una criatura de las colas de otras: se conservan
	# física de Diego, terreno y protocolo de entrada de la plaza real.
	if not await _ready_at(spec,spec[3],label,true,true):
		return
	if not _check(await _await_tell(),label+" · comienza gesto auténtico"):
		await _end()
		return
	var initial := enemy.global_position
	var duration_at_start := enemy.duration
	var old := _old_duration()
	var v6 := _v6_duration(old)
	var expected := minf(old,v6*1.20)
	var peak_pose := 0.0
	var natural := true
	var locked_early := false
	var begin := Engine.get_physics_frames()
	var strike_before := enemy.strike_count
	for i in ceili(rate*2.5):
		if enemy.action != BiomeEnemy.Action.TELL:break
		peak_pose=maxf(peak_pose,enemy._visual.action_tell)
		locked_early=locked_early or enemy.forest_plan_locked
		if enemy.kind!="velaluz":
			natural=natural and not enemy._attack_drawing_live
		await _ticks(1)
	var measured := float(Engine.get_physics_frames()-begin)/rate
	var strike := enemy.action==BiomeEnemy.Action.STRIKE
	_check(absf(duration_at_start-expected)<.025 and duration_at_start>v6+.04,label+" · margen V8 sobre V6 sin tocar alcance/daño")
	_check(strike and measured<=expected+1.0/rate and measured>=expected-1.0/rate,label+" · primer ataque con más margen de reacción")
	_check(natural and not locked_early and peak_pose>.40 and strike and enemy.forest_plan_locked,label+" · pose anatómica aún visible y compromiso solo al soltar")
	var plan:=enemy.forest_attack_plan.duplicate(true)
	var initial_hp:=hero.health
	var side:float=spec[4]
	# Después del compromiso se conserva la esquiva física real, no se
	# usa una trayectoria interna ni una notificación táctica.
	if enemy.kind in ["lenguin","avellanin","trompiz"]:
		_jump()
	_axis(side)
	var stable:=true
	var recovered:=false
	for i in ceili(rate*2.2):
		await _ticks(1)
		if enemy.action==BiomeEnemy.Action.STRIKE:
			stable=stable and enemy.forest_attack_plan==plan
		elif enemy.action==BiomeEnemy.Action.RECOVER:
			recovered=true
			break
		if hero.dead or not enemy.active:break
	_release()
	_check(strike and recovered and stable and enemy.strike_count==strike_before+1,label+" · una sola salida, sin retargetear, recuperación")
	_check(initial_hp==3 and hero.health==3 and not hero.dead,label+" · esquiva tras compromiso sin daño")
	print( "V8_BOSQUE ",label," role=",enemy.encounter_role," tier=",enemy.design.get("forest_combat_tier"),
		" base=",old," nominal=",duration_at_start," esperado=",expected," real=",measured,
		" pose=",peak_pose," movimiento=",initial.distance_to(enemy.global_position)," vidas=",hero.health)
	await _end()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	root.size=Vector2i(640,360) if args.has("--compacto") else Vector2i(1280,720)
	root.content_scale_size=root.size
	tactile=args.has("--tactil") or args.has("--espejo")
	mirror=args.has("--espejo")
	for arg in args:
		if arg.begins_with("--fps="):rate=float(arg.trim_prefix("--fps="))
	Engine.physics_ticks_per_second=int(rate)
	scratch="user://forest-v6-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	for spec in TIMING_CASES:
		await _timing(spec)
	print("BOSQUE V8 TIEMPO DE CARGA: ",checks," comprobaciones, ",failures," fallos · ",rate)
	await CLEANUP.flush(self)
	quit(int(failures>0))
