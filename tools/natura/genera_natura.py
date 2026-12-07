#!/usr/bin/env python3
"""Modelli della natura fatti in casa: alberi spogli, massi, sassi, cespugli e ciuffi d'erba secca.

Sostituiscono quelli dello Stylized Nature MegaKit. Tutto è scritto qui: le texture si disegnano con
numpy e Pillow, le forme si costruiscono con Blender usato come modulo Python (`pip install bpy`),
senza interfaccia. Stesso seme = stessi file, byte per byte.

Uso:  python3 tools/natura/genera_natura.py            (riscrive i file in assets/models/natura/)
      python3 tools/natura/genera_natura.py --solo=masso   (solo i modelli il cui nome contiene "masso")

Regole che il gioco impone (scripts/levels/valle.gd, assets/shaders/neve_sopra.gdshaderinc):
una mesh per file, base a quota zero, solo texture di colore, niente neve dipinta (la mette lo shader
sulle facce rivolte in alto); il materiale delle fronde contiene "Lea" ed è a ritaglio, quello
dell'erba si chiama esattamente "Grass".
"""
import hashlib
import json
import math
import random
import sys
from pathlib import Path

import bpy
import bmesh  # dopo bpy: esiste solo a Blender caricato
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

CARTELLA = Path(__file__).resolve().parents[2] / "assets" / "models" / "natura"
TEX_CORTECCIA = "spoglio_corteccia.png"
TEX_PIETRA = "pietra_natura.png"
TEX_CESPUGLIO = "cespuglio_foglie.png"
TEX_ERBA = "erba_secca.png"


# ---------------------------------------------------------------- texture

def _onde(lato: int, seme: int, termini: int, freq_max: int, potenza: float = 1.0) -> np.ndarray:
	"""Rumore che si ripete ai bordi: somma di sinusoidi a frequenze intere. Valori tra 0 e 1."""
	rng = np.random.default_rng(seme)
	y, x = np.mgrid[0:lato, 0:lato] / lato * math.tau
	somma = np.zeros((lato, lato))
	for _ in range(termini):
		fx, fy = rng.integers(-freq_max, freq_max + 1, 2)
		if fx == 0 and fy == 0:
			continue
		ampiezza = 1.0 / (math.hypot(fx, fy) ** potenza)
		somma += ampiezza * np.sin(fx * x + fy * y + rng.uniform(0, math.tau))
	somma -= somma.min()
	return somma / somma.max()


def _salva(rgb: np.ndarray, nome: str, lato: int) -> None:
	immagine = Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8))
	immagine.resize((lato, lato), Image.LANCZOS).save(CARTELLA / nome, optimize=True)


def texture_corteccia() -> None:
	"""Corteccia grigia di albero morto: fibre verticali, fessure scure, qualche chiazza chiara."""
	lato = 512
	y, x = np.mgrid[0:lato, 0:lato] / lato * math.tau
	storta = _onde(lato, 11, 30, 4) * 2.4
	fibre = 0.5 + 0.5 * np.sin(x * 14 + storta * 3.0 + np.sin(y * 2) * 0.8)
	fibre_fini = 0.5 + 0.5 * np.sin(x * 37 + storta * 5.0 + np.sin(y * 3 + 1.0) * 1.2)
	fessure = np.clip(1.0 - np.abs(fibre - 0.5) * 7.0, 0, 1) ** 2
	macchie = _onde(lato, 12, 60, 7)
	valore = 0.56 + 0.2 * (fibre - 0.5) + 0.1 * (fibre_fini - 0.5) + 0.22 * (macchie - 0.5) - 0.3 * fessure
	chiaro = np.array([0.66, 0.62, 0.58])
	scuro = np.array([0.2, 0.17, 0.16])
	rgb = scuro + (chiaro - scuro) * np.clip(valore, 0, 1)[..., None]
	_salva(rgb, TEX_CORTECCIA, 256)


def texture_pietra() -> None:
	"""Pietra grigia: chiazze larghe, grana fine, crepe sottili e qualche lichene chiaro."""
	lato = 512
	larghe = _onde(lato, 21, 50, 4)
	medie = _onde(lato, 22, 90, 12, 0.8)
	grana = _onde(lato, 23, 160, 60, 0.3)
	crepe_a = _onde(lato, 24, 40, 6)
	crepe_b = _onde(lato, 25, 40, 7)
	crepe = np.clip(1.0 - np.abs(crepe_a - 0.5) * 60.0, 0, 1) * np.clip((crepe_b - 0.55) * 6.0, 0, 1)
	licheni = np.clip((_onde(lato, 26, 80, 10) - 0.74) * 3.0, 0, 1)
	valore = 0.72 + 0.3 * (larghe - 0.5) + 0.22 * (medie - 0.5) + 0.12 * (grana - 0.5) - 0.22 * crepe
	freddo = np.array([0.74, 0.76, 0.8])
	caldo = np.array([0.8, 0.76, 0.7])
	tono = freddo + (caldo - freddo) * _onde(lato, 27, 30, 3)[..., None]
	rgb = tono * np.clip(valore, 0, 1)[..., None]
	rgb = rgb + (np.array([0.86, 0.88, 0.8]) - rgb) * (licheni * 0.3)[..., None]
	_salva(rgb, TEX_PIETRA, 256)


