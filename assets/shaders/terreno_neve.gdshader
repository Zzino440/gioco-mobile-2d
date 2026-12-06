shader_type spatial;
render_mode specular_disabled;
// Terreno della valle: neve vera (texture fotografiche di Poly Haven) con cumuli e piccole ondulazioni,
// chiazze di erba secca che spunta, roccia sulle pareti ripide, riva bagnata vicino al lago.
// Le maschere arrivano dai colori dei vertici (valle.gd): R = roccia, G = riva, B = macchie di neve.
// I sentieri di neve battuta arrivano da una piccola mappa in scala di grigi su tutto il terreno.

uniform vec3 neve_luce : source_color = vec3(0.86, 0.89, 0.94);
uniform vec3 neve_ombra : source_color = vec3(0.58, 0.65, 0.77);
uniform vec3 roccia_chiara : source_color = vec3(0.30, 0.31, 0.34);
uniform vec3 roccia_scura : source_color = vec3(0.13, 0.14, 0.17);
uniform vec3 riva : source_color = vec3(0.34, 0.42, 0.50);
uniform sampler2D neve_pulita : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D neve_sporca : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D roccia_foto : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D sentieri : filter_linear, repeat_disable;
uniform float lato_terreno = 126.0;
uniform vec3 neve_battuta : source_color = vec3(0.50, 0.52, 0.58);
uniform vec3 terra : source_color = vec3(0.36, 0.31, 0.27);

// Ombre fisse di alberi, rocce e case (OmbreStatiche, con Bassa e Media): 1 = sole, 0 = ombra.
// Area: x e z dell'angolo, 1/larghezza, 1/profondità; tutta a zero = spente (Alta usa le ombre vere).
global uniform sampler2D ombre_statiche : hint_default_white, filter_linear;
global uniform vec4 ombre_statiche_area;
// Quanto scuriscono le ombre fisse (vicino alle ombre vere: il sole pesa circa metà della luce).
uniform float forza_ombre_statiche = 0.42;

varying vec3 pos_mondo;

// Rumore precalcolato (tools/genera_rumore.py, variabile globale del progetto): prima si calcolava qui a ogni pixel
// e a ogni fotogramma, quasi metà del lavoro della scheda video sul telefono. Si ripete ogni 16 unità.
// R = strati (tre ottave), G e B = rilievo per le ondulazioni, A = rumore a un'ottava.
global uniform sampler2D rumore_terreno : filter_linear_mipmap, repeat_enable;

float strati(vec2 p) {
	return texture(rumore_terreno, p * 0.0625).r;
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
	// Dettaglio fotografico: neve compatta, e a chiazze quella rada con l'erba secca sotto.
	vec3 pulita = texture(neve_pulita, p * 0.16).rgb;
	vec3 sporca = texture(neve_sporca, p * 0.07).rgb;
	float chiazze = smoothstep(0.52, 0.78, strati(p * 0.11 + 31.0) * 0.75 + COLOR.b * 0.25);
	neve *= mix(mix(vec3(1.0), pulita * 1.45, 0.45), sporca * 1.25, chiazze * 0.8);
	// Sentieri: neve calpestata più grigia, con la terra che affiora qua e là e bordi irregolari.
	float traccia = texture(sentieri, p / lato_terreno + 0.5).r;
	float sentiero = smoothstep(0.2, 0.75, traccia + (grana - 0.5) * 0.45 + (strati(p * 0.7 + 9.0) - 0.5) * 0.35);
	float affiora = smoothstep(0.62, 0.8, strati(p * 1.3 + 5.0) * 0.6 + traccia * 0.5);
	vec3 battuta = neve_battuta * mix(0.92, 1.05, grana) * mix(vec3(1.0), sporca * 1.3, 0.35);
	battuta = mix(battuta, terra * mix(0.8, 1.1, grana), affiora * 0.7);
	neve = mix(neve, battuta, sentiero);
	// Roccia a venature, più scura nelle crepe.
	float vene = strati(vec2(p.x * 0.9 + pos_mondo.y * 1.7, p.y * 0.9 - pos_mondo.y * 1.3));
	vec3 roccia = mix(roccia_scura, roccia_chiara, vene);
	vec3 foto = texture(roccia_foto, vec2(p.x + p.y, pos_mondo.y * 1.6) * 0.09).rgb;
	// La foto è bruna: la portiamo verso il grigio freddo della valle.
	roccia = mix(roccia, vec3(dot(foto, vec3(0.4, 0.4, 0.3))) * vec3(1.25, 1.3, 1.45) + foto * 0.35, 0.75);
	// Il confine tra neve e roccia è frastagliato, non una linea netta.
	float quanta_roccia = smoothstep(0.35, 0.65, COLOR.r + (grana - 0.5) * 0.5);
	vec3 colore = mix(neve, roccia, quanta_roccia);
	colore = mix(colore, riva, COLOR.g * (0.6 + grana * 0.4));
	if (ombre_statiche_area.z > 0.0) {
		float sole = texture(ombre_statiche, (p - ombre_statiche_area.xy) * ombre_statiche_area.zw).r;
		colore *= 1.0 - forza_ombre_statiche * (1.0 - sole);
	}
	ALBEDO = colore;
	// Ondulazioni fini della superficie: la luce radente le fa risaltare.
	// Differenze del rumore già pronte nella texture (canali G e B).
	vec2 pendenza = texture(rumore_terreno, p * 0.9 * 0.0625).gb - 0.5;
	vec3 n = normalize(vec3(pendenza.x * 1.3, 1.0, pendenza.y * 1.3));
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(normalize(vec3(n.x, 1.0, n.z)), 0.0)).xyz, 0.35 * (1.0 - quanta_roccia) * (1.0 - sentiero * 0.6)));
	ROUGHNESS = mix(0.82, 0.95, quanta_roccia);
	SPECULAR = mix(0.35, 0.15, quanta_roccia);
}
