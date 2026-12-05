shader_type spatial;
// Cerchio rosso a terra che annuncia dove arriverà il colpo di un nemico.
// "riempimento" va da 0 (appena iniziato a caricare) a 1 (il colpo parte).
render_mode unshaded, blend_mix, depth_test_disabled, cull_disabled, shadows_disabled;

uniform float riempimento : hint_range(0.0, 1.0) = 0.0;
uniform vec4 colore : source_color = vec4(1.0, 0.18, 0.12, 1.0);

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	if (d > 1.0) {
		discard;
	}
	// Bordo sempre visibile, interno che cresce dal centro.
	float bordo = smoothstep(0.86, 0.93, d) * (1.0 - smoothstep(0.96, 1.0, d));
	float interno = 1.0 - smoothstep(riempimento - 0.04, riempimento, d);
	float lampo = riempimento > 0.92 ? 0.25 : 0.0;
	ALBEDO = colore.rgb;
	ALPHA = clamp(bordo * 0.9 + interno * (0.32 + lampo) + 0.08, 0.0, 1.0) * colore.a;
}