def texture_erba() -> None:
	"""Filo d'erba secca: paglia chiara in punta, più scura e bruna all'attacco, con fibre."""
	larghezza, altezza = 64, 128
	rng = np.random.default_rng(31)
	t = np.linspace(1, 0, altezza)[:, None] ** 0.8  # la prima riga dell'immagine è la punta (v = 1)
	fibre = np.repeat(rng.uniform(-0.06, 0.06, (1, larghezza)), altezza, 0)
	fibre = (fibre + np.roll(fibre, 1, 1)) / 2
	base = np.array([0.58, 0.52, 0.42])
	punta = np.array([0.96, 0.93, 0.82])
	rgb = base + (punta - base) * t[..., None] + fibre[..., None]
	Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).save(CARTELLA / TEX_ERBA, optimize=True)


def texture_cespuglio() -> None:
	"""Rametto di cespuglio d'inverno: legno sottile, foglioline coriacee verde scuro e bacche rosse.

	Disegnato a 2048 e ridotto a 512. La base del rametto è in basso al centro; la sagoma è
	frastagliata, con vuoti veri tra i rametti (ritaglio).
	"""
	lato = 2048
	rng = random.Random(41)
	immagine = Image.new("RGBA", (lato, lato), (0, 0, 0, 0))
	disegno = ImageDraw.Draw(immagine)

	def foglia(x: float, y: float, angolo: float, lunga: float, luce: float) -> None:
		larga = lunga * rng.uniform(0.4, 0.5)
		punti = []
		for i in range(14):
			a = i / 14 * math.tau
			# ovale a punta: più stretto verso la cima
			px = math.cos(a) * lunga * 0.5 + lunga * 0.5
			py = math.sin(a) * larga * 0.5 * (1.0 - 0.4 * math.cos(a))
			punti.append((x + px * math.cos(angolo) - py * math.sin(angolo), y + px * math.sin(angolo) + py * math.cos(angolo)))
		disegno.polygon(punti, fill=(int(40 + 62 * luce), int(74 + 80 * luce), int(44 + 40 * luce), 255))
		# metà in ombra e nervatura chiara: le foglie si leggono anche piccole
		meta = [(x, y)] + punti[7:] + [punti[0]]
		disegno.polygon(meta, fill=(int(30 + 55 * luce), int(60 + 72 * luce), int(38 + 36 * luce), 255))
		disegno.line([(x, y), (x + math.cos(angolo) * lunga * 0.9, y + math.sin(angolo) * lunga * 0.9)], fill=(int(78 + 80 * luce), int(112 + 80 * luce), int(64 + 50 * luce), 255), width=7)

	def bacche(x: float, y: float) -> None:
		for _ in range(rng.randint(2, 3)):
			bx, by = x + rng.uniform(-34, 34), y + rng.uniform(-34, 34)
			r = rng.uniform(22, 28)
			disegno.ellipse([bx - r, by - r, bx + r, by + r], fill=(142, 30, 30, 255))
			disegno.ellipse([bx - r * 0.5, by - r * 0.6, bx + r * 0.1, by], fill=(206, 80, 66, 255))

	def rametto(x: float, y: float, angolo: float, lungo: float, spesso: float, livello: int, t_luce: float) -> None:
		passi = max(3, int(lungo / 115))
		punti = [(x, y)]
		nodi = []
		for i in range(passi):
			angolo += rng.uniform(-0.14, 0.14)
			x += math.cos(angolo) * lungo / passi
			y += math.sin(angolo) * lungo / passi
			punti.append((x, y))
			nodi.append((x, y, angolo, (i + 1) / passi))
		for i in range(len(punti) - 1):
			disegno.line([punti[i], punti[i + 1]], fill=(74, 64, 50, 255), width=max(5, int(spesso * 0.8 * (1.0 - 0.7 * i / passi))))
		luce_ramo = rng.uniform(-0.14, 0.14)
		verso_figlio = rng.choice([-1, 1])
		for fx, fy, fa, t in nodi:
			if livello == 0 and 0.22 < t < 0.9:
				verso_figlio = -verso_figlio
				rametto(fx, fy, fa + verso_figlio * rng.uniform(0.6, 0.95), lungo * rng.uniform(0.34, 0.46) * (1.2 - 0.5 * t), spesso * 0.55, 1, t_luce + t * 0.3)
		for fx, fy, fa, t in nodi:
			if livello == 0 and t < 0.28:
				continue
			luce = min(1.0, max(0.0, 0.2 + 0.5 * t_luce + 0.4 * t + luce_ramo + rng.uniform(-0.08, 0.08)))
			for verso in (-1, 1):
				foglia(fx, fy, fa + verso * rng.uniform(0.65, 1.05), rng.uniform(150, 200) * (1.0 - 0.2 * t), luce)
			if rng.random() < 0.08:
				bacche(fx, fy)
		fx, fy, fa, _t = nodi[-1]
		foglia(fx, fy, fa, rng.uniform(170, 210), min(1.0, 0.65 + 0.4 * t_luce + luce_ramo))

	for inclinazione, lungo in ((-0.5, 1100), (0.48, 1060), (-0.2, 1500), (0.22, 1450), (0.0, 1680)):
		rametto(lato * 0.5, lato * 0.985, -math.pi / 2 + inclinazione, lungo, 34, 0, 0.0)

	piccola = immagine.resize((512, 512), Image.LANCZOS)
	# Colore anche nei pixel trasparenti, preso dai vicini: senza, il ritaglio lascia un bordo scuro.
	dati = np.asarray(piccola).astype(np.float64) / 255
	alfa = dati[..., 3]
	colore = dati[..., :3] * alfa[..., None]
	peso = alfa.copy()
	for _ in range(24):
		sfocato = np.asarray(Image.fromarray((np.clip(colore, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2))).astype(np.float64) / 255
		peso_sfocato = np.asarray(Image.fromarray((np.clip(peso, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2))).astype(np.float64) / 255
		vuoto = peso < 0.02
		colore[vuoto] = sfocato[vuoto]
		peso[vuoto] = peso_sfocato[vuoto]
	pieno = colore / np.maximum(peso, 1e-3)[..., None]
	pieno[alfa > 0.5] = dati[..., :3][alfa > 0.5]
	uscita = np.dstack([np.clip(pieno, 0, 1), alfa])
	Image.fromarray((uscita * 255).astype(np.uint8), "RGBA").save(CARTELLA / TEX_CESPUGLIO, optimize=True)


# ---------------------------------------------------------------- geometria (Blender: Z in alto)

class Forma:
	"""Raccoglie vertici, facce e UV di un modello; `normali` (facoltative) sono per vertice."""

	def __init__(self) -> None:
		self.vertici: list = []
		self.facce: list = []
		self.uv: list = []
		self.normali: dict = {}

	def vertice(self, p, normale=None) -> int:
		self.vertici.append(tuple(float(c) for c in p))
		if normale is not None:
			self.normali[len(self.vertici) - 1] = normale
		return len(self.vertici) - 1

	def faccia(self, indici, uv) -> None:
		self.facce.append(tuple(indici))
		self.uv.append([tuple(c) for c in uv])


def _unita(v: np.ndarray) -> np.ndarray:
	return v / max(1e-9, float(np.linalg.norm(v)))


def tubo(forma: Forma, punti: list, raggi: list, lati: int, giri_u: float = 2.0, metri_v: float = 1.1, v0: float = 0.0) -> None:
	"""Tubo lungo una linea spezzata, chiuso a punta sull'ultimo punto. Facce rivolte in fuori."""
	n = len(punti)
	asse = np.array([1.0, 0.0, 0.0])
	anelli = []
	v = v0
	for i in range(n):
		tangente = _unita(punti[min(i + 1, n - 1)] - punti[max(i - 1, 0)])
		asse = asse - tangente * float(asse @ tangente)
		if np.linalg.norm(asse) < 1e-4:
			asse = np.cross(tangente, np.array([0.0, 1.0, 0.0]))
		asse = _unita(asse)
		altro = np.cross(tangente, asse)
		if i > 0:
			v += float(np.linalg.norm(punti[i] - punti[i - 1])) / metri_v
		if i == n - 1:
			anelli.append(([forma.vertice(punti[i])], v))
			break
		anello = [forma.vertice(punti[i] + raggi[i] * (math.cos(k / lati * math.tau) * asse + math.sin(k / lati * math.tau) * altro)) for k in range(lati)]
		anelli.append((anello, v))
	for i in range(n - 1):
		(a, va), (b, vb) = anelli[i], anelli[i + 1]
		for k in range(lati):
			k2 = (k + 1) % lati
			u1, u2 = k / lati * giri_u, (k + 1) / lati * giri_u
			if len(b) == 1:
				forma.faccia((a[k], a[k2], b[0]), ((u1, va), (u2, va), ((u1 + u2) / 2, vb)))
			else:
				forma.faccia((a[k], a[k2], b[k2], b[k]), ((u1, va), (u2, va), (u2, vb), (u1, vb)))


def albero_spoglio(seme: int, altezza: float, raggio: float, rami: int, apertura: float, piega: tuple, doppio: bool = False, tronco_rotto: float = 0.0) -> Forma:
	"""Albero morto: tronco storto che si allarga alla base, rami contorti che salgono e finiscono a punta."""
	rng = random.Random(seme)
	forma = Forma()
	LATI = (7, 5, 4, 3)
	SEGMENTI = (7, 5, 3, 2)
	FIGLI = (rami, 4, 2, 0)

	def cresci(inizio: np.ndarray, direzione: np.ndarray, lungo: float, r0: float, livello: int, fase: float) -> None:
		segmenti = SEGMENTI[livello]
		punti = [inizio]
		raggi = []
		direzioni = []
		d = _unita(direzione)
		for i in range(segmenti):
			storta = 0.16 if livello == 0 else 0.34
			d = _unita(d + np.array([rng.uniform(-storta, storta), rng.uniform(-storta, storta), 0.1 + 0.16 * livello]))
			if livello == 0:
				d = _unita(d + np.array([piega[0], piega[1], 0.0]) * 0.1)
			punti.append(punti[-1] + d * lungo / segmenti)
			direzioni.append(d)
		for i in range(segmenti + 1):
			t = i / segmenti
			r = r0 * (1.0 - t) ** 0.75
			if livello == 0:
				r = r0 * (1.0 - 0.8 * t) * (1.0 + 0.75 * max(0.0, 1.0 - t * 5.0) ** 2)
			raggi.append(max(r, 0.018))
		tubo(forma, punti, raggi, LATI[livello], 2.0 if livello == 0 else 1.0)
		quanti = FIGLI[livello]
		for j in range(quanti):
			t = (0.34 + 0.6 * (j + rng.uniform(0.1, 0.9)) / quanti) if livello == 0 else rng.uniform(0.3, 0.9)
			i = min(segmenti - 1, int(t * segmenti))
			base = punti[i] + (punti[i + 1] - punti[i]) * (t * segmenti - i)
			lungo_asse = direzioni[i]
			angolo = fase + j * 2.4 + rng.uniform(-0.5, 0.5)
			lato_a = _unita(np.cross(lungo_asse, np.array([0.3, 0.2, 1.0]) if abs(lungo_asse[2]) < 0.95 else np.array([1.0, 0.0, 0.0])))
			lato_b = np.cross(lungo_asse, lato_a)
			fuori = math.cos(angolo) * lato_a + math.sin(angolo) * lato_b
			alzata = rng.uniform(0.35, 0.75) / apertura
			nuova = _unita(fuori + lungo_asse * alzata + np.array([0.0, 0.0, 0.25]))
			raggio_qui = raggi[i] + (raggi[i + 1] - raggi[i]) * (t * segmenti - i)
			lunghezza = lungo * rng.uniform(0.42, 0.62) * (1.2 - 0.55 * t) * (apertura if livello == 0 else 1.0)
			cresci(base - nuova * raggio_qui * 0.3, nuova, lunghezza, raggio_qui * rng.uniform(0.5, 0.62), livello + 1, rng.uniform(0, math.tau))

	su = np.array([0.0, 0.0, 1.0])
	lungo_tronco = altezza * (0.92 if tronco_rotto == 0.0 else tronco_rotto)
	cresci(np.array([0.0, 0.0, -0.12]), su, lungo_tronco, raggio, 0, rng.uniform(0, math.tau))
	if doppio:
		# secondo fusto che parte basso e si apre: sagoma a forcella
		cresci(np.array([0.0, 0.0, altezza * 0.16]), _unita(np.array([-piega[0] * 2 + 0.45, -piega[1] * 2 + 0.2, 1.0])), altezza * 0.66, raggio * 0.7, 1, 1.0)
	return forma


def rami_secchi(seme: int) -> Forma:
	"""Rami caduti a terra: tre rami storti, uno sull'altro, con qualche rametto. Da raccogliere a mani nude."""
	rng = random.Random(seme)
	forma = Forma()
	for i, (angolo, lungo, raggio, quota) in enumerate(((0.3, 1.5, 0.07, 0.07), (1.5, 1.25, 0.06, 0.14), (2.5, 1.0, 0.05, 0.1))):
		d = np.array([math.cos(angolo), math.sin(angolo), 0.0])
		punti = [-d * lungo * 0.5 + np.array([rng.uniform(-0.1, 0.1), rng.uniform(-0.1, 0.1), quota])]
		direzioni = []
		for _k in range(5):
			d = _unita(d + np.array([rng.uniform(-0.25, 0.25), rng.uniform(-0.25, 0.25), rng.uniform(-0.05, 0.08)]))
			punti.append(punti[-1] + d * lungo / 5)
			direzioni.append(d)
		raggi = [raggio * (1.0 - 0.75 * k / 5) for k in range(6)]
		tubo(forma, punti, raggi, 5, 1.0, 0.6)
		for k in (1, 2, 3):
			if rng.random() < 0.8:
				lato = _unita(np.cross(direzioni[k], np.array([0.0, 0.0, 1.0]))) * rng.choice((-1, 1))
				verso = _unita(direzioni[k] * 0.8 + lato + np.array([0.0, 0.0, rng.uniform(0.0, 0.5)]))
				corto = lungo * rng.uniform(0.2, 0.35)
				tubo(forma, [punti[k], punti[k] + verso * corto * 0.5 + np.array([0.0, 0.0, 0.02]), punti[k] + verso * corto], [raggi[k] * 0.55, raggi[k] * 0.35, 0.01], 4, 1.0, 0.6)
	return forma


def _blocco(rng: random.Random, suddivisioni: int, misure: tuple, tagli: int) -> tuple:
	"""Pezzo di roccia: una sfera ammaccata e poi spianata da tagli netti, come pietra spaccata dal gelo."""
	bm = bmesh.new()
	bmesh.ops.create_icosphere(bm, subdivisions=suddivisioni, radius=1.0)
	vertici = np.array([v.co[:] for v in bm.verts])
	facce = [tuple(v.index for v in f.verts) for f in bm.faces]
	bm.free()
	fase = [rng.uniform(0, math.tau) for _ in range(6)]
	gonfia = 1.0 + 0.07 * np.sin(vertici[:, 0] * 2.3 + fase[0]) * np.sin(vertici[:, 1] * 2.1 + fase[1]) + 0.05 * np.sin(vertici[:, 2] * 3.1 + fase[2] + vertici[:, 0] * 1.7)
	vertici *= gonfia[:, None]
	for i in range(tagli):
		normale = _unita(np.array([rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0.1, 0.5)]))
		quota = rng.uniform(0.58, 0.82)
		if i == 0:
			# la cima: un piano largo, appena inclinato, dove si posa la neve
			normale = _unita(np.array([rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), 1.0]))
			quota = rng.uniform(0.66, 0.76)
		sopra = vertici @ normale - quota
		vertici[sopra > 0] -= np.outer(sopra[sopra > 0], normale)
	vertici *= np.array(misure)
	return vertici, facce


