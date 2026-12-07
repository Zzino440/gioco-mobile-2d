#!/usr/bin/env python3
"""Genera le cornici dell'interfaccia (pannelli, pulsanti, slot, anelli) in assets/ui/cornici/.

Grafica originale del progetto, disegnata da questo script: si può rigenerare e modificare
liberamente (stessa licenza del gioco). Uso: python3 tools/genera_ui.py  (serve Pillow).

Stile "nordico moderno" (HUD dal 0.22, schermate dal 0.28): vetro scuro traslucido, angoli tondi e filo d'oro
sottile, niente borchie. Le vecchie cornici di ferro (pannello(), pulsante(), slot()...) restano qui come riferimento.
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


# ---------------------------------------------------------------- HUD "nordico moderno" (0.20)
# Scelto da Lorenzo il 05/12: vetro scuro traslucido, filo d'oro sottile, niente borchie. I pannelli delle
# schermate (zaino, banco, menu) restano ornati; questi sono solo gli elementi sopra il gioco.

VETRO = (12, 16, 24, 168)
VETRO_PREMUTO = (34, 30, 22, 200)


def disco_moderno(nome: str, lato: int, filo: float, premuto: bool = False, buco: bool = False,
                  fondo=VETRO, colore_filo=ORO, filo_premuto=ORO_CHIARO) -> None:
    """Pulsante rotondo: disco di vetro scuro con un filo d'oro sottile e un'ombra morbida."""
    sc = 4
    L = lato * sc
    c = L / 2
    r = L / 2 - 5 * sc
    img = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    ombra = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    ImageDraw.Draw(ombra).ellipse([c - r, c - r + 2 * sc, c + r, c + r + 2 * sc], fill=(0, 0, 0, 90))
    img.alpha_composite(ombra.filter(ImageFilter.GaussianBlur(3 * sc)))
    d = ImageDraw.Draw(img)
    d.ellipse([c - r, c - r, c + r, c + r], fill=VETRO_PREMUTO if premuto else fondo)
    # Lieve luce in alto: il disco non sembra piatto come un adesivo.
    luce = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    ImageDraw.Draw(luce).ellipse([c - r * 0.8, c - r * 0.95, c + r * 0.8, c + r * 0.15], fill=(255, 255, 255, 14))
    img.alpha_composite(luce.filter(ImageFilter.GaussianBlur(6 * sc)))
    d = ImageDraw.Draw(img)
    filo_col = filo_premuto if premuto else colore_filo
    d.ellipse([c - r, c - r, c + r, c + r], outline=filo_col, width=int(filo * sc))
    if buco:
        foro = Image.new("L", (L, L), 255)
        rf = r - filo * sc
        ImageDraw.Draw(foro).ellipse([c - rf, c - rf, c + rf, c + rf], fill=0)
        img.putalpha(Image.fromarray(numpy.minimum(numpy.array(img.getchannel("A")), numpy.array(foro))))
    _riduci(img, lato, nome)


def riquadro_moderno(nome: str, lato: int = 96, premuto: bool = False) -> None:
    """Pulsante quadrato arrotondato (zaino, menu) nello stesso vetro dei dischi."""
    sc = 4
    L = lato * sc
    m = 6 * sc
    img = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    ombra = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    ImageDraw.Draw(ombra).rounded_rectangle([m, m + 2 * sc, L - m, L - m + 2 * sc], 22 * sc, fill=(0, 0, 0, 90))
    img.alpha_composite(ombra.filter(ImageFilter.GaussianBlur(3 * sc)))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([m, m, L - m, L - m], 22 * sc, fill=VETRO_PREMUTO if premuto else VETRO,
                        outline=ORO_CHIARO if premuto else (198, 160, 96, 150), width=2 * sc)
    _riduci(img, lato, nome)


def pillola(nome: str, w: int = 256, h: int = 72, premuto: bool = False, ghiaccio: bool = False) -> None:
    """Pulsante contestuale a pillola ("Forgia", "Saccheggia"): oro pieno, si nota subito."""
    sc = 4
    W, H = w * sc, h * sc
    m = 4 * sc
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ombra = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(ombra).rounded_rectangle([m, m + 2 * sc, W - m, H - m + 2 * sc], (H - 2 * m) // 2, fill=(0, 0, 0, 110))
    img.alpha_composite(ombra.filter(ImageFilter.GaussianBlur(3 * sc)))
    if ghiaccio:
        corpo = sfumatura(W, H, (14, 24, 32, 235) if not premuto else (30, 70, 82, 245), (7, 12, 18, 235) if not premuto else (20, 50, 60, 245))
    else:
        corpo = sfumatura(W, H, (246, 214, 140, 255) if not premuto else (200, 160, 90, 255),
                          (206, 160, 86, 255) if not premuto else (170, 128, 64, 255))
    maschera = Image.new("L", (W, H), 0)
    ImageDraw.Draw(maschera).rounded_rectangle([m, m, W - m, H - m], (H - 2 * m) // 2, fill=255)
    img.paste(corpo, (0, 0), maschera)
    # Cerchio scuro a sinistra per l'icona.
    d = ImageDraw.Draw(img)
    rc = (H - 2 * m) / 2 - 5 * sc
    cx, cy = m + (H - 2 * m) / 2, H / 2
    if ghiaccio:
        d.rounded_rectangle([m, m, W - m, H - m], (H - 2 * m) // 2, outline=ACCENTO, width=int(2 * sc))
        d.ellipse([cx - rc, cy - rc, cx + rc, cy + rc], fill=(95, 214, 230, 60), outline=ACCENTO, width=int(1.5 * sc))
    else:
        d.ellipse([cx - rc, cy - rc, cx + rc, cy + rc], fill=(14, 18, 26, 235))
    img.resize((w, h), Image.LANCZOS).save(os.path.join(CARTELLA, nome))


def joystick_moderno(lato: int = 224, interno=(240, 214, 150, 60)) -> None:
    sc = 4
    L = lato * sc
    c = L / 2
    img = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    r = (lato / 2 - 4) * sc
    d.ellipse([c - r, c - r, c + r, c + r], fill=(10, 14, 22, 70), outline=(255, 255, 255, 80), width=int(2.5 * sc))
    ro = r - 10 * sc
    d.ellipse([c - ro, c - ro, c + ro, c + ro], outline=interno, width=int(1.5 * sc))
    _riduci(img, lato, "joystick_anello.png")
    lato_l = 96
    L = lato_l * sc
    c = L / 2
    img = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    ombra = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    ImageDraw.Draw(ombra).ellipse([c - 38 * sc, c - 34 * sc, c + 38 * sc, c + 42 * sc], fill=(0, 0, 0, 80))
    img.alpha_composite(ombra.filter(ImageFilter.GaussianBlur(3 * sc)))
    d = ImageDraw.Draw(img)
    d.ellipse([c - 38 * sc, c - 38 * sc, c + 38 * sc, c + 38 * sc], fill=(236, 240, 246, 120), outline=(255, 255, 255, 200), width=2 * sc)
    _riduci(img, lato_l, "joystick_leva.png")


def mappa_moderna(lato: int = 256) -> None:
    sc = 4
    L = lato * sc
    c = L / 2
    r = L / 2 * 0.9
    img = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([c - r, c - r, c + r, c + r], fill=(14, 20, 30, 175))
    linea = (240, 214, 150, 26)
    for k in (1, 2):
        rk = r * k / 3
        d.ellipse([c - rk, c - rk, c + rk, c + rk], outline=linea, width=2 * sc)
    _riduci(img, lato, "mappa_fondo.png")



# ---------------------------------------------------------------- schermate "nordico moderno" (dal 0.28)
# Stesse dimensioni e stessi margini a 9 fette delle cornici di ferro di prima: il tema non cambia.

def _morbida(L: int, box, r: int, alpha: int, sfoca: int) -> Image.Image:
    ombra = Image.new("RGBA", (L[0], L[1]), (0, 0, 0, 0))
    ImageDraw.Draw(ombra).rounded_rectangle(box, r, fill=(0, 0, 0, alpha))
    return ombra.filter(ImageFilter.GaussianBlur(sfoca))


def pannello_moderno(nome: str, lato: int = 192, fondo=(14, 19, 28, 236), filo=(198, 160, 96, 170)) -> None:
    """Vetro scuro con angoli tondi, filo d'oro sottile e un velo di luce in alto."""
    sc = 4
    L = lato * sc
    m = 10 * sc
    img = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    img.alpha_composite(_morbida((L, L), [m, m + 3 * sc, L - m, L - m + 3 * sc], 20 * sc, 130, 5 * sc))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([m, m, L - m, L - m], 20 * sc, fill=fondo)
    luce = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    ImageDraw.Draw(luce).rounded_rectangle([m + 6 * sc, m + 4 * sc, L - m - 6 * sc, m + 26 * sc], 14 * sc, fill=(255, 255, 255, 10))
    img.alpha_composite(luce.filter(ImageFilter.GaussianBlur(5 * sc)))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([m, m, L - m, L - m], 20 * sc, outline=filo, width=int(1.5 * sc))
    _riduci_rett(img, lato, lato, nome)


