class_name Valle
extends Node3D
## Valle innevata in 3D. Tutto il paesaggio nasce da qui, sempre uguale (stesso seme):
## terreno innevato, lago ghiacciato, alberi, rocce, accampamento e nevicata.
##
## I personaggi non usano la gravità: chiedono al nodo del gruppo "terreno"
## l'altezza del suolo con `altezza_in()` e restano dentro la valle con `limita()`.
## Giocatore e nemici si mettono nella scena `snowy_valley.tscn` come nodi normali.

const GRUPPO_TERRENO: StringName = &"terreno"

## Lato di un riquadro del terreno, in metri, e numero di riquadri per lato.
const CELLA: float = 1.5
const CELLE: int = 84
## Mezza larghezza e mezza profondità della zona in cui si cammina, con gli angoli arrotondati.
const META_VALLE: Vector2 = Vector2(34.0, 23.0)
const ARROTONDAMENTO: float = 14.0
const LIVELLO_ACQUA: float = -0.45
## Specchi d'acqua che formano il lago: x, z e raggio.
const LAGHI: Array[Vector3] = [Vector3(12.0, -10.5, 7.5), Vector3(19.5, -14.0, 6.0), Vector3(7.0, -15.5, 4.5)]
## Zona piatta e sgombra attorno al punto di partenza (l'accampamento).
const RAGGIO_CAMPO: float = 8.0
const SEME: int = 7
## Varianti dell'abete a fronde, dalla più leggera (i pendii lontani usano solo le prime due).
const ABETI: Array[String] = ["abete_giovane", "abete_rado", "abete_piegato", "abete_medio", "abete_folto"]
## Modelli della natura fatti in casa (tools/natura/genera_natura.py).
const SPOGLI: Array[String] = ["albero_spoglio_1", "albero_spoglio_2", "albero_spoglio_3", "albero_spoglio_4", "albero_spoglio_5"]
const MASSI: Array[String] = ["masso_1", "masso_2", "masso_3"]
## Tinte dei modelli nostri: le texture sono chiare e neutre, il tono freddo della valle lo dà la tinta.
const CORTECCIA_SPOGLI: Color = Color(0.62, 0.58, 0.58)
const TINTA_PIETRA: Color = Color(0.5, 0.53, 0.6)
const TINTA_CESPUGLIO: Color = Color(0.95, 1.0, 0.93)
## Altezza degli alberi spogli, come un abete medio.
const ALTEZZA_SPOGLI: float = 4.6
## Tinta delle fronde dell'abete (la texture è già verde-azzurra, i pini Quaternius invece vanno scuriti).
const TINTA_ABETE: Color = Color(0.6, 0.66, 0.6)
## La corteccia dell'abete è più scura di quella dei pini: tinta più chiara per non farla sembrare nera.
const CORTECCIA_ABETE: Color = Color(0.95, 0.9, 0.88)
## Dove sta il falò dell'accampamento (x, z).
const FUOCO: Vector2 = Vector2(3.2, -2.6)

const MODELLI: String = "res://assets/models/"
const SHADER_NEVE: Shader = preload("res://assets/shaders/neve_sopra.gdshader")
const SHADER_FOGLIE: Shader = preload("res://assets/shaders/neve_foglie.gdshader")
const SHADER_ERBA: Shader = preload("res://assets/shaders/neve_erba.gdshader")
const TEXTURE_TERRENO: String = "res://assets/textures/terreno/"
## Lato dei riquadri in cui sono raggruppati alberi e rocce: quelli fuori dallo schermo non vengono disegnati.
const LATO_GRUPPO: float = 24.0
## Oltre questa distanza la foschia copre tutto: alberi e rocce non vengono più disegnati.
const VISTA_MASSIMA: float = 85.0
const SHADER_TERRENO: Shader = preload("res://assets/shaders/terreno_neve.gdshader")
const SHADER_LAGO: Shader = preload("res://assets/shaders/lago_ghiacciato.gdshader")
## Sentieri di neve battuta che partono dall'accampamento verso i punti d'interesse (x, z).
const SENTIERI: Array[Array] = [
	[Vector2(-1.0, -2.0), Vector2(-7.0, -2.2), Vector2(-14.0, -4.5), Vector2(-19.0, -9.0), Vector2(-22.5, -11.5)],
	[Vector2(-14.0, -4.5), Vector2(-20.0, -6.5), Vector2(-25.0, -8.5)],
	[Vector2(3.0, 0.0), Vector2(9.5, 2.8), Vector2(17.0, 5.0), Vector2(26.5, 7.0)],
	[Vector2(0.5, 1.5), Vector2(-2.0, 7.0), Vector2(-5.0, 10.5), Vector2(-9.0, 12.0)],
	[Vector2(-0.5, -2.0), Vector2(-0.5, -7.4)],
	[Vector2(-1.5, 2.5), Vector2(-6.2, 5.0), Vector2(-6.6, 9.6), Vector2(-8.5, 10.6)],
]
## Spiazzo calpestato attorno al falò (x, z, raggio).
const SPIAZZO: Vector3 = Vector3(-1.0, -2.5, 6.5)
## Risoluzione della mappa dei sentieri: un texel ogni mezzo metro circa su tutto il terreno.
const LATO_MAPPA_SENTIERI: int = 256

