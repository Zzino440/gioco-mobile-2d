#!/usr/bin/env python3
"""Copia nel progetto i modelli scelti dai pacchetti scaricati, alleggerendoli per il telefono.

Uso:  python3 tools/prepara_asset.py <cartella con i pacchetti scompattati> [campo]
      (con "campo" copia solo i pezzi dell'accampamento e i cespugli: Medieval Village, Fantasy Props, Stylized Nature)

La cartella deve contenere (nomi delle sottocartelle liberi, vengono cercati i file):
  - Quaternius: Universal Base Characters, Modular Character Outfits - Fantasy,
    Stylized Nature MegaKit, Fantasy Props MegaKit, Medieval Village MegaKit  (versioni "Standard", gratuite, CC0)
  - Poly Haven: stone_fire_pit (glTF 1k) e le texture snow_02, snow_field_aerial, rock_face_04 (jpg 1k)
Fonti e licenze: CREDITS.md.

Cosa fa: copia i .gltf/.bin scelti, rimpicciolisce le texture (i pacchetti le hanno a 2048-4096 px,
troppo per un telefono e per il peso della build web) e toglie dai modelli dell'ambiente le mappe
che il gioco non usa (normali, ruvidità): lì il colore passa dallo shader della neve.
Le dimensioni sono scelte per la telecamera dall'alto: più grandi non si noterebbero e peserebbero sul download.
Dopo: `godot --headless --import` e `godot --headless -s tools/crea_personaggi.gd -- <stessa cartella>`.
"""
import json
import shutil
import sys
from pathlib import Path

from PIL import Image

RADICE = Path(__file__).resolve().parent.parent
MODELLI = RADICE / "assets" / "models"

NATURA = ["Pine_1", "Pine_2", "Pine_3", "Pine_4", "Pine_5",
          "DeadTree_1", "DeadTree_2", "DeadTree_3", "DeadTree_4", "DeadTree_5",
          "Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3",
          "Pebble_Round_1", "Pebble_Round_3", "Pebble_Square_1", "Pebble_Square_4",
          "Grass_Wispy_Short", "Grass_Wispy_Tall", "Grass_Common_Short"]
OGGETTI = ["Sword_Bronze", "Axe_Bronze", "Shield_Wooden",
           "Barrel", "Crate_Wooden", "WeaponStand", "Banner_1", "Bag", "Bench", "Cauldron",
           "Dummy", "Stall_Empty", "Stall_Cart_Empty", "Anvil_Log", "Bucket_Wooden_1", "Stool"]
# Medieval Village MegaKit: pezzi delle case dell'accampamento (muri a graticcio, tetto, porta, comignolo, steccati).
VILLAGGIO = ["Wall_Plaster_Straight", "Wall_Plaster_Door_Flat", "Wall_Plaster_Window_Wide_Flat", "Wall_UnevenBrick_Straight",
             "Door_1_Flat", "Window_Wide_Flat1", "WindowShutters_Wide_Flat_Open", "Corner_Exterior_Wood",
             "Roof_RoundTiles_4x4", "Roof_RoundTiles_4x8", "Prop_Chimney2", "Prop_WoodenFence_Single",
             "Prop_WoodenFence_Extension1", "Prop_Wagon", "Prop_Crate"]
# Fantasy Props MegaKit: altri oggetti dell'accampamento, oltre a quelli in OGGETTI.
# Stylized Nature MegaKit: piante in più per la valle.
NATURA_CAMPO = ["Bush_Common"]
OGGETTI_CAMPO = ["Workbench", "Torch_Metal", "Banner_2", "Table_Large"]
ARMI = ["Sword_Bronze", "Axe_Bronze", "Shield_Wooden"]
# Texture dei personaggi: nome del file -> lato in pixel.
TEXTURE_PERSONAGGI = {
    "T_Ranger_3_BaseColor.png": 1024, "T_Ranger_Normal.png": 512,
    "T_Peasant_2_BaseColor.png": 1024, "T_Peasant_Normal.png": 512,
    "T_Regular_Male_Dark_BaseColor.png": 512, "T_Superhero_Male_Dark.png": 1024,
    "T_Hair_1_BaseColor.png": 512, "T_Eye_Brown.png": 256,
}
TEXTURE_TERRENO = {"snow_02_diff_1k.jpg": 1024, "snow_field_aerial_col_1k.jpg": 1024, "rock_face_04_diff_1k.jpg": 1024}
LATO_AMBIENTE = 512
# Texture dell'ambiente che restano più grandi: le fronde dei pini si vedono da vicino.
GRANDI = {"Leaf_Pine_C.png": 1024}
_FATTE = set()


def trova(origine: Path, nome: str, dentro: str = "", fuori: str = "Unreal") -> Path:
    """Primo file con quel nome; `dentro` restringe il percorso, `fuori` scarta le varianti per Unreal."""
    candidati = [p for p in origine.rglob(nome) if dentro in str(p) and not (fuori and fuori in p.parent.name)]
    if not candidati:
        sys.exit("Manca %s (cercato in %s)" % (nome, origine))
    # A parità, il percorso più corto: è la cartella "Textures" principale del pacchetto.
    return sorted(candidati, key=lambda p: len(str(p)))[0]


