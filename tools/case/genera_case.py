#!/usr/bin/env python3
"""Case dell'accampamento fatte in casa: una casa intera per modello, non più muri e tetti a moduli.

Sostituiscono i pezzi del Medieval Village MegaKit (muri, angoli, porta, finestre, imposte, tetto, comignolo)
e il braciere di Poly Haven; due pezzi in più servono alle rovine della valle (muro crollato, trave). Stessa ricetta degli oggetti (tools/oggetti/genera_oggetti.py): texture disegnate
da codice in un solo atlante, forme costruite con Blender usato come modulo Python.

Ogni casa è una mesh sola con un solo materiale: zoccolo di pietra, muri a graticcio, porta, finestre con le
imposte aperte, tetto di scandole e comignolo. I vetri sono un modello a parte (`vetro.gltf`, materiale
`WindowGlass`) che `accampamento.gd` appoggia nelle finestre: il gioco gli dà la luce calda di casa.

In coordinate di Blender la casa è larga 4 m lungo X, lunga lungo Y, e la porta guarda -Y (in Godot +Z).

Uso:  python3 tools/case/genera_case.py   (riscrive i file in assets/models/villaggio/)
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "natura"))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "oggetti"))
from genera_natura import Forma, _unita, esporta  # noqa: E402
from genera_oggetti import _assi, blocco  # noqa: E402

RADICE = Path(__file__).resolve().parents[2] / "assets" / "models"
CARTELLA = RADICE / "villaggio"
ATLANTE = "case_nostre.png"
LATO = 512
M = 0.01
INTONACO = (0.0 + M, 0.5 + M, 0.5 - M, 1.0 - M)    # intonaco chiaro, macchiato
PIETRA = (0.5 + M, 0.5 + M, 1.0 - M, 1.0 - M)      # pietre a corsi irregolari
SCANDOLE = (0.0 + M, 0.0 + M, 0.5 - M, 0.5 - M)    # scandole di legno, la gronda in basso
TRAVI = (0.5 + M, 0.0 + M, 0.75 - M, 0.5 - M)      # legno scuro delle travi
PORTA = (0.75 + M, 0.0 + M, 1.0 - M, 0.5 - M)      # assi della porta con le bandelle di ferro

MEZZA = 2.0     # mezza larghezza della casa
MURO = 3.0      # altezza dei muri
COLMO = 5.2     # altezza del colmo
ZOCCOLO = 0.8   # altezza dello zoccolo di pietra
GRONDA = 0.7   # sporgenza del tetto ai lati
FRONTE = 0.4    # sporgenza del tetto sui timpani
PIEGA = 0.5    # larghezza del tratto più ripido verso la gronda
PENDENZA_GRONDA = 1.5


# ---------------------------------------------------------------- atlante

def _morbido(rng: np.random.Generator, alto: int, largo: int, grana: int) -> np.ndarray:
	"""Rumore morbido tra 0 e 1."""
	piccolo = rng.integers(0, 255, (max(2, alto // grana), max(2, largo // grana)), dtype=np.uint8)
	return np.asarray(Image.fromarray(piccolo).resize((largo, alto), Image.BICUBIC)).astype(np.float64) / 255


def _intonaco(rng: np.random.Generator, lato: int) -> np.ndarray:
	macchie = _morbido(rng, lato, lato, 48)
	fini = _morbido(rng, lato, lato, 6)
	v = np.linspace(0, 1, lato)[:, None]  # 0 in alto
	# più sporco in basso, dove schizza il fango, e sotto la gronda
	sporco = np.clip((v - 0.7) * 2.2, 0, 1) * 0.16 + np.clip((0.1 - v) * 5, 0, 1) * 0.08
	valore = 0.78 + 0.16 * (macchie - 0.5) + 0.07 * (fini - 0.5) - sporco + rng.normal(0, 0.012, (lato, lato))
	return np.clip(valore, 0, 1)[..., None] * np.array((1.0, 0.93, 0.8))


def _pietre(rng: np.random.Generator, lato: int) -> np.ndarray:
	"""Pietre squadrate alla buona, a corsi: ognuna col suo tono, malta scura nei giunti. Si ripete in orizzontale."""
	rgb = np.zeros((lato, lato, 3))
	corsi = 4
	alto = lato / corsi
	y, x = np.mgrid[0:lato, 0:lato]
	fini = _morbido(rng, lato, lato, 5)
	for c in range(corsi):
		inizio = rng.uniform(0, 30)
		bordi = [inizio]
		while bordi[-1] < lato + inizio:
			bordi.append(bordi[-1] + rng.uniform(46, 92))
		for i in range(len(bordi) - 1):
			tono = rng.uniform(0.42, 0.66)
			caldo = rng.uniform(-0.03, 0.03)
			colore = np.array((tono + 0.015 + caldo, tono + 0.005, tono + 0.01 - caldo))
			x0, x1 = bordi[i], bordi[i + 1]
			xs = (x - x0) % lato
			larga = x1 - x0
			dentro = (xs < larga) & (y >= c * alto) & (y < (c + 1) * alto)
			# distanza dal bordo della pietra: giunto scuro e spigolo arrotondato
			d = np.minimum(np.minimum(xs, larga - xs), np.minimum(y - c * alto, (c + 1) * alto - y))
			luce = np.clip(d / 7.0, 0, 1)
			sopra = np.clip(1 - (y - c * alto) / 10.0, 0, 1) * 0.08
			pezzo = colore[None, None, :] * (0.38 + 0.62 * luce + sopra + 0.12 * (fini - 0.5))[..., None]
			rgb[dentro] = pezzo[dentro]
	return rgb


def _scandole(rng: np.random.Generator, lato: int) -> np.ndarray:
	"""Scandole di legno a file sfalsate: ognuna col suo tono, in ombra sotto la fila di sopra."""
	rgb = np.zeros((lato, lato, 3))
	file = 8
	alto = lato / file
	y, x = np.mgrid[0:lato, 0:lato]
	venature = np.asarray(Image.fromarray(rng.integers(0, 255, (lato // 24, lato), dtype=np.uint8)).resize((lato, lato), Image.BICUBIC)).astype(np.float64) / 255
	for f in range(file):
		bordi = [rng.uniform(-20, 0)]
		while bordi[-1] < lato:
			bordi.append(bordi[-1] + rng.uniform(20, 36))
		for i in range(len(bordi) - 1):
			tono = rng.uniform(0.55, 1.0)
			dentro = (x >= bordi[i]) & (x < bordi[i + 1]) & (y >= f * alto) & (y < (f + 1) * alto)
			giu = (y - f * alto) / alto  # 0 in cima alla fila (sotto la fila di sopra), 1 al bordo libero
			fessura = np.clip(1 - np.minimum(x - bordi[i], bordi[i + 1] - x) / 1.6, 0, 1)
			valore = tono * (0.55 + 0.45 * np.clip(giu * 2.2, 0, 1)) + 0.16 * (venature - 0.5) - 0.45 * fessura - 0.3 * np.clip((giu - 0.93) * 14, 0, 1)
			pezzo = np.array((0.2, 0.16, 0.14)) + (np.array((0.5, 0.41, 0.33)) - np.array((0.2, 0.16, 0.14))) * np.clip(valore, 0, 1)[..., None]
			rgb[dentro] = pezzo[dentro]
	return rgb


def _porta(rng: np.random.Generator, alto: int, largo: int) -> np.ndarray:
	"""Porta di assi verticali con due bandelle di ferro e l'anello."""
	quadro = _assi(rng, alto, 5, True, (0.5, 0.36, 0.24), (0.15, 0.1, 0.07))
	rgb = np.asarray(Image.fromarray((np.clip(quadro, 0, 1) * 255).astype(np.uint8)).resize((largo, alto), Image.LANCZOS)).astype(np.float64) / 255
	y, x = np.mgrid[0:alto, 0:largo]
	for quota in (0.22, 0.76):
		fascia = (np.abs(y - quota * alto) < 7) & (x < largo * 0.82)
		rgb[fascia] = np.array((0.2, 0.2, 0.22)) * (0.8 + 0.4 * rng.random((alto, largo)))[fascia][:, None]
		for cx in np.linspace(largo * 0.1, largo * 0.72, 4):
			rgb[np.hypot(x - cx, y - quota * alto) < 3] = (0.5, 0.5, 0.53)
	anello = np.abs(np.hypot(x - largo * 0.8, y - alto * 0.5) - 9) < 2.5
	rgb[anello] = (0.22, 0.22, 0.24)
	return rgb


