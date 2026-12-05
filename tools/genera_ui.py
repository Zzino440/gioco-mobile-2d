#!/usr/bin/env python3
"""Genera le cornici dell'interfaccia (pannelli, pulsanti, slot, anelli) in assets/ui/cornici/.

Grafica originale del progetto, disegnata da questo script: si può rigenerare e modificare
liberamente (stessa licenza del gioco). Uso: python3 tools/genera_ui.py  (serve Pillow).

Stile: ferro scuro e pietra fredda con filo d'oro antico e borchie a rombo, come un baule nordico.
Le immagini sono a 9 fette (StyleBoxTexture): gli angoli restano fissi, i lati si allungano.
"""
from __future__ import annotations

import math
import os
import random

import numpy

from PIL import Image, ImageDraw, ImageFilter

CARTELLA = os.path.join(os.path.dirname(__file__), "..", "assets", "ui", "cornici")

ORO = (198, 160, 96, 255)
ORO_CHIARO = (240, 214, 150, 255)
ORO_SCURO = (112, 84, 44, 255)
FERRO = (58, 66, 78, 255)
FERRO_CHIARO = (112, 124, 140, 255)
FERRO_SCURO = (20, 24, 30, 255)
GHIACCIO = (150, 210, 236, 255)

random.seed(7)


def rumore(img: Image.Image, forza: int = 10) -> Image.Image:
    """Grana leggera, così le superfici sembrano dipinte e non piatte."""
    w, h = img.size
    grana = Image.effect_noise((w, h), 40).convert("L")
    grana = grana.filter(ImageFilter.GaussianBlur(0.6))
    px = img.load()
    gp = grana.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            d = int((gp[x, y] - 128) / 128 * forza)
            px[x, y] = (max(0, min(255, r + d)), max(0, min(255, g + d)), max(0, min(255, b + d)), a)
    return img


def sfumatura(w: int, h: int, alto: tuple, basso: tuple) -> Image.Image:
    img = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / max(1, h - 1)
        c = tuple(int(alto[i] + (basso[i] - alto[i]) * t) for i in range(4))
        d.line([(0, y), (w, y)], fill=c)
    return img


def rettangolo_arrotondato(d: ImageDraw.ImageDraw, box, r, **kw) -> None:
    d.rounded_rectangle(box, radius=r, **kw)


def rombo(d: ImageDraw.ImageDraw, cx: float, cy: float, r: float, colore, bordo=None) -> None:
    punti = [(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)]
    d.polygon(punti, fill=colore, outline=bordo)


def borchia(d: ImageDraw.ImageDraw, cx: float, cy: float, r: float) -> None:
    """Borchia d'oro a rombo con riflesso."""
    rombo(d, cx, cy + 1, r + 1.5, FERRO_SCURO)
    rombo(d, cx, cy, r, ORO, ORO_SCURO)
    rombo(d, cx - r * 0.18, cy - r * 0.18, r * 0.45, ORO_CHIARO)


def angolo_nodo(d: ImageDraw.ImageDraw, cx: float, cy: float, s: float, verso_x: int, verso_y: int) -> None:
    """Ornamento d'angolo: due archi intrecciati e una borchia, ispirati ai nodi nordici (disegno originale)."""
    for k in (0, 1):
        off = k * s * 0.42
        box = [cx - s * 0.5 + verso_x * off * 0.0, cy - s * 0.5, cx + s * 0.5, cy + s * 0.5]
        _ = box
    # Arco esterno a L
    lw = max(2, int(s * 0.09))
    x0, y0 = cx, cy
    x1 = cx + verso_x * s
    y1 = cy + verso_y * s
    d.line([(x0, y1), (x0, y0), (x1, y0)], fill=ORO_SCURO, width=lw + 2)
    d.line([(x0, y1), (x0, y0), (x1, y0)], fill=ORO, width=lw)
    # Ricciolo
    rr = s * 0.32
    bx = cx + verso_x * s * 0.42
    by = cy + verso_y * s * 0.42
    d.ellipse([bx - rr, by - rr, bx + rr, by + rr], outline=ORO_SCURO, width=lw + 2)
    d.ellipse([bx - rr, by - rr, bx + rr, by + rr], outline=ORO, width=lw)
    borchia(d, cx, cy, s * 0.22)


