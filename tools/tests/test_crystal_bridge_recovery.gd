extends "res://tools/tests/test_crystal_revision_adversarial.gd"
## Contraprueba independiente: antes de resolver una partitura, caer
## deliberadamente en cada lado del foso y volver a su orilla por los
## apoyos físicos. No se altera colisión de escenario ni invulnerabilidad.
## Cada foso es un montaje focal; no pretende ser una ruta completa.
func _run()->void:
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	AudioServer.set_bus_mute(0,true)
	var profile:="user://crystal-bridge-recovery-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	for phase in [1,2,3]:
		game=load("res://game/boot/campaign/world_05/level_%02d.tscn"%phase).instantiate()
		game.collection_progress=CollectionProgress.new(profile+".inventory")
		root.add_child(game)
		current_scene=game
		game.progress=LevelProgress.new(profile)
		game.settings.classic_touch=true
		game.settings.legacy_touch_zones=false
		game.settings.show_touch=true
		game.settings.left_handed=mirror
		game.settings.automatic_run=true
		game.settings.full_jump=true
		game._apply_settings()
		game.touch.refresh()
		stage=game.stage
		hero=game.player
		hero.collision_mask=1
		hero.foot_sensor.collision_mask=0
		for enemy in stage.enemies:
			enemy.collision_layer=0
			enemy.set_physics_process(false)
			enemy._contact.set_deferred("monitoring", false)
		await _tick(8)
		for echo: ECHO in stage.bridges:
			label="5-%d %s"%[phase,echo.definition.mechanism_id]
			for direction in [1,-1]:
				await _recover(echo,direction)
		await AUDIO.retire_scene(self,game)
		game=null
		stage=null
		hero=null
	for suffix in ["", ".bak", ".tmp", ".new", ".inventory", ".inventory.bak", ".inventory.tmp"]:
		if FileAccess.file_exists(profile+suffix):
			DirAccess.remove_absolute(profile+suffix)
	await AUDIO.flush(self)
	print("CRISTAL RECUPERACIÓN FÍSICA: %d comprobaciones, %d fallos."%[checks,failures])
	quit(int(failures>0))

func _recover(echo:ECHO,direction:int)->void:
	var bank:=echo.global_position.x if direction>0 else echo.definition.bridge_rect.end.x
	var start:=bank-74.0*direction
	var inner:=bank+39.0*direction
	await _setup(Vector2(start,600),15)
	var initial_health:=hero.health
	var initial_keys:=stage.collected_keys.duplicate()
	var initial_respawn:=stage.respawn_position
	if not _check(echo.state==RootBridge.State.CLOSED and echo.wave_age<0 and _support_count(echo)==0,"foso aún sin resolver, lado %d"%direction):
		return
	if not _check(await _walk(inner),"camina deliberadamente fuera del banco, lado %d"%direction):
		return
	var landed:=await _wait_fork(echo,func():return hero.is_on_floor() and hero.position.y>625,150)
	if not _check(landed and hero.health==initial_health and hero.position.y<745 and not hero.dead,
		"recibe a Diego la repisa inferior sin perder vida, lado %d y=%.1f"%[direction,hero.position.y]):
		return
	await _snap("5-"+str(stage.DEFINITION.level_number)+"-"+str(echo.definition.mechanism_id)+"-rescate-"+str(direction))
	# Primero ascender sobre la pared, después desplazarse a la orilla
	# (sin cambiar posición, velocidad, gravedad o saltos disponibles).
	hero.controls.clear_virtual()
	hero.controls.request_tap_jump()
	var left_ground:=false
	for tick in 150:
		if hero.dead:
			break
		if hero.position.y<590 or absf(hero.position.x-bank)>80:
			_steer(start)
		else:
			hero.controls.set_virtual_axis(0.0)
		await _tick()
		left_ground=left_ground or not hero.is_on_floor()
		if left_ground and hero.is_on_floor() and absf(hero.position.y-600)<4 and absf(hero.position.x-start)<40:
			break
	hero.controls.clear_virtual()
	await _tick(7)
	_check(hero.is_on_floor() and absf(hero.position.y-600)<4 and (hero.position.x-bank)*direction<0 and hero.health==initial_health,
		"salto normal vuelve a la misma orilla sin morir, lado %d"%direction)
	_check(stage.collected_keys==initial_keys and stage.respawn_position==initial_respawn and not stage.activated_mechanisms.has(echo.definition.mechanism_id) and echo.wave_age<0,
		"retorno no salta partitura, llave ni farol, lado %d"%direction)
