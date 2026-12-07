# Scrive la riga "def blocco(...)" in Forma-Pipe: box tagliato da 18 piani (bisect) in 4 anelli.
# Forma-Pipe non permette funzioni come passi di una pipeline, quindi la riga è lunga e generata:
#   python3 genera_blocco.py > blocco_def.txt  e poi incollarla in cima a un nuovo .forma.
# Ogni piano: (azimut, elevazione, profondità) in gradi; "a" è il seme del blocco (in gradi),
# k1/k2/ks/kt sono le profondità dei tagli (più basso = taglio più profondo).
tagli = []
# fianchi: 6 piani quasi verticali, ruotati in modo irregolare
for i, (j, e) in enumerate([(9, 3), (13, -4), (7, 5), (17, -3), (11, 4), (5, -5)]):
    tagli.append((f"a+{i*60}+{j}*sin(a*{i+3})", f"{e}+8+4*sin(a*{i+5})", f"ks*(1+0.05*sin(a*{i+7}))"))
# anello basso degli spigoli (pendenza dolce): 5 piani sfalsati
for i, j in enumerate([14, 10, 16, 12, 8]):
    tagli.append((f"a+{36+i*72}+{j}*sin(a*{i+2})", f"28+8*sin(a*{i+4})", f"k1*(1+0.04*sin(a*{i+6}))"))
# anello alto (verso la cima): 5 piani sfalsati di nuovo
for i, j in enumerate([12, 15, 9, 13, 11]):
    tagli.append((f"a+{i*72+5}+{j}*sin(a*{i+8})", f"55+8*sin(a*{i+3})", f"k2*(1+0.04*sin(a*{i+9}))"))
# cima: un piano largo e poco inclinato (ci si posa la neve) e uno spigolo smussato in basso
tagli.append(("a+30*sin(a*17)", "82+5*sin(a*7)", "kt"))
tagli.append(("a+200+20*sin(a*5)", "-30", "0.92"))
def N(az, el): return f"(cos(({el})*pi/180)*cos(({az})*pi/180), cos(({el})*pi/180)*sin(({az})*pi/180), sin(({el})*pi/180))"
def H(az, el): return f"(abs(cos(({el})*pi/180)*cos(({az})*pi/180))*sx/2 + abs(cos(({el})*pi/180)*sin(({az})*pi/180))*sy/2 + (abs(sin(({el})*pi/180))+sin(({el})*pi/180))/2*sz)"
parti = [f"bisect(normal={N(az, el)}, offset=({k})*{H(az, el)})" for az, el, k in tagli]
# Prima dei tagli il box si deforma (lattice): la cima si stringe del fattore t e si sposta un po',
# e i quattro angoli in alto hanno altezze diverse, così il blocco non ha più fianchi da scatola.
def angolo(bx, by, bz, i):
    if bz == 0:
        return f"({bx}*sx/2*(1+0.05*sin(a*{i+2})), {by}*sy/2*(1+0.05*sin(a*{i+5})), 0)"
    return (f"({bx}*sx/2*t + 0.12*sx*sin(a*{i+3}), {by}*sy/2*t + 0.10*sy*sin(a*{i+7}), "
            f"sz*(1+0.10*sin(a*{i+11})))")
angoli = [angolo(bx, by, bz, i) for i, (bz, by, bx) in enumerate(
    [(z, y, x) for z in (0, 1) for y in (-1, 1) for x in (-1, 1)])]
lattice = 'deform("lattice", corners=[' + ", ".join(angoli) + "])"
print("def blocco(sx=1, sy=1, sz=1, a=0, t=0.80, ks=0.64, k1=0.60, k2=0.56, kt=0.82) = sphere(0.5) | scale(sx, sy, 2*sz) | bisect(normal=(0,0,-1), offset=0) | "
      + lattice + " | " + " | ".join(parti))
