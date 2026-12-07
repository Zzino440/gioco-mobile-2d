extends SceneTree
## Crea le armi nostre (arco, freccia, ascia a due mani) con la geometria scritta qui: nei pacchetti consentiti
## non ci sono. In più `scudo.tscn`: lo scudo di legno del Fantasy Props girato per le animazioni con lo scudo
## (quello nelle scene dei personaggi, nelle pose "Idle_Shield_Loop" e "Shield_OneShot", sta piatto come un vassoio). Ogni arma è una mesh sola, una superficie, colori nei vertici e un materiale condiviso
## (una chiamata di disegno). Salva in `assets/models/armi/`:
## - `<nome>.res`: la mesh;
## - `<nome>.tscn`: la scena da attaccare a un osso, per esempio con `ModelloPersonaggio.attacca("handslot.l", ...)`
##   o con `arma_destra`/`arma_sinistra` dei nemici. La radice è il punto di presa, la mesh è già girata.
##
## Uso, dalla cartella del progetto:
##   godot --headless -s tools/crea_armi.gd

const USCITA: String = "res://assets/models/armi/"

const LEGNO: Color = Color(0.36, 0.23, 0.13)
const LEGNO_SCURO: Color = Color(0.25, 0.15, 0.08)
const CUOIO: Color = Color(0.19, 0.11, 0.07)
const CORNO: Color = Color(0.82, 0.77, 0.64)
const CORDA: Color = Color(0.78, 0.73, 0.62)
const FERRO: Color = Color(0.5, 0.52, 0.55)
const FERRO_SCURO: Color = Color(0.3, 0.31, 0.33)
const FILO: Color = Color(0.86, 0.88, 0.9)
const PENNE: Color = Color(0.62, 0.16, 0.1)

## Come sta l'arma rispetto all'osso a cui si attacca: posizione, rotazione in gradi.
## Si attaccano alle ossa "hand_r" / "hand_l" (come le armi nelle scene dei personaggi, vedi PRESE di crea_personaggi.gd).
const PRESE: Dictionary = {
	"arco": [Vector3(0.0, 0.09, 0.03), Vector3(90, 30, 0)],
	"ascia_due_mani": [Vector3(0.0, 0.09, 0.03), Vector3(90, 0, 0)],
	"freccia": [Vector3(0.0, 0.0, 0.0), Vector3(0, 0, 0)],
	"scudo": [Vector3(0.0, 0.06, 0.0), Vector3(0, -90, 0), 1.15],
	# Attrezzi della raccolta (tutti i livelli): girati per il colpo orizzontale di "TreeChopping_Loop",
	# che con l'impugnatura delle spade finirebbe col ferro dietro la schiena.
	# Un po' più grandi del vero, per leggerli dalla telecamera alta.
	"accetta": [Vector3(0.0, 0.09, 0.03), Vector3(0, 0, 90), 1.25],
	"piccone": [Vector3(0.0, 0.09, 0.03), Vector3(0, 0, 90), 1.25],
}

var _st: SurfaceTool
var _materiale: StandardMaterial3D


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(USCITA))
	_materiale = StandardMaterial3D.new()
	_materiale.resource_name = "Armi"
	_materiale.vertex_color_use_as_albedo = true
	_materiale.vertex_color_is_srgb = true
	_materiale.roughness = 0.75
	_materiale.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	ResourceSaver.save(_materiale, USCITA + "armi_materiale.tres")
	_materiale = load(USCITA + "armi_materiale.tres") as StandardMaterial3D
	_salva("arco", _arco())
	_salva("freccia", _freccia())
	_salva("ascia_due_mani", _ascia())
	# Attrezzi della raccolta: un file per livello, con il nome dell'oggetto del banco (data/raccolta/nodi.json).
	for l: Dictionary in LIVELLI_ATTREZZI:
		var accetta: String = "accetta_%s" % (l["nome"] + ("a" if l["nome"] != "di_ferro" else ""))
		var piccone: String = "piccone_%s" % (l["nome"] + ("o" if l["nome"] != "di_ferro" else ""))
		_salva(accetta, _accetta(l))
		_salva(piccone, _piccone(l))
	_salva_scena("scudo", (load("res://assets/models/oggetti/Shield_Wooden.gltf") as PackedScene).instantiate() as Node3D)
	quit()


