extends "res://tools/tests/test_forest_route.gd"

const SCENE := preload("res://game/boot/coral_boss.tscn")
const MENU := preload("res://game/boot/coral_adventures.tscn")
const ID := "world_02_boss"
var boss: CorazanBoss
var arena: CoralBossStage
var wins: int = 0


func wait_state(wanted: CorazanBoss.State, limit: int = 950) -> bool:
	for frame in limit:
		if boss.state == wanted:
			return true
		await step(1)
	return false


func pulse(action: StringName, frames: int = 15) -> void:
	hero.controls.set_virtual_action(action, true)
	await step(1)
	hero.controls.set_virtual_action(action, false)
	await step(frames)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var path := "user://corazan-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var progress := LevelProgress.new(path)
	check(ForestAdventureCatalog.scene_for(ID, progress).is_empty(), "Corazán bloqueado con perfil nuevo")
	progress.record_completion("world_02_level_03", {})
	check(ForestAdventureCatalog.scene_for(ID, progress).is_empty(), "No basta con victoria aislada de 2-3")
	progress.record_completion("world_02_level_01", {})
	progress.record_completion("world_02_level_02", {})
	check(ForestAdventureCatalog.next_after("world_02_level_03", progress) == SCENE.resource_path, "Tres aventuras abren el jefe")
	var menu: ForestAdventureMenu = MENU.instantiate()
	menu.progress = progress
	root.add_child(menu)
	current_scene = menu
	await step(5)
	check(menu.level_buttons.size() == 4 and menu.level_buttons[3].has_focus(), "Corazán disponible y enfocado en el selector")
	menu.level_buttons[3].pressed.emit()
	await step(8)
	main = current_scene
	if not check(main != null and main.stage is CoralBossStage, "El selector entra a la arena real"):
		quit(1)
		return
	main.queue_free()
	await step(3)
	main = SCENE.instantiate()
	main.collection_progress = CollectionProgress.new(path + ".collection")
	root.add_child(main)
	current_scene = main
	main.progress = progress
	stage = main.stage
	arena = stage
	hero = main.player
	boss = arena.boss
	boss.defeated.connect(func(): wins += 1)
	await step(8)
	check(boss.visual.claw_texture != null and boss.visual._closed.texture != null and boss.visual._opening.texture != null, "Atlas raster de ambas poses cargado")
	check(arena.checkpoint_positions().is_empty() and arena.level_keys.is_empty(), "Reintento propio sin farol adicional")
	check(arena.pine_stations.size() == 2 and not main._keys_card.visible, "Dos objetos renovables y HUD de jefe")
	check(not boss.has_method("receive_stomp"), "No recibe daño por pisotón")
	root.size = Vector2i(960, 540)
	root.content_scale_size = root.size
	await step(5)
	check(main._boss_bar.get_global_rect().end.x <= root.size.x and main._boss_bar.size.x >= 240, "HUD visible en tamaño móvil")
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var t: float = boss.elapsed
	paused = true
	await step(32)
	check(is_equal_approx(t, boss.elapsed), "Pausa congela avisos y ataque")
	paused = false

	hero.respawn(Vector2(493, 600))
	hero.invulnerability = 0
	var hp: int = hero.health
	check(await wait_state(CorazanBoss.State.CLAW_WARNING), "Enseña primero el golpe de pinza")
	var target: float = boss.claw_x
	hero.position.x = 728
	await step(38)
	check(is_equal_approx(target, boss.claw_x) and hero.health == hp, "La sombra no persigue ni daña")
	check(await wait_state(CorazanBoss.State.OPEN) and hero.health == hp, "Apartarse evita la pinza y abre la perla")
	check(await wait_state(CorazanBoss.State.BELL_WARNING), "Enseña después la ola")
	await step(67)
	check(boss.bell_beats == 2 and hero.health == hp, "Dos avisos de campana sin daño")
	check(await wait_state(CorazanBoss.State.WAVE), "La ola recorre la arena")
	hero.respawn(Vector2(639, 530))
	hero.invulnerability = 0
	await step(115)
	check(hero.health == hp, "Una roca permite esquivar la ola")

	hero.respawn(Vector2(606, 600))
	hero.invulnerability = 0
	check(await wait_state(CorazanBoss.State.CLAW_WARNING), "Segundo ciclo de pinza")
	check(await wait_state(CorazanBoss.State.OPEN) and hero.health == hp - 1, "La pinza quita un corazón si Diego no sale")
	hero.respawn(Vector2(530, 600))
	hero.invulnerability = 0
	check(await wait_state(CorazanBoss.State.WAVE), "Segundo ciclo de ola")
	await step(95)
	check(hero.health == hp - 1, "La ola alcanza a Diego en suelo")

	hero.invulnerability = 9999
	var rock: ThrowableObject = arena.pine_stations[0]
	check(await wait_state(CorazanBoss.State.OPEN), "La ola también abre la perla")
	boss.receive_thrown_hit(rock)
	rock.pick_up(hero.hand)
	boss.receive_thrown_hit(rock)
	check(boss.health == boss.maximum_health, "Los objetos libres o sostenidos no dañan")
	rock.release(1, Vector2.ZERO)
	rock.set_physics_process(false)
	rock.global_position = boss.global_position + Vector2(-85, -110)
	boss.receive_thrown_hit(rock)
	boss.receive_thrown_hit(rock)
	check(boss.health == 3, "Solo un impacto por apertura")
	check(await wait_state(CorazanBoss.State.OPEN), "Siguiente apertura para comprobar duplicados")
	boss.receive_thrown_hit(rock)
	check(boss.health == 3, "El mismo lanzamiento no se vuelve a contar")
	rock.set_physics_process(true)
	rock.reset_to_spawn()
	for state in [CorazanBoss.State.CLAW_WARNING, CorazanBoss.State.CLAW, CorazanBoss.State.BELL_WARNING, CorazanBoss.State.WAVE, CorazanBoss.State.OPEN]:
		if not check(await wait_state(state), "Alcanza fase %d para comprobar reintento" % state):
			_finish()
			return
		hero._die()
		main._resume()
		await step(3)
		hero.invulnerability = 9999
		check(not hero.dead and boss.health == 4 and boss.state == CorazanBoss.State.INTRO and boss.attack_bounds().size == Vector2.ZERO,
			"Reintentar limpia por completo la fase %d" % state)
	for obj in arena.pine_stations:
		obj.global_position = Vector2(-500, 930)
	await step(10)
	check(arena.pine_stations[0].global_position.x > 0 and arena.pine_stations[1].global_position.x > 0, "Los objetos perdidos regresan")

	for hit in 4:
		hero.respawn(Vector2(768, 600))
		hero.invulnerability = 9999
		arena.pine_stations[1].reset_to_spawn()
		await step(15)
		hero.controls.set_virtual_axis(1)
		await step(1)
		hero.controls.set_virtual_axis(0)
		await pulse(&"grab_throw")
		if not check(is_instance_valid(hero.held_object), "Recogida real %d" % (hit + 1)):
			_finish()
			return
		if not check(await wait_state(CorazanBoss.State.OPEN), "Apertura real %d" % (hit + 1)):
			_finish()
			return
		await step(2)
		await pulse(&"grab_throw", 62)
		if not check(boss.health == 3 - hit, "Lanzamiento físico %d" % (hit + 1)):
			print("Objeto ", arena.pine_stations[1].global_position, " Diego ", hero.global_position)
			_finish()
			return
	check(wins == 1 and arena.completed and progress.is_completed(ID), "Victoria única guardada sin repetir 2-3")
	await step(112)
		var ruins_available := not WorldCatalog.scene_for("world_03", progress).is_empty()
	check(wins == 1 and main._next_level_button.visible == ruins_available,
		"Victoria ofrece Ruinas solo si existe su selector")
	_finish()
