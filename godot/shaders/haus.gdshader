shader_type spatial;
render_mode cull_disabled;
// Häuser mit Foto-Oberflächen (Poly Haven, CC0): Putz, darunter Ziegel, sonst Beton/Stein.
// Vertex-Alpha wählt die Oberfläche: 1 = Putz mit abgeplatzten Stellen, 0,75 = Ziegel, 0 = Beton/Stein.
// Vertex-Farbe tönt (Putzfarbe, dunkle Öffnungen, Holz). Dazu Dreck, Regenschlieren und Brandspuren.
// Innen (seit 1.00064): 0,5 = Innenputz mit abgeplatzten Stellen (Decken ohne Ziegel), 0,375 = Dielenboden
// (Farbe: r = Staub, g = Helligkeit), 0,25 = Holz (Balken, Bretter, Geländer).
// moebel = 1: alles Holz (Vertex-Alpha 1) oder getöntes Material (Vertex-Alpha 0), für Möbel.

uniform sampler2D putz_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D putz_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ziegel_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ziegel_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D beton_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D beton_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D innen_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D innen_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D diele_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D diele_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D holz_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D holz_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float s_innen = 0.0196;
uniform float s_diele = 0.02;
uniform float s_holz = 0.05;
uniform float moebel = 0.0;
uniform float s_putz = 0.024;
uniform float s_ziegel = 0.036;
uniform float s_beton = 0.012;
uniform float grime = 1.0;
uniform float grime_h = 95.0;
uniform float snow = 0.0;
uniform float fill = 0.2;          // Aufhellung im Schatten (wie bisher der gemalte Look)

varying vec3 w_pos;
varying vec3 w_nrm;
varying float loc_y;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	loc_y = VERTEX.y;
}

