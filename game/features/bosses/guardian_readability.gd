extends Node2D
## Draws a specular notch on the physical weak-point artwork. No hitboxes,
## no state evolution, no animated UI. Separated from the character mesh
## so that the glint stays aligned even when that mesh compresses or banks.

const AMBIENCE := {
	"escaral": [Color("fff0b2"), Color("563729"), 0.42],
	"ventisquin": [Color("bed7ef"), Color("231f40"), 0.46],
	"amatista": [Color("d6adcc"), Color("17182e"), 0.82],
	"manglon": [Color("ceb58b"), Color("261c24"), 0.50],
	"alisol": [Color("dbe9ee"), Color("252339"), 0.60],
	"calderon": [Color("ffd19f"), Color("1d1424"), 0.87],
	"corazan": [Color("ffddb4"), Color("403348"), 0.32],
}
# Position in the open-pose source cell, then the size and bevel geometry in
# stage coordinates. The margins deliberately leave the original core visible.
const CORES := {
	"nudor": [Vector2(0.510, 0.504), Vector2(26, 33), 1, Color("fff0b9")],
	"corazan": [Vector2(0.300, 0.665), Vector2(20, 22), 0, Color("fff4db")],
	"escaral": [Vector2(0.648, 0.389), Vector2(26, 25), 0, Color("fff4bc")],
	"ventisquin": [Vector2(0.378, 0.640), Vector2(20, 23), 0, Color("e6fdff")],
	"amatista": [Vector2(0.436, 0.700), Vector2(23, 28), 1, Color("fae3fd")],
	"manglon": [Vector2(0.562, 0.535), Vector2(18, 19), 0, Color("ffedc1")],
	"alisol": [Vector2(0.402, 0.534), Vector2(23, 25), 1, Color("fff2cb")],
	"calderon": [Vector2(0.465, 0.604), Vector2(26, 25), 2, Color("ffedbb")],
}
const RELIEF := preload("res://game/features/bosses/guardian_relief.gdshader")

var source: Sprite2D
var boss_id: String
var openness := 0.0
var _last_light := Vector3.ZERO


static func material_for(piece: AtlasTexture, id: String, image_scale: float) -> ShaderMaterial:
	var value: Array = AMBIENCE[id]
	var material := ShaderMaterial.new()
	material.shader = RELIEF
	var local_box := piece.region
	var size := piece.atlas.get_size()
	var limits := Vector4(local_box.position.x / size.x, local_box.position.y / size.y,
		local_box.end.x / size.x, local_box.end.y / size.y)
	material.set_shader_parameter("uv_box", limits)
	material.set_shader_parameter("rim_ink", value[0])
	material.set_shader_parameter("shadow_ink", value[1])
	material.set_shader_parameter("relief", value[2])
	material.set_shader_parameter("edge_pixels", clampf(2.5 / image_scale, 3.0, 13.0))
	return material


# Reloj del encuentro: la pausa también congela el relieve. Ningún oscilador libre.
static func light_for(phase: int, charge: float, hurt: bool, elapsed: float, reduced: bool) -> Vector3:
	var recoil := 1.0 - smoothstep(0.0, 0.27, elapsed) if hurt and not reduced else 0.0
	return Vector3(clampf(charge, 0.0, 1.0), clampf((phase - 1) * 0.50, 0.0, 1.0), recoil)


func illuminate(body: Sprite2D, exposed: Sprite2D, limb: Sprite2D, light: Vector3) -> void:
	if light == _last_light:
		return
	_last_light = light
	for part: Sprite2D in [body, exposed, limb]:
		var shader := part.material as ShaderMaterial
		shader.set_shader_parameter("combat_light", light)


func paint(art: Sprite2D, id: String, opening: float) -> void:
	source = art
	boss_id = id
	openness = opening
	visible = opening > 0.01
	if visible:
		queue_redraw()


func core_position() -> Vector2:
	var uv: Vector2 = CORES[boss_id][0]
	var rect := source.get_rect()
	return to_local(source.to_global(rect.position + rect.size * uv))


func _draw() -> void:
	if not is_instance_valid(source) or openness <= 0.01:
		return
	var spec: Array = CORES[boss_id]
	var spot := core_position()
	var size: Vector2 = spec[1]
	var lit := Color(spec[3], 0.90 * openness)
	var recess := Color(0.10, 0.06, 0.14, 0.78 * openness)
	var outline := PackedVector2Array()
	match int(spec[2]):
		0:
			for i in 12:
				var arc := lerpf(PI * 0.98, PI * 1.75, float(i) / 11.0)
				outline.append(spot + Vector2.from_angle(arc) * size)
		1:
			outline = PackedVector2Array([spot + Vector2(-size.x * 0.92, -4),
				spot + Vector2(-size.x * 0.44, -size.y * 0.64), spot + Vector2(0, -size.y),
				spot + Vector2(size.x * 0.61, -size.y * 0.42)])
		_:
			outline = PackedVector2Array([spot + Vector2(-size.x, -4),
				spot + Vector2(-size.x * 0.67, -size.y * 0.63), spot + Vector2(-size.x * 0.20, -size.y * 0.83),
				spot + Vector2(size.x * 0.58, -size.y * 0.67), spot + Vector2(size.x, -4)])
	draw_polyline(outline, recess, 5.2, true)
	draw_polyline(outline, lit, 2.2, true)
