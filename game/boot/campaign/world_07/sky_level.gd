extends "res://game/boot/campaign_level.gd"

const FLIGHT_STAGE := preload("res://game/features/levels/biomes/sky_flight_stage.gd")

const PREVIEW := preload("res://game/features/levels/biomes/sky_camera_preview.gd")
const VERTICAL_PREVIEW_SPEED := 640.0
# Un campo vertical algo mayor solo en un lienzo lógico bajo. La escala
# es fija desde que se abre/redimensiona la escena: no hay zoom al girar,
# acelerar, saltar ni cambiar de mecanismo.
const FLIGHT_FIELD_HEIGHT := 660.0
const MIN_FLIGHT_ZOOM := 0.82

var _sky_camera_preview: PREVIEW
var _sky_vertical := 0.0
var _sky_last_position := Vector2(INF, INF)
var _sky_last_half := Vector2.ZERO

const SKY_BACKGROUND_PATH := "res://game/assets/textures/environments/islas_del_cielo/sea_of_clouds_v001.webp"


func _ready() -> void:
	super._ready()
	_sky_camera_preview = PREVIEW.new()
	_sky_camera_preview.setup(stage)
	_show_hint(stage.get_meta(&"biome_help"))


func _create_stage() -> ForestStage:
	return FLIGHT_STAGE.new()



func _create_backdrop() -> ForestBackdrop:
	# La panorámica nueva no contiene puentes fantasma. Lo que parece
	# transitable pertenece siempre al plano de colisión, no al decorado.
	var result := ForestBackdrop.new()
	result.background = load(SKY_BACKGROUND_PATH) as Texture2D
	return result


func _update_camera(delta: float) -> void:
	# La cámara compartida conserva su giro amortiguado y las correcciones
	# de los demás biomas. Este script solo se usa en las tres Islas, nunca
	# en Alisol; _process del padre sincroniza el centro con el fondo.
	if not is_instance_valid(_sky_camera_preview) or get_tree().paused:
		super._update_camera(delta)
		return
	var viewport_size := get_viewport_rect().size
	var scale := clampf(viewport_size.y / FLIGHT_FIELD_HEIGHT, MIN_FLIGHT_ZOOM, 1.0)
	var half := viewport_size * 0.5 / scale
	if half != _sky_last_half:
		_camera.zoom = Vector2.ONE * scale
		_camera_look_reset = true
	var reset := _camera_look_reset or half != _sky_last_half or not _sky_last_position.is_finite() \
		or player.position.distance_to(_sky_last_position) > maxf(190.0, player.velocity.length() * delta * 2.0 + 26.0)
	var hud_bottom := _top_panel.position.y + _top_panel.size.y
	_sky_camera_preview.update(player, half, settings.menu_reduced_motion, scale, hud_bottom)
	super._update_camera(delta)
	var desired := _sky_camera_preview.vertical_shift
	if reset:
		_sky_vertical = desired
	else:
		var speed := minf(VERTICAL_PREVIEW_SPEED, 420.0) if settings.menu_reduced_motion else VERTICAL_PREVIEW_SPEED
		_sky_vertical = move_toward(_sky_vertical, desired, delta * speed)
	_camera.position.y = clampf(player.position.y - 240.0 + _sky_vertical, -170.0, 1020.0)
	_sky_last_position = player.position
	_sky_last_half = half


func _horizontal_framing(half_width: float) -> float:
	var normal := super._horizontal_framing(half_width)
	if not is_instance_valid(_sky_camera_preview):
		return normal
	var preview := _sky_camera_preview.horizontal_lead
	# El único centro horizontal lo sigue integrando main._update_look;
	# jamás sustituirlo por la posición de una vela ni crear otro resorte.
	if absf(preview) > absf(normal) and (normal * preview >= 0.0 or absf(normal) < 1.0):
		return preview
	return normal
