extends "res://tools/tests/test_coral_catalogue_combat.gd"
## Evidencia GL del gesto y resultado real, usando bancos existentes.
## No se genera arte sustituto ni se alteran las máscaras del actor probado.
var captured: Dictionary = {}
var out := ""


func _run() -> void:
	rate=60.0
	Engine.physics_ticks_per_second=60
	compact=OS.has_environment("CORAL_CAPTURE_COMPACT")
	tactile=compact
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	scratch="user://coral-combat-render-%d"%OS.get_process_id()
	out=OS.get_environment("CORAL_CAPTURE_OUT")
	if out.is_empty() or DisplayServer.get_name()=="headless":
		push_error("Captura requiere salida y render real")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out)
	for spec in CASES:
		await _offensive(spec)
	await CLEANUP.flush(self)
	print("CAPTURAS CATÁLOGO CORAL ",captured.size()," pruebas ",checks," fallos ",failures)
	quit(int(failures>0))


func _ticks(n: int) -> void:
	for tick in n:
		await physics_frame
		await process_frame
		if not is_instance_valid(hero) or not is_instance_valid(actor) or hero.swim_combat_serial==0:
			continue
		var state:=""
		if hero.swim_combat_phase==DiegoPlayer.SwimCombatPhase.PREPARE:
			state="preparacion"
		elif hero.swim_combat_phase==DiegoPlayer.SwimCombatPhase.ACTIVE:
			state="impulso"
		elif hero.swim_combat_outcome==&"defeated":
			state="impacto"
		if state.is_empty():continue
		var key:="%s-%d-%s"%[actor.kind,roundi(actor._height),state]
		if captured.has(key):continue
		await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		if img!=null and not img.is_empty():
			img.save_webp(out+"/"+key+".webp",false,0.86)
			captured[key]=true
