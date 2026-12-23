extends SceneTree
## Focos de cámara W5. Aislar el combate para medir presentación (no es
## viaje de campaña): preparar banco seguro por respawn, luego mando real.
## El mismo archivo se ejecuta en base y candidata a 30/60, tres lienzos.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const TOUCH_MOVE := 31
const TOUCH_JUMP := 32
const TOUCH_CROUCH := 33
var checks := 0
var failures := 0
var game: Node2D
var stage: ForestStage
var hero: DiegoPlayer
var pad: HeroTouchControls
var keyboard := false
var direction := 0.0
var _moving := false
var _move_point := Vector2.ZERO
var _origin := Vector2.ZERO
var _crouch_point := Vector2.ZERO
var _crouch_down := false
var _tag := ""
var _captures := ""
var _take_capture := false


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> bool:
	checks += 1
	failures += int(not ok)
	print("%s %s: %s" % ["OK" if ok else "FALLO", _tag, label])
	return ok


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _touch(index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	root.push_input(event, true)


func _drag(index: int, point: Vector2, previous: Vector2) -> void:
	var motion := InputEventScreenDrag.new()
	motion.index = index
	motion.position = point
	motion.relative = point - previous
	root.push_input(motion, true)


func _key(action: StringName, down: bool) -> void:
	for mapping in InputMap.action_get_events(action):
		if mapping is InputEventKey:
			var event := mapping.duplicate() as InputEventKey
			event.pressed = down
			event.echo = false
			Input.parse_input_event(event)
			return


func _axis(value: float) -> void:
	if keyboard:
		var next := signf(value) if absf(value) >= 0.17 else 0.0
		if direction != next:
			if not is_zero_approx(direction):
				_key(&"move_right" if direction > 0 else &"move_left", false)
			direction = next
			if not is_zero_approx(direction):
				_key(&"move_right" if direction > 0 else &"move_left", true)
		return
	var desired := 0.0 if absf(value) < 0.14 else signf(value) * maxf(0.25, absf(value))
	if is_equal_approx(direction, desired):
		return
	if is_zero_approx(desired) or desired * direction < 0.0:
		if _moving:
			_touch(TOUCH_MOVE, _move_point, false)
		_moving = false
	if not is_zero_approx(desired):
		if not _moving:
			_origin = pad._play_area.position + pad._play_area.size * Vector2(0.74 if game.settings.left_handed else 0.26, 0.66)
			_move_point = _origin
			_touch(TOUCH_MOVE, _origin, true)
			_moving = true
		var pointer: Dictionary = pad._pointers.get(TOUCH_MOVE, {})
		var origin: Vector2 = pointer.get("origin", _origin)
		var offset := pad._axis_offset(desired, pad.WALK_RESPONSE)
		var next := Vector2(origin.x + offset, _origin.y)
		_drag(TOUCH_MOVE, next, _move_point)
		_move_point = next
	direction = desired


func _jump(down: bool) -> void:
	if keyboard:
		_key(&"jump", down)
	else:
		_touch(TOUCH_JUMP, pad.control_rect(&"jump").get_center(), down)



func _stop_input() -> void:
	_axis(0.0)
	_jump(false)
	pad.release_all()
	direction = 0.0
	_moving = false

func _screen(at: Vector2) -> Vector2:
	return stage.get_global_transform_with_canvas() * at

func _visible(at: Vector2) -> bool:
	var p := _screen(at)
	if not root.get_visible_rect().grow(-5.0).has_point(p) or game._top_panel.get_global_rect().has_point(p):
		return false
	if game._reward_toast.visible and game._reward_toast.get_global_rect().has_point(p):
		return false
	if is_instance_valid(game._story_trail) and game._story_trail.notice_rect().has_point(p):
		return false
	return true

func _hero_visible() -> bool:
	return _visible(hero.position+Vector2(0,-95)) and _visible(hero.position)

func _capture(label:String) -> void:
	if _captures.is_empty() or DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_captures.path_join(label+".png"))

func _isolate() -> void:
	for enemy in stage.enemies:
		if is_instance_valid(enemy):
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
			enemy._stomp.enabled = false
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0

func _place(at:Vector2) -> void:
	_stop_input()
	hero.respawn(at)
	_isolate()
	await _ticks(14)

