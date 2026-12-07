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
TELA = (0.5 + M, 0.5 + M, 1.0 - M, 1.0 - M)       # tela di sacco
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


def atlante() -> None:
	rng = np.random.default_rng(7)
	meta = LATO // 2
	quarto = LATO // 4
	tela = np.zeros((LATO, LATO, 3))
	# riga 0 dell'immagine = v 1: la metà alta dell'atlante sta nelle prime righe
	tela[0:meta, 0:meta] = _assi(rng, meta, 6, True, (0.62, 0.48, 0.34), (0.2, 0.14, 0.1))
	tela[0:meta, meta:LATO] = _tela(rng, meta)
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


MODELLI = {
	"cassa": (cassa, 40.0),
	"barile": (barile, 35.0),
	"sacco": (sacco, 180.0),
}


def main() -> None:
	atlante()
	for nome, (costruisci, spigoli) in MODELLI.items():
		esporta(nome, costruisci(), "Oggetti_Nostri", ATLANTE, False, spigoli, CARTELLA)


if __name__ == "__main__":
	main()