func _salva(nome: String, mesh: ArrayMesh) -> void:
	mesh.surface_set_material(0, _materiale)
	mesh.resource_name = nome
	var percorso: String = USCITA + nome + ".res"
	ResourceSaver.save(mesh, percorso, ResourceSaver.FLAG_COMPRESS)
	var parte: MeshInstance3D = MeshInstance3D.new()
	parte.name = "Mesh"
	parte.mesh = load(percorso) as ArrayMesh
	_salva_scena(nome, parte)
	print("%s: %d triangoli" % [nome, mesh.surface_get_array_index_len(0) / 3 if mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_INDEX else mesh.surface_get_array_len(0) / 3])


## Scena `<nome>.tscn`: una radice nel punto di presa con dentro `parte`, girata e scalata come dice PRESE.
func _salva_scena(nome: String, parte: Node3D) -> void:
	var radice: Node3D = Node3D.new()
	radice.name = nome.to_pascal_case()
	parte.name = "Mesh"
	var presa: Array = PRESE[nome] if PRESE.has(nome) else PRESE[nome.get_slice("_", 0)]
	var giro: Vector3 = presa[1]
	var scala: float = float(presa[2]) if presa.size() > 2 else 1.0
	parte.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(giro.x), deg_to_rad(giro.y), deg_to_rad(giro.z))).scaled(Vector3.ONE * scala), presa[0])
	radice.add_child(parte)
	parte.owner = radice
	var scena: PackedScene = PackedScene.new()
	scena.pack(radice)
	ResourceSaver.save(scena, USCITA + nome + ".tscn")
	radice.free()


# ---------------------------------------------------------------- forme di base

func _inizia() -> void:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


func _finisci() -> ArrayMesh:
	_st.generate_normals()
	return _st.commit()


## Triangolo con faccia piatta (ogni faccia ha vertici suoi: spigoli netti, stile low poly).
func _tri(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color = ca, cc: Color = ca) -> void:
	_st.set_smooth_group(-1)
	_st.set_color(ca)
	_st.add_vertex(a)
	_st.set_color(cb)
	_st.add_vertex(b)
	_st.set_color(cc)
	_st.add_vertex(c)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colore: Color) -> void:
	_tri(a, b, c, colore)
	_tri(a, c, d, colore)


## Anello di `lati` punti attorno a `centro`, nel piano dei due assi dati, con raggi diversi sui due assi.
func _anello(centro: Vector3, asse_a: Vector3, asse_b: Vector3, ra: float, rb: float, lati: int, giro: float = 0.0) -> PackedVector3Array:
	var punti: PackedVector3Array = PackedVector3Array()
	for i: int in lati:
		var angolo: float = TAU * float(i) / float(lati) + giro
		punti.append(centro + asse_a * cos(angolo) * ra + asse_b * sin(angolo) * rb)
	return punti


## Tubo che segue `linea`, con sezione `lati`-gona di raggi variabili; i tappi chiudono le estremità.
## `raggi_a` / `raggi_b`: un raggio per punto della linea (asse X e asse "fuori linea" nel piano YZ).
func _tubo(linea: PackedVector3Array, raggi_a: PackedFloat32Array, raggi_b: PackedFloat32Array, colori: Array[Color], lati: int, tappi: bool = true) -> void:
	var anelli: Array[PackedVector3Array] = []
	for i: int in linea.size():
		var avanti: Vector3 = (linea[mini(i + 1, linea.size() - 1)] - linea[maxi(i - 1, 0)]).normalized()
		var asse_a: Vector3 = Vector3.RIGHT
		var asse_b: Vector3 = avanti.cross(asse_a).normalized()
		asse_a = asse_b.cross(avanti).normalized()
		anelli.append(_anello(linea[i], asse_a, asse_b, raggi_a[i], raggi_b[i], lati, PI / float(lati)))
	for i: int in linea.size() - 1:
		for j: int in lati:
			var k: int = (j + 1) % lati
			_quad(anelli[i][j], anelli[i + 1][j], anelli[i + 1][k], anelli[i][k], colori[i])
	if tappi:
		for j: int in range(1, lati - 1):
			_tri(anelli[0][0], anelli[0][j + 1], anelli[0][j], colori[0])
			var fine: PackedVector3Array = anelli[linea.size() - 1]
			_tri(fine[0], fine[j], fine[j + 1], colori[linea.size() - 2])