void fragment() {
	vec3 wn = normalize(w_nrm);
	if (!FRONT_FACING) {
		wn = -wn;
	}
	vec3 an = abs(wn);
	// Projektion nach der Hauptachse (Wände stehen achsparallel); t/b = Weltrichtungen der Bildachsen
	vec2 p;
	vec3 t;
	vec3 b;
	if (an.y > 0.6) {
		p = w_pos.xz; t = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 0.0, 1.0);
	} else if (an.x > an.z) {
		p = vec2(w_pos.z * sign(wn.x), -w_pos.y); t = vec3(0.0, 0.0, sign(wn.x)); b = vec3(0.0, -1.0, 0.0);
	} else {
		p = vec2(-w_pos.x * sign(wn.z), -w_pos.y); t = vec3(-sign(wn.z), 0.0, 0.0); b = vec3(0.0, -1.0, 0.0);
	}
	float side = an.y > 0.6 ? 0.0 : 1.0;
	float a = COLOR.a;
	vec3 tint = COLOR.rgb;
	if (moebel > 0.5) {
		a = a > 0.5 ? 0.25 : 0.0;
	}
	vec4 alb;
	vec4 nm;
	// Beton/Stein (auch Kanten, Dachflächen, Holz und dunkle Öffnungen über die Tönung)
	vec4 ba = texture(beton_alb, p * s_beton);
	vec4 bn = texture(beton_nrm, p * s_beton);
	float lum = max(dot(tint, vec3(0.333)), 0.02);
	alb = vec4(ba.rgb / 0.45 * tint, ba.a);
	nm = bn;
	if (a > 0.44 && a < 0.6) {
		// Innenputz: Tönung nur auf dem Putz, freiliegende Ziegel bleiben rot; an Decken ohne Ziegel
		vec4 ia = texture(innen_alb, p * s_innen);
		vec4 inn = texture(innen_nrm, p * s_innen);
		float bm = smoothstep(0.05, 0.16, ia.r - ia.b) * side;
		vec3 ic = side > 0.5 ? ia.rgb : vec3(dot(ia.rgb, vec3(0.333)));
		alb = vec4(mix(ic * tint / 0.58, ia.rgb * 0.9, bm), ia.a);
		nm = inn;
	} else if (a > 0.31 && a <= 0.44) {
		// Dielen: r = Staub (zur Wand hin), g = Helligkeit
		vec4 da = texture(diele_alb, p * s_diele);
		vec4 dn = texture(diele_nrm, p * s_diele);
		vec3 dc = da.rgb * tint.g;
		float dl = dot(dc, vec3(0.333));
		alb = vec4(mix(dc, vec3(dl * 0.9 + 0.12) * vec3(1.0, 0.96, 0.9), clamp(tint.r, 0.0, 1.0) * 0.8), da.a);
		nm = mix(dn, vec4(0.5, 0.5, 1.0, 0.95), tint.r * 0.6);
	} else if (a > 0.15 && a <= 0.31) {
		// Holz: an senkrechten Flächen Maserung waagerecht (Balken, Bretter)
		vec2 ph = side > 0.5 ? p.yx : p;
		if (side > 0.5) {
			vec3 tt = t;
			t = b;
			b = tt;
		}
		vec4 ha = texture(holz_alb, ph * s_holz);
		vec4 hn = texture(holz_nrm, ph * s_holz);
		alb = vec4(ha.rgb * tint * 1.9, ha.a);
		nm = mix(hn, vec4(0.5, 0.5, 1.0, hn.a), 0.4);
	} else if (a > 0.6 && side > 0.5) {
		vec4 za = texture(ziegel_alb, p * s_ziegel);
		vec4 zn = texture(ziegel_nrm, p * s_ziegel);
		float loss = 1.0;
		vec3 c = za.rgb * 1.35;
		if (a > 0.9) {
			vec4 pa = texture(putz_alb, p * s_putz);
			vec4 pn = texture(putz_nrm, p * s_putz);
			vec2 q = p * 0.036;
			float ln = vn(q * 1.3 + 5.0) * 0.55 + vn(q * 4.6) * 0.3 + vn(q * 13.0) * 0.15 + (pa.a - 0.5) * 0.2;
			loss = smoothstep(0.6, 0.63, ln);
			// Putz in Hausfarbe, Rand um abgeplatzte Stellen dunkler
			vec3 pc = pa.rgb / max(dot(pa.rgb, vec3(0.333)), 0.05) * tint * 0.92;
			pc *= 1.0 - 0.3 * smoothstep(0.55, 0.6, ln) * (1.0 - loss);
			c = mix(pc, za.rgb * 1.35, loss);
			nm = mix(pn, zn, loss);
			alb = vec4(c, mix(pa.a, za.a, loss));
		} else {
			alb = vec4(za.rgb * 1.35 * mix(vec3(1.0), tint / max(lum, 0.05), 0.25), za.a);
			nm = zn;
		}
	}
	vec3 c = alb.rgb;
	// Dreck, Schlieren, Flecken, Brandspuren
	vec2 hp = an.x > an.z ? w_pos.zy : w_pos.xy;
	vec2 q = p * 0.036;
	float streak = smoothstep(0.4, 0.75, vn(vec2(hp.x * 0.11, hp.y * 0.005))) * side;
	float bottom = (1.0 - smoothstep(0.0, 0.35 * grime_h, loc_y)) * side;
	float blot = smoothstep(0.5, 0.8, vn(q * 0.6) * 0.7 + vn(q * 2.3) * 0.3);
	float dirt = clamp(streak * 0.5 + bottom * 0.6 + blot * 0.2, 0.0, 1.0) * grime * 0.8;
	c = mix(c, c * vec3(0.5, 0.45, 0.36), dirt);
	float burn = vn(q * 0.25 + 11.0) * 0.75 + vn(q * 1.9) * 0.25;
	c = mix(c, c * vec3(0.6, 0.5, 0.4), smoothstep(0.66, 0.74, burn) * grime);
	c = mix(c, vec3(0.05, 0.045, 0.04), smoothstep(0.76, 0.84, burn) * grime * 0.55);
	float rough = mix(nm.a, 0.95, 0.3);
	vec3 n_ts = nm.rgb * 2.0 - 1.0;
	bool innen = a > 0.15 && a < 0.6;
	if (snow > 0.0 && !innen) {
		float cover = smoothstep(0.55, 0.8, wn.y) * snow;
		c = mix(c, vec3(0.86, 0.88, 0.92), cover);
		n_ts = mix(n_ts, vec3(0.0, 0.0, 1.0), cover);
	}
	// Relief: Normal-Map in Weltrichtung umrechnen (OpenGL-Map: grün nach oben = -b)
	vec3 nw = normalize(t * n_ts.x - b * n_ts.y + wn * max(n_ts.z, 0.2));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = innen ? 0.12 : 0.25;
	AO = mix(1.0, alb.a, 0.4);
	EMISSION = c * fill;
}