## --- Forma della zona. I valori predefiniti sono quelli della Valle innevata (le costanti qui sopra): un'altra
## zona è una scena con questo stesso script e numeri diversi, così ogni abbellimento vale per tutte.
## Mezza larghezza e mezza profondità della zona in cui si cammina.
@export var meta_valle: Vector2 = META_VALLE
## Specchi d'acqua (x, z, raggio). Vuoto = nessun lago.
@export var laghi: PackedVector3Array = PackedVector3Array(LAGHI)
## Seme del paesaggio: dossi, alberi e rocce sono sempre gli stessi per lo stesso seme.
@export var seme: int = SEME
## Raggio della zona piatta e sgombra attorno all'origine (accampamento o punto d'arrivo).
@export var raggio_campo: float = RAGGIO_CAMPO
## Se false la zona non ha l'accampamento (case, fuoco, spiazzo): ci si arriva in viaggio.
@export var con_accampamento: bool = true
## Sentieri di neve battuta (un tratto = una linea spezzata di punti x, z). Vuoto = quelli della valle, se c'è l'accampamento.
@export var sentieri: Array[PackedVector2Array] = []
## Tumulo antico (x, z, giro in gradi: a 0 la porta guarda sud). Tutto zero = la zona non ne ha.
@export var tumulo: Vector3 = Vector3.ZERO
## Pietre erette attorno al tumulo (x, z, giro in gradi).
@export var pietre_erette: PackedVector3Array = PackedVector3Array()

var _altezze: PackedFloat32Array = PackedFloat32Array()
var _rumore: FastNoiseLite
var _rumore_fine: FastNoiseLite
var _casuale: RandomNumberGenerator = RandomNumberGenerator.new()
var _ostacoli: StaticBody3D
var _nevicata: CPUParticles3D
var _refoli: CPUParticles3D
var _luce_fuoco: OmniLight3D
var _tempo: float = 0.0
var _fps_segnalati: bool = false
var _materiali_neve: Dictionary = {}
var _mesh_innevate: Dictionary = {}
var _piazzole: Array[Rect2] = []


func _enter_tree() -> void:
	# Prima dei figli: così giocatore e nemici trovano subito il terreno su cui appoggiarsi.
	add_to_group(GRUPPO_TERRENO)
	if _altezze.is_empty():
		if con_accampamento:
			_piazzole = Accampamento.piazzole()
		_calcola_altezze()


func _ready() -> void:
	_casuale.seed = seme
	_ostacoli = StaticBody3D.new()
	_ostacoli.name = "Ostacoli"
	add_child(_ostacoli)
	_crea_terreno()
	if not laghi.is_empty():
		_crea_lago()
	if con_accampamento:
		_crea_accampamento()
	if tumulo != Vector3.ZERO or not pietre_erette.is_empty():
		Accampamento.new(self).costruisci_megaliti(self, tumulo, pietre_erette)
	_spargi_natura()
	_nevicata = Effetti.nevicata(Vector3(40.0, 1.0, 30.0), 300)
	add_child(_nevicata)
	_refoli = Effetti.refoli(Vector3(34.0, 0.4, 24.0), 26)
	add_child(_refoli)
	add_child(Nebbiolina.new(self, laghi, LIVELLO_ACQUA))
	_crea_vignettatura()
	# Coperto da "Preparo la grafica…": i primi fotogrammi (materiali, ombre) sono i più lenti.
	RiscaldamentoShader.avvia(self, true)
	# Scala della scena 3D, ombre, distanza di disegno e densità dell'erba: le regola il preset
	# di qualità (Impostazioni > QualitaGrafica) sui nodi creati qui.


func _process(delta: float) -> void:
	_tempo += delta
	if not _fps_segnalati and _tempo > 4.0:
		# Una riga nel registro, utile per capire come gira su un telefono o nella prova automatica.
		_fps_segnalati = true
		print("[gioco] valle pronta: %d fotogrammi al secondo, 3D al %d%%" % [Engine.get_frames_per_second(), roundi(get_viewport().scaling_3d_scale * 100.0)])
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		# La neve cade sempre attorno al punto guardato dalla telecamera.
		var avanti: Vector3 = -camera.global_basis.z
		var centro: Vector3 = camera.global_position + avanti * 20.0
		_nevicata.global_position = Vector3(centro.x - 3.0, altezza_in(centro) + 12.0, centro.z - 2.0)
		# I refoli partono controvento, così attraversano l'inquadratura.
		_refoli.global_position = Vector3(centro.x - 6.0, altezza_in(centro) + 0.35, centro.z - 4.5)
	if _luce_fuoco != null:
		_luce_fuoco.light_energy = 2.2 + 0.5 * sin(_tempo * 11.0) * sin(_tempo * 7.3)


# ---------------------------------------------------------------- terreno

