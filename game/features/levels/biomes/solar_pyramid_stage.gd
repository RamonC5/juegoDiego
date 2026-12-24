extends CampaignStage
## Change only physical sites, never the source resources or collectible IDs.
## The old mirador lifts remain useful for their original optional crystals.

const PYRAMID := preload("res://game/features/levels/biomes/solar_pyramid.gd")
const VARIATION := preload("res://game/features/levels/biomes/ruins_route_variation.gd")
const V2_ART_PATH := "res://game/features/levels/biomes/solar_ruins_v2_art.gd"
const PENDULUM := preload("res://game/features/levels/biomes/solar_pendulum_trap.gd")
const ROOFS := preload("res://game/features/levels/biomes/solar_roof_forks.gd")


func apply_route_pacing() -> void:
	super.apply_route_pacing()
	if original_definition == null:
		return
	var old_keys := DEFINITION.key_positions.duplicate()
	DEFINITION.key_positions.assign(PYRAMID.key_positions(DEFINITION.level_number))
	var solid: Array[Rect2] = []
	for rect in DEFINITION.recovery_platforms:
		var old_mirador := rect.size.x >= 510.0 and rect.position.y < 260.0 and is_equal_approx(rect.end.y, 600.0) 			and old_keys.any(func(at: Vector2) -> bool: return at.x >= rect.position.x and at.x <= rect.end.x)
		if old_mirador:
			# Diafragma superior del antiguo mirador: conserva el embarque y
			# el cristal de arriba, pero el camino común cruza libre por abajo.
			DEFINITION.raised_platforms.append(Rect2(rect.position, Vector2(rect.size.x, minf(54.0, rect.size.y))))
		else:
			solid.append(rect)
	DEFINITION.recovery_platforms = solid
	VARIATION.apply(self)
	ROOFS.plan(self)



func _install_route_dynamics() -> void:
	super._install_route_dynamics()
	# Premios del roster histórico, sobre apoyos verdaderos. Señalan la
	# observación y el ascenso, no un haz que se pueda recoger andando.
	# La selección de CampaignPickupRoutes conserva los IDs y el límite
	# vigente; aquí solo reservamos sitios físicos de las nuevas rutas.
	var prizes: Dictionary = get_meta(&"route_feature_pickups", {})
	match DEFINITION.level_number:
		1:
			var rooms: Array = get_meta(&"pyramid_mirrors", [])
			if not rooms.is_empty():
				var lesson := rooms[0] as Node2D
				prizes[lesson.position + Vector2(187, 477)] = "escalón del primer reflejo"
				prizes[lesson.position + Vector2(360, 329)] = "galería de luz"
		2:
			var decision := get_meta(&"ruins_sand_decision", null) as Node2D
			if is_instance_valid(decision):
				prizes[decision.position + Vector2(103, 453)] = "nicho de observación solar"
				prizes[decision.position + Vector2(713, 404)] = "galería exterior"
		3:
			var ascent := get_meta(&"ruins_weight_ascent", null) as Node2D
			if is_instance_valid(ascent):
				prizes[ascent.position + Vector2(160, 499)] = "peldaño del contrapeso"
				prizes[ascent.position + Vector2(465, 329)] = "ascenso de la lente sellada"
	VARIATION.append_rewards(self, prizes)
	set_meta(&"route_feature_pickups", prizes)
	# La decoración se monta después de los cuerpos reales; no crea apoyos.
	if ResourceLoader.exists(V2_ART_PATH):
		load(V2_ART_PATH).install(self)
	PENDULUM.install(self)


# Cinco recompensas históricas quedaron dentro de los haces que ahora
# se dibujan realmente. Datos de autoría local, auditados con el barrido
# de todas las orientaciones y alturas físicas; no reasignar el roster.
const OPTICAL_REWARD_ADJUSTMENTS := {
	1: [
		["leaf/2590/551", Vector2(2674, 435), Vector2(2605, 440)],
		["leaf/3840/551", Vector2(3337, 477), Vector2(3360, 486)],
	],
	2: [
		["leaf/27790/551", Vector2(28108, 453), Vector2(28051, 395)],
	],
	3: [
		["leaf/43840/551", Vector2(40730, 499), Vector2(40730, 440)],
		["leaf/44160/490", Vector2(41035, 329), Vector2(41235, 245)],
	],
}


func _build_campaign_collectibles() -> void:
	super._build_campaign_collectibles()
	# Mover AL MISMO objeto después de la distribución preserva también
	# qué ID se asignó a cada premio vecino y el estado de guardados previos.
	# La nueva coordenada se declara para las capturas/documentación.
	if not _authored_campaign or DEFINITION.world_id != "world_03":
		return
	var sites: Dictionary = get_meta(&"route_feature_pickups", {})
	for planned: Array in OPTICAL_REWARD_ADJUSTMENTS.get(DEFINITION.level_number, []):
		var id := DEFINITION.level_id + "/" + String(planned[0])
		var item: ForestCollectible
		for candidate in collectibles:
			if candidate.persistent_id == id:
				item = candidate
				break
		if not is_instance_valid(item) or item.position != planned[1] or item.crystal:
			push_error("Ruinas: cambió el premio óptico histórico " + id)
			continue
		item.position = planned[2]
		if sites.has(planned[1]):
			var label: String = sites[planned[1]]
			sites.erase(planned[1])
			sites[planned[2]] = label
	set_meta(&"route_feature_pickups", sites)
	ROOFS.install(self)


func _route_collectible(legacy: Vector2, crystal: bool = false) -> void:
	# Solo se traslada la coordenada física del cristal indicado, una vez
	# por aventura. El recurso histórico y el identificador de colección
	# permanecen intactos para partidas que ya lo hubieran conseguido.
	if crystal:
		var site := VARIATION.crystal_site(self, legacy)
		if not site.is_empty():
			_add_collectible(site.crystal_reward, true, legacy)
			collectibles[-1].set_meta(&"ruins_crystal_route", site.id)
			return
	super._route_collectible(legacy, crystal)
