#!/usr/bin/env python3
"""Genera assets/shaders/rumore_terreno.png: il rumore dei terreni calcolato una volta sola.

Gli shader del terreno e del lago calcolavano il rumore a ogni pixel e a ogni fotogramma (fino a 108 seni per
pixel nel terreno): sul telefono era quasi metà del lavoro della scheda video. Qui lo stesso rumore (stessa
formula di `rumore()` e `strati()` degli shader) è calcolato in una texture che si ripete senza giunture ogni
PERIODO unità; gli shader la leggono con texture() (variabile globale `rumore_terreno`).

Canali (512x512):
  R = strati(q)            rumore a tre ottave (scale 1, 2, 5: intere, così si ripete)
  G, B = rilievo           0,5 + strati(q) - strati(q + 0,315 su x / su z): le ondulazioni della neve
  A = rumore(q)            una sola ottava (crepe e lastre del lago)
Uso negli shader: texture(rumore_terreno, q / 16.0).
"""
import sys
import numpy as np
from PIL import Image

PERIODO = 16
PIXEL = 32  # pixel per unità di rumore
LATO = PERIODO * PIXEL
SCARTO = 0.315  # 0,35 * 0,9: il passo delle differenze del vecchio shader


def casuale(i, j, periodo):
    i = np.mod(i, periodo)
    j = np.mod(j, periodo)
    return np.mod(np.sin(i * 127.1 + j * 311.7) * 43758.5453, 1.0)


def rumore(x, y, periodo):
    i, j = np.floor(x), np.floor(y)
    fx, fy = x - i, y - j
    fx = fx * fx * (3 - 2 * fx)
    fy = fy * fy * (3 - 2 * fy)
    a = casuale(i, j, periodo)
    b = casuale(i + 1, j, periodo)
    c = casuale(i, j + 1, periodo)
    d = casuale(i + 1, j + 1, periodo)
    return (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy


def strati(x, y):
    return (rumore(x, y, PERIODO) * 0.55
            + rumore(x * 2 + 17, y * 2 + 17, PERIODO * 2) * 0.3
            + rumore(x * 5 + 43, y * 5 + 43, PERIODO * 5) * 0.15)


def main(uscita):
    c = (np.arange(LATO) + 0.5) / PIXEL
    x, y = np.meshgrid(c, c)
    r = strati(x, y)
    g = 0.5 + (r - strati(x + SCARTO, y))
    b = 0.5 + (r - strati(x, y + SCARTO))
    a = rumore(x, y, PERIODO)
    canali = [np.clip(np.round(v * 255), 0, 255).astype(np.uint8) for v in (r, g, b, a)]
    Image.fromarray(np.dstack(canali), "RGBA").save(uscita, optimize=True)
    print("%s: %dx%d, R %.2f-%.2f, G %.2f-%.2f" % (uscita, LATO, LATO, r.min(), r.max(), g.min(), g.max()))


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "assets/shaders/rumore_terreno.png")