def pulsante_moderno(nome: str, alto, basso, filo, premuto: bool = False, w: int = 128, h: int = 96) -> None:
    """Pulsante a angoli tondi: corpo sfumato, filo sottile, ombra sotto (sparisce quando è premuto)."""
    sc = 4
    W, H = w * sc, h * sc
    dy = 3 * sc if premuto else 0
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    if not premuto:
        img.alpha_composite(_morbida((W, H), [5 * sc, 9 * sc, W - 5 * sc, H - 6 * sc], 16 * sc, 120, 3 * sc))
    corpo = sfumatura(W - 10 * sc, H - 16 * sc, alto, basso)
    maschera = Image.new("L", corpo.size, 0)
    ImageDraw.Draw(maschera).rounded_rectangle([0, 0, corpo.size[0] - 1, corpo.size[1] - 1], 16 * sc, fill=255)
    img.paste(corpo, (5 * sc, 4 * sc + dy), maschera)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([5 * sc, 4 * sc + dy, W - 5 * sc, H - 12 * sc + dy], 16 * sc, outline=filo, width=int(1.5 * sc))
    _riduci_rett(img, w, h, nome)


def slot_moderno(nome: str, scelto: bool = False, lato: int = 96) -> None:
    """Casella dello zaino: fondo scuro con un filo chiaro; scelta = filo d'oro e alone."""
    sc = 4
    L = lato * sc
    m = 4 * sc
    img = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    fondo = sfumatura(L - 2 * m, L - 2 * m, (22, 28, 38, 235), (12, 16, 24, 235))
    maschera = Image.new("L", fondo.size, 0)
    ImageDraw.Draw(maschera).rounded_rectangle([0, 0, fondo.size[0] - 1, fondo.size[1] - 1], 14 * sc, fill=255)
    img.paste(fondo, (m, m), maschera)
    if scelto:
        alone = Image.new("RGBA", (L, L), (0, 0, 0, 0))
        ImageDraw.Draw(alone).rounded_rectangle([m, m, L - m, L - m], 14 * sc, outline=(240, 200, 120, 200), width=6 * sc)
        img.alpha_composite(alone.filter(ImageFilter.GaussianBlur(3 * sc)))
        d = ImageDraw.Draw(img)
        d.rounded_rectangle([m, m, L - m, L - m], 14 * sc, outline=ORO_CHIARO, width=int(2.5 * sc))
    else:
        d.rounded_rectangle([m, m, L - m, L - m], 14 * sc, outline=(255, 255, 255, 34), width=int(1.5 * sc))
    _riduci_rett(img, lato, lato, nome)


