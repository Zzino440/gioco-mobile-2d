class_name ItemData
extends Resource
## Definizione di un oggetto (non la singola copia nello zaino).
## Ogni oggetto è un file .tres in res://data/items/, con id uguale al nome del file:
## data/items/pozione_cura.tres -> id "pozione_cura". Si crea dall'editor con
## tasto destro su data/items -> Nuova risorsa -> ItemData.

enum Category { CONSUMABILE, MATERIALE, EQUIPAGGIAMENTO, MISSIONE }
enum Rarita { COMUNE, RARO, EPICO, LEGGENDARIO }

## Identificativo stabile usato nei salvataggi e nei dialoghi: non cambiarlo dopo l'uscita del gioco.
@export var id: StringName
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D
@export var category: Category = Category.MATERIALE
## Quante copie stanno in uno slot. 1 = non si impila (armi, armature).
@export_range(1, 999) var max_stack: int = 99
## Valore in monete per i mercanti.
@export var value: int = 0
## Rarità: decide il colore con cui il bottino si mostra (vedi colore_rarita()).
@export var rarita: Rarita = Rarita.COMUNE
## Materiali che si ottengono smontandolo: { "ferro_grezzo": 2 }. Vuoto = non si smonta.
@export var smontaggio: Dictionary = {}

## Quanti colpi regge prima di rompersi (attrezzi: un colpo su un albero o una roccia). 0 = non si consuma.
## L'usura della copia in uso sta in GameState (`durabilita_rimasta`, `consuma_durabilita`).
@export_range(0, 999) var durabilita: int = 0

@export_group("Uso")
## Se true l'oggetto si può usare dallo zaino.
@export var usable: bool = false
## Se true usarlo consuma una copia.
@export var consumed_on_use: bool = true
## Effetto applicato a chi lo usa, es. "cura", "vigore", "calore".
## Chi lo usa riceve apply_item_effect(effect, effect_value, item) se ha quel metodo.
@export var effect: StringName
@export var effect_value: float = 0.0

@export_group("Equipaggiamento")
## Dove si indossa: "arma", "scudo", "elmo", "corazza", "stivali", "amuleto" o "sacca". Vuoto = non si indossa.
@export var equip_slot: StringName
## Solo per le sacche: quanti posti sicuri aggiunge quando è indossata (vedi Spedizione).
@export_range(0, 3) var posti_sicuri: int = 0
## Bonus dati quando è indossato (li mostra lo zaino; il combattimento può sommarli).
@export var attack_bonus: int = 0
## Arma a due mani: occupa anche il braccio dello scudo (indossarla toglie lo scudo e viceversa) e
## cambia il modo di colpire (più lento, più largo, ogni colpo interrompe: vedi Player).
@export var due_mani: bool = false
@export var defense_bonus: int = 0
## Probabilità di colpo critico in più quando è indossato (0,1 = +10%). Per rune e amuleti.
@export_range(0.0, 0.5) var critico_bonus: float = 0.0


func is_equippable() -> bool:
	return equip_slot != &""


## Colori del bottino per rarità: comune, raro, epico, leggendario.
const COLORI_RARITA: Array[Color] = [Color(0.86, 0.87, 0.9), Color(0.4, 0.68, 1.0), Color(0.78, 0.5, 1.0), Color(1.0, 0.72, 0.25)]


const NOMI_RARITA: Array[String] = ["Comune", "Raro", "Epico", "Leggendario"]


func colore_rarita() -> Color:
	return COLORI_RARITA[clampi(rarita, 0, COLORI_RARITA.size() - 1)]


func nome_rarita() -> String:
	return NOMI_RARITA[clampi(rarita, 0, NOMI_RARITA.size() - 1)]


func is_stackable() -> bool:
	return max_stack > 1


## Applica l'effetto a chi usa l'oggetto. Ritorna true se l'uso è andato a buon fine.
## Per oggetti speciali si può creare uno script che estende ItemData e ridefinisce questo metodo.
func use(user: Object) -> bool:
	if not usable:
		return false
	if user != null and user.has_method("apply_item_effect"):
		var result: Variant = user.apply_item_effect(effect, effect_value, self)
		# Chi lo usa può rifiutare (es. salute già piena) ritornando false.
		return result != false
	return true
