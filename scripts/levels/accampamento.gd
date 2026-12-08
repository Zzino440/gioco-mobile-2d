class_name Accampamento
extends RefCounted
## L'accampamento della valle: case di legno e intonaco, steccati, carro, banchi e scorte attorno al falò.
##
## Tutti i pezzi fermi (muri, tetti, oggetti) finiscono in UNA mesh sola, con una superficie per
## materiale: al telefono costa pochi draw call (circa uno per texture), invece di uno o più per oggetto.
## I modelli sono fatti in casa (tools/case/genera_case.py e tools/oggetti/genera_oggetti.py), con la neve
## sopra data dallo stesso shader di alberi e rocce. Le case sono lunghe a passi di 2 metri.

const MODULO: float = 2.0
## Quota del centro delle finestre e della cima del comignolo (vedi tools/case/genera_case.py).
const QUOTA_FINESTRA: float = 1.8
const CIMA_COMIGNOLO: float = 6.1
## Neve sulle case: copre il tetto ma lascia scoperte le scandole verso la gronda, che è più ripida.
const NEVE_CASE: float = 0.38
## Tinta delle case e delle pietre del falò: appena più fredda, per stare con la luce della valle.
const TINTA_CASE: Color = Color(0.92, 0.9, 0.9)
## Raggio dell'ostacolo del tumulo (il cumulo è largo 7 m).
const RAGGIO_TUMULO: float = 3.3

## Case: centro (x, z), moduli lungo il lato lungo, giro in gradi (0 = colmo da nord a sud, porta a sud:
## dall'alto si vedono entrambe le falde del tetto e la casa si legge meglio). Le case stanno a nord e a sud
## del campo: verso est e ovest, dove sono i nemici, si esce in linea retta.
## Una casa è larga 2 moduli (4 m); i modelli esistono per 2 moduli (casa_piccola) e 4 (casa_lunga).
const CASE: Array[Dictionary] = [
	{"centro": Vector2(-1.5, -11.2), "moduli": 4, "giro": 0.0},
	{"centro": Vector2(-9.5, 7.8), "moduli": 2, "giro": 0.0},
]

var _valle: Valle
## Materiale -> SurfaceTool con tutti i triangoli che lo usano. Due gruppi: i pezzi grandi (case, carri,
## steccati) fanno ombra; i piccoli no, così l'ombra del sole costa poco (sono bassi, non si nota).
var _strati: Dictionary = {}
var _strati_piccoli: Dictionary = {}
## Punti in cima ai comignoli, da cui esce il fumo.
var _comignoli: Array[Vector3] = []


func _init(valle: Valle) -> void:
	_valle = valle


## Ingombro delle case (rettangoli visti dall'alto, con un margine): lì il terreno è piatto e non crescono alberi.
static func piazzole() -> Array[Rect2]:
	var rettangoli: Array[Rect2] = []
	for casa: Dictionary in CASE:
		var lungo: float = int(casa["moduli"]) * MODULO
		var lati: Vector2 = Vector2(2.0 * MODULO, lungo) if is_zero_approx(fmod(float(casa["giro"]), 180.0)) else Vector2(lungo, 2.0 * MODULO)
		lati += Vector2(3.0, 3.0)
		rettangoli.append(Rect2(Vector2(casa["centro"]) - lati * 0.5, lati))
	return rettangoli


## Crea i nodi dell'accampamento (due MeshInstance3D) sotto `genitore`.
func costruisci(genitore: Node3D) -> void:
	for casa: Dictionary in CASE:
		_casa(casa["centro"], int(casa["moduli"]), float(casa["giro"]))
	_oggetti()
	genitore.add_child(_unisci(_strati, "Accampamento"))
	var piccoli: MeshInstance3D = _unisci(_strati_piccoli, "AccampamentoOggetti")
	piccoli.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	genitore.add_child(piccoli)
	_punti_interesse(genitore)
	for punto: Vector3 in _comignoli:
		var fumo: CPUParticles3D = Effetti.fumo()
		fumo.position = punto
		genitore.add_child(fumo)


