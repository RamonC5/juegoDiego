class_name CampaignStage
extends ForestStage
## Composición de terreno, secretos y dinámica principal de los seis biomas.

const STONE_EDGES := preload("res://game/features/levels/biomes/campaign_stone_edges.gd")
const TILE := preload("res://game/features/levels/campaign_platform.gdshader")
const PALETTES := {
	"world_03": [Color("644470"), Color("f5cb91")],
	"world_04": [Color("235276"), Color("def8ff")],
	"world_05": [Color("362252"), Color("daa7f7")],
	"world_06": [Color("263727"), Color("abc06b")],
	"world_07": [Color("455a93"), Color("fff3dc")],
	"world_08": [Color("251d32"), Color("dba58c")],
}
const BIOME_TERRAIN_PATH := "res://game/assets/textures/environments/campaign/biome_terrain_v001.webp"
const BIOME_UNDERLAYER: Array[Color] = [
	Color("a36122"), Color("3495cb"), Color("4c3252"),
	Color("3f2c13"), Color("cec4ad"), Color("1d1715"),
]
var _biome_terrain: Texture2D
var _biome_cell: Rect2
var _biome_underlayer := Color("242023")
var _tile_material: ShaderMaterial
var _world_palette: Array
var _secret_data: Dictionary = {}
var campaign_secret: CampaignSecret
var volcano_lava: Node2D
var _lava_recovery := -1


func _ready() -> void:
	_world_palette = PALETTES.get(DEFINITION.world_id, [Color("4c382e"), Color("ddd5aa")])
	var biome_index := int(DEFINITION.world_id.get_slice("_", 1)) - 3
	if biome_index >= 0 and biome_index < BIOME_UNDERLAYER.size() and ResourceLoader.exists(BIOME_TERRAIN_PATH):
		_biome_terrain = load(BIOME_TERRAIN_PATH) as Texture2D
		if _biome_terrain != null:
			var size: Vector2 = _biome_terrain.get_size() / Vector2(2, 3)
			var column: int = biome_index % 2
			var row: int = biome_index / 2
			_biome_cell = Rect2(Vector2(column, row) * size + Vector2(1, 0), size - Vector2(2, 1))
			_biome_underlayer = BIOME_UNDERLAYER[biome_index]
	_tile_material = ShaderMaterial.new()
	_tile_material.shader = TILE
	_tile_material.set_shader_parameter("shadow_tint", _world_palette[0])
	_tile_material.set_shader_parameter("light_tint", _world_palette[1])
	var location := "res://game/data/worlds/%s/secret_%02d.json" % [DEFINITION.world_id, DEFINITION.level_number]
	if DEFINITION.level_number < 4 and FileAccess.file_exists(location):
		var info: Variant = JSON.parse_string(FileAccess.get_file_as_string(location))
		if info is Dictionary and info.has("x"):
			_secret_data.assign(info)
			if original_definition != null:
				_secret_data.x = route_pacing.project(float(info.x))
	super._ready()
	if DEFINITION.world_id == "world_08" and DEFINITION.level_number in [1, 2, 3]:
		if _authored_campaign:
			load("res://game/features/levels/biomes/volcan_bank_forks.gd").place_rewards(self)
		volcano_lava = load("res://game/features/levels/biomes/obsidian_lava_field.gd").new()
		volcano_lava.name = "CauceDeLava"
		volcano_lava.stage = self
		add_child(volcano_lava)
		var lesson := "La lava burbujea antes de lanzar una bola. Salta cuando vuelva a bajar. Una caída cuesta un corazón."
		set_meta(&"biome_help", str(get_meta(&"biome_help", "")) + " " + lesson)


func _install_route_dynamics() -> void:
	CampaignBiomes.install(self)



