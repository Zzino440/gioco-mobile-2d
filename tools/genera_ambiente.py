#!/usr/bin/env python3
"""Genera il pacchetto di modelli dell'ambientazione (assets/models/ambiente/*.glb).

Modelli originali, fatti da codice: nessuna texture, colori nei vertici, un materiale solo
("ColoriVertice") per modello, quindi una chiamata di disegno. Base a terra (y = 0), misure in metri.
La neve NON è nel modello: la mette lo shader del gioco (assets/shaders/neve_sopra_colori.gdshader,
scelto da Valle._materiale_neve per i materiali che si chiamano "ColoriVertice").

Uso (stesso risultato a ogni lancio, i semi sono fissi):
    pip install numpy scipy trimesh manifold3d fast_simplification
    python3 tools/genera_ambiente.py                # scrive i .glb
    python3 tools/genera_ambiente.py --anteprima D  # in più, immagini di controllo in D (serve matplotlib)
Elenco e misure: docs/ambiente.md (riscritto da questo script).
"""
import json
import struct
import sys
import zlib
from pathlib import Path

import numpy as np
import trimesh
from trimesh.smoothing import filter_taubin
from trimesh.transformations import rotation_matrix

RADICE = Path(__file__).resolve().parent.parent
USCITA = RADICE / "assets" / "models" / "ambiente"

# ------------------------------------------------------------------ colori (sRGB 0-255)
ROCCIA, ROCCIA_FASCIA = (118, 124, 134), (96, 102, 114)
ROVINA, ROVINA_FASCIA = (128, 128, 124), (104, 106, 106)
LICHENE = (94, 108, 70)
CORTECCIA, LEGNO, LEGNO_SCURO, LEGNO_TAGLIO = (78, 62, 50), (124, 96, 68), (88, 66, 48), (176, 146, 104)
AGHI, AGHI_PUNTA = (40, 62, 52), (70, 96, 78)
BETULLA, BETULLA_SEGNI, RAMETTI = (208, 206, 198), (58, 56, 56), (84, 62, 56)
CESPUGLIO, GINEPRO, BACCA = (62, 84, 62), (58, 88, 86), (150, 44, 48)
ERBA_SECCA, FELCE, BRINA_FOGLIA, ACONITO = (172, 152, 104), (104, 146, 138), (160, 196, 196), (98, 74, 146)
GHIACCIO, GHIACCIO_CHIARO = (150, 192, 216), (206, 230, 240)
FERRO, BRONZO, RUNA = (58, 60, 66), (150, 118, 62), (96, 170, 220)
TELA, STOFFA, STOFFA_SEGNO = (150, 130, 98), (116, 48, 44), (190, 178, 148)
CENERE, TERRA = (42, 40, 40), (92, 96, 80)
VENE = {"rame": ((196, 104, 52), (86, 150, 120)), "ferro": ((122, 58, 40), (88, 44, 36)),
        "argento": ((204, 210, 220), (168, 176, 190)), "brina": ((120, 196, 240), (190, 232, 250))}


def seme(nome):
    return zlib.crc32(nome.encode())


def rumore(p, s, ottave=3, freq=2.0):
    """Rumore morbido 3D (somma di seni), tra circa -1 e 1."""
    rng = np.random.default_rng(s)
    v = np.zeros(len(p)); amp = 1.0; tot = 0.0
    for _ in range(ottave):
        for _ in range(5):
            d = rng.normal(size=3); d /= np.linalg.norm(d)
            v += amp * np.sin(p @ d * freq + rng.uniform(0, 6.28)); tot += amp
        amp *= 0.55; freq *= 2.0
    return v / tot * 2.2


# ------------------------------------------------------------------ forme di base
def guscio(punti):
    return trimesh.convex.convex_hull(np.asarray(punti, float))


def tronco_cono(r0, r1, h, n=6, fase=0.0):
    a = np.arange(n) * 2 * np.pi / n + fase
    pt = [[np.cos(x) * r0, 0, np.sin(x) * r0] for x in a]
    pt += [[0, h, 0]] if r1 < 1e-4 else [[np.cos(x) * r1, h, np.sin(x) * r1] for x in a]
    return guscio(pt)


def ramo(p0, p1, r0, r1, n=5):
    p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
    d = p1 - p0; lung = np.linalg.norm(d)
    m = tronco_cono(r0, r1, lung, n)
    m.apply_transform(trimesh.geometry.align_vectors([0, 1, 0], d / lung))
    m.apply_translation(p0)
    return m


def scatola(w, h, d, rng=None, storto=0.0):
    m = trimesh.creation.box([w, h, d])
    m.apply_translation([0, h / 2, 0])
    if rng is not None and storto:
        m.vertices = m.vertices + rng.uniform(-storto, storto, m.vertices.shape)
    return m


def tornio(profilo, n=8, rng=None, storto=0.0):
    """Solido di rotazione chiuso da un profilo [(raggio, y), ...] dal basso in alto."""
    a = np.arange(n) * 2 * np.pi / n
    v, f = [], []
    for r, y in profilo:
        for x in a:
            k = 1.0 + (rng.uniform(-storto, storto) if rng is not None and storto else 0.0)
            v.append([np.cos(x) * r * k, y, np.sin(x) * r * k])
    for i in range(len(profilo) - 1):
        for j in range(n):
            p, q = i * n + j, i * n + (j + 1) % n
            f += [[p, q, p + n], [q, q + n, p + n]]
    v += [[0, profilo[0][1], 0], [0, profilo[-1][1], 0]]
    b, t, u = len(v) - 2, len(v) - 1, (len(profilo) - 1) * n
    for j in range(n):
        f += [[b, (j + 1) % n, j], [t, u + j, u + (j + 1) % n]]
    m = trimesh.Trimesh(v, f, process=True)
    m.fix_normals()
    return m


def striscia(p0, verso, su, lung, larg, seg=4, arco=0.0):
    """Foglia o telo: striscia sottile a due facce. `larg(t)` è la mezza larghezza lungo la striscia."""
    p0, verso, su = (np.asarray(x, float) for x in (p0, verso, su))
    verso /= np.linalg.norm(verso)
    lato = np.cross(verso, su); lato /= np.linalg.norm(lato)
    v, f = [], []
    for i in range(seg + 1):
        t = i / seg
        c = p0 + verso * lung * t + su * arco * np.sin(np.pi * t)
        v += [c - lato * larg(t), c + lato * larg(t)]
    for i in range(seg):
        a, b, c, d = 2 * i, 2 * i + 1, 2 * i + 2, 2 * i + 3
        f += [[a, b, c], [b, d, c], [a, c, b], [b, c, d]]
    return trimesh.Trimesh(v, f, process=False)


def gira(m, angolo, asse=(0, 1, 0), punto=None):
    m.apply_transform(rotation_matrix(angolo, asse, punto))
    return m


def sposta(m, x=0.0, y=0.0, z=0.0):
    m.apply_translation([x, y, z])
    return m


def taglia(m, normale, distanza):
    """Toglie la parte del solido oltre il piano (normale, distanza dall'origine): faccia di frattura netta."""
    n = np.asarray(normale, float); n /= np.linalg.norm(n)
    lama = trimesh.creation.box([40, 40, 40]); lama.apply_translation([0, 0, 20])
    asse = np.cross([0, 0, 1.0], n)
    if np.linalg.norm(asse) > 1e-6:
        lama.apply_transform(rotation_matrix(np.arccos(np.clip(n[2], -1, 1)), asse))
    lama.apply_translation(n * distanza)
    return trimesh.boolean.difference([m, lama], engine="manifold")


