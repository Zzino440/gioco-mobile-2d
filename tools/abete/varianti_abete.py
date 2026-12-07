#!/usr/bin/env python3
"""Varianti dell'abete a fronde (tools/abete/sorgente/abete_fronde.gltf, PR 70: fuori dal gioco, .gdignore).

Parte dal modello originale (8 m) e scrive cinque varianti più piccole, alla misura degli alberi
in stile Frostborn (3,5-5,5 m: dalla telecamera dall'alto si vedono intere). Le varianti cambiano
la struttura, non solo la scala: fronde in più o in meno, rami secchi tolti, tronco piegato dal vento.
Condividono le due texture dell'originale, quindi nessun peso in più oltre alla geometria.

Uso: python3 tools/abete/varianti_abete.py  (deterministico, riscrive i file in assets/models/natura/)
"""
import json
import math
import random
import struct
from pathlib import Path

import numpy as np

CARTELLA = Path(__file__).resolve().parents[2] / "assets" / "models" / "natura"
ORIGINALE = Path(__file__).resolve().parent / "sorgente" / "abete_fronde.gltf"

# nome: altezza finale (m), larghezza rispetto all'altezza scalata (1 = proporzioni originali),
# fronde tolte (quota), fronde doppie (rotazione delle copie in gradi, 0 = no), rami secchi tenuti,
# piega (spostamento in cima, in metri del modello finale), seme.
VARIANTI = {
	"abete_medio": dict(altezza=4.8, larghezza=1.15, togli=0.0, doppie=0, rami=True, piega=0.0, seme=1),
	"abete_folto": dict(altezza=5.4, larghezza=1.2, togli=0.0, doppie=38, rami=False, piega=0.0, seme=2),
	"abete_rado": dict(altezza=4.4, larghezza=1.1, togli=0.4, doppie=0, rami=True, piega=0.0, seme=3),
	"abete_giovane": dict(altezza=3.3, larghezza=1.25, togli=0.0, doppie=0, rami=False, piega=0.0, seme=4),
	"abete_piegato": dict(altezza=4.6, larghezza=1.1, togli=0.25, doppie=0, rami=True, piega=0.55, seme=5),
}

TIPI = {5126: ("f", 4), 5123: ("H", 2), 5125: ("I", 4)}
COMPONENTI = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def leggi(percorso: Path):
	g = json.loads(percorso.read_text())
	dati = (percorso.parent / g["buffers"][0]["uri"]).read_bytes()

	def accessor(i):
		a = g["accessors"][i]
		v = g["bufferViews"][a["bufferView"]]
		fmt, dim = TIPI[a["componentType"]]
		n = a["count"] * COMPONENTI[a["type"]]
		inizio = v.get("byteOffset", 0) + a.get("byteOffset", 0)
		arr = np.array(struct.unpack_from("<%d%s" % (n, fmt), dati, inizio))
		return arr.reshape(a["count"], COMPONENTI[a["type"]]) if COMPONENTI[a["type"]] > 1 else arr

	primitive = []
	for p in g["meshes"][0]["primitives"]:
		primitive.append(dict(
			pos=accessor(p["attributes"]["POSITION"]).astype(np.float64),
			nor=accessor(p["attributes"]["NORMAL"]).astype(np.float64),
			uv=accessor(p["attributes"]["TEXCOORD_0"]).astype(np.float64),
			idx=accessor(p["indices"]).astype(np.int64).reshape(-1, 3),
			materiale=p["material"],
		))
	return g, primitive


def isole(pr):
	"""Gruppi di triangoli collegati (vertici con la stessa posizione contano come uniti)."""
	n = len(pr["pos"])
	padre = list(range(n))

	def radice(a):
		while padre[a] != a:
			padre[a] = padre[padre[a]]
			a = padre[a]
		return a

	def unisci(a, b):
		ra, rb = radice(a), radice(b)
		if ra != rb:
			padre[ra] = rb

	chiavi = {}
	for i, p in enumerate(pr["pos"]):
		k = tuple(np.round(p, 4))
		if k in chiavi:
			unisci(i, chiavi[k])
		else:
			chiavi[k] = i
	for t in pr["idx"]:
		unisci(t[0], t[1])
		unisci(t[0], t[2])
	gruppi = {}
	for ti, t in enumerate(pr["idx"]):
		gruppi.setdefault(radice(t[0]), []).append(ti)
	return list(gruppi.values())


def sotto_mesh(pr, triangoli):
	usati = sorted({int(v) for t in triangoli for v in pr["idx"][t]})
	mappa = {v: i for i, v in enumerate(usati)}
	return dict(
		pos=pr["pos"][usati].copy(), nor=pr["nor"][usati].copy(), uv=pr["uv"][usati].copy(),
		idx=np.array([[mappa[int(v)] for v in pr["idx"][t]] for t in triangoli], dtype=np.int64),
	)


def unisci_pezzi(pezzi):
	pos, nor, uv, idx, base = [], [], [], [], 0
	for p in pezzi:
		pos.append(p["pos"]); nor.append(p["nor"]); uv.append(p["uv"]); idx.append(p["idx"] + base)
		base += len(p["pos"])
	return dict(pos=np.vstack(pos), nor=np.vstack(nor), uv=np.vstack(uv), idx=np.vstack(idx))


def centro_tronco(tronco, y):
	vicini = tronco["pos"][np.abs(tronco["pos"][:, 1] - y) < 0.35]
	if len(vicini) == 0:
		return np.array([0.0, y, 0.0])
	c = vicini.mean(axis=0)
	return np.array([c[0], y, c[2]])


def ruota_y(v, angolo):
	c, s = math.cos(angolo), math.sin(angolo)
	r = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
	return v @ r.T


