shader_type spatial;
render_mode cull_back;
// Lago gelato: vicino alla riva una lastra di ghiaccio compatto spolverata di neve, con crepe chiare;
// verso il centro lastre che vanno lentamente alla deriva sull'acqua scura, col bordo bianco.
// Opaco e senza texture, per costare poco sui telefoni. La forma del lago arriva da valle.gd
// (tre cerchi: x, z, raggio), così il ghiaccio segue la riva.

uniform vec3 colore_acqua : source_color = vec3(0.05, 0.17, 0.26);
uniform vec3 colore_acqua_chiara : source_color = vec3(0.14, 0.36, 0.46);
uniform vec3 colore_ghiaccio : source_color = vec3(0.62, 0.80, 0.90);
uniform vec3 colore_ghiaccio_scuro : source_color = vec3(0.30, 0.52, 0.64);
uniform vec3 colore_neve : source_color = vec3(0.80, 0.86, 0.93);
uniform float scala_lastre = 0.22;
uniform vec3 laghi[3];

// Ombre fisse (OmbreStatiche, Bassa e Media), come nel terreno: 1 = sole, 0 = ombra; area a zero = spente.
global uniform sampler2D ombre_statiche : hint_default_white, filter_linear;
global uniform vec4 ombre_statiche_area;
uniform float forza_ombre_statiche = 0.42;

varying vec3 pos_mondo;

// Rumore precalcolato (tools/genera_rumore.py, variabile globale del progetto): prima si calcolava qui a ogni pixel
// e a ogni fotogramma, quasi metà del lavoro della scheda video sul telefono. Si ripete ogni 16 unità.
// R = strati (tre ottave), G e B = rilievo per le ondulazioni, A = rumore a un'ottava.
global uniform sampler2D rumore_terreno : filter_linear_mipmap, repeat_enable;

float rumore(vec2 p) {
	return texture(rumore_terreno, p * 0.0625).a;
}

// Linee sottili dove il rumore passa per 0,5: sembrano crepe nel ghiaccio.
float crepe(vec2 p) {
	float a = abs(rumore(p) - 0.5);
	float b = abs(rumore(p * 2.1 + 7.3) - 0.5);
	return 1.0 - smoothstep(0.0, 0.018, min(a, b * 1.6));
}

void vertex() {
	pos_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = pos_mondo.xz;
	// Quanto si è dentro il lago: 0 sulla riva, 1 al centro del cerchio più vicino.
	float dentro = 0.0;
	for (int i = 0; i < 3; i++) {
		dentro = max(dentro, 1.0 - length(p - laghi[i].xy) / laghi[i].z);
	}
	float dettaglio = rumore(p * 0.3) * 0.6 + rumore(p * 0.9 + 4.0) * 0.4;
	// Ghiaccio di riva: compatto fino a un terzo del raggio, con il bordo frastagliato.
	float riva = 1.0 - smoothstep(0.3, 0.34, dentro + (dettaglio - 0.5) * 0.18);
	float deriva = TIME * 0.04;
	float lastre = rumore(p * scala_lastre + vec2(deriva, deriva * 0.6)) * 0.65
			+ rumore(p * scala_lastre * 2.7 - vec2(deriva * 0.5, 0.0)) * 0.35;
	float lastra = smoothstep(0.525, 0.54, lastre);
	float bordo_lastra = smoothstep(0.52, 0.535, lastre) - smoothstep(0.545, 0.58, lastre);
	float ghiaccio = max(riva, lastra);
	// Acqua: piccole onde, più chiara dove c'è poca profondità vicino al ghiaccio.
	float onde = rumore(p * 0.7 + vec2(TIME * 0.3, TIME * 0.18)) * rumore(p * 0.45 - vec2(TIME * 0.12, 0.0));
	vec3 acqua = mix(colore_acqua, colore_acqua_chiara, onde * 0.5 + (1.0 - smoothstep(0.3, 0.6, dentro)) * 0.35);
	// Riflesso del cielo quando si guarda di sbieco.
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	acqua = mix(acqua, colore_neve * 0.75, fresnel * 0.5);
	// Ghiaccio: azzurro con zone più scure (più trasparenti), crepe chiare e neve portata dal vento.
	vec3 superficie = mix(colore_ghiaccio_scuro, colore_ghiaccio, smoothstep(0.25, 0.75, dettaglio));
	superficie = mix(superficie, colore_neve, crepe(p * 0.33) * 0.45);
	float neve = smoothstep(0.5, 0.75, rumore(p * 0.3 + 3.0) * 0.7 + (1.0 - dentro) * 0.45) * max(riva, lastra * 0.7);
	superficie = mix(superficie, colore_neve, max(neve, bordo_lastra * 0.9));
	ALBEDO = mix(acqua, superficie, ghiaccio);
	if (ombre_statiche_area.z > 0.0) {
		float sole = texture(ombre_statiche, (p - ombre_statiche_area.xy) * ombre_statiche_area.zw).r;
		ALBEDO *= 1.0 - forza_ombre_statiche * (1.0 - sole);
	}
	ROUGHNESS = mix(0.06, mix(0.25, 0.9, neve), ghiaccio);
	SPECULAR = 0.6;
	METALLIC = 0.0;
}
