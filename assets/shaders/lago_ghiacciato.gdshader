shader_type spatial;
render_mode cull_back;
// Lago in parte ghiacciato: lastre di ghiaccio che vanno lentamente alla deriva
// sull'acqua scura. Opaco e senza texture, per costare poco sui telefoni.

uniform vec3 colore_acqua : source_color = vec3(0.07, 0.22, 0.32);
uniform vec3 colore_acqua_chiara : source_color = vec3(0.16, 0.42, 0.52);
uniform vec3 colore_ghiaccio : source_color = vec3(0.80, 0.92, 0.98);
uniform float scala_lastre = 0.22;

varying vec3 pos_mondo;

float casuale(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float rumore(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(casuale(i), casuale(i + vec2(1.0, 0.0)), f.x),
			mix(casuale(i + vec2(0.0, 1.0)), casuale(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	pos_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = pos_mondo.xz;
	float deriva = TIME * 0.05;
	float lastre = rumore(p * scala_lastre + vec2(deriva, deriva * 0.6)) * 0.65
			+ rumore(p * scala_lastre * 2.7 - vec2(deriva * 0.5, 0.0)) * 0.35;
	float ghiaccio = smoothstep(0.50, 0.56, lastre);
	// Piccole onde sull'acqua libera.
	float onde = rumore(p * 0.7 + vec2(TIME * 0.3, TIME * 0.18)) * rumore(p * 0.45 - vec2(TIME * 0.12, 0.0));
	vec3 acqua = mix(colore_acqua, colore_acqua_chiara, onde * 0.6);
	// Crepe più scure sul ghiaccio.
	float crepe = smoothstep(0.47, 0.5, abs(rumore(p * 0.9) - 0.5) * 2.0 + 0.42);
	vec3 superficie = colore_ghiaccio * mix(0.86, 1.0, crepe);
	ALBEDO = mix(acqua, superficie, ghiaccio);
	ROUGHNESS = mix(0.08, 0.55, ghiaccio);
	SPECULAR = 0.6;
	METALLIC = 0.0;
}
