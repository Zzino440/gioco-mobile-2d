extends SceneTree
## Crea le animazioni del personaggio che nei pacchetti Quaternius non ci sono (colpo di piccone, attacchi a due
## mani, tiro con l'arco, bendarsi, mangiare, bere) e le salva in `assets/models/personaggi/animazioni_nostre.res`.
## Sono fatte da noi sullo stesso scheletro dei personaggi (65 ossa, vedi tools/crea_personaggi.gd), quindi
## valgono per giocatore e nemici. `animazioni.res` (quelle dei pacchetti) non viene toccato.
##
## Uso, dalla cartella del progetto:  godot --headless -s tools/crea_animazioni_nostre.gd
##
## Ogni animazione è descritta in `tools/animazioni_nostre/pose.gd` con poche pose chiave: dove stanno bacino e
## piedi, come gira il busto, dove sono le mani o l'attrezzo. Qui le pose diventano rotazioni delle ossa: gambe
## e braccia si piegano da sole per arrivare al punto chiesto (cinematica inversa a due ossa), la seconda mano
## segue il manico. Tutto in metri e gradi, nello spazio del modello: +Z davanti, +X la sinistra del
## personaggio, +Y in alto. Il risultato è lo stesso a ogni lancio.

const Pose: GDScript = preload("res://tools/animazioni_nostre/pose.gd")
const MODELLO: String = "res://assets/models/personaggi/guerriero.scn"
const USCITA: String = "res://assets/models/personaggi/animazioni_nostre.res"
const FOTOGRAMMI_AL_SECONDO: float = 30.0
## Dove sta il centro della presa rispetto all'osso della mano (come le armi montate nei personaggi).
const CENTRO_PRESA: Vector3 = Vector3(0.0, 0.09, 0.03)
const DITA: PackedStringArray = ["index", "middle", "ring", "pinky"]

## Valori di partenza di ogni canale: una posa chiave indica solo quello che cambia.
const BASE: Dictionary = {
	"bacino": Vector3(0, -0.02, 0), "bacino_rot": Vector3.ZERO, "busto": Vector3.ZERO, "testa": Vector3.ZERO,
	"ps_pos": Vector3(0.05, 0, 0), "ps_giro": 8.0, "ps_tallone": 0.0,
	"pd_pos": Vector3(-0.05, 0, 0), "pd_giro": -8.0, "pd_tallone": 0.0,
	"s_pos": Vector3(0.27, 0.93, 0.03), "s_dita": Vector3(0.05, -1, 0.12), "s_palmo": Vector3(-1, 0, 0),
	"s_asse": Vector3(0, 1, 0), "s_giro": 0.0, "s_gomito": Vector3(0.5, -0.5, -0.7), "s_chiusa": 18.0, "s_segue": 0.3,
	"d_pos": Vector3(-0.27, 0.93, 0.03), "d_dita": Vector3(-0.05, -1, 0.12), "d_palmo": Vector3(1, 0, 0),
	"d_asse": Vector3(0, 1, 0), "d_giro": 0.0, "d_gomito": Vector3(-0.5, -0.5, -0.7), "d_chiusa": 18.0, "d_segue": 0.3,
}
## Canali che sono direzioni: si interpolano girando, non in linea retta.
const DIREZIONI: PackedStringArray = ["s_dita", "s_palmo", "s_asse", "s_gomito", "d_dita", "d_palmo", "d_asse", "d_gomito"]
## Canali che sono punti nello spazio: passano per le pose con una curva morbida.
const PUNTI: PackedStringArray = ["bacino", "ps_pos", "pd_pos", "s_pos", "d_pos"]

var _scheletro: Skeleton3D
var _riposo_locale: Dictionary = {}
var _riposo: Dictionary = {}
var _genitore: Dictionary = {}
var _ossa: PackedStringArray = []


func _init() -> void:
	var scena: Node = (load(MODELLO) as PackedScene).instantiate()
	_scheletro = scena.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for i: int in _scheletro.get_bone_count():
		var nome: String = _scheletro.get_bone_name(i)
		_riposo_locale[nome] = _scheletro.get_bone_rest(i)
		_riposo[nome] = _scheletro.get_bone_global_rest(i)
		var padre: int = _scheletro.get_bone_parent(i)
		_genitore[nome] = _scheletro.get_bone_name(padre) if padre >= 0 else ""
		if not nome.contains("leaf") and nome != "root":
			_ossa.append(nome)
	var libreria: AnimationLibrary = AnimationLibrary.new()
	var descrizioni: Dictionary = Pose.tutte()
	for nome: String in descrizioni:
		libreria.add_animation(nome, _crea(descrizioni[nome] as Dictionary))
	ResourceSaver.save(libreria, USCITA, ResourceSaver.FLAG_COMPRESS)
	print("Animazioni nostre salvate: %d (%s)" % [libreria.get_animation_list().size(), ", ".join(libreria.get_animation_list())])
	scena.free()
	quit()


