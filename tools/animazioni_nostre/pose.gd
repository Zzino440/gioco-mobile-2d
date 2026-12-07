extends RefCounted
## Le pose chiave delle animazioni fatte da noi (vedi tools/crea_animazioni_nostre.gd, che le trasforma in
## rotazioni delle ossa). Metri e gradi nello spazio del modello: +Z davanti, +X la sinistra del personaggio.
##
## Per ogni animazione: `durata`, `ciclo`, come lavorano le mani (`modo_d`, `modo_s`: "libera" = polso e
## orientamento dati dalla posa; "presa" = la mano stringe un manico che passa per `*_pos` nella direzione
## `*_asse`; "segue" = stringe il manico dell'altra mano, `*_segue` metri più avanti), l'istante del `colpo`
## e gli oggetti da mostrare nelle anteprime (`attrezzi`). Poi le `chiavi`: ogni posa nomina solo i canali
## che cambiano (elenco in BASE dello strumento); `curva` dice come ci si arriva: "liscia" (se manca),
## "accelera" (carica che esplode nel colpo), "frena", "lineare".

## Come sta in mano un attrezzo che colpisce di taglio in avanti: manico lungo il palmo (pollice verso la
## testa), lama o punta dalla parte delle nocche.
const PRESA_COLPO: Basis = Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0))

## Arco nella sinistra: l'arco sta lungo il palmo e la corda guarda il polso (cioè chi tira).
const PRESA_ARCO: Basis = Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0))
## Freccia tra le dita della destra, con la punta verso l'arco.
const PRESA_FRECCIA: Basis = Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))

const ASCIA: Array = [{"osso": "hand_r", "modello": "ascia_due_mani", "presa": PRESA_COLPO}]
const ARCO: Array = [{"osso": "hand_l", "modello": "arco", "presa": PRESA_ARCO}]
const ARCO_E_FRECCIA: Array = [
	{"osso": "hand_l", "modello": "arco", "presa": PRESA_ARCO},
	{"osso": "hand_r", "modello": "freccia", "presa": PRESA_FRECCIA, "centro": Vector3(0.0, 0.1, 0.02)},
]

