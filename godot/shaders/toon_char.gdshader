shader_type spatial;
render_mode cull_back;
// Figuren (Quaternius Universal Base Characters) im gemalten Aethervale-Look.
// Die Maske legt Kleidung über den Körper: R = Jacke, G = Hose, B = Stiefel, A = Handschuhe.

uniform sampler2D skin_tex : source_color, filter_linear_mipmap;
uniform sampler2D mask_tex : filter_linear_mipmap;
uniform vec4 skin_tint : source_color = vec4(1.0);
uniform vec4 jacket : source_color = vec4(0.66, 0.51, 0.29, 1.0);
uniform vec4 pants : source_color = vec4(0.29, 0.29, 0.25, 1.0);
uniform vec4 boots : source_color = vec4(0.17, 0.15, 0.13, 1.0);
uniform vec4 gloves : source_color = vec4(0.18, 0.16, 0.15, 1.0);
uniform float rim_strength = 0.35;
uniform vec4 emission : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;
uniform float cam_fill = 0.0;     // Aufhelllicht aus Kamerarichtung (Figuren nicht im Gegenlicht absaufen lassen)

void fragment() {
	vec3 base = texture(skin_tex, UV).rgb;
	vec4 m = texture(mask_tex, UV);
	float lum = dot(base, vec3(0.299, 0.587, 0.114));
	float shade = clamp(lum / 0.42, 0.72, 1.12);
	vec3 cloth = jacket.rgb * m.r + pants.rgb * m.g + boots.rgb * m.b + gloves.rgb * m.a;
	float amt = clamp(m.r + m.g + m.b + m.a, 0.0, 1.0);
	vec3 c = mix(base * skin_tint.rgb, cloth / max(amt, 0.001) * shade, amt);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = emission.rgb * emission_energy + ALBEDO * cam_fill * pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float shadow = smoothstep(0.25, 0.6, ATTENUATION);
	float lit = smoothstep(-0.05, 0.15, d) * shadow;
	DIFFUSE_LIGHT += lit * LIGHT_COLOR * 1.1 / PI;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	rim *= smoothstep(-0.3, 0.3, d) * shadow;
	DIFFUSE_LIGHT += rim * rim_strength * LIGHT_COLOR / PI;
}