## Altezza del suolo sotto un punto (conta solo x e z).
func altezza_in(punto: Vector3) -> float:
	var meta: float = CELLE * CELLA * 0.5
	var gx: float = clampf((punto.x + meta) / CELLA, 0.0, CELLE - 0.001)
	var gz: float = clampf((punto.z + meta) / CELLA, 0.0, CELLE - 0.001)
	var i: int = int(gx)
	var j: int = int(gz)
	var fx: float = gx - i
	var fz: float = gz - j
	var lato: int = CELLE + 1
	var a: float = _altezze[j * lato + i]
	var b: float = _altezze[j * lato + i + 1]
	var c: float = _altezze[(j + 1) * lato + i]
	var d: float = _altezze[(j + 1) * lato + i + 1]
	# Stessa divisione in due triangoli della mesh, così i piedi toccano davvero il suolo.
	if fx + fz <= 1.0:
		return a + (b - a) * fx + (c - a) * fz
	return d + (c - d) * (1.0 - fx) + (b - d) * (1.0 - fz)


## Distanza dal bordo della zona in cui si cammina: negativa dentro, positiva fuori.
func distanza_dal_bordo(x: float, z: float) -> float:
	var q: Vector2 = Vector2(absf(x), absf(z)) - (meta_valle - Vector2(ARROTONDAMENTO, ARROTONDAMENTO))
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - ARROTONDAMENTO


## Riporta un punto dentro la valle se ne è uscito.
func limita(punto: Vector3) -> Vector3:
	var fuori: float = distanza_dal_bordo(punto.x, punto.z)
	if fuori <= 0.0:
		return punto
	var passo: float = 0.1
	var pendenza: Vector2 = Vector2(
		distanza_dal_bordo(punto.x + passo, punto.z) - distanza_dal_bordo(punto.x - passo, punto.z),
		distanza_dal_bordo(punto.x, punto.z + passo) - distanza_dal_bordo(punto.x, punto.z - passo))
	if pendenza.length() < 0.0001:
		return punto
	pendenza = pendenza.normalized() * fuori
	return Vector3(punto.x - pendenza.x, punto.y, punto.z - pendenza.y)


func _profondita_lago(x: float, z: float) -> float:
	var k: float = 0.0
	for lago: Vector3 in laghi:
		var dist: float = Vector2(x - lago.x, z - lago.y).length()
		k = maxf(k, 1.0 - smoothstep(lago.z * 0.7, lago.z * 1.2, dist))
	return k


func _calcola_altezze() -> void:
	_rumore = FastNoiseLite.new()
	_rumore.seed = seme
	_rumore.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_rumore.frequency = 0.035
	_rumore_fine = FastNoiseLite.new()
	_rumore_fine.seed = seme + 1
	_rumore_fine.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_rumore_fine.frequency = 0.16
	var lato: int = CELLE + 1
	var meta: float = CELLE * CELLA * 0.5
	_altezze.resize(lato * lato)
	for j: int in lato:
		for i: int in lato:
			var x: float = i * CELLA - meta
			var z: float = j * CELLA - meta
			_altezze[j * lato + i] = _altezza_teorica(x, z)


func _altezza_teorica(x: float, z: float) -> float:
	# Dossi dolci nella valle.
	var h: float = _rumore.get_noise_2d(x, z) * 1.1 + _rumore_fine.get_noise_2d(x, z) * 0.18
	# Il campo di partenza è piatto.
	h = lerpf(0.0, h, smoothstep(raggio_campo * 0.5, raggio_campo * 1.6, Vector2(x, z).length()))
	# Dove sorgono le case dell'accampamento il suolo è piano.
	for piazzola: Rect2 in _piazzole:
		var fuori_piazzola: float = Vector2(maxf(absf(x - piazzola.get_center().x) - piazzola.size.x * 0.5, 0.0), maxf(absf(z - piazzola.get_center().y) - piazzola.size.y * 0.5, 0.0)).length()
		h = lerpf(0.0, h, smoothstep(0.0, 4.0, fuori_piazzola))
	# Conca del lago.
	h = lerpf(h, -1.6, _profondita_lago(x, z))
	# Fuori dalla valle il terreno sale e diventa montagna.
	var fuori: float = smoothstep(-2.0, 26.0, distanza_dal_bordo(x, z))
	h += fuori * fuori * 16.0 + fuori * _rumore_fine.get_noise_2d(x * 0.4, z * 0.4) * 3.5
	return h