## Guardia con l'arma a due mani: di traverso davanti al corpo, lama sopra la spalla destra.
const GUARDIA_DUE_MANI: Dictionary = {
	"bacino": Vector3(0, -0.07, 0), "busto": Vector3(6, -12, 0), "testa": Vector3(2, 10, 0),
	"ps_pos": Vector3(0.12, 0, 0.14), "pd_pos": Vector3(-0.13, 0, -0.14), "pd_giro": -35.0, "pd_tallone": 8.0,
	"d_pos": Vector3(-0.06, 1.16, 0.3), "d_asse": Vector3(-0.42, 0.82, 0.22), "s_segue": -0.3, "d_giro": 0.0,
	"d_chiusa": 62.0, "s_chiusa": 62.0, "d_gomito": Vector3(-0.8, -0.5, -0.3), "s_gomito": Vector3(0.8, -0.5, -0.2),
}
## Arco abbassato, pronto: corpo un po' di fianco, la destra vicino alla corda.
const ARCO_PRONTO: Dictionary = {
	"bacino": Vector3(0, -0.04, 0), "bacino_rot": Vector3(0, -25, 0), "busto": Vector3(0, -8, 0), "testa": Vector3(0, 30, 0),
	"ps_pos": Vector3(0.08, 0, 0.16), "ps_giro": -5.0, "pd_pos": Vector3(-0.12, 0, -0.16), "pd_giro": -45.0,
	"s_pos": Vector3(0.2, 1.08, 0.42), "s_asse": Vector3(-0.35, 0.85, 0.35), "s_chiusa": 60.0, "s_gomito": Vector3(0.6, -0.7, -0.3),
	"d_pos": Vector3(0.0, 1.05, 0.2), "d_dita": Vector3(0.75, 0.1, 0.65), "d_palmo": Vector3(0.3, -0.6, -0.7), "d_chiusa": 50.0,
	"d_gomito": Vector3(-0.8, -0.3, -0.5),
}
## Arco teso: fianco sinistro al bersaglio, braccio dell'arco disteso, la destra alla guancia, gomito alto.
const ARCO_TESO: Dictionary = {
	"bacino": Vector3(0, -0.05, -0.02), "bacino_rot": Vector3(0, -55, 0), "busto": Vector3(-4, -22, 0), "testa": Vector3(0, 68, 0),
	"ps_pos": Vector3(0.06, 0, 0.24), "ps_giro": -20.0, "pd_pos": Vector3(-0.1, 0, -0.24), "pd_giro": -70.0,
	"s_pos": Vector3(0.1, 1.45, 0.72), "s_asse": Vector3(-0.12, 1, 0.0), "s_chiusa": 60.0, "s_gomito": Vector3(0.7, -0.6, -0.2),
	"d_pos": Vector3(0.05, 1.5, -0.03), "d_dita": Vector3(0.1, 0.0, 1), "d_palmo": Vector3(1, -0.3, 0), "d_chiusa": 55.0,
	"d_gomito": Vector3(-0.2, 0.35, -1),
}
## In piedi, braccia lungo i fianchi: da qui partono e qui tornano cure e cibo.
const FERMO: Dictionary = {
	"bacino": Vector3(0, -0.02, 0), "bacino_rot": Vector3.ZERO, "busto": Vector3.ZERO, "testa": Vector3.ZERO,
	"s_pos": Vector3(0.27, 0.93, 0.03), "s_dita": Vector3(0.05, -1, 0.12), "s_palmo": Vector3(-1, 0, 0), "s_chiusa": 18.0,
	"s_gomito": Vector3(0.5, -0.5, -0.7),
	"d_pos": Vector3(-0.27, 0.93, 0.03), "d_dita": Vector3(-0.05, -1, 0.12), "d_palmo": Vector3(1, 0, 0), "d_chiusa": 18.0,
	"d_gomito": Vector3(-0.5, -0.5, -0.7), "d_asse": Vector3(0, 1, 0), "d_giro": 0.0,
}


static func _posa(tempo: float, base: Dictionary, cambi: Dictionary = {}, curva: String = "liscia") -> Dictionary:
	var chiave: Dictionary = base.duplicate()
	chiave.merge(cambi, true)
	chiave["t"] = tempo
	chiave["curva"] = curva
	return chiave


