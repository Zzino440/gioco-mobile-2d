extends Node
## Misura draw call e triangoli della scena di gioco con ogni preset di qualità e li confronta
## con tools/budget.json. Gli FPS veri non si misurano in CI (il 3D gira via software):
## draw call e triangoli sono il termometro che si può controllare a ogni push.
## Uso (serve una finestra, anche finta):
##   xvfb-run -a godot --rendering-method gl_compatibility --rendering-driver opengl3 \
##     --resolution 1280x720 res://tests/misura_prestazioni.tscn
## Con `-- --foto=<cartella>` salva anche uno screenshot per preset (confronto a occhio).
## Esce con 1 se un valore supera il "massimo" del budget.

const BUDGET: String = "res://tools/budget.json"
const ATTESA_AVVIO: int = 60
const ATTESA_PRESET: int = 12

var _superati: int = 0


func _ready() -> void:
	await get_tree().process_frame # autoload pronti
	var budget: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BUDGET))
	var scena: Node = (load(String(budget["scena"])) as PackedScene).instantiate()
	add_child(scena)
	await _aspetta(ATTESA_AVVIO)
	# I nemici restano fermi: se camminano cambia l'inquadratura e la misura balla da un push all'altro.
	for nemico: Node in get_tree().get_nodes_in_group(&"enemies"):
		nemico.process_mode = Node.PROCESS_MODE_DISABLED
	# Il minimo sui tre preset: un messaggio temporaneo (inizio spedizione, pulsante Raccogli) visibile in un solo
	# fotogramma misurato non deve far scattare il budget. L'interfaccia è uguale per tutti i preset.
	var interfaccia: int = 1 << 30
	for livello: int in [QualitaGrafica.Livello.ALTA, QualitaGrafica.Livello.MEDIA, QualitaGrafica.Livello.BASSA]:
		Impostazioni.imposta_qualita(livello)
		await _aspetta(ATTESA_PRESET)
		var nome: String = QualitaGrafica.NOMI[livello].to_lower()
		var totale: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		_salva_foto(nome)
		# Poi senza interfaccia: si separa il costo della scena 3D da quello di HUD e menu.
		var livelli: Array = []
		for nodo: Node in get_tree().root.find_children("*", "CanvasLayer", true, false):
			if (nodo as CanvasLayer).visible:
				livelli.append(nodo as CanvasLayer)
				(nodo as CanvasLayer).visible = false
		await _aspetta(4)
		var draw: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var triangoli: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var oggetti: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
		for livello_ui: Variant in livelli:
			# Un livello temporaneo (copertura "Preparo la grafica", messaggi) può essersi chiuso nel frattempo.
			if is_instance_valid(livello_ui):
				(livello_ui as CanvasLayer).visible = true
		interfaccia = mini(interfaccia, totale - draw)
		print("[prestazioni] %s: %d draw call della scena 3D (%d con l'interfaccia), %.1fk triangoli, %d oggetti" % [nome, draw, totale, triangoli / 1000.0, oggetti])
		_controlla("draw_call", nome, float(draw), budget)
		_controlla("triangoli_k", nome, triangoli / 1000.0, budget)
	print("[prestazioni] interfaccia: %d draw call" % interfaccia)
	var limiti_ui: Dictionary = budget["draw_call_interfaccia"]
	if interfaccia > int(limiti_ui["massimo"]):
		_superati += 1
		print("::error::draw call dell'interfaccia: %d, oltre il massimo di %s (tools/budget.json)" % [interfaccia, limiti_ui["massimo"]])
	elif interfaccia > int(limiti_ui["avviso"]):
		print("::warning::draw call dell'interfaccia: %d, oltre la soglia di avviso di %s (tools/budget.json)" % [interfaccia, limiti_ui["avviso"]])
	print("[prestazioni] budget superati: %d" % _superati)
	get_tree().quit(1 if _superati > 0 else 0)


func _controlla(voce: String, livello: String, valore: float, budget: Dictionary) -> void:
	var limiti: Dictionary = (budget[voce] as Dictionary)[livello]
	if valore > float(limiti["massimo"]):
		_superati += 1
		print("::error::%s con grafica %s: %.1f, oltre il massimo di %s (tools/budget.json)" % [voce, livello, valore, limiti["massimo"]])
	elif valore > float(limiti["avviso"]):
		print("::warning::%s con grafica %s: %.1f, oltre la soglia di avviso di %s (tools/budget.json)" % [voce, livello, valore, limiti["avviso"]])


func _salva_foto(nome: String) -> void:
	for argomento: String in OS.get_cmdline_user_args():
		if argomento.begins_with("--foto="):
			var cartella: String = argomento.trim_prefix("--foto=")
			DirAccess.make_dir_recursive_absolute(cartella)
			get_viewport().get_texture().get_image().save_png(cartella.path_join("grafica-%s.png" % nome))


func _aspetta(fotogrammi: int) -> void:
	for i: int in fotogrammi:
		await get_tree().process_frame