def atlante() -> None:
	rng = np.random.default_rng(21)
	meta, quarto = LATO // 2, LATO // 4
	tela = np.zeros((LATO, LATO, 3))
	tela[0:meta, 0:meta] = _intonaco(rng, meta)
	tela[0:meta, meta:LATO] = _pietre(rng, meta)
	tela[meta:LATO, 0:meta] = _scandole(rng, meta)
	travi = _assi(rng, meta, 3, True, (0.4, 0.29, 0.2), (0.12, 0.085, 0.06))
	tela[meta:LATO, meta:meta + quarto] = np.asarray(Image.fromarray((np.clip(travi, 0, 1) * 255).astype(np.uint8)).resize((quarto, meta), Image.LANCZOS)).astype(np.float64) / 255
	tela[meta:LATO, meta + quarto:LATO] = _porta(rng, meta, quarto)
	# cenere e carboni del falò: un angolo del riquadro delle travi che le travi non usano (u oltre 0,6)
	lato_c = quarto * 2 // 5
	carbone = 0.07 + 0.1 * _morbido(rng, lato_c, lato_c, 3)
	tizzoni = _morbido(rng, lato_c, lato_c, 4) > 0.8
	pezzo = carbone[..., None] * np.array((1.0, 0.95, 0.95))
	pezzo[tizzoni] = (0.55, 0.2, 0.06)
	tela[LATO - lato_c:LATO, meta + quarto - lato_c:meta + quarto] = pezzo
	Image.fromarray((np.clip(tela, 0, 1) * 255).astype(np.uint8)).save(CARTELLA / ATLANTE, optimize=True)