def crea_variante(primitive, opzioni):
	casuale = random.Random(opzioni["seme"])
	corteccia, aghi = primitive
	gruppi_corteccia = sorted(isole(corteccia), key=len, reverse=True)
	tronco = sotto_mesh(corteccia, gruppi_corteccia[0])
	rami = [sotto_mesh(corteccia, g) for g in gruppi_corteccia[1:]] if opzioni["rami"] else []
	fronde = [sotto_mesh(aghi, g) for g in isole(aghi)]
	# Fronde tolte: mai quelle della cima, così la sagoma resta a punta.
	if opzioni["togli"] > 0:
		tenute = []
		for f in fronde:
			cima = f["pos"][:, 1].min() > 6.4
			if cima or casuale.random() > opzioni["togli"]:
				tenute.append(f)
		fronde = tenute
	# Fronde doppie: una copia ruotata attorno al tronco, un po' più corta, riempie i vuoti tra i rami.
	if opzioni["doppie"]:
		copie = []
		for f in fronde:
			base_y = f["pos"][:, 1].min()
			if base_y > 6.6:
				continue
			c = centro_tronco(tronco, base_y)
			angolo = math.radians(opzioni["doppie"] * (1 if casuale.random() < 0.5 else -1))
			pos = ruota_y(f["pos"] - c, angolo) * np.array([0.88, 1.0, 0.88]) + c
			pos[:, 1] += casuale.uniform(-0.15, 0.15)
			copie.append(dict(pos=pos, nor=ruota_y(f["nor"], angolo), uv=f["uv"].copy(), idx=f["idx"].copy()))
		fronde += copie
	pezzi = [dict(m, materiale=0) for m in [unisci_pezzi([tronco] + rami)]] + [dict(unisci_pezzi(fronde), materiale=1)]
	# Scala: altezza voluta; la larghezza scende meno dell'altezza, così l'abete piccolo resta tozzo e leggibile dall'alto.
	alto = max(p["pos"][:, 1].max() for p in pezzi)
	s = opzioni["altezza"] / alto
	scala = np.array([s * opzioni["larghezza"], s, s * opzioni["larghezza"]])
	for p in pezzi:
		y0 = p["pos"][:, 1].copy()
		p["pos"] = p["pos"] * scala
		p["nor"] = p["nor"] / scala
		# Piega del vento: spostamento che cresce col quadrato dell'altezza (la base resta ferma).
		if opzioni["piega"]:
			t = y0 / alto
			p["pos"][:, 0] += opzioni["piega"] * t * t
			pendenza = 2.0 * opzioni["piega"] * t / opzioni["altezza"]
			p["nor"][:, 1] -= p["nor"][:, 0] * pendenza
		p["nor"] /= np.linalg.norm(p["nor"], axis=1, keepdims=True)
	return pezzi


def scrivi(g_originale, pezzi, nome):
	g = json.loads(json.dumps(g_originale))
	dati = bytearray()
	g["accessors"], g["bufferViews"] = [], []

	def aggiungi(arr, tipo_comp, tipo, target, minmax=False):
		while len(dati) % 4:
			dati.append(0)
		fmt = TIPI[tipo_comp][0]
		piatto = arr.reshape(-1)
		grezzo = struct.pack("<%d%s" % (len(piatto), fmt), *(piatto.tolist() if fmt == "f" else [int(x) for x in piatto]))
		vista = dict(buffer=0, byteOffset=len(dati), byteLength=len(grezzo), target=target)
		if target == 34962:
			vista["byteStride"] = TIPI[tipo_comp][1] * COMPONENTI[tipo]
		g["bufferViews"].append(vista)
		dati.extend(grezzo)
		acc = dict(bufferView=len(g["bufferViews"]) - 1, componentType=tipo_comp, count=len(arr), type=tipo)
		if minmax:
			acc["min"] = arr.min(axis=0).tolist()
			acc["max"] = arr.max(axis=0).tolist()
		g["accessors"].append(acc)
		return len(g["accessors"]) - 1

	primitive = []
	for p in pezzi:
		primitive.append(dict(
			attributes=dict(
				POSITION=aggiungi(p["pos"].astype(np.float32), 5126, "VEC3", 34962, True),
				NORMAL=aggiungi(p["nor"].astype(np.float32), 5126, "VEC3", 34962),
				TEXCOORD_0=aggiungi(p["uv"].astype(np.float32), 5126, "VEC2", 34962),
			),
			indices=aggiungi(p["idx"].astype(np.uint16).reshape(-1), 5123, "SCALAR", 34963),
			material=p["materiale"],
		))
	nome_pascal = "".join(x.capitalize() for x in nome.split("_"))
	g["meshes"] = [dict(name=nome_pascal, primitives=primitive)]
	g["nodes"] = [dict(mesh=0, name=nome_pascal)]
	g["buffers"] = [dict(byteLength=len(dati), uri=nome + ".bin")]
	(CARTELLA / (nome + ".bin")).write_bytes(bytes(dati))
	(CARTELLA / (nome + ".gltf")).write_text(json.dumps(g, indent=1) + "\n")
	triangoli = sum(len(p["idx"]) for p in pezzi)
	alto = max(p["pos"][:, 1].max() for p in pezzi)
	largo = max(np.ptp(p["pos"][:, 0]) for p in pezzi)
	print("%-15s %5d triangoli, alto %.1f m, largo %.1f m, %d byte" % (nome, triangoli, alto, largo, len(dati)))


def main():
	g, primitive = leggi(ORIGINALE)
	for nome, opzioni in VARIANTI.items():
		scrivi(g, crea_variante(primitive, opzioni), nome)


if __name__ == "__main__":
	main()
