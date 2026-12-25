shader_type canvas_item;
render_mode unshaded;
#include "res://game/features/enemies/fauna/enemy_palette.gdshaderinc"

varying vec4 tint;
void vertex() { tint = COLOR; }

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	vec3 lit = palette_body(pixel.rgb);
	if (palette_enabled) {
		// Solo ribete interior de la piel; el resto del dibujo (roca,
		// electricidad y burbujas) no pasa por este material.
		vec2 step_uv = vec2(.021, .034);
		float crest = 1.0-smoothstep(.12,.58,texture(TEXTURE, clamp(UV-step_uv, vec2(0.), vec2(1.))).a);
		float underside = 1.0-smoothstep(.12,.58,texture(TEXTURE, clamp(UV+step_uv, vec2(0.), vec2(1.))).a);
		vec2 side = vec2(-step_uv.x,step_uv.y);
		float a = 1.0-smoothstep(.12,.58,texture(TEXTURE,clamp(UV-side,vec2(0.),vec2(1.))).a);
		float b = 1.0-smoothstep(.12,.58,texture(TEXTURE,clamp(UV+side,vec2(0.),vec2(1.))).a);
		float edge = max(max(crest,underside),max(a,b));
		float fa = 1.0-smoothstep(.12,.58,texture(TEXTURE,clamp(UV-step_uv*2.15,vec2(0.),vec2(1.))).a);
		float fb = 1.0-smoothstep(.12,.58,texture(TEXTURE,clamp(UV-side*2.15,vec2(0.),vec2(1.))).a);
		float inner = max(fa,fb)*(1.0-edge);
		vec3 occlusion = lit*.28 + vec3(.035,.025,.060);
		vec3 reflected = mix(lit,vec3(.98,.95,.85),.71);
		lit = mix(lit,occlusion,edge*palette_edge.y);
		lit = mix(lit,reflected,inner*palette_edge.x);
	}
	COLOR = vec4(lit,pixel.a)*tint;
}
