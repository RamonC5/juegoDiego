extends RefCounted
## V4: se amplía cada aventura después de construir la ruta histórica y
## antes de inicializar cámara, HUD y cronómetro. Cada bioma es autor de
## su propio terreno; nunca se rellena automáticamente un barranco.
const META := &"campaign_expansion_v4"
const SUPPORTS := &"campaign_expansion_enemy_supports"
const DIR := "res://game/features/levels/biomes/"
const MODULES := ["forest_expansion_v4.gd","coral_expansion_v4.gd","solar_expansion_v4.gd",
	"ice_expansion_v4.gd","crystal_expansion_v4.gd","swamp_expansion_v4.gd",
	"sky_expansion_v4.gd","volcan_expansion_v4.gd"]


static func install(stage: ForestStage) -> void:
	var old := stage.DEFINITION
	var world := int(old.world_id.right(2))
	var phase := old.level_number
	if not stage._authored_campaign or world not in range(1,9) or phase not in [1,2,3] \
			or old.level_id != "world_%02d_level_%02d" % [world,phase] or stage.has_meta(META):
		return
	var path: String = DIR + MODULES[world-1]
	if not ResourceLoader.exists(path):
		push_error("Ampliación V4 ausente: " + path)
		return
	var module = load(path)
	var widths: Array = module.lengths()
	var length := float(widths[phase-1])
	var start := old.width
	var goal := Vector2(start + length - 200.0, old.goal.y)
	var wall: ForestPlatform
	for node in stage.get_children():
		if node is ForestPlatform and not node.visible and node.is_ground \
				and absf(node.position.x-start)<1.0 and node.dimensions.y>=1900.0:
			wall = node
			break
	if not is_instance_valid(wall):
		push_error("Ampliación V4: pared terminal no encontrada " + old.level_id)
		return
	var data := {"start":start,"old_width":start,"old_goal":old.goal,"old_checkpoints":stage.checkpoint_positions().duplicate(),
		"length":length,"goal":goal,"old_enemy_count":stage.enemies.size()}
	stage.set_meta(META,data)
	var revised := old.duplicate() as ForestLevelDefinition
	revised.ground_sections = old.ground_sections.duplicate()
	revised.raised_platforms = old.raised_platforms.duplicate()
	revised.recovery_platforms = old.recovery_platforms.duplicate()
	revised.moving_platforms = old.moving_platforms.duplicate()
	revised.enemy_spawns = old.enemy_spawns.duplicate()
	revised.enemy_kinds = old.enemy_kinds.duplicate()
	revised.object_spawns = old.object_spawns.duplicate()
	revised.region_starts = old.region_starts.duplicate()
	revised.region_names = old.region_names.duplicate()
	revised.width = start + length
	revised.goal = goal
	stage.DEFINITION = revised
	wall.position.x = revised.width
	stage.exit_door.position = goal
	stage.exit_door.attach_player(stage.player)
	var result: Dictionary = module.install(stage,start,goal.x)
	var rest: Array[Vector2] = []
	rest.assign(result.get("rest",[]))
	var chapters: Array = result.get("chapters",[])
	data["rest"] = rest
	data["chapters"] = chapters
	data["preferred_first"] = result.get("preferred_first",Vector2.INF)
	stage.set_meta(META,data)
	for chapter: Dictionary in chapters:
		var x := abscissa(chapter.get("start",start))
		if revised.region_starts.is_empty() or x > revised.region_starts[-1].x + 1.0:
			var start_point: Variant = chapter.get("start",x)
			revised.region_starts.append(start_point if start_point is Vector2 else Vector2(x,600))
			revised.region_names.append(str(chapter.get("name",str(chapter.get("id","Expedición")).replace("_"," ").capitalize())))
	_relocate_farols(stage,rest, data)
	_relocate_rewards(stage,chapters,start)
	for object in stage.object_stations:
		if object.recovery_bounds.has_area():
			var extent := object.recovery_bounds
			extent.end.x = maxf(extent.end.x,revised.width + 100.0)
			object.recovery_bounds = extent
	stage._update_activity()


static func abscissa(value: Variant) -> float:
	return value.x if value is Vector2 else float(value)


static func add_ground(stage: ForestStage, box: Rect2, visible: bool=true) -> Node2D:
	stage.DEFINITION.ground_sections.append(box)
	stage._add_platform(box,true,visible)
	return stage.get_child(-1) as Node2D


static func add_ledge(stage: ForestStage, box: Rect2, visible: bool=true) -> Node2D:
	stage.DEFINITION.raised_platforms.append(box)
	stage._add_platform(box,false,visible)
	return stage.get_child(-1) as Node2D


static func add_enemy(stage: ForestStage, kind: String, at: Vector2, patrol: Vector2, support: Rect2=Rect2()) -> ForestEnemy:
	var d := stage.DEFINITION
	var index := d.enemy_spawns.size()
	d.enemy_spawns.append(Vector4(at.x,at.y,patrol.x,patrol.y))
	d.enemy_kinds.append(kind)
	if support.has_area():
		var supports: Dictionary = stage.get_meta(SUPPORTS,{})
		supports[index] = support
		stage.set_meta(SUPPORTS,supports)
	var enemy := stage._spawn_enemy(index)
	enemy.set_meta(&"campaign_expansion_v4",true)
	stage.enemies.append(enemy)
	return enemy


static func add_throwable(stage: ForestStage, at: Vector2, catalog_index: int) -> ThrowableObject:
	if catalog_index < 0 or catalog_index >= ThrowableCatalog.DEFINITIONS.size():
		return null
	stage.DEFINITION.object_spawns.append(Vector3(at.x,at.y,catalog_index))
	var object := ThrowableObject.new()
	object.definition = ThrowableCatalog.DEFINITIONS[catalog_index]
	object.position = at
	object.respawn_delay = 4.0
	object.recovery_bounds = Rect2(-100,-400,stage.DEFINITION.width+200,1500)
	stage.add_child(object)
	stage.object_stations.append(object)
	return object