## Megaliti di una zona (vedi Valle.tumulo e Valle.pietre_erette): il tumulo con la porta di lastre e le pietre
## erette attorno, in una mesh sola. Stessa pietra e stessa tinta dei massi, così stanno con il resto.
func costruisci_megaliti(genitore: Node3D, tumulo: Vector3, pietre: PackedVector3Array) -> void:
	_strati = {}
	if tumulo != Vector3.ZERO:
		var suolo: float = _valle.altezza_in(Vector3(tumulo.x, 0.0, tumulo.y))
		var posa: Transform3D = Transform3D(Basis(Vector3.UP, deg_to_rad(tumulo.z)), Vector3(tumulo.x, suolo - 0.1, tumulo.y))
		_pezzo("natura/tumulo.gltf", posa, 0.3, Valle.TINTA_PIETRA)
		_valle.aggiungi_ostacolo(posa.origin, RAGGIO_TUMULO)
	for i: int in pietre.size():
		var pietra: Vector3 = pietre[i]
		var suolo: float = _valle.altezza_in(Vector3(pietra.x, 0.0, pietra.y))
		# Ogni pietra pende appena da una parte diversa: piantate a mano, secoli fa.
		var pende: Basis = Basis(Vector3.RIGHT, deg_to_rad(4.0 + 3.0 * (i % 3)))
		var posa: Transform3D = Transform3D(Basis(Vector3.UP, deg_to_rad(pietra.z)) * pende, Vector3(pietra.x, suolo - 0.05, pietra.y))
		_pezzo("natura/pietra_eretta_%d.gltf" % (i % 3 + 1), posa, 0.2, Valle.TINTA_PIETRA)
		_valle.aggiungi_ostacolo(posa.origin, 0.5)
	genitore.add_child(_unisci(_strati, "Megaliti"))


# ---------------------------------------------------------------- pezzi

## Aggiunge i triangoli di un modello, già "innevato", nella posa data (coordinate del mondo).
func _pezzo(percorso: String, posa: Transform3D, neve: float = 0.25, tinta: Color = Color.WHITE, piccolo: bool = false) -> void:
	var mesh: Mesh = _valle.mesh_innevata(percorso, neve, tinta)
	if mesh == null:
		return
	var strati: Dictionary = _strati_piccoli if piccolo else _strati
	for superficie: int in mesh.get_surface_count():
		var materiale: Material = mesh.surface_get_material(superficie)
		if not strati.has(materiale):
			var nuovo: SurfaceTool = SurfaceTool.new()
			nuovo.begin(Mesh.PRIMITIVE_TRIANGLES)
			strati[materiale] = nuovo
		(strati[materiale] as SurfaceTool).append_from(mesh, superficie, posa)


## Un oggetto appoggiato al suolo: posizione (x, z), scala, giro in gradi e raggio dell'ostacolo (0 = si passa).
func _oggetto(percorso: String, posizione: Vector2, scala: float, giro_gradi: float, raggio_ostacolo: float = 0.0, neve: float = 0.25, tinta: Color = Color.WHITE) -> void:
	var suolo: float = _valle.altezza_in(Vector3(posizione.x, 0.0, posizione.y))
	var posa: Transform3D = Transform3D(Basis(Vector3.UP, deg_to_rad(giro_gradi)).scaled(Vector3.ONE * scala), Vector3(posizione.x, suolo, posizione.y))
	# Gli oggetti bassi e stretti non fanno ombra (vedi _strati_piccoli).
	_pezzo(percorso, posa, neve, tinta, raggio_ostacolo < 1.0)
	if raggio_ostacolo > 0.0:
		_valle.aggiungi_ostacolo(posa.origin, raggio_ostacolo)


