class_name Catacomba
extends Node3D
## Sotto-dungeon al chiuso: una sala rettangolare di pietra divisa in stanze da muri con dei varchi.
## È il "terreno" della scena come `Valle` (gruppo "terreno"): pavimento piano (`altezza_in()` = 0),
## `distanza_dal_bordo()` e `limita()` tengono giocatore e nemici dentro il perimetro, i muri interni sono
## ostacoli veri (collisione e navigazione dei nemici, come gli steccati dell'accampamento).
##
## Tutto il costruito sta in una sola mesh con due superfici (pavimento, muri): 2 draw call. Niente ombre in
## tempo reale: la luce viene dalle torce (OmniLight3D senza ombre, poche) e da un ambiente scuro.
## Si entra e si esce dalle `Porta` della scena; la spedizione resta quella della zona da cui si arriva.

const GRUPPO_TERRENO: StringName = &"terreno"
const ARROTONDAMENTO: float = 0.4

## Mezza larghezza e mezza profondità della sala (x, z), in metri.
@export var meta: Vector2 = Vector2(14, 10)
## Muri interni visti dall'alto: posizione (x, z) dell'angolo e dimensioni. I varchi sono gli spazi lasciati vuoti.
@export var muri: Array[Rect2] = []
@export var altezza_muri: float = 1.7
@export var spessore_bordo: float = 1.2
@export var colore_pavimento: Color = Color(0.4, 0.38, 0.36)
@export var colore_muri: Color = Color(0.52, 0.49, 0.46)
## Torce: posizione (x, z). Poche: ogni luce costa su tutti gli oggetti che tocca.
@export var torce: PackedVector2Array = PackedVector2Array()
@export var colore_torce: Color = Color(1.0, 0.62, 0.3)

## Come in Valle: chi legge la misura della zona (nebbiolina, bot) la trova con lo stesso nome.
var meta_valle: Vector2:
	get:
		return meta

var _ostacoli: StaticBody3D


func _enter_tree() -> void:
	add_to_group(GRUPPO_TERRENO)


func _ready() -> void:
	_ostacoli = StaticBody3D.new()
	_ostacoli.name = "Ostacoli"
	add_child(_ostacoli)
	_costruisci()
	_accendi_torce()
	RiscaldamentoShader.avvia(self, true)


func altezza_in(_punto: Vector3) -> float:
	return 0.0


## Distanza dal perimetro della sala: negativa dentro, positiva fuori.
func distanza_dal_bordo(x: float, z: float) -> float:
	var q: Vector2 = Vector2(absf(x), absf(z)) - (meta - Vector2(ARROTONDAMENTO, ARROTONDAMENTO))
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - ARROTONDAMENTO


## Riporta un punto dentro la sala se ne è uscito.
func limita(punto: Vector3) -> Vector3:
	if distanza_dal_bordo(punto.x, punto.z) <= 0.0:
		return punto
	var dentro: Vector2 = meta - Vector2(ARROTONDAMENTO, ARROTONDAMENTO)
	return Vector3(clampf(punto.x, -dentro.x, dentro.x), punto.y, clampf(punto.z, -dentro.y, dentro.y))


func aggiungi_ostacolo(posizione: Vector3, raggio: float) -> void:
	var forma: CylinderShape3D = CylinderShape3D.new()
	forma.radius = raggio
	forma.height = 8.0
	var collisione: CollisionShape3D = CollisionShape3D.new()
	collisione.shape = forma
	collisione.position = posizione
	_ostacoli.add_child(collisione)


func aggiungi_muro(posa: Transform3D, dimensioni: Vector3) -> void:
	var forma: BoxShape3D = BoxShape3D.new()
	forma.size = dimensioni
	var collisione: CollisionShape3D = CollisionShape3D.new()
	collisione.shape = forma
	collisione.transform = posa.orthonormalized()
	_ostacoli.add_child(collisione)


## true se il punto (x, z) cade dentro un muro interno (con un margine): serve ai test e a chi piazza oggetti.
func dentro_un_muro(x: float, z: float, margine: float = 0.0) -> bool:
	for muro: Rect2 in muri:
		if muro.grow(margine).has_point(Vector2(x, z)):
			return true
	return false


# ---------------------------------------------------------------- costruzione

