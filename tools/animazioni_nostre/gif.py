"""Monta le foto di tools/animazioni_nostre/anteprima.gd in una GIF per animazione, con le viste affiancate.
Uso: python3 tools/animazioni_nostre/gif.py <cartella delle foto> <cartella delle GIF>"""
import glob, os, re, sys
from PIL import Image

foto, uscita = sys.argv[1], sys.argv[2]
os.makedirs(uscita, exist_ok=True)
gruppi = {}
for percorso in sorted(glob.glob(os.path.join(foto, "*.png"))):
    nome, vista, passo = re.match(r"(.+)_([a-z]+)_(\d+)\.png", os.path.basename(percorso)).groups()
    gruppi.setdefault(nome, {}).setdefault(vista, []).append(percorso)
for nome, viste in gruppi.items():
    ordine = [v for v in ("vicino", "lato", "gioco") if v in viste]
    quadri = []
    for i in range(len(viste[ordine[0]])):
        pezzi = [Image.open(viste[v][i]).convert("RGB") for v in ordine]
        quadro = Image.new("RGB", (sum(p.width for p in pezzi), pezzi[0].height))
        x = 0
        for p in pezzi:
            quadro.paste(p, (x, 0)); x += p.width
        quadri.append(quadro)
    # Mezzo secondo fermo alla fine, così si capisce dove ricomincia.
    durate = [67] * (len(quadri) - 1) + [500]
    quadri[0].save(os.path.join(uscita, nome + ".gif"), save_all=True, append_images=quadri[1:], duration=durate, loop=0, optimize=True)
    # Striscia di pose per guardarle ferme.
    passo = max(1, len(quadri) // 6)
    scelti = quadri[::passo][:7]
    striscia = Image.new("RGB", (scelti[0].width, scelti[0].height * len(scelti)))
    for i, q in enumerate(scelti):
        striscia.paste(q, (0, i * q.height))
    striscia.save(os.path.join(uscita, nome + "_pose.png"))
    print(nome, len(quadri), "fotogrammi")
