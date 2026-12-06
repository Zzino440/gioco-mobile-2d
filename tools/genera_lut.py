#!/usr/bin/env python3
"""Genera assets/textures/lut_valle.png: il color grading della valle (tabella colori 3D 32x32x32).

L'Environment la legge in `adjustment_color_correction` (importata come Texture3D, 32 fette orizzontali).
La correzione avviene nel passaggio finale che c'è già (tonemap + regolazioni): costa una lettura di
texture per pixel, nessuna draw call.

Il look (riferimento: valli nordiche fredde con luci calde):
  - ombre e toni bassi verso il blu-verde freddo;
  - luci appena ambrate, ma la neve resta bianco-azzurra (il calore sale solo sui colori già caldi);
  - colori caldi (fuoco, legno, pelle, lanterne, oro) più saturi: spiccano sulla neve;
  - il ciano degli aloni spettrali resta acceso (i draugr si riconoscono);
  - il resto un filo meno saturo, per un'atmosfera più cupa.

Uso: python3 tools/genera_lut.py [uscita.png] [--neutra]
  --neutra scrive la tabella identità (per confrontare o per spegnere il grading a parità di costo).
Le fette vanno da sinistra a destra (blu crescente); in ogni fetta x = rosso, y = verde (dall'alto).
"""
import sys
import numpy as np
from PIL import Image

LATO = 32


def grading(rgb: np.ndarray) -> np.ndarray:
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    luma = 0.2126 * r + 0.7152 * g + 0.0722 * b

    # Tonalità e saturazione, per scaldare solo i colori già caldi.
    massimo = np.max(rgb, axis=-1)
    minimo = np.min(rgb, axis=-1)
    croma = massimo - minimo
    sat = np.where(massimo > 1e-5, croma / np.maximum(massimo, 1e-5), 0.0)
    tono = np.zeros_like(r)
    m = croma > 1e-5
    rr = np.where(m, (massimo - r) / np.maximum(croma, 1e-5), 0)
    gg = np.where(m, (massimo - g) / np.maximum(croma, 1e-5), 0)
    bb = np.where(m, (massimo - b) / np.maximum(croma, 1e-5), 0)
    tono = np.where(r == massimo, bb - gg, np.where(g == massimo, 2.0 + rr - bb, 4.0 + gg - rr))
    tono = np.mod(tono / 6.0, 1.0)  # 0 rosso, 1/6 giallo, 1/2 ciano, 2/3 blu

    # Peso dei colori caldi: rosso-arancio-giallo (0..0,16), sfuma fino al verde-giallo, e solo se saturi.
    distanza = np.minimum(np.abs(tono - 0.075), 1.0 - np.abs(tono - 0.075))
    caldo = np.clip(1.0 - (distanza - 0.06) / 0.08, 0.0, 1.0) * np.clip((sat - 0.05) / 0.15, 0.0, 1.0)

    # Ciano-verde (alone dei draugr, Guardiano, ghiaccio magico): non si spegne, anzi spicca un po'.
    distanza_ciano = np.abs(tono - 0.5)
    spettrale = np.clip(1.0 - (distanza_ciano - 0.07) / 0.1, 0.0, 1.0) * np.clip((sat - 0.03) / 0.12, 0.0, 1.0)

    # Saturazione: +40 % sui caldi, +24 % sul ciano, -6 % sul resto.
    fattore = 0.94 + 0.46 * caldo + 0.3 * spettrale
    grigio = luma[..., None]
    out = grigio + (rgb - grigio) * fattore[..., None]

    # Ombre fredde: blu-verde che sparisce verso i toni medi.
    ombra = np.clip(1.0 - luma / 0.55, 0.0, 1.0) ** 2
    out = out + ombra[..., None] * np.array([-0.02, 0.015, 0.035])

    # Luci calde solo sui colori caldi (la neve, poco satura, resta fredda).
    luce = np.clip((luma - 0.45) / 0.55, 0.0, 1.0)
    out = out + (luce * caldo)[..., None] * np.array([0.04, 0.015, -0.03])

    return np.clip(out, 0.0, 1.0)


def main() -> None:
    argomenti = [a for a in sys.argv[1:] if not a.startswith("--")]
    uscita = argomenti[0] if argomenti else "assets/textures/lut_valle.png"
    passi = np.linspace(0.0, 1.0, LATO)
    # Indici: [y = verde, fetta = blu, x = rosso] -> immagine LATO x (LATO * LATO).
    verde, blu, rosso = np.meshgrid(passi, passi, passi, indexing="ij")
    rgb = np.stack([rosso, verde, blu], axis=-1)
    if "--neutra" not in sys.argv:
        rgb = grading(rgb)
    immagine = rgb.reshape(LATO, LATO * LATO, 3)
    Image.fromarray(np.round(immagine * 255.0).astype(np.uint8), "RGB").save(uscita, optimize=True)
    print("scritta", uscita)


if __name__ == "__main__":
    main()
