shader_type spatial;
// Aspetto dei non morti (draugr): stessi vestiti del giocatore ma sbiaditi verso un grigio azzurro freddo,
// con un alone luminoso sui bordi della sagoma (fresnel) che da lontano e dall'alto li distingue subito.
// Sostituisce il materiale "corpo" dell'atlante (scripts/components/modello_personaggio.gd): stesse
// chiamate di disegno, niente luci o passate in più. Funziona col renderer Compatibility.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normale_tex : hint_normal, filter_linear_mipmap, repeat_enable;
// Colore verso cui vanno i vestiti (moltiplicato per la luminosità della texture).
uniform vec3 tinta_fredda : source_color = vec3(0.62, 0.74, 0.86);
// 0 = colori originali, 1 = tutto nella tinta fredda.
uniform float sbiadito : hint_range(0.0, 1.0) = 0.85;
uniform vec3 colore_alone : source_color = vec3(0.35, 0.85, 1.0);
uniform float forza_alone : hint_range(0.0, 4.0) = 1.6;
// Più alto = alone più sottile, solo sul contorno.
uniform float finezza_alone : hint_range(1.0, 8.0) = 3.0;
// Quanto l'alone respira (0 = fermo): per il mini-boss.
uniform float pulsazione : hint_range(0.0, 1.0) = 0.0;

vec3 srgb_a_lineare(vec3 c) {
	return mix(pow((c + vec3(0.055)) / vec3(1.055), vec3(2.4)), c / vec3(12.92), lessThan(c, vec3(0.04045)));
}

void fragment() {
	vec3 colore = texture(albedo_tex, UV).rgb * srgb_a_lineare(COLOR.rgb);
	float luce = dot(colore, vec3(0.299, 0.587, 0.114));
	colore = mix(colore, tinta_fredda * (0.18 + luce * 1.6), sbiadito);
	ALBEDO = colore;
	ROUGHNESS = 0.85;
	NORMAL_MAP = texture(normale_tex, UV).rgb;
	float bordo = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float respiro = 1.0 + pulsazione * sin(TIME * 2.2);
	EMISSION = colore_alone * pow(bordo, finezza_alone) * forza_alone * respiro;
}
