// Modelli dell'ambiente (alberi, rocce, oggetti): colore dalla texture del pacchetto,
// uno strato di neve sulle facce rivolte verso l'alto e un "buco" a retino quando il modello
// si trova tra la telecamera e il giocatore, così il personaggio non sparisce dietro un albero.
// Usato da neve_sopra.gdshader (oggetti pieni) e neve_foglie.gdshader (fronde ritagliate, viste da entrambi i lati).

// Punto al centro del giocatore, aggiornato da player.gd (variabile globale del progetto).
global uniform vec3 posizione_giocatore;

uniform sampler2D atlante : source_color, filter_linear_mipmap;
uniform vec3 tinta : source_color = vec3(1.0);
uniform vec3 colore_neve : source_color = vec3(0.74, 0.80, 0.88);
// 0 = niente neve, 1 = tutto bianco.
uniform float quantita_neve : hint_range(0.0, 1.0) = 0.5;
// Velo di brina anche sulle facce inclinate (aghi dei pini, rami).
uniform float brina : hint_range(0.0, 1.0) = 0.0;

varying float verso_alto;
varying vec3 pos_mondo;
#if defined(FOGLIE) || defined(VENTO)
// Vento: le fronde e l'erba ondeggiano piano, di più in alto (altezza nel modello, fino a 2,5 m).
// Ogni pianta ha la sua fase (dalla posizione), con una raffica più veloce sopra l'onda lenta.
uniform float forza_vento = 0.07;
const vec3 DIREZIONE_VENTO = vec3(0.8, 0.0, 0.6);
#endif

void vertex() {
#if defined(FOGLIE) || defined(VENTO)
	vec3 origine = MODEL_MATRIX[3].xyz;
	float fase = origine.x * 0.31 + origine.z * 0.23;
	float onda = sin(TIME * 1.3 + fase) * 0.65 + sin(TIME * 3.1 + fase * 1.7) * 0.35;
	float piega = clamp(VERTEX.y, 0.0, 2.5) * forza_vento * onda;
	// Spinta nel verso del mondo, riportata nello spazio del modello (le piante sono ruotate a caso):
	// trasposta diviso scala al quadrato, più economica dell'inversa (scala quasi uniforme).
	mat3 base = mat3(MODEL_MATRIX);
	VERTEX += (transpose(base) * DIREZIONE_VENTO) * (piega / dot(base[0], base[0]));
#endif
	verso_alto = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	pos_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
#ifdef COLORI_VERTICE
	// Modelli senza texture (assets/models/ambiente/): il colore sta nei vertici.
	vec4 campione = vec4(COLOR.rgb, 1.0);
#else
	vec4 campione = texture(atlante, UV);
#endif
#ifdef FOGLIE
	if (campione.a < 0.45) {
		discard;
	}
	// Le fronde sono piani sottili: la neve si posa a chiazze, non secondo l'orientamento del piano.
	float su = 0.5 + 0.5 * sin(pos_mondo.x * 2.3 + pos_mondo.y * 1.9) * sin(pos_mondo.z * 2.1 - pos_mondo.y * 1.3);
	su = mix(su, 1.0, UV.y * 0.0) * 0.8 + 0.2 * abs(verso_alto);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
#else
	float su = verso_alto;
#endif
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
	vec3 base = campione.rgb * tinta;
	float soglia = 1.0 - quantita_neve;
	float neve = smoothstep(soglia - 0.12, soglia + 0.12, su);
	neve = max(neve, brina * smoothstep(-0.1, 0.5, su));
	ALBEDO = mix(base, colore_neve, neve);
	ROUGHNESS = mix(0.8, 0.95, neve);
	SPECULAR = 0.2;
}
