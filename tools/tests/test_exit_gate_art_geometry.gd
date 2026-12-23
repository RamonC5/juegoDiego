extends SceneTree
## Contraste de los 24 perfiles reales sin simular victoria. Asegura que
## datos, texturas, UV, ranuras y envolventes compartidas estén presentes.
const ART := preload("res://game/features/levels/keys/exit_gate_art.gd")
const KEY_NAMES := ["ramas","coral","arenisca","hielo","cristal","raices","plumas","obsidiana"]
var checks := 0
var failures := 0
var max_bounds_delta := 0.0
var min_opening := INF
var min_width := INF
var frame_images := {}

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(why)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var hz := int(args[0]) if not args.is_empty() else 60
	var capture_dir := args[1] if args.size() > 1 else ""
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	for w in range(1,9):
		var definition := load("res://game/features/levels/keys/definitions/" + KEY_NAMES[w-1] + ".tres") as LevelKeyDefinition
		for n in range(1,4):
			var id := "world_%02d_level_%02d" % [w,n]
			var art := ART.new()
			_check(art.configure("world_%02d"%w,id,definition),id+" datos de autoría")
			art.position=Vector2(640,590)
			root.add_child(art)
			await _paint_capture(capture_dir,id+"-cerrada")
			_check(art._built and art._upper_sockets.size()==3 and art._lower_sockets.size()==3,id+" marco, tres ranuras arriba y abajo")
			min_opening=minf(min_opening,art.opening_rect().size.y)
			min_width=minf(min_width,art.opening_rect().size.x)
			_check(art.opening_rect().size.y>=145.0 and art.opening_rect().size.x>=70.0,id+" vano legible y suficiente")
			_check(art.closure_point(1).y==(-91.0 if w==1 and n==2 else -58.0),id+" terminal a altura real")
			_check(art.camera_bounds().encloses(art.opening_rect()),id+" encuadre contiene abertura")
			for i in 3:
				_check(is_equal_approx(art._upper_sockets[i].texture.get_height()*art._upper_sockets[i].scale.y,35.0),id+" icono alto 35px")
				_check(art._lower_sockets[i].position==art.closure_point(i),id+" centro de encaje real")
			_check(art._count.get_theme_font_size("font_size")>=23,id+" contador compacto")
			# Every collected/inserted valid identity combination. Art doesn't
			# use counts as slot IDs and does not change hidden progress.
			for f in 8:
				for i in 8:
					if i & ~f: continue
					var found: Array[int]=[];var installed:Array[int]=[]
					for slot in 3:
						if f&(1<<slot):found.append(slot)
						if i&(1<<slot):installed.append(slot)
					art.set_state(found,installed,-1,0.0,false)
					_check(art._count.text=="%d/3"%installed.size(),id+" contabiliza solo insertadas")
					for slot in 3:
						_check(art._upper_keys[slot].visible==found.has(slot),id+" silueta disponible por identidad")
						_check(art._lower_keys[slot].visible==installed.has(slot),id+" llave inferior solo instalada")
						_check(art._upper_available[slot].visible==(found.has(slot) and not installed.has(slot)),id+" doble borde distinto")
			var cardinal:=art.leaf_rects(0.0).size()
			var last_size:=INF
			for frame in range(hz+1):
				var progress:=float(frame)/hz
				art.set_state([0,1,2],[0,1,2],-1,progress,progress>=1.0)
				var boxes:=art.leaf_rects(progress)
				_check(boxes.size()==cardinal,id+" hojas estables durante apertura")
				var area:=0.0
				for box in boxes:
					if box.has_area():
						_check(art.opening_rect().grow(0.002).encloses(box),id+" colliders dentro del vano")
						area+=box.get_area()
				_check(area<=last_size+120.0,id+" apertura no extiende volumen")
				last_size=area
				if art.mechanism=="hinge" and art._external:
					_check(art._hinge_frame==art._frame_index(progress),id+" fotograma/articulación física compartidos")
					if progress<1.0:
						var expected:=art._clip_rect(art._external_world_bounds(art._movement_data.alpha_bounds[art._hinge_frame],art._movement_data.original_size))
						if not boxes.is_empty():max_bounds_delta=maxf(max_bounds_delta,boxes[0].position.distance_to(expected.position)+boxes[0].size.distance_to(expected.size))
				if frame==hz:
					_check(area==0.0,id+" hojas encajadas, ningún bloqueo")
			await _paint_capture(capture_dir,id+"-abierta")
			for node in art.get_children():
				if node is Sprite2D and node.texture is AtlasTexture:
					var tex:AtlasTexture=node.texture
					_check(Rect2(Vector2.ZERO,tex.atlas.get_size()).grow(0.02).encloses(tex.region),id+" región importada válida")
			var hinge_assets:=art._textures.keys().filter(func(path):return str(path).ends_with("-hinge.webp"))
			_check(hinge_assets.size()==(1 if art._external and art.mechanism=="hinge" else 0),id+" no carga atlas innecesario de bisagras")
			if not hinge_assets.is_empty():
				var image:Texture2D=art._textures[hinge_assets[0]]
				var expected_size:=Vector2(art._movement_data.atlas_size[0],art._movement_data.atlas_size[1])
				_check(image.get_size().is_equal_approx(expected_size),id+" atlas importado a resolución original")
				frame_images[art.leaf]=[image.get_width(),image.get_height()]
			art.free()
			await process_frame
	print("ARTE PORTONES %d Hz · %d comprobaciones, %d fallos · mínimo vano %.2fx%.2f px; error alfa/rectángulo %.6fpx; atlas %s"%[hz,checks,failures,min_width,min_opening,max_bounds_delta,frame_images])
	quit(int(failures>0))


func _paint_capture(directory: String, name_: String) -> void:
	if DisplayServer.get_name()=="headless": return
	await process_frame
	await RenderingServer.frame_post_draw
	if not directory.is_empty():
		var image := root.get_texture().get_image()
		_check(image!=null and image.save_webp(directory.path_join(name_+".webp"),true,0.9)==OK,"captura GL "+name_)