# ---------------------------------------------------------------- dalla descrizione all'animazione

func _crea(descrizione: Dictionary) -> Animation:
	var durata: float = float(descrizione["durata"])
	var ciclo: bool = bool(descrizione.get("ciclo", false))
	var canali: Dictionary = _canali(descrizione["chiavi"] as Array, durata, ciclo)
	var animazione: Animation = Animation.new()
	animazione.length = durata
	animazione.loop_mode = Animation.LOOP_LINEAR if ciclo else Animation.LOOP_NONE
	var tracce: Dictionary = {}
	for osso: String in _ossa:
		var traccia: int = animazione.add_track(Animation.TYPE_ROTATION_3D)
		animazione.track_set_path(traccia, NodePath("Scheletro:" + osso))
		tracce[osso] = traccia
	var traccia_bacino: int = animazione.add_track(Animation.TYPE_POSITION_3D)
	animazione.track_set_path(traccia_bacino, NodePath("Scheletro:pelvis"))
	var passi: int = int(round(durata * FOTOGRAMMI_AL_SECONDO))
	for passo: int in passi + 1:
		var tempo: float = durata * float(passo) / float(passi)
		var valori: Dictionary = {}
		for canale: String in BASE:
			valori[canale] = _valore(canale, canali[canale] as Array, tempo, durata, ciclo)
		var globali: Dictionary = _posa(valori, descrizione)
		for osso: String in _ossa:
			var locale: Transform3D = (globali[_genitore[osso]] as Transform3D).affine_inverse() * (globali[osso] as Transform3D)
			animazione.rotation_track_insert_key(tracce[osso], tempo, locale.basis.orthonormalized().get_rotation_quaternion())
			if osso == "pelvis":
				animazione.position_track_insert_key(traccia_bacino, tempo, locale.origin)
	return animazione


## Per ogni canale, l'elenco ordinato delle pose che lo nominano: [tempo, valore, curva].
func _canali(chiavi: Array, durata: float, _ciclo: bool) -> Dictionary:
	var canali: Dictionary = {}
	for canale: String in BASE:
		canali[canale] = []
	for chiave: Dictionary in chiavi:
		for canale: String in chiave:
			if canale == "t" or canale == "curva":
				continue
			if not BASE.has(canale):
				push_error("Canale sconosciuto: %s" % canale)
				continue
			(canali[canale] as Array).append([float(chiave["t"]), chiave[canale], String(chiave.get("curva", "liscia"))])
	for canale: String in BASE:
		var elenco: Array = canali[canale]
		if elenco.is_empty():
			elenco.append([0.0, BASE[canale], "liscia"])
		if elenco[0][0] > 0.0:
			elenco.push_front([0.0, elenco[0][1], "liscia"])
		if elenco[-1][0] < durata:
			elenco.append([durata, elenco[-1][1], "liscia"])
	return canali


func _valore(canale: String, elenco: Array, tempo: float, _durata: float, _ciclo: bool) -> Variant:
	var i: int = 0
	while i < elenco.size() - 2 and tempo > float(elenco[i + 1][0]):
		i += 1
	var da: Array = elenco[i]
	var a: Array = elenco[i + 1]
	var tratto: float = float(a[0]) - float(da[0])
	var peso: float = 0.0 if tratto <= 0.0 else clampf((tempo - float(da[0])) / tratto, 0.0, 1.0)
	match String(a[2]):
		"accelera": peso = peso * peso
		"frena": peso = 1.0 - (1.0 - peso) * (1.0 - peso)
		"lineare": pass
		_: peso = peso * peso * (3.0 - 2.0 * peso)
	if da[1] is float or da[1] is int:
		return lerpf(float(da[1]), float(a[1]), peso)
	var v0: Vector3 = da[1]
	var v1: Vector3 = a[1]
	if DIREZIONI.has(canale):
		if v0.normalized().dot(v1.normalized()) > 0.9999:
			return v1.normalized()
		return v0.normalized().slerp(v1.normalized(), peso)
	if PUNTI.has(canale) and elenco.size() > 2:
		var prima: Vector3 = elenco[maxi(i - 1, 0)][1]
		var dopo: Vector3 = elenco[mini(i + 2, elenco.size() - 1)][1]
		return v0.cubic_interpolate(v1, prima, dopo, peso)
	return v0.lerp(v1, peso)


# ---------------------------------------------------------------- dalla posa alle ossa

func _gradi(v: Vector3) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(v.x), deg_to_rad(v.y), deg_to_rad(v.z)))


## Mette un osso nello spazio del modello con la rotazione data: la posizione viene dal genitore.
func _metti(globali: Dictionary, osso: String, base: Basis) -> void:
	var padre: Transform3D = globali[_genitore[osso]]
	globali[osso] = Transform3D(base, padre * (_riposo_locale[osso] as Transform3D).origin)


