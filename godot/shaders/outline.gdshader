shader_type spatial;
// Feine, warme Kontur an Figuren (aus Aethervale).
render_mode unshaded, cull_front, shadows_disabled;

uniform float thickness = 0.8;
uniform vec4 line_color : source_color = vec4(0.16, 0.12, 0.1, 1.0);

void vertex() {
	VERTEX += NORMAL * thickness;
}

void fragment() {
	ALBEDO = line_color.rgb;
}
