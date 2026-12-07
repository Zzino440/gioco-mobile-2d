# Dà alla roccia due toni (più una leggera variazione) senza toccare lo shader del gioco:
# aggiunge al .glb di Forma una texture minuscola a sfumatura (4 x 64 px, scuro in basso -> chiaro in alto)
# e una coordinata UV per vertice che sceglie il tono secondo: quanto la superficie guarda in alto,
# l'altezza nel modello e un rumore fisso per vertice. Forma non esporta UV/colori per faccia: per questo
# serve questo passo. Solo libreria standard di Python.
#   python3 colora_glb.py roccia_media.glb            (riscrive il file)
import json, struct, sys, zlib, math

# Toni dal basso (v=0: sotto, in ombra) all'alto (v=1: facce in cima). Moltiplicati in gioco per "tinta".
TONI = [(0.0, (0.28, 0.29, 0.34)), (0.35, (0.42, 0.44, 0.49)), (0.62, (0.54, 0.55, 0.58)),
        (0.80, (0.58, 0.56, 0.52)), (1.0, (0.70, 0.70, 0.71))]

def tono(v):
    for (v0, c0), (v1, c1) in zip(TONI, TONI[1:]):
        if v <= v1:
            f = (v - v0) / (v1 - v0)
            return tuple(c0[i] + (c1[i] - c0[i]) * f for i in range(3))
    return TONI[-1][1]

def png(w, h, pixel):
    righe = b"".join(b"\x00" + bytes(c for x in range(w) for c in pixel(x, y)) for y in range(h))
    def blocco(t, d): return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    return (b"\x89PNG\r\n\x1a\n" + blocco(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
            + blocco(b"IDAT", zlib.compress(righe, 9)) + blocco(b"IEND", b""))

def a8(v):  # da lineare 0..1 (già sRGB qui) a byte
    return max(0, min(255, round(v * 255)))

def main(percorso):
    d = open(percorso, "rb").read()
    lj = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + lj])
    bin_ = bytearray(d[20 + lj + 8:20 + lj + 8 + struct.unpack("<I", d[20 + lj:24 + lj])[0]])
    prim = j["meshes"][0]["primitives"][0]
    def leggi(i):
        a = j["accessors"][i]; bv = j["bufferViews"][a["bufferView"]]
        o = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
        return [struct.unpack_from("<3f", bin_, o + k * 12) for k in range(a["count"])]
    pos = leggi(prim["attributes"]["POSITION"]); nor = leggi(prim["attributes"]["NORMAL"])
    alt = max(p[1] for p in pos) or 1.0
    uv = []
    for p, n in zip(pos, nor):
        rumore = math.sin(p[0] * 12.9898 + p[1] * 78.233 + p[2] * 37.719) * 43758.5453
        rumore = (rumore - math.floor(rumore)) - 0.5
        v = 0.50 + 0.38 * n[1] + 0.16 * (p[1] / alt - 0.5) + 0.16 * rumore
        uv.append((0.5, 1.0 - max(0.02, min(0.98, v))))  # in glTF v=0 è in alto nell'immagine
    # texture: riga y=0 in alto = tono chiaro
    H = 64
    immagine = png(4, H, lambda x, y: tuple(a8(c) for c in tono(1.0 - (y + 0.5) / H)))
    def aggiungi(dati, target=None):
        while len(bin_) % 4: bin_.append(0)
        bv = {"buffer": 0, "byteOffset": len(bin_), "byteLength": len(dati)}
        if target: bv["target"] = target
        bin_.extend(dati); j["bufferViews"].append(bv); return len(j["bufferViews"]) - 1
    i_uv = aggiungi(b"".join(struct.pack("<2f", *t) for t in uv), 34962)
    j["accessors"].append({"bufferView": i_uv, "componentType": 5126, "count": len(uv), "type": "VEC2"})
    prim["attributes"]["TEXCOORD_0"] = len(j["accessors"]) - 1
    i_img = aggiungi(immagine)
    j["images"] = [{"bufferView": i_img, "mimeType": "image/png", "name": "Roccia_toni"}]
    j["samplers"] = [{"magFilter": 9729, "minFilter": 9987, "wrapS": 33071, "wrapT": 33071}]
    j["textures"] = [{"source": 0, "sampler": 0}]
    m = j["materials"][prim.get("material", 0)]
    m["pbrMetallicRoughness"]["baseColorTexture"] = {"index": 0}
    m["pbrMetallicRoughness"]["baseColorFactor"] = [1, 1, 1, 1]
    while len(bin_) % 4: bin_.append(0)
    j["buffers"][0]["byteLength"] = len(bin_)
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    out = (struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(bin_))
           + struct.pack("<I", len(js)) + b"JSON" + js + struct.pack("<I", len(bin_)) + b"BIN\x00" + bytes(bin_))
    open(percorso, "wb").write(out)
    print(f"{percorso}: {len(pos)} vertici con UV, texture {len(immagine)} byte")

if __name__ == "__main__":
    for p in sys.argv[1:]:
        main(p)
