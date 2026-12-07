#!/usr/bin/env python3
"""Disegna la mappa del mondo (assets/ui/mappa_mondo.png): un'isola nordica vista dall'alto, stile illustrato.

Tutto procedurale (rumore, ombreggiatura del rilievo, piccoli disegni di pini e montagne), così si rigenera
quando servono più zone. Le zone NON sono disegnate qui: le mette la schermata (scripts/ui/schermata_mappa.gd)
leggendo Mondo.scheda(id)["mappa"] (x, y da 0 a 1). Il seme fisso rende il risultato sempre uguale.

Uso: python3 tools/genera_mappa_mondo.py
"""
import glob
import json
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

LARGHEZZA, ALTEZZA = 1280, 720
SEME = 7
USCITA = os.path.join(os.path.dirname(__file__), "..", "assets", "ui", "mappa_mondo.png")

CARTELLA_ZONE = os.path.join(os.path.dirname(__file__), "..", "data", "zone")
ORDINE = os.path.join(os.path.dirname(__file__), "..", "data", "spedizione", "mondo.json")
# Colori delle regioni per rischio (1 verde, 2 arancione, 3 rossa): una velatura leggera e il bordo.
COLORI_RISCHIO = {1: (110, 200, 120), 2: (240, 160, 70), 3: (230, 80, 70)}


def leggi_zone() -> list:
	"""Le zone della mappa del mondo, nell'ordine di data/spedizione/mondo.json: (id, x, y, rischio)."""
	ordine = json.load(open(ORDINE))["zone"]
	zone = []
	for id_zona in ordine:
		percorso = os.path.join(CARTELLA_ZONE, id_zona + ".json")
		if not os.path.exists(percorso):
			continue
		dati = json.load(open(percorso))
		x, y = dati["mappa"]
		zone.append((id_zona, float(x), float(y), int(dati.get("rischio", 1))))
	return zone


ZONE = leggi_zone()
# Posti da tenere sulla terra (x, y da 0 a 1): le zone di oggi e lo spazio per le prossime.
TERRA = [(x, y) for (_, x, y, _) in ZONE] + [(0.78, 0.62), (0.52, 0.48), (0.25, 0.40)]

rng = np.random.default_rng(SEME)


