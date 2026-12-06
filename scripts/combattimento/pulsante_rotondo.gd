class_name PulsanteRotondo
extends TouchScreenButton
## Pulsante tondo disegnato da codice (niente immagini), nello stile del pulsante d'attacco.
## Il centro del pulsante è la posizione del nodo. Usato per schivata e pozione rapida.

enum Icona { SCHIVATA, POZIONE, SCUDO, URLO }

@export var raggio: float = 64.0
@export var icona: Icona = Icona.SCHIVATA
## Numero piccolo in basso a destra (es. pozioni rimaste). -1 = nessun numero.
var contatore: int = -1:
	set(valore):
		contatore = valore
		queue_redraw()
## Ricarica in corso, da 1 (appena usato) a 0 (pronto): uno spicchio scuro copre il pulsante e si ritira.
var ricarica: float = 0.0:
	set(valore):
		if not is_equal_approx(ricarica, valore):
			ricarica = valore
			queue_redraw()
## Il pulsante sembra spento (es. nessuna pozione), ma resta premibile.
var spento: bool = false:
	set(valore):
		spento = valore
		queue_redraw()


func _ready() -> void:
	var cerchio: CircleShape2D = CircleShape2D.new()
	cerchio.radius = raggio
	shape = cerchio
	shape_centered = false
	pressed.connect(queue_redraw)
	released.connect(queue_redraw)


func _draw() -> void:
	var premuto: bool = is_pressed()
	var trasparenza: float = 0.45 if spento else 0.85
	draw_circle(Vector2.ZERO, raggio, Color(0.08, 0.1, 0.14, 0.35))
	if icona == Icona.SCUDO or icona == Icona.URLO:
		# Come i pulsanti del nuovo Hud: fondo scuro e bordo dorato.
		draw_circle(Vector2.ZERO, raggio * 0.94, Color(0.2, 0.24, 0.3, 0.95) if premuto else Color(0.1, 0.12, 0.17, 0.88))
		draw_arc(Vector2.ZERO, raggio * 0.94, 0.0, TAU, 48, Color(0.8, 0.66, 0.4, trasparenza + 0.1), 3.0, true)
	else:
		draw_circle(Vector2.ZERO, raggio * 0.94, Color(0.45, 0.5, 0.6, trasparenza * (1.0 if premuto else 0.75)))
		draw_arc(Vector2.ZERO, raggio * 0.94, 0.0, TAU, 48, Color(0.92, 0.96, 1.0, trasparenza), 4.0, true)
	var colore: Color = Color(0.96, 0.98, 1.0, trasparenza)
	var r: float = raggio
	match icona:
		Icona.SCHIVATA:
			# Due frecce curve che girano: una rotolata.
			draw_arc(Vector2.ZERO, r * 0.42, PI * 0.15, PI * 1.05, 18, colore, 6.0, true)
			draw_arc(Vector2.ZERO, r * 0.42, PI * 1.15, PI * 2.05, 18, colore, 6.0, true)
			for angolo: float in [PI * 1.05, PI * 2.05]:
				var punta: Vector2 = Vector2.from_angle(angolo) * r * 0.42
				var avanti: Vector2 = Vector2.from_angle(angolo + PI * 0.5)
				var fuori: Vector2 = Vector2.from_angle(angolo)
				draw_colored_polygon(PackedVector2Array([punta + avanti * r * 0.2, punta + fuori * r * 0.15, punta - fuori * r * 0.15]), colore)
		Icona.POZIONE:
			# Fiaschetta rossa.
			var liquido: Color = Color(0.9, 0.2, 0.2, trasparenza)
			draw_circle(Vector2(0, r * 0.12), r * 0.32, liquido)
			draw_arc(Vector2(0, r * 0.12), r * 0.32, 0.0, TAU, 32, colore, 4.0, true)
			draw_rect(Rect2(-r * 0.1, -r * 0.42, r * 0.2, r * 0.26), colore)
			draw_rect(Rect2(-r * 0.15, -r * 0.5, r * 0.3, r * 0.1), Color(0.6, 0.42, 0.25, trasparenza))
		Icona.SCUDO:
			# Scudo tondo con borchia e una freccia in avanti: la carica.
			draw_arc(Vector2(-r * 0.08, 0), r * 0.36, 0.0, TAU, 32, colore, 5.0, true)
			draw_circle(Vector2(-r * 0.08, 0), r * 0.1, colore)
			draw_colored_polygon(PackedVector2Array([Vector2(r * 0.62, 0), Vector2(r * 0.36, -r * 0.2), Vector2(r * 0.36, r * 0.2)]), colore)
		Icona.URLO:
			# Un corno che suona: cono e tre onde.
			draw_colored_polygon(PackedVector2Array([Vector2(-r * 0.5, -r * 0.1), Vector2(-r * 0.05, -r * 0.32), Vector2(-r * 0.05, r * 0.32), Vector2(-r * 0.5, r * 0.1)]), colore)
			for i: int in 3:
				draw_arc(Vector2(-r * 0.05, 0), r * (0.2 + 0.16 * i), -PI * 0.3, PI * 0.3, 12, colore, 4.0, true)
	if ricarica > 0.0:
		var punti: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
		var passi: int = maxi(int(40.0 * ricarica), 2)
		for i: int in passi + 1:
			punti.append(Vector2.from_angle(-PI * 0.5 + TAU * ricarica * float(i) / passi) * r * 0.94)
		draw_colored_polygon(punti, Color(0.02, 0.03, 0.05, 0.7))
	if contatore >= 0:
		var font: Font = ThemeDB.fallback_font
		var testo: String = str(contatore)
		var centro: Vector2 = Vector2(r * 0.62, r * 0.62)
		draw_circle(centro, r * 0.28, Color(0.1, 0.12, 0.16, 0.9))
		var dimensione: int = int(r * 0.36)
		var larghezza: float = font.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, dimensione).x
		draw_string(font, centro + Vector2(-larghezza * 0.5, dimensione * 0.36), testo, HORIZONTAL_ALIGNMENT_LEFT, -1, dimensione, Color.WHITE)