def scheda_moderna(nome: str, attiva: bool, w: int = 128, h: int = 80) -> None:
    """Scheda in alto: spenta quasi trasparente, attiva in vetro con una riga d'oro sotto."""
    sc = 4
    W, H = w * sc, h * sc
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([3 * sc, 4 * sc, W - 3 * sc, H - 3 * sc], 16 * sc,
                        fill=(26, 32, 44, 235) if attiva else (12, 16, 24, 150))
    if attiva:
        d.rounded_rectangle([3 * sc, 4 * sc, W - 3 * sc, H - 3 * sc], 16 * sc, outline=(198, 160, 96, 140), width=int(1.5 * sc))
        d.rounded_rectangle([18 * sc, H - 9 * sc, W - 18 * sc, H - 5 * sc], 2 * sc, fill=ORO_CHIARO)
    _riduci_rett(img, w, h, nome)


def separatore_moderno(nome: str, w: int = 256, h: int = 24) -> None:
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = h // 2
    for x in range(w):
        t = 1 - abs(x - w / 2) / (w / 2)
        d.point((x, c), fill=(ORO[0], ORO[1], ORO[2], int(150 * min(1, t * 1.4))))
    rombo(d, w / 2, c, 3.5, ORO_CHIARO)
    img.save(os.path.join(CARTELLA, nome))