func _crea_terreno() -> void:
	# Un vertice per incrocio della griglia, con la normale ricavata dalla pendenza: il suolo risulta liscio.
	var lato: int = CELLE + 1
	var meta: float = CELLE * CELLA * 0.5
	var vertici: PackedVector3Array = PackedVector3Array()
	var normali: PackedVector3Array = PackedVector3Array()
	var colori: PackedColorArray = PackedColorArray()
	var indici: PackedInt32Array = PackedInt32Array()
	vertici.resize(lato * lato)
	normali.resize(lato * lato)
	colori.resize(lato * lato)
	for j: int in lato:
		for i: int in lato:
			var x: float = i * CELLA - meta
			var z: float = j * CELLA - meta
			var h: float = _altezze[j * lato + i]
			var sinistra: float = _altezze[j * lato + maxi(i - 1, 0)]
			var destra: float = _altezze[j * lato + mini(i + 1, CELLE)]
			var sopra: float = _altezze[maxi(j - 1, 0) * lato + i]
			var sotto: float = _altezze[mini(j + 1, CELLE) * lato + i]
			var normale: Vector3 = Vector3(sinistra - destra, 2.0 * CELLA, sopra - sotto).normalized()
			vertici[j * lato + i] = Vector3(x, h, z)
			normali[j * lato + i] = normale
			colori[j * lato + i] = _maschere_suolo(Vector3(x, h, z), normale)
	for j: int in CELLE:
		for i: int in CELLE:
			var a: int = j * lato + i
			indici.append_array([a, a + 1, a + lato, a + 1, a + lato + 1, a + lato])
	var dati: Array = []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = vertici
	dati[Mesh.ARRAY_NORMAL] = normali
	dati[Mesh.ARRAY_COLOR] = colori
	dati[Mesh.ARRAY_INDEX] = indici
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	var materiale: ShaderMaterial = ShaderMaterial.new()
	materiale.shader = SHADER_TERRENO
	materiale.set_shader_parameter(&"neve_pulita", load(TEXTURE_TERRENO + "neve_compatta.jpg"))
	materiale.set_shader_parameter(&"neve_sporca", load(TEXTURE_TERRENO + "neve_rada.jpg"))
	materiale.set_shader_parameter(&"roccia_foto", load(TEXTURE_TERRENO + "roccia_parete.jpg"))
	materiale.set_shader_parameter(&"sentieri", _mappa_sentieri())
	materiale.set_shader_parameter(&"lato_terreno", CELLE * CELLA)
	mesh.surface_set_material(0, materiale)
	var suolo: MeshInstance3D = MeshInstance3D.new()
	suolo.name = "Suolo"
	suolo.mesh = mesh
	# Il suolo riceve le ombre ma non serve che ne faccia: così il sole costa meno.
	suolo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(suolo)


## Maschera in scala di grigi dei sentieri e dello spiazzo del campo, su tutto il terreno.
## Si calcolano solo i texel vicini ai tratti: pochi millisecondi anche sul telefono.
func _mappa_sentieri() -> ImageTexture:
	var lato: int = LATO_MAPPA_SENTIERI
	var meta: float = CELLE * CELLA * 0.5
	var passo: float = CELLE * CELLA / lato
	var valori: PackedByteArray = PackedByteArray()
	valori.resize(lato * lato)
	for sentiero: PackedVector2Array in _sentieri():
		for k: int in sentiero.size() - 1:
			var a: Vector2 = sentiero[k]
			var b: Vector2 = sentiero[k + 1]
			var minimo: Vector2i = Vector2i(((a.min(b) - Vector2(3.0, 3.0) + Vector2(meta, meta)) / passo).floor())
			var massimo: Vector2i = Vector2i(((a.max(b) + Vector2(3.0, 3.0) + Vector2(meta, meta)) / passo).ceil())
			for j: int in range(maxi(minimo.y, 0), mini(massimo.y, lato)):
				for i: int in range(maxi(minimo.x, 0), mini(massimo.x, lato)):
					var punto: Vector2 = Vector2((i + 0.5) * passo - meta, (j + 0.5) * passo - meta)
					var vicino: Vector2 = Geometry2D.get_closest_point_to_segment(punto, a, b)
					var valore: int = roundi(255.0 * (1.0 - smoothstep(0.4, 1.7, punto.distance_to(vicino))))
					valori[j * lato + i] = maxi(valori[j * lato + i], valore)
	var centro: Vector2 = Vector2(SPIAZZO.x, SPIAZZO.y)
	for j: int in (lato if con_accampamento else 0):
		for i: int in lato:
			var punto: Vector2 = Vector2((i + 0.5) * passo - meta, (j + 0.5) * passo - meta)
			var distanza: float = punto.distance_to(centro)
			if distanza < SPIAZZO.z:
				var valore: int = roundi(150.0 * (1.0 - smoothstep(SPIAZZO.z * 0.4, SPIAZZO.z, distanza)))
				valori[j * lato + i] = maxi(valori[j * lato + i], valore)
	var immagine: Image = Image.create_from_data(lato, lato, false, Image.FORMAT_L8, valori)
	return ImageTexture.create_from_image(immagine)


## Maschere per lo shader del terreno: R = roccia (pareti ripide), G = riva bagnata, B = macchie di neve.
func _maschere_suolo(punto: Vector3, normale: Vector3) -> Color:
	var roccia: float = smoothstep(0.90, 0.72, normale.y)
	var bagnato: float = smoothstep(LIVELLO_ACQUA + 0.75, LIVELLO_ACQUA + 0.05, punto.y)
	var macchia: float = _rumore_fine.get_noise_2d(punto.x * 0.5 + 40.0, punto.z * 0.5) * 0.5 + 0.5
	return Color(roccia, bagnato, macchia)


# ---------------------------------------------------------------- lago

## Bordi dello schermo appena più scuri e freddi: raccolgono lo sguardo sul personaggio e danno un'aria
## più cupa. Un solo rettangolo con una sfumatura (una chiamata di disegno), sotto l'interfaccia.
func _crea_vignettatura() -> void:
	var livello: CanvasLayer = CanvasLayer.new()
	livello.name = "Vignettatura"
	livello.layer = 1
	var sfumatura: Gradient = Gradient.new()
	sfumatura.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	sfumatura.colors = PackedColorArray([Color(0.04, 0.06, 0.12, 0.0), Color(0.04, 0.06, 0.12, 0.0), Color(0.04, 0.06, 0.12, 0.62)])
	var trama: GradientTexture2D = GradientTexture2D.new()
	trama.gradient = sfumatura
	trama.fill = GradientTexture2D.FILL_RADIAL
	trama.fill_from = Vector2(0.5, 0.5)
	trama.fill_to = Vector2(1.0, 1.0)
	trama.width = 128
	trama.height = 128
	var rettangolo: TextureRect = TextureRect.new()
	rettangolo.texture = trama
	rettangolo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rettangolo.stretch_mode = TextureRect.STRETCH_SCALE
	rettangolo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rettangolo.set_anchors_preset(Control.PRESET_FULL_RECT)
	livello.add_child(rettangolo)
	add_child(livello)


