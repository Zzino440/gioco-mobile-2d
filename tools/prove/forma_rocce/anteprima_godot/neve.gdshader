shader_type spatial;
render_mode specular_disabled;
// Copia semplificata di assets/shaders/neve_sopra.gdshaderinc (senza il buco attorno al giocatore).
uniform sampler2D atlante : source_color, filter_linear_mipmap, hint_default_white;
uniform vec3 tinta : source_color = vec3(1.0);
uniform vec3 colore_materiale : source_color = vec3(1.0);
uniform vec3 colore_neve : source_color = vec3(0.74, 0.80, 0.88);
uniform float quantita_neve = 0.2;
varying float verso_alto;
void vertex() { verso_alto = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y; }
void fragment() {
	vec3 base = texture(atlante, UV).rgb * colore_materiale * tinta;
	float soglia = 1.0 - quantita_neve;
	float neve = smoothstep(soglia - 0.12, soglia + 0.12, verso_alto);
	ALBEDO = mix(base, colore_neve, neve);
	ROUGHNESS = mix(0.8, 0.95, neve);
	SPECULAR = 0.2;
}
