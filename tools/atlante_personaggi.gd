extends SceneTree
## Riduce le superfici dei personaggi: vestito, mani, testa e occhi diventano una superficie sola con una
## texture unica (atlante); restano a parte i capelli (disegnati sui due lati) e gli occhi che brillano
## (draugr, materiale con emissione). Ogni superficie è una chiamata di disegno, due con le ombre.
## Le tinte dei materiali (pelle, vestiti) passano nei colori dei vertici, così l'atlante è uno per vestito.
##
## Da lanciare dopo tools/crea_personaggi.gd, in due passi (in mezzo Godot importa le immagini nuove):
##   godot --headless -s tools/atlante_personaggi.gd -- immagini
##   godot --headless --import
##   godot --headless -s tools/atlante_personaggi.gd -- mesh
##
## Disposizione dell'atlante (2048x1024):
##   vestito 1024x1024 a (0,0) | testa 512 a (1024,0) | mani 512 a (1536,0) | occhi 2 volte 256 a (1024,512).
## Gli occhi hanno coordinate fino a 1,21 (la texture si ripete): due copie affiancate le contengono.
## Atlante delle normali (512x256): normali del vestito 256 a sinistra, il resto piatto.

const PERSONAGGI: String = "res://assets/models/personaggi/"
const TEXTURE: String = PERSONAGGI + "texture/"
## Vestito di ogni personaggio (come in tools/crea_personaggi.gd).
const VESTITI: Dictionary = {
	"guerriero": "T_Ranger_3",
	"draugr": "T_Peasant_2",
	"draugr_minore": "T_Ranger_3",
}
const TESTA: String = "T_Superhero_Male_Dark.png"
const MANI: String = "T_Regular_Male_Dark_BaseColor.png"
const OCCHI: String = "T_Eye_Brown.png"
## Rettangolo di ogni parte nell'atlante, in coordinate 0-1: posizione e scala.
const REGIONI: Dictionary = {
	"vestito": [Vector2(0.0, 0.0), Vector2(0.5, 1.0)],
	"testa": [Vector2(0.5, 0.0), Vector2(0.25, 0.5)],
	"mani": [Vector2(0.75, 0.0), Vector2(0.25, 0.5)],
	"occhi": [Vector2(0.5, 0.5), Vector2(0.125, 0.25)],
}


func _initialize() -> void:
	var passo: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else ""
	if passo == "immagini":
		_immagini()
	elif passo == "mesh":
		_mesh()
	else:
		push_error("Uso: -- immagini | mesh")
	quit()


static func nome_atlante(vestito: String) -> String:
	return "atlante_%s.png" % vestito


static func nome_normali(vestito: String) -> String:
	return "atlante_%s_normali.png" % vestito


func _apri(nome: String) -> Image:
	var immagine: Image = Image.load_from_file(ProjectSettings.globalize_path(TEXTURE + nome))
	immagine.convert(Image.FORMAT_RGB8)
	return immagine


func _immagini() -> void:
	var fatti: Dictionary = {}
	for vestito: String in VESTITI.values():
		if fatti.has(vestito):
			continue
		fatti[vestito] = true
		var atlante: Image = Image.create_empty(2048, 1024, false, Image.FORMAT_RGB8)
		atlante.fill(Color(0.5, 0.5, 0.5))
		atlante.blit_rect(_apri(vestito + "_BaseColor.png"), Rect2i(0, 0, 1024, 1024), Vector2i(0, 0))
		var testa: Image = _apri(TESTA)
		# Con la telecamera dall'alto il viso è piccolo: 512 bastano.
		testa.resize(512, 512, Image.INTERPOLATE_LANCZOS)
		atlante.blit_rect(testa, Rect2i(0, 0, 512, 512), Vector2i(1024, 0))
		var mani: Image = _apri(MANI)
		mani.resize(512, 512, Image.INTERPOLATE_LANCZOS)
		atlante.blit_rect(mani, Rect2i(0, 0, 512, 512), Vector2i(1536, 0))
		var occhi: Image = _apri(OCCHI)
		occhi.resize(256, 256, Image.INTERPOLATE_LANCZOS)
		for copia: int in 2:
			atlante.blit_rect(occhi, Rect2i(0, 0, 256, 256), Vector2i(1024 + 256 * copia, 512))
		atlante.save_png(ProjectSettings.globalize_path(TEXTURE + nome_atlante(vestito)))
		# Metà dimensione: è quasi tutto piatto, e dall'alto i rilievi del vestito a 256 px bastano.
		var normali: Image = Image.create_empty(512, 256, false, Image.FORMAT_RGB8)
		normali.fill(Color8(128, 128, 255))
		var normali_vestito: Image = _apri(vestito.trim_suffix("_2").trim_suffix("_3") + "_Normal.png")
		normali_vestito.resize(256, 256, Image.INTERPOLATE_LANCZOS)
		normali.blit_rect(normali_vestito, Rect2i(0, 0, 256, 256), Vector2i(0, 0))
		normali.save_png(ProjectSettings.globalize_path(TEXTURE + nome_normali(vestito)))
		print("atlante %s pronto" % vestito)