def _fondi(vertici: np.ndarray, facce: list, voxel: float, triangoli: int) -> tuple:
	"""Fonde più blocchi in un pezzo unico: Blender ricostruisce la superficie esterna (voxel) e poi la
	semplifica fino a `triangoli`. Spariscono le giunzioni: resta una roccia sola, non pezzi accostati."""
	bpy.ops.wm.read_factory_settings(use_empty=True)
	mesh = bpy.data.meshes.new("grezzo")
	mesh.from_pydata([tuple(v) for v in vertici], [], facce)
	oggetto = bpy.data.objects.new("grezzo", mesh)
	bpy.context.scene.collection.objects.link(oggetto)
	ricostruisci = oggetto.modifiers.new("voxel", "REMESH")
	ricostruisci.mode = "VOXEL"
	ricostruisci.voxel_size = voxel
	semplifica = oggetto.modifiers.new("semplifica", "DECIMATE")
	semplifica.ratio = 0.5
	grafo = bpy.context.evaluated_depsgraph_get()
	fitto = oggetto.evaluated_get(grafo).to_mesh()
	quanti = sum(len(p.vertices) - 2 for p in fitto.polygons)
	oggetto.evaluated_get(grafo).to_mesh_clear()
	semplifica.ratio = min(1.0, triangoli / max(1, quanti) * 0.5)
	grafo = bpy.context.evaluated_depsgraph_get()
	finale = oggetto.evaluated_get(grafo).to_mesh()
	finale.calc_loop_triangles()
	nuovi = np.array([v.co[:] for v in finale.vertices])
	nuove = [tuple(t.vertices) for t in finale.loop_triangles]
	oggetto.evaluated_get(grafo).to_mesh_clear()
	return nuovi, nuove