# ---------------------------------------------------------------- forme

def _uv(riquadro: tuple, u: float, v: float) -> tuple:
	return (riquadro[0] + (riquadro[2] - riquadro[0]) * u, riquadro[1] + (riquadro[3] - riquadro[1]) * v)


def quadro(forma: Forma, angoli: list, riquadro: tuple, u0: float = 0.0, v0: float = 0.0, u1: float = 1.0, v1: float = 1.0) -> None:
	"""Faccia a quattro angoli (antiorari visti da fuori): in basso a sinistra, in basso a destra, in alto a destra, in alto a sinistra."""
	forma.faccia([forma.vertice(p) for p in angoli], [_uv(riquadro, u0, v0), _uv(riquadro, u1, v0), _uv(riquadro, u1, v1), _uv(riquadro, u0, v1)])


def trave(forma: Forma, da: tuple, a: tuple, mezza_a: float, mezza_b: float = 0.0, riquadro: tuple = TRAVI, teste: bool = True) -> None:
	"""Trave squadrata tra due punti qualsiasi."""
	p0, p1 = np.array(da, dtype=float), np.array(a, dtype=float)
	asse = p1 - p0
	lunga = float(np.linalg.norm(asse))
	giro = math.atan2(asse[1], asse[0]) if math.hypot(asse[0], asse[1]) > 1e-6 else 0.0
	piega = math.atan2(math.hypot(asse[0], asse[1]), asse[2])
	blocco(forma, tuple((p0 + p1) / 2), (mezza_a, mezza_b or mezza_a, lunga / 2), riquadro, giro, piega, senza=() if teste else ("su", "giu"), larga_u=0.33)