func _crea_lago() -> void:
	var area: Rect2 = Rect2(laghi[0].x, laghi[0].y, 0.0, 0.0)
	for lago: Vector3 in laghi:
		area = area.expand(Vector2(lago.x - lago.z * 1.3, lago.y - lago.z * 1.3))
		area = area.expand(Vector2(lago.x + lago.z * 1.3, lago.y + lago.z * 1.3))
		# Muro invisibile: non si cammina nell'acqua.
		_aggiungi_ostacolo(Vector3(lago.x, LIVELLO_ACQUA, lago.y), lago.z * 0.96)
	var piano: PlaneMesh = PlaneMesh.new()
	piano.size = area.size
	var materiale: ShaderMaterial = ShaderMaterial.new()
	materiale.shader = SHADER_LAGO
	materiale.set_shader_parameter(&"laghi", laghi)
	piano.material = materiale
	var acqua: MeshInstance3D = MeshInstance3D.new()
	acqua.name = "Lago"
	acqua.mesh = piano
	acqua.position = Vector3(area.get_center().x, LIVELLO_ACQUA, area.get_center().y)
	acqua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(acqua)


# ---------------------------------------------------------------- oggetti

## Ostacolo rotondo per chi costruisce pezzi della valle da fuori (es. Accampamento).
func aggiungi_ostacolo(posizione: Vector3, raggio: float) -> void:
	_aggiungi_ostacolo(posizione, raggio)


## Ostacolo a scatola (muri, steccati): `posa` è il centro, `dimensioni` i lati.
func aggiungi_muro(posa: Transform3D, dimensioni: Vector3) -> void:
	var forma: BoxShape3D = BoxShape3D.new()
	forma.size = dimensioni
	var collisione: CollisionShape3D = CollisionShape3D.new()
	collisione.shape = forma
	collisione.transform = posa.orthonormalized()
	_ostacoli.add_child(collisione)


func _aggiungi_ostacolo(posizione: Vector3, raggio: float) -> void:
	var forma: CylinderShape3D = CylinderShape3D.new()
	forma.radius = raggio
	forma.height = 8.0
	var collisione: CollisionShape3D = CollisionShape3D.new()
	collisione.shape = forma
	collisione.position = posizione
	_ostacoli.add_child(collisione)


## Mesh di un modello con i materiali "con la neve sopra" al posto di quelli del pacchetto.
## `tinta` colora tronchi, roccia e legno; `tinta_foglie` le parti ritagliate (fronde, ciuffi).
## Come _mesh_innevata, per chi mette oggetti nella valle da fuori (es. NodoRaccolta): stessa cache,
## quindi lo stesso modello con la stessa neve è una mesh sola anche per gli alberi sparsi.
func mesh_innevata(percorso: String, quantita: float, tinta: Color = Color.WHITE, brina: float = 0.0, tinta_foglie: Color = Color.WHITE) -> Mesh:
	return _mesh_innevata(percorso, quantita, tinta, brina, tinta_foglie)


func _mesh_innevata(percorso: String, quantita: float, tinta: Color = Color.WHITE, brina: float = 0.0, tinta_foglie: Color = Color.WHITE) -> Mesh:
	var chiave: String = "%s|%.2f|%s|%.2f|%s" % [percorso, quantita, tinta, brina, tinta_foglie]
	if _mesh_innevate.has(chiave):
		return _mesh_innevate[chiave]
	var scena: Node = (load(MODELLI + percorso) as PackedScene).instantiate()
	var parti: Array[Node] = scena.find_children("*", "MeshInstance3D", true, false)
	var mesh: Mesh = ((parti[0] as MeshInstance3D).mesh.duplicate() as Mesh) if not parti.is_empty() else null
	scena.free()
	if mesh != null:
		for superficie: int in mesh.get_surface_count():
			mesh.surface_set_material(superficie, _materiale_neve(mesh.surface_get_material(superficie) as BaseMaterial3D, quantita, tinta, brina, tinta_foglie))
	_mesh_innevate[chiave] = mesh
	return mesh