def roccia(seme: int, pezzi: list, tagli: int = 12, triangoli: int = 0) -> Forma:
	"""Masso o sasso. `pezzi` = (suddivisioni, misure xyz, posizione xyz, rotazione); più pezzi vengono
	fusi in una roccia sola da `triangoli` triangoli."""
	rng = random.Random(seme)
	forma = Forma()
	tutti = np.zeros((0, 3))
	tutte = []
	fondo = 0.0
	for suddivisioni, misure, posizione, giro, *suoi in pezzi:
		# un pezzo può avere un numero di tagli suo (quinto valore): 0 = resta tondo, come un cumulo di terra
		vertici, facce = _blocco(rng, suddivisioni, misure, suoi[0] if suoi else tagli)
		c, s = math.cos(giro), math.sin(giro)
		vertici = vertici @ np.array([[c, s, 0], [-s, c, 0], [0, 0, 1]]) + np.array(posizione)
		tutte += [tuple(i + len(tutti) for i in f) for f in facce]
		tutti = np.vstack([tutti, vertici])
		fondo = min(fondo, -0.12 * misure[2])
	if len(pezzi) > 1:
		tutti, tutte = _fondi(tutti, tutte, 0.09 if max(p[1][0] for p in pezzi) > 0.6 else 0.03, triangoli)
	tutti[:, 2] = np.maximum(tutti[:, 2], fondo)
	for v in tutti:
		forma.vertice(v)
	for f in tutte:
		a, b, c3 = (tutti[i] for i in f)
		if max(a[2], b[2], c3[2]) <= fondo + 1e-6:
			continue  # il fondo non si vede mai
		normale = np.abs(np.cross(b - a, c3 - a))
		asse = int(np.argmax(normale))
		u, v = [(1, 2), (0, 2), (0, 1)][asse]
		metri = 1.9
		forma.faccia(f, tuple((tutti[i][u] / metri, tutti[i][v] / metri) for i in f))
	return forma