## Mette un osso con la sua rotazione di riposo rispetto al genitore, più una piega attorno al suo asse X.
func _segui(globali: Dictionary, osso: String, piega: float = 0.0) -> void:
	var padre: Transform3D = globali[_genitore[osso]]
	var locale: Transform3D = _riposo_locale[osso]
	globali[osso] = padre * Transform3D(locale.basis * Basis(Vector3.RIGHT, deg_to_rad(piega)), locale.origin)


func _posa(v: Dictionary, descrizione: Dictionary) -> Dictionary:
	var g: Dictionary = {"": Transform3D.IDENTITY}
	g["root"] = _riposo["root"]
	# Bacino, schiena, testa.
	var giro_bacino: Basis = _gradi(v["bacino_rot"])
	g["pelvis"] = Transform3D(giro_bacino * (_riposo["pelvis"] as Transform3D).basis, (_riposo["pelvis"] as Transform3D).origin + (v["bacino"] as Vector3))
	var busto: Vector3 = v["busto"]
	var quote: Array[float] = [0.3, 0.65, 1.0]
	var giro_petto: Basis = giro_bacino
	for i: int in 3:
		giro_petto = giro_bacino * _gradi(busto * quote[i])
		_metti(g, "spine_0%d" % (i + 1), giro_petto * (_riposo["spine_0%d" % (i + 1)] as Transform3D).basis)
	var testa: Vector3 = v["testa"]
	_metti(g, "neck_01", giro_petto * _gradi(testa * 0.4) * (_riposo["neck_01"] as Transform3D).basis)
	_metti(g, "Head", giro_petto * _gradi(testa) * (_riposo["Head"] as Transform3D).basis)
	# Braccia: prima quella che tiene l'attrezzo, poi quella che la segue sul manico.
	var modi: Dictionary = {"d": String(descrizione.get("modo_d", "libera")), "s": String(descrizione.get("modo_s", "libera"))}
	var ordine: PackedStringArray = PackedStringArray(["d", "s"]) if modi["s"] == "segue" else PackedStringArray(["s", "d"])
	var prese: Dictionary = {}
	for lato: String in ordine:
		var o: String = "_r" if lato == "d" else "_l"
		var spalla_riposo: Vector3 = (g["spine_03"] as Transform3D) * (_riposo_locale["clavicle" + o] as Transform3D).origin
		spalla_riposo += giro_petto * ((_riposo["upperarm" + o] as Transform3D).origin - (_riposo["clavicle" + o] as Transform3D).origin)
		var base_mano: Basis
		var polso: Vector3
		if modi[lato] == "libera":
			var dita: Vector3 = (v[lato + "_dita"] as Vector3).normalized()
			var palmo: Vector3 = v[lato + "_palmo"]
			palmo = (palmo - dita * palmo.dot(dita)).normalized()
			var x: Vector3 = palmo if lato == "s" else -palmo
			base_mano = Basis(x, dita, x.cross(dita))
			polso = v[lato + "_pos"]
		else:
			var asse: Vector3
			var punto: Vector3
			if modi[lato] == "segue":
				var altro: String = "s" if lato == "d" else "d"
				asse = prese[altro][1]
				punto = (prese[altro][0] as Vector3) + asse * float(v[lato + "_segue"])
			else:
				asse = (v[lato + "_asse"] as Vector3).normalized()
				punto = v[lato + "_pos"]
			prese[lato] = [punto, asse]
			# Il pugno avvolge il manico: il manico passa per il palmo (asse Z della mano, pollice verso la testa
			# dell'attrezzo) e le nocche guardano via dalla spalla; `giro` ruota il polso attorno al manico.
			var avanti: Vector3 = punto - spalla_riposo
			avanti = avanti - asse * avanti.dot(asse)
			if avanti.length() < 0.001:
				avanti = Vector3(0, 0, 1) - asse * asse.z
			# Con `lama` nella descrizione, il canale `*_dita` dice verso dove guardano le nocche, cioè la lama
			# (colpi di lato: la lama deve precedere il manico nel verso del colpo).
			if modi[lato] == "presa" and bool(descrizione.get("lama", false)):
				var lama: Vector3 = v[lato + "_dita"]
				lama = lama - asse * lama.dot(asse)
				if lama.length() > 0.001:
					avanti = lama
			avanti = avanti.normalized().rotated(asse, deg_to_rad(float(v[lato + "_giro"])))
			base_mano = Basis(avanti.cross(asse), avanti, asse)
			polso = punto - base_mano * CENTRO_PRESA
		# La spalla accompagna un poco il braccio (clavicola).
		var verso: Vector3 = (polso - spalla_riposo).normalized()
		var a_riposo: Vector3 = giro_petto * Vector3(-1.0 if lato == "d" else 1.0, 0, 0)
		var perno: Vector3 = a_riposo.cross(verso)
		var alza: Basis = Basis.IDENTITY
		if perno.length() > 0.001:
			alza = Basis(perno.normalized(), minf(a_riposo.angle_to(verso) * 0.18, 0.35))
		_metti(g, "clavicle" + o, alza * giro_petto * (_riposo["clavicle" + o] as Transform3D).basis)
		_due_ossa(g, "upperarm" + o, "lowerarm" + o, "hand" + o, polso, (v[lato + "_gomito"] as Vector3).normalized(), base_mano, giro_petto)
		# Dita: tutte piegate uguali; il pollice si chiude meno.
		var chiusa: float = float(v[lato + "_chiusa"])
		for dito: String in DITA:
			for n: int in [1, 2, 3]:
				_segui(g, "%s_0%d%s" % [dito, n, o], chiusa * (0.85 if n == 1 else 1.0))
		for n: int in [1, 2, 3]:
			_segui(g, "thumb_0%d%s" % [n, o], chiusa * (0.15 if n == 1 else 0.45))
	# Gambe: i piedi stanno dove dice la posa, le ginocchia si piegano da sole.
	for lato: String in ["s", "d"]:
		var o: String = "_r" if lato == "d" else "_l"
		var giro_piede: Basis = Basis(Vector3.UP, deg_to_rad(float(v["p%s_giro" % lato]))) * Basis(Vector3.RIGHT, deg_to_rad(float(v["p%s_tallone" % lato])))
		var riposo_piede: Transform3D = _riposo["foot" + o]
		var punta: Vector3 = (_riposo["ball" + o] as Transform3D).origin
		# Il tallone si alza girando attorno alla punta del piede.
		var caviglia: Vector3 = punta + (v["p%s_pos" % lato] as Vector3) + giro_piede * (riposo_piede.origin - punta)
		var ginocchio: Vector3 = (giro_bacino * Basis(Vector3.UP, deg_to_rad(float(v["p%s_giro" % lato]) * 0.6))) * Vector3(0, 0.15, 1)
		_due_ossa(g, "thigh" + o, "calf" + o, "foot" + o, caviglia, ginocchio.normalized(), giro_piede * riposo_piede.basis, Basis.IDENTITY)
		_segui(g, "ball" + o, float(v["p%s_tallone" % lato]) * 0.9)
	return g