def rimpicciolisci(sorgente: Path, destinazione: Path, lato: int) -> None:
    if (sorgente, destinazione) in _FATTE:
        return
    _FATTE.add((sorgente, destinazione))
    immagine = Image.open(sorgente)
    if max(immagine.size) > lato:
        immagine = immagine.resize((lato, lato), Image.LANCZOS)
    destinazione.parent.mkdir(parents=True, exist_ok=True)
    if destinazione.suffix == ".jpg":
        immagine.convert("RGB").save(destinazione, quality=88)
    else:
        immagine.save(destinazione, optimize=True)


def alleggerisci(dati: dict, metallo: bool) -> None:
    """Lascia nei materiali solo il colore e toglie dal file le immagini non più usate."""
    texture_usate = []
    for materiale in dati.get("materials", []):
        materiale.pop("normalTexture", None)
        materiale.pop("occlusionTexture", None)
        pbr = materiale.get("pbrMetallicRoughness", {})
        pbr.pop("metallicRoughnessTexture", None)
        if metallo:
            # Armi: un po' di lucentezza uniforme. Metallo pieno no: senza riflessi del cielo (renderer del browser) diventa nero.
            pbr["metallicFactor"] = 0.3
            pbr["roughnessFactor"] = 0.5
        for chiave in ("baseColorTexture", "metallicRoughnessTexture"):
            if chiave in pbr:
                vecchio = pbr[chiave]["index"]
                if vecchio not in texture_usate:
                    texture_usate.append(vecchio)
                pbr[chiave]["index"] = texture_usate.index(vecchio)
    immagini_usate = []
    nuove_texture = []
    for vecchio in texture_usate:
        texture = dict(dati["textures"][vecchio])
        if texture["source"] not in immagini_usate:
            immagini_usate.append(texture["source"])
        texture["source"] = immagini_usate.index(texture["source"])
        nuove_texture.append(texture)
    dati["textures"] = nuove_texture
    dati["images"] = [dati["images"][i] for i in immagini_usate]


def copia_modello(origine: Path, nome: str, cartella: Path, metallo: bool = False, lato: int = LATO_AMBIENTE, dentro: str = "glTF") -> None:
    """Copia <nome>.gltf e .bin alleggeriti, con le texture rimpicciolite accanto."""
    sorgente = trova(origine, nome + ".gltf", dentro)
    dati = json.loads(sorgente.read_text())
    alleggerisci(dati, metallo)
    for immagine in dati["images"]:
        nome_file = Path(immagine["uri"]).name
        rimpicciolisci(sorgente.parent / immagine["uri"], cartella / nome_file, GRANDI.get(nome_file, lato))
        immagine["uri"] = nome_file
    cartella.mkdir(parents=True, exist_ok=True)
    (cartella / (nome.removesuffix("_1k") + ".gltf")).write_text(json.dumps(dati, separators=(",", ":")))
    for buffer in dati.get("buffers", []):
        shutil.copyfile(sorgente.parent / buffer["uri"], cartella / buffer["uri"])


def main() -> None:
    if len(sys.argv) not in (2, 3):
        sys.exit(__doc__)
    origine = Path(sys.argv[1])
    copia_campo(origine)
    if len(sys.argv) == 3 and sys.argv[2] == "campo":
        # Solo Medieval Village, Fantasy Props e Stylized Nature: basta avere scompattati quei tre pacchetti.
        return
    for nome in NATURA:
        copia_modello(origine, nome, MODELLI / "natura")
    for nome in OGGETTI:
        copia_modello(origine, nome, MODELLI / "oggetti", nome in ARMI)
    # Braciere di pietra di Poly Haven: solo il colore, a 512 px.
    copia_modello(origine, "stone_fire_pit_1k", MODELLI / "oggetti", False, 512, "")
    for nome, lato in TEXTURE_PERSONAGGI.items():
        rimpicciolisci(trova(origine, nome), MODELLI / "personaggi" / "texture" / nome, lato)
    for nome, lato in TEXTURE_TERRENO.items():
        rimpicciolisci(trova(origine, nome), RADICE / "assets" / "textures" / "terreno" / nome, lato)
    print("Fatto. Ora: godot --headless --import, poi tools/crea_personaggi.gd")


def copia_campo(origine: Path) -> None:
    """Pezzi di case e oggetti dell'accampamento (Medieval Village MegaKit, Fantasy Props MegaKit)."""
    for nome in VILLAGGIO:
        copia_modello(origine, nome, MODELLI / "villaggio")
    for nome in OGGETTI_CAMPO:
        copia_modello(origine, nome, MODELLI / "oggetti", nome in ARMI)
    for nome in NATURA_CAMPO:
        copia_modello(origine, nome, MODELLI / "natura")
    # Le foglie del cespuglio sono rosse (autunno): le ritingiamo di verde scuro, da sempreverde nordico.
    ricolora(MODELLI / "natura" / "Leaves_TwistedTree_C.png", (0.42, 0.72, 0.5))


def ricolora(percorso: Path, colore: tuple) -> None:
    """Tiene la luminosità del canale rosso (dove sta il disegno) e la colora con `colore` (r, g, b da 0 a 1)."""
    immagine = Image.open(percorso).convert("RGBA")
    r, _g, _b, a = immagine.split()
    canali = [r.point(lambda v, k=k: int(v * k)) for k in colore]
    Image.merge("RGBA", (*canali, a)).save(percorso, optimize=True)


if __name__ == "__main__":
    main()
