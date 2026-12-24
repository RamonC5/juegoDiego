extends CampaignStage
## Sólo se compone en las tres aventuras de Cuevas, sobre una copia de los
## datos compactados. El premio recolocado se guarda con su ID histórico.
const ROUTE_ART := "res://game/features/levels/biomes/crystal_route_art.gd"
const CAMPAIGN_FORKS := preload("res://game/features/levels/biomes/crystal_campaign_forks.gd")
const VARIATION := preload("res://game/features/levels/biomes/crystal_route_variation.gd")


func apply_route_pacing() -> void:
	super.apply_route_pacing()
	VARIATION.apply(self)
	CAMPAIGN_FORKS.apply(self)


func _install_route_dynamics() -> void:
	super._install_route_dynamics()
	var prizes: Dictionary = get_meta(&"route_feature_pickups", {})
	VARIATION.append_rewards(self, prizes)
	set_meta(&"route_feature_pickups", prizes)
	if ResourceLoader.exists(ROUTE_ART):
		load(ROUTE_ART).install(self)
	CAMPAIGN_FORKS.install(self)


func _route_collectible(legacy: Vector2, crystal: bool = false) -> void:
	if crystal and _authored_campaign and DEFINITION.world_id == "world_05":
		var site := VARIATION.crystal_site(self, legacy)
		if not site.is_empty():
			_add_collectible(site.crystal_reward, true, legacy)
			collectibles[-1].set_meta(&"crystal_route_reward", site.id)
			return
	super._route_collectible(legacy, crystal)


# Reservar la lectura del cristal especial: la distribución de gemas
# comunes usa posiciones históricas y, al trasladar un cristal, puede
# mantener una pieza sobre su mismo dibujo. Retocar solamente la
# pieza vecina DESPUÉS del roster perpetúa todos los IDs.
const COMMON_CLEARANCE := {
	1: [
		["leaf/34680/551", Vector2(31220,300), Vector2(31077,301)],
	],
	3: [
		["leaf/15140/551", Vector2(15201,167), Vector2(14320,448)],
		["leaf/15330/551", Vector2(15283,167), Vector2(15430,448)],
	],
}


func _build_campaign_collectibles() -> void:
	super._build_campaign_collectibles()
	if not _authored_campaign or DEFINITION.world_id != "world_05":
		return
	var sites: Dictionary = get_meta(&"route_feature_pickups", {})
	for move: Array in COMMON_CLEARANCE.get(DEFINITION.level_number, []):
		var id := DEFINITION.level_id + "/" + String(move[0])
		var item: ForestCollectible
		for candidate in collectibles:
			if candidate.persistent_id == id:
				item = candidate
				break
		# La coincidencia exacta acredita el ajuste de autoría. Si una
		# revisión posterior cambia el roster físico, la comprobación
		# de separación detecta el problema sin mover otro ID.
		if not is_instance_valid(item) or item.crystal or item.position != move[1]:
			continue
		item.position = move[2]
		if sites.has(move[1]):
			var label := str(sites[move[1]])
			sites.erase(move[1])
			sites[move[2]] = label
	set_meta(&"route_feature_pickups", sites)
