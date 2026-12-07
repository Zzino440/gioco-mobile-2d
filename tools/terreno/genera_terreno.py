#!/usr/bin/env python3
"""Texture del terreno fatte in casa: neve compatta, neve rada con la terra sotto, roccia delle pareti.

Sostituiscono le tre foto di Poly Haven. Sono disegnate da codice (numpy e Pillow), si ripetono senza
giunte e sono sempre uguali a parità di seme. Lo shader del terreno (assets/shaders/terreno_neve.gdshader)
le usa come dettaglio: la tinta e la luce le dà lui, quindi qui contano grana e chiaroscuro.

Uso:  python3 tools/terreno/genera_terreno.py   (riscrive i file in assets/textures/terreno/)
"""
from pathlib import Path

import numpy as np
from PIL import Image

CARTELLA = Path(__file__).resolve().parents[2] / "assets" / "textures" / "terreno"
LATO = 1024


def rumore(seme: int, pendenza: float, stira: tuple = (1.0, 1.0), taglio_basso: float = 0.0) -> np.ndarray:
	"""Rumore frattale che si ripete ai bordi (spettro 1/f^pendenza), tra 0 e 1.
	`stira` allunga le forme lungo x o y; `taglio_basso` toglie le onde più larghe di LATO/taglio_basso."""
	rng = np.random.default_rng(seme)
	fy = np.fft.fftfreq(LATO)[:, None] * LATO * stira[1]
	fx = np.fft.rfftfreq(LATO)[None, :] * LATO * stira[0]
	f = np.sqrt(fx * fx + fy * fy)
	f[0, 0] = 1.0
	ampiezza = 1.0 / f ** pendenza
	ampiezza[f < taglio_basso] = 0.0
	ampiezza[0, 0] = 0.0
	spettro = ampiezza * np.exp(1j * rng.uniform(0, 2 * np.pi, ampiezza.shape))
	campo = np.fft.irfft2(spettro, s=(LATO, LATO))
	campo -= campo.min()
	return campo / campo.max()


def sposta(campo: np.ndarray, dx: np.ndarray, dy: np.ndarray) -> np.ndarray:
	"""Legge `campo` in punti spostati di (dx, dy) pixel, con ripetizione ai bordi (deformazione morbida)."""
	y, x = np.mgrid[0:LATO, 0:LATO]
	xs = (x + dx) % LATO
	ys = (y + dy) % LATO
	x0 = np.floor(xs).astype(int)
	y0 = np.floor(ys).astype(int)
	tx = xs - x0
	ty = ys - y0
	x1 = (x0 + 1) % LATO
	y1 = (y0 + 1) % LATO
	return (campo[y0, x0] * (1 - tx) + campo[y0, x1] * tx) * (1 - ty) + (campo[y1, x0] * (1 - tx) + campo[y1, x1] * tx) * ty


def rilievo(altezza: np.ndarray, forza: float) -> np.ndarray:
	"""Chiaroscuro di una superficie con luce radente dall'alto a sinistra: attorno a 0, positivo = in luce.
	`forza` è lo scarto tipico; i picchi sono smorzati, mai tagliati di netto."""
	gx = np.roll(altezza, -1, 1) - np.roll(altezza, 1, 1)
	gy = np.roll(altezza, -1, 0) - np.roll(altezza, 1, 0)
	g = -(gx * 0.7 + gy * 0.7)
	return np.tanh(g / (g.std() * 2.0)) * forza * 2.0


def liscia(v: np.ndarray, a: float, b: float) -> np.ndarray:
	t = np.clip((v - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)


def salva(rgb: np.ndarray, nome: str) -> None:
	Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).save(CARTELLA / nome, quality=88, optimize=True)


