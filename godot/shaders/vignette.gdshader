shader_type canvas_item;
// Bildnachbearbeitung über der 3D-Ansicht: Farbwärme, Vignette, rote Trefferanzeige (aus Aethervale).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float hurt = 0.0;
uniform float heal = 0.0;
uniform float flash = 0.0;  // heller Blitz beim Hochbeamen   // grüner Schimmer beim Heilen
uniform float warmth = 0.0; // -1 kühl … +1 warm

void fragment() {
	vec3 col = texture(screen_tex, SCREEN_UV).rgb;
	col *= vec3(1.0 + 0.1 * warmth, 1.0 + 0.02 * warmth, 1.0 - 0.12 * warmth);
	vec2 c = UV - 0.5;
	float r = dot(c, c);
	col *= 1.0 - smoothstep(0.2, 0.8, r) * 0.35;
	col = mix(col, vec3(0.77, 0.16, 0.24), smoothstep(0.08, 0.5, r) * hurt * 0.65);
	col = mix(col, vec3(0.28, 0.92, 0.45), smoothstep(0.06, 0.45, r) * heal * 0.55);
	col += vec3(0.02, 0.07, 0.03) * heal;
	col = mix(col, vec3(0.9, 1.0, 0.98), flash);
	COLOR = vec4(col, 1.0);
}
