shader_type spatial;
render_mode cull_back;
// Figuren (Quaternius Universal Base Characters) im Foto-Look: echte Licht-Berechnung,
// Stoff (Poly Haven denim_fabric_03) und Leder (brown_leather) als Relief, Dreck an Hosenbeinen und Stiefeln.
// Die Maske legt Kleidung über den Körper: R = Jacke, G = Hose, B = Stiefel, A = Handschuhe.

uniform sampler2D skin_tex : source_color, filter_linear_mipmap;
uniform sampler2D mask_tex : filter_linear_mipmap;
uniform sampler2D stoff_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stoff_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leder_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 skin_tint : source_color = vec4(1.0);
uniform vec4 jacket : source_color = vec4(0.66, 0.51, 0.29, 1.0);
uniform vec4 pants : source_color = vec4(0.29, 0.29, 0.25, 1.0);
uniform vec4 boots : source_color = vec4(0.17, 0.15, 0.13, 1.0);
uniform vec4 gloves : source_color = vec4(0.18, 0.16, 0.15, 1.0);
uniform float stoff_scale = 9.0;
uniform vec4 emission : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;
uniform float cam_fill = 0.0;

varying float h;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

uniform float weite = 1.0; // Kleidung weiter als der Körper (Uniform statt hautenger Anzug)

void vertex() {
	h = VERTEX.y;
	vec4 mm = textureLod(mask_tex, UV, 0.0);
	// Jacke und Hose stehen ab, Hose unten weiter (über den Stiefeln gebauscht), Stiefel etwas klobiger
	float bausch = 1.0 + 0.6 * (1.0 - smoothstep(0.15, 0.6, h));
	VERTEX += NORMAL * weite * (mm.r * 0.012 + mm.g * 0.017 * bausch + mm.b * 0.009 + mm.a * 0.002);
}

void fragment() {
	vec3 base = texture(skin_tex, UV).rgb;
	vec4 m = texture(mask_tex, UV);
	float lum = dot(base, vec3(0.299, 0.587, 0.114));
	float shade = clamp(lum / 0.42, 0.75, 1.1);
	float amt = clamp(m.r + m.g + m.b + m.a, 0.0, 1.0);
	float cloth_amt = clamp(m.r + m.g, 0.0, 1.0);
	float leather_amt = clamp(m.b + m.a, 0.0, 1.0);
	vec2 suv = UV * stoff_scale;
	vec4 sa = texture(stoff_alb, suv);
	vec4 sn = texture(stoff_nrm, suv);
	vec4 ln = texture(leder_nrm, UV * stoff_scale * 0.6);
	float weave = clamp(dot(sa.rgb, vec3(0.333)) / 0.38, 0.8, 1.15);
	vec3 cloth = jacket.rgb * m.r + pants.rgb * m.g + boots.rgb * m.b + gloves.rgb * m.a;
	cloth = cloth / max(amt, 0.001) * shade;
	cloth *= mix(1.0, weave, cloth_amt / max(amt, 0.001));
	// Tarnflecken auf Jacke und Hose (gedeckt, drei Töne)
	float f1 = smoothstep(0.48, 0.56, vn(UV * 22.0 + 7.0) * 0.7 + vn(UV * 61.0) * 0.3);
	float f2 = smoothstep(0.52, 0.6, vn(UV * 17.0 + 31.0) * 0.7 + vn(UV * 53.0 + 5.0) * 0.3);
	// Ton 1 dunkler und grünlicher, Ton 2 bräunlich
	vec3 t1 = cloth * vec3(0.62, 0.7, 0.55);
	vec3 t2 = cloth * vec3(0.8, 0.68, 0.55);
	vec3 tarn = mix(mix(cloth, t1, f1), t2, f2 * (1.0 - f1));
	cloth = mix(cloth, tarn * 0.8, cloth_amt / max(amt, 0.001));
	// Abnutzung: Flecken und Dreck an Hosenbeinen und Stiefeln
	float wear = vn(UV * 40.0) * 0.6 + vn(UV * 120.0) * 0.4;
	cloth *= mix(1.0, 0.82 + 0.25 * wear, 0.6);
	float dirt = (1.0 - smoothstep(0.1, 0.55, h)) * smoothstep(0.35, 0.65, vn(UV * 60.0 + 3.0) * 0.7 + 0.3);
	cloth = mix(cloth, cloth * vec3(0.62, 0.55, 0.45), dirt * 0.8 * (m.g + m.b));
	// Stoffe etwas gedeckter, wie ausgeblichen
	cloth = mix(vec3(dot(cloth, vec3(0.299, 0.587, 0.114))), cloth, 0.82);
	vec3 c = mix(base * skin_tint.rgb, cloth, amt);
	ALBEDO = c;
	vec3 nmap = mix(vec3(0.5, 0.5, 1.0), sn.rgb, cloth_amt);
	nmap = mix(nmap, ln.rgb, leather_amt);
	NORMAL_MAP = nmap;
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = mix(0.55, mix(0.92, 0.6, leather_amt / max(amt, 0.001)), amt);
	SPECULAR = mix(0.35, 0.25, amt);
	EMISSION = emission.rgb * emission_energy + ALBEDO * cam_fill * pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
}
