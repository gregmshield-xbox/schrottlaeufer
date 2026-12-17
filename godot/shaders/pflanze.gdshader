shader_type spatial;
render_mode cull_disabled;
// Pflanzen mit Foto-Oberfläche (Poly Haven, CC0): Gras als Karten mit Transparenz, Farne und Büsche als echte Modelle.
// Leichter Wind, Färbung je Pflanze über die Instanzfarbe.

uniform sampler2D alb_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D arm_tex : filter_linear_mipmap;
uniform bool card = false;       // Grasbüschel-Karte: Transparenz, Licht eher von oben
uniform bool use_nrm = false;
uniform bool use_arm = false;
uniform bool use_vertex_color = true;
uniform float wind = 1.0;
uniform float wind_h = 20.0;     // Höhe (Modell-Einheiten), ab der sich die Pflanze voll bewegt
uniform float frost = 0.0;       // Raureif und Schnee (Frostheim)
uniform bool keep_n = false;     // Bäume: Licht-Normalen aus dem Modell (Krone nach außen), auch auf der Rückseite
uniform float backlight = 0.0;   // Licht scheint durch Blätter
uniform float base_dark = 0.7;   // wie dunkel der Fuß einer Karte ist

varying float sway_h;
varying float up;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float h = card ? (1.0 - UV.y) : clamp(VERTEX.y / wind_h, 0.0, 1.0);
	sway_h = h;
	float ph = o.x * 0.013 + o.z * 0.017;
	float w = sin(TIME * 1.6 + ph) * 0.7 + sin(TIME * 2.9 + ph * 1.7) * 0.3;
	VERTEX.x += w * h * h * wind * 1.4;
	VERTEX.z += cos(TIME * 1.3 + ph) * h * h * wind * 0.6;
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	if (card && !keep_n) {
		NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.85));
	}
}

void fragment() {
	vec4 a = texture(alb_tex, UV);
	vec3 c = a.rgb;
	if (use_vertex_color) {
		c *= COLOR.rgb;
	}
	if (card) {
		ALPHA = a.a;
		ALPHA_SCISSOR_THRESHOLD = 0.5;
		// unten im Büschel dunkler (Eigenschatten)
		c *= mix(base_dark, 1.05, smoothstep(0.0, 0.5, sway_h));
	}
	if (frost > 0.0) {
		float l = dot(c, vec3(0.299, 0.587, 0.114));
		c = mix(c, vec3(l * 0.6 + 0.35), frost * (0.6 + 0.4 * abs(up)));
	}
	if (keep_n && !FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = c;
	if (backlight > 0.0) {
		BACKLIGHT = c * backlight;
	}
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
	if (keep_n) {
		// Bäume: kein Glanz, sonst leuchten die Kronen gegen die Sonne weiß
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	}
	if (use_nrm) {
		NORMAL_MAP = texture(nrm_tex, UV).rgb;
	}
	if (use_arm) {
		vec3 arm = texture(arm_tex, UV).rgb;
		AO = arm.r;
		ROUGHNESS = arm.g;
	}
}
