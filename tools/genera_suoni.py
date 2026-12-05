#!/usr/bin/env python3
"""Genera i suoni della raccolta (colpi d'accetta e di piccone, erbe, crolli, critico).

Sono sintetizzati da zero (rumore filtrato e toni smorzati): niente file di terzi, niente licenze.
Uso: python3 tools/genera_suoni.py  -> scrive assets/audio/raccolta/*.ogg (Ogg Vorbis mono, 22050 Hz).
Serve ffmpeg per l'Ogg (circa 10 volte più leggero); senza ffmpeg restano i .wav, che il gioco legge lo stesso.
Si possono sostituire con suoni registrati con lo stesso nome quando ci saranno.
"""
import math
import os
import random
import shutil
import subprocess
import struct
import wave

FREQ = 22050
CARTELLA = os.path.join(os.path.dirname(__file__), "..", "assets", "audio", "raccolta")


def scrivi(nome, campioni):
    picco = max(1e-6, max(abs(c) for c in campioni))
    os.makedirs(CARTELLA, exist_ok=True)
    with wave.open(os.path.join(CARTELLA, nome + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(FREQ)
        f.writeframes(b"".join(struct.pack("<h", int(c / picco * 0.85 * 32767)) for c in campioni))
    wav = os.path.join(CARTELLA, nome + ".wav")
    if shutil.which("ffmpeg"):
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "3", os.path.join(CARTELLA, nome + ".ogg")], check=True)
        os.remove(wav)


def rumore_filtrato(n, taglio, seme):
    """Rumore bianco passato in un filtro passa-basso a un polo (taglio in Hz)."""
    rng = random.Random(seme)
    a = math.exp(-2.0 * math.pi * taglio / FREQ)
    y = 0.0
    out = []
    for _ in range(n):
        y = (1 - a) * rng.uniform(-1, 1) + a * y
        out.append(y)
    return out


def passa_alto(campioni, taglio):
    a = math.exp(-2.0 * math.pi * taglio / FREQ)
    out, prec_x, prec_y = [], 0.0, 0.0
    for x in campioni:
        y = a * (prec_y + x - prec_x)
        out.append(y)
        prec_x, prec_y = x, y
    return out


def tono(n, freq, smorzamento, fase=0.0, scivola=0.0):
    out = []
    f = freq
    t_fase = fase
    for i in range(n):
        t = i / FREQ
        f = freq * (1.0 - scivola * min(1.0, t * 8))
        t_fase += 2 * math.pi * f / FREQ
        out.append(math.sin(t_fase) * math.exp(-t * smorzamento))
    return out


def inviluppo(campioni, attacco, smorzamento):
    out = []
    for i, c in enumerate(campioni):
        t = i / FREQ
        a = min(1.0, t / attacco) if attacco > 0 else 1.0
        out.append(c * a * math.exp(-t * smorzamento))
    return out


def somma(*liste):
    n = max(len(l) for l in liste)
    return [sum(l[i] for l in liste if i < len(l)) for i in range(n)]


def scala(campioni, k):
    return [c * k for c in campioni]


def durata(s):
    return int(FREQ * s)


# Accetta nel legno: colpo sordo con un "toc" di corpo e uno schiocco di schegge.
n = durata(0.28)
scrivi("legno_colpo", somma(
    scala(tono(n, 150, 22, scivola=0.35), 1.0),
    scala(tono(n, 310, 30), 0.35),
    scala(inviluppo(rumore_filtrato(n, 2500, 1), 0.001, 40), 0.9),
))

# Piccone sulla pietra: tintinnio metallico secco con armoniche non intere.
n = durata(0.3)
scrivi("pietra_colpo", somma(
    scala(inviluppo(passa_alto(rumore_filtrato(n, 6000, 2), 800), 0.0005, 55), 1.0),
    scala(tono(n, 1870, 26), 0.35),
    scala(tono(n, 2790, 32), 0.25),
    scala(tono(n, 4310, 40), 0.12),
    scala(tono(n, 210, 35), 0.3),
))

# Mani tra le erbe: fruscio breve.
n = durata(0.3)
scrivi("foglie_colpo", inviluppo(passa_alto(rumore_filtrato(n, 5000, 3), 1200), 0.04, 12))

# Attrezzo troppo debole: rimbalzo smorzato.
n = durata(0.18)
scrivi("bloccato", somma(scala(tono(n, 420, 40), 0.7), scala(inviluppo(rumore_filtrato(n, 1500, 4), 0.001, 60), 0.6)))

# Colpo critico: tintinnio chiaro che sale.
n = durata(0.4)
scrivi("critico", somma(
    scala(tono(n, 1320, 9, scivola=-0.08), 0.6),
    scala(tono(n, 1980, 11, scivola=-0.08), 0.4),
    scala(tono(n, 2640, 14), 0.2),
))

# Albero che cade: scricchiolio e tonfo pesante.
n = durata(0.9)
scricchiolio = [c * (0.6 + 0.4 * math.sin(i / FREQ * 2 * math.pi * 23)) for i, c in enumerate(inviluppo(rumore_filtrato(n, 900, 5), 0.05, 5))]
tonfo = [0.0] * durata(0.45) + inviluppo(somma(tono(durata(0.45), 70, 9), scala(rumore_filtrato(durata(0.45), 400, 6), 1.5)), 0.003, 9)
scrivi("crollo_legno", somma(scala(scricchiolio, 0.5), tonfo))

# Roccia che si spacca: frantumi e rombo.
n = durata(0.6)
scrivi("crollo_pietra", somma(
    scala(inviluppo(rumore_filtrato(n, 700, 7), 0.002, 7), 1.0),
    scala(inviluppo(passa_alto(rumore_filtrato(n, 7000, 8), 1500), 0.001, 18), 0.6),
    scala(tono(n, 60, 7), 0.6),
))

# Cespuglio raccolto: fruscio più lungo.
n = durata(0.4)
scrivi("crollo_foglie", inviluppo(passa_alto(rumore_filtrato(n, 4500, 9), 900), 0.02, 8))

print("suoni scritti in", os.path.normpath(CARTELLA))
