#!/usr/bin/env python3
"""Genera le icone dell'interfaccia e degli oggetti (SVG) in assets/ui/icone/.

Disegni originali del progetto, fatti da questo script (stessa licenza del gioco).
Uso: python3 tools/genera_icone.py
Tutte le icone sono 128x128, con contorno scuro spesso: restano leggibili anche piccole sul telefono.
"""
from __future__ import annotations

import os

CARTELLA = os.path.join(os.path.dirname(__file__), "..", "assets", "ui", "icone")
CONTORNO = "#0d1117"

# Sfumature condivise: id -> (colore alto, colore basso)
SFUMATURE = {
	"acciaio": ("#eef3f8", "#7d8b9c"),
	"ferro": ("#b9c3cf", "#4f5b69"),
	"oro": ("#ffe3a3", "#b07c34"),
	"legno": ("#b27a46", "#5e3a1c"),
	"cuoio": ("#a8744a", "#5a3820"),
	"rosso": ("#ff8a7a", "#a3201c"),
	"verde": ("#c6e48b", "#4f7a2a"),
	"ghiaccio": ("#e6f8ff", "#62a9cf"),
	"pelo": ("#d9d2c4", "#7f776a"),
	"muschio": ("#a7d17a", "#3d6b2b"),
	"pietra": ("#9aa3ad", "#454c55"),
	"vetro": ("#d9f1ff", "#7fb4d6"),
	"miele": ("#ffd36b", "#c27a12"),
	"stoffa": ("#5f7fa6", "#2b3c57"),
	"rame": ("#f2b48a", "#9a4b22"),
}


def svg(corpo: str, sfumature: tuple[str, ...]) -> str:
	defs = "".join(
		f'<linearGradient id="{n}" x1="0" y1="0" x2="0" y2="1">'
		f'<stop offset="0" stop-color="{SFUMATURE[n][0]}"/><stop offset="1" stop-color="{SFUMATURE[n][1]}"/></linearGradient>'
		for n in sfumature
	)
	return (
		'<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">'
		f"<defs>{defs}</defs>"
		f'<g stroke="{CONTORNO}" stroke-width="6" stroke-linejoin="round" stroke-linecap="round">{corpo}</g></svg>'
	)