def rumore(scala: int, ottave: int = 5) -> np.ndarray:
	"""Rumore a valori interpolati (fBm), 0..1, grande come la mappa."""
	totale = np.zeros((ALTEZZA, LARGHEZZA))
	ampiezza, somma = 1.0, 0.0
	for o in range(ottave):
		celle = scala * (2 ** o)
		griglia = rng.random((celle + 2, celle * LARGHEZZA // ALTEZZA + 2))
		img = Image.fromarray((griglia * 255).astype(np.uint8)).resize((LARGHEZZA, ALTEZZA), Image.BICUBIC)
		totale += np.asarray(img, dtype=np.float64) / 255.0 * ampiezza
		somma += ampiezza
		ampiezza *= 0.5
	return totale / somma


def main() -> None:
	ys, xs = np.mgrid[0:ALTEZZA, 0:LARGHEZZA]
	u, v = xs / LARGHEZZA, ys / ALTEZZA
	# Forma dell'isola: vicino ai posti da tenere la terra sale, lontano scende; il rumore fa coste e fiordi.
	vicino = np.zeros_like(u)
	for (px, py) in TERRA:
		d = np.sqrt(((u - px) * 1.6) ** 2 + (v - py) ** 2)
		vicino = np.maximum(vicino, np.clip(1.0 - d / 0.34, 0, 1))
	base = rumore(3)
	dettaglio = rumore(10, 4)
	quota = vicino * 0.85 + base * 0.45 + dettaglio * 0.18 - 0.52
	# Il lago ghiacciato della valle, a nord-est del punto della zona.
	lago = np.sqrt(((u - 0.43) * 1.6) ** 2 + ((v - 0.585) * 1.25) ** 2) < 0.018 + (dettaglio - 0.5) * 0.03
	terra = quota > 0.0

	# Rilievo separato dalla forma: catene di monti dove il rumore è alto, ma le zone stanno in valli basse.
	lontano_zone = np.ones_like(u)
	for (px, py) in TERRA[:len(ZONE)]:
		d = np.sqrt(((u - px) * 1.6) ** 2 + (v - py) ** 2)
		lontano_zone = np.minimum(lontano_zone, np.clip((d - 0.05) / 0.12, 0, 1))
	monti = np.clip((rumore(4, 5) - 0.5) * 3.2, 0, 1) * lontano_zone * np.clip(quota * 6, 0, 1)
	rilievo = np.asarray(Image.fromarray((np.clip(monti * 0.7 + dettaglio * 0.3, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2.5)), dtype=np.float64) / 255.0
	# Ombreggiatura del rilievo (luce da nord-ovest).
	gy, gx = np.gradient(rilievo * 90.0)
	luce = np.clip(0.95 + (-gx - gy) * 0.35, 0.55, 1.15)

	bosco = (rumore(6, 4) > 0.5) & (quota > 0.03) & (monti < 0.25) & ~lago
	roccia = monti > 0.45
	quota = np.where(terra, np.maximum(quota, 0.001), quota)
	alto = monti

	img = np.zeros((ALTEZZA, LARGHEZZA, 3))
	# Mare: scuro al largo, più chiaro vicino alla costa.
	vicino_costa = np.clip(1.0 + quota * 4.0, 0, 1)
	profondo = np.array([12, 24, 34]) / 255.0
	basso = np.array([36, 62, 76]) / 255.0
	mare = profondo + (basso - profondo) * (vicino_costa[..., None] ** 2)
	mare *= (0.92 + dettaglio[..., None] * 0.16)
	img[:] = mare
	# Terra: neve, bosco scuro, roccia grigia con le cime bianche.
	neve = np.array([178, 188, 198]) / 255.0
	verde = np.array([70, 92, 84]) / 255.0
	pietra = np.array([118, 122, 130]) / 255.0
	colore = np.where(bosco[..., None], verde, neve)
	t_roccia = np.clip((alto[..., None] - 0.3) * 3.0, 0, 1)
	sasso = pietra + (np.array([214, 220, 226]) / 255.0 - pietra) * np.clip((alto[..., None] - 0.7) * 3, 0, 1)
	colore = colore * (1 - t_roccia) + sasso * t_roccia
	colore = colore * luce[..., None]
	img = np.where(terra[..., None], colore, img)
	img = np.where(lago[..., None], np.array([128, 162, 180]) / 255.0 * (0.9 + dettaglio[..., None] * 0.2), img)
	# Velatura fredda (stile illustrato, ombre azzurre) e grana di carta.
	grana = rumore(60, 2)
	img = img * np.array([0.94, 0.98, 1.04]) + (grana[..., None] - 0.5) * 0.05
	# Regioni delle zone: ogni punto di terra vicino a una zona prende la sua velatura (colore del rischio).
	regione = np.full(u.shape, -1)
	migliore = np.full(u.shape, 9.0)
	for k, (_, px, py, _) in enumerate(ZONE):
		d = np.sqrt(((u - px) * 1.6) ** 2 + (v - py) ** 2) + (dettaglio - 0.5) * 0.05
		piu_vicina = d < migliore
		regione = np.where(piu_vicina, k, regione)
		migliore = np.where(piu_vicina, d, migliore)
	dentro = terra & (migliore < 0.2)
	regione = np.where(dentro, regione, -1)
	for k, (_, _, _, rischio) in enumerate(ZONE):
		colore_r = np.array(COLORI_RISCHIO.get(rischio, COLORI_RISCHIO[1])) / 255.0
		zona = (regione == k)[..., None]
		img = np.where(zona, img * 0.86 + colore_r * 0.14, img)
	img = np.clip(img, 0, 1)
	figura = Image.fromarray((img * 255).astype(np.uint8))
	# Confini delle regioni: riga chiara tratteggiata dove cambia regione (o finisce).
	r_img = Image.fromarray((regione + 1).astype(np.uint8))
	confine = (np.asarray(r_img.filter(ImageFilter.MaxFilter(3))) != np.asarray(r_img.filter(ImageFilter.MinFilter(3)))) & terra
	tratto = ((xs // 6 + ys // 6) % 2 == 0)
	confine_img = Image.fromarray(((confine & tratto) * 200).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6))
	figura = Image.composite(Image.new("RGB", figura.size, (226, 236, 240)), figura, confine_img)

	# Costa: riga scura e una sottile schiuma chiara appena fuori.
	maschera = Image.fromarray((terra * 255).astype(np.uint8))
	bordo = maschera.filter(ImageFilter.MaxFilter(5))
	schiuma = Image.fromarray(((np.asarray(bordo) > 0) & ~terra).astype(np.uint8) * 255).filter(ImageFilter.GaussianBlur(1.2))
	figura = Image.composite(Image.new("RGB", figura.size, (150, 176, 186)), figura, schiuma.point(lambda p: p * 0.55))
	linea = Image.fromarray(((np.asarray(maschera.filter(ImageFilter.MaxFilter(3))) > 0) & ~(np.asarray(maschera.filter(ImageFilter.MinFilter(3))) > 0)).astype(np.uint8) * 255)
	figura = Image.composite(Image.new("RGB", figura.size, (28, 30, 34)), figura, linea)

	disegno = ImageDraw.Draw(figura)
	# Pini nei boschi e montagne sulla roccia, su una griglia sfalsata con un po' di caso.
	for gy0 in range(10, ALTEZZA - 10, 14):
		for gx0 in range(10, LARGHEZZA - 10, 13):
			x = gx0 + int(rng.integers(-4, 5)) + (6 if (gy0 // 14) % 2 else 0)
			y = gy0 + int(rng.integers(-4, 5))
			if not (0 <= x < LARGHEZZA and 0 <= y < ALTEZZA):
				continue
			if bosco[y, x] and rng.random() < 0.8:
				h = int(rng.integers(9, 14))
				disegno.polygon([(x, y - h), (x - h * 0.42, y), (x + h * 0.42, y)], fill=(38, 58, 52), outline=(20, 30, 28))
				disegno.line([(x, y - h + 2), (x - h * 0.2, y - 2)], fill=(214, 222, 226), width=1)
	for gy0 in range(16, ALTEZZA - 16, 30):
		for gx0 in range(16, LARGHEZZA - 16, 38):
			x = gx0 + int(rng.integers(-8, 9))
			y = gy0 + int(rng.integers(-8, 9))
			if 0 <= x < LARGHEZZA and 0 <= y < ALTEZZA and alto[y, x] > 0.55 and terra[y, x]:
				l = int(rng.integers(14, 22))
				h = int(l * 1.1)
				disegno.polygon([(x - l, y), (x, y - h), (x + l, y)], fill=(96, 100, 110), outline=(30, 32, 38))
				disegno.polygon([(x, y - h), (x + l, y), (x + l * 0.2, y)], fill=(70, 74, 84))
				disegno.polygon([(x - l * 0.35, y - h * 0.65), (x, y - h), (x + l * 0.35, y - h * 0.65), (x, y - h * 0.55)], fill=(236, 240, 244))

	# Onde nel mare: piccoli archi chiari qua e là.
	for _ in range(160):
		x, y = int(rng.integers(0, LARGHEZZA)), int(rng.integers(0, ALTEZZA))
		if quota[y, x] < -0.12:
			disegno.arc([x - 7, y - 3, x + 7, y + 3], 200, 340, fill=(64, 92, 106), width=1)

	# Sentieri tra le zone: ogni zona si collega alla più vicina tra quelle che vengono prima nell'ordine.
	for k in range(1, len(ZONE)):
		_, x1, y1, _ = ZONE[k]
		_, x0, y0, _ = min(ZONE[:k], key=lambda z: (z[1] - x1) ** 2 + (z[2] - y1) ** 2)
		a = np.array([x0 * LARGHEZZA, y0 * ALTEZZA])
		b = np.array([x1 * LARGHEZZA, y1 * ALTEZZA])
		normale = np.array([-(b - a)[1], (b - a)[0]]) / max(np.linalg.norm(b - a), 1.0)
		curva = a + (b - a) * 0.5 + normale * np.linalg.norm(b - a) * 0.12
		punti = [(1 - t) ** 2 * a + 2 * (1 - t) * t * curva + t ** 2 * b for t in np.linspace(0.16, 0.84, 22)]
		for p0, p1 in zip(punti[0::2], punti[1::2]):
			disegno.line([tuple(p0), tuple(p1)], fill=(52, 40, 30), width=4)
			disegno.line([tuple(p0), tuple(p1)], fill=(232, 214, 176), width=2)

	# Rosa dei venti in basso a sinistra.
	cx, cy, r = 210, ALTEZZA - 90, 40
	for angolo, lungo in [(0, 1.0), (90, 0.7), (180, 0.7), (270, 0.7), (45, 0.45), (135, 0.45), (225, 0.45), (315, 0.45)]:
		a = math.radians(angolo - 90)
		px, py = cx + math.cos(a) * r * lungo, cy + math.sin(a) * r * lungo
		lx, ly = cx + math.cos(a + math.pi / 2) * 7, cy + math.sin(a + math.pi / 2) * 7
		rx, ry = cx + math.cos(a - math.pi / 2) * 7, cy + math.sin(a - math.pi / 2) * 7
		disegno.polygon([(px, py), (lx, ly), (cx, cy)], fill=(226, 238, 242))
		disegno.polygon([(px, py), (rx, ry), (cx, cy)], fill=(95, 170, 186))
	disegno.ellipse([cx - r - 6, cy - r - 6, cx + r + 6, cy + r + 6], outline=(95, 214, 230), width=2)

	# Vignetta: bordi più scuri, come una vecchia carta.
	dist = np.sqrt(((u - 0.5) * 1.15) ** 2 + ((v - 0.5) * 1.4) ** 2)
	scuro = np.clip(1.0 - (dist - 0.35) * 1.1, 0.45, 1.0)
	finale = np.asarray(figura, dtype=np.float64) * scuro[..., None]
	Image.fromarray(np.clip(finale, 0, 255).astype(np.uint8)).save(USCITA, optimize=True)
	print("mappa del mondo:", os.path.normpath(USCITA))


if __name__ == "__main__":
	main()