## Casa larga 2 moduli e lunga `moduli`: un modello intero (zoccolo di pietra, muri a graticcio, porta, finestre,
## tetto di scandole innevato e comignolo), più i vetri illuminati. In coordinate della casa il lato lungo è
## sull'asse z e la porta guarda +z; `giro` la ruota.
func _casa(centro: Vector2, moduli: int, giro: float) -> void:
	var suolo: float = _valle.altezza_in(Vector3(centro.x, 0.0, centro.y))
	var base: Transform3D = Transform3D(Basis(Vector3.UP, deg_to_rad(giro)), Vector3(centro.x, suolo, centro.y))
	var meta_x: float = MODULO
	var meta_z: float = moduli * MODULO * 0.5
	_pezzo("villaggio/casa_lunga.gltf" if moduli >= 3 else "villaggio/casa_piccola.gltf", base, NEVE_CASE, TINTA_CASE)
	# Vetri caldi (vedi Valle._vetro_caldo): accanto alla porta e, nelle case lunghe, a metà dei fianchi.
	_pezzo("villaggio/vetro.gltf", base * Transform3D(Basis.IDENTITY, Vector3(-1.0, QUOTA_FINESTRA, meta_z + 0.03)), 0.0)
	if moduli >= 3:
		for lato: float in [1.0, -1.0]:
			_pezzo("villaggio/vetro.gltf", base * Transform3D(Basis(Vector3.UP, lato * PI * 0.5), Vector3(lato * (meta_x + 0.03), QUOTA_FINESTRA, -meta_z + MODULO * (moduli / 2 + 0.5))), 0.0)
	# Il fumo esce dalla cima del comignolo (sul retro, a destra).
	_comignoli.append(base * Vector3(0.9, CIMA_COMIGNOLO + 0.3, -meta_z + 1.5))
	# Muro invisibile grande come la casa.
	_valle.aggiungi_muro(base * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0)), Vector3(meta_x * 2.0 + 0.4, 3.0, meta_z * 2.0 + 0.4))


