extends SceneTree
## Contrato de lectura visual y liberación de recursos. La suite óptica
## independiente comprueba activación, obstáculos, controles y recorridos.
const VIS := preload("res://game/features/levels/biomes/solar_ruins_art.gd")
const PYRAMID := preload("res://game/features/levels/biomes/solar_pyramid.gd")
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
const SCENERY := preload("res://game/features/levels/biomes/solar_gallery_v2.gd")
const MURAL_PATH := "res://game/assets/textures/remaster/mural.webp"
const MIRROR_PATH := VIS.MIRROR_PATH
const RELIEF_PATH := VIS.RELIEF_PATH
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, words: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO",words])


func _run() -> void:
	var collection := CollectionProgress.new("user://ruins-presentation-%d" % OS.get_process_id())
	# Cada grano visible y obstructor comparte la silueta triangulable.
	var impact := Vector2(170,352)
	_check(VIS.sand_mound(impact,72.0,0.0).is_empty(),"sin arena: sin contorno óptico")
	var previous := impact.y + 8.0
	for cover_index in range(2,101):
		var cover := float(cover_index) / 100.0
		var mound := VIS.sand_mound(impact,72.0,cover)
		var lower := impact.y + 8.0
		var geometry := mound.size() == 7 and Geometry2D.triangulate_polygon(mound).size() == 15
		if geometry:
			geometry = mound[3].y <= previous + 0.001 and is_equal_approx(mound[0].y,lower) \
				and is_equal_approx(mound[6].y,lower)
			for vertex in mound:
				geometry = geometry and vertex.y <= lower + 0.001 and vertex.x >= impact.x - 36.0 - 0.001 \
					and vertex.x <= impact.x + 36.0 + 0.001
			previous = mound[3].y
		_check(geometry,"silueta de arena compartida y triangulable al %.2f" % cover)
	_check(is_equal_approx(previous,298.0),"el montón completo tapa a su reflector real")
	# Mismas marcas geométricas en espejo, pedestal y receptor.
	# La traducción de la posición no cambia el grabado.
	for symbol in 3:
		var a := VIS.symbol_outline(Vector2(170,325),symbol,12)
		var b := VIS.symbol_outline(Vector2(487,260),symbol,12)
		var equal: bool = a.size() == [25,4,5][symbol] and b.size() == a.size()
		for i in a.size():
			equal = equal and (a[i]-Vector2(170,325)).is_equal_approx(b[i]-Vector2(487,260))
		_check(equal and a[0].is_equal_approx(a[-1]),"símbolo gemelo cerrado %d" % symbol)
	# Composición por motivos del atlas original; no repetir una sola
	# lámina en las tres fases ni estirar los últimos fragmentos.
	for phase in [1,2,3]:
		var motifs: Dictionary = {}
		for panel in range(8):
			var glyph := PYRAMID.gallery_motif(phase,panel)
			motifs[glyph] = motifs.get(glyph,0) + 1
		_check(int(motifs.get(phase,0)) >= 4 and motifs.size() >= 2,
			"galería 3-%d: motivo propio predominante y alternancia" % phase)
	# Las galerías del nuevo recorrido no encierran las tres
	# aventuras en el mismo corredor. El mapa de estilos es explícito;
	# ninguna cámara óptica pierde su sombra en una apertura.
	for phase in [1,2,3]:
		var styles: Dictionary = {}
		for panel in range(1,43):
			var architecture := PYRAMID.gallery_style(phase,panel)
			styles[architecture] = styles.get(architecture,0)+1
		_check(styles.size()>=4 and styles.get(0,0)>=8 and styles.get(1,0)>=4
			and styles.get(2,0)>=4,"3-%d: patios y ventanas abren tramos de arquitectura distintos"%phase)
		_check((phase!=2 or styles.get(3,0)>=4) and (phase!=3 or styles.get(4,0)>=4),
			"3-%d: identidad rota/vertical de sus recorridos"%phase)
		var room_ids := PYRAMID.MIRROR_ROOMS if phase==1 else PYRAMID.KEY_ROOMS
		var shadow := true
		for room_id in room_ids:
			var x:=float(PYRAMID.CHAMBERS[phase-1][room_id])
			for test_x in [x, x+540.0, x+870.0]:
				shadow = shadow and PYRAMID.gallery_style(phase,floori((test_x-PYRAMID.ENTRY)/PYRAMID.SPAN))==0
		_check(shadow,"3-%d: fondo opaco detrás de cada mecanismo y receptor"%phase)
	var profiles:Array=[]
	var profile_ok:=true
	for variant in 3:
		var data:=SCENERY.fracture_profile(variant)
		var left:PackedVector2Array=data.left
		var right:PackedFloat32Array=data.right
		profile_ok=profile_ok and left.size()==right.size()
		for j in left.size():
			profile_ok=profile_ok and left[j].y<right[j] and (j==0 or left[j].x>left[j-1].x)
		profiles.append(left)
	_check(profile_ok and profiles[0]!=profiles[1] and profiles[1]!=profiles[2] and profiles[0]!=profiles[2],
		"tres aberturas erosionadas auténticas y triangulables, sólo de fondo")
	var patio:=SCENERY.parapet_profile(1,SCENERY.COURTYARD,12)
	var quarry:=SCENERY.parapet_profile(2,SCENERY.COURTYARD,12)
	var shaft:=SCENERY.parapet_profile(3,SCENERY.SHAFT,12)
	_check(patio!=quarry and quarry!=shaft and patio!=shaft and patio!=SCENERY.parapet_profile(1,SCENERY.COURTYARD,13),
		"parapetos de patio, cantera y tiro vertical distintos; continúan por el muro")
	for phase in [2,3]:
		var station_shadow:=true
		for room in PYRAMID.KEY_ROOMS:
			var x:=float(PYRAMID.CHAMBERS[phase-1][room])
			station_shadow=station_shadow and PYRAMID.protected_gallery(phase,floori((x+220.0-PYRAMID.ENTRY)/PYRAMID.SPAN))
		_check(station_shadow and not PYRAMID.protected_gallery(phase,12),
			"3-%d: paños de maquinaria reales sin chorros/cuerdas horneados; los frisos narrativos quedan fuera"%phase)
	_check(not ResourceLoader.has_cached(VIS.SAND_PATH),"arena granular no se precarga fuera de Ruinas")
	var sand_probe:=Node2D.new()
	root.add_child(sand_probe)
	var granular:=VIS._texture(sand_probe,VIS.SAND_PATH,&"_ruins_test_grain")
	_check(granular!=null and granular.get_size()==Vector2(720,256),"recorte granular 720x256, no textura estirada de 33x23")
	granular=null
	sand_probe.queue_free()
	sand_probe=null
	await _ticks(3)
	_check(not ResourceLoader.has_cached(VIS.SAND_PATH),"recorte granular se libera con la instancia")
	# El raster original de espejo es de carga perezosa por CanvasItem.
	_check(not ResourceLoader.has_cached(MIRROR_PATH) and not ResourceLoader.has_cached(RELIEF_PATH),
		"espejo y relieve originales no precargados por script compartido")
	var probe := Node2D.new()
	root.add_child(probe)
	var mirror_texture := VIS._texture(probe,MIRROR_PATH,&"_ruins_test_mirror")
	_check(mirror_texture != null and mirror_texture.get_size() == Vector2(180,180)
		and ResourceLoader.has_cached(MIRROR_PATH),"raster de espejo 180x180 disponible sólo al necesitarlo")
	mirror_texture = null
	probe.queue_free()
	probe = null
	await _ticks(3)
	_check(not ResourceLoader.has_cached(MIRROR_PATH),"raster de lente liberado con instancia")

	for phase in [1,2,3]:
		var scene := (load("res://game/boot/campaign/world_03/level_%02d.tscn" % phase) as PackedScene).instantiate()
		scene.collection_progress = collection
		root.add_child(scene)
		current_scene = scene
		await _ticks(3)
		var pyramid: Node2D = scene.stage.get_node_or_null("SolarPyramid")
		_check(is_instance_valid(pyramid) and ResourceLoader.has_cached(MURAL_PATH)
			and ResourceLoader.has_cached(RELIEF_PATH),
			"3-%d: fresco y relieve raster sólo dentro de pirámide" % phase)
		if is_instance_valid(pyramid):
			var panels: Array[Node2D] = []
			for child in pyramid.get_children():
				if child is Node2D and child.z_index == -6:
					panels.append(child)
			var limits: Vector2 = scene.stage.get_meta(&"pyramid_bounds")
			var continuous := panels.size() == ceili((limits.y-limits.x)/PYRAMID.SPAN)
			for i in panels.size():
				var p := panels[i]
				continuous = continuous and is_equal_approx(p.position.x,limits.x+i*PYRAMID.SPAN)
				continuous = continuous and p.get_child_count() == 0 and not p.get_signal_connection_list("draw").is_empty()
			_check(continuous,"3-%d: fondo continuo, no añade colisiones ni apoyos" % phase)
		var art_root:Node2D=scene.stage.get_node_or_null("SolarRouteDecoration")
		var decorations:int=0
		var only_draw:=is_instance_valid(art_root) and art_root.z_index==-2
		if only_draw:
			decorations=art_root.get_child_count()
			for decoration in art_root.get_children():
				only_draw=only_draw and decoration is Node2D and not decoration is CollisionObject2D \
					and decoration.get_child_count()==0 and not decoration.get_signal_connection_list("draw").is_empty()
		_check(only_draw and decorations==2,"3-%d: dos recorridos con acabado anclado, ningún collider decorativo"%phase)
		var guides:=scene.stage.get_node_or_null("SolarHistoricGuides") as Node2D
		var guide_ok:=is_instance_valid(guides) and guides.z_index==-3
		var guide_count:=0
		if guide_ok:
			for guide in guides.get_children():
				var plan:Dictionary=guide.get_meta(&"ruins_historic_guide",{})
				var mover:Variant = null
				for candidate in scene.stage.moving_platforms:
					if candidate.definition.platform_id==plan.get("id",&""):
						mover=candidate
				guide_count+=1
				guide_ok=guide_ok and is_instance_valid(mover) and guide.get_child_count()==0 \
					and not guide is CollisionObject2D and not guide.get_signal_connection_list("draw").is_empty()
				if is_instance_valid(mover):
					guide_ok=guide_ok and plan.a==mover.definition.start_position+Vector2(0,24) \
						and plan.b==mover.definition.end_position+Vector2(0,24)
					var old_visible:=true
					for line in scene.stage.get_children():
						if line is Line2D and line.points.size()==2 and \
							line.points[0]==mover.definition.start_position+Vector2(0,38) \
							and line.points[1]==mover.definition.end_position+Vector2(0,38):
							old_visible=line.visible
					guide_ok=guide_ok and not old_visible
				for anchor:Dictionary in plan.get("anchors",[]):
					guide_ok=guide_ok and (anchor.body in scene.stage.DEFINITION.ground_sections \
						or anchor.body in scene.stage.DEFINITION.recovery_platforms) and anchor.body.has_point(anchor.point)
		_check(guide_ok and guide_count==[2,8,9][phase-1],
			"3-%d: %d guías históricas en eje real, ancladas en terreno y sin duplicar la raya antigua"%[phase,guide_count])
		var material_count:=0
		var correct_surface:=true
		var sites:Array=scene.stage.get_meta(&"ruins_route_variation",[])
		for child in scene.stage.get_children():
			var tile:=child as ForestPlatform
			if tile==null:
				continue
			var rect:=Rect2(tile.position,tile.dimensions)
			var expected:=&""
			for site:Dictionary in sites:
				if rect in site.get("raised",[]) or rect in site.get("solid",[]) or rect in site.get("rescue",[]) \
					or (rect in site.get("ground",[]) and site.bounds.has_point(Vector2(rect.get_center().x,rect.position.y))):
					expected=site.id
			correct_surface=correct_surface and expected==tile._ruins_site
			if tile._ruins_site!=&"":
				material_count+=1
				var shape := tile.get_child(0) as CollisionShape2D
				correct_surface=correct_surface and tile._ruins_surface!=null and shape!=null \
					and shape.shape is RectangleShape2D and shape.position==tile.dimensions/2.0 \
					and (shape.shape as RectangleShape2D).size==tile.dimensions
		_check(correct_surface and material_count>=6,
			"3-%d: acabado exclusivo de %d apoyos nuevos, colisiones y cotas intactas"%[phase,material_count])
		var matching_ramps:=0
		var correct_ramp:=true
		var secret:=scene.stage.get("campaign_secret") as CampaignSecret
		if is_instance_valid(secret):
			for child in secret.get_children():
				if child.has_meta(&"ruins_ramp_finish"):
					matching_ramps+=1
					var collider:=child.get_child(0) as CollisionPolygon2D
					correct_ramp=correct_ramp and collider!=null and collider.polygon==child.get_meta(&"ruins_ramp_finish") \
						and child.get_child_count()==1 and not child.get_signal_connection_list("draw").is_empty()
		_check(correct_ramp and matching_ramps==int(phase==3),
			"3-%d: acabado del retorno secreto sólo si existe su polígono real"%phase)
		var hero: DiegoPlayer = scene.player
		hero.controls.automatic_run = false
		scene.settings.menu_reduced_motion = false
		hero.reduced_actor_motion = false
		var optics: Node2D = scene.stage.get_meta(&"ruins_first_reflection") if phase == 1 else scene.stage.get_meta(&"ruins_sand_decision" if phase == 2 else &"ruins_weight_ascent")
		_check(is_instance_valid(optics),"3-%d: mecanismo óptico de campaña" % phase)
		if is_instance_valid(optics):
			var control: Vector2 = optics.control_points()[0]
			hero.respawn(optics.position + control - Vector2(0,32))
			await _ticks(24)
			var field := &"_light_clock" if phase == 1 else &"_clock"
			var before: float = optics.get(field)
			await _ticks(7)
			_check(float(optics.get(field)) > before,"3-%d: polvo sigue reloj local" % phase)
			scene.settings.menu_reduced_motion = true
			hero.reduced_actor_motion = true
			await _ticks(2)
			var frozen: float = optics.get(field)
			var sand_time: float = optics.get("sand_elapsed") if phase == 2 else 0.0
			await _ticks(14)
			_check(is_equal_approx(float(optics.get(field)),frozen),
				"3-%d: movimiento reducido congela polvo" % phase)
			if phase == 2:
				_check(float(optics.get("sand_elapsed")) > sand_time,
					"3-2: ciclo funcional de arena continúa con polvo reducido")
		await _release(scene)
		_check(not ResourceLoader.has_cached(MURAL_PATH) and not ResourceLoader.has_cached(MIRROR_PATH)
			and not ResourceLoader.has_cached(RELIEF_PATH) and not ResourceLoader.has_cached(VIS.SAND_PATH),
			"3-%d: galería, relieve, arena y lente liberados al salir" % phase)

	# Manglón/Pantano y Escaral siguen sus composiciones previas; el jefe
	# de Ruinas y los demás mundos nunca instalan decorado de pirámide.
	for path in ["res://game/boot/campaign/world_03/boss.tscn",
		"res://game/boot/campaign/world_05/level_01.tscn",
		"res://game/boot/campaign/world_06/level_01.tscn",
		"res://game/boot/campaign/world_07/level_01.tscn"]:
		var scene := (load(path) as PackedScene).instantiate()
		scene.collection_progress = collection
		root.add_child(scene)
		current_scene = scene
		await _ticks(3)
		_check(scene.stage.get_node_or_null("SolarPyramid") == null and not ResourceLoader.has_cached(MURAL_PATH)
			and not ResourceLoader.has_cached(MIRROR_PATH) and not ResourceLoader.has_cached(RELIEF_PATH) and not ResourceLoader.has_cached(VIS.SAND_PATH),"sin decoración óptica ajena: " + path.get_file())
		var untouched:=true
		for child in scene.stage.get_children():
			var tile:=child as ForestPlatform
			if tile!=null:
				untouched=untouched and tile._ruins_site==&"" and tile._ruins_surface==null
		_check(untouched,"sin acabado Ruinas en terreno ajeno: "+path.get_file())
		var secret:=scene.stage.get("campaign_secret") as CampaignSecret if "campaign_secret" in scene.stage else null
		var no_ramp:=true
		if is_instance_valid(secret):
			for child in secret.get_children():
				no_ramp=no_ramp and not child.has_meta(&"ruins_ramp_finish")
		_check(no_ramp,"sin acabado de rampa ajeno: "+path.get_file())
		_check(scene.stage.get_node_or_null("SolarHistoricGuides")==null,"sin guías Ruinas en mundo ajeno: "+path.get_file())
		await _release(scene)
	print("PRESENTACIÓN RUINAS: %d comprobaciones, %d fallos." % [checks,failures])
	quit(0 if failures == 0 else 1)


func _ticks(frames: int) -> void:
	for _i in frames:
		await physics_frame
		await process_frame


func _release(scene: Node) -> void:
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	_stop_positional(scene)
	await AUDIO.flush(self)
	current_scene = null
	scene.queue_free()
	await _ticks(4)


func _stop_positional(node: Node) -> void:
	if node is AudioStreamPlayer2D:
		(node as AudioStreamPlayer2D).stop()
	elif node is AudioStreamPlayer3D:
		(node as AudioStreamPlayer3D).stop()
	for child in node.get_children():
		_stop_positional(child)
