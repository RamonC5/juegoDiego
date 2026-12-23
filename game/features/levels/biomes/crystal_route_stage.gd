extends CampaignStage
## Sólo se compone en las tres aventuras de Cuevas, sobre una copia de los
## datos compactados. El premio recolocado se guarda con su ID histórico.
const ROUTE_ART := "res://game/features/levels/biomes/crystal_route_art.gd"
const VARIATION := preload("res://game/features/levels/biomes/crystal_route_variation.gd")


func apply_route_pacing() -> void:
	super.apply_route_pacing()
	VARIATION.apply(self)


func _install_route_dynamics() -> void:
	super._install_route_dynamics()
	var prizes: Dictionary = get_meta(&"route_feature_pickups", {})
	VARIATION.append_rewards(self, prizes)
	set_meta(&"route_feature_pickups", prizes)
	if ResourceLoader.exists(ROUTE_ART):
		load(ROUTE_ART).install(self)


func _route_collectible(legacy: Vector2, crystal: bool = false) -> void:
	if crystal and _authored_campaign and DEFINITION.world_id == "world_05":
		var site := VARIATION.crystal_site(self, legacy)
		if not site.is_empty():
			_add_collectible(site.crystal_reward, true, legacy)
			collectibles[-1].set_meta(&"crystal_route_reward", site.id)
			return
	super._route_collectible(legacy, crystal)
