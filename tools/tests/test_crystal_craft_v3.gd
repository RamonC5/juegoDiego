extends SceneTree
## Arte de los mecanismos de W5: importación, lectura de figuras, coordenadas
## del atlas y cortes físicos. Las pruebas de ruta viven en test_world_05_routes.
const CRAFT := preload("res://game/features/levels/biomes/crystal_craft_art_v3.gd")
const VIS := preload("res://game/features/levels/biomes/crystal_resonance_art.gd")
var checks:=0
var failures:=0

func _initialize()->void:
	_run.call_deferred()

func _run()->void:
	check(not ResourceLoader.has_cached(CRAFT.PATH),"el script compartido no precarga el atlas de Cristal")
	var canvas:=Node2D.new()
	var tex:=CRAFT.sheet(canvas)
	check(tex!=null and tex.get_size()==Vector2(512,256),"atlas raster 512×256 importado")
	check(canvas.has_meta(CRAFT.CACHE) and CRAFT.sheet(canvas)==tex,"el lienzo conserva una sola textura durante su vida")
	var img:=tex.get_image()
	if img!=null:
		if img.is_compressed():
			img.decompress()
		check(img.get_pixel(0,0).a==0.0,"alfa real: margen transparente")
		for reg:Rect2 in [CRAFT.PLATE,CRAFT.SOCKET,CRAFT.LINTEL,CRAFT.POST]:
			check(img.get_pixelv(Vector2i(reg.get_center())).a>.94,"centro opaco: "+str(reg))
			check(img.get_pixelv(Vector2i(reg.position)-Vector2i.ONE).a<.01,"sangría transparente entre regiones: "+str(reg))
		check(img.get_pixelv(Vector2i(CRAFT.SOCKET.get_center())).get_luminance()<.2,"cavidad mate del receptor deja visible un símbolo sin brillo")
	else:
		check(DisplayServer.get_name()=="headless","lectura de textura desde GPU sólo omitida con render dummy")
	for reg:Rect2 in [CRAFT.PLATE,CRAFT.LINTEL,CRAFT.POST]:
		var vertical:=reg==CRAFT.POST
		var src_long:=reg.size.y if vertical else reg.size.x
		var scale:=22.0/reg.size.x if vertical else 12.0/reg.size.y
		for length:float in [1.01,3,14,24,46,68,86,120,155.99,300,440]:
			var last:=0.0
			var valid:=true
			for b:Vector4 in CRAFT.bands(length,src_long,scale,.20 if vertical else .26,.22 if vertical else .26):
				valid = valid and absf(b.x-last)<.001 and b.y>0 and b.z>=0 and b.z+b.w<=src_long+.001 and absf(b.y-scale*b.w)<.001
				last=b.x+b.y
			check(valid and absf(last-length)<.001,"mismo eje X/Y y extremos sin hueco: %s : %.2f"%[str(reg),length])
	check(CRAFT.bands(0.0,391,1,.26,.26).is_empty(),"si no hay soporte no se pinta una arista falsa")
	var unique:={}
	for i in 3:
		var path:=VIS._outline(i)
		unique[str(path)]=true
		check(path.size()>=4 and path[0]==path[path.size()-1],"marca cerrada distinguible en silencio: %d"%i)
	check(unique.size()==3,"triángulo, rombo y hexágono conservan siluetas diferentes")
	tex=null
	canvas.free()
	await process_frame
	check(not ResourceLoader.has_cached(CRAFT.PATH),"la textura del taller se descarga al salir")
	print("CRISTAL TALLER V3: ",checks," comprobaciones, ",failures," fallos.")
	quit(0 if failures==0 else 1)

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)