def _riduci_rett(img: Image.Image, w: int, h: int, nome: str) -> None:
    img.resize((w, h), Image.LANCZOS).save(os.path.join(CARTELLA, nome))


# ---------------------------------------------------------------- stile "ghiaccio" (dal 0.43)
# Ispirato all'impostazione delle schermate di Frostborn (pannelli quasi neri, linee sottili, angoli a squadra,
# caselle quadrate, scelta in azzurro ghiaccio) ma disegnato da zero qui: nessuna immagine presa dal gioco.
ACCENTO = (95, 214, 230, 255)
ACCENTO_TENUE = (95, 214, 230, 90)
LINEA = (238, 244, 246, 40)


def _squadra(d: ImageDraw.ImageDraw, x: float, y: float, lato: float, vx: int, vy: int, colore, spessore: float, dente: float) -> None:
    """Angolo a squadra con un piccolo rombo all'interno (ornamento originale)."""
    d.line([(x, y + vy * lato), (x, y), (x + vx * lato, y)], fill=colore, width=int(spessore), joint="curve")
    rombo(d, x + vx * dente * 2.2, y + vy * dente * 2.2, dente, colore)


def pannello_ghiaccio(nome: str, lato: int = 192, fondo=(7, 12, 18, 200), filo=(95, 214, 230, 70), angoli: bool = True) -> None:
    """Pannello quasi nero, filo sottile e, se `angoli`, squadre azzurre agli angoli."""
    sc = 4
    L = lato * sc
    m = 8 * sc
    img = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([m, m, L - m, L - m], fill=fondo, outline=filo, width=int(1.2 * sc))
    if angoli:
        q = 30 * sc
        for vx, vy, x, y in ((1, 1, m - 2 * sc, m - 2 * sc), (-1, 1, L - m + 2 * sc, m - 2 * sc),
                             (1, -1, m - 2 * sc, L - m + 2 * sc), (-1, -1, L - m + 2 * sc, L - m + 2 * sc)):
            _squadra(d, x, y, q, vx, vy, ACCENTO, 2 * sc, 3 * sc)
    _riduci_rett(img, lato, lato, nome)


