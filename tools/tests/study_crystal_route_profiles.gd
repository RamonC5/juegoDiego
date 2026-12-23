extends SceneTree
## Perfil acotado A/B en los SEIS tramos sustituidos de la ruta, no en las
## estaciones de resonancia. Mismas abscisas y cota de suelo de entrada
## para ambas ediciones. La cámara y el dibujo quedan tal como los produce
## el juego; no fija su zoom ni sus plataformas ni el estado de la fauna.
## Se colocan puntos focales, no es un recorrido completo ni FPS de móvil.
const AUDIO:=preload("res://tools/tests/audio_cleanup.gd")
const SITES: Dictionary = {
	1: [["mica_hendida",15985.0],["arco_de_amatista",30605.0]],
	2: [["estratos_gemelos",13970.0],["ascenso_diagonal",33720.0]],
	3: [["tridente_de_cuarzo",1055.0],["coda_de_cornisas",49730.0]],
}
var out: String
var file: FileAccess
var game: Node2D
var hero: DiegoPlayer
var stage: ForestStage
var bad:=0

func _initialize()->void:
	_run.call_deferred()

func _ticks(n:int)->void:
	for i in n:
		await physics_frame
		await process_frame

func _run()->void:
	if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().size()!=1:
		push_error("Necesita GL real y directorio de resultados absoluto")
		quit(2)
		return
	out=OS.get_cmdline_user_args()[0]
	if not out.is_absolute_path() or FileAccess.file_exists(out.path_join("perfil.csv")):
		push_error("Use un directorio nuevo para la medición")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out)
	file=FileAccess.open(out.path_join("perfil.csv"),FileAccess.WRITE)
	if file==null:
		quit(2)
		return
	file.store_line("phase,site,frame,x,y,floor,health,cam_x,cam_y,zoom,nodes,orphans,objects,draw_calls,render_objects,texture_mib,video_mib,frame_ms,process_ms,physics_ms")
	root.size=Vector2i(640,360) if OS.get_environment("CRISTAL_COMPACTO")=="1" else Vector2i(1280,720)
	root.content_scale_size=root.size
	AudioServer.set_bus_mute(0,true)
	var profile_path:="user://crystal-route-profile-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	var initial_orphans:=int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	for phase in [1,2,3]:
		game=load("res://game/boot/campaign/world_05/level_%02d.tscn"%phase).instantiate()
		game.collection_progress=CollectionProgress.new(profile_path+".inventory")
		root.add_child(game)
		current_scene=game
		game.progress=LevelProgress.new(profile_path)
		game.settings.show_touch=true
		game.settings.classic_touch=true
		game.settings.legacy_touch_zones=false
		game._apply_settings()
		game.touch.refresh()
		stage=game.stage
		hero=game.player
		await _ticks(8)
		if OS.get_environment("CRISTAL_PERFIL_REPOSO")=="1":
			# Dejar expirar de manera natural el aviso narrativo y el toast de
			# inventario inicial, no ocultar ni modificar su estado/temporizador.
			await _ticks(480)
			var trail: Node = stage.get_node_or_null("TutiStoryTrail")
			var notice: bool = is_instance_valid(trail) and trail.call("notice_visible")
			print("CRISTAL PERF reposo ",phase," toast=",game._reward_toast.visible," aviso=",notice," salud=",hero.health)
			bad+=int(notice or game._reward_toast.visible)
		for sample: Array in SITES[phase]:
			# Reiniciar únicamente aquí la observación: misma X/Y de
			# roca firme en las dos versiones, no cambia obstáculo ni
			# temporizador ni posición de enemigo. No inmunidad añadida.
			hero.respawn(Vector2(sample[1],595.0))
			await _ticks(30)
			await _sample(phase,str(sample[0]))
		await AUDIO.retire_scene(self,game)
		game=null
		stage=null
		hero=null
		await _ticks(7)
		print("CRISTAL PERF tras escena ",phase," nodos=",get_node_count()," huérfanos=",int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))," textura_MiB=",Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0)
		bad+=int(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))!=initial_orphans)
	file.flush()
	file.close()
	for suffix in ["", ".bak", ".tmp", ".new", ".inventory", ".inventory.bak", ".inventory.tmp"]:
		if FileAccess.file_exists(profile_path+suffix):
			DirAccess.remove_absolute(profile_path+suffix)
	await AUDIO.flush(self)
	print("PERFIL RUTA CRISTAL: 6 puntos de 48 cuadros; desaparición de nodos huérfanos=",bad==0)
	quit(int(bad>0))

func _sample(phase:int,name:String)->void:
	var last:=Time.get_ticks_usec()
	for frame in 48:
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		var camera:Camera2D=root.get_camera_2d()
		var cam:=camera.get_screen_center_position()
		var values:Array=[phase,name,frame,hero.position.x,hero.position.y,int(hero.is_on_floor()),hero.health,cam.x,cam.y,camera.zoom.x,
			get_node_count(),roundi(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),roundi(Performance.get_monitor(Performance.OBJECT_COUNT)),
			roundi(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),roundi(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
			Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0,Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,
			float(now-last)/1000.0,1000.0*Performance.get_monitor(Performance.TIME_PROCESS),1000.0*Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)]
		file.store_line(",".join(values.map(func(value):return str(value))))
		last=now
		if frame==23:
			var err:=root.get_texture().get_image().save_jpg(out.path_join("5-%d-%s.jpg"%[phase,name]),0.93)
			bad+=int(err!=OK)
			print("CRISTAL PERF captura 5-",phase," ",name," pie=",hero.position," salud=",hero.health," cámara=",cam," zoom=",camera.zoom.x," suelo=",hero.is_on_floor())