func _oggetti() -> void:
	var fuoco: Vector2 = Valle.FUOCO
	# Riparo con il telo, carro, scorte e armi attorno al fuoco (come prima della 0.16, ma tutto in una mesh).
	_oggetto("oggetti/bancarella.gltf", Vector2(-5.4, -4.2), 1.15, 40.0, 1.7, 0.3)
	_oggetto("oggetti/carretto.gltf", Vector2(-6.6, 0.6), 1.0, 115.0, 1.6, 0.3)
	_oggetto("oggetti/rastrelliera.gltf", Vector2(3.9, -6.6), 1.1, -20.0, 0.8)
	_oggetto("oggetti/stendardo.gltf", Vector2(4.6, -0.6), 1.0, -20.0, 0.3, 0.0)
	_oggetto("oggetti/barile.gltf", Vector2(-5.9, -2.2), 1.1, 0.0, 0.5)
	_oggetto("oggetti/barile.gltf", Vector2(-6.5, -3.0), 1.1, 70.0, 0.5)
	_oggetto("oggetti/cassa.gltf", Vector2(-5.5, -1.1), 1.15, 20.0, 0.6)
	_oggetto("oggetti/sacco.gltf", Vector2(-4.7, -0.5), 1.0, 60.0)
	_oggetto("oggetti/secchio.gltf", Vector2(-4.4, -1.6), 1.0, 0.0)
	_oggetto("oggetti/incudine.gltf", Vector2(2.4, -6.0), 1.0, -30.0, 0.5)
	_oggetto("oggetti/panca.gltf", Vector2(fuoco.x + 0.3, fuoco.y - 2.3), 1.0, 5.0, 0.0, 0.2)
	_oggetto("oggetti/sgabello.gltf", Vector2(fuoco.x - 2.1, fuoco.y + 0.4), 1.0, 0.0, 0.0, 0.1)
	_oggetto("villaggio/braciere.gltf", fuoco, 1.0, 30.0, 0.9, 0.0, TINTA_CASE)
	# Davanti alla casa lunga (porta verso il falò): banco da lavoro, casse, torce e stendardo.
	_oggetto("oggetti/banco.gltf", Vector2(2.2, -8.4), 1.0, -90.0, 0.9)
	_oggetto("oggetti/cassa.gltf", Vector2(-4.3, -12.4), 1.05, 10.0, 0.5)
	_oggetto("oggetti/cassa.gltf", Vector2(-4.4, -13.5), 0.9, 50.0, 0.5)
	_oggetto("oggetti/torcia.gltf", Vector2(-1.9, -6.7), 1.0, 0.0, 0.2, 0.0)
	_oggetto("oggetti/torcia.gltf", Vector2(0.7, -6.7), 1.0, 0.0, 0.2, 0.0)
	_oggetto("oggetti/stendardo.gltf", Vector2(3.4, -9.6), 0.9, 10.0, 0.3, 0.0)
	# Scorte dietro la casa lunga, fuori dai passaggi: tavolo e botte. Più il carro tra il fuoco e il lago.
	_oggetto("oggetti/tavolo.gltf", Vector2(-1.5, -16.6), 1.0, 90.0, 0.9)
	_oggetto("oggetti/barile.gltf", Vector2(0.6, -16.4), 1.0, 30.0, 0.5)
	_oggetto("oggetti/carro.gltf", Vector2(7.0, -2.25), 0.8, -30.0, 1.2, 0.35)
	_oggetto("oggetti/cassa.gltf", Vector2(-14.0, 10.2), 1.15, 15.0, 0.6)
	# Un tratto di steccato a ovest della casetta, staccato dai muri: non crea angoli in cui restare incastrati.
	var steccato: Array[Vector3] = [
		Vector3(-14.8, 6.8, 95.0), Vector3(-15.0, 8.8, 85.0),
	]
	for i: int in steccato.size():
		var pezzo: Vector3 = steccato[i]
		var nome: String = "oggetti/steccato.gltf" if i % 2 == 0 else "oggetti/steccato_prolunga.gltf"
		var suolo: float = _valle.altezza_in(Vector3(pezzo.x, 0.0, pezzo.y))
		var posa: Transform3D = Transform3D(Basis(Vector3.UP, deg_to_rad(pezzo.z)), Vector3(pezzo.x, suolo, pezzo.y))
		_pezzo(nome, posa, 0.35, Color(0.7, 0.6, 0.52))
		_valle.aggiungi_muro(posa * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.5, 0.0)), Vector3(2.0, 1.0, 0.25))