def pannello(nome: str, lato: int = 192, margine: int = 56, ornato: bool = True,
             fondo_alto=(30, 40, 54, 245), fondo_basso=(14, 19, 27, 250)) -> None:
    img = Image.new("RGBA", (lato, lato), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Ombra morbida
    ombra = Image.new("RGBA", (lato, lato), (0, 0, 0, 0))
    ImageDraw.Draw(ombra).rounded_rectangle([10, 14, lato - 10, lato - 6], 18, fill=(0, 0, 0, 150))
    ombra = ombra.filter(ImageFilter.GaussianBlur(6))
    img.alpha_composite(ombra)
    # Telaio di ferro
    rettangolo_arrotondato(d, [8, 8, lato - 9, lato - 9], 16, fill=FERRO_SCURO)
    rettangolo_arrotondato(d, [10, 10, lato - 11, lato - 11], 14, fill=FERRO)
    # Smusso chiaro in alto, scuro in basso
    d.line([(24, 11), (lato - 25, 11)], fill=FERRO_CHIARO, width=2)
    # Fondo
    fondo = sfumatura(lato - 36, lato - 36, fondo_alto, fondo_basso)
    maschera = Image.new("L", fondo.size, 0)
    ImageDraw.Draw(maschera).rounded_rectangle([0, 0, fondo.size[0] - 1, fondo.size[1] - 1], 8, fill=255)
    img.paste(fondo, (18, 18), maschera)
    # Filo d'oro interno
    rettangolo_arrotondato(d, [21, 21, lato - 22, lato - 22], 8, outline=ORO_SCURO, width=3)
    rettangolo_arrotondato(d, [21, 21, lato - 22, lato - 22], 8, outline=ORO, width=1)
    # Velo di gelo vicino al bordo alto
    gelo = Image.new("RGBA", (lato, lato), (0, 0, 0, 0))
    ImageDraw.Draw(gelo).rounded_rectangle([24, 24, lato - 25, 40], 6, fill=(170, 210, 235, 22))
    img.alpha_composite(gelo.filter(ImageFilter.GaussianBlur(3)))
    if ornato:
        s = 26
        angolo_nodo(d, 16, 16, s, 1, 1)
        angolo_nodo(d, lato - 17, 16, s, -1, 1)
        angolo_nodo(d, 16, lato - 17, s, 1, -1)
        angolo_nodo(d, lato - 17, lato - 17, s, -1, -1)
    rumore(img, 7)
    img.save(os.path.join(CARTELLA, nome))


def pulsante(nome: str, alto, basso, filo, premuto: bool = False, lato_w: int = 128, lato_h: int = 96) -> None:
    img = Image.new("RGBA", (lato_w, lato_h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    dy = 3 if premuto else 0
    # Ombra sotto (spessore del pulsante)
    if not premuto:
        rettangolo_arrotondato(d, [4, 10, lato_w - 5, lato_h - 3], 14, fill=(0, 0, 0, 160))
    rettangolo_arrotondato(d, [4, 4 + dy, lato_w - 5, lato_h - 8 + dy], 14, fill=FERRO_SCURO)
    corpo = sfumatura(lato_w - 14, lato_h - 22, alto, basso)
    maschera = Image.new("L", corpo.size, 0)
    ImageDraw.Draw(maschera).rounded_rectangle([0, 0, corpo.size[0] - 1, corpo.size[1] - 1], 10, fill=255)
    img.paste(corpo, (7, 7 + dy), maschera)
    rettangolo_arrotondato(d, [9, 9 + dy, lato_w - 10, lato_h - 13 + dy], 8, outline=filo, width=2)
    # Riflesso in alto
    if not premuto:
        d.line([(18, 12), (lato_w - 19, 12)], fill=(255, 255, 255, 40), width=2)
    # Borchie ai lati
    borchia(d, 9, (lato_h - 8) / 2 + dy, 5)
    borchia(d, lato_w - 10, (lato_h - 8) / 2 + dy, 5)
    rumore(img, 6)
    img.save(os.path.join(CARTELLA, nome))


def slot(nome: str, filo, bagliore: bool = False, lato: int = 96) -> None:
    img = Image.new("RGBA", (lato, lato), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rettangolo_arrotondato(d, [2, 2, lato - 3, lato - 3], 12, fill=FERRO_SCURO)
    rettangolo_arrotondato(d, [4, 4, lato - 5, lato - 5], 10, fill=FERRO)
    fondo = sfumatura(lato - 16, lato - 16, (10, 14, 20, 255), (26, 33, 44, 255))
    maschera = Image.new("L", fondo.size, 0)
    ImageDraw.Draw(maschera).rounded_rectangle([0, 0, fondo.size[0] - 1, fondo.size[1] - 1], 6, fill=255)
    img.paste(fondo, (8, 8), maschera)
    rettangolo_arrotondato(d, [8, 8, lato - 9, lato - 9], 6, outline=filo, width=2)
    if bagliore:
        alone = Image.new("RGBA", (lato, lato), (0, 0, 0, 0))
        ImageDraw.Draw(alone).rounded_rectangle([6, 6, lato - 7, lato - 7], 8, outline=GHIACCIO, width=5)
        img.alpha_composite(alone.filter(ImageFilter.GaussianBlur(2.5)))
        rettangolo_arrotondato(d, [7, 7, lato - 8, lato - 8], 7, outline=(220, 245, 255, 255), width=2)
    for cx, cy in ((10, 10), (lato - 11, 10), (10, lato - 11), (lato - 11, lato - 11)):
        rombo(d, cx, cy, 3, ORO if not bagliore else (220, 245, 255, 255))
    rumore(img, 5)
    img.save(os.path.join(CARTELLA, nome))


def anello(nome: str, lato: int, spessore: int, fondo=(14, 20, 28, 230), rune: bool = True, premuto: bool = False,
           buco: bool = False) -> None:
    """Pulsante o cornice rotonda: anello di ferro con filo d'oro e tacche runiche."""
    sc = 2
    L = lato * sc
    img = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = L / 2
    r = L / 2 - 4 * sc
    ombra = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    ImageDraw.Draw(ombra).ellipse([c - r, c - r + 4 * sc, c + r, c + r + 4 * sc], fill=(0, 0, 0, 150))
    img.alpha_composite(ombra.filter(ImageFilter.GaussianBlur(4 * sc)))
    d.ellipse([c - r, c - r, c + r, c + r], fill=FERRO_SCURO)
    d.ellipse([c - r + 2 * sc, c - r + 2 * sc, c + r - 2 * sc, c + r - 2 * sc], fill=FERRO)
    ri = r - spessore * sc
    interno = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    di = ImageDraw.Draw(interno)
    for k in range(int(ri), 0, -1):
        t = k / ri
        base = fondo
        luce = 1.0 + (0.35 if not premuto else -0.1) * (1 - t)
        col = (int(min(255, base[0] * luce)), int(min(255, base[1] * luce)), int(min(255, base[2] * luce)), base[3])
        di.ellipse([c - k, c - k - (0 if premuto else 2 * sc * (1 - t)), c + k, c + k], fill=col)
    img.alpha_composite(interno)
    d.ellipse([c - ri, c - ri, c + ri, c + ri], outline=ORO_SCURO, width=3 * sc)
    d.ellipse([c - ri, c - ri, c + ri, c + ri], outline=ORO, width=1 * sc)
    d.ellipse([c - r + 1 * sc, c - r + 1 * sc, c + r - 1 * sc, c + r - 1 * sc], outline=FERRO_CHIARO, width=1 * sc)
    if rune:
        rm = (r + ri) / 2
        for i in range(8):
            a = i * math.tau / 8 - math.pi / 2
            x = c + math.cos(a) * rm
            y = c + math.sin(a) * rm
            if i % 2 == 0:
                borchia(d, x, y, spessore * sc * 0.28)
            else:
                # Tacca runica: due trattini incisi
                dx, dy = math.cos(a), math.sin(a)
                px, py = -dy, dx
                for o in (-1, 1):
                    d.line([(x + px * o * 3 * sc - dx * 3 * sc, y + py * o * 3 * sc - dy * 3 * sc),
                            (x + px * o * 3 * sc + dx * 3 * sc, y + py * o * 3 * sc + dy * 3 * sc)],
                           fill=ORO_SCURO, width=2 * sc)
    if buco:
        # Centro trasparente: sotto si vede la minimappa.
        foro = Image.new("L", (L, L), 255)
        ImageDraw.Draw(foro).ellipse([c - ri + 1.5 * sc, c - ri + 1.5 * sc, c + ri - 1.5 * sc, c + ri - 1.5 * sc], fill=0)
        alfa = img.getchannel("A")
        img.putalpha(Image.fromarray(numpy.minimum(numpy.array(alfa), numpy.array(foro))))
    img = img.resize((lato, lato), Image.LANCZOS)
    rumore(img, 5)
    img.save(os.path.join(CARTELLA, nome))


def barra(nome: str, w: int = 160, h: int = 40) -> None:
    """Cornice delle barre di vita e vigore (il riempimento lo disegna Godot)."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rettangolo_arrotondato(d, [1, 1, w - 2, h - 2], 8, fill=FERRO_SCURO)
    rettangolo_arrotondato(d, [3, 3, w - 4, h - 4], 7, outline=FERRO_CHIARO, width=2)
    rettangolo_arrotondato(d, [6, 6, w - 7, h - 7], 4, fill=(0, 0, 0, 0), outline=ORO_SCURO, width=1)
    # Interno trasparente: si vede il riempimento sotto
    ImageDraw.Draw(img).rounded_rectangle([7, 7, w - 8, h - 8], 3, fill=(0, 0, 0, 0))
    borchia(d, 6, h / 2, 5)
    borchia(d, w - 7, h / 2, 5)
    img.save(os.path.join(CARTELLA, nome))


def scheda(nome: str, attiva: bool, w: int = 128, h: int = 80) -> None:
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rettangolo_arrotondato(d, [2, 2, w - 3, h + 20], 14, fill=FERRO_SCURO)
    alto = (52, 66, 84, 255) if attiva else (26, 33, 44, 240)
    basso = (30, 40, 54, 255) if attiva else (16, 21, 29, 240)
    corpo = sfumatura(w - 10, h - 4, alto, basso)
    maschera = Image.new("L", corpo.size, 0)
    ImageDraw.Draw(maschera).rounded_rectangle([0, 0, corpo.size[0] - 1, corpo.size[1] + 20], 10, fill=255)
    img.paste(corpo, (5, 5), maschera)
    filo = ORO if attiva else FERRO_CHIARO
    d.line([(14, 7), (w - 15, 7)], fill=filo, width=2)
    if attiva:
        rombo(d, w / 2, 7, 5, ORO_CHIARO, ORO_SCURO)
    rumore(img, 5)
    img.save(os.path.join(CARTELLA, nome))


def separatore(nome: str, w: int = 256, h: int = 24) -> None:
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = h / 2
    for x in range(w):
        t = 1 - abs(x - w / 2) / (w / 2)
        a = int(255 * min(1, t * 1.6))
        d.point((x, c), fill=(ORO[0], ORO[1], ORO[2], a))
        d.point((x, c + 1), fill=(ORO_SCURO[0], ORO_SCURO[1], ORO_SCURO[2], a))
    borchia(d, w / 2, c, 6)
    rombo(d, w / 2 - 18, c, 3, ORO)
    rombo(d, w / 2 + 18, c, 3, ORO)
    img.save(os.path.join(CARTELLA, nome))


def _riduci(img: Image.Image, lato: int, nome: str) -> None:
    img.resize((lato, lato), Image.LANCZOS).save(os.path.join(CARTELLA, nome))


def joystick(lato: int = 224) -> None:
    """Anello del joystick e levetta: disegnati qui una volta, così il gioco li stampa come immagini
    (due draw call) invece di ricalcolare cerchi e archi a ogni fotogramma."""
    sc = 4
    L = lato * sc
    c = L / 2
    img = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    r = (lato / 2 - 4) * sc  # raggio esterno dell'anello (radius + 16 nel gioco, con lato = 2 * (radius + 22))
    d.ellipse([c - r, c - r, c + r, c + r], fill=(10, 15, 23, 115))
    d.ellipse([c - r, c - r, c + r, c + r], outline=(20, 23, 28, 230), width=int(4.5 * sc))
    d.ellipse([c - r + 2 * sc, c - r + 2 * sc, c + r - 2 * sc, c + r - 2 * sc], outline=(92, 102, 117, 230), width=int(2.5 * sc))
    ro = r - 6 * sc
    d.ellipse([c - ro, c - ro, c + ro, c + ro], outline=(199, 161, 97, 205), width=2 * sc)
    for i in range(4):
        a = i * math.tau / 4 - math.pi / 2
        rombo(d, c + math.cos(a) * r, c + math.sin(a) * r, 7 * sc, (219, 179, 107, 255))
    _riduci(img, lato, "joystick_anello.png")

    lato_l = 96
    L = lato_l * sc
    c = L / 2
    img = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    ombra = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    ImageDraw.Draw(ombra).ellipse([c - 40 * sc, c - 36 * sc, c + 40 * sc, c + 44 * sc], fill=(0, 0, 0, 90))
    img.alpha_composite(ombra.filter(ImageFilter.GaussianBlur(2 * sc)))
    d = ImageDraw.Draw(img)
    d.ellipse([c - 40 * sc, c - 40 * sc, c + 40 * sc, c + 40 * sc], fill=(20, 23, 28, 242))
    d.ellipse([c - 36 * sc, c - 36 * sc, c + 36 * sc, c + 36 * sc], fill=(107, 120, 138, 242))
    luce = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    ImageDraw.Draw(luce).ellipse([c - 28 * sc, c - 30 * sc, c + 16 * sc, c + 14 * sc], fill=(158, 173, 191, 150))
    img.alpha_composite(luce.filter(ImageFilter.GaussianBlur(3 * sc)))
    d = ImageDraw.Draw(img)
    d.ellipse([c - 30 * sc, c - 30 * sc, c + 30 * sc, c + 30 * sc], outline=(199, 161, 97, 230), width=2 * sc)
    _riduci(img, lato_l, "joystick_leva.png")


def minimappa(lato: int = 256) -> None:
    """Fondo della minimappa (disco con reticolo inciso), punto e freccia del giocatore."""
    sc = 4
    L = lato * sc
    c = L / 2
    r = L / 2 * 0.86
    img = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([c - r, c - r, c + r, c + r], fill=(28, 41, 54, 209))
    linea = (191, 217, 242, 34)
    for k in (1, 2):
        rk = r * k / 3
        d.ellipse([c - rk, c - rk, c + rk, c + rk], outline=linea, width=2 * sc)
    d.line([(c - r, c), (c + r, c)], fill=(191, 217, 242, 26), width=2 * sc)
    d.line([(c, c - r), (c, c + r)], fill=(191, 217, 242, 26), width=2 * sc)
    _riduci(img, lato, "mappa_fondo.png")

    # Punto bianco con bordo scuro: il gioco lo tinge (rosso nemici, oro punti d'interesse).
    lp = 32
    L = lp * sc
    c = L / 2
    img = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([0, 0, L - 1, L - 1], fill=(5, 8, 13, 230))
    m = L * 2 / 18
    d.ellipse([m, m, L - 1 - m, L - 1 - m], fill=(255, 255, 255, 255))
    _riduci(img, lp, "mappa_punto.png")

    lf = 40
    L = lf * sc
    c = L / 2
    img = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    punti = [(0, -13), (10, 10), (0, 5), (-10, 10)]
    poli = [(c + x * sc * 1.2, c + y * sc * 1.2) for x, y in punti]
    d.polygon(poli, fill=(237, 247, 255, 255), outline=(5, 8, 13, 255), width=int(3 * sc))
    _riduci(img, lf, "mappa_freccia.png")


def main() -> None:
    os.makedirs(CARTELLA, exist_ok=True)
    pannello("pannello.png")
    pannello("pannello_semplice.png", ornato=False, fondo_alto=(24, 32, 44, 235), fondo_basso=(14, 19, 27, 240))
    pulsante("pulsante.png", (58, 72, 90, 255), (30, 39, 52, 255), ORO)
    pulsante("pulsante_premuto.png", (26, 33, 44, 255), (40, 50, 64, 255), ORO_CHIARO, premuto=True)
    pulsante("pulsante_spento.png", (34, 38, 44, 255), (24, 27, 32, 255), (80, 84, 90, 255))
    pulsante("pulsante_oro.png", (176, 132, 70, 255), (104, 72, 34, 255), ORO_CHIARO)
    pulsante("pulsante_oro_premuto.png", (96, 66, 30, 255), (150, 110, 56, 255), ORO_CHIARO, premuto=True)
    slot("slot.png", ORO_SCURO)
    slot("slot_scelto.png", ORO, bagliore=True)
    anello("azione_grande.png", 200, 20, fondo=(60, 30, 26, 235))
    anello("azione_grande_premuto.png", 200, 20, fondo=(40, 18, 16, 235), premuto=True)
    anello("azione.png", 128, 14, fondo=(18, 26, 36, 230), rune=False)
    anello("azione_premuto.png", 128, 14, fondo=(10, 14, 20, 230), rune=False, premuto=True)
    anello("medaglione.png", 160, 16, fondo=(22, 32, 44, 240))
    anello("mappa.png", 256, 18, fondo=(0, 0, 0, 0), buco=True)
    barra("barra.png")
    scheda("scheda.png", False)
    scheda("scheda_attiva.png", True)
    separatore("separatore.png")
    joystick()
    minimappa()


if __name__ == "__main__":
    main()
