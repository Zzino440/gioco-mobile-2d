// Impronta di stivale nella neve (Impronte, MultiMesh). Con alfa premoltiplicato il risultato è
// sotto * (1 - scurisci) + un filo d'azzurro: un incavo che scurisce il suolo e ne eredita luce, ombre fisse e
// color grading. (blend_mul darebbe lo stesso, ma nel renderer Compatibility con il bagliore acceso diventa nero.)
// Forma calcolata dagli UV, senza texture. COLOR.a (per istanza) fa sbiadire l'impronta.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float scurisci = 0.28;
uniform vec3 azzurro : source_color = vec3(0.0, 0.012, 0.04);

float ellisse(vec2 p, vec2 centro, vec2 raggi) {
	vec2 d = (p - centro) / raggi;
	return 1.0 - smoothstep(0.55, 1.0, dot(d, d));
}

void fragment() {
	// Suola larga davanti e tacco dietro, con una strozzatura in mezzo.
	float suola = ellisse(UV, vec2(0.5, 0.33), vec2(0.46, 0.34));
	float tacco = ellisse(UV, vec2(0.5, 0.8), vec2(0.4, 0.2));
	float forma = max(suola, tacco) * COLOR.a;
	ALBEDO = azzurro * forma;
	ALPHA = scurisci * forma;
}