## Piccoli luoghi abbandonati nella valle, accanto ai forzieri: rovine di pietra e un campo saccheggiato.
## Ognuno è una mesh sua, così quando è fuori dallo schermo non costa niente.
func _punti_interesse(genitore: Node3D) -> void:
	var pietra: Color = Color(0.72, 0.72, 0.76)
	var legno: Color = Color(0.55, 0.5, 0.46)
	# Rovine tra il sarcofago e lo scrigno runico: muri crollati, mezzi sepolti nella neve.
	_strati = {}
	_rudere("villaggio/muro_rudere.gltf", Vector2(-20.6, -14.2), 18.0, 7.0, 0.9, pietra)
	_rudere("villaggio/muro_rudere.gltf", Vector2(-22.6, -14.9), 12.0, -5.0, 1.5, pietra)
	_rudere("villaggio/muro_rudere.gltf", Vector2(-27.4, -11.6), 98.0, 9.0, 1.1, pietra)
	_rudere("villaggio/muro_rudere.gltf", Vector2(-27.8, -9.4), 92.0, -4.0, 1.7, pietra)
	_rudere("villaggio/trave_rudere.gltf", Vector2(-19.5, -13.6), 0.0, 14.0, 0.6, legno, 0.0)
	_rudere("villaggio/trave_rudere.gltf", Vector2(-27.2, -13.0), 0.0, -18.0, 1.0, legno, 0.0)
	genitore.add_child(_unisci(_strati, "Rovine"))
	# Campo saccheggiato vicino al forziere dello jarl: carro rovesciato, banco crollato, steccato a terra, botti.
	_strati = {}
	_rudere("oggetti/carro.gltf", Vector2(24.0, 9.8), 115.0, 12.0, 0.25, legno, 1.2, 0.8)
	_rudere("oggetti/bancarella.gltf", Vector2(29.2, 4.2), -60.0, -14.0, 0.2, legno, 1.4, 1.0)
	_rudere("oggetti/steccato.gltf", Vector2(24.6, 4.0), 30.0, 75.0, 0.0, legno, 0.0)
	_rudere("oggetti/steccato_prolunga.gltf", Vector2(30.0, 8.6), -50.0, 0.0, 0.0, legno, 0.0)
	_rudere("oggetti/barile.gltf", Vector2(25.6, 5.6), 70.0, 90.0, -0.45, legno, 0.0, 1.1)
	_rudere("oggetti/cassa.gltf", Vector2(28.8, 9.2), 25.0, 0.0, 0.1, legno, 0.5, 1.05)
	genitore.add_child(_unisci(_strati, "CampoSaccheggiato"))
	# Steccato rotto vicino al sacco a sud.
	_strati = {}
	_rudere("oggetti/steccato.gltf", Vector2(-11.5, 13.6), 10.0, 6.0, 0.15, legno, 0.0)
	_rudere("oggetti/steccato_prolunga.gltf", Vector2(-13.4, 13.0), 25.0, -60.0, 0.05, legno, 0.0)
	_rudere("oggetti/barile.gltf", Vector2(-7.2, 14.0), 0.0, 0.0, 0.0, legno, 0.5, 1.1)
	genitore.add_child(_unisci(_strati, "SteccatoRotto"))


## Pezzo storto e mezzo sepolto: giro e inclinazione in gradi, `affonda` metri sotto la neve.
## `ostacolo`: raggio dell'ostacolo rotondo; per i muri (raggio < 0) un ostacolo a scatola lungo 2 m.
func _rudere(percorso: String, posizione: Vector2, giro: float, inclinazione: float, affonda: float, tinta: Color, ostacolo: float = -1.0, scala: float = 1.0) -> void:
	var suolo: float = _valle.altezza_in(Vector3(posizione.x, 0.0, posizione.y))
	var base: Basis = Basis(Vector3.UP, deg_to_rad(giro)) * Basis(Vector3.RIGHT, deg_to_rad(inclinazione))
	var posa: Transform3D = Transform3D(base.scaled(Vector3.ONE * scala), Vector3(posizione.x, suolo - affonda, posizione.y))
	_pezzo(percorso, posa, 0.5, tinta)
	if ostacolo < 0.0:
		_valle.aggiungi_muro(Transform3D(Basis(Vector3.UP, deg_to_rad(giro)), Vector3(posizione.x, suolo + 0.8, posizione.y - 0.0)), Vector3(2.0, 1.6, 0.5))
	elif ostacolo > 0.0:
		_valle.aggiungi_ostacolo(Vector3(posizione.x, suolo, posizione.y), ostacolo)


## Mette insieme gli strati: una superficie per materiale, in una MeshInstance3D sola.
## Con i livelli di dettaglio (LOD), come i modelli importati: i preset Bassa e Media li usano per alleggerire.
func _unisci(strati: Dictionary, nome: String) -> MeshInstance3D:
	var unita: ImporterMesh = ImporterMesh.new()
	for materiale: Material in strati:
		var strato: SurfaceTool = strati[materiale]
		unita.add_surface(Mesh.PRIMITIVE_TRIANGLES, strato.commit_to_arrays(), [], {}, materiale)
	# Pochi millisecondi per tutto l'accampamento (circa 40 ms su PC, una volta sola all'avvio della zona).
	unita.generate_lods(25.0, 60.0, [])
	var nodo: MeshInstance3D = MeshInstance3D.new()
	nodo.name = nome
	nodo.mesh = unita.get_mesh()
	return nodo