def cespuglio(seme: int, raggio: float, altezza: float, fronde: int, interne: int) -> Forma:
	"""Cespuglio basso: rametti a ritaglio che partono dal centro e ricadono in fuori, a cupola."""
	rng = random.Random(seme)
	forma = Forma()
	su = np.array([0.0, 0.0, 1.0])

	def fronda(angolo: float, alzata: float, lunga: float, larga: float, caduta: float, partenza: float, quota: float = 0.05) -> None:
		fuori = np.array([math.cos(angolo), math.sin(angolo), 0.0])
		lato = np.array([-math.sin(angolo), math.cos(angolo), 0.0])
		FILE, COLONNE = 5, 3
		griglia = []
		for i in range(FILE):
			t = i / (FILE - 1)
			pendenza = alzata - caduta * t * t
			centro = fuori * (partenza + lunga * (t * math.cos(alzata * 0.6))) + su * (quota + lunga * (t * math.sin(alzata) - caduta * 0.5 * t * t))
			meta = larga * (0.35 + 0.65 * math.sin(min(1.0, t * 1.5 + 0.12) * math.pi * 0.62))
			normale_piano = _unita(su * math.cos(pendenza) - fuori * math.sin(pendenza))
			riga = []
			for k in range(COLONNE):
				s = k / (COLONNE - 1) * 2 - 1
				punto = centro + lato * s * meta - normale_piano * abs(s) * meta * 0.28
				# normale ammorbidita: un po' il piano, un po' "su", un po' "in fuori": ombreggiatura da chioma piena
				normale = _unita(normale_piano * 0.35 + su * 0.4 + _unita(punto - np.array([0.0, 0.0, altezza * 0.2])) * 0.45)
				riga.append(forma.vertice(punto, normale))
			griglia.append(riga)
		for i in range(FILE - 1):
			for k in range(COLONNE - 1):
				u1, u2 = k / (COLONNE - 1), (k + 1) / (COLONNE - 1)
				v1, v2 = 0.015 + 0.97 * i / (FILE - 1), 0.015 + 0.97 * (i + 1) / (FILE - 1)
				forma.faccia((griglia[i][k], griglia[i][k + 1], griglia[i + 1][k + 1], griglia[i + 1][k]), ((u1, v1), (u2, v1), (u2, v2), (u1, v2)))

	for i in range(fronde):
		angolo = i / fronde * math.tau + rng.uniform(-0.2, 0.2)
		fronda(angolo, rng.uniform(0.5, 0.75), raggio * rng.uniform(0.8, 0.95), raggio * rng.uniform(0.5, 0.6), rng.uniform(0.9, 1.2), raggio * 0.22)
	# secondo giro, più in alto e più corto: riempie la cupola tra il bordo e il centro
	for i in range(fronde - 2):
		angolo = (i + 0.5) / (fronde - 2) * math.tau + rng.uniform(-0.2, 0.2)
		fronda(angolo, rng.uniform(0.8, 1.0), raggio * rng.uniform(0.75, 0.9), raggio * rng.uniform(0.48, 0.58), rng.uniform(1.2, 1.5), raggio * 0.05, altezza * 0.3)
	for i in range(interne):
		angolo = i / interne * math.tau + rng.uniform(-0.3, 0.3) + 0.5
		fronda(angolo, rng.uniform(1.0, 1.2), raggio * rng.uniform(0.7, 0.85), raggio * rng.uniform(0.45, 0.55), rng.uniform(1.4, 1.7), -raggio * 0.15, altezza * 0.62)
	return forma