def blocco(rng, sx, sy, sz, stretta=None, extra=10, spigolo=0.15):
    """Blocco di pietra: poligono irregolare sotto, più stretto e spostato sopra, qualche rigonfiamento."""
    stretta = rng.uniform(0.5, 0.8) if stretta is None else stretta
    nb, nt = rng.integers(5, 8), rng.integers(3, 6)
    a = np.sort(rng.uniform(0, 2 * np.pi, nb)); rb = rng.uniform(0.75, 1.0, nb)
    sotto = np.c_[np.cos(a) * rb, np.full(nb, -1.0), np.sin(a) * rb]
    a2 = np.sort(rng.uniform(0, 2 * np.pi, nt)); rt = rng.uniform(0.5, 1.0, nt) * stretta
    fuori = rng.uniform(-0.25, 0.25, 2)
    sopra = np.c_[np.cos(a2) * rt + fuori[0], 1.0 + rng.uniform(-spigolo, spigolo * 1.5, nt), np.sin(a2) * rt + fuori[1]]
    k = max(2, extra // 3)
    a3 = rng.uniform(0, 2 * np.pi, k); y3 = rng.uniform(-0.6, 0.6, k)
    r3 = (1 - (y3 + 1) / 2 * (1 - stretta)) * rng.uniform(0.95, 1.12, k)
    mezzo = np.c_[np.cos(a3) * r3, y3, np.sin(a3) * r3]
    m = guscio(np.vstack([sotto, sopra, mezzo]) * np.array([sx, sy, sz]) / 2)
    return sposta(m, y=sy / 2)


def ammorbidisci(m, facce, s, giri=3, grana=0.012):
    """Suddivide, smussa, aggiunge una grana leggera e riporta al numero di facce voluto."""
    lato = max(m.extents) / 14
    v, f = trimesh.remesh.subdivide_to_size(m.vertices, m.faces, max_edge=lato)
    m = trimesh.Trimesh(v, f, process=True)
    c0, e0 = m.centroid.copy(), m.extents.copy()
    filter_taubin(m, lamb=0.5, nu=-0.53, iterations=giri)
    m.vertices = (m.vertices - m.centroid) * (e0 / m.extents) + c0
    misura = m.extents.max()
    m.vertices = m.vertices + m.vertex_normals * (rumore(m.vertices / misura, s) * grana * misura)[:, None]
    if len(m.faces) > facce:
        m = m.simplify_quadric_decimation(face_count=facce)
    m.vertices[:, 1] = np.maximum(m.vertices[:, 1], 0.0)
    m.merge_vertices()
    return m


def ciottolo(m, facce, s, giri=5):
    """Pietra singola con gli spigoli consumati (da un blocco o da una scatola posati a terra): niente cubi."""
    return ammorbidisci(m, facce, s, giri=giri, grana=0.02)


def masso(rng, misure, lobi=(), tagli=2, facce=300, s=0, grana=0.012):
    """Masso unico: un blocco più eventuali lobi fusi dentro, tagliato da piani di frattura e posato a terra."""
    parti = [blocco(rng, *misure)]
    for (m2, dove) in lobi:
        parti.append(sposta(blocco(rng, *m2), *dove))
    m = trimesh.boolean.union(parti, engine="manifold") if len(parti) > 1 else parti[0]
    for _ in range(tagli):
        d = rng.normal(size=3); d[1] = abs(d[1]) * 0.8 + 0.3; d /= np.linalg.norm(d)
        m = taglia(m, d, (misure[0] + misure[2]) / 4 * rng.uniform(0.8, 1.0) + d[1] * misure[1] * 0.45)
    m = taglia(m, [0, -1, 0], -0.02 * misure[1])
    sposta(m, y=-m.bounds[0][1])
    return ammorbidisci(m, facce, s, grana=grana)


# ------------------------------------------------------------------ colore e montaggio
def parte(m, colore, piega="piatto", s=0, var=8.0, luce=0.3, ombra=0.4, extra=None):
    """Prepara un pezzo: spigoli (piatto, o lisci sotto `piega` gradi) e colore per vertice.
    Il colore ha solo una sfumatura leggera (più chiaro in alto, più scuro a terra), non luci dipinte."""
    if piega == "piatto":
        m.unmerge_vertices()
    else:
        m = trimesh.graph.smooth_shade(m, angle=np.radians(piega))
    p, n = np.array(m.vertices), np.array(m.vertex_normals)
    c = np.array(colore, float)[None].repeat(len(p), 0)
    if extra is not None:
        c = extra(p, n, c)
    c = c * (1 - luce / 2 + luce * (n[:, 1] * 0.5 + 0.5))[:, None]
    c = c * (0.8 + 0.2 * np.clip(p[:, 1] / ombra, 0, 1))[:, None]
    c = c + rumore(p * 1.6, s + 5)[:, None] * var
    return p, n, np.clip(c, 0, 255), np.array(m.faces)


def pietra(s, base=ROCCIA, fascia=ROCCIA_FASCIA, vena=None, ghiaccio=False):
    """Colore della roccia: strati, chiazze di lichene, e a richiesta venature di minerale o crosta di ghiaccio."""
    def f(p, n, c):
        t = np.clip((np.sin(p[:, 1] * 7 + rumore(p * 0.8, s + 2, 2) * 1.2) - 0.1) * 2, 0, 1)[:, None]
        c = np.array(base, float) * (1 - t) + np.array(fascia, float) * t
        lic = (rumore(p * 3.5, s + 9, 2) > 0.85) & (n[:, 1] > 0.15)
        c[lic] = c[lic] * 0.55 + np.array(LICHENE) * 0.45
        if vena is not None:
            r = rumore(p * 1.9, s + 21, 2)
            dentro = np.clip(1 - np.abs(r) / 0.22, 0, 1)[:, None]
            tinta = np.where((rumore(p * 3.1, s + 22, 2) > 0.2)[:, None], np.array(vena[1], float), np.array(vena[0], float))
            c = c * (1 - dentro) + tinta * dentro
        if ghiaccio:
            g = np.clip((n[:, 1] - 0.05 + rumore(p * 2.0, s + 4, 2) * 0.25) / 0.3, 0, 1)[:, None]
            c = c * (1 - g) + np.array(GHIACCIO, float) * g
        return c
    return f


def teste_chiare(asse=0, colore=LEGNO_TAGLIO):
    """Le facce di taglio dei tronchi (rivolte lungo `asse`) sono di legno chiaro."""
    def f(p, n, c):
        c[np.abs(n[:, asse]) > 0.85] = colore
        return c
    return f


def scrivi_glb(percorso, pezzi):
    p = np.vstack([x[0] for x in pezzi]).astype(np.float32)
    p[:, 1] = np.maximum(p[:, 1], 0.0)  # niente sotto terra: la base è a y = 0
    p[:, 1] -= p[:, 1].min()
    n = np.vstack([x[1] for x in pezzi]).astype(np.float32)
    # glTF vuole i colori dei vertici lineari: da sRGB a lineare qui, una volta sola.
    lin = (np.vstack([x[2] for x in pezzi]) / 255.0) ** 2.2
    c = np.c_[np.round(lin * 255), np.full(len(p), 255)].astype(np.uint8)
    facce, base = [], 0
    for x in pezzi:
        facce.append(x[3] + base); base += len(x[0])
    f = np.vstack(facce).astype(np.uint32).ravel()
    blocchi, viste, inizio = [], [], 0
    for dati, bersaglio in ((f, 34963), (p, 34962), (n, 34962), (c, 34962)):
        b = dati.tobytes(); b += b"\0" * (-len(b) % 4)
        viste.append({"buffer": 0, "byteOffset": inizio, "byteLength": len(dati.tobytes()), "target": bersaglio})
        blocchi.append(b); inizio += len(b)
    doc = {
        "asset": {"version": "2.0", "generator": "tools/genera_ambiente.py"},
        "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": percorso.stem}],
        "materials": [{"name": "ColoriVertice", "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0.0, "roughnessFactor": 0.9}}],
        "meshes": [{"name": percorso.stem, "primitives": [{"attributes": {"POSITION": 1, "NORMAL": 2, "COLOR_0": 3}, "indices": 0, "material": 0}]}],
        "buffers": [{"byteLength": inizio}], "bufferViews": viste,
        "accessors": [
            {"bufferView": 0, "componentType": 5125, "count": len(f), "type": "SCALAR"},
            {"bufferView": 1, "componentType": 5126, "count": len(p), "type": "VEC3", "min": p.min(0).tolist(), "max": p.max(0).tolist()},
            {"bufferView": 2, "componentType": 5126, "count": len(n), "type": "VEC3"},
            {"bufferView": 3, "componentType": 5121, "count": len(c), "type": "VEC4", "normalized": True},
        ],
    }
    testo = json.dumps(doc, separators=(",", ":")).encode(); testo += b" " * (-len(testo) % 4)
    corpo = b"".join(blocchi)
    with open(percorso, "wb") as file:
        file.write(struct.pack("<4sII", b"glTF", 2, 28 + len(testo) + len(corpo)))
        file.write(struct.pack("<I4s", len(testo), b"JSON") + testo)
        file.write(struct.pack("<I4s", len(corpo), b"BIN\0") + corpo)
    return len(f) // 3, p.max(0) - p.min(0), p.min(0)[1]


# ------------------------------------------------------------------ alberi
def palco(rng, r, h, y, n=8, fase=0.0):
    """Un giro di rami del pino: cono a stella con le punte che scendono."""
    a = np.arange(n) * 2 * np.pi / n + fase
    v = [[0, y + h, 0]]
    for i, x in enumerate(a):
        k = (1.0 if i % 2 == 0 else 0.68) * rng.uniform(0.9, 1.1)
        v.append([np.cos(x) * r * k, y - (0.22 if i % 2 == 0 else 0.05) * h, np.sin(x) * r * k])
    v.append([0, y + 0.12 * h, 0])
    f = []
    for i in range(n):
        f += [[0, 1 + (i + 1) % n, 1 + i], [n + 1, 1 + i, 1 + (i + 1) % n]]
    m = trimesh.Trimesh(v, f, process=True); m.fix_normals()
    return m


def aghi(p, n, c):
    d = np.clip(np.hypot(p[:, 0], p[:, 2]) / (np.hypot(p[:, 0], p[:, 2]).max() + 1e-6), 0, 1)[:, None]
    return np.array(AGHI, float) * (1 - d * 0.7) + np.array(AGHI_PUNTA, float) * d * 0.7


def pino(rng, s, alt, raggio, palchi):
    pezzi = [parte(tronco_cono(alt * 0.035 + 0.03, alt * 0.012, alt * 0.8, 6), CORTECCIA, 50, s)]
    y0 = alt * 0.2
    for i in range(palchi):
        t = i / (palchi - 1) if palchi > 1 else 1.0
        h = (alt - y0) / palchi * 1.55
        m = palco(rng, raggio * (1 - t * 0.78), h, y0 + (alt - y0 - h * 0.8) * t, 8, rng.uniform(0, 6.28))
        gira(m, rng.uniform(-0.05, 0.05), (1, 0, 0))
        pezzi.append(parte(m, AGHI, "piatto", s + i, var=6, ombra=1.5, extra=aghi))
    return pezzi


def pino_secco(rng, s, alt=5.5):
    pezzi, p = [], np.zeros(3)
    r = alt * 0.04
    for i in range(4):
        q = p + np.array([rng.uniform(-0.18, 0.18), alt / 4, rng.uniform(-0.18, 0.18)])
        pezzi.append(parte(ramo(p, q, r, r * 0.68, 6), CORTECCIA, 50, s + i, luce=0.2))
        for _ in range(2 if i else 0):
            a = rng.uniform(0, 6.28); lung = rng.uniform(0.5, 1.1) * (1.2 - i * 0.2)
            b = p + (q - p) * rng.uniform(0.2, 0.9)
            fine = b + np.array([np.cos(a) * lung, lung * rng.uniform(0.15, 0.6), np.sin(a) * lung])
            pezzi.append(parte(ramo(b, fine, r * 0.35, 0.012, 4), CORTECCIA, "piatto", s, luce=0.2))
        p, r = q, r * 0.68
    pezzi.append(parte(ramo(p, p + [0.05, 0.5, 0.0], r, 0.0, 5), CORTECCIA, "piatto", s))
    return pezzi


def tronco_caduto(rng, s):
    lung, r = rng.uniform(2.4, 3.4), rng.uniform(0.2, 0.28)
    m = ramo([-lung / 2, r * 0.9, 0], [lung / 2, r * 0.75, 0], r, r * 0.8, 8)
    pezzi = [parte(m, CORTECCIA, 50, s, extra=teste_chiare(0))]
    for _ in range(3):
        x = rng.uniform(-lung * 0.35, lung * 0.4); a = rng.uniform(-1.2, 1.2)
        pezzi.append(parte(ramo([x, r * 1.3, 0], [x + 0.1, r + np.cos(a) * 0.5, np.sin(a) * 0.5], 0.06, 0.02, 4), CORTECCIA, "piatto", s))
    return pezzi


def ceppo(rng, s):
    r, h = rng.uniform(0.28, 0.4), rng.uniform(0.35, 0.6)
    def anelli(p, n, c):
        su = n[:, 1] > 0.85
        c[su] = np.array(LEGNO_TAGLIO) * (0.82 + 0.18 * np.cos(np.hypot(p[su, 0], p[su, 2]) * 60))[:, None]
        return c
    pezzi = [parte(tornio([(r * 1.15, 0), (r, h * 0.3), (r * 0.92, h)], 8, rng, 0.06), CORTECCIA, 50, s, extra=anelli)]
    for i in range(rng.integers(3, 6)):
        a = rng.uniform(0, 6.28)
        d = np.array([np.cos(a), 0, np.sin(a)])
        pezzi.append(parte(ramo(d * r * 0.6 + [0, h * 0.35, 0], d * r * rng.uniform(1.6, 2.1) + [0, 0.02, 0], r * 0.3, r * 0.1, 5), CORTECCIA, 50, s))
    return pezzi


def betulla(rng, s, alt=6.0):
    def segni(p, n, c):
        scuro = rumore(p * np.array([3.0, 9.0, 3.0]), s + 3, 2) > 0.75
        c[scuro] = BETULLA_SEGNI
        return c
    pezzi, p, r = [], np.zeros(3), alt * 0.022 + 0.03
    for i in range(5):
        q = p + np.array([rng.uniform(-0.12, 0.12), alt * 0.17, rng.uniform(-0.12, 0.12)])
        pezzi.append(parte(ramo(p, q, r, r * 0.8, 6), BETULLA, 50, s + i, var=5, luce=0.15, extra=segni))
        if i >= 1:
            for _ in range(2):
                a = rng.uniform(0, 6.28); lung = rng.uniform(0.9, 1.6) * (1.15 - i * 0.12)
                d = np.array([np.cos(a) * 0.6, 0.8, np.sin(a) * 0.6])
                b = p + (q - p) * rng.uniform(0.3, 0.9); fine = b + d * lung
                pezzi.append(parte(ramo(b, fine, r * 0.4, 0.02, 4), RAMETTI, "piatto", s, luce=0.15))
                for _ in range(2):
                    a2 = a + rng.uniform(-1.0, 1.0); m0 = b + d * lung * rng.uniform(0.4, 0.8)
                    pezzi.append(parte(ramo(m0, m0 + np.array([np.cos(a2) * 0.35, 0.5, np.sin(a2) * 0.35]) * rng.uniform(0.6, 1.0), 0.02, 0.006, 3), RAMETTI, "piatto", s, luce=0.15))
        p, r = q, r * 0.8
    pezzi.append(parte(ramo(p, p + [0.0, alt * 0.15, 0.05], r, 0.008, 4), RAMETTI, "piatto", s))
    return pezzi


# ------------------------------------------------------------------ rocce e vene
def sassi(rng, s):
    pezzi = []
    for i in range(rng.integers(5, 8)):
        d = rng.uniform(0.18, 0.42)
        m = ciottolo(blocco(rng, d * 1.3, d * 0.7, d, extra=4), 36, s + i)
        a, r = rng.uniform(0, 6.28), rng.uniform(0.0, 0.6)
        sposta(gira(m, rng.uniform(0, 6.28)), np.cos(a) * r, 0.0, np.sin(a) * r)
        pezzi.append(parte(m, ROCCIA, 60, s + i, extra=pietra(s + i)))
    return pezzi


def roccia_da_scavo(nome, stadio, vena=None):
    """Roccia o vena da spaccare col piccone, in tre stadi: 1 intatta, 2 scavata, 3 quasi esaurita."""
    s = seme(nome)
    rng = np.random.default_rng(s)
    corpo = blocco(rng, 1.7, 1.05, 1.45, 0.68, 12, 0.12)
    dietro = sposta(blocco(rng, 1.05, 1.0, 0.95, 0.6), -0.15, 0.12, -0.38)
    fianco = sposta(blocco(rng, 0.95, 0.7, 0.9, 0.65), 0.42, 0.0, 0.08)
    davanti = sposta(blocco(rng, 0.7, 0.5, 0.65, 0.7), -0.45, 0.0, 0.5)
    parti = [corpo, davanti] + ([dietro, fianco] if stadio == 1 else [])
    m = trimesh.boolean.union(parti, engine="manifold")
    for _ in range(3):
        d = rng.normal(size=3); d[1] = abs(d[1]) * 0.8 + 0.3; d /= np.linalg.norm(d)
        m = taglia(m, d, rng.uniform(0.75, 0.95) + d[1] * 0.4)
    if stadio == 2:
        m = taglia(taglia(m, [0.35, 1, 0.2], 0.95), [-0.8, 0.6, 0.5], 0.75)
    if stadio == 3:
        m = taglia(m, [0.2, 1, -0.25], 0.5)
    m = taglia(m, [0, -1, 0], 0.0)
    m = ammorbidisci(m, {1: 420, 2: 340, 3: 260}[stadio], s)
    pezzi = [parte(m, ROCCIA, 38, s, extra=pietra(s, vena=vena))]
    rs = np.random.default_rng(s + stadio)
    for i in range(stadio):  # detriti a terra: più si scava, più ce ne sono
        a, d = rs.uniform(0, 6.28), rs.uniform(0.16, 0.26)
        b = sposta(blocco(rs, d * 1.3, d * 0.7, d, extra=3), np.cos(a) * 0.98, -0.02, np.sin(a) * 0.98)
        pezzi.append(parte(b, ROCCIA, 45, s + i, extra=pietra(s + i, vena=vena)))
    return pezzi


# ------------------------------------------------------------------ piante basse
def ciuffo(rng, r, schiaccia=0.75):
    v = rng.normal(size=(13, 3))
    v = v / np.linalg.norm(v, axis=1)[:, None] * rng.uniform(0.82, 1.1, (13, 1)) * r
    return guscio(v * [1, schiaccia, 1])


def cespuglio(rng, s, colore, n=6, largo=0.5, alto=0.75, punte=False, bacche=0):
    pezzi = []
    for i in range(n):
        a, d = rng.uniform(0, 6.28), rng.uniform(0.0, largo * 0.6)
        r = rng.uniform(0.24, 0.36) * largo * 2
        m = ciuffo(rng, r, 1.5 if punte else 0.8)
        sposta(m, np.cos(a) * d, r * (1.1 if punte else 0.6) + rng.uniform(0, alto * 0.25), np.sin(a) * d)
        pezzi.append(parte(m, colore, "piatto", s + i, var=9, luce=0.45, ombra=0.6))
        for _ in range(bacche):
            v = rng.normal(size=3); v[1] = abs(v[1]) * 0.6; v /= np.linalg.norm(v)
            b = sposta(guscio(np.vstack([np.eye(3), -np.eye(3)]) * 0.04), *(m.centroid + v * r * 0.9))
            pezzi.append(parte(b, BACCA, "piatto", s, var=4))
    return pezzi


def erba_secca(rng, s):
    pezzi = []
    for i in range(14):
        a, d = rng.uniform(0, 6.28), rng.uniform(0.0, 0.1)
        base = np.array([np.cos(a) * d, 0, np.sin(a) * d])
        cima = base + np.array([np.cos(a) * rng.uniform(0.05, 0.3), rng.uniform(0.3, 0.65), np.sin(a) * rng.uniform(0.05, 0.3)])
        pezzi.append(parte(ramo(base, cima, 0.022, 0.0, 3), ERBA_SECCA, "piatto", s + i, var=10, ombra=0.3))
    return pezzi


def foglie_a_raggiera(rng, s, colore, n, lung, larg, alza, arco, seg=4, dente=0.0):
    pezzi = []
    for i in range(n):
        a = i * 2 * np.pi / n + rng.uniform(-0.2, 0.2)
        verso = [np.cos(a), alza * rng.uniform(0.7, 1.3), np.sin(a)]
        forma = lambda t: larg * np.sin(np.pi * min(t * 1.25 + 0.04, 1.0)) * (1 - dente * (int(t * seg) % 2)) + 0.004
        m = striscia([0, 0.03, 0], verso, [0, 1, 0], lung * rng.uniform(0.8, 1.15), forma, seg, arco)
        pezzi.append(parte(m, colore, "piatto", s + i, var=8, luce=0.2, ombra=0.25))
    return pezzi


def aconito(rng, s):
    pezzi = foglie_a_raggiera(rng, s, (58, 86, 60), 5, 0.3, 0.07, 0.35, 0.05, 3)
    for i in range(3):
        a = rng.uniform(0, 6.28)
        cima = np.array([np.cos(a) * 0.1, rng.uniform(0.55, 0.8), np.sin(a) * 0.1])
        pezzi.append(parte(ramo([0, 0, 0], cima, 0.015, 0.008, 3), (70, 96, 66), "piatto", s))
        for k in range(5):
            p = cima * (0.5 + k * 0.11); b = rng.uniform(0, 6.28)
            fiore = ramo(p, p + [np.cos(b) * 0.06, 0.03, np.sin(b) * 0.06], 0.035, 0.0, 4)
            pezzi.append(parte(fiore, ACONITO, "piatto", s + k, var=8, ombra=0.1))
    return pezzi


# ------------------------------------------------------------------ ghiaccio
def lastra(rng, r, spessore):
    a = np.sort(rng.uniform(0, 2 * np.pi, 5)); k = rng.uniform(0.5, 1.0, 5)
    pt = [[np.cos(x) * r * q, 0, np.sin(x) * r * q] for x, q in zip(a, k)]
    pt += [[np.cos(x) * r * q * 0.8, spessore, np.sin(x) * r * q * 0.8] for x, q in zip(a, k)]
    return guscio(pt)


def ghiaccio_colore(p, n, c):
    t = np.clip(n[:, 1], 0, 1)[:, None]
    return np.array(GHIACCIO, float) * (1 - t) + np.array(GHIACCIO_CHIARO, float) * t


def schegge_ghiaccio(rng, s):
    pezzi = []
    for i in range(7):
        m = lastra(rng, rng.uniform(0.35, 0.7), rng.uniform(0.06, 0.12))
        a, d = rng.uniform(0, 6.28), rng.uniform(0.0, 0.7)
        gira(m, rng.uniform(0.15, 0.7), (rng.normal(), 0, rng.normal()))
        sposta(m, np.cos(a) * d, 0.0, np.sin(a) * d); sposta(m, y=-m.bounds[0][1] - 0.02)
        pezzi.append(parte(m, GHIACCIO, "piatto", s + i, var=5, luce=0.1, ombra=0.1, extra=ghiaccio_colore))
    return pezzi


def ghiaccioli(rng, s, n=8, largo=0.35, alto=1.1, centro=(0, 0, 0)):
    pezzi = []
    for i in range(n):
        a, d = rng.uniform(0, 6.28), rng.uniform(0.0, largo)
        h = alto * rng.uniform(0.3, 1.0) * (1 - d / largo * 0.5)
        base = np.array(centro) + [np.cos(a) * d, -0.02, np.sin(a) * d]
        cima = base + [rng.uniform(-0.08, 0.08), h, rng.uniform(-0.08, 0.08)]
        pezzi.append(parte(ramo(base, cima, h * 0.13 + 0.03, 0.0, 5), GHIACCIO, "piatto", s + i, var=5, luce=0.1, ombra=0.1, extra=ghiaccio_colore))
    return pezzi


# ------------------------------------------------------------------ contenitori
def trave(p0, p1, lato, colore, s):
    """Trave squadrata tra due punti."""
    return parte(ramo(p0, p1, lato * 0.71, lato * 0.71, 4), colore, "piatto", s, var=6)


def cassa(rng, s, lato=0.85, rotta=False):
    t, m = 0.07, lato / 2
    pezzi = [parte(sposta(scatola(lato - t, lato - t - (0.25 if rotta else 0), lato - t), y=t / 2), LEGNO, "piatto", s, var=9)]
    for x in (-m + t / 2, m - t / 2):
        for z in (-m + t / 2, m - t / 2):
            if not (rotta and x > 0 and z > 0):
                pezzi.append(trave([x, 0, z], [x, lato, z], t, LEGNO_SCURO, s))
    for y in (t / 2, lato - t / 2):
        if rotta and y > m:
            continue
        for k in (-m + t / 2, m - t / 2):
            pezzi.append(trave([-m, y, k], [m, y, k], t, LEGNO_SCURO, s))
            pezzi.append(trave([k, y, -m], [k, y, m], t, LEGNO_SCURO, s))
    if rotta:
        for i in range(4):
            asse = gira(sposta(scatola(lato * rng.uniform(0.6, 0.95), 0.03, 0.12), rng.uniform(0.3, 0.9), 0.0, rng.uniform(-0.6, 0.6)), rng.uniform(0, 6.28))
            pezzi.append(parte(asse, LEGNO, "piatto", s + i, var=9))
    return pezzi


def mezzo_cilindro(larg, raggio, n=6):
    pt = []
    for x in (-larg / 2, larg / 2):
        pt += [[x, np.sin(a) * raggio, np.cos(a) * raggio] for a in np.linspace(0, np.pi, n + 1)]
    return guscio(pt)


def forziere(rng, s, w=1.0, h=0.42, d=0.6, legno=LEGNO, metallo=FERRO, runico=False):
    r = d / 2
    pezzi = [parte(scatola(w, h, d), legno, "piatto", s, var=9),
             parte(sposta(mezzo_cilindro(w, r), y=h), legno, 40, s, var=9)]
    for x in ([-w * 0.36, 0, w * 0.36] if runico else [-w * 0.32, w * 0.32]):
        pezzi.append(parte(sposta(scatola(0.08, h + 0.01, d + 0.03), x=x), metallo, "piatto", s, var=5))
        pezzi.append(parte(sposta(mezzo_cilindro(0.08, r + 0.015), x, h), metallo, 40, s, var=5))
    pezzi.append(parte(sposta(scatola(0.14, 0.16, 0.05), y=h - 0.1, z=r), metallo, "piatto", s, var=5))
    if runico:
        pezzi.append(parte(sposta(scatola(w + 0.06, 0.07, d + 0.06), y=0.0), metallo, "piatto", s, var=5))
        for x in (-w * 0.18, w * 0.18):  # rune sul davanti: tratti sottili azzurri
            for (dx, dy, ang, lung) in ((0, 0.2, 0.0, 0.2), (0.035, 0.24, 0.8, 0.1), (0.035, 0.16, -0.8, 0.1)):
                tratto = gira(scatola(0.022, lung, 0.012), ang, (0, 0, 1), [0, lung / 2, 0])
                pezzi.append(parte(sposta(tratto, x + dx, dy - lung / 2, r + 0.004), RUNA, "piatto", s, var=3, luce=0.0, ombra=0.01))
    return pezzi


def barile(rng, s):
    pezzi = [parte(tornio([(0.27, 0), (0.33, 0.22), (0.35, 0.45), (0.33, 0.68), (0.27, 0.9)], 10), LEGNO, 40, s, var=9, extra=lambda p, n, c: np.where((n[:, 1] > 0.85)[:, None], np.array(LEGNO_SCURO, float), c))]
    for y, r in ((0.14, 0.315), (0.72, 0.325)):
        pezzi.append(parte(tornio([(r, y), (r + 0.012, y + 0.03), (r, y + 0.06)], 10), FERRO, 40, s, var=4))
    return pezzi


def sacco(rng, s):
    m = tornio([(0.05, 0), (0.3, 0.04), (0.36, 0.28), (0.3, 0.52), (0.11, 0.66), (0.15, 0.76), (0.04, 0.74)], 8, rng, 0.07)
    m.vertices[:, 0] += m.vertices[:, 1] * 0.12
    laccio = sposta(tornio([(0.125, 0.64), (0.135, 0.665), (0.125, 0.69)], 6), x=0.08)
    return [parte(m, TELA, 60, s, var=9), parte(laccio, LEGNO_SCURO, "piatto", s)]


# ------------------------------------------------------------------ accampamento
def cerchio_falo(rng, s):
    pezzi = [parte(tornio([(0.5, 0), (0.42, 0.03)], 10), CENERE, "piatto", s, var=4, ombra=0.01)]
    for i in range(9):
        a = i * 2 * np.pi / 9
        d = rng.uniform(0.24, 0.32)
        m = sposta(gira(ciottolo(blocco(rng, d * 1.2, d * 0.75, d, extra=4), 32, s + i), rng.uniform(0, 6.28)), np.cos(a) * 0.62, 0.0, np.sin(a) * 0.62)
        pezzi.append(parte(m, ROCCIA, 60, s + i, extra=pietra(s + i)))
    for i in range(4):
        a = i * np.pi / 2 + 0.4
        m = ramo([np.cos(a) * 0.4, 0.05, np.sin(a) * 0.4], [-np.cos(a) * 0.08, 0.36, -np.sin(a) * 0.08], 0.06, 0.05, 6)
        pezzi.append(parte(m, (60, 46, 40), 50, s + i, extra=teste_chiare(1, (36, 32, 32))))
    return pezzi


def steccato(rng, s, lung=2.0):
    pezzi = []
    for x in (-lung / 2 + 0.08, lung / 2 - 0.08):
        pezzi.append(parte(sposta(scatola(0.13, 1.05, 0.13, rng, 0.012), x=x), LEGNO_SCURO, "piatto", s, var=8))
        pezzi.append(parte(sposta(tronco_cono(0.092, 0.0, 0.12, 4, np.pi / 4), x, 1.05), LEGNO_SCURO, "piatto", s))
    for y in (0.38, 0.8):
        k = rng.uniform(-0.04, 0.04)
        pezzi.append(trave([-lung / 2, y + k, 0.07], [lung / 2, y - k, 0.07], 0.085, LEGNO, s))
    pezzi.append(trave([-lung / 2 + 0.15, 0.32, 0.12], [lung / 2 - 0.15, 0.86, 0.12], 0.06, LEGNO, s + 1))
    return pezzi


def palo_stendardo(rng, s):
    pezzi = [parte(ramo([0, 0, 0], [0, 3.3, 0], 0.06, 0.045, 6), LEGNO_SCURO, 50, s),
             parte(ramo([-0.5, 3.0, 0], [0.5, 3.0, 0], 0.03, 0.03, 5), LEGNO_SCURO, 50, s),
             parte(ramo([0, 3.3, 0], [0, 3.48, 0], 0.05, 0.0, 4), FERRO, "piatto", s)]
    def telo(t):
        return 0.42 if t < 0.8 else 0.42 * (1 - (t - 0.8) / 0.2 * 0.75)
    for lato, x in ((1, 0.21), (1, -0.21)):  # due lembi: fondo a coda di rondine
        m = striscia([x, 2.98, 0.04], [0, -1, 0.05], [0, 0, 1], 1.5, lambda t: 0.21 if t < 0.8 else 0.21 * (1 - (t - 0.8) / 0.2), 5, 0.06)
        pezzi.append(parte(m, STOFFA, "piatto", s, var=7, luce=0.1, ombra=0.01))
    segno = striscia([0, 2.55, 0.1], [0, -1, 0.04], [0, 0, 1], 0.5, lambda t: 0.16 * np.sin(np.pi * t) + 0.004, 4, 0.03)
    pezzi.append(parte(segno, STOFFA_SEGNO, "piatto", s, var=5, luce=0.1, ombra=0.01))
    return pezzi


def rastrelliera(rng, s):
    pezzi = []
    for x in (-0.8, 0.8):
        for z in (-0.3, 0.3):
            pezzi.append(parte(ramo([x, 0, z], [x, 1.25, z * 0.15], 0.045, 0.04, 5), LEGNO_SCURO, 50, s))
    for y, z in ((1.2, 0.0), (0.45, 0.2)):
        pezzi.append(trave([-0.9, y, z], [0.9, y, z], 0.07, LEGNO, s))
    for i, x in enumerate((-0.5, -0.1, 0.3)):
        cima = np.array([x, 1.95, -0.12])
        pezzi.append(parte(ramo([x, 0.02, 0.42], cima, 0.022, 0.02, 5), LEGNO, 50, s + i))
        pezzi.append(parte(ramo(cima, cima + [0, 0.26, -0.06], 0.045, 0.0, 4), FERRO, "piatto", s))
    scudo = tornio([(0.36, 0), (0.36, 0.035), (0.09, 0.07)], 10)
    sposta(gira(scudo, np.pi / 2 - 0.25, (1, 0, 0)), 0.62, 0.42, 0.34)
    pezzi.append(parte(scudo, (104, 78, 58), 40, s, var=8, extra=lambda p, n, c: np.where((np.hypot(p[:, 0] - 0.62, p[:, 1] - 0.45) < 0.12)[:, None], np.array(FERRO, float), c)))
    return pezzi


def banco_lavoro(rng, s):
    pezzi = [parte(sposta(scatola(1.6, 0.1, 0.7, rng, 0.01), y=0.8), LEGNO, "piatto", s, var=9),
             parte(sposta(scatola(1.4, 0.05, 0.55), y=0.22), LEGNO, "piatto", s, var=9)]
    for x in (-0.7, 0.7):
        for z in (-0.27, 0.27):
            pezzi.append(parte(sposta(scatola(0.1, 0.8, 0.1), x, 0, z), LEGNO_SCURO, "piatto", s, var=7))
    pezzi.append(parte(sposta(scatola(0.22, 0.14, 0.18), -0.55, 0.9, 0.2), FERRO, "piatto", s, var=4))
    pezzi.append(parte(ramo([0.1, 0.93, -0.1], [0.5, 0.93, 0.05], 0.022, 0.022, 5), LEGNO_SCURO, 50, s))
    pezzi.append(parte(gira(sposta(scatola(0.09, 0.07, 0.17), 0.5, 0.9, 0.05), 0.35), FERRO, "piatto", s, var=4))
    pezzi.append(parte(sposta(scatola(0.4, 0.04, 0.12), 0.2, 0.9, 0.22), LEGNO_TAGLIO, "piatto", s, var=6))
    return pezzi


def incudine(rng, s):
    pezzi = [parte(tornio([(0.33, 0), (0.3, 0.2), (0.29, 0.42)], 9, rng, 0.04), CORTECCIA, 50, s, extra=teste_chiare(1, LEGNO))]
    for (w, h, d, y) in ((0.36, 0.07, 0.26, 0.42), (0.2, 0.13, 0.16, 0.49), (0.5, 0.11, 0.2, 0.62)):
        pezzi.append(parte(sposta(scatola(w, h, d), y=y), FERRO, "piatto", s, var=4, luce=0.4))
    pezzi.append(parte(ramo([0.25, 0.685, 0], [0.5, 0.7, 0], 0.075, 0.0, 6), FERRO, 40, s, var=4, luce=0.4))
    return pezzi


def ruota(r=0.45):
    return gira(sposta(tornio([(r, 0), (r, 0.07), (r * 0.25, 0.1)], 10), y=-0.035), np.pi / 2, (0, 0, 1))


def carro(rng, s):
    pezzi = [parte(sposta(scatola(1.7, 0.08, 0.95, rng, 0.01), y=0.55), LEGNO, "piatto", s, var=9)]
    for z in (-0.45, 0.45):
        pezzi.append(parte(sposta(scatola(1.7, 0.3, 0.05), y=0.63, z=z), LEGNO, "piatto", s, var=9))
    for x in (-0.83, 0.83):
        pezzi.append(parte(sposta(scatola(0.05, 0.3, 0.9), x, 0.63), LEGNO, "piatto", s, var=9))
    pezzi.append(parte(ramo([0, 0.45, -0.6], [0, 0.45, 0.6], 0.04, 0.04, 6), LEGNO_SCURO, 50, s))
    for z in (-0.58, 0.58):
        m = sposta(gira(ruota(), np.pi / 2 * np.sign(z)), 0, 0.45, z)
        pezzi.append(parte(m, LEGNO_SCURO, 40, s, var=8, extra=lambda p, n, c: np.where((np.hypot(p[:, 0], p[:, 1] - 0.45) > 0.4)[:, None], np.array(FERRO, float), c)))
        pezzi.append(trave([0.8, 0.5, z * 0.7], [2.1, 0.06, z * 0.7], 0.07, LEGNO_SCURO, s))
    return pezzi


def catasta_legna(rng, s):
    pezzi = []
    for riga, quanti in enumerate((5, 4, 3)):
        for i in range(quanti):
            r = rng.uniform(0.09, 0.115)
            y, z = 0.105 + riga * 0.185, (i - (quanti - 1) / 2) * 0.22
            m = ramo([-0.42 + rng.uniform(-0.04, 0.04), y, z], [0.42 + rng.uniform(-0.04, 0.04), y, z], r, r * 0.95, 6)
            pezzi.append(parte(m, CORTECCIA, 50, s + riga * 7 + i, extra=teste_chiare(0)))
    for z in (-0.6, 0.6):
        pezzi.append(parte(ramo([0, 0, z], [0, 0.75, z * 0.95], 0.04, 0.03, 5), LEGNO_SCURO, 50, s))
    return pezzi


def palo_torcia(rng, s):
    pezzi = [parte(ramo([0, 0, 0], [0.03, 1.7, 0], 0.06, 0.045, 6), LEGNO_SCURO, 50, s)]
    for i in range(4):
        a = i * np.pi / 2
        pezzi.append(parte(ramo([0.03, 1.62, 0], [0.03 + np.cos(a) * 0.13, 1.95, np.sin(a) * 0.13], 0.014, 0.012, 4), FERRO, "piatto", s))
    pezzi.append(parte(sposta(tornio([(0.135, 0), (0.145, 0.025), (0.135, 0.05)], 8), 0.03, 1.9), FERRO, "piatto", s))
    pezzi.append(parte(sposta(ciuffo(rng, 0.1, 1.2), 0.03, 1.85), (40, 34, 32), "piatto", s, var=5))
    return pezzi


# ------------------------------------------------------------------ rovine
def pietra_runica(rng, s):
    alt, larg, sp = rng.uniform(2.0, 2.6), rng.uniform(0.9, 1.2), 0.32
    m = blocco(rng, larg, alt, sp, 0.62, 8, 0.1)
    m = ammorbidisci(m, 220, s, grana=0.008)
    pezzi = [parte(m, ROVINA, 38, s, extra=pietra(s, ROVINA, ROVINA_FASCIA))]
    for i in range(7):  # rune incise: tratti sottili in rilievo sul davanti, in colonna
        y = alt * (0.25 + i * 0.075); lung = rng.uniform(0.1, 0.16)
        for (dx, ang, k) in ((0, 0.0, 1.0), (0.04, rng.choice([-0.8, 0.8]), 0.6)):
            vicini = np.hypot(m.vertices[:, 0] - dx, m.vertices[:, 1] - y) < 0.2
            z = m.vertices[vicini, 2].max() if vicini.any() else sp / 2
            tratto = gira(scatola(0.028, lung * k, 0.03), ang, (0, 0, 1), [0, lung * k / 2, 0])
            pezzi.append(parte(sposta(tratto, dx, y, z - 0.01), (52, 70, 98), "piatto", s, var=3, luce=0.0, ombra=0.01))
    return pezzi


def muro_rotto(rng, s, lung=3.0):
    pezzi, y = [], 0.0
    righe = rng.integers(3, 6)
    for r in range(righe):
        x, fine = -lung / 2 + rng.uniform(0, 0.25) * (r % 2), lung / 2 - (lung * 0.75 * r / righe) * rng.uniform(0.7, 1.1)
        h = rng.uniform(0.28, 0.36)
        while x < fine:
            w = rng.uniform(0.4, 0.75)
            m = ciottolo(scatola(w + 0.02, h + 0.03, rng.uniform(0.5, 0.6), rng, 0.05), 34, s + len(pezzi), 4)
            sposta(gira(m, rng.uniform(-0.06, 0.06)), x + w / 2, y - 0.015, rng.uniform(-0.03, 0.03))
            pezzi.append(parte(m, ROVINA, 55, s + len(pezzi), extra=pietra(s + len(pezzi), ROVINA, ROVINA_FASCIA)))
            x += w
        y += h
    for i in range(3):
        m = ciottolo(scatola(rng.uniform(0.35, 0.6), 0.3, 0.45, rng, 0.05), 34, s + 60 + i, 4)
        sposta(gira(gira(m, rng.uniform(-0.3, 0.3), (1, 0, 0)), rng.uniform(0, 6.28)), lung * rng.uniform(0.1, 0.5), 0.0, rng.uniform(0.5, 1.0) * rng.choice([-1, 1]))
        sposta(m, y=-m.bounds[0][1] - 0.03)
        pezzi.append(parte(m, ROVINA, 55, s + 50 + i, extra=pietra(s + i, ROVINA, ROVINA_FASCIA)))
    return pezzi


def ingresso_tumulo(rng, s):
    cupola = tornio([(2.9, 0), (2.6, 0.5), (1.9, 1.2), (0.9, 1.65), (0.2, 1.75)], 12, rng, 0.06)
    cupola.vertices[:, 2] -= 1.6
    pezzi = [parte(cupola, TERRA, 60, s, var=10, ombra=0.8)]
    for x in (-0.75, 0.75):
        m = ammorbidisci(sposta(blocco(rng, 0.55, 1.6, 0.6, 0.85, 6), x, 0, 1.05), 90, s)
        pezzi.append(parte(m, ROVINA, 40, s + int(x * 10), extra=pietra(s, ROVINA, ROVINA_FASCIA)))
    architrave = sposta(gira(blocco(rng, 0.55, 2.2, 0.7, 0.9, 6), np.pi / 2, (0, 0, 1), [0, 0, 0]), 1.1, 1.75, 1.05)
    pezzi.append(parte(ammorbidisci(sposta(architrave, y=1.55 - architrave.bounds[0][1]), 110, s + 3), ROVINA, 40, s + 3, extra=pietra(s + 3, ROVINA, ROVINA_FASCIA)))
    pezzi.append(parte(sposta(scatola(1.0, 1.55, 0.5), z=0.72), (18, 18, 22), "piatto", s, var=2, luce=0.0, ombra=0.01))
    for x in (-1.5, 1.45, -2.1, 2.0):
        d = rng.uniform(0.5, 0.8)
        m = sposta(ciottolo(blocco(rng, d, d * rng.uniform(0.8, 1.4), d * 0.8, extra=5), 40, s + int(x * 7)), x, 0.0, 0.9 - abs(x) * 0.25)
        pezzi.append(parte(m, ROVINA, 60, s + int(x * 7), extra=pietra(s + int(x * 7), ROVINA, ROVINA_FASCIA)))
    return pezzi


def colonna_spezzata(rng, s):
    pezzi = [parte(ciottolo(scatola(0.95, 0.2, 0.95, rng, 0.03), 40, s, 3), ROVINA, 55, s, extra=pietra(s, ROVINA, ROVINA_FASCIA))]
    y, n = 0.18, rng.integers(2, 4)
    for i in range(n):
        h = rng.uniform(0.45, 0.6)
        m = gira(tornio([(0.36, 0), (0.34, h * 0.5), (0.35, h)], 8, rng, 0.03), rng.uniform(0, 6.28))
        if i == n - 1:  # il rocchio in cima è spezzato di traverso
            alto = m.vertices[:, 1] > h * 0.9
            m.vertices[alto, 1] += m.vertices[alto, 0] * 0.55 - 0.12
        pezzi.append(parte(sposta(m, rng.uniform(-0.02, 0.02), y), ROVINA, 40, s + i, extra=pietra(s + i, ROVINA, ROVINA_FASCIA)))
        y += h
    caduto = gira(tornio([(0.35, -0.25), (0.34, 0.25)], 8, rng, 0.03), np.pi / 2, (0, 0, 1))
    sposta(gira(caduto, rng.uniform(0, 6.28)), 0.95, 0.33, rng.uniform(-0.4, 0.4))
    pezzi.append(parte(caduto, ROVINA, 40, s + 9, extra=pietra(s + 9, ROVINA, ROVINA_FASCIA)))
    return pezzi


def ometto(rng, s):
    pezzi, y = [], 0.0
    for i in range(rng.integers(5, 8)):
        d = 0.75 * (1 - i * 0.11)
        h = d * rng.uniform(0.3, 0.42)
        m = ciottolo(blocco(rng, d, h, d * rng.uniform(0.7, 0.95), 0.9, 5, 0.05), 44, s + i, 7)
        sposta(gira(m, rng.uniform(0, 6.28)), rng.uniform(-0.04, 0.04), y - 0.02, rng.uniform(-0.04, 0.04))
        pezzi.append(parte(m, ROCCIA, 60, s + i, extra=pietra(s + i)))
        y += m.bounds[1][1] - m.bounds[0][1] - 0.05
    return pezzi


# ------------------------------------------------------------------ elenco del pacchetto
def elenco():
    """[(categoria, nome, funzione(rng, seme) -> pezzi)]"""
    e = []
    def piu(categoria, nome, f):
        e.append((categoria, nome, f))
    for i in (1, 2, 3):
        piu("Alberi", f"pino_alto_{i}", lambda r, s: pino(r, s, r.uniform(7.0, 8.5), r.uniform(1.5, 1.8), 6))
        piu("Alberi", f"pino_medio_{i}", lambda r, s: pino(r, s, r.uniform(4.5, 5.5), r.uniform(1.2, 1.45), 5))
        piu("Alberi", f"pino_giovane_{i}", lambda r, s: pino(r, s, r.uniform(1.6, 2.4), r.uniform(0.55, 0.75), 4))
        piu("Alberi", f"pino_secco_{i}", lambda r, s: pino_secco(r, s, r.uniform(4.5, 6.5)))
        piu("Alberi", f"tronco_caduto_{i}", tronco_caduto)
        piu("Alberi", f"ceppo_{i}", ceppo)
        piu("Alberi", f"betulla_{i}", lambda r, s: betulla(r, s, r.uniform(5.0, 7.0)))
    for i in (1, 2, 3):
        piu("Rocce", f"sassi_{i}", sassi)
        piu("Rocce", f"masso_{i}", lambda r, s: [parte(masso(r, (r.uniform(1.4, 1.9), r.uniform(0.9, 1.2), r.uniform(1.2, 1.5)), [((0.9, 0.7, 0.85), (0.45, 0.0, 0.1))], 2, 320, s), ROCCIA, 38, s, extra=pietra(s))])
        piu("Rocce", f"masso_rupe_{i}", lambda r, s: [parte(masso(r, (r.uniform(2.4, 3.0), r.uniform(3.0, 3.8), r.uniform(2.0, 2.5)), [((1.7, 2.2, 1.6), (0.9, 0.0, 0.3)), ((1.4, 1.3, 1.3), (-0.8, 0.0, 0.6))], 3, 520, s, 0.01), ROCCIA, 38, s, ombra=1.0, extra=pietra(s))])
        piu("Rocce", f"pietra_piatta_{i}", lambda r, s: [parte(masso(r, (r.uniform(1.1, 1.5), 0.22, r.uniform(0.9, 1.2)), (), 0, 120, s), ROCCIA, 38, s, ombra=0.1, extra=pietra(s))])
    for i in (1, 2, 3):
        piu("Vene", f"roccia_scavo_{i}", lambda r, s, i=i: roccia_da_scavo("roccia_scavo", i))
        for tipo, nome in (("rame", "vena_rame"), ("ferro", "vena_ferro"), ("argento", "vena_argento"), ("brina", "cristallo_brina")):
            piu("Vene", f"{nome}_{i}", lambda r, s, i=i, tipo=tipo, nome=nome: roccia_da_scavo(nome, i, VENE[tipo]))
    piu("Piante", "cespuglio_innevato", lambda r, s: cespuglio(r, s, CESPUGLIO, 6))
    piu("Piante", "ginepro", lambda r, s: cespuglio(r, s, GINEPRO, 6, 0.4, 1.0, punte=True))
    piu("Piante", "cespuglio_bacche", lambda r, s: cespuglio(r, s, (70, 88, 60), 5, bacche=4))
    piu("Piante", "ciuffo_erba_secca", erba_secca)
    piu("Piante", "felce_gelata", lambda r, s: foglie_a_raggiera(r, s, FELCE, 7, 0.6, 0.11, 0.45, 0.14, 6, 0.45))
    piu("Piante", "foglia_di_brina", lambda r, s: foglie_a_raggiera(r, s, BRINA_FOGLIA, 7, 0.28, 0.075, 0.5, 0.05, 3) + [parte(sposta(ciuffo(r, 0.045), y=0.07), GHIACCIO_CHIARO, "piatto", s, var=3)])
    piu("Piante", "aconito", aconito)
    piu("Ghiaccio", "schegge_ghiaccio", schegge_ghiaccio)
    piu("Ghiaccio", "ghiaccioli", ghiaccioli)
    piu("Ghiaccio", "roccia_ghiacciata", lambda r, s: [parte(masso(r, (1.5, 1.0, 1.25), [((0.8, 0.6, 0.8), (0.4, 0.0, 0.1))], 2, 300, s), ROCCIA, 38, s, extra=pietra(s, ghiaccio=True))] + ghiaccioli(r, s, 5, 0.3, 0.6, (0.75, 0, 0.5)))
    piu("Contenitori", "cassa", cassa)
    piu("Contenitori", "cassa_rotta", lambda r, s: cassa(r, s, rotta=True))
    piu("Contenitori", "forziere_ferrato", forziere)
    piu("Contenitori", "forziere_runico", lambda r, s: forziere(r, s, 1.15, 0.48, 0.68, (70, 54, 46), BRONZO, True))
    piu("Contenitori", "barile", barile)
    piu("Contenitori", "sacco", sacco)
    piu("Accampamento", "cerchio_falo", cerchio_falo)
    piu("Accampamento", "steccato", steccato)
    piu("Accampamento", "palo_stendardo", palo_stendardo)
    piu("Accampamento", "rastrelliera_armi", rastrelliera)
    piu("Accampamento", "banco_lavoro", banco_lavoro)
    piu("Accampamento", "incudine", incudine)
    piu("Accampamento", "carro", carro)
    piu("Accampamento", "catasta_legna", catasta_legna)
    piu("Accampamento", "palo_torcia", palo_torcia)
    for i in (1, 2):
        piu("Rovine", f"pietra_runica_{i}", pietra_runica)
        piu("Rovine", f"colonna_spezzata_{i}", colonna_spezzata)
        piu("Rovine", f"ometto_pietre_{i}", ometto)
    for i in (1, 2, 3):
        piu("Rovine", f"muro_rotto_{i}", lambda r, s: muro_rotto(r, s, r.uniform(2.4, 3.4)))
    piu("Rovine", "ingresso_tumulo", ingresso_tumulo)
    return e


def anteprima(cartella, fatti):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    from mpl_toolkits.mplot3d.art3d import Poly3DCollection
    sole = np.array([0.45, 0.85, 0.35]); sole /= np.linalg.norm(sole)
    vista = np.array([np.cos(np.radians(-60)), np.sin(np.radians(-60)), 0.9])
    categorie = []
    for c, _, _ in fatti:
        if c not in categorie:
            categorie.append(c)
    for categoria in categorie:
        voci = [(n, p) for c, n, p in fatti if c == categoria]
        colonne = 5 if len(voci) > 9 else 3
        righe = -(-len(voci) // colonne)
        fig = plt.figure(figsize=(colonne * 3.2, righe * 3.3), facecolor="#1b2330")
        for k, (nome, pezzi) in enumerate(voci):
            ax = fig.add_subplot(righe, colonne, k + 1, projection="3d", facecolor="#1b2330")
            tri, col, nor = [], [], []
            for p, n, c, f in pezzi:
                tri.append(p[f][:, :, [0, 2, 1]]); col.append(c[f].mean(1) / 255); nor.append(n[f].mean(1))
            tri, col, nor = np.vstack(tri), np.vstack(col), np.vstack(nor)
            col = np.clip(col * (0.5 + 0.5 * np.clip(nor @ sole, 0, 1))[:, None], 0, 1)
            ordine = np.argsort(tri.mean(1) @ vista)
            ax.add_collection3d(Poly3DCollection(tri[ordine], facecolors=col[ordine], edgecolors="none"))
            pt = tri.reshape(-1, 3); mn, mx = pt.min(0), pt.max(0); c0 = (mn + mx) / 2; r = (mx - mn).max() / 2
            ax.set_xlim(c0[0] - r, c0[0] + r); ax.set_ylim(c0[1] - r, c0[1] + r); ax.set_zlim(0, 2 * r)
            ax.set_box_aspect((1, 1, 1), zoom=1.45); ax.view_init(elev=38, azim=-60); ax.set_axis_off()
            ax.set_title(f"{nome}\n{len(tri)} tri, {2 * r:.1f} m", color="#c8d2de", fontsize=9)
        plt.subplots_adjust(0, 0, 1, 0.95, 0, 0.12)
        plt.savefig(Path(cartella) / f"ambiente_{categoria.lower()}.png", dpi=80, facecolor=fig.get_facecolor())
        plt.close(fig)


def collega_materiale():
    """Fa usare a ogni modello il materiale condiviso colori_vertice.tres (colori dei vertici accesi).
    Godot non lo fa da solo all'importazione: si scrive nei file .import, che crea Godot al primo import.
    Per un modello nuovo: genera, `godot --headless --import`, rilancia questo script, importa di nuovo."""
    voce = ('_subresources={\n"materials": {\n"ColoriVertice": {\n"use_external/enabled": true,\n'
            '"use_external/path": "res://assets/models/ambiente/colori_vertice.tres"\n}\n}\n}')
    mancanti = 0
    for glb in sorted(USCITA.glob("*.glb")):
        imp = glb.with_name(glb.name + ".import")
        if not imp.exists():
            mancanti += 1
            continue
        testo = imp.read_text(encoding="utf-8")
        if "_subresources={}" in testo:
            imp.write_text(testo.replace("_subresources={}", voce), encoding="utf-8")
    if mancanti:
        print(f"ATTENZIONE: {mancanti} modelli senza file .import: importa con Godot e rilancia (vedi collega_materiale).")


def main():
    USCITA.mkdir(parents=True, exist_ok=True)
    righe, fatti = [], []
    for categoria, nome, f in elenco():
        s = seme(nome)
        pezzi = f(np.random.default_rng(s), s)
        tri, misure, base = scrivi_glb(USCITA / f"{nome}.glb", pezzi)
        peso = (USCITA / f"{nome}.glb").stat().st_size / 1024
        righe.append((categoria, nome, tri, misure, peso))
        fatti.append((categoria, nome, pezzi))
        print(f"{nome:24s} {tri:5d} tri  {misure[0]:.1f} x {misure[1]:.1f} x {misure[2]:.1f} m  {peso:5.1f} kB  base {base:+.2f}")
    print(f"{len(righe)} modelli, {sum(r[2] for r in righe)} triangoli, {sum(r[4] for r in righe) / 1024:.2f} MB")
    tabella = ["| Categoria | Modello | Triangoli | Misure (m) | Peso |", "|---|---|---|---|---|"]
    tabella += [f"| {c} | `{n}.glb` | {t} | {m[0]:.1f} × {m[1]:.1f} × {m[2]:.1f} | {p:.0f} kB |" for c, n, t, m, p in righe]
    doc = RADICE / "docs" / "ambiente.md"
    if doc.exists():
        testo = doc.read_text(encoding="utf-8")
        inizio, fine = "<!-- elenco:inizio -->", "<!-- elenco:fine -->"
        if inizio in testo and fine in testo:
            testo = testo[:testo.index(inizio) + len(inizio)] + "\n" + "\n".join(tabella) + "\n" + testo[testo.index(fine):]
            doc.write_text(testo, encoding="utf-8")
    collega_materiale()
    if "--anteprima" in sys.argv:
        anteprima(sys.argv[sys.argv.index("--anteprima") + 1], fatti)


if __name__ == "__main__":
    main()
