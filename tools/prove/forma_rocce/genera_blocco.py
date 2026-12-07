# Scrive la riga "def blocco(...)" in Forma-Pipe (le 11 bisect con normali e offset calcolati).
# Forma-Pipe non permette funzioni come passi di una pipeline, quindi la riga è lunga e generata:
# python3 genera_blocco.py > blocco_def.txt, poi incollarla in cima a un nuovo .forma.
# Ogni tupla: (azimut, elevazione, profondità) in gradi; "a" è il seme del blocco.
import sys
tagli = [
 ("a+45+14*sin(a*3)",  "36+10*sin(a*5)",   "k"),
 ("a+135+11*sin(a*7)", "42+8*sin(a*2)",    "k*0.96"),
 ("a+225+15*sin(a*4)", "34+10*sin(a*6)",   "k*1.03"),
 ("a+315+12*sin(a*9)", "40+9*sin(a*3)",    "k*0.94"),
 ("a+10*sin(a*11)",     "6*sin(a*8)",       "ks*(1+0.06*sin(a*5))"),
 ("a+60+12*sin(a*13)",  "-5+5*sin(a*4)",    "ks*(1+0.05*sin(a*7))"),
 ("a+120+14*sin(a*2)",  "8*sin(a*6)",       "ks*(1-0.04*sin(a*3))"),
 ("a+180+10*sin(a*5)",  "-6+4*sin(a*9)",    "ks*(1+0.03*sin(a*11))"),
 ("a+240+12*sin(a*7)",  "5*sin(a*2)",       "ks*(1-0.05*sin(a*13))"),
 ("a+300+14*sin(a*3)",  "-4+6*sin(a*5)",    "ks*(1+0.04*sin(a*2))"),
 ("a+25*sin(a*17)",     "76+6*sin(a*7)",    "kt"),
]
def N(az,el): return f"(cos(({el})*pi/180)*cos(({az})*pi/180), cos(({el})*pi/180)*sin(({az})*pi/180), sin(({el})*pi/180))"
def H(az,el): return f"(abs(cos(({el})*pi/180)*cos(({az})*pi/180))*sx/2 + abs(cos(({el})*pi/180)*sin(({az})*pi/180))*sy/2 + (abs(sin(({el})*pi/180))+sin(({el})*pi/180))/2*sz)"
parts=[f"bisect(normal={N(az,el)}, offset=({k})*{H(az,el)})" for az,el,k in tagli]
print("def blocco(sx=1, sy=1, sz=1, a=0, k=0.64, ks=0.80, kt=0.80) = box(sx, sy, sz, at=(0,0,sz/2)) | " + " | ".join(parts))