def erba(seme: int, fili: int, altezza: float, raggio: float, piega: float) -> Forma:
	"""Ciuffo d'erba secca: fili sottili a punta che partono vicini e si aprono, i più esterni più piegati."""
	rng = random.Random(seme)
	forma = Forma()
	su = np.array([0.0, 0.0, 1.0])
	for i in range(fili):
		angolo = rng.uniform(0, math.tau)
		distanza = raggio * rng.uniform(0.0, 1.0) ** 0.8
		fuori = np.array([math.cos(angolo), math.sin(angolo), 0.0])
		giro = angolo + rng.uniform(-0.6, 0.6)
		verso = np.array([math.cos(giro), math.sin(giro), 0.0])
		lato = np.array([-math.sin(giro), math.cos(giro), 0.0])
		alto = altezza * rng.uniform(0.55, 1.0) * (1.0 - 0.25 * distanza / max(raggio, 1e-6))
		curva = piega * rng.uniform(0.5, 1.3) * (0.45 + distanza / max(raggio, 1e-6))
		largo = rng.uniform(0.07, 0.1) * (0.7 + 0.3 * altezza)
		base = fuori * distanza * 0.45
		# normale quasi verticale per tutti i fili: il ciuffo prende la luce in modo uniforme, senza un lato nero
		normale = _unita(su * 0.85 + verso * 0.3)
		u = rng.uniform(0.05, 0.6)
		u2 = u + 0.3
		# Due volte: fronte e retro con vertici propri (lo shader dell'erba non è a due facce).
		for retro in (False, True):
			righe = []
			for t in (0.0, 0.4, 0.75):
				centro = base + su * alto * t * (1.0 - 0.18 * curva * t) + verso * alto * curva * t * t
				meta = largo * (1.0 - t) ** 0.6
				righe.append((forma.vertice(centro - lato * meta, normale), forma.vertice(centro + lato * meta, normale), t))
			punta = forma.vertice(base + su * alto * (1.0 - 0.18 * curva) + verso * alto * curva, normale)
			for (a1, b1, t1), (a2, b2, t2) in zip(righe, righe[1:]):
				if retro:
					forma.faccia((b1, a1, a2, b2), ((u2, t1), (u, t1), (u, t2), (u2, t2)))
				else:
					forma.faccia((a1, b1, b2, a2), ((u, t1), (u2, t1), (u2, t2), (u, t2)))
			a, b, t = righe[-1]
			if retro:
				forma.faccia((b, a, punta), ((u2, t), (u, t), ((u + u2) / 2, 0.99)))
			else:
				forma.faccia((a, b, punta), ((u, t), (u2, t), ((u + u2) / 2, 0.99)))
	return forma


# ---------------------------------------------------------------- Blender: materiali ed esportazione

def _materiale(nome: str, texture: str, ritaglio: bool, cartella: Path = CARTELLA) -> bpy.types.Material:
	materiale = bpy.data.materials.new(nome)
	materiale.use_nodes = True
	nodi = materiale.node_tree
	bsdf = nodi.nodes["Principled BSDF"]
	immagine = nodi.nodes.new("ShaderNodeTexImage")
	immagine.image = bpy.data.images.load(str(cartella / texture))
	nodi.links.new(immagine.outputs["Color"], bsdf.inputs["Base Color"])
	bsdf.inputs["Roughness"].default_value = 0.9
	if ritaglio:
		tondo = nodi.nodes.new("ShaderNodeMath")
		tondo.operation = "ROUND"
		nodi.links.new(immagine.outputs["Alpha"], tondo.inputs[0])
		nodi.links.new(tondo.outputs[0], bsdf.inputs["Alpha"])
	materiale.use_backface_culling = not ritaglio
	return materiale


