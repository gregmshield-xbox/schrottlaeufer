shader_type spatial;
render_mode cull_back;
// Felsen mit Foto-Oberfläche (Poly Haven, CC0): dreiseitig über Weltkoordinaten projiziert,
// mit Relief (Normal-Map) und Rauheit. Oben optional Schnee.

uniform sampler2D alb_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float scale = 0.012;      // Wiederholungen pro Spieleinheit
uniform float tint = 0.25;        // wie stark die Instanzfarbe färbt
uniform float snow = 0.0;         // Schnee auf Oberseiten (0..1)
uniform bool use_vertex_color = true;
uniform float hell = 1.0;         // Helligkeit (Rinde)

varying vec3 w_pos;
varying vec3 w_nrm;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 blend_w(vec3 n) {
	vec3 b = pow(abs(n), vec3(4.0));
	return b / (b.x + b.y + b.z);
}

void fragment() {
	vec3 bw = blend_w(w_nrm);
	vec2 ux = w_pos.zy * scale;
	vec2 uy = w_pos.xz * scale;
	vec2 uz = w_pos.xy * scale;
	vec4 a = texture(alb_tex, ux) * bw.x + texture(alb_tex, uy) * bw.y + texture(alb_tex, uz) * bw.z;
	vec4 nm = texture(nrm_tex, ux) * bw.x + texture(nrm_tex, uy) * bw.y + texture(nrm_tex, uz) * bw.z;
	vec3 c = a.rgb;
	if (use_vertex_color) {
		vec3 t = COLOR.rgb / max(dot(COLOR.rgb, vec3(0.333)), 0.05);
		c *= mix(vec3(1.0), clamp(t, 0.0, 2.0), tint);
	}
	c *= hell;
	float rough = nm.a;
	vec3 nmap = nm.rgb;
	if (snow > 0.0) {
		vec3 s = texture(snow_tex, uy * 0.7).rgb;
		float cover = smoothstep(0.45, 0.75, w_nrm.y + (a.a - 0.5) * 0.6) * snow;
		c = mix(c, s, cover);
		rough = mix(rough, 0.6, cover);
		nmap = mix(nmap, vec3(0.5, 0.5, 1.0), cover * 0.7);
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.4;
	NORMAL_MAP = nmap;
	NORMAL_MAP_DEPTH = 1.2;
	AO = mix(1.0, a.a, 0.5);
}