func _segmento(da: Vector3, a: Vector3, raggio_da: float, raggio_a: float, colore: Color, lati: int = 6) -> void:
	var colori: Array[Color] = [colore, colore]
	_tubo(PackedVector3Array([da, a]), PackedFloat32Array([raggio_da, raggio_a]), PackedFloat32Array([raggio_da, raggio_a]), colori, lati)


# ---------------------------------------------------------------- arco

## Arco lungo nordico (~1,35 m), asse lungo Y, impugnatura nell'origine, flettenti piegati verso -Z
## (verso chi tira) con le punte che ripiegano un poco in avanti; la corda unisce le punte sul lato -Z.
func _arco() -> ArrayMesh:
	_inizia()
	const META: float = 0.68
	const PASSI: int = 9
	for verso: float in [1.0, -1.0]:
		var linea: PackedVector3Array = PackedVector3Array()
		var ra: PackedFloat32Array = PackedFloat32Array()
		var rb: PackedFloat32Array = PackedFloat32Array()
		var colori: Array[Color] = []
		for i: int in PASSI + 1:
			var t: float = float(i) / float(PASSI)
			var y: float = 0.06 + t * (META - 0.06)
			# Flessione: indietro col quadrato, le punte (ultimo 15%) tornano in avanti (ricurvo).
			var z: float = -0.16 * t * t + 0.07 * maxf(t - 0.82, 0.0) / 0.18 * maxf(t - 0.82, 0.0) / 0.18
			linea.append(Vector3(0.0, y * verso, z))
			ra.append(lerpf(0.02, 0.009, t))
			rb.append(lerpf(0.017, 0.007, t))
			colori.append(CORNO if t > 0.88 else (LEGNO_SCURO if i % 3 == 0 else LEGNO))
		if verso < 0.0:
			linea.reverse()
			ra.reverse()
			rb.reverse()
			colori.reverse()
		_tubo(linea, ra, rb, colori, 5)
	# Impugnatura fasciata di cuoio.
	_segmento(Vector3(0, -0.075, 0.0), Vector3(0, 0.075, 0.0), 0.024, 0.024, CUOIO, 6)
	# Corda tra le punte, sul lato di chi tira.
	var punta_alta: Vector3 = Vector3(0.0, META - 0.005, -0.09)
	var punta_bassa: Vector3 = Vector3(0.0, -META + 0.005, -0.09)
	_segmento(punta_alta, punta_bassa, 0.004, 0.004, CORDA, 3)
	return _finisci()


# ---------------------------------------------------------------- freccia

## Freccia lunga 0,8 m che punta verso -Z (l'avanti di Godot): la coda è nell'origine.
func _freccia() -> ArrayMesh:
	_inizia()
	_segmento(Vector3(0, 0, 0), Vector3(0, 0, -0.72), 0.008, 0.008, LEGNO, 4)
	# Punta a foglia, piatta.
	var base: Vector3 = Vector3(0, 0, -0.71)
	var punta: Vector3 = Vector3(0, 0, -0.81)
	var lato_a: Vector3 = Vector3(0.022, 0, -0.745)
	var lato_b: Vector3 = Vector3(-0.022, 0, -0.745)
	var sopra: Vector3 = Vector3(0, 0.006, -0.745)
	var sotto: Vector3 = Vector3(0, -0.006, -0.745)
	for coppia: Array in [[lato_a, sopra], [sopra, lato_b], [lato_b, sotto], [sotto, lato_a]]:
		_tri(base, coppia[0], coppia[1], FERRO_SCURO)
		_tri(coppia[0], punta, coppia[1], FERRO, FILO, FERRO)
	# Tre penne, sottili ma con due facce.
	for i: int in 3:
		var direzione: Vector3 = Vector3.UP.rotated(Vector3.FORWARD, TAU * float(i) / 3.0)
		var radice_a: Vector3 = Vector3(0, 0, -0.02)
		var radice_b: Vector3 = Vector3(0, 0, -0.15)
		var fuori_a: Vector3 = radice_a + direzione * 0.03 + Vector3(0, 0, 0.0)
		var fuori_b: Vector3 = radice_b + direzione * 0.012
		_quad(radice_a, fuori_a, fuori_b, radice_b, PENNE)
		_quad(radice_b, fuori_b, fuori_a, radice_a, PENNE)
	return _finisci()