static func tutte() -> Dictionary:
	var esito: Dictionary = ANIMAZIONI.duplicate(true)
	# ------------------------------------------------------------ arma a due mani
	esito["DueMani_Idle_Loop"] = {
		"durata": 2.4, "ciclo": true, "modo_d": "presa", "modo_s": "segue", "attrezzi": ASCIA,
		"chiavi": [
			_posa(0.0, GUARDIA_DUE_MANI),
			_posa(1.2, GUARDIA_DUE_MANI, {"bacino": Vector3(0, -0.085, 0), "busto": Vector3(8, -12, 0), "d_pos": Vector3(-0.06, 1.14, 0.3)}),
			_posa(2.4, GUARDIA_DUE_MANI),
		],
	}
	# Fendente in diagonale, da sopra la spalla destra verso il basso a sinistra.
	esito["DueMani_A"] = {
		"durata": 0.95, "colpo": 0.38, "modo_d": "presa", "modo_s": "segue", "attrezzi": ASCIA,
		"chiavi": [
			_posa(0.0, GUARDIA_DUE_MANI),
			_posa(0.22, GUARDIA_DUE_MANI, {"bacino": Vector3(0, -0.03, -0.04), "busto": Vector3(-8, -34, 0), "testa": Vector3(4, 30, 0),
				"d_pos": Vector3(-0.24, 1.52, 0.06), "d_asse": Vector3(-0.3, 0.55, -0.78), "pd_tallone": 0.0}),
			_posa(0.38, GUARDIA_DUE_MANI, {"bacino": Vector3(0.02, -0.16, 0.08), "busto": Vector3(22, 24, 0), "testa": Vector3(-8, -18, 0),
				"d_pos": Vector3(0.06, 1.0, 0.5), "d_asse": Vector3(0.38, -0.22, 0.9), "pd_tallone": 24.0}, "accelera"),
			_posa(0.5, GUARDIA_DUE_MANI, {"bacino": Vector3(0.03, -0.17, 0.08), "busto": Vector3(24, 38, 0), "testa": Vector3(-8, -28, 0),
				"d_pos": Vector3(0.2, 0.9, 0.42), "d_asse": Vector3(0.75, -0.4, 0.52), "pd_tallone": 24.0}, "frena"),
			_posa(0.95, GUARDIA_DUE_MANI),
		],
	}
	# Rovescio: da sopra la spalla sinistra verso il basso a destra.
	esito["DueMani_B"] = {
		"durata": 0.95, "colpo": 0.38, "modo_d": "presa", "modo_s": "segue", "attrezzi": ASCIA,
		"chiavi": [
			_posa(0.0, GUARDIA_DUE_MANI),
			_posa(0.22, GUARDIA_DUE_MANI, {"bacino": Vector3(0, -0.03, -0.04), "busto": Vector3(-8, 30, 0), "testa": Vector3(4, -26, 0),
				"d_pos": Vector3(0.16, 1.5, 0.1), "d_asse": Vector3(0.45, 0.6, -0.66), "pd_tallone": 0.0}),
			_posa(0.38, GUARDIA_DUE_MANI, {"bacino": Vector3(-0.02, -0.16, 0.08), "busto": Vector3(22, -26, 0), "testa": Vector3(-8, 20, 0),
				"d_pos": Vector3(-0.12, 1.05, 0.52), "d_asse": Vector3(-0.45, -0.1, 0.89), "pd_tallone": 20.0}, "accelera"),
			_posa(0.5, GUARDIA_DUE_MANI, {"bacino": Vector3(-0.03, -0.17, 0.08), "busto": Vector3(24, -38, 0), "testa": Vector3(-8, 30, 0),
				"d_pos": Vector3(-0.28, 0.95, 0.36), "d_asse": Vector3(-0.85, -0.3, 0.42), "pd_tallone": 20.0}, "frena"),
			_posa(0.95, GUARDIA_DUE_MANI),
		],
	}
	# Colpo pesante: carica lenta sopra la testa e schianto a terra davanti.
	esito["DueMani_Pesante"] = {
		"durata": 1.4, "colpo": 0.66, "modo_d": "presa", "modo_s": "segue", "attrezzi": ASCIA,
		"chiavi": [
			_posa(0.0, GUARDIA_DUE_MANI),
			_posa(0.46, GUARDIA_DUE_MANI, {"bacino": Vector3(0, 0.0, -0.08), "busto": Vector3(-18, -4, 0), "testa": Vector3(12, 4, 0),
				"d_pos": Vector3(-0.04, 1.74, 0.02), "d_asse": Vector3(0.0, 0.5, -0.87), "pd_tallone": 0.0}, "frena"),
			_posa(0.52, GUARDIA_DUE_MANI, {"bacino": Vector3(0, 0.01, -0.08), "busto": Vector3(-20, -4, 0), "testa": Vector3(12, 4, 0),
				"d_pos": Vector3(-0.04, 1.75, 0.0), "d_asse": Vector3(0.0, 0.42, -0.9), "pd_tallone": 0.0}),
			_posa(0.66, GUARDIA_DUE_MANI, {"bacino": Vector3(0, -0.3, 0.14), "busto": Vector3(44, 0, 0), "testa": Vector3(-20, 0, 0),
				"d_pos": Vector3(0.0, 0.78, 0.62), "d_asse": Vector3(0.0, -0.52, 0.85), "s_segue": -0.22, "pd_tallone": 35.0}, "accelera"),
			_posa(0.9, GUARDIA_DUE_MANI, {"bacino": Vector3(0, -0.28, 0.13), "busto": Vector3(40, 0, 0), "testa": Vector3(-18, 0, 0),
				"d_pos": Vector3(0.0, 0.8, 0.6), "d_asse": Vector3(0.0, -0.48, 0.88), "s_segue": -0.22, "pd_tallone": 35.0}),
			_posa(1.4, GUARDIA_DUE_MANI),
		],
	}
	# ------------------------------------------------------------ arco
	esito["Arco_Idle_Loop"] = {
		"durata": 2.4, "ciclo": true, "modo_s": "presa", "attrezzi": ARCO,
		"chiavi": [
			_posa(0.0, ARCO_PRONTO),
			_posa(1.2, ARCO_PRONTO, {"bacino": Vector3(0, -0.055, 0), "s_pos": Vector3(0.2, 1.065, 0.42), "d_pos": Vector3(0.0, 1.04, 0.2)}),
			_posa(2.4, ARCO_PRONTO),
		],
	}
	esito["Arco_Tendi"] = {
		"durata": 0.5, "modo_s": "presa", "attrezzi": ARCO_E_FRECCIA,
		"chiavi": [
			_posa(0.0, ARCO_PRONTO),
			# La destra incocca sulla corda mentre l'arco sale.
			_posa(0.2, ARCO_TESO, {"bacino_rot": Vector3(0, -45, 0), "s_pos": Vector3(0.12, 1.4, 0.66),
				"d_pos": Vector3(0.1, 1.4, 0.42), "d_gomito": Vector3(-0.7, 0.1, -0.6)}),
			_posa(0.5, ARCO_TESO, {}, "frena"),
		],
	}
	esito["Arco_Mira_Loop"] = {
		"durata": 2.0, "ciclo": true, "modo_s": "presa", "attrezzi": ARCO_E_FRECCIA,
		"chiavi": [
			_posa(0.0, ARCO_TESO),
			_posa(1.0, ARCO_TESO, {"bacino": Vector3(0, -0.058, -0.02), "s_pos": Vector3(0.1, 1.44, 0.72), "d_pos": Vector3(0.05, 1.493, -0.035)}),
			_posa(2.0, ARCO_TESO),
		],
	}
	esito["Arco_Rilascia"] = {
		"durata": 0.7, "colpo": 0.03, "modo_s": "presa", "attrezzi": ARCO,
		"chiavi": [
			_posa(0.0, ARCO_TESO),
			# La mano della corda scatta indietro e si apre, l'arco dondola in avanti.
			_posa(0.1, ARCO_TESO, {"d_pos": Vector3(0.02, 1.5, -0.2), "d_chiusa": 8.0, "d_dita": Vector3(0.2, 0.1, 1),
				"s_asse": Vector3(-0.12, 1, 0.22), "s_pos": Vector3(0.1, 1.45, 0.74), "busto": Vector3(-4, -26, 0)}, "frena"),
			_posa(0.3, ARCO_TESO, {"d_pos": Vector3(0.0, 1.47, -0.2), "d_chiusa": 12.0, "s_asse": Vector3(-0.12, 1, 0.3),
				"s_pos": Vector3(0.1, 1.44, 0.73), "busto": Vector3(-4, -26, 0)}),
			_posa(0.7, ARCO_PRONTO),
		],
	}
	# ------------------------------------------------------------ cure e cibo
	# Bendarsi: avambraccio sinistro alzato davanti, la destra gli gira attorno tre volte.
	var benda: Dictionary = {
		"bacino": Vector3(0, -0.05, 0), "busto": Vector3(12, 6, 0), "testa": Vector3(22, 10, 0),
		"s_pos": Vector3(0.1, 1.14, 0.4), "s_dita": Vector3(-0.45, 0.25, 0.85), "s_palmo": Vector3(0, 1, 0.0), "s_chiusa": 35.0,
		"s_gomito": Vector3(0.6, -0.8, -0.1), "d_dita": Vector3(0.85, -0.3, 0.4), "d_palmo": Vector3(0.3, -0.2, -0.9), "d_chiusa": 50.0,
		"d_gomito": Vector3(-0.8, -0.2, -0.5),
	}
	var chiavi_benda: Array = [_posa(0.0, FERMO)]
	var centro: Vector3 = Vector3(0.08, 1.12, 0.22)
	var giro: Array[Vector3] = [Vector3(-0.02, 0.15, 0.0), Vector3(-0.17, 0.02, -0.06), Vector3(-0.05, -0.12, -0.02), Vector3(0.05, 0.0, -0.13)]
	for n: int in 13:
		# Avvolgendo, la mano avanza piano dal gomito verso il polso.
		var lungo: Vector3 = Vector3(-0.03, 0.01, 0.07) * (float(n) / 12.0)
		chiavi_benda.append(_posa(0.3 + 0.125 * n, benda, {"d_pos": centro + giro[n % 4] + lungo}, "lineare" if n > 0 else "liscia"))
	# Stringe il nodo: un tirone e via.
	chiavi_benda.append(_posa(2.0, benda, {"d_pos": Vector3(-0.12, 1.2, 0.28), "busto": Vector3(10, -4, 0)}, "frena"))
	chiavi_benda.append(_posa(2.4, FERMO))
	esito["Benda"] = {"durata": 2.4, "chiavi": chiavi_benda}
	# Mangiare: la destra porta il cibo alla bocca, due morsi.
	var bocca: Dictionary = {
		"busto": Vector3(4, 6, 0), "testa": Vector3(10, -6, 0), "d_pos": Vector3(-0.13, 1.47, 0.2), "d_dita": Vector3(0.6, 0.62, -0.5),
		"d_palmo": Vector3(0.4, 0.1, -0.9), "d_chiusa": 42.0, "d_gomito": Vector3(-0.9, -0.3, 0.1),
	}
	var via: Dictionary = {"testa": Vector3(2, -4, 0), "d_pos": Vector3(-0.17, 1.36, 0.27), "d_dita": Vector3(0.5, 0.75, -0.3)}
	esito["Mangia"] = {
		"durata": 1.8, "attrezzi": [{"osso": "hand_r", "modello": "#cibo", "presa": Basis.IDENTITY, "centro": Vector3(0.0, 0.115, 0.03)}],
		"chiavi": [
			_posa(0.0, FERMO, {"d_chiusa": 42.0}),
			_posa(0.4, bocca),
			_posa(0.52, bocca, {"testa": Vector3(16, -6, 0)}),
			_posa(0.75, bocca, via),
			_posa(0.9, bocca, {"testa": Vector3(6, -4, 0), "d_pos": Vector3(-0.17, 1.36, 0.27), "d_dita": Vector3(0.5, 0.75, -0.3)}),
			_posa(1.1, bocca),
			_posa(1.22, bocca, {"testa": Vector3(16, -6, 0)}),
			_posa(1.8, FERMO, {"d_chiusa": 42.0}),
		],
	}
	# Bere: fiasca nel pugno destro, testa indietro, un sorso lungo.
	var sorso: Dictionary = {
		"bacino": Vector3(0, -0.02, -0.02), "busto": Vector3(-8, 4, 0), "testa": Vector3(-24, -4, 0),
		"d_pos": Vector3(-0.03, 1.57, 0.24), "d_asse": Vector3(0.15, 0.35, -0.92), "d_giro": -20.0, "d_chiusa": 58.0, "d_gomito": Vector3(-0.9, 0.2, 0.2),
	}
	var fiasca_giu: Dictionary = {"d_pos": Vector3(-0.27, 0.98, 0.1), "d_asse": Vector3(0, 1, 0.1), "d_chiusa": 58.0, "d_gomito": Vector3(-0.5, -0.5, -0.7)}
	esito["Bevi"] = {
		"durata": 1.5, "modo_d": "presa",
		"attrezzi": [{"osso": "hand_r", "modello": "#fiasca", "presa": Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))}],
		"chiavi": [
			_posa(0.0, FERMO, fiasca_giu),
			_posa(0.4, sorso, {"busto": Vector3(0, 4, 0), "testa": Vector3(-6, -4, 0), "d_asse": Vector3(0.15, 0.85, -0.4), "d_pos": Vector3(-0.05, 1.5, 0.27)}),
			_posa(0.6, sorso),
			_posa(1.0, sorso, {"testa": Vector3(-26, -4, 0)}),
			_posa(1.5, FERMO, fiasca_giu),
		],
	}
	return esito


