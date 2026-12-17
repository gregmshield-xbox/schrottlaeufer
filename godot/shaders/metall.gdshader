shader_type spatial;
render_mode cull_back;
// Ernter und Drohnen mit Foto-Metall (Poly Haven rusty_metal_02, CC0): lackiertes Blech mit Rost,
// Kratzern und Relief. Das Bild wird im Teil selbst projiziert (wandert nicht mit der Bewegung).
// Bild-Alpha = Rostmaske.

uniform vec4 col : source_color = vec4(0.9, 0.88, 0.84, 1.0);
uniform sampler2D alb_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float scale = 0.03;     // Wiederholungen pro Einheit (1 m = 27,6 Einheiten)
uniform float metal = 0.0;      // 0 = Lack, 1 = blankes Metall
uniform float rost = 0.35;      // wie viel Rost (0..1)
uniform float fill = 0.12;      // Aufhellung im Schatten
uniform float stoff = 0.0;      // Figuren: 1 = Segeltuch (matt), 0.75 = Leder; Helligkeit aus dem Foto ausgeglichen

varying vec3 l_pos;
varying vec3 l_nrm;

void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	l_pos = VERTEX * s;
	l_nrm = NORMAL;
}

void fragment() {
	vec3 n = normalize(l_nrm);
	vec3 an = abs(n);
	vec2 p;
	if (an.y > an.x && an.y > an.z) {
		p = l_pos.xz;
	} else if (an.x > an.z) {
		p = l_pos.zy;
	} else {
		p = l_pos.xy;
	}
	vec4 a = texture(alb_tex, p * scale);
	vec4 nm = texture(nrm_tex, p * scale);
	float lum = dot(a.rgb, vec3(0.299, 0.587, 0.114));
	// Lack in Teilfarbe, Helligkeit aus dem Foto (Kratzer, Flecken)
	vec3 paint = col.rgb * clamp(lum / 0.75, 0.55, 1.15);
	if (stoff > 0.0) {
		paint = col.rgb * clamp(lum / max(0.001, textureLod(alb_tex, vec2(0.5), 20.0).g), 0.7, 1.25);
	}
	float r = smoothstep(1.0 - rost, 1.0 - rost + 0.25, a.a * (0.7 + 0.3 * lum));
	vec3 rust = a.rgb * vec3(0.85, 0.75, 0.65);
	vec3 c = mix(paint, rust, r);
	ALBEDO = c;
	METALLIC = metal * (1.0 - r);
	ROUGHNESS = mix(mix(0.45, nm.a, 0.6), 0.9, r);
	if (stoff > 0.0) {
		ROUGHNESS = mix(0.55, 0.95, stoff * 2.0 - 1.0);
		SPECULAR = 0.3;
	}
	NORMAL_MAP = nm.rgb;
	NORMAL_MAP_DEPTH = 0.8;
	EMISSION = c * fill;
}