def pulsante_ghiaccio(nome: str, fondo, filo, premuto: bool = False, w: int = 128, h: int = 96) -> None:
    """Pulsante a punte smussate (esagono allungato): pieno per l'azione principale, scuro per gli altri."""
    sc = 4
    W, H = w * sc, h * sc
    dy = 2 * sc if premuto else 0
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    x0, x1, y0, y1 = 4 * sc, W - 4 * sc, 6 * sc + dy, H - 12 * sc + dy
    p = 14 * sc
    forma = [(x0 + p, y0), (x1 - p, y0), (x1, (y0 + y1) / 2), (x1 - p, y1), (x0 + p, y1), (x0, (y0 + y1) / 2)]
    if len(fondo) == 2:
        corpo = sfumatura(W, H, fondo[0], fondo[1])
        maschera = Image.new("L", (W, H), 0)
        ImageDraw.Draw(maschera).polygon(forma, fill=255)
        img.paste(corpo, (0, 0), maschera)
        d = ImageDraw.Draw(img)
    else:
        d.polygon(forma, fill=fondo)
    d.polygon(forma, outline=filo, width=int(1.5 * sc))
    _riduci_rett(img, w, h, nome)


def slot_ghiaccio(nome: str, scelto: bool = False, lato: int = 96) -> None:
    """Casella quadrata scura con filo chiaro; scelta = velo e filo azzurro con alone."""
    sc = 4
    L = lato * sc
    m = 5 * sc
    img = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    if scelto:
        alone = Image.new("RGBA", (L, L), (0, 0, 0, 0))
        ImageDraw.Draw(alone).rectangle([m, m, L - m, L - m], outline=(95, 214, 230, 170), width=5 * sc)
        img.alpha_composite(alone.filter(ImageFilter.GaussianBlur(3 * sc)))
    d = ImageDraw.Draw(img)
    fondo = (40, 92, 106, 235) if scelto else (20, 30, 40, 225)
    d.rectangle([m, m, L - m, L - m], fill=fondo, outline=ACCENTO if scelto else LINEA, width=int((2 if scelto else 1.2) * sc))
    _riduci_rett(img, lato, lato, nome)


def scheda_ghiaccio(nome: str, attiva: bool, w: int = 128, h: int = 80) -> None:
    """Scheda in alto: niente fondo; quella attiva ha una riga azzurra sotto con una punta."""
    sc = 4
    W, H = w * sc, h * sc
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if attiva:
        d.rectangle([4 * sc, 4 * sc, W - 4 * sc, H - 8 * sc], fill=(95, 214, 230, 26))
        d.line([(10 * sc, H - 7 * sc), (W - 10 * sc, H - 7 * sc)], fill=ACCENTO, width=int(2 * sc))
        c = W / 2
        d.polygon([(c - 7 * sc, H - 7 * sc), (c + 7 * sc, H - 7 * sc), (c, H - 14 * sc)], fill=ACCENTO)
    else:
        d.line([(10 * sc, H - 7 * sc), (W - 10 * sc, H - 7 * sc)], fill=LINEA, width=int(1 * sc))
    _riduci_rett(img, w, h, nome)


def separatore_ghiaccio(nome: str, w: int = 256, h: int = 24) -> None:
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = h // 2
    for x in range(w):
        t = 1 - x / w
        d.point((x, c), fill=(ACCENTO[0], ACCENTO[1], ACCENTO[2], int(200 * t)))
    rombo(d, 6, c, 3.5, ACCENTO)
    img.save(os.path.join(CARTELLA, nome))


def hud_ghiaccio() -> None:
    """Comandi in gioco nello stile ghiaccio: dischi scuri e sottili, l'attacco con l'anello azzurro."""
    # Vetro più trasparente (Lorenzo, 07/12: "stile più trasparente"), come i comandi di Frostborn.
    fondo = (7, 12, 18, 135)
    bianco = (238, 244, 246, 90)
    chiaro = (170, 240, 250, 255)
    disco_moderno("azione_grande.png", 200, 3.5, fondo=fondo, colore_filo=ACCENTO, filo_premuto=chiaro)
    disco_moderno("azione_grande_premuto.png", 200, 5, premuto=True, fondo=fondo, colore_filo=ACCENTO, filo_premuto=chiaro)
    disco_moderno("azione.png", 128, 2, fondo=fondo, colore_filo=bianco, filo_premuto=chiaro)
    disco_moderno("azione_premuto.png", 128, 3, premuto=True, fondo=fondo, colore_filo=bianco, filo_premuto=chiaro)
    pillola("pillola.png", ghiaccio=True)
    pillola("pillola_premuto.png", premuto=True, ghiaccio=True)
    joystick_moderno(interno=(95, 214, 230, 70))