func _ground_case(phase:int) -> void:
	var at:Vector2 = stage.checkpoint_positions()[0]
	await _place(at)
	_check(hero.is_on_floor(),"banco firme real")
	_check(_hero_visible(),"cuerpo y pies visibles en banco")
	var floor_y:=hero.position.y
	var health:=hero.health
	var before:=hero.position
	var sample:=0
	var foot_hidden:=0
	var body_hidden:=0
	var reverse:=false
	var min_y:=before.y
	var zoom:Vector2=game._camera.zoom
	var x_drift:=0.0
	var prev_x:=hero.position.x
	var prev_cam:float=game._camera.get_screen_center_position().x
	var captured:=false
	_axis(0.75)
	await _ticks(6)
	_jump(true)
	for i in 115:
		await _ticks(1)
		if i==8:
			_axis(-0.75)
		if i==20:
			_jump(false)
		min_y=minf(min_y,hero.position.y)
		reverse=reverse or hero.velocity.x < -35.0
		if not hero.is_on_floor() and hero.position.y<floor_y-20:
			sample+=1
			foot_hidden+=int(not _visible(Vector2(hero.position.x,floor_y)))
			body_hidden+=int(not _hero_visible())
			if not captured and min_y < floor_y-80:
				captured=true
				if _take_capture:
					await _capture("%s-salto"%_tag.replace(" ","-"))
		var cam:float=game._camera.get_screen_center_position().x
		if absf(hero.position.x-prev_x)>0.25 and (hero.position.x-prev_x)*(cam-prev_cam)<0:
			x_drift+=absf(cam-prev_cam)
		prev_x=hero.position.x
		prev_cam=cam
		if i>20 and hero.is_on_floor():
			break
	_stop_input()
	await _ticks(6)
	print("MEDIDA ",_tag," suelo ",sample-foot_hidden,"/",sample," cuerpo ",sample-body_hidden,"/",sample," apice=",floor_y-min_y," retroceso=",x_drift)
	_check(sample>3 and foot_hidden==0 and body_hidden==0,"apoyo y cuerpo visibles en salto real")
	_check(reverse and hero.is_on_floor() and not hero.dead and hero.health==health and game._camera.zoom==zoom,"giro/aterrizaje reales, zoom fijo, sin daño")
	_check(x_drift<6.0,"sin inversión brusca de cámara")

func _shore_case(phase:int) -> void:
	var bridge:=stage.bridges[0]
	var shore:=Vector2(bridge.position.x-78.0,bridge.position.y)
	await _place(shore)
	_check(hero.is_on_floor() and _hero_visible(),"orilla firme y cuerpo visibles")
	var deck_point:=Vector2(bridge.position.x+40,bridge.position.y)
	_check(_visible(deck_point),"primera recepción dentro de campo antes de saltar")
	if _take_capture:
		await _capture("%s-orilla"%_tag.replace(" ","-"))
	# Entrar a pausa por teclado incluso con controles táctiles; al
	# volver se mantiene la cámara y se conserva la entrada clásica.
	_key(&"pause",true)
	await _ticks(1)
	_key(&"pause",false)
	await _ticks(5)
	var frozen:Vector2=game._camera.get_screen_center_position()
	var feet:=hero.position
	var button_ok:bool = root.get_visible_rect().encloses(game._resume_button.get_global_rect()) and game._resume_button.size.y>=48.0
	var clue:=game.find_child("PistaCristal",true,false) as Label
	var clue_ok:=is_instance_valid(clue) and clue.visible and not clue.text.is_empty() and root.get_visible_rect().encloses(clue.get_global_rect())
	_check(paused and button_ok and clue_ok,"pausa compacta con pista textual y Continuar visible")
	await _ticks(10)
	_check(paused and feet==hero.position and frozen==game._camera.get_screen_center_position(),"pausa congela cámara y actor")
	_key(&"pause",true)
	await _ticks(1)
	_key(&"pause",false)
	await _ticks(4)
	_check(not paused,"reanudar conserva mandos")
	if paused:
		paused=false

func _gap_case(phase:int) -> void:
	var bridge:=stage.bridges[0]
	var lip:float=bridge.position.x
	await _place(Vector2(lip-68.0,bridge.position.y))
	if not hero.is_on_floor():
		_check(false,"borde previo al hueco físico")
		return
	_axis(0.9)
	_jump(true)
	var empty:=0
	var false_floor:=0
	for i in 95:
		await _ticks(1)
		if i==12:
			_jump(false)
		if i==22 and not hero.is_on_floor():
			_jump(true)
		if i==34:
			_jump(false)
		if hero.position.x>lip+22.0 and not hero.is_on_floor():
			var ray:=PhysicsRayQueryParameters2D.create(hero.global_position-Vector2(0,8),hero.global_position+Vector2(0,265),1,[hero.get_rid()])
			var actual:=stage.get_world_2d().direct_space_state.intersect_ray(ray)
			if actual.is_empty():
				empty+=1
				if "_crystal_camera_preview" in game:
					false_floor+=int(game._crystal_camera_preview.ground_landing_point.is_finite())
			if empty>=4:
				break
		if hero.dead:
			break
	_stop_input()
	_check(empty>=4 and false_floor==0,"hueco real no inventa suelo (%d/%d)"%[empty-false_floor,empty])
	await _place(Vector2(lip-94.0,bridge.position.y))
	_check(hero.is_on_floor() and _hero_visible(),"vuelta desde hueco conserva encuadre")