ICONE: dict[str, tuple[str, tuple[str, ...]]] = {
	# ---------------------------------------------------------------- comandi
	"spada": (
		'<path d="M96 14 L114 14 L114 32 L58 88 L40 70 Z" fill="url(#acciaio)"/>'
		'<path d="M102 20 L56 66" stroke="#ffffff" stroke-width="3" opacity="0.7"/>'
		'<path d="M30 62 L66 98 L58 106 L22 70 Z" fill="url(#oro)"/>'
		'<path d="M44 84 L22 106" stroke-width="14"/><path d="M44 84 L22 106" stroke="url(#cuoio)" stroke-width="7"/>'
		'<circle cx="18" cy="110" r="9" fill="url(#oro)"/>',
		("acciaio", "oro", "cuoio"),
	),
	"schivata": (
		'<path d="M20 86 C40 86 52 70 64 54 C76 38 90 30 110 30" fill="none" stroke-width="16"/>'
		'<path d="M20 86 C40 86 52 70 64 54 C76 38 90 30 110 30" fill="none" stroke="url(#ghiaccio)" stroke-width="9"/>'
		'<path d="M26 108 C48 108 62 96 76 80" fill="none" stroke-width="12"/>'
		'<path d="M26 108 C48 108 62 96 76 80" fill="none" stroke="url(#ghiaccio)" stroke-width="5"/>'
		'<path d="M96 14 L118 30 L96 46 Z" fill="url(#ghiaccio)"/>',
		("ghiaccio",),
	),
	"pozione": (
		'<path d="M52 14 L76 14 L76 40 C98 48 108 64 108 82 C108 104 88 118 64 118 C40 118 20 104 20 82 C20 64 30 48 52 40 Z" fill="url(#vetro)"/>'
		'<path d="M26 82 C26 100 42 112 64 112 C86 112 102 100 102 82 C88 90 74 74 64 78 C52 82 40 74 26 82 Z" fill="url(#rosso)" stroke="none"/>'
		'<path d="M52 14 L76 14 L76 40 C98 48 108 64 108 82 C108 104 88 118 64 118 C40 118 20 104 20 82 C20 64 30 48 52 40 Z" fill="none"/>'
		'<rect x="46" y="6" width="36" height="14" rx="4" fill="url(#legno)"/>'
		'<path d="M38 64 C34 70 32 76 32 82" fill="none" stroke="#ffffff" stroke-width="5" opacity="0.8"/>',
		("vetro", "rosso", "legno"),
	),
	"mano": (
		'<path d="M40 64 L40 30 C40 22 52 22 52 30 L52 58 L52 20 C52 12 64 12 64 20 L64 56 L64 24 C64 16 76 16 76 24 L76 58 L76 34 '
		'C76 26 88 26 88 34 L88 78 C88 102 74 116 56 116 C42 116 34 108 26 96 L12 72 C8 64 18 58 24 64 Z" fill="url(#pelo)"/>',
		("pelo",),
	),
	"zaino": (
		'<path d="M40 30 C40 12 88 12 88 30" fill="none" stroke-width="14"/>'
		'<path d="M40 30 C40 12 88 12 88 30" fill="none" stroke="url(#cuoio)" stroke-width="6"/>'
		'<path d="M24 50 C24 34 36 28 64 28 C92 28 104 34 104 50 L104 106 C104 114 98 118 90 118 L38 118 C30 118 24 114 24 106 Z" fill="url(#cuoio)"/>'
		'<path d="M24 56 C40 66 88 66 104 56 L104 70 C88 80 40 80 24 70 Z" fill="url(#legno)"/>'
		'<rect x="54" y="62" width="20" height="22" rx="4" fill="url(#oro)"/>'
		'<rect x="38" y="90" width="52" height="20" rx="6" fill="url(#legno)" stroke-width="4"/>',
		("cuoio", "legno", "oro"),
	),
	"menu": (
		'<rect x="18" y="22" width="92" height="18" rx="8" fill="url(#acciaio)"/>'
		'<rect x="18" y="55" width="92" height="18" rx="8" fill="url(#acciaio)"/>'
		'<rect x="18" y="88" width="92" height="18" rx="8" fill="url(#acciaio)"/>',
		("acciaio",),
	),
	"pausa": (
		'<rect x="26" y="18" width="28" height="92" rx="8" fill="url(#acciaio)"/>'
		'<rect x="74" y="18" width="28" height="92" rx="8" fill="url(#acciaio)"/>',
		("acciaio",),
	),
	# Forziere del magazzino: coperchio bombato di legno, fasce di ferro e serratura d'oro.
	"forziere": (
		'<path d="M18 56 C18 30 110 30 110 56 Z" fill="url(#legno)"/>'
		'<rect x="18" y="56" width="92" height="52" rx="6" fill="url(#legno)"/>'
		'<path d="M18 62 L110 62" stroke-width="8"/>'
		'<path d="M18 62 L110 62" stroke="url(#ferro)" stroke-width="4"/>'
		'<path d="M38 36 L38 108 M90 36 L90 108" stroke-width="12"/>'
		'<path d="M38 38 L38 106 M90 38 L90 106" stroke="url(#ferro)" stroke-width="6"/>'
		'<rect x="54" y="54" width="20" height="26" rx="4" fill="url(#oro)"/>',
		("legno", "ferro", "oro"),
	),
	"incudine": (
		'<path d="M14 36 L96 36 C108 36 116 42 118 50 L80 56 L76 76 L92 92 L92 108 L36 108 L36 92 L52 76 L48 56 C30 56 18 50 14 36 Z" fill="url(#ferro)"/>'
		'<path d="M22 40 L94 40" stroke="#ffffff" stroke-width="3" opacity="0.6"/>'
		'<path d="M70 8 L104 22" stroke-width="16"/><path d="M70 8 L104 22" stroke="url(#ferro)" stroke-width="8"/>'
		'<path d="M88 16 L72 44" stroke-width="12"/><path d="M88 16 L72 44" stroke="url(#legno)" stroke-width="5"/>',
		("ferro", "legno"),
	),
	"chiudi": (
		'<path d="M30 30 L98 98 M98 30 L30 98" stroke-width="24"/>'
		'<path d="M30 30 L98 98 M98 30 L30 98" stroke="url(#acciaio)" stroke-width="12"/>',
		("acciaio",),
	),
	"cuore": (
		'<path d="M64 112 C40 92 12 72 12 44 C12 26 26 14 42 14 C52 14 60 20 64 28 C68 20 76 14 86 14 C102 14 116 26 116 44 C116 72 88 92 64 112 Z" fill="url(#rosso)"/>'
		'<path d="M30 40 C30 32 36 26 44 26" fill="none" stroke="#ffffff" stroke-width="6" opacity="0.7"/>',
		("rosso",),
	),
	"vigore": (
		'<path d="M74 8 L28 70 L58 70 L48 120 L100 50 L68 50 Z" fill="url(#miele)"/>',
		("miele",),
	),
	"moneta": (
		'<circle cx="64" cy="64" r="48" fill="url(#oro)"/>'
		'<circle cx="64" cy="64" r="34" fill="none" stroke="#8a5d22" stroke-width="4"/>'
		'<path d="M64 40 L64 88 M64 52 L80 40 M64 64 L80 52" stroke="#8a5d22" stroke-width="6"/>',
		("oro",),
	),
	# ---------------------------------------------------------------- equipaggiamento (slot vuoti e oggetti)
	"elmo": (
		'<path d="M20 74 C20 38 40 16 64 16 C88 16 108 38 108 74 L108 104 L84 104 L80 80 L48 80 L44 104 L20 104 Z" fill="url(#ferro)"/>'
		'<path d="M56 80 L56 112 L72 112 L72 80" fill="url(#ferro)"/>'
		'<path d="M20 64 L108 64" stroke-width="10"/><path d="M20 64 L108 64" stroke="url(#oro)" stroke-width="4"/>'
		'<path d="M36 40 C42 30 50 24 60 22" fill="none" stroke="#ffffff" stroke-width="4" opacity="0.6"/>',
		("ferro", "oro"),
	),
	"armatura": (
		'<path d="M38 14 L52 22 C58 28 70 28 76 22 L90 14 L116 30 L104 56 L94 52 L94 112 L34 112 L34 52 L24 56 L12 30 Z" fill="url(#cuoio)"/>'
		'<path d="M34 70 L94 70 M34 90 L94 90" stroke-width="5"/>'
		'<path d="M64 26 L64 112" stroke-width="4"/>'
		'<circle cx="64" cy="48" r="9" fill="url(#oro)" stroke-width="4"/>',
		("cuoio", "oro"),
	),
	"scudo": (
		'<circle cx="64" cy="64" r="52" fill="url(#legno)"/>'
		'<path d="M64 12 L64 116 M12 64 L116 64" stroke-width="4" opacity="0.6"/>'
		'<circle cx="64" cy="64" r="52" fill="none" stroke="url(#ferro)" stroke-width="8"/>'
		'<circle cx="64" cy="64" r="16" fill="url(#ferro)"/>',
		("legno", "ferro"),
	),
	"amuleto": (
		'<path d="M30 10 C30 40 98 40 98 10" fill="none" stroke-width="8"/>'
		'<path d="M30 10 C30 40 98 40 98 10" fill="none" stroke="url(#oro)" stroke-width="3"/>'
		'<path d="M64 36 L94 66 L64 118 L34 66 Z" fill="url(#ghiaccio)"/>'
		'<path d="M64 36 L64 118 M34 66 L94 66" stroke-width="3" opacity="0.5"/>'
		'<circle cx="64" cy="36" r="8" fill="url(#oro)"/>',
		("oro", "ghiaccio"),
	),
	"ascia": (
		'<path d="M38 116 L84 24" stroke-width="16"/><path d="M38 116 L84 24" stroke="url(#legno)" stroke-width="8"/>'
		'<path d="M70 18 C82 8 104 8 118 20 C116 40 108 58 92 66 L82 54 L90 38 L76 32 Z" fill="url(#acciaio)"/>'
		'<path d="M74 22 C66 26 60 36 60 44 L74 48 Z" fill="url(#ferro)"/>'
		'<path d="M98 18 C106 22 110 28 112 34" fill="none" stroke="#ffffff" stroke-width="4" opacity="0.7"/>',
		("legno", "acciaio", "ferro"),
	),
	"ascia_runica": (
		'<path d="M38 116 L84 24" stroke-width="16"/><path d="M38 116 L84 24" stroke="url(#legno)" stroke-width="8"/>'
		'<path d="M54 84 L60 72 M48 96 L54 84" stroke="url(#ghiaccio)" stroke-width="4"/>'
		'<path d="M70 18 C82 8 104 8 118 20 C116 40 108 58 92 66 L82 54 L90 38 L76 32 Z" fill="url(#acciaio)"/>'
		'<path d="M96 26 L102 36 L94 44 M104 26 L100 32" fill="none" stroke="#5ec3f0" stroke-width="4"/>'
		'<path d="M74 22 C66 26 60 36 60 44 L74 48 Z" fill="url(#oro)"/>',
		("legno", "acciaio", "oro", "ghiaccio"),
	),
	"stivali": (
		'<path d="M30 14 L62 14 L62 70 C62 76 66 80 72 82 L104 92 C112 94 116 100 116 108 L116 114 L24 114 L24 80 C24 70 30 64 30 56 Z" fill="url(#cuoio)"/>'
		'<path d="M24 104 L116 104" stroke-width="6"/>'
		'<path d="M28 30 L64 30" stroke-width="10"/><path d="M28 30 L64 30" stroke="url(#pelo)" stroke-width="5"/>',
		("cuoio", "pelo"),
	),
	"sacca": (
		'<path d="M44 26 C40 16 50 10 64 10 C78 10 88 16 84 26" fill="none" stroke-width="10"/>'
		'<path d="M44 26 C40 16 50 10 64 10 C78 10 88 16 84 26" fill="none" stroke="url(#cuoio)" stroke-width="4"/>'
		'<path d="M40 28 L88 28 C108 44 114 68 110 92 C106 110 88 118 64 118 C40 118 22 110 18 92 C14 68 20 44 40 28 Z" fill="url(#stoffa)"/>'
		'<path d="M38 34 C52 40 76 40 90 34" fill="none" stroke-width="6"/>'
		'<path d="M38 34 C52 40 76 40 90 34" fill="none" stroke="url(#oro)" stroke-width="3"/>'
		'<path d="M64 62 L76 74 L64 98 L52 74 Z" fill="url(#oro)" stroke-width="4"/>',
		("cuoio", "stoffa", "oro"),
	),
	# ---------------------------------------------------------------- materiali e oggetti
	"chiave": (
		'<circle cx="38" cy="40" r="24" fill="none" stroke-width="18"/>'
		'<circle cx="38" cy="40" r="24" fill="none" stroke="url(#oro)" stroke-width="9"/>'
		'<path d="M56 58 L112 114" stroke-width="18"/><path d="M56 58 L112 114" stroke="url(#oro)" stroke-width="9"/>'
		'<path d="M88 90 L100 78 M100 102 L112 90" stroke-width="16"/><path d="M88 90 L100 78 M100 102 L112 90" stroke="url(#oro)" stroke-width="7"/>',
		("oro",),
	),
	"minerale": (
		'<path d="M18 86 L34 46 L62 30 L96 38 L114 70 L100 104 L60 114 L28 106 Z" fill="url(#pietra)"/>'
		'<path d="M34 46 L56 66 L96 38 M56 66 L60 114 M56 66 L114 70" fill="none" stroke-width="4" opacity="0.6"/>'
		'<path d="M70 50 L84 46 L88 58 Z M40 80 L50 74 L52 88 Z M82 84 L96 80 L94 94 Z" fill="#d6b07a" stroke-width="3"/>',
		("pietra",),
	),
	"corno": (
		'<path d="M14 30 C40 22 70 30 92 54 C104 68 110 84 112 110 L94 114 C90 92 82 78 70 66 C54 50 34 46 18 50 Z" fill="url(#pelo)"/>'
		'<path d="M36 26 L40 48 M58 32 L58 54 M78 42 L72 62" stroke-width="5"/>'
		'<path d="M36 26 L40 48 M58 32 L58 54 M78 42 L72 62" stroke="url(#oro)" stroke-width="3"/>'
		'<ellipse cx="16" cy="40" rx="8" ry="12" fill="url(#miele)"/>',
		("pelo", "oro", "miele"),
	),
	"pelle": (
		'<path d="M30 20 C44 26 52 18 64 18 C76 18 84 26 98 20 L108 40 C100 50 104 60 112 66 L104 92 C94 92 90 100 92 112 '
		'L64 106 L36 112 C38 100 34 92 24 92 L16 66 C24 60 28 50 20 40 Z" fill="url(#pelo)"/>'
		'<path d="M44 46 C54 54 74 54 84 46 M40 74 C54 82 74 82 88 74" fill="none" stroke-width="4" opacity="0.5"/>',
		("pelo",),
	),
	"bacche": (
		'<path d="M64 14 C60 30 50 40 40 50 M64 14 C70 30 82 40 92 46 M64 14 C64 34 64 50 62 64" fill="none" stroke-width="6"/>'
		'<path d="M64 14 C76 6 96 10 104 22 C90 28 74 24 64 14 Z" fill="url(#verde)" stroke-width="5"/>'
		'<circle cx="38" cy="66" r="18" fill="url(#rosso)"/><circle cx="88" cy="64" r="18" fill="url(#rosso)"/>'
		'<circle cx="62" cy="94" r="20" fill="url(#rosso)"/>'
		'<circle cx="32" cy="60" r="4" fill="#ffffff" stroke="none"/><circle cx="82" cy="58" r="4" fill="#ffffff" stroke="none"/>'
		'<circle cx="55" cy="87" r="5" fill="#ffffff" stroke="none"/>',
		("verde", "rosso"),
	),
	"muschio": (
		'<path d="M14 96 C14 74 30 66 42 70 C44 50 64 42 78 52 C90 40 112 50 110 72 C120 78 118 100 104 104 L24 106 C16 106 14 102 14 96 Z" fill="url(#muschio)"/>'
		'<path d="M36 86 L40 78 M58 74 L62 66 M84 70 L88 62 M74 92 L78 84" stroke="#e1f5b8" stroke-width="4"/>',
		("muschio",),
	),
	"legno": (
		'<path d="M14 78 L84 30 L110 66 L40 112 Z" fill="url(#legno)"/>'
		'<ellipse cx="97" cy="48" rx="14" ry="22" transform="rotate(-34 97 48)" fill="#d8a46a"/>'
		'<ellipse cx="97" cy="48" rx="6" ry="10" transform="rotate(-34 97 48)" fill="none" stroke-width="3"/>'
		'<path d="M30 80 L80 46 M42 94 L92 60" stroke-width="3" opacity="0.5"/>',
		("legno",),
	),
	"lingotto": (
		'<path d="M14 92 L34 56 L100 56 L116 92 Z" fill="url(#ferro)"/>'
		'<path d="M34 56 L44 40 L94 40 L100 56 Z" fill="url(#acciaio)"/>'
		'<path d="M40 70 L90 70" stroke="#ffffff" stroke-width="3" opacity="0.5"/>',
		("ferro", "acciaio"),
	),
	"erbe": (
		'<path d="M64 116 C62 90 56 70 40 50 M64 116 C66 88 74 64 92 44 M64 116 C64 84 64 56 62 24" fill="none" stroke-width="7"/>'
		'<path d="M40 50 C24 46 16 32 20 18 C34 20 44 32 40 50 Z" fill="url(#muschio)" stroke-width="5"/>'
		'<path d="M92 44 C108 42 116 28 112 14 C98 16 88 28 92 44 Z" fill="url(#muschio)" stroke-width="5"/>'
		'<path d="M62 24 C52 14 54 4 64 2 C74 4 74 14 62 24 Z" fill="url(#verde)" stroke-width="5"/>'
		'<path d="M52 82 C38 82 28 72 26 60 C40 60 50 68 52 82 Z M76 78 C90 78 100 68 102 56 C88 56 78 64 76 78 Z" fill="url(#muschio)" stroke-width="5"/>',
		("muschio", "verde"),
	),
	"osso": (
		'<path d="M34 90 L90 34" stroke-width="22"/><path d="M34 90 L90 34" stroke="url(#pelo)" stroke-width="12"/>'
		'<circle cx="24" cy="88" r="13" fill="url(#pelo)"/><circle cx="36" cy="104" r="13" fill="url(#pelo)"/>'
		'<circle cx="92" cy="24" r="13" fill="url(#pelo)"/><circle cx="104" cy="40" r="13" fill="url(#pelo)"/>'
		'<path d="M44 76 L76 44" stroke="#9fd8f0" stroke-width="3" opacity="0.8"/>',
		("pelo",),
	),
	"runa": (
		'<path d="M40 12 L92 20 L112 70 L80 118 L28 106 L16 52 Z" fill="url(#pietra)"/>'
		'<path d="M62 34 L62 96 M62 46 L82 32 M62 62 L82 48" fill="none" stroke="#7fe0ff" stroke-width="7"/>'
		'<path d="M62 34 L62 96 M62 46 L82 32 M62 62 L82 48" fill="none" stroke="#e6faff" stroke-width="3"/>',
		("pietra",),
	),
	"stella": (
		'<path d="M14 92 L34 56 L100 56 L116 92 Z" fill="url(#ghiaccio)"/>'
		'<path d="M34 56 L44 40 L94 40 L100 56 Z" fill="url(#vetro)"/>'
		'<path d="M70 4 L76 20 L92 22 L80 32 L84 48 L70 40 L56 48 L60 32 L48 22 L64 20 Z" fill="url(#oro)" stroke-width="4"/>',
		("ghiaccio", "vetro", "oro"),
	),
	"bende": (
		'<rect x="20" y="40" width="88" height="48" rx="24" fill="url(#pelo)"/>'
		'<path d="M44 40 L44 88 M64 40 L64 88 M84 40 L84 88" stroke-width="4" opacity="0.4"/>'
		'<path d="M54 56 L74 56 M64 46 L64 66" stroke="#c0302a" stroke-width="8"/>',
		("pelo",),
	),
	"pietra": (
		'<path d="M16 92 L30 58 L58 42 L92 46 L114 76 L104 104 L62 112 L26 108 Z" fill="url(#pietra)"/><path d="M30 58 L54 74 L92 46 M54 74 L62 112 M54 74 L114 76" fill="none" stroke-width="4" opacity="0.5"/>',
		('pietra',),
	),
	"rame_grezzo": (
		'<path d="M18 86 L34 46 L62 30 L96 38 L114 70 L100 104 L60 114 L28 106 Z" fill="url(#pietra)"/><path d="M34 46 L56 66 L96 38 M56 66 L60 114 M56 66 L114 70" fill="none" stroke-width="4" opacity="0.6"/><path d="M66 46 L86 42 L90 60 Z M36 78 L52 70 L54 90 Z M80 80 L98 76 L96 96 Z" fill="url(#rame)" stroke-width="3"/>',
		('pietra', 'rame'),
	),
	"piccone": (
		'<path d="M40 118 L76 30" stroke-width="16"/><path d="M40 118 L76 30" stroke="url(#legno)" stroke-width="8"/><path d="M22 40 C40 22 66 14 92 18 C108 22 118 30 122 40 C104 32 88 30 74 34 C58 38 40 46 26 58 Z" fill="url(#ferro)"/><path d="M60 26 C72 22 88 22 102 26" fill="none" stroke="#ffffff" stroke-width="3" opacity="0.6"/>',
		('legno', 'ferro'),
	),
	"piccone_rame": (
		'<path d="M40 118 L76 30" stroke-width="16"/><path d="M40 118 L76 30" stroke="url(#legno)" stroke-width="8"/><path d="M22 40 C40 22 66 14 92 18 C108 22 118 30 122 40 C104 32 88 30 74 34 C58 38 40 46 26 58 Z" fill="url(#rame)"/><path d="M60 26 C72 22 88 22 102 26" fill="none" stroke="#ffffff" stroke-width="3" opacity="0.6"/>',
		('legno', 'rame'),
	),
	"accetta_rame": (
		'<path d="M38 116 L84 24" stroke-width="16"/><path d="M38 116 L84 24" stroke="url(#legno)" stroke-width="8"/><path d="M70 18 C82 8 104 8 118 20 C116 40 108 58 92 66 L82 54 L90 38 L76 32 Z" fill="url(#rame)"/><path d="M98 18 C106 22 110 28 112 34" fill="none" stroke="#ffffff" stroke-width="4" opacity="0.6"/>',
		('legno', 'rame'),
	),
}


# Icone da spostare un po' perché non tocchino il bordo.
SPOSTAMENTI: dict[str, str] = {"ascia": "translate(-6 8) scale(0.94)", "ascia_runica": "translate(-6 8) scale(0.94)", "corno": "translate(4 8) scale(0.92)", "accetta_rame": "translate(-6 8) scale(0.94)"}


def main() -> None:
	os.makedirs(CARTELLA, exist_ok=True)
	for nome, (corpo, sfumature) in ICONE.items():
		with open(os.path.join(CARTELLA, nome + ".svg"), "w", encoding="utf-8") as f:
			if nome in SPOSTAMENTI:
				corpo = f'<g transform="{SPOSTAMENTI[nome]}">{corpo}</g>'
			f.write(svg(corpo, sfumature))
	print(f"{len(ICONE)} icone in {os.path.normpath(CARTELLA)}")


if __name__ == "__main__":
	main()
