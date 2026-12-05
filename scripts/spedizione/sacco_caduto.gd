class_name SaccoCaduto
extends Interagibile
## Il sacco rimasto dove il giocatore è caduto: tornandoci si riprende quello che si era perso.
## Lo crea e lo toglie `SpedizioneZona` seguendo `Spedizione.sacco`.


func _ready() -> void:
	testo_interazione = "Riprendi il sacco"
	super()
	Spedizione.fase_cambiata.connect(func(_f: Spedizione.Fase) -> void: attivo = Spedizione.in_spedizione())
	attivo = Spedizione.in_spedizione()


func interagisci(_giocatore: Node3D) -> void:
	var esito: Dictionary = Spedizione.recupera_sacco()
	var recuperati: int = (esito.get("recuperati", []) as Array).size()
	if recuperati > 0:
		Effetti.sbuffo(get_parent(), global_position + Vector3.UP * 0.5, Color(1.0, 0.85, 0.5, 0.9), 16, 3.0)
		Impostazioni.vibra(40)
	var testo: String = "Sacco recuperato!" if int(esito.get("rimasti", 0)) == 0 else "Zaino pieno: il resto ti aspetta qui"
	Combattimento.scritta(get_parent(), global_position + Vector3.UP * 2.0, testo, Combattimento.COLORE_BOTTINO, true)
