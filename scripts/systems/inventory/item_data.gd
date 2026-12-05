class_name ItemData
extends Resource
## Definizione di un oggetto (non la singola copia nello zaino).
## Ogni oggetto è un file .tres in res://data/items/, con id uguale al nome del file:
## data/items/pozione_cura.tres -> id "pozione_cura". Si crea dall'editor con
## tasto destro su data/items -> Nuova risorsa -> ItemData.

enum Category { CONSUMABILE, MATERIALE, EQUIPAGGIAMENTO, MISSIONE }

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
@export var defense_bonus: int = 0


func is_equippable() -> bool:
	return equip_slot != &""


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