def striscia_ghiaccio(nome: str = "striscia.png", w: int = 256, h: int = 64) -> None:
    """Notifica a striscia: scuro a sinistra che sfuma nel nulla, con un filo azzurro sul bordo sinistro."""
    a = numpy.zeros((h, w, 4), dtype=numpy.uint8)
    x = numpy.linspace(0.0, 1.0, w)
    alfa = numpy.clip(1.0 - x, 0.0, 1.0) ** 1.4 * 215
    a[:, :, 0], a[:, :, 1], a[:, :, 2] = 7, 12, 18
    a[:, :, 3] = alfa[None, :].astype(numpy.uint8)
    a[:, 0:3, :3] = ACCENTO[:3]
    a[:, 0:3, 3] = 230
    Image.fromarray(a, "RGBA").save(os.path.join(CARTELLA, nome))


def banner_ghiaccio(nome: str = "banner.png", w: int = 512, h: int = 96) -> None:
    """Fascia per gli annunci al centro: scura nel mezzo, sfuma ai lati; righe azzurre sopra e sotto."""
    a = numpy.zeros((h, w, 4), dtype=numpy.uint8)
    x = numpy.linspace(-1.0, 1.0, w)
    lati = numpy.clip(1.0 - numpy.abs(x), 0.0, 1.0)
    alfa = numpy.clip(lati * 2.2, 0.0, 1.0) * 220
    a[:, :, 0], a[:, :, 1], a[:, :, 2] = 7, 12, 18
    a[:, :, 3] = alfa[None, :].astype(numpy.uint8)
    riga = (numpy.clip(lati * 1.6, 0.0, 1.0) * 230).astype(numpy.uint8)
    for y in (2, 3, h - 4, h - 3):
        a[y, :, :3] = ACCENTO[:3]
        a[y, :, 3] = riga
    Image.fromarray(a, "RGBA").save(os.path.join(CARTELLA, nome))


def hud_alto_ghiaccio() -> None:
    """HUD in alto nello stile ghiaccio: pulsanti tondi di vetro senza cornice, minimappa con anello sottile."""
    fondo = (7, 12, 18, 125)
    filo = (238, 244, 246, 60)
    chiaro = (170, 240, 250, 255)
    disco_moderno("riquadro.png", 96, 1.5, fondo=fondo, colore_filo=filo, filo_premuto=chiaro)
    disco_moderno("riquadro_premuto.png", 96, 2.5, premuto=True, fondo=fondo, colore_filo=filo, filo_premuto=chiaro)
    disco_moderno("mappa.png", 256, 2, buco=True, fondo=fondo, colore_filo=(95, 214, 230, 170))
    sc = 4
    lato = 256
    L = lato * sc
    c = L / 2
    r = L / 2 * 0.9
    img = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([c - r, c - r, c + r, c + r], fill=(7, 12, 18, 140))
    for k in (1, 2):
        rk = r * k / 3
        d.ellipse([c - rk, c - rk, c + rk, c + rk], outline=(95, 214, 230, 30), width=2 * sc)
    _riduci(img, lato, "mappa_fondo.png")


