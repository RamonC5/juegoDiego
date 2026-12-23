class_name ForestSecretTotem
extends Node2D
## Señal tallada propia de cada bioma. Solo arte: no intercepta el recorrido.

const FX := preload("res://game/core/components/painted_fx.gd")
const ART := preload("res://game/features/levels/mechanisms/biome_marker_art.gd")
const ANIMATION_RADIUS: float = 390.0

var world_id := "world_01"
var height := 171.0
var texture: Texture2D
var hero: DiegoPlayer
var _phase: float = 0.0
var _nearby: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	texture = ART.texture_for(world_id, true)
	# En Ruinas la estela de arenisca es alta y opaca: una capa frontal
	# ocultaba por completo a Diego cuando leía un ataque junto al secreto.
	# Mantenerla sobre la escena y por detrás de cuerpos/avisos, incluso
	# dentro de CampaignSecret (su padre tiene profundidad -2).
	if world_id == "world_03":
		z_as_relative = false
		z_index = -1
	else:
		z_index = 4
	add_to_group("biome_secret_totem")
	queue_redraw()


func _process(delta: float) -> void:
	var near: bool = is_instance_valid(hero) and hero.global_position.distance_squared_to(global_position) < ANIMATION_RADIUS * ANIMATION_RADIUS
	if not near:
		if _nearby:
			_nearby = false
			queue_redraw()
		return
	if _nearby and hero.reduced_actor_motion:
		return
	_nearby = true
	_phase = fposmod(_phase + delta, TAU * 100.0)
	queue_redraw()


func _draw() -> void:
	# La raíz queda a ras del suelo. El tronco no se estira ni oscila entero.
	var width := height * texture.get_width() / texture.get_height()
	draw_texture_rect(texture, Rect2(-width * 0.5, 4.0 - height, width, height), false)
	if _nearby:
		# Un reflejo sutil al acercarse. Sin icono de llave ni señal flotante.
		var pulse := 0.06 + 0.025 * sin(_phase * 1.5)
		FX.stamp(self, FX.STAR, Vector2(0, -height * 0.65), 31.0, Color(ART.hue_for(world_id), pulse * 8))
