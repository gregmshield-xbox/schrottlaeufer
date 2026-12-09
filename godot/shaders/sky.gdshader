shader_type sky;
// Verlaufs-Himmel mit Sonne und Sternen (aus Aethervale).

uniform vec3 top_color = vec3(0.2, 0.4, 0.8);
uniform vec3 horizon_color = vec3(0.7, 0.8, 0.9);
uniform vec3 sun_color = vec3(1.0, 0.9, 0.7);
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform float night = 0.0;

float hs(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void sky() {
	vec3 d = EYEDIR;
	float y = d.y;
	vec3 col = mix(horizon_color, top_color, smoothstep(-0.02, 0.55, y));
	col = mix(col, horizon_color * 0.8, smoothstep(0.0, -0.2, y));
	float s = dot(d, sun_dir);
	col += sun_color * smoothstep(0.95, 1.0, s) * 0.3;
	col = mix(col, sun_color * 1.8 + 0.5, smoothstep(0.9975, 0.998, s));
	float st = step(0.9978, hs(floor(d * 260.0))) * night * smoothstep(0.0, 0.15, y);
	col += vec3(st * 1.6);
	COLOR = col;
}