func _add_ground_with_tunnel(rect: Rect2) -> void:
	if _secret_data.get("placement", "") != "lower" or not is_equal_approx(rect.position.y, 600.0):
		_add_platform(rect, true)
		return
	var left: float = float(_secret_data.x)
	var right := left + CampaignSecret.WIDTH
	if rect.end.x <= left or rect.position.x >= right:
		_add_platform(rect, true)
		return
	if rect.position.x < left:
		_add_platform(Rect2(rect.position, Vector2(left - rect.position.x, rect.size.y)), true)
	if rect.end.x > right:
		_add_platform(Rect2(right, rect.position.y, rect.end.x - right, rect.size.y), true)


func _build_secret() -> void:
	if _secret_data.is_empty():
		return
	campaign_secret = CampaignSecret.new()
	campaign_secret.position.x = float(_secret_data.x)
	campaign_secret.stage = self
	campaign_secret.data = _secret_data
	campaign_secret.world_palette = _world_palette
	add_child(campaign_secret)


func start(hero: DiegoPlayer) -> void:
	super.start(hero)
	if campaign_secret != null:
		campaign_secret.attach_hero(hero)


func respawn_player() -> void:
	if campaign_secret != null:
		campaign_secret.reset_attempt()
	super.respawn_player()


func secret_discovered() -> bool:
	return super.secret_discovered() or (is_instance_valid(campaign_secret) and campaign_secret.has_persistent_prize())


func _add_platform(rect: Rect2, ground: bool, visible_art: bool = true) -> void:
	var tile := ForestPlatform.new()
	tile.position = rect.position
	tile.dimensions = rect.size
	tile.is_ground = ground
	tile.visible = visible_art
	tile.z_index = -1
	if _biome_terrain == null:
		tile.material = _tile_material
	else:
		tile.biome_terrain = _biome_terrain
		tile.biome_cell = _biome_cell
		tile.biome_underlayer = _biome_underlayer
		if DEFINITION.world_id in ["world_03", "world_05"]:
			tile.draw.connect(STONE_EDGES.draw.bind(tile, DEFINITION.world_id))
		if DEFINITION.world_id == "world_05":
			# Geodas del suelo como material; los pulsos de uso siguen separados.
			tile.self_modulate = Color("afb0c1")
		tile.biome_edge_profile = int(DEFINITION.world_id.right(2))
	add_child(tile)


func _build_scenery() -> void:
	# La escenografía de campaña sale del fondo del bioma, no del bosque.
	# El campo de lava se instala cuando termina la geometría del volcán.
	pass


func fall_into_volcano() -> void:
	if not is_instance_valid(player) or player.dead or player.celebrating or completed:
		return
	_lava_recovery = player.health - 1
	var replay := get_node_or_null("Dominio")
	if is_instance_valid(replay):
		replay.call("invalidate_fall")
	if _lava_recovery <= 0:
		_lava_recovery = -1
		player._die()
	else:
		respawn_player()
		hint_requested.emit("La lava te quitó un corazón. Conservas las llaves y reapareces en el último farol.")


func remaining_health_on_respawn() -> int:
	var remaining := _lava_recovery
	_lava_recovery = -1
	return remaining


func lava_camera_floor(at: Vector2) -> float:
	var floor_y: float = volcano_lava.lava_camera_floor(at) if is_instance_valid(volcano_lava) else 0.0
	# Anticipar el reencuentro físico en las cornisas de fundición; no
	# tocar el zoom ni el encuadre de los puentes de lava originales.
	if _authored_campaign and DEFINITION.world_id == "world_08":
		var half_height := get_viewport_rect().size.y * 0.5
		for fork in get_meta(&"campaign_forks_v1", []):
			var distance := maxf(maxf(fork.start.x-at.x,at.x-fork.merge.x),0.0)
			if distance > 180.0:
				continue
			var desired := minf(628.0,at.y+maxf(96.0,half_height-60.0))
			var anchor := at.y-240.0+half_height
			floor_y = maxf(floor_y,lerpf(desired,anchor,smoothstep(0.0,180.0,distance)))
	return floor_y