def _parete(forma: Forma, da: np.ndarray, a: np.ndarray, fuori: np.ndarray, z0: float, z1: float, riquadro: tuple, passo: float = 2.0, v0: float = 0.0, v1: float = 1.0) -> None:
	"""Parete verticale da `da` ad `a` (visti da fuori, da sinistra a destra), a tratti di `passo` metri."""
	lunga = float(np.linalg.norm(a - da))
	tratti = max(1, round(lunga / passo))
	for i in range(tratti):
		p0 = da + (a - da) * (i / tratti)
		p1 = da + (a - da) * ((i + 1) / tratti)
		quadro(forma, [(p0[0], p0[1], z0), (p1[0], p1[1], z0), (p1[0], p1[1], z1), (p0[0], p0[1], z1)], riquadro, 0.0, v0, 1.0, v1)


def _finestra(forma: Forma, centro: np.ndarray, lungo: np.ndarray, fuori: np.ndarray) -> None:
	"""Finestra: telaio in rilievo, croce di listelli, davanzale e due imposte aperte. Il vetro lo mette il gioco."""
	su = np.array([0.0, 0.0, 1.0])
	mezza_l, mezza_a, quota = 0.55, 0.5, 1.8
	c = centro + su * quota + fuori * 0.05
	for verso in (-1, 1):
		trave(forma, c + lungo * verso * mezza_l - su * mezza_a, c + lungo * verso * mezza_l + su * mezza_a, 0.05, teste=False)
		trave(forma, c - lungo * (mezza_l + 0.05) + su * verso * mezza_a, c + lungo * (mezza_l + 0.05) + su * verso * mezza_a, 0.05)
		# imposta aperta: un pannello di assi appoggiato al muro, appena storto
		p = c + lungo * verso * (mezza_l + 0.36) + fuori * 0.03
		giro = math.atan2(lungo[1], lungo[0]) + verso * 0.12
		blocco(forma, tuple(p), (0.27, 0.025, mezza_a + 0.02), PORTA, giro, larga_u=0.8)
	trave(forma, c - su * mezza_a, c + su * mezza_a, 0.022, teste=False)
	trave(forma, c - lungo * mezza_l, c + lungo * mezza_l, 0.022, teste=False)
	trave(forma, c - lungo * (mezza_l + 0.12) - su * (mezza_a + 0.06) + fuori * 0.05, c + lungo * (mezza_l + 0.12) - su * (mezza_a + 0.06) + fuori * 0.05, 0.035, 0.07)


