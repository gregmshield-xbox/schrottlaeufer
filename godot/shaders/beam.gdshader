shader_type spatial;
// Suchscheinwerfer-Lichtkegel: hell an der Lampe, weich auslaufend, weiche Ränder,
// treibender Staub im Licht. Die Kegelspitze liegt oben (Kegelmesh mit oberem Radius 0).
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 col : source_color = vec4(0.35, 0.85, 1.0, 1.0);
uniform float strength = 0.35;
uniform float len = 200.0;      // Kegellänge in Modell-Einheiten
uniform float t_off = 0.0;

varying float along;
varying vec3 l_pos;

float b_hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float b_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(b_hash(i), b_hash(i + vec3(1, 0, 0)), f.x), mix(b_hash(i + vec3(0, 1, 0)), b_hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(b_hash(i + vec3(0, 0, 1)), b_hash(i + vec3(1, 0, 1)), f.x), mix(b_hash(i + vec3(0, 1, 1)), b_hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	along = clamp(0.5 - VERTEX.y / len, 0.0, 1.0);
	l_pos = VERTEX;
}

void fragment() {
	// weicher Rand: am Kegelrand (Fläche schräg zur Kamera) fast unsichtbar
	float edge = abs(dot(normalize(NORMAL), normalize(VIEW)));
	edge = smoothstep(0.05, 0.8, edge);
	// hell an der Lampe, nach vorn auslaufend
	float fall = pow(1.0 - along, 1.6) * 0.85 + 0.15 * (1.0 - along);
	float start = smoothstep(0.0, 0.05, along);
	// Staub im Licht, langsam treibend
	float dust = b_noise(l_pos * 0.06 + vec3(0.0, TIME * 0.6 + t_off, TIME * 0.25));
	dust = 0.7 + 0.6 * dust;
	float a = strength * edge * fall * start * dust;
	ALBEDO = col.rgb;
	ALPHA = clamp(a, 0.0, 1.0);
}
