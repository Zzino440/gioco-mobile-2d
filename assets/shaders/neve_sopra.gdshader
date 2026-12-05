shader_type spatial;
// Modelli dell'ambiente (alberi, rocce, montagne, oggetti): colore dall'atlante del pacchetto,
// uno strato di neve sulle facce rivolte verso l'alto e un "buco" a retino quando il modello
// si trova tra la telecamera e il giocatore, così il personaggio non sparisce dietro un albero.

// Punto al centro del giocatore, aggiornato da player.gd (variabile globale del progetto).
global uniform vec3 posizione_giocatore;

uniform sampler2D atlante : source_color, filter_linear_mipmap;
uniform vec3 tinta : source_color = vec3(1.0);
uniform vec3 colore_neve : source_color = vec3(0.80, 0.85, 0.93);
// 0 = niente neve, 1 = tutto bianco.
uniform float quantita_neve : hint_range(0.0, 1.0) = 0.5;
// Velo di brina anche sulle facce inclinate (aghi dei pini).
uniform float brina : hint_range(0.0, 1.0) = 0.0;

varying float verso_alto;

void vertex() {
	verso_alto = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
}

void fragment() {
	if (!IN_SHADOW_PASS) {
		vec4 giocatore = VIEW_MATRIX * vec4(posizione_giocatore, 1.0);
		// Solo ciò che sta più vicino alla telecamera del giocatore.
		if (VERTEX.z > giocatore.z + 1.2) {
			vec4 a = PROJECTION_MATRIX * giocatore;
			vec4 b = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
			vec2 scarto = a.xy / a.w - b.xy / b.w;
			scarto.x *= PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0];
			float buco = 1.0 - smoothstep(0.16, 0.42, length(scarto));
			float retino = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
			if (buco * 0.92 > retino) {
				discard;
			}
		}
	}
	vec3 base = texture(atlante, UV).rgb * tinta;
	float soglia = 1.0 - quantita_neve;
	float neve = smoothstep(soglia - 0.12, soglia + 0.12, verso_alto);
	neve = max(neve, brina * smoothstep(-0.1, 0.5, verso_alto));
	ALBEDO = mix(base, colore_neve, neve);
	ROUGHNESS = mix(0.8, 0.95, neve);
	SPECULAR = 0.2;
}
