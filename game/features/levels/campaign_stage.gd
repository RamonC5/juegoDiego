class_name CampaignStage
extends ForestStage
## Composición de terreno, secretos y dinámica principal de los seis biomas.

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
	add_child(tile)


func _build_scenery() -> void:
	var palette: Array = PALETTES.get(DEFINITION.world_id, [Color("4c382e"), Color("ddd5aa")])
	for at in checkpoint_positions():
		var lamp := _prop(3, at + Vector2(0, 6), 147.0, -2)
		lamp.modulate = palette[1]
	if DEFINITION.world_id == "world_08":
		var magma := Node2D.new()
		magma.z_index = -7
		magma.draw.connect(_draw_lava.bind(magma))
		add_child(magma)


func _draw_lava(magma: Node2D) -> void:
	var spans: Array[Rect2] = DEFINITION.ground_sections.duplicate()
	spans.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
	var edge: float = 0.0
	for land in spans:
		if land.position.x > edge:
			var width: float = land.position.x - edge
			magma.draw_rect(Rect2(edge, 723, width, 460), Color("71312e"))
			magma.draw_rect(Rect2(edge, 723, width, 28), Color("ed682f"))
			magma.draw_line(Vector2(edge, 724), Vector2(land.position.x, 724), Color("ffbd69"), 6.0)
		edge = maxf(edge, land.end.x)