func _materiale_neve(originale: BaseMaterial3D, quantita: float, tinta: Color, brina: float, tinta_foglie: Color) -> Material:
	if originale != null and originale.resource_name.contains("WindowGlass"):
		# Vetri di porte e finestre: luce calda di casa, senza luci vere (non costano niente).
		return _vetro_caldo()
	var foglie: bool = originale != null and originale.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and originale.resource_name.contains("Lea")
	# L'erba secca ondeggia al vento come le fronde.
	var erba: bool = not foglie and originale != null and originale.resource_name == "Grass"
	var texture: Texture2D = originale.albedo_texture if originale != null else null
	var chiave: String = "%s|%.2f|%s|%.2f|%s" % [texture.get_rid() if texture != null else RID(), quantita, tinta_foglie if foglie else tinta, brina, "foglie" if foglie else ("erba" if erba else "")]
	if _materiali_neve.has(chiave):
		return _materiali_neve[chiave]
	var materiale: ShaderMaterial = ShaderMaterial.new()
	materiale.shader = SHADER_FOGLIE if foglie else (SHADER_ERBA if erba else SHADER_NEVE)
	materiale.set_shader_parameter(&"atlante", texture)
	materiale.set_shader_parameter(&"quantita_neve", quantita)
	materiale.set_shader_parameter(&"tinta", tinta_foglie if foglie else tinta)
	materiale.set_shader_parameter(&"brina", brina)
	_materiali_neve[chiave] = materiale
	return materiale


func _vetro_caldo() -> StandardMaterial3D:
	if not _materiali_neve.has(&"vetro"):
		var vetro: StandardMaterial3D = StandardMaterial3D.new()
		vetro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		vetro.albedo_color = Color(1.0, 0.62, 0.28)
		_materiali_neve[&"vetro"] = vetro
	return _materiali_neve[&"vetro"]


## Disegna tante copie dello stesso modello in pochi colpi (leggero per il telefono).
## Le copie sono divise in riquadri di terreno: quelli fuori dall'inquadratura o persi nella foschia non costano niente.
func _crea_gruppo(nome: String, mesh: Mesh, posizioni: Array[Transform3D], ombre: bool = true) -> void:
	if posizioni.is_empty() or mesh == null:
		return
	var riquadri: Dictionary = {}
	for posa: Transform3D in posizioni:
		var riquadro: Vector2i = Vector2i(floori(posa.origin.x / LATO_GRUPPO), floori(posa.origin.z / LATO_GRUPPO))
		if not riquadri.has(riquadro):
			riquadri[riquadro] = [] as Array[Transform3D]
		(riquadri[riquadro] as Array[Transform3D]).append(posa)
	for riquadro: Vector2i in riquadri:
		var pose: Array[Transform3D] = riquadri[riquadro]
		var centro: Vector3 = Vector3((riquadro.x + 0.5) * LATO_GRUPPO, 0.0, (riquadro.y + 0.5) * LATO_GRUPPO)
		centro.y = altezza_in(centro)
		var multi: MultiMesh = MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = mesh
		multi.instance_count = pose.size()
		for i: int in pose.size():
			multi.set_instance_transform(i, Transform3D(pose[i].basis, pose[i].origin - centro))
		var nodo: MultiMeshInstance3D = MultiMeshInstance3D.new()
		nodo.name = "%s_%d_%d" % [nome, riquadro.x, riquadro.y]
		nodo.multimesh = multi
		nodo.position = centro
		nodo.visibility_range_end = VISTA_MASSIMA + LATO_GRUPPO
		if not ombre:
			nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(nodo)


func _posa(x: float, z: float, scala: Vector3, giro: float, affonda: float = 0.0) -> Transform3D:
	var base: Basis = Basis(Vector3.UP, giro).scaled(scala)
	return Transform3D(base, Vector3(x, altezza_in(Vector3(x, 0.0, z)) - affonda, z))


func _su_piazzola(punto: Vector2, margine: float) -> bool:
	for piazzola: Rect2 in _piazzole:
		if piazzola.grow(margine).has_point(punto):
			return true
	return false


func _troppo_vicino(punto: Vector2, altri: Array[Vector2], distanza: float) -> bool:
	for altro: Vector2 in altri:
		if punto.distance_squared_to(altro) < distanza * distanza:
			return true
	return false


