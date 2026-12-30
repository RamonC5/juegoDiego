extends SceneTree
## Huella de terreno, sensores, cuerpos y premios de las 32 escenas.
## Se compara sólo estructura física inicial; no cuenta como ruta jugada.
const BASELINE := "res://tools/tests/fixtures/arte_v3_base_490.json"
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _p(v: Vector2) -> Array:
	return [snappedf(v.x,0.001),snappedf(v.y,0.001)]

func _points(values: PackedVector2Array) -> Array:
	var result := []
	for v in values:
		result.append(_p(v))
	return result

func _shape(s: Shape2D) -> Array:
	if s == null: return ["empty"]
	if s is RectangleShape2D: return ["rect",_p(s.size)]
	if s is CapsuleShape2D: return ["capsule",s.radius,s.height]
	if s is CircleShape2D: return ["circle",s.radius]
	if s is SegmentShape2D: return ["segment",_p(s.a),_p(s.b)]
	if s is ConvexPolygonShape2D: return ["convex",_points(s.points)]
	if s is ConcavePolygonShape2D: return ["concave",_points(s.segments)]
	if s is SeparationRayShape2D: return ["ray",s.length,s.slide_on_slope]
	return [s.get_class()]

func _transform(n: Node2D) -> Array:
	var t := n.global_transform
	return [_p(t.x),_p(t.y),_p(t.origin)]

func _colliders(node: Node, result: Array[String]) -> void:
	if node is CollisionShape2D or node is CollisionPolygon2D:
		var parent := node.get_parent() as CollisionObject2D
		if parent:
			var geometry := _shape(node.shape) if node is CollisionShape2D else ["polygon",_points(node.polygon),node.build_mode]
			result.append(JSON.stringify([parent.get_class(),parent.collision_layer,parent.collision_mask,
				_transform(node),node.disabled,node.one_way_collision,node.one_way_collision_margin,geometry]))
	for child in node.get_children():
		_colliders(child,result)

func _fingerprint(stage: ForestStage) -> Dictionary:
	var geometry: Array[String] = []
	_colliders(stage,geometry)
	geometry.sort()
	var pieces: Array[String] = []
	for item in stage.collectibles:
		pieces.append(item.persistent_id)
	pieces.sort()
	var fragments: Array[String] = []
	for item in stage.fragments:
		fragments.append(item.persistent_id)
	fragments.sort()
	var checkpoints := []
	for at in stage.checkpoint_positions():
		checkpoints.append(_p(at))
	var keys := []
	for at in stage.DEFINITION.key_positions:
		keys.append(_p(at))
	var digest := JSON.stringify([geometry,pieces,fragments,checkpoints,keys,
		_p(stage.DEFINITION.spawn),_p(stage.DEFINITION.goal),stage.DEFINITION.width]).sha256_text()
	return {"digest":digest,"collision_shapes":geometry.size(),"collectibles":pieces.size(),
		"fragments":fragments.size(),"checkpoints":checkpoints.size(),"keys":keys.size()}

func _matches(reference: Dictionary, actual: Dictionary) -> bool:
	# JSON decodifica los contadores como float. La huella compara también
	# toda la geometría y los IDs originales, sin comparar tipos de Variant.
	if str(reference.get("digest","")) != str(actual.digest):
		return false
	for field in ["collision_shapes","collectibles","fragments","checkpoints","keys"]:
		if int(reference.get(field,-1)) != int(actual[field]):
			return false
	return true

func _run() -> void:
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	var scratch := "user://arte-v3-fisica-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch+"-progress")
	var book := CollectionProgress.new(scratch+"-collection")
	var report := {}
	var output := OS.get_environment("ARTE_V3_WRITE_PHYSICAL_BASELINE")
	var before: Dictionary = {}
	if output.is_empty():
		before = JSON.parse_string(FileAccess.get_file_as_string(BASELINE))
	for w in range(1,9):
		for level: Dictionary in ForestAdventureCatalog.levels_for("world_%02d" % w):
			seed(490)
			var scene: Node2D = (load(level.scene) as PackedScene).instantiate()
			scene.collection_progress=book
			root.add_child(scene)
			current_scene=scene
			scene.progress=progress
			var id: String = level.id
			var now := _fingerprint(scene.stage)
			report[id]=now
			print("HUELLA ",id," ",now.collision_shapes," cuerpos/sensores")
			checks += 1
			if output.is_empty() and not _matches(before.get(id,{}),now):
				failures += 1
				push_error("%s: huella física distinta. Base=%s, actual=%s" % [id,before.get(id,{}),now])
			scene.queue_free()
			await process_frame
		await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	if not output.is_empty():
		var file := FileAccess.open(output,FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify(report,"  ")+"\n")
		else:
			failures += 1
	print("CONTRATO FÍSICO ARTE V3: %d escenas, %d fallos" % [checks,failures])
	quit(1 if failures>0 or checks!=32 else 0)