func _geode_case(phase:int) -> void:
	var room:=stage.get_node_or_null("CrystalResonance") as Node2D
	_check(is_instance_valid(room),"geoda real")
	if not is_instance_valid(room):
		return
	# Situar en el primer banco de la partitura, no cambiar puzzle.
	var first_note:int=room.sequence[0]
	var local:=Vector2(room.PAD_X[first_note],0.0)
	if room.has_method("pad_point"):
		local=room.call("pad_point",first_note)
	await _place(stage.to_local(room.to_global(local+Vector2(-56.0,0.0))))
	_check(_hero_visible(),"cuerpo y pie al observar la partitura")
	if room.has_method("camera_preview_points"):
		var selected: int=0
		var visible: int=0
		var preview: RefCounted=game.get("_crystal_camera_preview")
		if is_instance_valid(preview):
			for p in preview.get("cue_points"):
				selected+=1
				var free:bool=_visible(p)
				if pad.visible and game.settings.show_touch:
					free=free and not pad.control_rect(&"jump").has_point(_screen(p)) and not pad.control_rect(&"action").has_point(_screen(p))
				visible+=int(free)
				if not free:
					print("FIGURA TAPADA ",_tag," ",p," pantalla=",_screen(p)," aviso=",game._reward_toast.get_global_rect())
		_check(selected>0 and visible==selected,"figuras de próxima recepción legibles en el marco")
		# La partitura entera, no sólo el centro elegido por el algoritmo.
		var score:Node2D=room.get_node_or_null("ResonanceScore")
		if is_instance_valid(score):
			var half:float=(float(room.sequence.size())*46.0+18.0)*0.5
			var all_visible:=true
			for delta in [Vector2(-half,-25),Vector2(half,-25),Vector2(-half,25),Vector2(half,25)]:
				var p:=stage.to_local(score.to_global(delta))
				all_visible=all_visible and _visible(p)
				if not _visible(p):
					print("PARTITURA TAPADA ",_tag," ",p," en pantalla=",_screen(p))
			_check(all_visible,"partitura completa visible junto al cuerpo, no sólo su centro")
	if _take_capture:
		await _capture("%s-geoda"%_tag.replace(" ","-"))

func _run() -> void:
	var scratch:="user://crystal-ux-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	var only_h:=int(OS.get_environment("CRYSTAL_CAMERA_HEIGHT"))
	var only_mode:=OS.get_environment("CRYSTAL_CAMERA_MODE")
	var only_phase:=int(OS.get_environment("CRYSTAL_CAMERA_PHASE"))
	_captures=OS.get_environment("CRYSTAL_CAMERA_CAPTURES")
	if not _captures.is_empty():
		DirAccess.make_dir_recursive_absolute(_captures)
	for phase in [1,2,3]:
		if only_phase>0 and phase!=only_phase:
			continue
		for size in [Vector2i(1280,720),Vector2i(1200,540),Vector2i(640,360)]:
			if only_h>0 and size.y!=only_h:
				continue
			for mode in ["normal","espejo","teclado"]:
				if not only_mode.is_empty() and mode!=only_mode:
					continue
				root.size=size
				root.content_scale_size=size
				game=load("res://game/boot/campaign/world_05/level_%02d.tscn"%phase).instantiate()
				game.collection_progress=CollectionProgress.new(scratch+".c")
				root.add_child(game)
				current_scene=game
				stage=game.stage
				hero=game.player
				pad=game.touch
				keyboard=mode=="teclado"
				game.settings.show_touch=not keyboard
				game.settings.classic_touch=true
				game.settings.legacy_touch_zones=false
				game.settings.left_handed=mode=="espejo"
				game.settings.menu_reduced_motion=mode=="espejo"
				game.settings.automatic_run=false
				game.settings.full_jump=false
				game.settings.music_volume=0.0
				game._apply_settings()
				pad.refresh()
				_isolate()
				_tag="5-%d %dx%d %s"%[phase,size.x,size.y,mode]
				var background:=game.backdrop.background as AtlasTexture
				_check(is_instance_valid(background) and background.region.size.y<260.0,"calzada pintada fuera del atlas jugable (solo W5)")
				_take_capture=mode=="normal"
				await _ticks(15)
				if root.size.y<440:
					_check(game._reward_toast.mouse_filter==Control.MOUSE_FILTER_IGNORE and not pad.excluded_controls.has(game._reward_toast),"aviso compacto no roba gesto")
				await _ground_case(phase)
				await _shore_case(phase)
				await _gap_case(phase)
				await _geode_case(phase)
				_stop_input()
				await CLEANUP.retire_scene(self,game)
				game=null
				paused=false
				await _ticks(5)
	for suffix in [".c",".c.bak",".c.tmp"]:
		DirAccess.remove_absolute(scratch+suffix)
	await CLEANUP.flush(self)
	print("CRISTAL CAMERA: %d comprobaciones, %d fallos."%[checks,failures])
	quit(int(failures!=0))
