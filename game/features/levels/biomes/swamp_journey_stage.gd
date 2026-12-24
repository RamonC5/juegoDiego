extends CampaignStage
## Composición de las tres aventuras del Pantano. El recurso original conserva
## IDs de colección, llaves, faroles, claros y secretos. Las otras escenas no
## cargan esta clase y nunca reciben su geometría ni los cambios de ruta.

const PHASE_HELP: Array[String] = [
	"Pantano de Raíces · Salta al tronco. Adelántate para acelerar y retrocede para frenar o invertir. En la segunda llave, atraca junto a la raíz húmeda y sube a las copas. Si pierdes el tronco, espera en la orilla.",
	"El muelle sumergido · Observa el nivel del agua y sus burbujas. Agáchate en el amarre de la orilla para anticipar la marea. Con bajamar, salta a las raíces que quedan al descubierto. Puedes volver a embarcar; al subir el agua, el tronco vuelve al muelle. Las raíces altas nunca dejan de ser una salida.",
	"El corazón del pantano · Quédate quieto y agáchate en el centro del tronco para cambiar la compuerta. El raudal es más rápido bajo la rama: mantente agachado. Por el remanso puedes descansar en raíces: agáchate allí para llamar al tronco. Los dos cauces vuelven a unirse antes de la llave.",
]
const LONG_FORK := preload("res://game/features/levels/biomes/swamp_long_fork.gd")
const CANOPY := preload("res://game/features/levels/biomes/swamp_canopy_fork.gd")
const DOCK_ID := &"pantano_1_key_dock"
const DOCK_PULL := 156.0

var key_dock_gap := Vector2.ZERO
var key_dock: RootSwamp
var _long_fork: Node2D


func apply_route_pacing() -> void:
	super.apply_route_pacing()
	if not _authored_campaign or DEFINITION.level_number != 1:
		return
	var layout := DEFINITION.duplicate() as ForestLevelDefinition
	# La segunda llave conserva sus tres raíces escalonadas. Sustituimos un
	# paseo llano inmediatamente ANTES de ellas por un canal de poco calado.
	# Se conservan 280 px de terreno tras el claro central sin farol.
	var left := layout.checkpoints[1].x + 280.0
	var right := layout.key_positions[1].x - 769.0
	if right - left < 610.0:
		push_error("Manglar: el nuevo amarre ya no tiene sitio junto a la segunda llave.")
		return
	var banks: Array[Rect2] = []
	var split := false
	for bank in layout.ground_sections:
		if left > bank.position.x and right + 100.0 < bank.end.x and is_equal_approx(bank.position.y, 600.0):
			banks.append(Rect2(bank.position, Vector2(left - bank.position.x, bank.size.y)))
			banks.append(Rect2(Vector2(right, bank.position.y), Vector2(bank.end.x - right, bank.size.y)))
			split = true
		else:
			banks.append(bank)
	if not split:
		push_error("Manglar: no hay ribera de autoría que pueda abrirse sin perder los claros.")
		return
	layout.ground_sections = banks
	var track := MovingPlatformDefinition.new()
	track.platform_id = DOCK_ID
	track.display_name = "El amarre de la segunda llave"
	track.start_position = Vector2(left + DOCK_PULL, 615.0)
	track.end_position = Vector2(right - DOCK_PULL, 615.0)
	track.width = 240.0
	track.travel_seconds = 3.15
	track.stop_seconds = 2.75
	layout.moving_platforms = layout.moving_platforms.duplicate()
	layout.moving_platforms.append(track)
	# El único puesto de herramienta de este tramo quedaría en el agua.
	# Conserva su índice, tipo y acceso, colocándolo en el claro previo.
	var stations: Array[Vector3] = []
	for at in layout.object_spawns:
		if at.x > left - 36.0 and at.x < right + 36.0:
			stations.append(Vector3(left - 100.0, at.y, at.z))
		else:
			stations.append(at)
	layout.object_spawns = stations
	layout.route_hints = layout.route_hints.duplicate()
	layout.route_hints[left - 85.0] = "AMARRE DE LA LLAVE · Desplaza tu peso: cuando llegues a la raíz de la otra orilla, salta hasta ella. Desde allí sube a la llave del vivero."
	layout.route_hints[right + 44.0] = "Las raíces de la ribera forman una escalera. Desde la balsa puedes saltar directamente al primer apoyo."
	DEFINITION = layout
	key_dock_gap = Vector2(left, right)


func _install_route_dynamics() -> void:
	super._install_route_dynamics()
	set_meta(&"biome_help", PHASE_HELP[DEFINITION.level_number - 1])
	var prizes: Dictionary = get_meta(&"route_feature_pickups", {})
	match DEFINITION.level_number:
		1:
			for child in get_children():
				var crossing := child as RootSwamp
				if crossing != null and crossing.raft.definition.platform_id == DOCK_ID:
					key_dock = crossing
					break
			if is_instance_valid(key_dock):
				# Dos piezas del inventario antiguo premian amarrar y pasar
				# a la primera raíz real; no se crean IDs ni objetos nuevos.
				prizes[Vector2(key_dock_gap.y - 16.0, 511.0)] = "amarre de raíces"
				prizes[Vector2(key_dock_gap.y + 110.0, 459.0)] = "ascenso desde el tronco"
				set_meta(&"swamp_key_dock", key_dock)
		2:
			var tide := get_node_or_null("MuelleBajamar") as Node2D
			if is_instance_valid(tide):
				# Las raíces altas siguen siendo accesibles aunque suba la
				# marea. Señalan la ruta de recuperación sin esconder la meta.
				var decks: Array = tide.get_script().get_script_constant_map().get("HIGH", [])
				for i in mini(decks.size(), 2):
					var deck: Rect2 = decks[i]
					prizes[tide.position + Vector2(deck.get_center().x, deck.position.y - 48.0)] = "raíces de la pleamar"
				set_meta(&"swamp_tide_route", tide)
		3:
			var gate := get_meta(&"mangrove_refuge", null) as RootSwamp
			if is_instance_valid(gate) and gate.has_sluice:
				set_meta(&"swamp_course_gate", gate)
				# El remanso se recompensa sobre una raíz firme junto a la
				# unión de ambos cauces. No pone una llave bajo un techo.
				var resting: Variant = gate.get("resting_root_rect")
				if resting is Rect2 and resting.has_area():
					prizes[gate.position + Vector2(resting.get_center().x, resting.position.y - 48.0)] = "descanso del remanso"
				if gate.refuge_rect.has_area():
					var root_at := gate.position + gate.refuge_rect.get_center() - Vector2(0, gate.refuge_rect.size.y * 0.5 + 48.0)
					prizes[root_at] = "raíz del remanso junto al raudal"
				prizes[gate.far_bank + Vector2(106.0, -162.0)] = "reunión de los cauces"
	set_meta(&"route_feature_pickups", prizes)
	CANOPY.install(self)
	_long_fork = LONG_FORK.install(self)


func _build_campaign_collectibles() -> void:
	super._build_campaign_collectibles()
	CANOPY.reward_routes(self)
	if is_instance_valid(_long_fork):
		_long_fork.move_prizes()


func start(hero: DiegoPlayer) -> void:
	super.start(hero)
	if is_instance_valid(_long_fork):
		_long_fork.attach(hero)
