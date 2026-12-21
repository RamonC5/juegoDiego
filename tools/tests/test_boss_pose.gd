extends SceneTree
## Verifica las poses visibles en las ocho escenas reales; los combates completos
## se comprueban por separado mediante objetos y ataques físicos.
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://boss-pose-%s" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	for w in range(1, 9):
		var id := "world_%02d" % w
		for n in range(1, 4):
			progress.record_completion("%s_level_%02d" % [id, n], {})
		var path := ForestAdventureCatalog.scene_for(id + "_boss", progress)
		_check(not path.is_empty(), id + ": destino real del guardián")
		if path.is_empty():
			continue
		var main: Node2D = (load(path) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		current_scene = main
		await process_frame
		var boss: Node2D = main.stage.boss
		boss.set_physics_process(false)
		var origin := boss.global_position
		var health: int = boss.health
		if boss is NudorBoss:
			_nudor(boss.visual)
		elif boss is CorazanBoss:
			_corazan(boss.visual)
		elif boss is CampaignBoss:
			_campaign(boss)
		else:
			_check(false, id + ": guardián reconocido")
		var action: Node2D = boss._action if boss is CampaignBoss else boss.visual._action
		_phases(action, w)
		_check(boss.global_position == origin and boss.health == health, id + ": animar no mueve la colisión ni causa daño")
		main.queue_free()
		await process_frame
		progress.record_completion(id + "_boss", {})
	DirAccess.remove_absolute(scratch)
	DirAccess.remove_absolute(scratch + ".bak")
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("POSES DE GUARDIANES: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _nudor(v: NudorVisual) -> void:
	v.reduced_motion = false
	v.reset_pose()
	var neutral := v.closed.scale
	for frame in range(60):
		v.advance_pose(1.0/60, NudorBoss.State.SLAM_WARNING, frame / 60.0, 1.0)
	_check(v.closed.scale.y < neutral.y and absf(v.closed.position.x) > 2.0 and not v._clarity.visible, "Nudor carga el peso en las raíces")
	for frame in range(8):
		v.advance_pose(1.0/60, NudorBoss.State.SLAM, frame / 60.0, 1.0)
	_check(absf(v._wrists - v._pose) > 0.06, "Nudor retrasa las muñecas al golpear")
	v.reduced_motion = true
	for frame in range(20):
		v.advance_pose(1.0/60, NudorBoss.State.OPEN, frame / 60.0, 1.0)
	_check(v.opened.modulate.a > 0.9 and v.closed.scale == neutral and v._clarity.visible, "Nudor mantiene la abertura con movimiento reducido")
	v.advance_pose(1.0/60, NudorBoss.State.SLAM_WARNING, 0.5, 1.0, 2)
	_check(v._action.actor.visible and not v.opened.visible and not v.closed.visible, "Nudor alza ambos brazos sin duplicar la silueta")
	v.reset_pose()
	_check(v.opened.modulate.a == 0.0 and v.closed.scale == neutral and not v._clarity.visible, "Nudor vuelve a la pose de inicio")


func _corazan(v: CorazanVisual) -> void:
	v.reduced_motion = false
	v.reset_pose()
	var origin := v._closed.position
	for frame in range(60):
		v.advance_pose(1.0/60, CorazanBoss.State.CLAW_WARNING, frame / 60.0, 1.0, 0)
	_check(v._closed.position.distance_to(origin) > 3.0 and v._shoulder.rotation > 0.57, "Corazán transfiere peso antes de alzar la pinza")
	for frame in range(8):
		v.advance_pose(1.0/60, CorazanBoss.State.CLAW, frame / 60.0, 1.0, 0)
	_check(absf(v._wrist - v._pose) > 0.08, "Corazán amortigua la muñeca, independiente del hombro")
	v.reduced_motion = true
	v.advance_pose(1.0/60, CorazanBoss.State.BELL_WARNING, 0.34, 1.0, 1)
	_check(v._closed.position == origin and absf(v._bell.rotation) > 0.05, "Corazán conserva el aviso visual en modo reducido")
	for frame in range(20):
		v.advance_pose(1.0/60, CorazanBoss.State.OPEN, frame / 60.0, 1.0, 0)
	_check(v._clarity.visible and v._clarity.core_position().y < -66.0 and v._clarity.core_position().y > -163.0,
		"Corazán acentúa la perla dentro del dibujo vulnerable")
	v.advance_pose(1.0/60, CorazanBoss.State.BELL_WARNING, 0.34, 1.0, 1, 2)
	_check(v._action.actor.visible and not v._shoulder.visible and v._bell.visible and absf(v._bell.rotation) > 0.05, "Corazán sigue avisando con la campana en fase 2")
	v.reset_pose()
	_check(v._opening.modulate.a == 0.0 and v._closed.position == origin and not v._clarity.visible, "Corazán vuelve a la pose de inicio")


func _campaign(boss: CampaignBoss) -> void:
	var id := boss._art_id
	boss.reduced_motion = false
	boss.reset_encounter()
	var neutral := boss._closed.scale
	var hit_box: CollisionShape2D
	for child in boss.get_children():
		if child is CollisionShape2D:
			hit_box = child
			break
	var collision := hit_box.transform if hit_box else Transform2D.IDENTITY
	boss.state = CampaignBoss.State.WARNING
	for frame in range(92):
		boss.elapsed = frame / 60.0
		boss._apply_pose(1.0/60)
	_check(boss._closed.scale.y < neutral.y and absf(boss._limb.rotation) > 0.4 and not boss._clarity.visible, id + ": el apoyo carga y la extremidad anticipa")
	boss.state = CampaignBoss.State.ATTACK
	boss.attack = "charge"
	boss.traveling_x = boss.global_position.x - 280.0
	for frame in range(8):
		boss.elapsed = frame / 60.0
		boss._apply_pose(1.0/60)
	_check(absf(boss._closed.position.x + 280.0) < 10.0 and absf(boss._follow_through - boss._pose) > 0.08, id + ": conserva dirección de carga y arrastre del miembro")
	boss.state = CampaignBoss.State.OPEN
	boss._apply_pose(1.0/60)
	_check(boss._closed.position.x < -140.0 and absf(boss._open.position.x) < 9.0, id + ": el regreso no arrastra la zona vulnerable")
	boss.reduced_motion = true
	for frame in range(26):
		boss._apply_pose(1.0/60)
	_check(boss._open.modulate.a >= 0.98 and boss._open.scale == neutral and boss._clarity.visible, id + ": abertura estática en modo reducido")
	var spot := boss._clarity.core_position()
	_check(absf(spot.x) <= 110.0 and spot.y >= -171.0 and spot.y <= -48.0, id + ": la arista acompaña al punto débil real")
	var material := boss._open.material as ShaderMaterial
	_check(material.get_shader_parameter("uv_box").is_equal_approx(Vector4(1.0/3.0, 0.0, 2.0/3.0, 1.0)), id + ": el realce no muestrea la pose vecina")
	boss.health = 5 if id == "calderon" else 1
	boss.state = CampaignBoss.State.ATTACK
	boss._apply_pose(1.0 / 60)
	_check(boss._action.actor.visible and not boss._limb.visible and not boss._open.visible
		and absf(boss._action.position.x + 280.0) < 10, id + " viaja sin arrastrar las piezas en fase 2")
	boss.state = CampaignBoss.State.OPEN
	boss._apply_pose(1.0 / 60)
	_check(boss._open.visible and not boss._action.actor.visible and boss._clarity.visible, id + " recupera su punto débil")
	_check(hit_box != null and hit_box.transform == collision, id + ": conserva forma y posición de la colisión")
	boss.reset_encounter()
	_check(boss._closed.position.x == 0.0 and boss._open.modulate.a == 0.0 and not boss._clarity.visible, id + ": limpia la pose al reintentar")


func _phases(action: Node2D, world: int) -> void:
	var pattern := ["slam", "claw", "strike", "charge", "dive", "strike", "dive", "strike"][world - 1] as String
	var id := "Mundo %d " % world
	_check(action.perform("intro", "", 1, 0.70, 0.0, false), id + "presenta al guardián")
	_check(not action.perform("warn", pattern, 1, 0.55, 0.7, false), id + "avisa con el dibujo habitual en fase 1")
	_check(action.perform("warn", pattern, 2, 0.55, 0.7, false), id + "cambia de dibujo en fase 2")
	var angles: PackedFloat32Array = action.actor.pose_angles.duplicate()
	_check(action.perform("attack", pattern, 2, 0.12, 0.0, false) and angles != action.actor.pose_angles,
		id + "las extremidades pasan de la carga al golpe")
	if world == 8:
		for i in 3:
			var move: String = ["strike", "pillars", "wave"][i]
			action.perform("warn", move, 3, 0.55, 0.7, true)
			var region: Rect2 = action.actor.profile.region
			_check(is_equal_approx(region.position.x, i / 3.0) and is_equal_approx(region.size.x, 1.0/3),
				"Calderón anticipa " + move + " con un dibujo propio incluso con movimiento reducido")
			var count := 0
			for member in action.get_children():
				if member.visible:
					count += 1
			_check(count == 1, "Solo una figura de Calderón en pantalla")
	_check(not action.perform("open", "", 2, 0.3, 0.0, false) and not action.visible, id + "apertura despejada")
	_check(not action.perform("hurt", "", 2, 0.17, 0.0, true) and not action.visible, id + "impacto sin partículas en modo reducido")
	_check(action.perform("defeated", "", 2, 0.4, 0.0, false) and action.resting.frame == world - 1
		and not action.actor.visible and action.resting.position.y == 0, id + "retirada con apoyo estable")
	_check(not action.perform("idle", "", 1, 0.0, 0.0, false) and not action.visible, id + "reintento limpio")