func _costruisci() -> void:
	var pavimento: SurfaceTool = SurfaceTool.new()
	pavimento.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Lastre grandi con due toni alternati: il colore sta nei vertici, il materiale è uno solo.
	var passo: float = 2.0
	var x: float = -meta.x
	var riga: int = 0
	while x < meta.x - 0.01:
		var z: float = -meta.y
		var colonna: int = 0
		while z < meta.y - 0.01:
			# Toni vicini e irregolari: lastre consumate, non una scacchiera.
			var tono: float = 0.9 + 0.2 * fposmod(sin(float(riga) * 12.9898 + float(colonna) * 78.233) * 43758.5453, 1.0)
			var x2: float = minf(x + passo, meta.x)
			var z2: float = minf(z + passo, meta.y)
			_quadro(pavimento, Vector3(x, 0, z), Vector3(x2, 0, z), Vector3(x2, 0, z2), Vector3(x, 0, z2), Vector3.UP, colore_pavimento * tono)
			z += passo
			colonna += 1
		x += passo
		riga += 1
	var muratura: SurfaceTool = SurfaceTool.new()
	muratura.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Perimetro: quattro muri spessi attorno alla sala (non servono collisioni: ci pensa limita()).
	var s: float = spessore_bordo
	for bordo: Rect2 in [
			Rect2(-meta.x - s, -meta.y - s, meta.x * 2.0 + s * 2.0, s), Rect2(-meta.x - s, meta.y, meta.x * 2.0 + s * 2.0, s),
			Rect2(-meta.x - s, -meta.y, s, meta.y * 2.0), Rect2(meta.x, -meta.y, s, meta.y * 2.0)]:
		_scatola(muratura, bordo, altezza_muri + 0.5)
	for muro: Rect2 in muri:
		_scatola(muratura, muro, altezza_muri)
		var centro: Vector2 = muro.get_center()
		aggiungi_muro(Transform3D(Basis.IDENTITY, Vector3(centro.x, altezza_muri * 0.5, centro.y)), Vector3(muro.size.x, altezza_muri, muro.size.y))
	var mesh: ArrayMesh = ArrayMesh.new()
	pavimento.set_material(_materiale(0.95))
	pavimento.commit(mesh)
	muratura.set_material(_materiale(0.9))
	muratura.commit(mesh)
	var istanza: MeshInstance3D = MeshInstance3D.new()
	istanza.name = "Muratura"
	istanza.mesh = mesh
	istanza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(istanza)


func _materiale(ruvidita: float) -> StandardMaterial3D:
	var materiale: StandardMaterial3D = StandardMaterial3D.new()
	materiale.vertex_color_use_as_albedo = true
	materiale.roughness = ruvidita
	materiale.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return materiale


func _quadro(su: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normale: Vector3, colore: Color) -> void:
	for punto: Vector3 in [a, b, c, a, c, d]:
		su.set_normal(normale)
		su.set_color(colore)
		su.add_vertex(punto)


## Un muro come scatola senza fondo: quattro fianchi più scuri in basso e il sopra quasi nero (visto dall'alto
## il sopra dei muri disegna la pianta delle stanze).
func _scatola(su: SurfaceTool, base: Rect2, alto: float) -> void:
	var x1: float = base.position.x
	var z1: float = base.position.y
	var x2: float = base.end.x
	var z2: float = base.end.y
	var sopra: Color = colore_muri * 0.55
	_quadro(su, Vector3(x1, alto, z1), Vector3(x2, alto, z1), Vector3(x2, alto, z2), Vector3(x1, alto, z2), Vector3.UP, sopra)
	_quadro(su, Vector3(x1, alto, z2), Vector3(x2, alto, z2), Vector3(x2, 0, z2), Vector3(x1, 0, z2), Vector3.BACK, colore_muri)
	_quadro(su, Vector3(x2, alto, z1), Vector3(x1, alto, z1), Vector3(x1, 0, z1), Vector3(x2, 0, z1), Vector3.FORWARD, colore_muri * 0.8)
	_quadro(su, Vector3(x2, alto, z2), Vector3(x2, alto, z1), Vector3(x2, 0, z1), Vector3(x2, 0, z2), Vector3.RIGHT, colore_muri * 0.9)
	_quadro(su, Vector3(x1, alto, z1), Vector3(x1, alto, z2), Vector3(x1, 0, z2), Vector3(x1, 0, z1), Vector3.LEFT, colore_muri * 0.9)


func _accendi_torce() -> void:
	for posto: Vector2 in torce:
		var luce: OmniLight3D = OmniLight3D.new()
		luce.position = Vector3(posto.x, 1.9, posto.y)
		luce.light_color = colore_torce
		luce.light_energy = 3.0
		luce.omni_range = 9.0
		luce.omni_attenuation = 1.3
		luce.shadow_enabled = false
		add_child(luce)