func _spargi_natura() -> void:
	# Punti da lasciare liberi: dove partono i nemici e i nodi del gruppo "punti_liberi" (contenitori, punti d'uscita...).
	var liberi: Array[Vector2] = []
	for nodo: Node in get_tree().get_nodes_in_group(&"enemies") + get_tree().get_nodes_in_group(&"punti_liberi"):
		if nodo is Node3D:
			liberi.append(Vector2((nodo as Node3D).global_position.x, (nodo as Node3D).global_position.z))
	var limite: float = CELLE * CELLA * 0.5 - 4.0
	var occupati: Array[Vector2] = []

	# --- Alberi: boschetti di abeti e alberi spogli nella valle, abetaia sui pendii attorno.
	# Alberi piccoli, come in Frostborn: 3-5,5 m, dalla telecamera dall'alto si vedono interi e non coprono il giocatore.
	# Gli abeti sono varianti del nostro abete a fronde (tools/abete/varianti_abete.py). I primi della lista sono i
	# più leggeri: sui pendii lontani si usano solo quelli.
	# Ancore: alberi e massi nella valle. Attorno ci finiscono sassi ed erba (gruppetti composti, come
	# in natura) invece di puntini sparsi a caso sulla neve.
	var ancore: Array[Vector3] = []
	var alberi: Array[Mesh] = []
	for nome: String in ABETI:
		alberi.append(_mesh_innevata("natura/%s.gltf" % nome, 0.4, CORTECCIA_ABETE, 0.42, TINTA_ABETE))
	var primo_spoglio: int = alberi.size()
	for nome: String in SPOGLI:
		alberi.append(_mesh_innevata("natura/%s.gltf" % nome, 0.62, CORTECCIA_SPOGLI, 0.25))
	var pose_alberi: Array = []
	for i: int in alberi.size():
		pose_alberi.append([] as Array[Transform3D])
	for tentativo: int in 5200:
		var x: float = _casuale.randf_range(-limite, limite)
		var z: float = _casuale.randf_range(-limite, limite)
		var bordo: float = distanza_dal_bordo(x, z)
		var punto: Vector2 = Vector2(x, z)
		if bordo > 30.0 or punto.length() < raggio_campo + 2.5 or _su_piazzola(punto, 1.5):
			continue
		if altezza_in(Vector3(x, 0.0, z)) < LIVELLO_ACQUA + 0.5:
			continue
		var dentro: bool = bordo < -2.0
		var boschetto: float = _rumore.get_noise_2d(x * 1.6 + 200.0, z * 1.6)
		var probabilita: float = clampf(boschetto * 1.3 - 0.12, 0.0, 0.6) if dentro else 0.8
		if _casuale.randf() > probabilita:
			continue
		if _troppo_vicino(punto, occupati, 4.2 if dentro else 3.6) or _troppo_vicino(punto, liberi, 4.5):
			continue
		occupati.append(punto)
		if dentro:
			ancore.append(Vector3(x, z, 0.8))
		var tipo: int
		if not dentro and bordo > 8.0:
			tipo = _casuale.randi() % 2
		elif _casuale.randf() < (0.4 if dentro else 0.15):
			tipo = primo_spoglio + _casuale.randi() % 5
		else:
			tipo = _casuale.randi() % primo_spoglio
		var scala: float = _casuale.randf_range(0.85, 1.2) * (1.0 if dentro else _casuale.randf_range(1.0, 1.3))
		if tipo >= primo_spoglio:
			# Gli alberi spogli hanno altezze diverse (anche quello spezzato): riportati tutti all'altezza degli abeti.
			scala *= ALTEZZA_SPOGLI / alberi[tipo].get_aabb().size.y
		(pose_alberi[tipo] as Array[Transform3D]).append(_posa(x, z, Vector3(scala, scala * _casuale.randf_range(0.95, 1.2), scala), _casuale.randf() * TAU, 0.15))
		if bordo < 3.0:
			_aggiungi_ostacolo(Vector3(x, altezza_in(Vector3(x, 0.0, z)), z), 0.45 * scala)
	var quanti_alberi: int = 0
	for tipo: int in alberi.size():
		quanti_alberi += (pose_alberi[tipo] as Array[Transform3D]).size()
		_crea_gruppo("Alberi%d" % tipo, alberi[tipo], pose_alberi[tipo])

	# --- Rocce: massi nella valle, grandi speroni sui pendii.
	var rocce: Array[Mesh] = []
	for nome: String in MASSI:
		rocce.append(_mesh_innevata("natura/%s.gltf" % nome, 0.2, TINTA_PIETRA))
	var pose_rocce: Array = [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	for tentativo: int in 320:
		var x: float = _casuale.randf_range(-limite, limite)
		var z: float = _casuale.randf_range(-limite, limite)
		var bordo: float = distanza_dal_bordo(x, z)
		var punto: Vector2 = Vector2(x, z)
		if bordo > 26.0 or punto.length() < raggio_campo + 2.5 or _su_piazzola(punto, 2.0) or _casuale.randf() > (0.28 if bordo < -3.0 else 0.8):
			continue
		var scala: float = _casuale.randf_range(0.45, 1.3) if bordo < 2.0 else _casuale.randf_range(1.6, 3.4)
		if _troppo_vicino(punto, occupati, 2.2 + scala * 1.6) or _troppo_vicino(punto, liberi, 4.5):
			continue
		occupati.append(punto)
		if bordo < 2.0:
			ancore.append(Vector3(x, z, scala * 1.3))
		(pose_rocce[_casuale.randi() % 3] as Array[Transform3D]).append(_posa(x, z, Vector3(scala, scala * _casuale.randf_range(0.9, 1.5), scala), _casuale.randf() * TAU, 0.25 * scala))
		if bordo < 3.0 and altezza_in(Vector3(x, 0.0, z)) > LIVELLO_ACQUA:
			_aggiungi_ostacolo(Vector3(x, altezza_in(Vector3(x, 0.0, z)), z), 1.25 * scala)
	for tipo: int in 3:
		_crea_gruppo("Rocce%d" % tipo, rocce[tipo], pose_rocce[tipo])

	# --- Piccole cose che rompono il bianco: ciuffi d'erba secca e sassi. Non bloccano il passo.
	var minuzie: Array = [
		["natura/erba_alta.gltf", 260, 0.65, 1.05, Color(0.84, 0.75, 0.54), 0.03],
		["natura/erba_bassa.gltf", 260, 0.65, 1.05, Color(0.8, 0.73, 0.56), 0.03],
		["natura/erba_rada.gltf", 200, 0.65, 1.0, Color(0.78, 0.71, 0.52), 0.03],
		["natura/sasso_1.gltf", 45, 0.6, 1.3, TINTA_PIETRA, 0.15],
		["natura/sasso_2.gltf", 45, 0.6, 1.3, TINTA_PIETRA, 0.15],
		["natura/sasso_3.gltf", 45, 0.6, 1.3, TINTA_PIETRA, 0.15],
		["natura/sasso_4.gltf", 45, 0.6, 1.3, TINTA_PIETRA, 0.15],
		# Cespugli bassi coperti di neve: rompono le distese bianche senza bloccare il passo.
		# Stesso modello in due taglie (cespuglio_3, 1,8 m a scala 1): i piccoli sono i più numerosi.
		["natura/cespuglio_3.gltf", 35, 0.5, 0.7, TINTA_CESPUGLIO, 0.3],
		["natura/cespuglio_3.gltf", 35, 0.7, 0.95, TINTA_CESPUGLIO, 0.3],
	]
	for dati: Array in minuzie:
		var mesh: Mesh = _mesh_innevata(dati[0], dati[5], dati[4], 0.0, dati[4])
		var pose: Array[Transform3D] = []
		for tentativo: int in int(dati[1]):
			var x: float = _casuale.randf_range(-meta_valle.x - 4.0, meta_valle.x + 4.0)
			var z: float = _casuale.randf_range(-meta_valle.y - 4.0, meta_valle.y + 4.0)
			if (con_accampamento and Vector2(x, z).distance_to(FUOCO) < 2.5) or _su_piazzola(Vector2(x, z), -1.0) or altezza_in(Vector3(x, 0.0, z)) < LIVELLO_ACQUA + 0.35:
				continue
			# L'erba cresce a macchie, dove la neve è più rada.
			if String(dati[0]).contains("erba_") and _rumore_fine.get_noise_2d(x * 0.5 + 40.0, z * 0.5) < 0.0:
				continue
			# I cespugli restano fuori dal campo, dove si cammina di più.
			if String(dati[0]).contains("cespuglio") and Vector2(x, z).length() < raggio_campo + 1.5:
				continue
			var scala: float = _casuale.randf_range(dati[2], dati[3])
			pose.append(_posa(x, z, Vector3.ONE * scala, _casuale.randf() * TAU, 0.03))
		_attorno_alle_ancore(dati, ancore, pose)
		_crea_gruppo(String(dati[0]).get_file().get_basename(), mesh, pose, false)
	print("[gioco] natura: %d alberi" % quanti_alberi)


## Aggiunge alle pose di una minuzia qualche copia ai piedi di alberi e massi: sassi (più grandi vicino
## alla roccia) ed erba secca; i cespugli solo ogni tanto. Stessa mesh e stesso gruppo: nessuna chiamata di disegno in più.
func _attorno_alle_ancore(dati: Array, ancore: Array[Vector3], pose: Array[Transform3D]) -> void:
	var nome: String = String(dati[0])
	var probabilita: float = 0.35 if nome.contains("sasso_") else (0.45 if nome.contains("erba_") else 0.08)
	for ancora: Vector3 in ancore:
		if _casuale.randf() > probabilita:
			continue
		var angolo: float = _casuale.randf() * TAU
		var distanza: float = ancora.z * 0.6 + _casuale.randf_range(0.3, 1.2)
		var x: float = ancora.x + cos(angolo) * distanza
		var z: float = ancora.y + sin(angolo) * distanza
		var punto: Vector2 = Vector2(x, z)
		if punto.length() < raggio_campo + 1.5 or _su_piazzola(punto, -1.0) or altezza_in(Vector3(x, 0.0, z)) < LIVELLO_ACQUA + 0.35:
			continue
		var scala: float = _casuale.randf_range(dati[2], dati[3])
		if nome.contains("sasso_"):
			scala *= clampf(ancora.z * 0.8, 0.8, 1.8)
		pose.append(_posa(x, z, Vector3.ONE * scala, _casuale.randf() * TAU, 0.03))


## I sentieri della zona: quelli indicati nella scena, altrimenti (con l'accampamento) quelli della valle.
func _sentieri() -> Array[PackedVector2Array]:
	if not sentieri.is_empty() or not con_accampamento:
		return sentieri
	var predefiniti: Array[PackedVector2Array] = []
	for tratto: Array in SENTIERI:
		predefiniti.append(PackedVector2Array(tratto))
	return predefiniti


func _crea_accampamento() -> void:
	# Case, steccati e oggetti attorno al fuoco: tutti in una mesh sola (vedi Accampamento).
	Accampamento.new(self).costruisci(self)
	# Fiamme e una luce calda che trema sopra il braciere.
	var fuoco: Vector2 = FUOCO
	var suolo: float = altezza_in(Vector3(fuoco.x, 0.0, fuoco.y))
	var fiamme: CPUParticles3D = Effetti.fiamme()
	fiamme.position = Vector3(fuoco.x, suolo + 0.3, fuoco.y)
	add_child(fiamme)
	_luce_fuoco = OmniLight3D.new()
	_luce_fuoco.light_color = Color(1.0, 0.56, 0.22)
	_luce_fuoco.omni_range = 9.0
	_luce_fuoco.omni_attenuation = 1.4
	_luce_fuoco.position = Vector3(fuoco.x, suolo + 1.3, fuoco.y)
	add_child(_luce_fuoco)

