extends RefCounted
## Sustituye el desvío de escalones genérico de Ruinas y Cuevas, en la misma
## bancada y sin añadir longitud, llaves, faroles ni una zona secreta.

const SUN_PATH := "res://game/features/levels/biomes/solar_counterweights.gd"
const CRYSTAL_PATH := "res://game/features/levels/biomes/crystal_echo_fork.gd"


static func install(stage: ForestStage, anchor: float) -> void:
	var solar := stage.DEFINITION.world_id == "world_03"
	var script: GDScript = load(SUN_PATH if solar else CRYSTAL_PATH)
	var route := script.new() as Node2D
	route.position.x = anchor
	route.set("stage", stage)
	stage.add_child(route)
	if solar:
		stage.set_meta("biome_help", "Ruinas del Sol · Agáchate en el disco iluminado. Aterriza sobre los pedales para girar los espejos. En el desvío, cambiar la luz levanta una losa y baja la otra; se puede seguir por debajo.")
	else:
		stage.set_meta("biome_help", "Cuevas de Cristal · Detente en las placas siguiendo las figuras. En la veta luminosa, espera en la repisa: cuando las cubiertas encajan, cruza entre ellas.")
