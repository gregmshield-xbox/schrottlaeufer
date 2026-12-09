// Gemalter Zwei-Ton-Look aus Aethervale: weiche Licht/Schatten-Kante, Lichtkante am Rand (Rim),
// Himmelsschimmer im Schatten kommt aus dem Umgebungslicht.
// Für Schrottläufer angepasst: world_scale (Spieleinheiten -> Meter), Textur auch per Weltprojektion.
uniform vec4 albedo : source_color = vec4(1.0);
uniform bool use_vertex_color = false;
uniform bool use_tex = false;
uniform bool tex_world = false;   // Textur über Weltkoordinaten (Fassaden, Dächer)
uniform vec2 tex_scale = vec2(1.0, 1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float world_scale = 0.036; // 1 Einheit ≈ 3,6 cm
uniform float paint = 0.0;         // Pinselstrich-Variation und trockene Flecken (0..1)
uniform float rim_strength = 0.35;
uniform float metal_sheen = 0.0;   // leichter Glanz für Metall
uniform vec4 emission : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;
uniform float desat = 0.0;        // Farben dämpfen (0..1)

varying vec3 w_pos;
varying vec3 w_nrm;

float t_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float t_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(t_hash(i), t_hash(i + vec2(1.0, 0.0)), f.x),
		mix(t_hash(i + vec2(0.0, 1.0)), t_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 c = albedo.rgb;
	if (use_vertex_color) {
		c *= COLOR.rgb;
	}
	vec3 n = abs(w_nrm);
	if (use_tex) {
		vec2 uv = UV * tex_scale;
		if (tex_world) {
			uv = (n.y > 0.6 ? w_pos.xz : (n.x > n.z ? vec2(w_pos.z, -w_pos.y) : vec2(w_pos.x, -w_pos.y))) * tex_scale;
		}
		c *= texture(albedo_tex, uv).rgb;
	}
	if (desat > 0.0) {
		c = mix(c, vec3(dot(c, vec3(0.299, 0.587, 0.114))), desat);
	}
	vec3 wp = w_pos * world_scale;
	vec2 puv = n.y > 0.6 ? wp.xz : (n.x > n.z ? wp.zy : wp.xy);
	if (paint > 0.0) {
		float brush = t_noise(puv * 0.35) * 0.6 + t_noise(puv * 1.7 + 7.0) * 0.4;
		c *= mix(1.0 - 0.14 * paint, 1.0 + 0.14 * paint, brush);
		float dry = smoothstep(0.55, 0.85, t_noise(puv * 0.05 + 3.0)) * paint;
		c = mix(c, c * vec3(1.22, 1.08, 0.68), dry * 0.55);
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = emission.rgb * emission_energy;
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float shadow = smoothstep(0.25, 0.6, ATTENUATION);
	float lit = smoothstep(-0.05, 0.15, d) * shadow;
	DIFFUSE_LIGHT += lit * LIGHT_COLOR * 1.1 / PI;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	rim *= smoothstep(-0.3, 0.3, d) * shadow;
	DIFFUSE_LIGHT += rim * rim_strength * LIGHT_COLOR / PI;
	if (metal_sheen > 0.0) {
		vec3 h = normalize(LIGHT + VIEW);
		float s = smoothstep(0.92, 0.97, dot(NORMAL, h)) * shadow;
		SPECULAR_LIGHT += s * metal_sheen * LIGHT_COLOR;
	}
}
