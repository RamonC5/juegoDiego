extends "res://tools/tests/test_forest_fauna_v2_decisions.gd"
## Matriz de lectura del ataque v3. El banco anterior prueba la decisión,
## daño y evasión en plazas reales. Esta sonda comprueba el tramo final y
## que el dibujo jugable no tenga ninguna geometría predictiva. El plan
## se lee únicamente como instrumento de medición, no para dirigir a Diego.
var capture_path := ""
var visual_capture := false
var monochrome := false
var reduced := false

func _frame(label: String) -> void:
	if not visual_capture:
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if not image.is_empty():
		if monochrome:
			var chroma := 0.0
			var low := 1.0
			var high := 0.0
			for y in range(5,image.get_height(),13):
				for x in range(5,image.get_width(),13):
					var c := image.get_pixel(x,y)
					chroma=maxf(chroma,maxf(c.r,maxf(c.g,c.b))-minf(c.r,minf(c.g,c.b)))
					low=minf(low,c.r)
					high=maxf(high,c.r)
			_check(chroma<.005 and high-low>.45 and AudioServer.is_bus_mute(0),label+" escala de grises y silencio reales")
		_check(image.save_png(capture_path + "/" + label + ".png") == OK, label + " captura GL real")

func _end() -> void:
	if is_instance_valid(m):
		if is_instance_valid(hero):
			_release()
		await CLEANUP.retire_scene(self,m)
	paused=false
	enemy=null
	await process_frame

func _place(at: Vector2, label: String) -> bool:
	if not _check(_free_position(at) and _floor_position(at),label+" · cápsula libre y suelo real"):
		return false
	hero.respawn(at)
	hero.invulnerability=0.0
	_release()
	# Con el HUD compacto y la configuración espejada, esperar a que el
	# cuerpo se asiente de verdad (sin escribir su posición tras respawn).
	for tick in ceili(rate*.35):
		await _ticks(1)
		if hero.is_on_floor() and hero.global_position.distance_to(at)<3 and hero.health==3:
			break
	if not _check(hero.is_on_floor() and hero.global_position.distance_to(at)<3 and hero.health==3,
		label+" · apoyo físico antes del aviso %s HP%d paused=%s process=%s enabled=%s dead=%s velocity=%s"%[hero.global_position,hero.health,paused,hero.is_physics_processing(),hero.controls.enabled,hero.dead,hero.velocity]):
		return false
	enemy.set_physics_process(true)
	return true

