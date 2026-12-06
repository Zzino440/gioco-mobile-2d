class_name ContatoreFps
extends CanvasLayer
## Contatore delle prestazioni in alto al centro: FPS, millisecondi per fotogramma,
## draw call e triangoli disegnati. Si accende da Opzioni > Mostra FPS (Impostazioni.mostra_fps).
## Serve a misurare sul telefono vero: nella prova automatica il 3D gira via software.
## Seconda riga: quanto lavorano per disegnare un fotogramma il processore (preparare gli oggetti) e la scheda
## video (pixel, ombre), senza l'attesa del limite FPS. Dice chi frena: se la GPU è vicina al tempo del
## fotogramma servono meno pixel o meno ombre; se nessuno dei due lo è, frena la logica del gioco.

const OGNI: float = 0.5

var _testo: Label
var _attesa: float = 0.0
var _fotogrammi: int = 0
var _tempo: float = 0.0
## Fotogramma più lento di ogni mezzo secondo, per gli ultimi 3 secondi: mostra gli scatti, che la media nasconde.
var _picchi: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _picco: float = 0.0
var _cpu: float = 0.0
var _gpu: float = 0.0


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_testo = Label.new()
	_testo.name = "Testo"
	_testo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_testo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_testo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_testo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_testo.position.y = 4.0
	_testo.add_theme_font_size_override(&"font_size", 18)
	_testo.add_theme_color_override(&"font_color", Color(0.75, 1.0, 0.7))
	_testo.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_testo.add_theme_constant_override(&"outline_size", 5)
	add_child(_testo)
	visibility_changed.connect(_azzera)
	_azzera()


func _process(delta: float) -> void:
	if not visible:
		return
	_fotogrammi += 1
	_tempo += delta
	_picco = maxf(_picco, delta)
	var finestra: RID = get_tree().root.get_viewport_rid()
	_cpu += RenderingServer.viewport_get_measured_render_time_cpu(finestra) / 1000.0
	_gpu += RenderingServer.viewport_get_measured_render_time_gpu(finestra) / 1000.0
	_attesa -= delta
	if _attesa > 0.0:
		return
	_attesa = OGNI
	var fps: float = _fotogrammi / maxf(_tempo, 0.001)
	var ms: float = 1000.0 * _tempo / maxi(_fotogrammi, 1)
	var cpu_ms: float = 1000.0 * _cpu / maxi(_fotogrammi, 1)
	var gpu_ms: float = 1000.0 * _gpu / maxi(_fotogrammi, 1)
	_cpu = 0.0
	_gpu = 0.0
	_fotogrammi = 0
	_tempo = 0.0
	_picchi.pop_front()
	_picchi.append(_picco)
	_picco = 0.0
	var picco_ms: float = 1000.0 * float(_picchi.max())
	var draw: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var triangoli: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	_testo.text = "%d FPS  ·  %.1f ms (picco %d)  ·  %d draw  ·  %dk tri  ·  %s  ·  3D %d%%" % [
		roundi(fps), ms, roundi(picco_ms), draw, roundi(triangoli / 1000.0), Impostazioni.nome_qualita(),
		roundi(get_tree().root.scaling_3d_scale * 100.0)]
	# Alcuni telefoni e browser non danno il tempo della GPU (risulta 0): lo si dice invece di mostrare 0.
	_testo.text += "\nDisegno: CPU %.1f ms  ·  GPU %s" % [cpu_ms, "%.1f ms" % gpu_ms if gpu_ms > 0.01 and gpu_ms < 1000.0 else "non disponibile"]
	# Verde se si tiene il limite scelto, giallo se si perde poco, rosso se rallenta.
	var obiettivo: float = float(Engine.max_fps) if Engine.max_fps > 0 else 60.0
	var colore: Color = Color(0.75, 1.0, 0.7)
	if fps < obiettivo * 0.75:
		colore = Color(1.0, 0.45, 0.4)
	elif fps < obiettivo * 0.92:
		colore = Color(1.0, 0.85, 0.4)
	_testo.add_theme_color_override(&"font_color", colore)


func _azzera() -> void:
	# Misurare i tempi di disegno costa un poco: solo mentre il contatore è acceso.
	RenderingServer.viewport_set_measure_render_time(get_tree().root.get_viewport_rid(), visible)
	_cpu = 0.0
	_gpu = 0.0
	_attesa = 0.0
	_fotogrammi = 0
	_tempo = 0.0
	if _testo != null:
		_testo.text = ""