func _mesh() -> void:
	for nome: String in VESTITI:
		var percorso: String = "%smesh/%s.res" % [PERSONAGGI, nome]
		var vecchia: ArrayMesh = load(percorso) as ArrayMesh
		var vestito: String = VESTITI[nome]
		var corpo: StandardMaterial3D = StandardMaterial3D.new()
		corpo.resource_name = "corpo"
		corpo.albedo_texture = load(TEXTURE + nome_atlante(vestito)) as Texture2D
		corpo.vertex_color_use_as_albedo = true
		corpo.vertex_color_is_srgb = true
		corpo.roughness = 0.8
		corpo.normal_enabled = true
		corpo.normal_texture = load(TEXTURE + nome_normali(vestito)) as Texture2D
		var unite: Array = []
		var a_parte: Array = [] # [nome, arrays, materiale]
		var superfici_prima: int = vecchia.get_surface_count()
		for superficie: int in superfici_prima:
			var parte: String = vecchia.surface_get_name(superficie)
			var materiale: StandardMaterial3D = vecchia.surface_get_material(superficie) as StandardMaterial3D
			var dati: Array = vecchia.surface_get_arrays(superficie)
			if not REGIONI.has(parte) or (parte == "occhi" and materiale.emission_enabled):
				a_parte.append([parte, dati, materiale])
				continue
			var regione: Array = REGIONI[parte]
			var uv: PackedVector2Array = dati[Mesh.ARRAY_TEX_UV]
			for i: int in uv.size():
				uv[i] = (regione[0] as Vector2) + uv[i] * (regione[1] as Vector2)
			dati[Mesh.ARRAY_TEX_UV] = uv
			var colori: PackedColorArray = PackedColorArray()
			colori.resize(uv.size())
			colori.fill(materiale.albedo_color)
			dati[Mesh.ARRAY_COLOR] = colori
			unite.append(dati)
		var costruttore: ImporterMesh = ImporterMesh.new()
		costruttore.add_surface(Mesh.PRIMITIVE_TRIANGLES, _unisci(unite), [], {}, corpo, "corpo")
		for resto: Array in a_parte:
			costruttore.add_surface(Mesh.PRIMITIVE_TRIANGLES, resto[1], [], {}, resto[2], resto[0])
		# Stessi parametri di crea_personaggi.gd.
		costruttore.generate_lods(25.0, 60.0, [])
		var mesh: ArrayMesh = costruttore.get_mesh()
		ResourceSaver.save(mesh, percorso, ResourceSaver.FLAG_COMPRESS)
		print("%s: da %d a %d superfici" % [nome, superfici_prima, mesh.get_surface_count()])


## Unisce più superfici con gli stessi attributi in una sola (indici spostati).
func _unisci(parti: Array) -> Array:
	var risultato: Array = []
	risultato.resize(Mesh.ARRAY_MAX)
	var base: int = 0
	for dati: Array in parti:
		for tipo: int in Mesh.ARRAY_MAX:
			var valori: Variant = dati[tipo]
			if valori == null:
				continue
			if tipo == Mesh.ARRAY_INDEX:
				var indici: PackedInt32Array = (valori as PackedInt32Array).duplicate()
				for i: int in indici.size():
					indici[i] += base
				valori = indici
			if risultato[tipo] == null:
				risultato[tipo] = valori
			else:
				risultato[tipo] += valori
		base += (dati[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	return risultato