def casa(lunga: float, finestre_ai_lati: bool) -> Forma:
	"""Casa a graticcio larga 4 m e lunga `lunga`: zoccolo di pietra, intonaco tra le travi, tetto di scandole."""
	forma = Forma()
	hx, hy = MEZZA, lunga / 2
	angoli = [np.array(p, dtype=float) for p in ((-hx, -hy), (hx, -hy), (hx, hy), (-hx, hy))]
	spinte = [np.array(p, dtype=float) for p in ((0, -1), (1, 0), (0, 1), (-1, 0))]
	sp = 0.05  # quanto sporgono zoccolo e travi dall'intonaco
	for i in range(4):
		a, b, fuori = angoli[i], angoli[(i + 1) % 4], spinte[i]
		lungo = _unita(np.append(b - a, 0.0))[:2]
		# zoccolo di pietra, con il suo bordo in cima
		_parete(forma, a + fuori * sp - lungo * sp, b + fuori * sp + lungo * sp, fuori, 0.0, ZOCCOLO, PIETRA, 2.0, 0.5, 1.0)
		quadro(forma, [tuple(np.append(a + fuori * sp, ZOCCOLO)), tuple(np.append(b + fuori * sp, ZOCCOLO)), tuple(np.append(b, ZOCCOLO)), tuple(np.append(a, ZOCCOLO))], PIETRA, 0.0, 0.92, 1.0, 1.0)
		# intonaco
		_parete(forma, a, b, fuori, ZOCCOLO, MURO, INTONACO)
		# travi: montanti ogni due metri, corrente sopra lo zoccolo e sotto la gronda
		lato = float(np.linalg.norm(b - a))
		tratti = round(lato / 2.0)
		for k in range(tratti + 1):
			p = a + (b - a) * (k / tratti) + fuori * 0.02
			if 0 < k < tratti:
				trave(forma, (p[0], p[1], ZOCCOLO), (p[0], p[1], MURO), 0.075, 0.06, teste=False)
		for quota in (ZOCCOLO + 0.07, MURO - 0.08):
			pa, pb = a + fuori * 0.02, b + fuori * 0.02
			trave(forma, (pa[0], pa[1], quota), (pb[0], pb[1], quota), 0.075, 0.06, teste=False)
		# saette: una per lato lungo a ogni capo, due sul retro
		if i in (1, 3) or i == 2:
			for capo in (0, 1):
				p0 = a + (b - a) * (0.03 if capo == 0 else 0.97) + fuori * 0.03
				p1 = a + (b - a) * ((0.8 / lato) if capo == 0 else 1 - 0.8 / lato) + fuori * 0.03
				trave(forma, (p0[0], p0[1], MURO - 0.2), (p1[0], p1[1], ZOCCOLO + 0.15), 0.055, 0.04, teste=False)
	# pali d'angolo: pezzi interi da terra alla gronda
	for a in angoli:
		trave(forma, (a[0] * 1.01, a[1] * (1 + 0.02 / hy), 0.0), (a[0] * 1.01, a[1] * (1 + 0.02 / hy), MURO), 0.1, teste=False)
	# timpani: intonaco fino al colmo, monaco e catena
	for verso in (-1, 1):
		y = verso * hy
		ordine = [(-hx, y, MURO), (hx, y, MURO), (0.0, y, COLMO)] if verso < 0 else [(hx, y, MURO), (-hx, y, MURO), (0.0, y, COLMO)]
		forma.faccia([forma.vertice(p) for p in ordine], [_uv(INTONACO, 0, 0.3), _uv(INTONACO, 1, 0.3), _uv(INTONACO, 0.5, 1.0)])
		trave(forma, (0.0, y + verso * 0.02, MURO), (0.0, y + verso * 0.02, COLMO - 0.25), 0.07, 0.05, teste=False)
		trave(forma, (-1.0, y + verso * 0.02, MURO + 1.05), (1.0, y + verso * 0.02, MURO + 1.05), 0.06, 0.05, teste=False)
	# porta sul davanti, a destra: stipiti, architrave, battente incassato
	fronte = -hy
	px = 1.0
	quadro(forma, [(px - 0.5, fronte - 0.03, 0.0), (px + 0.5, fronte - 0.03, 0.0), (px + 0.5, fronte - 0.03, 2.05), (px - 0.5, fronte - 0.03, 2.05)], PORTA)
	for verso in (-1, 1):
		trave(forma, (px + verso * 0.57, fronte - 0.05, 0.0), (px + verso * 0.57, fronte - 0.05, 2.1), 0.075, 0.07, teste=False)
	trave(forma, (px - 0.72, fronte - 0.05, 2.14), (px + 0.72, fronte - 0.05, 2.14), 0.08, 0.075)
	blocco(forma, (px, fronte - 0.22, 0.06), (0.62, 0.2, 0.06), PIETRA, senza=("giu", "y+"), larga_u=0.5)
	# finestre: una accanto alla porta e, nelle case lunghe, una a metà di ogni fianco
	_finestra(forma, np.array([-1.0, fronte, 0.0]), np.array([1.0, 0.0, 0.0]), np.array([0.0, -1.0, 0.0]))
	if finestre_ai_lati:
		y = (lunga / 2.0 // 2.0) * 2.0 - hy + 1.0
		_finestra(forma, np.array([hx, -y, 0.0]), np.array([0.0, 1.0, 0.0]), np.array([1.0, 0.0, 0.0]))
		_finestra(forma, np.array([-hx, -y, 0.0]), np.array([0.0, -1.0, 0.0]), np.array([-1.0, 0.0, 0.0]))
	# tetto: due falde di scandole che sporgono, tavole di bordo sui timpani e colmo. L'ultimo tratto verso la
	# gronda è più ripido: lì la neve del gioco scivola via e si vedono le scandole.
	pendenza = (COLMO - MURO) / hx
	gronda_x = hx + GRONDA
	piega_x = gronda_x - PIEGA
	piega_z = MURO - (piega_x - hx) * pendenza + 0.2
	gronda_z = piega_z - PIEGA * PENDENZA_GRONDA
	colmo_z = COLMO + 0.2
	y0, y1 = -hy - FRONTE, hy + FRONTE
	tratti = max(2, round((y1 - y0) / 2.4))
	for verso in (-1, 1):
		for i in range(tratti):
			ya, yb = y0 + (y1 - y0) * i / tratti, y0 + (y1 - y0) * (i + 1) / tratti
			if verso < 0:
				ya, yb = yb, ya
			gx, px_ = verso * gronda_x, verso * piega_x
			quadro(forma, [(px_, ya, piega_z), (px_, yb, piega_z), (0.0, yb, colmo_z), (0.0, ya, colmo_z)], SCANDOLE, 0, 0.25, 1, 1)
			quadro(forma, [(gx, ya, gronda_z), (gx, yb, gronda_z), (px_, yb, piega_z), (px_, ya, piega_z)], SCANDOLE, 0, 0, 1, 0.25)
			quadro(forma, [(gx, ya, gronda_z - 0.1), (gx, yb, gronda_z - 0.1), (gx, yb, gronda_z), (gx, ya, gronda_z)], TRAVI, 0, 0, 0.3, 1)
		for y in (y0, y1):
			trave(forma, (verso * piega_x, y, piega_z - 0.08), (0.0, y, colmo_z - 0.08), 0.04, 0.13)
			trave(forma, (verso * gronda_x, y, gronda_z - 0.08), (verso * piega_x, y, piega_z - 0.08), 0.04, 0.13)
		# sotto la gronda: una tavola scura, si vede dal lato in ombra
		if verso > 0:
			quadro(forma, [(gronda_x, y1, gronda_z - 0.1), (gronda_x, y0, gronda_z - 0.1), (hx, y0, MURO - 0.02), (hx, y1, MURO - 0.02)], TRAVI, 0, 0, 0.3, 1)
		else:
			quadro(forma, [(-gronda_x, y0, gronda_z - 0.1), (-gronda_x, y1, gronda_z - 0.1), (-hx, y1, MURO - 0.02), (-hx, y0, MURO - 0.02)], TRAVI, 0, 0, 0.3, 1)
	trave(forma, (0.0, y0 - 0.03, colmo_z + 0.01), (0.0, y1 + 0.03, colmo_z + 0.01), 0.1, 0.07)
	# comignolo di pietra, sul retro a destra: esce dalla falda
	cx, cy = 0.9, hy - 1.5
	base = MURO + (hx - cx - 0.4) * pendenza
	cima = COLMO + 0.75
	m = 0.36
	lati = [((cx - m, cy - m), (cx + m, cy - m)), ((cx + m, cy - m), (cx + m, cy + m)), ((cx + m, cy + m), (cx - m, cy + m)), ((cx - m, cy + m), (cx - m, cy - m))]
	for (ax, ay), (bx, by) in lati:
		quadro(forma, [(ax, ay, base), (bx, by, base), (bx, by, cima), (ax, ay, cima)], PIETRA, 0.0, 0.0, 0.42, 1.0)
	blocco(forma, (cx, cy, cima + 0.06), (m + 0.07, m + 0.07, 0.07), PIETRA, senza=("giu",), larga_u=0.4)
	return forma


def vetro() -> Forma:
	"""Il vetro di una finestra: un riquadro solo, a cui il gioco dà la luce calda (materiale `WindowGlass`)."""
	forma = Forma()
	quadro(forma, [(-0.55, 0.0, -0.5), (0.55, 0.0, -0.5), (0.55, 0.0, 0.5), (-0.55, 0.0, 0.5)], INTONACO, 0.4, 0.4, 0.6, 0.6)
	return forma


def braciere() -> Forma:
	"""Cerchio di pietre del falò: dodici pietre tonde, ognuna diversa, appoggiate una all'altra. 1,45 m."""
	rng = random.Random(12)
	forma = Forma()
	quante = 9
	for k in range(quante):
		a = k / quante * math.tau + rng.uniform(-0.05, 0.05)
		r = 0.56 + rng.uniform(-0.03, 0.03)
		lunga, larga, alta = rng.uniform(0.2, 0.25), rng.uniform(0.15, 0.19), rng.uniform(0.24, 0.34)
		centro = np.array([r * math.cos(a), r * math.sin(a), alta * 0.42])
		tang = np.array([-math.sin(a), math.cos(a), 0.0])
		rad = np.array([math.cos(a), math.sin(a), 0.0])
		su = np.array([0.0, 0.0, 1.0])
		# pietra: tre anelli di sei punti (base larga, pancia, cima stretta) più il punto in cima
		anelli = []
		for quota, largo in ((-0.42, 0.92), (0.1, 1.0), (0.48, 0.62)):
			riga = []
			for j in range(6):
				b = j / 6 * math.tau
				storto = 1.0 + rng.uniform(-0.12, 0.12)
				riga.append(forma.vertice(centro + (rad * math.cos(b) * larga + tang * math.sin(b) * lunga) * largo * storto + su * quota * alta))
			anelli.append(riga)
		u0 = rng.uniform(0.0, 0.6)
		v0 = rng.uniform(0.0, 0.6)
		for i in range(2):
			for j in range(6):
				j2 = (j + 1) % 6
				forma.faccia((anelli[i][j], anelli[i][j2], anelli[i + 1][j2], anelli[i + 1][j]), (_uv(PIETRA, u0 + 0.05 * j, v0 + 0.1 * i), _uv(PIETRA, u0 + 0.05 * (j + 1), v0 + 0.1 * i), _uv(PIETRA, u0 + 0.05 * (j + 1), v0 + 0.1 * (i + 1)), _uv(PIETRA, u0 + 0.05 * j, v0 + 0.1 * (i + 1))))
		cima = forma.vertice(centro + su * 0.58 * alta)
		for j in range(6):
			forma.faccia((anelli[2][j], anelli[2][(j + 1) % 6], cima), (_uv(PIETRA, u0, v0 + 0.2), _uv(PIETRA, u0 + 0.05, v0 + 0.2), _uv(PIETRA, u0 + 0.025, v0 + 0.25)))
	# cenere e tizzoni al centro: un disco scuro appena sopra il suolo
	LATI = 10
	mezzo = forma.vertice((0, 0, 0.035))
	bordo = [forma.vertice((0.46 * math.cos(k / LATI * math.tau), 0.46 * math.sin(k / LATI * math.tau), 0.02)) for k in range(LATI)]
	for k in range(LATI):
		forma.faccia((bordo[k], bordo[(k + 1) % LATI], mezzo), (_uv(TRAVI, 0.66, 0.03), _uv(TRAVI, 0.94, 0.03), _uv(TRAVI, 0.8, 0.17)))
	return forma


def muro_rudere() -> Forma:
	"""Tratto di muro di pietra crollato, per le rovine: largo 2 m, spesso 0,45, con la cima rotta a scalini storti."""
	rng = random.Random(31)
	forma = Forma()
	mezza = 0.225
	FASCIA = 1.5
	# scalini: (da x, a x, altezza); tra uno e l'altro una faccia verticale di pietra
	scalini = [(-1.0, -0.5, 2.3), (-0.5, 0.15, 3.0), (0.15, 0.6, 2.55), (0.6, 1.0, 1.7)]
	storti = [rng.uniform(-0.025, 0.025) for _ in range(len(scalini) + 1)]
	for i, (xa, xb, alta) in enumerate(scalini):
		sa, sb = storti[i], storti[i + 1]
		ua, ub = (xa + 1.0) / 2.0, (xb + 1.0) / 2.0
		# due fasce in altezza, così le pietre restano grandi come quelle dello zoccolo delle case
		for z0, z1 in ((0.0, FASCIA), (FASCIA, alta)):
			v1 = (z1 - z0) / FASCIA
			quadro(forma, [(xa, -mezza + sa, z0), (xb, -mezza + sb, z0), (xb, -mezza + sb, z1), (xa, -mezza + sa, z1)], PIETRA, ua, 0.0, ub, v1)
			quadro(forma, [(xb, mezza + sb, z0), (xa, mezza + sa, z0), (xa, mezza + sa, z1), (xb, mezza + sb, z1)], PIETRA, 1 - ub, 0.0, 1 - ua, v1)
		quadro(forma, [(xa, -mezza + sa, alta), (xb, -mezza + sb, alta), (xb, mezza + sb, alta), (xa, mezza + sa, alta)], PIETRA, ua, 0.5, ub, 0.62)
		if i + 1 < len(scalini):
			altra = scalini[i + 1][2]
			giu, su = min(alta, altra), max(alta, altra)
			angoli = [(xb, -mezza + sb, giu), (xb, mezza + sb, giu), (xb, mezza + sb, su), (xb, -mezza + sb, su)]
			if altra > alta:
				angoli = [angoli[1], angoli[0], angoli[3], angoli[2]]
			quadro(forma, angoli, PIETRA, 0.0, (giu - FASCIA) / FASCIA, 0.22, (su - FASCIA) / FASCIA)
	punti = [(-1.0, scalini[0][2], storti[0]), (1.0, scalini[-1][2], storti[-1])]
	# le due teste
	for (x, alta, s), verso in ((punti[0], -1), (punti[-1], 1)):
		angoli = [(x, mezza + s, 0.0), (x, -mezza + s, 0.0), (x, -mezza + s, alta), (x, mezza + s, alta)]
		if verso > 0:
			angoli = [angoli[1], angoli[0], angoli[3], angoli[2]]
		forma.faccia([forma.vertice(p) for p in angoli], [_uv(PIETRA, 0.0, 0.0), _uv(PIETRA, 0.22, 0.0), _uv(PIETRA, 0.22, alta / 3.0), _uv(PIETRA, 0.0, alta / 3.0)])
	return forma


def trave_rudere() -> Forma:
	"""Palo d'angolo rimasto in piedi tra le rovine: un pezzo solo, appena rastremato e spezzato in cima."""
	forma = Forma()
	trave(forma, (0.0, 0.0, 0.0), (0.03, 0.02, 2.9), 0.1)
	return forma


def main() -> None:
	atlante()
	esporta("casa_piccola", casa(4.0, False), "Case_Nostre", ATLANTE, False, 40.0, CARTELLA)
	esporta("casa_lunga", casa(8.0, True), "Case_Nostre", ATLANTE, False, 40.0, CARTELLA)
	esporta("vetro", vetro(), "WindowGlass", ATLANTE, False, 40.0, CARTELLA)
	esporta("braciere", braciere(), "Case_Nostre", ATLANTE, False, 60.0, CARTELLA)
	esporta("muro_rudere", muro_rudere(), "Case_Nostre", ATLANTE, False, 40.0, CARTELLA)
	esporta("trave_rudere", trave_rudere(), "Case_Nostre", ATLANTE, False, 40.0, CARTELLA)


if __name__ == "__main__":
	main()
