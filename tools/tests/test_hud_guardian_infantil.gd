extends SceneTree
## Contrato de presentación por separado de las victorias físicas (suites por bioma).
const HUD := preload("res://game/features/bosses/guardian_hud.gd")
const PRESETS := preload("res://game/features/bosses/guardian_adventure.gd")
var checks := 0
var failures := 0
var destination := ""
var one_world := 0
var stretched := false

class RivalFixture extends Node:
	signal health_changed(value: int, maximum: int)
	signal cue_played(kind: String)
	signal defeated
	var maximum_health := 3
	var health := 3
	var reduced_motion := false
	func combat_phase() -> int: return 1
	func hit() -> void:
		health -= 1
		health_changed.emit(health,maximum_health)

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="):
			destination = arg.trim_prefix("--capture-dir=")
		if arg.begins_with("--hud-world="): one_world = arg.trim_prefix("--hud-world=").to_int()
		if arg == "--stretched": stretched = true
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func unit(world: int, tier: int) -> void:
	var boss := RivalFixture.new()
	root.add_child(boss)
	boss.maximum_health=tier+2
	boss.health=boss.maximum_health
	var hud:=HUD.new()
	root.add_child(hud)
	hud.size=Vector2(360,54)
	hud.setup(boss,world,null)
	check(hud.segment_count()==tier+2 and hud.filled_segments()==tier+2,"Inicial")
	check(hud.portrait_expression()==&"idle" and hud._world==world,"Retrato adecuado")
	hud._process(0.9)
	for hp in range(boss.maximum_health-1,-1,-1):
		boss.hit()
		check(hud.filled_segments()==hp and hud.segment_count()==boss.maximum_health,"Evento de salud; una ficha por golpe")
		check(hud.portrait_expression()==(&"defeated" if hp==0 else &"hurt"),"Expresión inmediata")
		if hp==0:
			check(hud.painted_bounds().has_area(),"Último gesto visible")
			hud._process(1.0)
			check(not hud.painted_bounds().has_area(),"Retirada final")
		else:
			hud._process(0.5)
			check(hud.portrait_expression()==(&"tired" if hp==1 else &"idle"),"Recuperación y último segmento")
	boss.reduced_motion=true
	hud.refresh()
	boss.health=boss.maximum_health
	boss.health_changed.emit(boss.health,boss.maximum_health)
	check(hud._still and hud.painted_bounds().has_area() and hud.filled_segments()==boss.maximum_health,"Reintento accesible")
	hud.free()
	boss.free()

func live(world:int,tier:int,viewport:Vector2i) -> void:
	var id := "world_%02d" % world
	PRESETS.request(self,id,tier)
	var path := "res://game/boot/campaign/%s/boss.tscn" % id
	if world==1: path="res://game/boot/forest_boss.tscn"
	if world==2: path="res://game/boot/coral_boss.tscn"
	var scene = (load(path) as PackedScene).instantiate()
	root.add_child(scene)
	current_scene=scene
	for tick in (45 if not destination.is_empty() else 4): await process_frame
	var hud=scene._boss_label
	var boss=scene.stage.boss
	var label:="%s/t%d/%s "%[id,tier,viewport]
	check(hud is HUD and hud.find_children("*","Label",true,false).is_empty(),label+"sin texto obligatorio")
	check(boss.adventure_tier==tier and hud.filled_segments()==boss.health and hud.segment_count()==boss.maximum_health,label+"datos del encuentro")
	var rect:Rect2=hud.painted_bounds()
	check(rect.has_area() and scene._top_panel.get_global_rect().grow(1).encloses(rect),label+"integrado en cabecera")
	var pixel: float = hud.get_viewport().get_screen_transform().get_scale().abs().y
	var tap: Rect2 = scene.touch.excluded_controls[0].get_global_rect()
	var wardrobe: Rect2 = scene._wardrobe_button.get_global_rect()
	check(hud._unit()*pixel>=39 and hud._unit()*pixel*0.73>=24,label+"tamaño legible en píxeles")
	if viewport.x==640:
		check(rect.size.x >= 0.35*scene._top_panel.size.x,label+"barra primaria")
	check(wardrobe.size.x*pixel>=47.9 and tap.size.x*pixel>=47.9 and wardrobe.size.y*pixel>=47.9 and tap.size.y*pixel>=47.9,label+"controles táctiles")
	check(scene._wardrobe_button.text.is_empty() and not rect.intersects(tap),label+"acceso sin contador competidor")
	check(not rect.intersects(scene._wardrobe_button.get_global_rect()) and not rect.intersects(scene._health_counter.get_global_rect()),label+"separado de la vida del jugador y botones")
	check(not rect.has_point(scene.player.get_global_transform_with_canvas().origin),label+"Diego visible")
	var bounds:Rect2=boss.actor.get_global_transform_with_canvas()*boss.actor.visual_bounds_local()
	check(not rect.intersects(bounds),label+"actor visible al llegar")
	check(hud.mouse_filter==Control.MOUSE_FILTER_IGNORE and not scene._message.is_visible_in_tree(),label+"tacto y pistas opcionales")
	if not destination.is_empty():
		await RenderingServer.frame_post_draw
		var frame:=root.get_texture().get_image()
		check(is_instance_valid(frame) and frame.get_size()==viewport,label+"captura real")
		if frame and not frame.is_empty():
			var out_path:=destination.path_join("%s-t%d-%dx%d.webp"%[id,tier,viewport.x,viewport.y])
			check(frame.save_webp(out_path,true,0.89)==OK,label+"guardar captura")
	if current_scene==scene: current_scene=null
	scene.queue_free()
	await process_frame
	await process_frame

func _run() -> void:
	if not destination.is_empty():
		if DisplayServer.get_name()=="headless":
			push_error("La captura requiere GL real"); quit(2); return
		DirAccess.make_dir_recursive_absolute(destination)
	for w in range(1,9):
		if one_world in [0,w]:
			for tier in range(1,4): unit(w,tier)
	for viewport:Vector2i in [Vector2i(640,360),Vector2i(1280,720)]:
		root.size=viewport
		root.content_scale_size=Vector2i(1280,720) if stretched else viewport
		for w in range(1,9):
			if one_world not in [0,w]: continue
			for tier in range(1,4):
				# Capturas representativas por mundo en ambos formatos; la prueba sin --capture-dir recorre los 48 casos.
				if not destination.is_empty() and tier!=(w-1)%3+1: continue
				await live(w,tier,viewport)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("HUD INFANTIL: %d comprobaciones, %d fallos."%[checks,failures])
	quit(int(failures>0))
