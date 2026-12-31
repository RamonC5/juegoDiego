extends SceneTree
## Sonda de raster GL (no headless). Aísla la malla HD sin traslación ni giro
## de la raíz en el framebuffer y compara dos ciclos a tamaño compacto de juego.
const ACTOR := preload("res://game/features/bosses/guardian_actor.gd")
const SLOTS := preload("res://game/features/bosses/guardian_atlas_rig.gd")
var vp: SubViewport
var count:=0
var failed:=0
var out:=ProjectSettings.globalize_path("res://docs/pruebas/jefes-infantiles-v2/actuacion")

func _initialize()->void:_run.call_deferred()

func _test(ok:bool,n:String)->void:
	count+=1
	if not ok:
		failed+=1
		push_error(n)

func _shot()->Image:
	# El subviewport recibe las transformaciones y el material al vaciarse la cola de escena.
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	return vp.get_texture().get_image()

func _delta(a:Image,b:Image)->int:
	var count_px:=0
	for y in a.get_height():
		for x in a.get_width():
			var p:=a.get_pixel(x,y)
			var q:=b.get_pixel(x,y)
			# Solo se compara el pigmento: ignorar residuos de RGB transparente.
			if maxf(p.a,q.a)<.12:continue
			var distance:=absf(p.r*p.a-q.r*q.a)+absf(p.g*p.a-q.g*q.a)+absf(p.b*p.a-q.b*q.a)+absf(p.a-q.a)
			if distance>.23:count_px+=1
	return count_px

func _run()->void:
	vp=SubViewport.new()
	vp.size=Vector2i(128,106)
	vp.transparent_bg=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var actual:={}
	for id:String in SLOTS.HEIGHT:
		var actor:=ACTOR.new()
		vp.add_child(actor)
		actor.setup(id)
		var rig:=actor.rig
		actor.scale=Vector2.ONE*.5 # 1280x720 lógico -> 640x360 físico
		var point:=Vector2(64,97)
		actor.position=point
		actor.perform("idle",1,0,true)
		var base:=await _shot()
		_test(base.get_used_rect().get_area()>400,id+" raster de juego en el framebuffer")
		# Material ordinario original (8 articulaciones) con TODOS los valores de
		# iluminación y el raster de esta instancia: en reposo deben ser idénticos.
		var old:=EnemyVisual.new()
		actor.add_child(old)
		old.configure(id,actor.sprite.texture,{"region":Rect2(0,0,.25,1),"joints":[],
			"frequency":1.0,"natural":false,"flying":false,"gait":Vector4(60,.6,.04,.05)})
		old.scale=rig.actor.scale
		old.position=rig.actor.position
		old._motion_material.set_shader_parameter("rim_width",.30)
		old.set_combat_light(Vector3(0,.12,0))
		rig.hide()
		var original:=await _shot()
		var parity:=_delta(base,original)
		_test(parity<3,id+" luz, UV, raíz y alpha del shader base idénticos a la variante ("+str(parity)+")")
		old.free()
		rig.show()
		var max_delta:=0
		var samples:Array[Image]=[]
		var offsets:=Vector2.ZERO
		for i in range(1,121):
			offsets.x-=2.7
			if id in ["amatista","alisol","corazan"]: offsets.y+=1.2*sin(i*.08)
			actor.position=point+offsets
			if id in ["amatista","alisol"]: actor.perform("warn",1,i/60.0,false,false,"listen",8.0)
			else: actor.perform("idle",1,i/60.0,false)
			actor.position=point # No volver a llamar a perform hasta reponer el recorrido.
			if i in [31,36,41,46,51,56,61,66]:
				var img:=await _shot()
				samples.append(img)
				max_delta=maxi(max_delta,_delta(samples[0],img))
		var sheet:=Image.create_empty(8*128,106,false,Image.FORMAT_RGBA8)
		for j in samples.size():sheet.blit_rect(samples[j],Rect2i(0,0,128,106),Vector2i(j*128,0))
		_test(sheet.save_webp(out.path_join(id+"-compacto.webp"),false)==OK,id+" muestras de malla fijada")
		_test(max_delta>=85,id+" movimiento visible en el propio cuerpo sobre 640x360 (no cámara)")
		actual[id]={"pixeles_en_movimiento":max_delta,"pixeles_diferentes_en_reposo":parity}
		actor.free()
	var file:=FileAccess.open(out.path_join("medidas-raster.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(actual,"  ")+"\n")
	print("RASTER ZANCADA: %d comprobaciones, %d fallos "%[count,failed],actual)
	quit(1 if failed>0 else 0)
