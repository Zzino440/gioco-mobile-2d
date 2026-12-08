#!/usr/bin/env python3
"""Oggetti fatti in casa: cassa, barile e sacco, con un solo atlante di colore condiviso.

Sostituiscono cassa, barile e sacco del Fantasy Props MegaKit e la cassa del Medieval Village MegaKit.
Stessa ricetta della natura (tools/natura/genera_natura.py): texture disegnate da codice, forme costruite
con Blender usato come modulo Python. Un solo materiale per tutti: nell'accampamento finiscono in una
sola chiamata di disegno.

Uso:  python3 tools/oggetti/genera_oggetti.py   (riscrive i file in assets/models/oggetti/)
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "natura"))
from genera_natura import Forma, _unita, esporta  # noqa: E402

CARTELLA = Path(__file__).resolve().parents[2] / "assets" / "models" / "oggetti"
ATLANTE = "oggetti_nostri.png"
LATO = 512
# Riquadri dell'atlante in coordinate UV (u0, v0, u1, v1), v = 0 in basso. Un margine evita le sbavature.
M = 0.012
ASSI = (0.0 + M, 0.5 + M, 0.5 - M, 1.0 - M)       # assi di legno verticali
TELA = (0.5 + M, 0.75 + M, 1.0 - M, 1.0 - M)      # tela di sacco
STOFFA = (0.5 + M, 0.5 + M, 1.0 - M, 0.75 - M)    # stoffa tinta di rosso scuro, con l'orlo chiaro: stendardi e tende
FERRO = (0.0 + M, 0.0 + M, 0.5 - M, 0.25 - M)     # ferro battuto
CORDA = (0.0 + M, 0.25 + M, 0.5 - M, 0.5 - M)     # corda ritorta
COPERCHIO = (0.5 + M, 0.0 + M, 1.0 - M, 0.5 - M)  # assi viste di testa: coperchi e fondi


# ---------------------------------------------------------------- atlante

def _grana(rng: np.random.Generator, alto: int, largo: int, lungo_v: bool) -> np.ndarray:
	"""Venature del legno: rumore molto allungato nel verso dell'asse, tra -1 e 1."""
	base = rng.normal(0, 1, (alto // 32 + 2, largo)) if lungo_v else rng.normal(0, 1, (alto, largo // 32 + 2))
	immagine = Image.fromarray(((np.clip(base, -2, 2) + 2) * 63).astype(np.uint8)).resize((largo, alto), Image.BICUBIC)
	campo = np.asarray(immagine).astype(np.float64) / 126 - 1
	return campo


def _assi(rng: np.random.Generator, lato: int, quante: int, verticali: bool, chiaro: tuple, scuro: tuple) -> np.ndarray:
	"""Assi accostate: ognuna col suo tono, venature, fessure scure tra una e l'altra, due chiodi per asse."""
	grana = _grana(rng, lato, lato, verticali)
	fine = rng.normal(0, 1, (lato, lato)) * 0.05
	lungo = np.arange(lato)
	passo = lato / quante
	indice = np.minimum((lungo / passo).astype(int), quante - 1)
	toni = rng.uniform(-0.12, 0.12, quante)[indice]
	dentro = (lungo % passo) / passo
	fessura = np.clip(1 - np.minimum(dentro, 1 - dentro) * passo / 2.2, 0, 1)
	spigolo = np.clip(1 - np.abs(np.minimum(dentro, 1 - dentro) * passo - 4.0) / 2.0, 0, 1)
	if verticali:
		toni, fessura, spigolo = toni[None, :], fessura[None, :], spigolo[None, :]
	else:
		toni, fessura, spigolo = toni[:, None], fessura[:, None], spigolo[:, None]
	valore = 0.55 + toni + 0.22 * grana + fine + 0.07 * spigolo - 0.5 * fessura
	rgb = np.array(scuro) + (np.array(chiaro) - np.array(scuro)) * np.clip(valore, 0, 1)[..., None]
	# chiodi: un punto scuro con un riflesso, vicino ai due capi di ogni asse
	y, x = np.mgrid[0:lato, 0:lato]
	for i in range(quante):
		for capo in (0.08, 0.92):
			a, b = (i + 0.5) * passo, capo * lato
			cx, cy = (a, b) if verticali else (b, a)
			d = np.hypot(x - cx, y - cy)
			rgb[d < 3.2] = (0.16, 0.15, 0.15)
			rgb[np.hypot(x - cx + 1, y - cy + 1) < 1.2] = (0.42, 0.42, 0.44)
	return rgb


def _tela(rng: np.random.Generator, lato: int) -> np.ndarray:
	"""Tela di sacco: trama e ordito a fili grossi, irregolari, con macchie di sporco."""
	y, x = np.mgrid[0:lato, 0:lato]
	storto = np.asarray(Image.fromarray(rng.integers(0, 255, (8, 8), dtype=np.uint8)).resize((lato, lato), Image.BICUBIC)).astype(np.float64) / 255
	trama = 0.5 + 0.5 * np.sin((x + storto * 6) * math.tau / 4.0)
	ordito = 0.5 + 0.5 * np.sin((y + storto.T * 6) * math.tau / 4.0)
	intreccio = np.where(((x // 4) + (y // 4)) % 2 == 0, trama, ordito)
	macchie = np.asarray(Image.fromarray(rng.integers(0, 255, (6, 6), dtype=np.uint8)).resize((lato, lato), Image.BICUBIC)).astype(np.float64) / 255
	# pieghe verticali morbide: la tela piena fa le grinze dall'alto in basso
	pieghe = np.sin(x * math.tau / lato * 7 + storto * 3.0) * np.clip(y / lato * 1.4, 0.25, 1.0)
	valore = 0.52 + 0.13 * (intreccio - 0.5) + 0.22 * (macchie - 0.5) + 0.07 * pieghe + rng.normal(0, 0.025, (lato, lato))
	return np.array((0.36, 0.29, 0.2)) + (np.array((0.74, 0.64, 0.47)) - np.array((0.36, 0.29, 0.2))) * np.clip(valore, 0, 1)[..., None]


def _ferro(rng: np.random.Generator, alto: int, largo: int) -> np.ndarray:
	"""Ferro battuto scuro: martellature, bordi consumati più chiari, un po' di ruggine, borchie."""
	colpi = np.asarray(Image.fromarray(rng.integers(0, 255, (alto // 8, largo // 8), dtype=np.uint8)).resize((largo, alto), Image.BICUBIC)).astype(np.float64) / 255
	ruggine = np.asarray(Image.fromarray(rng.integers(0, 255, (alto // 20 + 1, largo // 20 + 1), dtype=np.uint8)).resize((largo, alto), Image.BICUBIC)).astype(np.float64) / 255
	v = np.linspace(0, 1, alto)[:, None]
	bordo = np.clip(1 - np.minimum(v, 1 - v) * 9, 0, 1)
	valore = 0.3 + 0.16 * (colpi - 0.5) + 0.2 * bordo + rng.normal(0, 0.02, (alto, largo))
	rgb = valore[..., None] * np.array((0.8, 0.82, 0.88))
	quanta = np.clip((ruggine - 0.62) * 4, 0, 1)[..., None]
	rgb = rgb * (1 - quanta * 0.6) + np.array((0.36, 0.2, 0.12)) * quanta * 0.6
	y, x = np.mgrid[0:alto, 0:largo]
	for cx in range(16, largo, 32):
		d = np.hypot(x - cx, y - alto / 2)
		rgb[d < 5] = (0.34, 0.35, 0.38)
		rgb[np.hypot(x - cx + 1.5, y - alto / 2 + 1.5) < 2] = (0.6, 0.61, 0.64)
	return rgb


def _corda(rng: np.random.Generator, alto: int, largo: int) -> np.ndarray:
	"""Corda di canapa: trefoli in diagonale, chiari al centro e scuri nei solchi."""
	y, x = np.mgrid[0:alto, 0:largo]
	trefoli = 0.5 + 0.5 * np.sin((x + y * 1.4) * math.tau / 18.0)
	valore = 0.35 + 0.5 * trefoli + rng.normal(0, 0.04, (alto, largo))
	return np.array((0.3, 0.24, 0.16)) + (np.array((0.72, 0.62, 0.44)) - np.array((0.3, 0.24, 0.16))) * np.clip(valore, 0, 1)[..., None]


def _stoffa(rng: np.random.Generator, alto: int, largo: int) -> np.ndarray:
	"""Stoffa di lana tinta: rosso scuro un po' stinto, trama fine, orlo color lino in basso e una riga a metà."""
	y, x = np.mgrid[0:alto, 0:largo]
	macchie = np.asarray(Image.fromarray(rng.integers(0, 255, (5, 9), dtype=np.uint8)).resize((largo, alto), Image.BICUBIC)).astype(np.float64) / 255
	trama = 0.5 + 0.5 * np.sin(x * math.tau / 3.0) * np.sin(y * math.tau / 3.0)
	pieghe = np.sin(x * math.tau / largo * 5 + macchie * 2.5)
	valore = 0.55 + 0.2 * (macchie - 0.5) + 0.06 * (trama - 0.5) + 0.1 * pieghe + rng.normal(0, 0.02, (alto, largo))
	rgb = np.array((0.22, 0.05, 0.05)) + (np.array((0.62, 0.17, 0.13)) - np.array((0.22, 0.05, 0.05))) * np.clip(valore, 0, 1)[..., None]
	lino = np.array((0.74, 0.66, 0.5)) * (0.8 + 0.25 * np.clip(valore, 0, 1))[..., None]
	v = y / alto  # 0 in alto nell'immagine = v 1 del riquadro
	riga = ((v > 0.82) & (v < 0.9)) | ((v > 0.46) & (v < 0.49))
	rgb[riga] = lino[riga]
	return rgb


def atlante() -> None:
	rng = np.random.default_rng(7)
	meta = LATO // 2
	quarto = LATO // 4
	tela = np.zeros((LATO, LATO, 3))
	# riga 0 dell'immagine = v 1: la metà alta dell'atlante sta nelle prime righe
	tela[0:meta, 0:meta] = _assi(rng, meta, 6, True, (0.62, 0.48, 0.34), (0.2, 0.14, 0.1))
	grezza = _tela(rng, meta)
	tela[0:quarto, meta:LATO] = np.asarray(Image.fromarray((np.clip(grezza, 0, 1) * 255).astype(np.uint8)).resize((meta, quarto), Image.LANCZOS)).astype(np.float64) / 255
	tela[quarto:meta, meta:LATO] = _stoffa(rng, quarto, meta)
	tela[meta:LATO, meta:LATO] = _assi(rng, meta, 5, False, (0.54, 0.41, 0.29), (0.17, 0.12, 0.09))
	tela[meta:meta + quarto, 0:meta] = _corda(rng, quarto, meta)
	tela[meta + quarto:LATO, 0:meta] = _ferro(rng, quarto, meta)
	Image.fromarray((np.clip(tela, 0, 1) * 255).astype(np.uint8)).save(CARTELLA / ATLANTE, optimize=True)


# ---------------------------------------------------------------- forme (Blender: Z in alto)

def _uv(riquadro: tuple, u: float, v: float) -> tuple:
	return (riquadro[0] + (riquadro[2] - riquadro[0]) * u, riquadro[1] + (riquadro[3] - riquadro[1]) * v)


def blocco(forma: Forma, centro: tuple, mezze: tuple, riquadro: tuple, giro: float = 0.0, piega: float = 0.0, senza: tuple = (), larga_u: float = 1.0) -> None:
	"""Parallelepipedo (un'asse, un pannello, una fascia). `giro` attorno a Z, `piega` attorno a Y (assi oblique).
	`senza` = facce da non creare ("su", "giu", "x+", "x-", "y+", "y-"). La texture corre lungo il lato più lungo."""
	cz, sz = math.cos(giro), math.sin(giro)
	cy, sy = math.cos(piega), math.sin(piega)
	rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
	ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
	rot = rz @ ry
	c = np.array(centro)
	mx, my, mz = mezze

	def faccia(nome: str, angoli: list, lato_a: float, lato_b: float) -> None:
		if nome in senza:
			return
		indici = [forma.vertice(c + rot @ np.array(p)) for p in angoli]
		# la venatura segue il lato lungo: se il lato "a" è il più lungo si gira il riquadro
		if lato_a > lato_b:
			uv = [(0, 0), (0, 1), (larga_u, 1), (larga_u, 0)]
		else:
			uv = [(0, 0), (larga_u, 0), (larga_u, 1), (0, 1)]
		forma.faccia(indici, [_uv(riquadro, u, v) for u, v in uv])

	faccia("su", [(-mx, -my, mz), (mx, -my, mz), (mx, my, mz), (-mx, my, mz)], mx, my)
	faccia("giu", [(-mx, my, -mz), (mx, my, -mz), (mx, -my, -mz), (-mx, -my, -mz)], mx, my)
	faccia("x+", [(mx, -my, -mz), (mx, my, -mz), (mx, my, mz), (mx, -my, mz)], my, mz)
	faccia("x-", [(-mx, my, -mz), (-mx, -my, -mz), (-mx, -my, mz), (-mx, my, mz)], my, mz)
	faccia("y+", [(mx, my, -mz), (-mx, my, -mz), (-mx, my, mz), (mx, my, mz)], mx, mz)
	faccia("y-", [(-mx, -my, -mz), (mx, -my, -mz), (mx, -my, mz), (-mx, -my, mz)], mx, mz)


def cassa() -> Forma:
	"""Cassa di assi inchiodate: pannelli, telaio agli spigoli, traversa obliqua su ogni lato, coperchio che sporge,
	angolari di ferro. 0,85 m di lato."""
	forma = Forma()
	m = 0.4       # mezza larghezza dei pannelli
	alto = 0.74   # altezza del corpo
	t = 0.035     # quanto sporge il telaio
	asse = 0.055  # mezza larghezza delle assi del telaio
	un_asse = 1.0 / 6.0
	# corpo: quattro pannelli di assi (il fondo non serve)
	blocco(forma, (0, 0, alto / 2), (m, m, alto / 2), ASSI, senza=("su", "giu"))
	for lato in range(4):
		giro = lato * math.pi / 2
		fuori = np.array([math.cos(giro), math.sin(giro), 0.0])
		lungo = np.array([-math.sin(giro), math.cos(giro), 0.0])
		# montanti agli spigoli, traverse in alto e in basso
		for verso in (-1, 1):
			p = fuori * (m + t / 2) + lungo * verso * (m - asse + t)
			blocco(forma, (p[0], p[1], alto / 2), (t / 2, asse, alto / 2), ASSI, giro, senza=("giu", "x-"), larga_u=un_asse)
		for quota in (asse, alto - asse):
			p = fuori * (m + t / 2)
			blocco(forma, (p[0], p[1], quota), (t / 2, m - asse * 2 + t, asse), ASSI, giro, senza=("x-", "y+", "y-"), larga_u=un_asse)
		# traversa obliqua, alternata da un lato all'altro
		diagonale = math.atan2(alto - asse * 4, (m - asse * 2) * 2) * (1 if lato % 2 == 0 else -1)
		lunga = math.hypot(alto - asse * 4, (m - asse * 2) * 2) / 2
		p = fuori * (m + t * 0.4)
		cz, sz = math.cos(giro), math.sin(giro)
		# il blocco obliquo: asse lunga lungo "lungo", ruotata nel piano del pannello
		centro = np.array([p[0], p[1], alto / 2])
		for nome, segno in (("fronte", 1),):
			a = lungo * math.cos(diagonale) + np.array([0, 0, 1.0]) * math.sin(diagonale)
			b = np.cross(fuori, a)
			angoli = [centro + fuori * t * 0.4 - a * lunga - b * asse * 0.8, centro + fuori * t * 0.4 + a * lunga - b * asse * 0.8, centro + fuori * t * 0.4 + a * lunga + b * asse * 0.8, centro + fuori * t * 0.4 - a * lunga + b * asse * 0.8]
			if np.dot(np.cross(angoli[1] - angoli[0], angoli[3] - angoli[0]), fuori) < 0:
				angoli.reverse()
			forma.faccia([forma.vertice(q) for q in angoli], [_uv(ASSI, 0, 0), _uv(ASSI, 0, 1), _uv(ASSI, un_asse, 1), _uv(ASSI, un_asse, 0)])
	# coperchio: sporge di poco, con le assi viste dall'alto
	blocco(forma, (0, 0, alto + 0.045), (m + t + 0.02, m + t + 0.02, 0.045), COPERCHIO, senza=("giu",))
	# angolari di ferro sul coperchio e fascia della serratura
	for sx in (-1, 1):
		for sy in (-1, 1):
			blocco(forma, (sx * (m + t - 0.04), sy * (m + t - 0.04), alto + 0.05), (0.075, 0.075, 0.05), FERRO, senza=("giu",), larga_u=0.25)
	blocco(forma, (0, -(m + t + 0.012), alto - 0.06), (0.07, 0.014, 0.11), FERRO, senza=("y+",), larga_u=0.25)
	return forma


def barile() -> Forma:
	"""Barile a doghe: pancia morbida, due cerchi di ferro in rilievo, coperchio incassato. 0,7 x 0,9 m."""
	forma = Forma()
	LATI = 14
	alto = 0.9

	def raggio(z: float) -> float:
		return 0.275 + 0.075 * math.sin(math.pi * (0.08 + 0.84 * z / alto))

	def anello(z: float, r: float) -> list:
		return [forma.vertice((r * math.cos(k / LATI * math.tau), r * math.sin(k / LATI * math.tau), z)) for k in range(LATI)]

	def fascia(a: list, b: list, riquadro: tuple, v0: float, v1: float, giri: float = 1.0) -> None:
		for k in range(LATI):
			k2 = (k + 1) % LATI
			u1, u2 = k / LATI * giri % 1.0, k / LATI * giri % 1.0 + giri / LATI
			forma.faccia((a[k], a[k2], b[k2], b[k]), (_uv(riquadro, u1, v0), _uv(riquadro, u2, v0), _uv(riquadro, u2, v1), _uv(riquadro, u1, v1)))

	# doghe: un solo guscio continuo dalla base all'orlo
	quote = [0.0, 0.1, 0.26, 0.45, 0.64, 0.8, alto]
	anelli = [anello(z, raggio(z)) for z in quote]
	for i in range(len(quote) - 1):
		fascia(anelli[i], anelli[i + 1], ASSI, quote[i] / alto, quote[i + 1] / alto, 2.0)
	# orlo e coperchio incassato
	dentro = anello(alto, raggio(alto) - 0.03)
	fascia(anelli[-1], dentro, COPERCHIO, 0.0, 0.08)
	giu = anello(alto - 0.035, raggio(alto) - 0.035)
	fascia(dentro, giu, COPERCHIO, 0.08, 0.16)
	centro = forma.vertice((0, 0, alto - 0.035))
	r = raggio(alto) - 0.035
	for k in range(LATI):
		k2 = (k + 1) % LATI
		a1, a2 = k / LATI * math.tau, k2 / LATI * math.tau
		forma.faccia((giu[k], giu[k2], centro), (_uv(COPERCHIO, 0.5 + 0.45 * math.cos(a1), 0.5 + 0.45 * math.sin(a1)), _uv(COPERCHIO, 0.5 + 0.45 * math.cos(a2), 0.5 + 0.45 * math.sin(a2)), _uv(COPERCHIO, 0.5, 0.5)))
	# cerchi di ferro: fasce appena in rilievo, raccordate alle doghe sopra e sotto
	for z in (0.2, 0.7):
		mezza = 0.035
		spessore = 0.012
		sotto = anello(z - mezza - 0.006, raggio(z - mezza) + 0.001)
		a = anello(z - mezza, raggio(z - mezza) + spessore)
		b = anello(z + mezza, raggio(z + mezza) + spessore)
		sopra = anello(z + mezza + 0.006, raggio(z + mezza) + 0.001)
		fascia(sotto, a, FERRO, 0.0, 0.15, 2.0)
		fascia(a, b, FERRO, 0.15, 0.85, 2.0)
		fascia(b, sopra, FERRO, 0.85, 1.0, 2.0)
	return forma


def sacco() -> Forma:
	"""Sacco di tela pieno e legato: corpo gonfio e un po' afflosciato, collo stretto dalla corda, bocca arricciata."""
	rng = random.Random(9)
	forma = Forma()
	LATI = 12
	# profilo: (raggio, quota). Il corpo è un guscio unico dal fondo alla bocca.
	profilo = [(0.2, 0.0), (0.29, 0.05), (0.33, 0.2), (0.32, 0.36), (0.26, 0.5), (0.15, 0.6), (0.085, 0.655), (0.08, 0.69), (0.115, 0.74), (0.125, 0.785), (0.07, 0.81)]
	fasi = [rng.uniform(0, math.tau) for _ in range(4)]
	anelli = []
	for i, (r, z) in enumerate(profilo):
		riga = []
		for k in range(LATI):
			a = k / LATI * math.tau
			corpo = max(0.0, 1.0 - z / 0.6)
			gobbe = 1.0 + corpo * (0.07 * math.sin(a * 2 + fasi[0]) + 0.05 * math.sin(a * 3 + fasi[1] + z * 4))
			pieghe = 1.0 + (0.16 * math.sin(a * 6 + fasi[2]) if z > 0.72 else 0.0)
			x = r * gobbe * pieghe * math.cos(a) + 0.05 * (z / 0.8) ** 2
			y = r * gobbe * pieghe * math.sin(a) * 0.88
			riga.append(forma.vertice((x, y, z + (0.012 * math.sin(a * 5 + fasi[3]) if z > 0.74 else 0.0))))
		anelli.append(riga)
	lunghezze = [0.0]
	for i in range(1, len(profilo)):
		lunghezze.append(lunghezze[-1] + math.hypot(profilo[i][0] - profilo[i - 1][0], profilo[i][1] - profilo[i - 1][1]))
	for i in range(len(profilo) - 1):
		v0, v1 = lunghezze[i] / lunghezze[-1], lunghezze[i + 1] / lunghezze[-1]
		for k in range(LATI):
			k2 = (k + 1) % LATI
			u1, u2 = k / LATI, (k + 1) / LATI
			forma.faccia((anelli[i][k], anelli[i][k2], anelli[i + 1][k2], anelli[i + 1][k]), (_uv(TELA, u1, v0), _uv(TELA, u2, v0), _uv(TELA, u2, v1), _uv(TELA, u1, v1)))
	# chiusura della bocca
	centro = forma.vertice((0.05, 0.0, 0.795))
	for k in range(LATI):
		k2 = (k + 1) % LATI
		forma.faccia((anelli[-1][k], anelli[-1][k2], centro), (_uv(TELA, k / LATI, 0.95), _uv(TELA, (k + 1) / LATI, 0.95), _uv(TELA, (k + 0.5) / LATI, 1.0)))
	# corda: un anello attorno al collo
	GIRO, SEZIONE = 10, 5
	corda = []
	for k in range(GIRO):
		a = k / GIRO * math.tau
		riga = []
		for j in range(SEZIONE):
			b = j / SEZIONE * math.tau
			r = 0.098 + 0.022 * math.cos(b)
			riga.append(forma.vertice((r * math.cos(a) + 0.05 * (0.672 / 0.8) ** 2, r * math.sin(a) * 0.88, 0.672 + 0.022 * math.sin(b))))
		corda.append(riga)
	for k in range(GIRO):
		k2 = (k + 1) % GIRO
		for j in range(SEZIONE):
			j2 = (j + 1) % SEZIONE
			forma.faccia((corda[k][j], corda[k2][j], corda[k2][j2], corda[k][j2]), (_uv(CORDA, k / GIRO, j / SEZIONE), _uv(CORDA, (k + 1) / GIRO, j / SEZIONE), _uv(CORDA, (k + 1) / GIRO, (j + 1) / SEZIONE), _uv(CORDA, k / GIRO, (j + 1) / SEZIONE)))
	return forma


def _anello(forma: Forma, z: float, r: float, lati: int, centro: tuple = (0.0, 0.0)) -> list:
	return [forma.vertice((centro[0] + r * math.cos(k / lati * math.tau), centro[1] + r * math.sin(k / lati * math.tau), z)) for k in range(lati)]


def _fascia(forma: Forma, a: list, b: list, riquadro: tuple, v0: float, v1: float, giri: float = 1.0) -> None:
	"""Striscia di facce tra due anelli con lo stesso numero di punti (a sotto, b sopra: facce in fuori)."""
	lati = len(a)
	for k in range(lati):
		k2 = (k + 1) % lati
		u1 = k / lati * giri % 1.0
		u2 = u1 + giri / lati
		forma.faccia((a[k], a[k2], b[k2], b[k]), (_uv(riquadro, u1, v0), _uv(riquadro, u2, v0), _uv(riquadro, u2, v1), _uv(riquadro, u1, v1)))


def _disco(forma: Forma, bordo: list, z: float, r: float, riquadro: tuple, centro: tuple = (0.0, 0.0), quanto: float = 0.45) -> None:
	"""Chiude un anello con un disco rivolto in su, con la texture presa a cerchio dal riquadro."""
	lati = len(bordo)
	mezzo = forma.vertice((centro[0], centro[1], z))
	for k in range(lati):
		k2 = (k + 1) % lati
		a1, a2 = k / lati * math.tau, k2 / lati * math.tau
		forma.faccia((bordo[k], bordo[k2], mezzo), (_uv(riquadro, 0.5 + quanto * math.cos(a1), 0.5 + quanto * math.sin(a1)), _uv(riquadro, 0.5 + quanto * math.cos(a2), 0.5 + quanto * math.sin(a2)), _uv(riquadro, 0.5, 0.5)))


def _gamba(forma: Forma, piede: tuple, testa: tuple, mezza: float) -> None:
	"""Gamba squadrata da un punto a terra a un punto sotto il piano: può essere divaricata."""
	a, b = np.array(piede, dtype=float), np.array(testa, dtype=float)
	asse = b - a
	lunga = float(np.linalg.norm(asse))
	giro = math.atan2(asse[1], asse[0]) if math.hypot(asse[0], asse[1]) > 1e-6 else 0.0
	piega = math.atan2(math.hypot(asse[0], asse[1]), asse[2])
	blocco(forma, tuple((a + b) / 2), (mezza, mezza, lunga / 2), ASSI, giro, piega, senza=("su", "giu"), larga_u=1.0 / 6.0)


def secchio() -> Forma:
	"""Secchio a doghe, aperto: si vede il fondo. Due cerchi di ferro e il manico ad arco. 0,42 x 0,32 m."""
	forma = Forma()
	LATI = 12
	alto = 0.3

	def raggio(z: float) -> float:
		return 0.165 + 0.045 * z / alto

	quote = [0.0, 0.15, alto]
	fuori = [_anello(forma, z, raggio(z), LATI) for z in quote]
	for i in range(2):
		_fascia(forma, fuori[i], fuori[i + 1], ASSI, 0.1 + 0.4 * quote[i] / alto, 0.1 + 0.4 * quote[i + 1] / alto, 1.0)
	orlo = _anello(forma, alto, raggio(alto) - 0.022, LATI)
	_fascia(forma, fuori[-1], orlo, COPERCHIO, 0.0, 0.06)
	fondo = _anello(forma, 0.06, raggio(0.06) - 0.022, LATI)
	_fascia(forma, orlo, fondo, ASSI, 0.5, 0.1, 1.0)
	_disco(forma, fondo, 0.06, raggio(0.06) - 0.022, COPERCHIO, quanto=0.3)
	for z in (0.07, 0.23):
		mezza, spessore = 0.02, 0.008
		sotto = _anello(forma, z - mezza - 0.004, raggio(z - mezza) + 0.001, LATI)
		a = _anello(forma, z - mezza, raggio(z - mezza) + spessore, LATI)
		b = _anello(forma, z + mezza, raggio(z + mezza) + spessore, LATI)
		sopra = _anello(forma, z + mezza + 0.004, raggio(z + mezza) + 0.001, LATI)
		_fascia(forma, sotto, a, FERRO, 0.0, 0.15, 2.0)
		_fascia(forma, a, b, FERRO, 0.15, 0.85, 2.0)
		_fascia(forma, b, sopra, FERRO, 0.85, 1.0, 2.0)
	# manico: un tondino di ferro ad arco, abbassato su un lato come quando il secchio è posato
	r = raggio(alto) + 0.005
	punti = []
	for k in range(9):
		a = k / 8 * math.pi
		punti.append(np.array([r * math.cos(a), r * math.sin(a) * 0.82, alto - 0.03 + r * math.sin(a) * 0.5]))
	SEZ = 4
	righe = []
	for i, q in enumerate(punti):
		tangente = _unita(punti[min(i + 1, 8)] - punti[max(i - 1, 0)])
		lato = _unita(np.cross(tangente, np.array([0.0, -0.5, 0.82])))
		sopra_v = np.cross(lato, tangente)
		righe.append([forma.vertice(q + (lato * math.cos(j / SEZ * math.tau) + sopra_v * math.sin(j / SEZ * math.tau)) * 0.011) for j in range(SEZ)])
	for i in range(8):
		for j in range(SEZ):
			j2 = (j + 1) % SEZ
			forma.faccia((righe[i][j], righe[i][j2], righe[i + 1][j2], righe[i + 1][j]), (_uv(FERRO, 0.3, 0.2), _uv(FERRO, 0.3, 0.4), _uv(FERRO, 0.4, 0.4), _uv(FERRO, 0.4, 0.2)))
	return forma


def sgabello() -> Forma:
	"""Sgabello a tre gambe divaricate, con il sedile tondo di assi. 0,5 x 0,5 m."""
	forma = Forma()
	LATI = 12
	alto, spesso, r = 0.5, 0.06, 0.22
	sotto = _anello(forma, alto - spesso, r - 0.015, LATI)
	bordo = _anello(forma, alto - 0.012, r, LATI)
	sopra = _anello(forma, alto, r - 0.012, LATI)
	_fascia(forma, sotto, bordo, ASSI, 0.45, 0.55, 1.0)
	_fascia(forma, bordo, sopra, COPERCHIO, 0.0, 0.05)
	_disco(forma, sopra, alto, r - 0.012, COPERCHIO)
	# il sotto del sedile si vede poco: un disco solo, rivolto in giù
	mezzo = forma.vertice((0, 0, alto - spesso))
	for k in range(LATI):
		forma.faccia((sotto[(k + 1) % LATI], sotto[k], mezzo), (_uv(COPERCHIO, 0.6, 0.5), _uv(COPERCHIO, 0.5, 0.5), _uv(COPERCHIO, 0.55, 0.6)))
	for k in range(3):
		a = k / 3 * math.tau + 0.4
		_gamba(forma, (0.21 * math.cos(a), 0.21 * math.sin(a), 0.0), (0.12 * math.cos(a), 0.12 * math.sin(a), alto - spesso + 0.01), 0.028)
	return forma


def _piano(forma: Forma, lungo: float, largo: float, quota: float, spesso: float, assi: int) -> None:
	"""Piano di assi accostate per il lungo: ogni asse è un po' sfalsata, come nei banchi fatti a mano."""
	rng = random.Random(int(lungo * 100) + assi)
	passo = largo / assi
	for i in range(assi):
		y = -largo / 2 + passo * (i + 0.5)
		fuori = rng.uniform(-0.03, 0.03)
		giu = rng.uniform(-0.006, 0.0)
		blocco(forma, (fuori, y, quota - spesso / 2 + giu), (lungo / 2, passo / 2 - 0.004, spesso / 2), ASSI, larga_u=1.0 / 6.0)


def _cavalletto(forma: Forma, x: float, largo: float, alto: float, mezza: float) -> None:
	"""Due gambe divaricate e una traversa: il sostegno di panche e tavoli."""
	for verso in (-1, 1):
		_gamba(forma, (x, verso * largo / 2, 0.0), (x, verso * largo * 0.36, alto), mezza)
	blocco(forma, (x, 0, alto - mezza * 1.6), (mezza * 0.9, largo * 0.4, mezza * 1.3), ASSI, senza=("su",), larga_u=1.0 / 6.0)


def panca() -> Forma:
	"""Panca di due assi su due cavalletti, con il traverso lungo che la tiene ferma. 2,2 x 0,45 x 0,48 m."""
	forma = Forma()
	alto, spesso = 0.48, 0.06
	_piano(forma, 2.2, 0.42, alto, spesso, 2)
	for x in (-0.8, 0.8):
		_cavalletto(forma, x, 0.4, alto - spesso, 0.035)
	blocco(forma, (0, 0, 0.2), (0.8, 0.025, 0.035), ASSI, senza=("x+", "x-"), larga_u=1.0 / 6.0)
	return forma


def tavolo() -> Forma:
	"""Tavolo lungo da accampamento: piano di quattro assi su due cavalletti robusti. 2,6 x 1,0 x 0,8 m."""
	forma = Forma()
	alto, spesso = 0.8, 0.07
	_piano(forma, 2.6, 1.0, alto, spesso, 4)
	for x in (-0.95, 0.95):
		_cavalletto(forma, x, 0.92, alto - spesso, 0.05)
	blocco(forma, (0, 0, 0.32), (0.95, 0.035, 0.05), ASSI, senza=("x+", "x-"), larga_u=1.0 / 6.0)
	return forma


def _trave(forma: Forma, da: tuple, a: tuple, mezza_a: float, mezza_b: float = 0.0, teste: bool = True) -> None:
	"""Trave squadrata tra due punti qualsiasi (gambe, traversi, pioli)."""
	p0, p1 = np.array(da, dtype=float), np.array(a, dtype=float)
	asse = p1 - p0
	lunga = float(np.linalg.norm(asse))
	giro = math.atan2(asse[1], asse[0]) if math.hypot(asse[0], asse[1]) > 1e-6 else 0.0
	piega = math.atan2(math.hypot(asse[0], asse[1]), asse[2])
	blocco(forma, tuple((p0 + p1) / 2), (mezza_a, mezza_b or mezza_a, lunga / 2), ASSI, giro, piega, senza=() if teste else ("su", "giu"), larga_u=1.0 / 6.0)


def _ferro_uv(u0: float, v0: float, u1: float, v1: float) -> list:
	"""Un pezzo liscio del ferro, lontano dalle borchie."""
	return [_uv(FERRO, 0.02 + 0.08 * u0, 0.62 + 0.3 * v0), _uv(FERRO, 0.02 + 0.08 * u1, 0.62 + 0.3 * v0), _uv(FERRO, 0.02 + 0.08 * u1, 0.62 + 0.3 * v1), _uv(FERRO, 0.02 + 0.08 * u0, 0.62 + 0.3 * v1)]


def incudine() -> Forma:
	"""Incudine su un ceppo: il ceppo è un tronco segato con una fascia di ferro, l'incudine un pezzo solo
	(piede, vita stretta, piano e corno). 0,85 x 0,75 x 0,95 m."""
	forma = Forma()
	LATI = 12
	rng = random.Random(4)
	# ceppo: tronco appena irregolare, più largo alla base
	quote = [0.0, 0.12, 0.5, 0.55]
	raggi = [0.37, 0.34, 0.32, 0.305]
	storto = [1.0 + rng.uniform(-0.05, 0.05) for _ in range(LATI)]
	anelli = []
	for z, r in zip(quote, raggi):
		anelli.append([forma.vertice((r * storto[k] * math.cos(k / LATI * math.tau), r * storto[k] * math.sin(k / LATI * math.tau), z)) for k in range(LATI)])
	for i in range(3):
		_fascia(forma, anelli[i], anelli[i + 1], ASSI, quote[i] / 0.55, quote[i + 1] / 0.55, 2.0)
	_disco(forma, anelli[-1], 0.55, 0.3, COPERCHIO, quanto=0.42)
	a = _anello(forma, 0.36, 0.335, LATI)
	b = _anello(forma, 0.44, 0.33, LATI)
	_fascia(forma, a, b, FERRO, 0.1, 0.9, 2.0)
	# incudine: sezioni rettangolari impilate (quota, x dietro, x davanti, mezza larghezza)
	sezioni = [(0.55, -0.2, 0.2, 0.125), (0.61, -0.2, 0.2, 0.125), (0.67, -0.1, 0.1, 0.065), (0.79, -0.1, 0.1, 0.065), (0.85, -0.27, 0.2, 0.09), (0.94, -0.29, 0.2, 0.095)]
	righe = []
	for z, x0, x1, hy in sezioni:
		righe.append([forma.vertice(q) for q in ((x0, -hy, z), (x1, -hy, z), (x1, hy, z), (x0, hy, z))])
	for i in range(len(sezioni) - 1):
		for k in range(4):
			if i == len(sezioni) - 2 and k == 1:
				continue  # da questa faccia parte il corno
			k2 = (k + 1) % 4
			forma.faccia((righe[i][k], righe[i][k2], righe[i + 1][k2], righe[i + 1][k]), _ferro_uv(k / 4, i / 5, (k + 1) / 4, (i + 1) / 5))
	forma.faccia(righe[-1], _ferro_uv(0, 0.2, 1, 0.8))
	# corno: a punta, in continuità col piano
	punta = forma.vertice((0.5, 0.0, 0.925))
	base = [righe[-2][1], righe[-2][2], righe[-1][2], righe[-1][1]]
	for k in range(4):
		k2 = (k + 1) % 4
		forma.faccia((base[k], base[k2], punta), _ferro_uv(0, 0, 1, 1)[:3])
	return forma


def torcia() -> Forma:
	"""Torcia da campo: palo piantato a terra, coppa di ferro battuto e testa di stracci bruciati. Alta 1,45 m."""
	forma = Forma()
	LATI = 8
	quote = [0.0, 0.5, 1.22]
	raggi = [0.05, 0.04, 0.036]
	anelli = [[forma.vertice((r * math.cos(k / LATI * math.tau) + 0.02 * (z / 1.2) ** 2, r * math.sin(k / LATI * math.tau), z)) for k in range(LATI)] for z, r in zip(quote, raggi)]
	for i in range(2):
		_fascia(forma, anelli[i], anelli[i + 1], ASSI, quote[i] / 1.3, quote[i + 1] / 1.3, 1.0 / 3.0)
	c = (0.02, 0.0)
	coppa = [(1.16, 0.045), (1.2, 0.07), (1.3, 0.1), (1.33, 0.105)]
	giri = [_anello(forma, z, r, LATI, c) for z, r in coppa]
	for i in range(3):
		_fascia(forma, giri[i], giri[i + 1], FERRO, i / 3, (i + 1) / 3, 2.0)
	# sotto della coppa e testa bruciata che spunta
	sotto = forma.vertice((c[0], c[1], 1.15))
	for k in range(LATI):
		forma.faccia((giri[0][(k + 1) % LATI], giri[0][k], sotto), _ferro_uv(0, 0, 1, 1)[:3])
	dentro = _anello(forma, 1.33, 0.085, LATI, c)
	_fascia(forma, giri[-1], dentro, FERRO, 0.8, 1.0, 2.0)
	testa = _anello(forma, 1.4, 0.06, LATI, c)
	for k in range(LATI):
		k2 = (k + 1) % LATI
		forma.faccia((dentro[k], dentro[k2], testa[k2], testa[k]), [_uv(FERRO, 0.02, 0.3), _uv(FERRO, 0.08, 0.3), _uv(FERRO, 0.08, 0.5), _uv(FERRO, 0.02, 0.5)])
	cima = forma.vertice((c[0], c[1], 1.45))
	for k in range(LATI):
		forma.faccia((testa[k], testa[(k + 1) % LATI], cima), [_uv(FERRO, 0.02, 0.3), _uv(FERRO, 0.08, 0.3), _uv(FERRO, 0.05, 0.5)])
	return forma


def banco() -> Forma:
	"""Banco da lavoro: piano spesso di quattro assi, gambe robuste, ripiano basso e una morsa di ferro. 2,0 x 1,0 x 0,9 m."""
	forma = Forma()
	alto, spesso = 0.9, 0.09
	_piano(forma, 2.0, 1.0, alto, spesso, 4)
	for sx in (-1, 1):
		for sy in (-1, 1):
			_trave(forma, (sx * 0.85, sy * 0.4, 0.0), (sx * 0.85, sy * 0.4, alto - spesso), 0.055, teste=False)
		_trave(forma, (sx * 0.85, -0.4, 0.3), (sx * 0.85, 0.4, 0.3), 0.04, 0.03, teste=False)
	_piano(forma, 1.74, 0.78, 0.36, 0.04, 3)
	_trave(forma, (-0.85, 0.4, alto - spesso - 0.07), (0.85, 0.4, alto - spesso - 0.07), 0.05, 0.02, teste=False)
	_trave(forma, (-0.85, -0.4, alto - spesso - 0.07), (0.85, -0.4, alto - spesso - 0.07), 0.05, 0.02, teste=False)
	# morsa: due ganasce di ferro sul bordo del piano
	blocco(forma, (0.6, -0.36, alto + 0.07), (0.1, 0.03, 0.07), FERRO, senza=("giu",), larga_u=0.1)
	blocco(forma, (0.6, -0.445, alto + 0.06), (0.085, 0.025, 0.06), FERRO, senza=("giu",), larga_u=0.1)
	blocco(forma, (0.6, -0.4, alto + 0.03), (0.03, 0.06, 0.03), FERRO, senza=("giu", "y+", "y-"), larga_u=0.1)
	return forma


def rastrelliera() -> Forma:
	"""Rastrelliera per le armi: due cavalletti ad A, il corrente in alto e due traversi con le tacche. 1,4 x 0,9 x 1,1 m."""
	forma = Forma()
	alto, mezza_l, apre = 1.1, 0.62, 0.42
	for sx in (-1, 1):
		x = sx * mezza_l
		for sy in (-1, 1):
			_trave(forma, (x, sy * apre, 0.0), (x, sy * 0.03, alto), 0.04, teste=True)
		_trave(forma, (x, -apre * 0.62, 0.42), (x, apre * 0.62, 0.42), 0.03, 0.025, teste=False)
	_trave(forma, (-mezza_l - 0.08, 0.0, alto - 0.03), (mezza_l + 0.08, 0.0, alto - 0.03), 0.045)
	for sy in (-1, 1):
		_trave(forma, (-mezza_l, sy * apre * 0.62, 0.42), (mezza_l, sy * apre * 0.62, 0.42), 0.035, 0.028, teste=False)
		_trave(forma, (-mezza_l, sy * apre * 0.88, 0.14), (mezza_l, sy * apre * 0.88, 0.14), 0.03, 0.025, teste=False)
	return forma


def _tornio(forma: Forma, profilo: list, lati: int, riquadro: tuple, schiaccia: float = 1.0, gobbe: float = 0.0, fase: float = 0.0, giri: float = 1.0) -> list:
	"""Guscio di rivoluzione da un profilo (raggio, quota), chiuso in cima: sacchi, teste, pali torniti."""
	anelli = []
	for r, z in profilo:
		riga = []
		for k in range(lati):
			a = k / lati * math.tau
			g = 1.0 + gobbe * math.sin(a * 3 + fase + z * 5)
			riga.append(forma.vertice((r * g * math.cos(a), r * g * math.sin(a) * schiaccia, z)))
		anelli.append(riga)
	lunghezze = [0.0]
	for i in range(1, len(profilo)):
		lunghezze.append(lunghezze[-1] + math.hypot(profilo[i][0] - profilo[i - 1][0], profilo[i][1] - profilo[i - 1][1]))
	for i in range(len(profilo) - 1):
		_fascia(forma, anelli[i], anelli[i + 1], riquadro, lunghezze[i] / lunghezze[-1] * 0.96, lunghezze[i + 1] / lunghezze[-1] * 0.96, giri)
	cima = forma.vertice((0.0, 0.0, profilo[-1][1] + profilo[-1][0] * 0.4))
	for k in range(lati):
		forma.faccia((anelli[-1][k], anelli[-1][(k + 1) % lati], cima), (_uv(riquadro, k / lati, 0.96), _uv(riquadro, (k + 1) / lati, 0.96), _uv(riquadro, (k + 0.5) / lati, 1.0)))
	return anelli


def _legaccio(forma: Forma, z: float, r: float, schiaccia: float = 1.0) -> None:
	"""Giro di corda attorno a un sacco."""
	GIRO, SEZIONE = 10, 5
	corda = []
	for k in range(GIRO):
		a = k / GIRO * math.tau
		corda.append([forma.vertice(((r + 0.02 * math.cos(j / SEZIONE * math.tau)) * math.cos(a), (r + 0.02 * math.cos(j / SEZIONE * math.tau)) * math.sin(a) * schiaccia, z + 0.02 * math.sin(j / SEZIONE * math.tau))) for j in range(SEZIONE)])
	for k in range(GIRO):
		k2 = (k + 1) % GIRO
		for j in range(SEZIONE):
			j2 = (j + 1) % SEZIONE
			forma.faccia((corda[k][j], corda[k2][j], corda[k2][j2], corda[k][j2]), (_uv(CORDA, k / GIRO, j / SEZIONE), _uv(CORDA, (k + 1) / GIRO, j / SEZIONE), _uv(CORDA, (k + 1) / GIRO, (j + 1) / SEZIONE), _uv(CORDA, k / GIRO, (j + 1) / SEZIONE)))


def manichino() -> Forma:
	"""Manichino d'allenamento: palo piantato su una croce di travi, busto e testa di sacco imbottito di paglia
	legati con la corda, un traverso per le braccia. Alto 1,85 m, largo 0,9."""
	forma = Forma()
	# piede a croce e palo
	_trave(forma, (-0.42, 0.0, 0.05), (0.42, 0.0, 0.05), 0.05, 0.06)
	_trave(forma, (0.0, -0.42, 0.055), (0.0, 0.42, 0.055), 0.05, 0.06)
	for verso in (-1, 1):
		_trave(forma, (verso * 0.3, 0.0, 0.08), (verso * 0.04, 0.0, 0.5), 0.03, 0.035, False)
		_trave(forma, (0.0, verso * 0.3, 0.08), (0.0, verso * 0.04, 0.5), 0.03, 0.035, False)
	palo = [_anello(forma, z, r, 8) for z, r in ((0.05, 0.065), (0.6, 0.058), (1.0, 0.055))]
	for i in range(2):
		_fascia(forma, palo[i], palo[i + 1], ASSI, i * 0.45, (i + 1) * 0.45, 1.0 / 3.0)
	# traverso delle braccia: un ramo che pende appena, con le teste arrotondate dal sacco
	_trave(forma, (-0.44, 0.0, 1.36), (0.0, 0.0, 1.4), 0.035, 0.035)
	_trave(forma, (0.0, 0.0, 1.4), (0.44, 0.0, 1.35), 0.035, 0.035)
	# busto di sacco: largo alle spalle, schiacciato davanti e dietro
	_tornio(forma, [(0.11, 0.86), (0.2, 0.9), (0.235, 1.02), (0.225, 1.2), (0.25, 1.36), (0.21, 1.47), (0.1, 1.53)], 12, TELA, 0.72, 0.04, 1.3)
	_legaccio(forma, 1.08, 0.225, 0.72)
	_legaccio(forma, 1.535, 0.085, 0.85)
	# testa: un sacchetto tondo legato al collo
	_tornio(forma, [(0.07, 1.54), (0.125, 1.6), (0.14, 1.69), (0.12, 1.78), (0.06, 1.83)], 10, TELA, 0.92, 0.03, 0.4)
	return forma


def _telo(forma: Forma, punto, nu: int, nv: int, riquadro: tuple) -> None:
	"""Telo sottile visto dai due lati: `punto(u, v)` dà la posizione, u e v tra 0 e 1. Le due facce hanno vertici loro."""
	for verso in (1, -1):
		griglia = [[forma.vertice(punto(i / nu, j / nv)) for i in range(nu + 1)] for j in range(nv + 1)]
		for j in range(nv):
			for i in range(nu):
				angoli = [griglia[j][i], griglia[j][i + 1], griglia[j + 1][i + 1], griglia[j + 1][i]]
				uv = [_uv(riquadro, i / nu, j / nv), _uv(riquadro, (i + 1) / nu, j / nv), _uv(riquadro, (i + 1) / nu, (j + 1) / nv), _uv(riquadro, i / nu, (j + 1) / nv)]
				if verso < 0:
					angoli.reverse()
					uv.reverse()
				forma.faccia(angoli, uv)


def _ruota(forma: Forma, centro: tuple, r: float, largo: float) -> None:
	"""Ruota di carro con l'asse lungo Y: cerchione di legno, mozzo e sei raggi."""
	LATI = 12
	cx, cy, cz = centro

	def giro(raggio: float, y: float) -> list:
		return [forma.vertice((cx + raggio * math.cos(k / LATI * math.tau), cy + y, cz + raggio * math.sin(k / LATI * math.tau))) for k in range(LATI)]

	def striscia(a: list, b: list) -> None:
		for k in range(LATI):
			k2 = (k + 1) % LATI
			forma.faccia((a[k], a[k2], b[k2], b[k]), (_uv(ASSI, 0.02, k / LATI), _uv(ASSI, 0.02, (k + 1) / LATI), _uv(ASSI, 0.15, (k + 1) / LATI), _uv(ASSI, 0.15, k / LATI)))

	m = largo / 2
	fuori_a, fuori_b = giro(r, -m), giro(r, m)
	dentro_a, dentro_b = giro(r - 0.09, -m), giro(r - 0.09, m)
	striscia(fuori_b, fuori_a)
	striscia(dentro_a, dentro_b)
	striscia(fuori_a, dentro_a)
	striscia(dentro_b, fuori_b)
	# cerchio di ferro appena più largo del legno
	ferro_a, ferro_b = giro(r + 0.012, -m * 0.8), giro(r + 0.012, m * 0.8)
	for k in range(LATI):
		k2 = (k + 1) % LATI
		forma.faccia((ferro_b[k], ferro_b[k2], ferro_a[k2], ferro_a[k]), _ferro_uv(0, 0, 1, 1))
	# mozzo
	mozzo_a, mozzo_b = giro(0.09, -m * 1.5), giro(0.09, m * 1.5)
	striscia(mozzo_b, mozzo_a)
	for bordo, y, verso in ((mozzo_a, -m * 1.5, 1), (mozzo_b, m * 1.5, -1)):
		mezzo = forma.vertice((cx, cy + y, cz))
		for k in range(LATI):
			k2 = (k + 1) % LATI
			terna = (bordo[k], bordo[k2], mezzo) if verso > 0 else (bordo[k2], bordo[k], mezzo)
			forma.faccia(terna, _ferro_uv(0, 0, 1, 1)[:3])
	for k in range(6):
		a = k / 6 * math.tau + 0.2
		_trave(forma, (cx + 0.07 * math.cos(a), cy, cz + 0.07 * math.sin(a)), (cx + (r - 0.07) * math.cos(a), cy, cz + (r - 0.07) * math.sin(a)), 0.022, teste=False)


def stendardo() -> Forma:
	"""Stendardo da campo: palo piantato a terra, traverso e drappo rosso a coda di rondine. Alto 2,6 m."""
	forma = Forma()
	_trave(forma, (0, 0, 0), (0.0, 0.0, 2.6), 0.04)
	_trave(forma, (-0.48, 0, 2.42), (0.48, 0, 2.42), 0.028)

	def punto(u: float, v: float) -> tuple:
		# v = 0 in basso; il fondo è a coda di rondine e il drappo si gonfia un poco
		fondo = 1.2 + 0.28 * (1.0 - abs(u - 0.5) * 2.0)
		z = fondo + (2.4 - fondo) * v
		return ((u - 0.5) * 0.84, -0.05 - 0.06 * math.sin(u * math.pi) * (1.0 - v) - 0.02 * math.sin(u * 9.0 + v * 4.0) * (1.0 - v), z)

	_telo(forma, punto, 6, 5, STOFFA)
	return forma


def bacheca() -> Forma:
	"""Bacheca degli incarichi: due pali, tavolato, tettuccio e tre pergamene appese. 1,8 x 2,0 m."""
	forma = Forma()
	for sx in (-1, 1):
		_trave(forma, (sx * 0.72, 0, 0), (sx * 0.7, 0, 1.95), 0.05)
	blocco(forma, (0, 0.0, 1.22), (0.68, 0.03, 0.46), ASSI, larga_u=1.0)
	blocco(forma, (0, 0.0, 1.99), (0.92, 0.16, 0.035), COPERCHIO, piega=0.0)
	fogli = [(-0.36, 1.32, 0.17, 0.22, 0.06), (0.08, 1.2, 0.2, 0.26, -0.05), (0.42, 1.36, 0.13, 0.17, 0.09)]
	for x, z, mx, mz, storto in fogli:
		blocco(forma, (x, -0.036, z), (mx, 0.006, mz), TELA, piega=storto, senza=("y+",), larga_u=0.5)
	return forma


def steccato(pali: int = 2) -> Forma:
	"""Tratto di steccato lungo 2 m: pali appuntiti e due correnti un po' storti. Con `pali` = 1 è la prolunga."""
	forma = Forma()
	for sx in ((-1, 1) if pali == 2 else (1,)):
		_trave(forma, (sx * 0.94, 0, 0), (sx * 0.95, 0.01 * sx, 0.84 if sx > 0 else 0.8), 0.045)
	blocco(forma, (0, -0.035, 0.6), (1.03, 0.018, 0.05), ASSI, piega=0.012, larga_u=1.0 / 6.0)
	blocco(forma, (0, -0.035, 0.3), (1.03, 0.018, 0.045), ASSI, piega=-0.015, larga_u=1.0 / 6.0)
	return forma


def carro() -> Forma:
	"""Carro a due ruote con le stanghe a terra: pianale di assi, sponde su montanti, ruote a raggi. 4,0 x 1,6 x 1,3 m."""
	forma = Forma()
	_piano(forma, 2.4, 1.2, 0.78, 0.06, 4)
	for sy in (-1, 1):
		blocco(forma, (0, sy * 0.6, 0.98), (1.2, 0.022, 0.09), ASSI, larga_u=1.0 / 6.0)
		blocco(forma, (0, sy * 0.6, 1.2), (1.2, 0.022, 0.07), ASSI, larga_u=1.0 / 6.0)
		for x in (-1.1, 0.0, 1.1):
			_trave(forma, (x, sy * 0.635, 0.7), (x, sy * 0.64, 1.3), 0.03)
		_trave(forma, (1.15, sy * 0.42, 0.74), (2.75, sy * 0.36, 0.06), 0.04)
		_ruota(forma, (-0.15, sy * 0.74, 0.52), 0.52, 0.08)
	blocco(forma, (-1.2, 0, 1.05), (0.022, 0.6, 0.2), ASSI, larga_u=1.0 / 6.0)
	_trave(forma, (-0.15, -0.72, 0.52), (-0.15, 0.72, 0.52), 0.04, teste=False)
	for x in (-0.9, 0.7):
		_trave(forma, (x, -0.55, 0.69), (x, 0.55, 0.69), 0.04, 0.03, teste=False)
	return forma


def bancarella(ruote: bool = False) -> Forma:
	"""Bancarella: banco di assi, quattro pali e la tenda rossa che scende sul davanti. 2,6 x 1,4 x 2,5 m.
	Con `ruote` è il carretto dell'ambulante: due ruote da un lato, due gambe e le stanghe dall'altro."""
	forma = Forma()
	mx, my = 1.2, 0.55
	banco_z = 0.95
	_piano(forma, mx * 2 + 0.2, my * 2 + 0.2, banco_z, 0.06, 3)
	for sx in (-1, 1):
		for sy in (-1, 1):
			cima = 2.45 if sy > 0 else 2.05
			base = 0.0 if not (ruote and sx < 0) else banco_z - 0.3
			_trave(forma, (sx * mx, sy * my, base), (sx * mx, sy * my, cima), 0.04)
		_trave(forma, (sx * mx, -my, 2.02), (sx * mx, my, 2.42), 0.03, teste=False)
		_trave(forma, (sx * mx, -my, banco_z - 0.12), (sx * mx, my, banco_z - 0.12), 0.035, 0.03, teste=False)
	for sy, z in ((-1, 2.03), (1, 2.43)):
		_trave(forma, (-mx - 0.1, sy * my, z), (mx + 0.1, sy * my, z), 0.03)
	_trave(forma, (-mx, my, banco_z - 0.12), (mx, my, banco_z - 0.12), 0.035, 0.03, teste=False)
	_trave(forma, (-mx, -my, banco_z - 0.12), (mx, -my, banco_z - 0.12), 0.035, 0.03, teste=False)

	def punto(u: float, v: float) -> tuple:
		# v = 0 dietro, 1 davanti (con una balza che scende); la tenda fa la pancia in mezzo
		lungo = v * 1.25
		y = my + 0.12 - lungo * (my * 2 + 0.24) if lungo <= 1.0 else -my - 0.12 - 0.02
		z = 2.47 - 0.4 * min(lungo, 1.0) - 0.1 * math.sin(min(lungo, 1.0) * math.pi) * math.sin(u * math.pi)
		if lungo > 1.0:
			z -= (lungo - 1.0) * 1.1 + 0.03 * math.sin(u * 14.0)
		return ((u - 0.5) * (mx * 2 + 0.36), y, z + 0.035)

	_telo(forma, punto, 6, 6, STOFFA)
	if ruote:
		for sy in (-1, 1):
			_ruota(forma, (-mx + 0.25, sy * (my + 0.16), 0.48), 0.48, 0.07)
			_trave(forma, (mx, sy * (my - 0.1), banco_z - 0.1), (mx + 0.95, sy * (my - 0.14), banco_z + 0.02), 0.03)
		_trave(forma, (-mx + 0.25, -my - 0.14, 0.48), (-mx + 0.25, my + 0.14, 0.48), 0.035, teste=False)
	else:
		_piano(forma, mx * 2 - 0.1, my * 2 - 0.1, 0.3, 0.04, 2)
	return forma


MODELLI = {
	"cassa": (cassa, 40.0),
	"barile": (barile, 35.0),
	"sacco": (sacco, 180.0),
	"secchio": (secchio, 40.0),
	"sgabello": (sgabello, 40.0),
	"panca": (panca, 40.0),
	"tavolo": (tavolo, 40.0),
	"incudine": (incudine, 40.0),
	"torcia": (torcia, 40.0),
	"banco": (banco, 40.0),
	"rastrelliera": (rastrelliera, 40.0),
	"stendardo": (stendardo, 40.0),
	"bacheca": (bacheca, 40.0),
	"steccato": (steccato, 40.0),
	"steccato_prolunga": (lambda: steccato(1), 40.0),
	"carro": (carro, 40.0),
	"bancarella": (bancarella, 40.0),
	"carretto": (lambda: bancarella(True), 40.0),
	"manichino": (manichino, 50.0),
}


def main() -> None:
	atlante()
	for nome, (costruisci, spigoli) in MODELLI.items():
		esporta(nome, costruisci(), "Oggetti_Nostri", ATLANTE, False, spigoli, CARTELLA)


if __name__ == "__main__":
	main()