# ---------------------------------------------------------------- ascia a due mani

## Colori dei tre livelli degli attrezzi (ferro, temprato, runico): ferro, ferro scuro, filo, manico, fascia.
const LIVELLI_ATTREZZI: Array[Dictionary] = [
	{"nome": "di_ferro", "ferro": Color(0.5, 0.52, 0.55), "scuro": Color(0.3, 0.31, 0.33), "filo": Color(0.86, 0.88, 0.9),
		"manico": Color(0.48, 0.33, 0.19), "fascia": Color(0.19, 0.11, 0.07)},
	{"nome": "temprat", "ferro": Color(0.42, 0.47, 0.57), "scuro": Color(0.22, 0.24, 0.3), "filo": Color(0.92, 0.95, 1.0),
		"manico": Color(0.28, 0.17, 0.09), "fascia": Color(0.55, 0.12, 0.08)},
	{"nome": "runic", "ferro": Color(0.24, 0.27, 0.32), "scuro": Color(0.13, 0.14, 0.17), "filo": Color(0.45, 0.92, 1.0),
		"manico": Color(0.2, 0.13, 0.08), "fascia": Color(0.3, 0.85, 1.0)},
]


## Lama barbuta nel piano XY, attaccata al manico (x = 0) con il centro dell'occhio a `y0`, grande `scala`.
func _lama(y0: float, scala: float, ferro: Color, filo: Color) -> void:
	var profilo: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, 0.17), Vector2(0.07, 0.15), Vector2(0.16, 0.21), Vector2(0.25, 0.25),
		Vector2(0.28, 0.12), Vector2(0.28, -0.02), Vector2(0.24, -0.14), Vector2(0.19, -0.17),
		Vector2(0.13, -0.06), Vector2(0.06, 0.03), Vector2(0.0, 0.04),
	])
	var centro: Vector2 = Vector2(0.11, 0.08)
	var spessore: Callable = func(x: float) -> float: return lerpf(0.024, 0.003, clampf((x - 0.02) / 0.24, 0.0, 1.0)) * maxf(scala, 0.8)
	var colore: Callable = func(x: float) -> Color: return filo if x > 0.23 else ferro
	var punto: Callable = func(v: Vector2, z: float) -> Vector3: return Vector3(v.x * scala, y0 + (v.y - 0.085) * scala, z)
	var centro_spessore: float = spessore.call(centro.x)
	for i: int in profilo.size():
		var a: Vector2 = profilo[i]
		var b: Vector2 = profilo[(i + 1) % profilo.size()]
		var sa: float = spessore.call(a.x)
		var sb: float = spessore.call(b.x)
		var ca: Color = colore.call(a.x)
		var cb: Color = colore.call(b.x)
		# Facce davanti e dietro, a ventaglio dal centro (il profilo è "a stella" rispetto al centro).
		_tri(punto.call(centro, centro_spessore), punto.call(a, sa), punto.call(b, sb), ferro, ca, cb)
		_tri(punto.call(centro, -centro_spessore), punto.call(b, -sb), punto.call(a, -sa), ferro, cb, ca)
		# Bordo.
		_tri(punto.call(a, sa), punto.call(a, -sa), punto.call(b, -sb), ca, ca, cb)
		_tri(punto.call(a, sa), punto.call(b, -sb), punto.call(b, sb), ca, cb, cb)


