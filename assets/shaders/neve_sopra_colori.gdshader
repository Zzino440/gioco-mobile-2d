shader_type spatial;
render_mode specular_disabled;
// Come neve_sopra.gdshader, per i modelli senza texture con i colori nei vertici
// (pacchetto assets/models/ambiente/, materiale "ColoriVertice"): vedi neve_sopra.gdshaderinc.
#define COLORI_VERTICE
#include "neve_sopra.gdshaderinc"