def rombo_ghiaccio(nome: str, tipo: str = "normale", lato: int = 128) -> None:
    """Casella a rombo per l'equipaggiamento (come le caselle di Frostborn, disegno nostro).
    tipo: "normale" (scuro, filo chiaro), "scelto" (velo e filo azzurro con alone), "filo" (solo il bordo bianco,
    da tingere col colore della rarità)."""
    sc = 4
    L = lato * sc
    c = L / 2
    r = L / 2 - 5 * sc
    forma = [(c, c - r), (c + r, c), (c, c + r), (c - r, c)]
    img = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    if tipo == "scelto":
        alone = Image.new("RGBA", (L, L), (0, 0, 0, 0))
        ImageDraw.Draw(alone).polygon(forma, outline=(95, 214, 230, 170), width=6 * sc)
        img.alpha_composite(alone.filter(ImageFilter.GaussianBlur(3 * sc)))
    d = ImageDraw.Draw(img)
    if tipo == "filo":
        d.polygon(forma, fill=(255, 255, 255, 36), outline=(255, 255, 255, 230), width=int(2.5 * sc))
    elif tipo == "scelto":
        d.polygon(forma, fill=(40, 92, 106, 235), outline=ACCENTO, width=int(2 * sc))
    else:
        d.polygon(forma, fill=(20, 30, 40, 225), outline=LINEA, width=int(1.4 * sc))
    _riduci_rett(img, lato, lato, nome)


def schermate_ghiaccio() -> None:
    """Cornici delle schermate (zaino, banco, menu, bottino, mappa) nello stile ghiaccio, stessi nomi e margini."""
    pannello_ghiaccio("pannello.png")
    pannello_ghiaccio("pannello_semplice.png", fondo=(14, 22, 30, 215), filo=LINEA, angoli=False)
    pulsante_ghiaccio("pulsante.png", (20, 30, 40, 235), (238, 244, 246, 70))
    pulsante_ghiaccio("pulsante_premuto.png", (34, 72, 84, 240), ACCENTO, premuto=True)
    pulsante_ghiaccio("pulsante_spento.png", (24, 28, 32, 200), (238, 244, 246, 28))
    pulsante_ghiaccio("pulsante_oro.png", ((150, 236, 246, 255), (56, 188, 208, 255)), (200, 248, 252, 255))
    pulsante_ghiaccio("pulsante_oro_premuto.png", ((70, 190, 208, 255), (44, 150, 168, 255)), (200, 248, 252, 255), premuto=True)
    slot_ghiaccio("slot.png")
    slot_ghiaccio("slot_scelto.png", scelto=True)
    scheda_ghiaccio("scheda.png", False)
    scheda_ghiaccio("scheda_attiva.png", True)
    separatore_ghiaccio("separatore.png")
    striscia_ghiaccio()
    banner_ghiaccio()
    rombo_ghiaccio("rombo.png")
    rombo_ghiaccio("rombo_scelto.png", "scelto")
    rombo_ghiaccio("rombo_filo.png", "filo")


def main() -> None:
    os.makedirs(CARTELLA, exist_ok=True)
    # Schermate: stile ghiaccio (dal 0.43). Le funzioni *_moderno restano per riferimento.
    schermate_ghiaccio()
    # HUD nordico moderno (vetro scuro e filo d'oro sottile).
    disco_moderno("azione_grande.png", 200, 4)
    disco_moderno("azione_grande_premuto.png", 200, 4, premuto=True)
    disco_moderno("azione.png", 128, 2.5)
    disco_moderno("azione_premuto.png", 128, 2.5, premuto=True)
    disco_moderno("medaglione.png", 160, 4)
    disco_moderno("mappa.png", 256, 3, buco=True)
    riquadro_moderno("riquadro.png")
    riquadro_moderno("riquadro_premuto.png", premuto=True)
    pillola("pillola.png")
    pillola("pillola_premuto.png", premuto=True)
    # barra.png non serve più: BarraRisorsa disegna la barra con uno StyleBoxFlat.
    hud_ghiaccio()
    minimappa()
    mappa_moderna()
    hud_alto_ghiaccio()


if __name__ == "__main__":
    main()
