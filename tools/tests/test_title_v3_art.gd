extends SceneTree
## Verifica el arte propio, cuatro celdas, raíz y encuadre del protagonista.
var checks:=0
var failures:=0
func _initialize()->void:
	_run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)
func frames(n:=3)->void:
	for i in n: await process_frame
func _run()->void:
	for dim:Vector2i in [Vector2i(1280,720),Vector2i(640,360),Vector2i(1440,648),Vector2i(1024,768)]:
		root.size=dim
		root.content_scale_size=dim
		var title:Control=load("res://game/boot/entrance.tscn").instantiate()
		root.add_child(title)
		current_scene=title
		title.settings.menu_reduced_motion=false
		title._apply_motion()
		await frames(5)
		var cover=title._cover
		cover.set_process(false)
		var sheet:SpriteFrames=cover.diego.sprite_frames
		check(sheet!=load("res://game/features/player/diego_frames.tres"),"atlas exclusivo de portada")
		var times:=[0.45,0.91,1.12,2.0]
		var names:=[&"jump_up",&"fall",&"land",&"victory"]
		var area:=Rect2(Vector2.ZERO,cover.HERO_ART.get_size())
		var ratio:float=0.0
		for i:int in names.size():
			cover.clock=times[i]
			cover._arrange()
			var tex:AtlasTexture=sheet.get_frame_texture(names[i],0)
			check(cover.diego.animation==names[i] and sheet.get_frame_count(names[i])==1,"pose real "+str(names[i]))
			check(tex.atlas==cover.HERO_ART and tex.region==Rect2(Vector2(i%2,i/2)*cover.HERO_CELL,cover.HERO_CELL) and area.encloses(tex.region),"celda no recortada "+str(names[i]))
			check(cover.diego.offset==-cover.HERO_ROOT and is_equal_approx(cover.diego.scale.x,cover.diego.scale.y),"misma raíz, sin deformación")
			if i==0: ratio=cover.diego.scale.x
			check(is_equal_approx(ratio,cover.diego.scale.x),"misma escala entre poses")
			check(title._safe.encloses(cover.hero_rect) and not cover.hero_rect.intersects(title._hero_title.get_global_rect()) and not cover.hero_rect.intersects(title.play_button.get_global_rect()),"encuadre y controles libres")
			# Los rectángulos de Ramón y del poste incluyen mucho alfa vacío.
			# Verificar los núcleos y revisar el contorno real en capturas GL.
			var hero_core:Rect2=cover.hero_rect.grow(-cover.hero_rect.size.x*0.10)
			var ramon_core:Rect2=cover.ramon_rect.grow(-cover.ramon_rect.size.x*0.10)
			var post_core:Rect2=cover.lantern_rect.grow(-cover.lantern_rect.size.x*0.10)
			check(not hero_core.intersects(ramon_core) and not hero_core.intersects(post_core),"núcleos de las cajas separados %s %s"%[dim,names[i]])
			if i>=2:check(absf(cover.hero_rect.end.y-cover._base_hero.y)<=2.0,"apoyo natural en llegada y saludo")
		cover.set_reduced(true)
		check(not cover.is_processing() and cover.diego.animation==&"jump_up","fotograma editorial con movimiento reducido")
		title.queue_free()
		await frames(4)
	print("ARTE PORTADA V3: ",checks," comprobaciones, ",failures," fallos")
	quit(int(failures>0))
