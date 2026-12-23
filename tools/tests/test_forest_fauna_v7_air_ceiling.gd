extends "res://tools/tests/test_forest_fauna_v5_pursuit.gd"
## V7. Diego salta desde suelo de campaña hacia Velaluz; no se modifica
## máscara, daño, IA ni posición de ninguno tras la colocación inicial.
const AIR_CASES := [
	[1,"velaluz",16640.0,Vector2(16460,600)],
	[1,"velaluz",10620.0,Vector2(10450,600)],
]


func _episode(spec: Array) -> void:
	var label := "v7 1-%d %s %.0f"%spec.slice(0,3)
	if not await _ready_at(spec,spec[3],label,true,true):
		return
	var acquired := false
	var ceiling := -INF
	# Registrar cota del fotograma ANTERIOR a primera detección: el
	# paso de movimiento de adquisición debe respetar ese mismo techo.
	for i in ceili(rate*2.0):
		var prev := enemy.position.y
		await _ticks(1)
		if enemy.forest_seen:
			ceiling=prev
			acquired=true
			break
	if not _check(acquired,label+" · adquisición real desde suelo"):
		await _end()
		return
	var before := hero.global_position
	var begin_enemy := enemy.global_position
	var high := enemy.position.y
	var seen_up := 0
	var max_pursuit_rise := 0.0
	var follow_span := 0.0
	var second := false
	var any_air := false
	var remained_legal := true
	var minimum_hero := hero.global_position.y
	_jump()
	for i in ceili(rate*2.5):
		var old := enemy.position
		var old_action := enemy.action
		var tracked := enemy.forest_seen or enemy.forest_memory>0.0
		# Únicamente trayectoria visible del cuerpo, no leemos el plan.
		# Frenar cerca para caer sobre la parte superior del ala/cuerpo.
		var gap := enemy.global_position.x-hero.global_position.x
		_axis(signf(gap) if absf(gap)>28.0 else 0.0)
		if not second and not hero.is_on_floor() and hero.jumps_used==1 and hero.velocity.y>10.0:
			_jump()
			second=true
		await _ticks(1)
		any_air=any_air or not hero.is_on_floor()
		minimum_hero=minf(minimum_hero,hero.global_position.y)
		if not enemy.active:break
		if tracked and (enemy.forest_seen or enemy.forest_memory>0.0):
			high=minf(high,enemy.position.y)
			remained_legal=remained_legal and enemy.position.y>=ceiling-1.0
			if hero.velocity.y<-20.0 and enemy.forest_seen:
				seen_up+=1
			if old_action in [BiomeEnemy.Action.ROAM,BiomeEnemy.Action.TELL] and enemy.action in [BiomeEnemy.Action.ROAM,BiomeEnemy.Action.TELL]:
				max_pursuit_rise=maxf(max_pursuit_rise,old.y-enemy.position.y)
			follow_span=maxf(follow_span,absf(enemy.global_position.x-begin_enemy.x))
		if hero.dead:break
	_release()
	_check(any_air and second and before.y-minimum_hero>=180.0,label+" · doble salto físico con mandos reales")
	_check(seen_up>=ceili(rate*.12) and remained_legal,label+" · visto en ascenso, sin superar cota adquirida")
	_check(max_pursuit_rise<1.01,label+" · ROAM/TELL persigue sin subir durante salto")
	_check(not enemy.active and hero.health==3 and not hero.dead,label+" · pisotón efectivo sin perder corazones")
	print("V7_BOSQUE ",label," cota_inicial=",ceiling," cota_alta=",high," ascenso_caza=",max_pursuit_rise,
		" pasos_salto_visibles=",seen_up," avance=",follow_span," salto=",before.y-minimum_hero,
		" derrota=",not enemy.active," corazones=",hero.health)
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
	scratch="user://forest-v7-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	for spec in AIR_CASES:
		await _episode(spec)
	print("BOSQUE V7 COTA AÉREA: ",checks," comprobaciones, ",failures," fallos · ",rate)
	await CLEANUP.flush(self)
	quit(int(failures>0))
