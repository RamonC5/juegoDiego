extends "res://tools/tests/test_crystal_revision_negative.gd"
## Solo captura/QA. El filtro afecta al viewport completo y fue añadido
## después del HUD real; no modifica protagonistas, inputs ni producción.
## Recorre los mismos contactos de la prueba adversaria con sonido nulo.
var monochrome: CanvasLayer

func _run() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("Necesita renderer Compatibility real para verificar el filtro")
		quit(2)
		return
	monochrome=CanvasLayer.new()
	monochrome.layer=200
	root.add_child(monochrome)
	var overlay:=ColorRect.new()
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.focus_mode=Control.FOCUS_NONE
	monochrome.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var material:=ShaderMaterial.new()
	var shader:=Shader.new()
	shader.code="""shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
void fragment() {
	vec3 rgb=texture(screen_texture, SCREEN_UV).rgb;
	float l=dot(rgb,vec3(0.299,0.587,0.114));
	COLOR=vec4(vec3(l),1.0);
}
"""
	material.shader=shader
	overlay.material=material
	await super._run()

func _snap(name: String) -> void:
	await super._snap(name)
	await RenderingServer.frame_post_draw
	var sample:=root.get_texture().get_image()
	var bounds:=sample.get_size()
	var max_chroma:=0.0
	var minimum:=1.0
	var maximum:=0.0
	for y in range(5,bounds.y,13):
		for x in range(5,bounds.x,13):
			var color:=sample.get_pixel(x,y)
			var lo:=minf(color.r,minf(color.g,color.b))
			var hi:=maxf(color.r,maxf(color.g,color.b))
			max_chroma=maxf(max_chroma,hi-lo)
			minimum=minf(minimum,lo)
			maximum=maxf(maximum,hi)
	_check(max_chroma<=1.0/255.0+0.001 and maximum-minimum>0.45 and AudioServer.is_bus_mute(0),
		name+": viewport monocromo verificado, rango luminancia %.3f…%.3f, cromaticidad %.5f, silencio real" %[minimum,maximum,max_chroma])