def esporta(nome: str, forma: Forma, materiale: str, texture: str, ritaglio: bool = False, spigoli: float = 180.0, cartella: Path = CARTELLA) -> None:
	"""Scrive <cartella>/<nome>.gltf (+ .bin) con una sola mesh e un solo materiale."""
	bpy.ops.wm.read_factory_settings(use_empty=True)
	mesh = bpy.data.meshes.new(nome)
	mesh.from_pydata(forma.vertici, [], forma.facce)
	strato = mesh.uv_layers.new(name="UVMap")
	i = 0
	for uv_faccia in forma.uv:
		for uv in uv_faccia:
			strato.data[i].uv = uv
			i += 1
	mesh.materials.append(_materiale(materiale, texture, ritaglio, cartella))
	mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
	mesh.update()
	if spigoli < 180.0:
		mesh.set_sharp_from_angle(angle=math.radians(spigoli))
	if forma.normali:
		mesh.normals_split_custom_set_from_vertices([forma.normali.get(i, (0.0, 0.0, 1.0)) for i in range(len(forma.vertici))])
	oggetto = bpy.data.objects.new(nome, mesh)
	bpy.context.scene.collection.objects.link(oggetto)
	percorso = cartella / (nome + ".gltf")
	bpy.ops.export_scene.gltf(filepath=str(percorso), export_format="GLTF_SEPARATE", export_keep_originals=True, export_yup=True, export_apply=True, export_tangents=False, export_animations=False, export_cameras=False, export_lights=False)
	dati = json.loads(percorso.read_text())
	for m in dati["materials"]:
		if ritaglio:
			m["alphaMode"] = "MASK"
			m["alphaCutoff"] = 0.5
		else:
			m.pop("alphaMode", None)
		m["doubleSided"] = ritaglio
	dati["asset"] = {"version": "2.0", "generator": "tools/natura/genera_natura.py"}
	# Godot reimporta un glTF solo se cambia il file .gltf: l'impronta del .bin lo fa cambiare insieme alla geometria
	# (senza, la cache di import della CI teneva la mesh vecchia quando cambiavano solo UV o vertici).
	if cartella != CARTELLA:
		dati["asset"]["extras"] = {"impronta_bin": hashlib.sha1(percorso.with_suffix(".bin").read_bytes()).hexdigest()[:12]}
	percorso.write_text(json.dumps(dati, indent="\t") + "\n")
	triangoli = sum(len(f) - 2 for f in forma.facce)
	xs = np.array(forma.vertici)
	print("%-18s %5d triangoli  %.2f x %.2f m, alto %.2f m  (%.1f KB)" % (nome, triangoli, np.ptp(xs[:, 0]), np.ptp(xs[:, 1]), xs[:, 2].max(), (cartella / (nome + ".bin")).stat().st_size / 1024))


