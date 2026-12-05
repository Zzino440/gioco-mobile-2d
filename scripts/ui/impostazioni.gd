extends Node
## Impostazioni del giocatore: volume di musica ed effetti, vibrazione, grafica e limite FPS.
## È un autoload: da qualsiasi script si usa come `Impostazioni`.
## I valori sono salvati in user://impostazioni.cfg e ricaricati all'avvio.

signal cambiate

const PERCORSO: String = "user://impostazioni.cfg"
const BUS_MUSICA: StringName = &"Musica"
const BUS_EFFETTI: StringName = &"Effetti"

## Volumi da 0.0 (muto) a 1.0 (massimo).
var volume_musica: float = 0.8
var volume_effetti: float = 0.8
var vibrazione: bool = true
## Preset grafico: QualitaGrafica.Livello (0 bassa, 1 media, 2 alta). Al primo avvio su telefono
## (app o browser) parte da Bassa, sul computer da Media; poi vale la scelta salvata.
var qualita: int = QualitaGrafica.Livello.BASSA if _su_telefono() else QualitaGrafica.Livello.MEDIA
## Fotogrammi al secondo massimi: 30 consuma meno batteria ed è stabile, 60 è più fluido se il telefono regge.
## Sul telefono parte da 30: 30 fissi sembrano più fluidi di un valore che balla tra 25 e 50.
var limite_fps: int = 30 if _su_telefono() else 60
## Mostra in alto il contatore di FPS e draw call (per misurare sul telefono).
## Nell'APK di anteprima (feature "anteprima" del preset Android) parte acceso; si spegne da Opzioni.
var mostra_fps: bool = OS.has_feature("anteprima")

var _qualita_grafica: QualitaGrafica
var _contatore_fps: ContatoreFps


func _ready() -> void:
	carica()
	_applica_audio()
	_qualita_grafica = QualitaGrafica.new()
	_qualita_grafica.name = "QualitaGrafica"
	add_child(_qualita_grafica)
	_qualita_grafica.imposta(qualita)
	_contatore_fps = ContatoreFps.new()
	_contatore_fps.name = "ContatoreFps"
	add_child(_contatore_fps)
	_applica_prestazioni()


func imposta_qualita(livello: int) -> void:
	qualita = clampi(livello, QualitaGrafica.Livello.BASSA, QualitaGrafica.Livello.ALTA)
	_qualita_grafica.imposta(qualita)
	print("[gioco] grafica %s" % nome_qualita())
	# Il nuovo preset cambia gli shader di tutti i materiali (ombre, filtri): si preparano subito, dietro
	# una schermata "Preparo la grafica…", invece di scattare a ogni oggetto per qualche secondo.
	var scena: Node = get_tree().current_scene
	if scena != null and get_viewport().get_camera_3d() != null:
		RiscaldamentoShader.avvia(scena, true)
	cambiate.emit()


func imposta_limite_fps(valore: int) -> void:
	limite_fps = 30 if valore <= 30 else 60
	_applica_prestazioni()
	cambiate.emit()


func imposta_mostra_fps(attivo: bool) -> void:
	mostra_fps = attivo
	_applica_prestazioni()
	cambiate.emit()


static func _su_telefono() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


func nome_qualita() -> String:
	return QualitaGrafica.NOMI[qualita]


func _applica_prestazioni() -> void:
	Engine.max_fps = limite_fps
	# Fisica allo stesso ritmo dei fotogrammi: a 30 FPS un passo di fisica per fotogramma invece di due
	# (metà del lavoro di movimento, collisioni e IA), a 60 resta fluida senza interpolazione.
	Engine.physics_ticks_per_second = limite_fps
	if _contatore_fps != null:
		_contatore_fps.visible = mostra_fps


func imposta_volume_musica(valore: float) -> void:
	volume_musica = clampf(valore, 0.0, 1.0)
	_applica_audio()
	cambiate.emit()


func imposta_volume_effetti(valore: float) -> void:
	volume_effetti = clampf(valore, 0.0, 1.0)
	_applica_audio()
	cambiate.emit()


func imposta_vibrazione(attiva: bool) -> void:
	vibrazione = attiva
	cambiate.emit()


## Fa vibrare il telefono, solo se il giocatore non ha disattivato la vibrazione.
## Su Android l'esportazione deve avere il permesso VIBRATE.
func vibra(durata_ms: int = 40) -> void:
	if vibrazione:
		Input.vibrate_handheld(durata_ms)


func salva() -> void:
	var file := ConfigFile.new()
	file.set_value("audio", "volume_musica", volume_musica)
	file.set_value("audio", "volume_effetti", volume_effetti)
	file.set_value("controlli", "vibrazione", vibrazione)
	file.set_value("grafica", "qualita", qualita)
	# Chiave nuova dalla 0.13.4: il vecchio "limite_fps" (60 per tutti) non conta più, così i telefoni ripartono da 30.
	file.set_value("grafica", "fps", limite_fps)
	file.set_value("grafica", "mostra_fps", mostra_fps)
	var errore: Error = file.save(PERCORSO)
	if errore != OK:
		push_warning("Impossibile salvare le impostazioni (errore %d)" % errore)


func carica() -> void:
	var file := ConfigFile.new()
	if file.load(PERCORSO) != OK:
		return # Primo avvio: restano i valori predefiniti.
	volume_musica = clampf(float(file.get_value("audio", "volume_musica", volume_musica)), 0.0, 1.0)
	volume_effetti = clampf(float(file.get_value("audio", "volume_effetti", volume_effetti)), 0.0, 1.0)
	vibrazione = bool(file.get_value("controlli", "vibrazione", vibrazione))
	qualita = clampi(int(file.get_value("grafica", "qualita", qualita)), QualitaGrafica.Livello.BASSA, QualitaGrafica.Livello.ALTA)
	limite_fps = 30 if int(file.get_value("grafica", "fps", limite_fps)) <= 30 else 60
	mostra_fps = bool(file.get_value("grafica", "mostra_fps", mostra_fps))


func _applica_audio() -> void:
	_imposta_bus(BUS_MUSICA, volume_musica)
	_imposta_bus(BUS_EFFETTI, volume_effetti)


func _imposta_bus(nome: StringName, volume: float) -> void:
	var indice: int = AudioServer.get_bus_index(nome)
	if indice < 0:
		push_warning("Bus audio '%s' mancante in default_bus_layout.tres" % nome)
		return
	AudioServer.set_bus_mute(indice, volume <= 0.001)
	AudioServer.set_bus_volume_db(indice, linear_to_db(maxf(volume, 0.001)))