def neve_compatta() -> None:
	"""Neve battuta dal vento: cumuli morbidi, increspature sottili in una direzione, grana fine che luccica."""
	cumuli = rumore(1, 2.3)
	increspature = rumore(2, 1.9, (1.35, 0.7), 5.0)
	granuli = rumore(5, 1.2, taglio_basso=14.0)
	grana = rumore(3, 0.6, taglio_basso=40.0)
	rng = np.random.default_rng(4)
	luce = rilievo(cumuli, 0.014) + rilievo(increspature, 0.014) + rilievo(granuli, 0.016)
	valore = 0.65 + 0.07 * (cumuli - 0.5) + luce + 0.05 * (grana - 0.5)
	brillii = (rng.random((LATO, LATO)) > 0.9985) * 0.08
	valore = valore + brillii
	# Nelle conche la neve vira all'azzurro, sulle creste resta bianca.
	ombra = liscia(0.66 - valore, 0.0, 0.05)[..., None]
	rgb = valore[..., None] * (np.array([1.0, 1.0, 1.01]) * (1 - ombra) + np.array([0.955, 0.975, 1.03]) * ombra)
	salva(rgb, "neve_compatta.jpg")


def neve_rada() -> None:
	"""Neve sottile: a chiazze affiorano terra gelata ed erba secca schiacciata, con la brina sopra."""
	dx = (rumore(11, 2.0) - 0.5) * 90
	dy = (rumore(12, 2.0) - 0.5) * 90
	chiazze = sposta(rumore(13, 1.9, taglio_basso=2.0), dx, dy)
	fine = rumore(14, 1.2, taglio_basso=10.0)
	# 0 = neve piena, 1 = terra scoperta; il bordo è frastagliato dalla grana fine
	scoperto = liscia(chiazze + (fine - 0.5) * 0.35, 0.47, 0.6)
	steli = rumore(15, 1.1, (0.5, 2.2), 24.0)
	steli = sposta(steli, dx * 0.2, dy * 0.2)
	zolle = rumore(16, 1.6, taglio_basso=12.0)
	terra_v = 0.36 + 0.2 * (zolle - 0.5) + 0.22 * (steli - 0.5)
	terra = terra_v[..., None] * np.array([1.0, 0.95, 0.92])
	# steli più chiari e paglierini sopra la terra
	paglia = liscia(steli, 0.56, 0.72)[..., None]
	terra = terra * (1 - paglia * 0.6) + np.array([0.58, 0.54, 0.47]) * paglia * 0.6
	# brina: puntini chiari sulla terra
	brina = liscia(rumore(17, 0.5, taglio_basso=60.0), 0.6, 0.75)[..., None]
	terra = terra * (1 - brina * 0.45) + np.array([0.66, 0.68, 0.74]) * brina * 0.45
	spessore = rumore(18, 2.2)
	neve_v = 0.62 + 0.06 * (spessore - 0.5) + rilievo(spessore, 0.012) + 0.03 * (fine - 0.5)
	neve = neve_v[..., None] * np.array([0.97, 0.98, 1.06])
	# il bordo della neve fa un piccolo scalino in ombra verso la terra
	bordo = (liscia(scoperto, 0.05, 0.5) * (1 - liscia(scoperto, 0.5, 0.95)))[..., None]
	rgb = neve * (1 - scoperto[..., None]) + terra * scoperto[..., None]
	rgb = rgb * (1 - 0.18 * bordo)
	salva(rgb, "neve_rada.jpg")


def celle(seme: int, quante: int, dx: np.ndarray, dy: np.ndarray) -> tuple:
	"""Lastre di roccia spaccata (celle di Voronoi che si ripetono ai bordi). Restituisce, per pixel:
	la distanza dal bordo della lastra (0 = sulla frattura), il numero della lastra e lo scarto dal suo centro."""
	rng = np.random.default_rng(seme)
	punti = rng.uniform(0, LATO, (quante, 2))
	y, x = np.mgrid[0:LATO, 0:LATO].astype(np.float64)
	x = (x + dx) % LATO
	y = (y + dy) % LATO
	d1 = np.full((LATO, LATO), 1e9)
	d2 = np.full((LATO, LATO), 1e9)
	chi = np.zeros((LATO, LATO), dtype=int)
	sx = np.zeros((LATO, LATO))
	sy = np.zeros((LATO, LATO))
	for i, (px, py) in enumerate(punti):
		ax = (x - px + LATO / 2) % LATO - LATO / 2
		ay = (y - py + LATO / 2) % LATO - LATO / 2
		d = np.sqrt(ax * ax + ay * ay)
		vicino = d < d1
		d2 = np.where(vicino, d1, np.minimum(d2, d))
		chi = np.where(vicino, i, chi)
		sx = np.where(vicino, ax, sx)
		sy = np.where(vicino, ay, sy)
		d1 = np.where(vicino, d, d1)
	return d2 - d1, chi, sx, sy