# nome: (funzione che costruisce la forma, materiale, texture, ritaglio, angolo degli spigoli vivi)
MODELLI = {
	# Alberi spogli, alti come un abete medio: il gioco li riporta comunque a valle.gd ALTEZZA_SPOGLI.
	"albero_spoglio_1": (lambda: albero_spoglio(101, 4.6, 0.2, 5, 1.0, (0.3, 0.1)), "Bark_Spoglio", TEX_CORTECCIA, False, 180),
	"albero_spoglio_2": (lambda: albero_spoglio(102, 4.2, 0.22, 6, 1.35, (-0.2, 0.3)), "Bark_Spoglio", TEX_CORTECCIA, False, 180),
	"albero_spoglio_3": (lambda: albero_spoglio(103, 4.8, 0.18, 4, 0.8, (1.1, -0.5)), "Bark_Spoglio", TEX_CORTECCIA, False, 180),
	"albero_spoglio_4": (lambda: albero_spoglio(104, 4.4, 0.2, 4, 1.1, (-0.5, -0.4), doppio=True), "Bark_Spoglio", TEX_CORTECCIA, False, 180),
	"albero_spoglio_5": (lambda: albero_spoglio(105, 4.6, 0.26, 3, 1.2, (0.2, 0.6), tronco_rotto=0.55), "Bark_Spoglio", TEX_CORTECCIA, False, 180),
	# Massi (lato ~3,3 m come quelli di prima: il gioco li rimpicciolisce) e sassi.
	"masso_1": (lambda: roccia(201, [(3, (1.5, 1.25, 1.75), (0.0, 0.0, 0.2), 0.0), (2, (0.95, 0.8, 0.95), (0.95, -0.5, 0.1), 0.7)], triangoli=420), "Pietra", TEX_PIETRA, False, 28),
	"masso_2": (lambda: roccia(202, [(3, (1.65, 1.2, 1.45), (0.0, 0.0, 0.16), 0.3), (2, (0.8, 0.7, 0.8), (-1.1, 0.45, 0.08), 1.9)], triangoli=400), "Pietra", TEX_PIETRA, False, 28),
	"masso_3": (lambda: roccia(203, [(3, (1.35, 1.2, 1.95), (0.3, 0.2, 0.22), 1.1), (2, (1.1, 0.9, 1.2), (-0.95, -0.45, 0.14), 2.6), (2, (0.6, 0.55, 0.55), (0.3, -1.15, 0.06), 0.4)], triangoli=460), "Pietra", TEX_PIETRA, False, 28),
	"sasso_1": (lambda: roccia(301, [(2, (0.26, 0.2, 0.13), (0.0, 0.0, 0.016), 0.0)], 5), "Pietra", TEX_PIETRA, False, 28),
	"sasso_2": (lambda: roccia(302, [(2, (0.23, 0.24, 0.15), (0.0, 0.0, 0.018), 0.0)], 6), "Pietra", TEX_PIETRA, False, 28),
	"sasso_3": (lambda: roccia(303, [(2, (0.22, 0.17, 0.19), (0.0, 0.0, 0.022), 0.0)], 7), "Pietra", TEX_PIETRA, False, 28),
	"sasso_4": (lambda: roccia(304, [(2, (0.24, 0.15, 0.12), (0.0, 0.0, 0.014), 0.0)], 5), "Pietra", TEX_PIETRA, False, 28),
	# Piccole cose da raccogliere a mani nude (nodi "rami_secchi" e "sassi"): basse, senza ostacolo.
	"rami_secchi": (lambda: rami_secchi(601), "Bark_Spoglio", TEX_CORTECCIA, False, 180),
	"mucchio_sassi": (lambda: roccia(602, [(2, (0.3, 0.26, 0.22), (0.0, 0.0, 0.03), 0.0), (2, (0.24, 0.2, 0.18), (0.26, 0.06, 0.02), 1.0), (2, (0.22, 0.24, 0.17), (-0.1, 0.25, 0.02), 2.2), (2, (0.2, 0.17, 0.15), (-0.24, -0.1, 0.02), 0.6), (2, (0.19, 0.16, 0.16), (0.09, -0.24, 0.02), 1.7), (2, (0.2, 0.18, 0.17), (0.05, 0.04, 0.2), 2.9)], 7, triangoli=260), "Pietra", TEX_PIETRA, False, 28),
	# Pietre erette (menhir) e tumulo della Pietraia: stessa pietra dei massi. Il tumulo è un cumulo basso con il
	# cordolo di macigni e la porta di lastre (due stipiti e l'architrave) verso -Y, fuso in un pezzo solo.
	"pietra_eretta_1": (lambda: roccia(701, [(3, (0.46, 0.3, 1.45), (0.0, 0.0, 1.05), 0.2)], 9), "Pietra", TEX_PIETRA, False, 28),
	"pietra_eretta_2": (lambda: roccia(702, [(3, (0.56, 0.34, 1.1), (0.0, 0.0, 0.8), 1.1)], 9), "Pietra", TEX_PIETRA, False, 28),
	"pietra_eretta_3": (lambda: roccia(703, [(3, (0.4, 0.27, 1.75), (0.0, 0.0, 1.3), 2.3)], 9), "Pietra", TEX_PIETRA, False, 28),
	"tumulo": (lambda: roccia(704, [(3, (3.6, 3.6, 3.0), (0.0, 0.0, -1.2), 0.0, 0), (2, (0.42, 0.36, 1.25), (-0.95, -2.75, 0.85), 0.2), (2, (0.42, 0.36, 1.25), (0.95, -2.75, 0.85), -0.3), (2, (1.6, 0.55, 0.4), (0.0, -2.75, 1.75), 0.05), (2, (0.6, 0.3, 0.95), (0.0, -2.55, 0.7), 0.0), (2, (0.55, 0.42, 0.5), (2.34, -1.96, 0.12), 0.87), (2, (0.55, 0.42, 0.5), (3.04, -0.27, 0.12), 1.48), (2, (0.55, 0.42, 0.5), (2.64, 1.52, 0.12), 2.09), (2, (0.55, 0.42, 0.5), (1.43, 2.69, 0.12), 2.65), (2, (0.55, 0.42, 0.5), (-0.27, 3.04, 0.12), 3.23), (2, (0.55, 0.42, 0.5), (-1.88, 2.40, 0.12), 3.80), (2, (0.55, 0.42, 0.5), (-2.87, 1.04, 0.12), 4.36), (2, (0.55, 0.42, 0.5), (-2.95, -0.79, 0.12), 4.97), (2, (0.55, 0.42, 0.5), (-1.96, -2.34, 0.12), 5.58)], 6, triangoli=1100), "Pietra", TEX_PIETRA, False, 28),
	# Cespugli bassi a cupola (~2 m di diametro: il gioco li usa a 0,55-1).
	# Ciuffi d'erba secca (il gioco li usa a 0,5-0,9).
	"erba_alta": (lambda: erba(501, 38, 1.5, 0.45, 0.45), "Grass", TEX_ERBA, False, 180),
	"erba_bassa": (lambda: erba(502, 32, 0.95, 0.5, 0.65), "Grass", TEX_ERBA, False, 180),
	"erba_rada": (lambda: erba(503, 18, 1.25, 0.35, 0.55), "Grass", TEX_ERBA, False, 180),
}


def main() -> None:
	solo = next((a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--solo=")), "")
	CARTELLA.mkdir(parents=True, exist_ok=True)
	texture_corteccia()
	texture_pietra()
	texture_erba()
	# I cespugli non si generano più qui: nel gioco c'è cespuglio_3 (PR 90). `cespuglio()` resta come ricetta.
	for nome, (costruisci, materiale, texture, ritaglio, spigoli) in MODELLI.items():
		if solo in nome:
			esporta(nome, costruisci(), materiale, texture, ritaglio, spigoli)


if __name__ == "__main__":
	main()
