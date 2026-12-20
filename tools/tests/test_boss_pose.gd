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
	v.reset_pose()
	_check(v.opened.modulate.a == 0.0 and v.closed.scale == neutral and not v._clarity.visible, "Nudor vuelve a la pose de inicio")


func _corazan(v: CorazanVisual) -> void:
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
	v.reset_pose()
	_check(v._opening.modulate.a == 0.0 and v._closed.position == origin and not v._clarity.visible, "Corazán vuelve a la pose de inicio")


func _campaign(boss: CampaignBoss) -> void:
	var id := boss._art_id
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
	_check(hit_box != null and hit_box.transform == collision, id + ": conserva forma y posición de la colisión")
	boss.reset_encounter()
	_check(boss._closed.position.x == 0.0 and boss._open.modulate.a == 0.0 and not boss._clarity.visible, id + ": limpia la pose al reintentar")
