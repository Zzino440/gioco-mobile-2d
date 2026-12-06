// Nebbiolina a terra (Nebbiolina, MultiMesh): banchi bassi nelle conche e attorno ai laghi.
// Un quad orizzontale per banco; la forma viene dal rumore del terreno già in memoria (global `rumore_terreno`)
// che scorre col vento, sfumata ai bordi del quad. Due letture di texture per pixel, niente luce né ombre.
// COLOR.a (per istanza) regola la densità del banco.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

global uniform sampler2D rumore_terreno : filter_linear_mipmap, repeat_enable;
uniform vec3 colore : source_color = vec3(0.82, 0.87, 0.95);
uniform float densita = 0.6;
const vec2 VENTO = vec2(0.8, 0.6);

varying vec2 mondo;

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 dal_centro = UV * 2.0 - 1.0;
	float bordo = 1.0 - smoothstep(0.35, 1.0, length(dal_centro));
	// Due strati di rumore che scorrono a velocità diverse: la nebbia si sfilaccia e si ricompone.
	float a = texture(rumore_terreno, (mondo * 0.35 + VENTO * TIME * 0.18) * 0.0625).r;
	float b = texture(rumore_terreno, (mondo * 0.7 - VENTO.yx * TIME * 0.11) * 0.0625).r;
	float nebbia = smoothstep(0.32, 0.8, a * 0.65 + b * 0.35);
	ALBEDO = colore;
	ALPHA = nebbia * bordo * densita * COLOR.a;
}
