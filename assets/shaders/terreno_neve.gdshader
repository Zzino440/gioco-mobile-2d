shader_type spatial;
// Terreno della valle: neve morbida con grana e piccole ondulazioni, roccia scura sulle pareti ripide,
// riva bagnata vicino al lago. Niente texture: tutto calcolato, quindi leggero da scaricare.
// Le maschere arrivano dai colori dei vertici (valle.gd): R = roccia, G = riva, B = macchie di neve.

uniform vec3 neve_luce : source_color = vec3(0.78, 0.83, 0.90);
uniform vec3 neve_ombra : source_color = vec3(0.52, 0.60, 0.72);
uniform vec3 roccia_chiara : source_color = vec3(0.30, 0.31, 0.34);
uniform vec3 roccia_scura : source_color = vec3(0.13, 0.14, 0.17);
uniform vec3 riva : source_color = vec3(0.34, 0.42, 0.50);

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

float strati(vec2 p) {
	return rumore(p) * 0.55 + rumore(p * 2.3 + 17.0) * 0.3 + rumore(p * 5.1 + 43.0) * 0.15;
}

void vertex() {
	pos_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = pos_mondo.xz;
	// Cumuli di neve: zone più chiare e più in ombra, larghe qualche metro.
	float cumuli = strati(p * 0.22);
	float grana = strati(p * 2.6);
	vec3 neve = mix(neve_ombra, neve_luce, smoothstep(0.25, 0.75, cumuli * 0.7 + COLOR.b * 0.3));
	neve *= mix(0.94, 1.03, grana);
	// Roccia a venature, più scura nelle crepe.
	float vene = strati(vec2(p.x * 0.9 + pos_mondo.y * 1.7, p.y * 0.9 - pos_mondo.y * 1.3));
	vec3 roccia = mix(roccia_scura, roccia_chiara, vene);
	// Il confine tra neve e roccia è frastagliato, non una linea netta.
	float quanta_roccia = smoothstep(0.35, 0.65, COLOR.r + (grana - 0.5) * 0.5);
	vec3 colore = mix(neve, roccia, quanta_roccia);
	colore = mix(colore, riva, COLOR.g * (0.6 + grana * 0.4));
	ALBEDO = colore;
	// Ondulazioni fini della superficie: la luce radente le fa risaltare.
	float e = 0.35;
	float h0 = strati(p * 0.9);
	float hx = strati((p + vec2(e, 0.0)) * 0.9);
	float hz = strati((p + vec2(0.0, e)) * 0.9);
	vec3 n = normalize(vec3((h0 - hx) * 1.3, 1.0, (h0 - hz) * 1.3));
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(normalize(vec3(n.x, 1.0, n.z)), 0.0)).xyz, 0.35 * (1.0 - quanta_roccia)));
	ROUGHNESS = mix(0.82, 0.95, quanta_roccia);
	SPECULAR = mix(0.35, 0.15, quanta_roccia);
}