func _run() -> void:
	root.size = Vector2i(1280,720)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fps="):
			rate = float(arg.trim_prefix("--fps="))
		if arg == "--compacto":
			root.size = Vector2i(640,360)
		if arg == "--gray":
			monochrome = true
		if arg == "--reduced":
			reduced = true
		if arg == "--espejo":
			tactile = true
			mirror = true
		if arg.begins_with("--capture="):
			capture_path = arg.trim_prefix("--capture=")
			visual_capture = true
	root.content_scale_size = root.size
	if visual_capture:
		DirAccess.make_dir_recursive_absolute(capture_path)
	scratch = "user://qa-forest-v3-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	AudioServer.set_bus_mute(0,true)
	# El marcador sólo vive en el directorio aislado de esta prueba; permite
	# fotografiar el combate y no el diálogo de la apertura del mundo.
	preload("res://game/features/story/campaign_story.gd").introduction_seen = true
	if monochrome and visual_capture:
		var layer := CanvasLayer.new()
		layer.layer=200
		root.add_child(layer)
		var overlay := ColorRect.new()
		overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
		layer.add_child(overlay)
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var mat:=ShaderMaterial.new()
		var sh:=Shader.new()
		sh.code="shader_type canvas_item; render_mode unshaded; uniform sampler2D screen_texture : hint_screen_texture, filter_nearest; void fragment(){ vec3 c=texture(screen_texture,SCREEN_UV).rgb; COLOR=vec4(vec3(dot(c,vec3(0.299,0.587,0.114))),1.0); }"
		mat.shader=sh
		overlay.material=mat
	for spec in CASES:
		var label: String = spec[1]
		if not await _start(spec):
			await _end()
			continue
		if reduced:
			m.settings.menu_reduced_motion=true
			m._apply_settings()
		if not await _place(spec[3],label):
			await _end()
			continue
		if not _check(await _wait_tell(),label + " · preparación con pose en plaza real"):
			await _end()
			continue
		var clean := true
		var shadow_real := true
		var no_lock := true
		var gesture_seen := false
		var before: Vector2 = hero.global_position
		var start_target: Vector2 = enemy.forest_attack_plan.target
		var late_target := start_target
		var moved := false
		var motion_start := false
		var changed := false
		var frame_saved := false
		for tick in ceili(rate*2.5):
			if enemy.action != BiomeEnemy.Action.TELL:
				break
			no_lock = no_lock and not enemy.forest_plan_locked and enemy.forest_lock_seconds == 0.0
			gesture_seen = gesture_seen or enemy._visual.action_tell > .40
			# Sin una lengua/proyectil real, CanvasItem de efectos debe estar
			# inactivo: la pose está en EnemyVisual, no en un marcador.
			if enemy.kind != "velaluz":
				clean = clean and not enemy._attack_drawing_live
			else:
				for pt: Vector2 in enemy._forest_shadow:
					shadow_real = shadow_real and absf(pt.x-enemy.global_position.x) <= enemy._half_width*1.10+1.0
			if enemy._visual.action_tell > .60 and not frame_saved:
				frame_saved = true
				await _frame(label+"-prepara")
			# Al ver el gesto de armado avanzado, caminar un poco hacia un
			# espacio libre; no se usa el destino/contador para elegir esquiva.
			if enemy._visual.action_tell > .70 and label in ["bananeco","velaluz"]:
				motion_start = true
			if motion_start:
				var direction := -1.0 if label == "bananeco" else 1.0
				_axis(direction*.55 if absf(hero.global_position.x-before.x)<42.0 else 0.0)
			await _ticks(1)
			moved = moved or absf(hero.global_position.x-before.x)>8.0
			if not enemy.forest_attack_plan.is_empty():
				late_target = enemy.forest_attack_plan.target
				changed = changed or late_target.distance_to(start_target)>8.0
		_release()
		_check(no_lock and gesture_seen and clean and shadow_real,label+" · gesto visible, sin capa de aviso ni sombra predictiva")
		var committed := enemy.action == BiomeEnemy.Action.STRIKE
		_check(committed and enemy.forest_plan_locked and enemy.forest_preparation_seconds >= float(enemy.design.fixed_warning)-.017,label+" · margen de preparación y compromiso sólo al atacar")
		if label in ["bananeco","velaluz"]:
			_check(motion_start and moved and changed,label+" · gesto avanzado responde a la posición nueva sin fijación anticipada")
		if committed:
			await _frame(label+"-ataque")
			var plan: Dictionary = enemy.forest_attack_plan.duplicate(true)
			var stable := true
			var physical := true
			var shots := 0
			var old_velocity := Vector2.ZERO
			var old_elapsed := 0.0
			# Retirada física después de ver la salida real. El impulso de la
			# criatura y su objeto no se modifican por la nueva posición.
			_axis(-1.0)
			for tick in ceili(rate*.35):
				if enemy.action != BiomeEnemy.Action.STRIKE and enemy._attacks.is_empty():
					break
				stable = stable and enemy.forest_attack_plan == plan
				if label == "bananeco" and not enemy._attacks.is_empty():
					var shot: Dictionary = enemy._attacks[0]
					var v: Vector2 = shot.velocity
					if shots > 0:
						physical = physical and absf(v.x-old_velocity.x)<.01 and absf(v.y-old_velocity.y-float(shot.gravity)*(float(shot.elapsed)-old_elapsed))<.1
					old_velocity=v
					old_elapsed=shot.elapsed
					shots+=1
				await _ticks(1)
				if tick==roundi(rate*.17) and visual_capture:
					await _frame(label+"-movimiento")
			_check(stable and physical and (shots>1 if label=="bananeco" else true),label+" · después del compromiso no retargetea; física de la fruta real")
		_release()
		await _end()
	for suffix in [".p", ".c", ".p.bak", ".c.bak", ".p.tmp", ".c.tmp"]:
		if FileAccess.file_exists(scratch+suffix):
			DirAccess.remove_absolute(scratch+suffix)
	await CLEANUP.flush(self)
	print("FAUNA NATURAL V3: %d comprobaciones, %d fallos"%[checks,failures])
	quit(int(failures>0))