def roccia_parete() -> None:
	"""Roccia spaccata dal gelo: lastre grandi e piccole con fratture scure, ogni lastra con il suo tono e la
	sua inclinazione, strati appena accennati, scaglie chiare lungo le crepe."""
	rng = np.random.default_rng(20)
	dx = (rumore(21, 2.0, taglio_basso=2.0) - 0.5) * 70
	dy = (rumore(22, 2.0, taglio_basso=2.0) - 0.5) * 70
	bordo_g, chi_g, sx, sy = celle(23, 26, dx, dy)
	bordo_p, chi_p, _sx, _sy = celle(24, 150, dx * 0.5, dy * 0.5)
	tono_g = rng.uniform(-1, 1, 26)[chi_g]
	tono_p = rng.uniform(-1, 1, 150)[chi_p]
	# ogni lastra grande pende da una parte: un lato prende luce, l'altro resta in ombra
	pende = rng.uniform(-1, 1, (26, 2))
	inclinazione = (sx * pende[chi_g, 0] + sy * pende[chi_g, 1]) / 160.0
	frattura_g = 1 - liscia(bordo_g, 0.0, 7.0)
	frattura_p = (1 - liscia(bordo_p, 0.0, 4.0)) * liscia(rumore(25, 1.8), 0.4, 0.6)
	strati = sposta(rumore(26, 1.6, (1.4, 0.35), 4.0), dx, dy)
	massa = rumore(27, 2.0)
	grana = rumore(28, 0.7, taglio_basso=30.0)
	valore = 0.34 + 0.05 * tono_g + 0.03 * tono_p + 0.07 * np.clip(inclinazione, -1, 1) + 0.08 * (strati - 0.5) + 0.1 * (massa - 0.5) + 0.07 * (grana - 0.5)
	# lo spigolo consumato della lastra è più chiaro, la frattura è scura
	spigolo = liscia(bordo_g, 6.0, 16.0) * (1 - liscia(bordo_g, 16.0, 34.0))
	valore = valore + 0.035 * spigolo - 0.16 * frattura_g - 0.09 * frattura_p
	tono = rumore(29, 2.0)[..., None]
	rgb = valore[..., None] * (np.array([1.12, 0.98, 0.84]) * (1 - tono) + np.array([0.98, 0.98, 0.98]) * tono)
	# scaglie e pietrisco chiari raccolti lungo le fratture
	scaglie = (liscia(rumore(30, 0.9, taglio_basso=40.0), 0.6, 0.68) * liscia(bordo_g, 2.0, 8.0) * (1 - liscia(bordo_g, 10.0, 40.0)) * liscia(rumore(31, 1.8), 0.45, 0.6))[..., None]
	rgb = rgb * (1 - scaglie * 0.7) + np.array([0.62, 0.56, 0.48]) * scaglie * 0.7
	salva(rgb, "roccia_parete.jpg")


def main() -> None:
	CARTELLA.mkdir(parents=True, exist_ok=True)
	neve_compatta()
	neve_rada()
	roccia_parete()
	for nome in ("neve_compatta.jpg", "neve_rada.jpg", "roccia_parete.jpg"):
		print("%-20s %4d KB" % (nome, (CARTELLA / nome).stat().st_size // 1024))


if __name__ == "__main__":
	main()