## Cinematica inversa a due ossa (braccio o gamba). `gomito` è la direzione verso cui sporge il gomito o il
## ginocchio. Le ossa hanno l'asse Y lungo l'osso e si piegano attorno al loro asse X.
func _due_ossa(g: Dictionary, sopra: String, sotto: String, fine: String, bersaglio: Vector3, gomito: Vector3, base_fine: Basis, _giro_petto: Basis) -> void:
	var radice: Vector3 = (g[_genitore[sopra]] as Transform3D) * (_riposo_locale[sopra] as Transform3D).origin
	var l1: float = (_riposo_locale[sotto] as Transform3D).origin.length()
	var l2: float = (_riposo_locale[fine] as Transform3D).origin.length()
	var verso: Vector3 = bersaglio - radice
	var distanza: float = clampf(verso.length(), absf(l1 - l2) + 0.01, (l1 + l2) * 0.995)
	var a: Vector3 = verso.normalized()
	var p: Vector3 = gomito - a * gomito.dot(a)
	if p.length() < 0.001:
		p = Vector3.UP - a * a.y
	p = p.normalized()
	var lungo: float = (l1 * l1 - l2 * l2 + distanza * distanza) / (2.0 * distanza)
	var alto: float = sqrt(maxf(l1 * l1 - lungo * lungo, 0.0))
	var snodo: Vector3 = radice + a * lungo + p * alto
	var fine_vera: Vector3 = radice + a * distanza
	var cerniera: Vector3 = p.cross(a).normalized()
	var u: Vector3 = (snodo - radice).normalized()
	var f: Vector3 = (fine_vera - snodo).normalized()
	g[sopra] = Transform3D(Basis(cerniera, u, cerniera.cross(u)), radice)
	var base_sotto: Basis = Basis(cerniera, f, cerniera.cross(f))
	# L'avambraccio accompagna per metà la torsione del polso, così il polso non si strozza.
	if sopra.begins_with("upperarm"):
		var x_mano: Vector3 = base_fine.x - f * base_fine.x.dot(f)
		if x_mano.length() > 0.2:
			var torsione: float = cerniera.signed_angle_to(x_mano.normalized(), f)
			base_sotto = Basis(f, torsione * 0.5) * base_sotto
	g[sotto] = Transform3D(base_sotto, snodo)
	g[fine] = Transform3D(base_fine, fine_vera)