const ANIMAZIONI: Dictionary = {
	# Piccone a due mani: la destra a metà manico, la sinistra in fondo. Carica sopra la testa, colpo dritto in
	# basso davanti, la punta resta un attimo nella roccia e poi si strappa via.
	"Piccone_Colpo": {
		"durata": 1.1, "colpo": 0.42, "modo_d": "presa", "modo_s": "segue",
		"attrezzi": [{"osso": "hand_r", "modello": "piccone_di_ferro", "presa": PRESA_COLPO, "scala": 1.25, "centro": Vector3(0.0, 0.09, -0.345)}],
		"scena": "roccia",
		"chiavi": [
			{"t": 0.0, "bacino": Vector3(0, -0.07, 0.0), "busto": Vector3(10, -12, 0), "testa": Vector3(8, 10, 0),
				"ps_pos": Vector3(0.14, 0, 0.18), "pd_pos": Vector3(-0.14, 0, -0.16), "pd_giro": -35.0, "pd_tallone": 8.0,
				"d_pos": Vector3(-0.2, 1.22, 0.36), "d_asse": Vector3(-0.45, 0.75, 0.45), "s_segue": -0.33,
				"d_chiusa": 62.0, "s_chiusa": 62.0, "d_gomito": Vector3(-0.8, -0.5, -0.3), "s_gomito": Vector3(0.8, -0.5, -0.2)},
			# Piccolo affondo prima di alzare: dà peso alla carica.
			{"t": 0.08, "bacino": Vector3(0, -0.1, 0.0), "busto": Vector3(14, -12, 0),
				"d_pos": Vector3(-0.2, 1.16, 0.38), "d_asse": Vector3(-0.45, 0.7, 0.5)},
			{"t": 0.28, "curva": "frena", "bacino": Vector3(0, 0.0, -0.06), "busto": Vector3(-16, -6, 0), "testa": Vector3(12, 0, 0),
				"d_pos": Vector3(-0.08, 1.84, 0.0), "d_asse": Vector3(0.03, 0.66, -0.75), "pd_tallone": 0.0},
			{"t": 0.42, "curva": "accelera", "bacino": Vector3(0, -0.2, 0.1), "busto": Vector3(38, 2, 0), "testa": Vector3(-16, 0, 0),
				"d_pos": Vector3(-0.03, 0.92, 0.64), "d_asse": Vector3(0.03, -0.45, 0.89), "pd_tallone": 26.0},
			{"t": 0.56, "bacino": Vector3(0, -0.19, 0.1), "busto": Vector3(36, 2, 0),
				"d_pos": Vector3(-0.03, 0.93, 0.63), "d_asse": Vector3(0.03, -0.42, 0.9)},
			# Strappa via la punta.
			{"t": 0.72, "bacino": Vector3(0, -0.12, 0.02), "busto": Vector3(20, -6, 0), "testa": Vector3(0, 6, 0),
				"d_pos": Vector3(-0.1, 1.08, 0.46), "d_asse": Vector3(-0.2, 0.25, 0.94), "pd_tallone": 14.0},
			{"t": 1.1, "bacino": Vector3(0, -0.07, 0.0), "busto": Vector3(10, -12, 0), "testa": Vector3(8, 10, 0),
				"d_pos": Vector3(-0.2, 1.22, 0.36), "d_asse": Vector3(-0.45, 0.75, 0.45), "pd_tallone": 8.0},
		],
	},
	# Accetta a due mani: di fianco al tronco, carica dietro la spalla destra e colpo di lato, quasi orizzontale.
	# La lama si pianta e resta ferma un attimo, poi si libera con uno strattone.
	"Accetta_Colpo": {
		"durata": 1.1, "colpo": 0.42, "modo_d": "presa", "modo_s": "segue", "lama": true,
		"attrezzi": [{"osso": "hand_r", "modello": "accetta_di_ferro", "presa": PRESA_COLPO, "scala": 1.25, "centro": Vector3(0.0, 0.09, -0.22)}],
		"scena": "tronco",
		"chiavi": [
			{"t": 0.0, "bacino": Vector3(0, -0.08, 0.0), "bacino_rot": Vector3(0, -18, 0), "busto": Vector3(8, -10, 0), "testa": Vector3(4, 26, 0),
				"ps_pos": Vector3(0.12, 0, 0.2), "ps_giro": 0.0, "pd_pos": Vector3(-0.16, 0, -0.16), "pd_giro": -50.0, "pd_tallone": 0.0,
				"d_pos": Vector3(-0.2, 1.18, 0.34), "d_asse": Vector3(-0.5, 0.7, 0.35), "d_dita": Vector3(0.4, 0.2, 0.9), "s_segue": -0.28,
				"d_chiusa": 62.0, "s_chiusa": 62.0, "d_gomito": Vector3(-0.8, -0.5, -0.3), "s_gomito": Vector3(0.6, -0.7, -0.2)},
			{"t": 0.28, "curva": "frena", "bacino": Vector3(-0.04, -0.06, -0.04), "bacino_rot": Vector3(0, -34, 0), "busto": Vector3(-2, -34, 0), "testa": Vector3(4, 60, 0),
				"d_pos": Vector3(-0.4, 1.42, -0.02), "d_asse": Vector3(-0.55, 0.42, -0.72), "d_dita": Vector3(-0.75, 0.0, 0.55),
				"d_gomito": Vector3(-0.6, -0.2, -0.8)},
			{"t": 0.42, "curva": "accelera", "bacino": Vector3(0.04, -0.14, 0.06), "bacino_rot": Vector3(0, 10, 0), "busto": Vector3(14, 20, 0), "testa": Vector3(0, -22, 0),
				"d_pos": Vector3(0.02, 1.12, 0.5), "d_asse": Vector3(0.45, -0.14, 0.88), "d_dita": Vector3(0.88, -0.1, -0.45),
				"d_gomito": Vector3(-0.8, -0.5, -0.3), "pd_tallone": 28.0},
			{"t": 0.56, "bacino": Vector3(0.04, -0.13, 0.06), "bacino_rot": Vector3(0, 10, 0), "busto": Vector3(13, 20, 0),
				"d_pos": Vector3(0.02, 1.12, 0.5), "d_asse": Vector3(0.45, -0.12, 0.88), "d_dita": Vector3(0.88, -0.1, -0.45)},
			# Strattone per liberare la lama.
			{"t": 0.72, "bacino": Vector3(0.0, -0.1, 0.0), "bacino_rot": Vector3(0, -8, 0), "busto": Vector3(10, 4, 0), "testa": Vector3(2, 6, 0),
				"d_pos": Vector3(-0.1, 1.14, 0.42), "d_asse": Vector3(0.1, 0.1, 0.98), "d_dita": Vector3(0.9, 0.1, 0.3), "pd_tallone": 12.0},
			{"t": 1.1, "bacino": Vector3(0, -0.08, 0.0), "bacino_rot": Vector3(0, -18, 0), "busto": Vector3(8, -10, 0), "testa": Vector3(4, 26, 0),
				"d_pos": Vector3(-0.2, 1.18, 0.34), "d_asse": Vector3(-0.5, 0.7, 0.35), "d_dita": Vector3(0.4, 0.2, 0.9), "pd_tallone": 0.0},
		],
	},
}