static func _relocate_farols(stage: ForestStage, rest: Array[Vector2], data: Dictionary) -> void:
	var candidates: Array[Vector2] = stage.authored_rest_positions().duplicate()
	for at: Vector2 in rest:
		if not at.is_finite() or at.x< data.start or at.x>data.goal.x-300:
			continue
		# La reaparición añade 55 px hacia la derecha. Solo un banco real
		# de recepción suficientemente ancho es candidato de guardado.
		if stage.DEFINITION.ground_sections.any(func(bank: Rect2):
				return absf(bank.position.y-at.y)<2.0 and bank.position.x<=at.x-68.0 and bank.end.x>=at.x+120.0):
			candidates.append(at)
	if candidates.size()<2:
		push_error("V4: no hay claros de guardado " + stage.DEFINITION.level_id)
		return
	candidates.sort_custom(func(a:Vector2,b:Vector2):return a.x<b.x)
	var chosen: Array[Vector2] = []
	for fraction in [1.0/3.0,2.0/3.0]:
		var aim := lerpf(stage.DEFINITION.spawn.x,stage.DEFINITION.goal.x,float(fraction))
		var best := Vector2.INF
		var distance := INF
		var preferred:Vector2=data.get("preferred_first",Vector2.INF)
		if chosen.is_empty() and preferred.is_finite() and preferred.x>stage.DEFINITION.spawn.x+500 and preferred.x<stage.DEFINITION.goal.x*.53:
			if stage.DEFINITION.ground_sections.any(func(bank:Rect2):
					return absf(bank.position.y-preferred.y)<2 and bank.position.x<=preferred.x-100 and bank.end.x>=preferred.x+120):
				chosen.append(preferred)
				continue
		for at in candidates:
			if not chosen.is_empty() and at.x <= chosen[-1].x+500:
				continue
			if absf(at.x-aim)<distance:
				best=at
				distance=absf(at.x-aim)
		if best.is_finite():
			chosen.append(best)
	if chosen.size()!=2 or stage.checkpoint_beacons.size()!=2 or stage.checkpoint_sensors.size()!=2:
		push_error("V4: no se pueden trasladar los dos faroles")
		return
	stage._checkpoints_for_attempt.assign(chosen)
	data["checkpoint_positions"]=chosen
	stage.set_meta(META,data)
	for i in 2:
		stage.checkpoint_beacons[i].position=chosen[i]
		stage.checkpoint_sensors[i].position=chosen[i]+Vector2(0,-80)
	for enemy in stage.enemies:
		for at: Vector2 in chosen+rest:
			if not enemy.sanctuaries.has(at):
				enemy.sanctuaries.append(at)


static func _relocate_rewards(stage: ForestStage, chapters: Array, start: float) -> void:
	var targets: Array[Vector2]=[]
	for chapter: Dictionary in chapters:
		var at: Variant = chapter.get("reward",Vector2.INF)
		if at is Vector2 and at.is_finite() and at.x>start and at.x<stage.DEFINITION.goal.x-200:
			targets.append(at)
	if targets.is_empty():
		return
	var forbidden: Array[Vector2] = stage.DEFINITION.key_positions.duplicate()
	forbidden.append_array(stage.authored_rest_positions())
	var rewards: Dictionary=stage.get_meta(&"route_feature_pickups",{})
	var forks: Array=stage.get_meta(&"campaign_fork_routes_v2",[])
	var ice_protected := ["12550/551","15710/551","16346/401","16476/401","16660/551"]
	var candidates: Array[ForestCollectible]=[]
	for item in stage.collectibles:
		if item.crystal or str(item.get_meta(&"route_pickup","")) not in ["salto","derrape"]:
			continue
		if item.position.x<stage.DEFINITION.spawn.x+1000 or item.position.x>start-550:
			continue
		if stage.DEFINITION.level_id=="world_04_level_01" and ice_protected.any(func(id):return item.persistent_id.ends_with("/"+id)):
			continue
		var x:=item.position.x
		if forbidden.any(func(p:Vector2):return absf(p.x-x)<250):
			continue
		if rewards.keys().any(func(p:Vector2):return p.distance_to(item.position)<75):
			continue
		if forks.any(func(f:Dictionary):return x>=f.start.x-120.0 and x<=f.merge.x+120.0):
			continue
		var secrets: Array[Vector2]=[stage.DEFINITION.secret_grove,stage.DEFINITION.canopy_secret]
		if stage is CampaignStage and is_instance_valid(stage.campaign_secret):
			secrets.append(stage.campaign_secret.position)
		if secrets.any(func(p:Vector2):return p.x>=0 and absf(p.x-x)<1500):
			continue
		candidates.append(item)
	var moved:=0
	var count:=mini(6,targets.size())
	for i in count:
		if candidates.is_empty():
			break
		var aim:=lerpf(stage.DEFINITION.spawn.x+1250,start-800,(float(i)+1.0)/(count+1.0))
		var chosen: ForestCollectible
		var distance:=INF
		for item in candidates:
			if absf(item.position.x-aim)<distance:
				distance=absf(item.position.x-aim)
				chosen=item
		if is_instance_valid(chosen):
			candidates.erase(chosen)
			chosen.set_meta(&"expansion_v4_old_position",chosen.position)
			chosen.position=targets[i]
			chosen.set_meta(&"route_pickup","maniobra de la ampliación")
			moved+=1
	var data:Dictionary=stage.get_meta(META)
	data["moved_rewards"]=moved
	stage.set_meta(META,data)