## Ascia danese (~1,45 m): manico lungo Y con la presa nell'origine (terzo basso), lama barbuta verso +X.
func _ascia() -> ArrayMesh:
	_inizia()
	const FONDO: float = -0.42
	const CIMA: float = 1.02
	# Manico: legno, fasciatura di cuoio alla presa, puntale e collare di ferro.
	_segmento(Vector3(0, FONDO + 0.04, 0), Vector3(0, -0.16, 0), 0.02, 0.021, LEGNO, 6)
	_segmento(Vector3(0, -0.16, 0), Vector3(0, 0.16, 0), 0.024, 0.024, CUOIO, 6)
	_segmento(Vector3(0, 0.16, 0), Vector3(0, CIMA - 0.04, 0), 0.021, 0.019, LEGNO, 6)
	_segmento(Vector3(0, FONDO, 0), Vector3(0, FONDO + 0.04, 0), 0.023, 0.022, FERRO_SCURO, 6)
	_segmento(Vector3(0, CIMA - 0.25, 0), Vector3(0, CIMA - 0.21, 0), 0.025, 0.025, FERRO_SCURO, 6)
	_segmento(Vector3(0, CIMA - 0.04, 0), Vector3(0, CIMA, 0), 0.022, 0.016, FERRO_SCURO, 6)
	# Lama: spessa vicino al manico e sottile sul filo; occhio attorno al manico e piccolo tallone dietro.
	var y0: float = CIMA - 0.2
	_lama(y0 + 0.085, 1.0, FERRO, FILO)
	_segmento(Vector3(0, y0, 0), Vector3(0, y0 + 0.17, 0), 0.032, 0.032, FERRO_SCURO, 6)
	_segmento(Vector3(-0.03, y0 + 0.085, 0), Vector3(-0.07, y0 + 0.085, 0), 0.03, 0.02, FERRO_SCURO, 4)
	return _finisci()


# ---------------------------------------------------------------- attrezzi da raccolta

## Accetta a una mano (~0,6 m) per gli alberi: presa nell'origine, lama verso +X. `l` = colori del livello.
func _accetta(l: Dictionary) -> ArrayMesh:
	_inizia()
	const CIMA: float = 0.5
	_segmento(Vector3(0, -0.13, 0), Vector3(0, -0.09, 0), 0.02, 0.02, l["scuro"], 6)
	_segmento(Vector3(0, -0.09, 0), Vector3(0, 0.06, 0), 0.02, 0.019, l["fascia"], 6)
	_segmento(Vector3(0, 0.06, 0), Vector3(0, CIMA, 0), 0.017, 0.015, l["manico"], 6)
	var y0: float = CIMA - 0.07
	_lama(y0, 0.6, l["ferro"], l["filo"])
	_segmento(Vector3(0, y0 - 0.055, 0), Vector3(0, y0 + 0.055, 0), 0.026, 0.026, l["scuro"], 6)
	_segmento(Vector3(-0.025, y0, 0), Vector3(-0.06, y0, 0), 0.024, 0.02, l["scuro"], 4)
	return _finisci()


## Piccone (~0,75 m) per rocce e vene: presa nell'origine, testa ricurva lungo X (punta a +X, scalpello a -X).
func _piccone(l: Dictionary) -> ArrayMesh:
	_inizia()
	const CIMA: float = 0.62
	_segmento(Vector3(0, -0.14, 0), Vector3(0, -0.1, 0), 0.021, 0.021, l["scuro"], 6)
	_segmento(Vector3(0, -0.1, 0), Vector3(0, 0.06, 0), 0.021, 0.02, l["fascia"], 6)
	_segmento(Vector3(0, 0.06, 0), Vector3(0, CIMA + 0.03, 0), 0.018, 0.016, l["manico"], 6)
	# Testa: due bracci che scendono verso le punte, spessi al centro.
	for verso: float in [1.0, -1.0]:
		var linea: PackedVector3Array = PackedVector3Array()
		var ra: PackedFloat32Array = PackedFloat32Array()
		var rb: PackedFloat32Array = PackedFloat32Array()
		var colori: Array[Color] = []
		const PASSI: int = 5
		for i: int in PASSI + 1:
			var t: float = float(i) / float(PASSI)
			linea.append(Vector3(verso * t * 0.26, CIMA - 0.09 * t * t, 0.0))
			var r: float = lerpf(0.03, 0.004 if verso > 0.0 else 0.012, t)
			ra.append(r)
			rb.append(lerpf(0.026, 0.004, t) if verso > 0.0 else lerpf(0.026, 0.02, t))
			colori.append(l["filo"] if t > 0.75 else l["ferro"])
		_tubo(linea, ra, rb, colori, 4)
	_segmento(Vector3(0, CIMA - 0.04, 0), Vector3(0, CIMA + 0.04, 0), 0.032, 0.032, l["scuro"], 6)
	return _finisci()
