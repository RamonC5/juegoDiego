extends Node
## Se conecta solo a las rutas de integración con un renderizador real.
var written := {}
var path := ProjectSettings.globalize_path("res://art/boss-chains")


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(path)
	get_tree().node_added.connect(_observe)


func _observe(node: Node) -> void:
	if node is CampaignBoss or node is NudorBoss or node is CorazanBoss:
		_watch.call_deferred(node)


func _watch(boss: Node2D) -> void:
	var game: Node = boss.get_parent().get_parent()
	if "touch" in game and is_instance_valid(game.touch):
		game.settings.show_touch = true
		game.touch.refresh()
	while is_instance_valid(boss) and boss.is_inside_tree():
		var action: String = boss.actor.cue
		var clock: float = boss.state_seconds if boss is NudorBoss else boss.elapsed
		var marker := "%s-%d-%s" % [boss.actor.guardian_id,boss.combat_phase(),action]
		if boss is CampaignBoss and action in ["attack","warn"]:
			marker += "-" + boss.attack
		var delay := 0.44 if action in ["warn","defeated","intro"] else 0.10
		if clock >= delay and action != "idle" and not written.has(marker):
			written[marker] = true
			await RenderingServer.frame_post_draw
			var picture := get_viewport().get_texture().get_image()
			if picture.save_png(path.path_join(marker+".png")) != OK:
				push_error("No se pudo guardar " + marker)
		await get_tree().physics_frame
