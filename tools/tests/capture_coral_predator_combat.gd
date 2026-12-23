extends "res://tools/tests/test_coral_predator_combat.gd"
## Capturas reales de los encuentros especiales, con el ataque por mando.
var captured: Dictionary = {}
var out := ""
var visible_hunter: HUNTER


func _run() -> void:
	out=OS.get_environment("CORAL_CAPTURE_OUT")
	if out.is_empty() or DisplayServer.get_name()=="headless":
		push_error("Captura requiere salida y render real")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out)
	await super._run()


func _combat(hunter:HUNTER) -> void:
	visible_hunter=hunter
	await super._combat(hunter)
	visible_hunter=null


func _tick() -> void:
	await super._tick()
	if not is_instance_valid(visible_hunter) or not is_instance_valid(hero):
		return
	var state:=""
	if visible_hunter.state=="warn":state="gesto"
	if hero.swim_combat_phase==DiegoPlayer.SwimCombatPhase.ACTIVE:state="impulso"
	elif hero.swim_combat_outcome in [&"defeated",&"repelled"]:state="impacto"
	if state.is_empty():return
	var key:=visible_hunter.kind+"-"+state
	if captured.has(key):return
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if img!=null and not img.is_empty():
		img.save_webp(out+"/"+key+".webp",false,0.86)
		captured[key]=true
