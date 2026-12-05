#!/usr/bin/env python3
"""Corregge il limite FPS del Godot per il web (platform/web/web_main.cpp), per fotogrammi regolari.

Il browser chiama il gioco a ogni refresh dello schermo (16,7 ms a 60 Hz). Con il limite a 30 Godot salta
un refresh sì e uno no, ma confronta i tempi senza margine: se il refresh arriva con qualche decimo di
millisecondo d'anticipo salta anche quello, e il fotogramma dura 50 ms invece di 33 (uno scatto).
Inoltre, dopo un fotogramma lento, recupera il ritardo disegnando a raffica (altri scatti).
Qui: 4 ms di margine e niente debito oltre un fotogramma.
Uso: ritmo_fotogrammi.py <cartella sorgenti Godot>
"""
import pathlib
import sys

percorso = pathlib.Path(sys.argv[1]) / "platform/web/web_main.cpp"
testo = percorso.read_text()
sostituzioni = [
    ("} else if (current_ticks < target_ticks) {",
     "} else if (current_ticks + 4000 < target_ticks) { // Gioco Mobile 2D: margine contro il jitter del browser."),
    ("if (current_ticks - target_ticks > 1000000) {",
     "if (current_ticks > target_ticks + (uint64_t)(1000000 / max_fps)) { // Gioco Mobile 2D: niente raffiche per recuperare."),
]
for vecchio, nuovo in sostituzioni:
    if nuovo in testo:
        continue
    if testo.count(vecchio) != 1:
        sys.exit(f"ritmo_fotogrammi: non trovo '{vecchio}' in {percorso}: controlla la versione di Godot")
    testo = testo.replace(vecchio, nuovo)
percorso.write_text(testo)
print("ritmo_fotogrammi: web_main.cpp corretto")
