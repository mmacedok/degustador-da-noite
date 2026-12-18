"""Figurantes (clientes, jogadores de LoL, executivos) e o corpo do RIAN: recolore sprites prontos.

Uso: python tools/sprites/civis.py   (depois de claude_sprites.py)
"""
import colorsys, json, shutil
from pathlib import Path

from PIL import Image

BASE = Path(__file__).resolve().parents[2] / "arte/sprites"
VEM, SAI = BASE / "claude", BASE / "civis"
CAMISAS = {"civil-0": (150, 230, 30), "civil-1": (30, 90, 250), "civil-2": (250, 30, 130), "civil-3": (30, 170, 170), "executivo": (36, 42, 74)}


def pintar(img, regra):
    img = img.convert("RGBA"); px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a: px[x, y] = (*regra(r, g, b), a)
    return img


def camisa(cor):
    def regra(r, g, b):
        h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        return tuple(round(c * min(1, v * 1.05)) for c in cor) if s < .25 and v > .45 else (r, g, b)
    return regra


def rian(r, g, b):
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    return tuple(round(c * min(1, v * 1.5)) for c in (214, 112, 48)) if .2 < h < .45 and s > .1 else (r, g, b)


dados = json.loads((VEM / "sprites.json").read_text(encoding="utf8")); saida = {}
if SAI.exists(): shutil.rmtree(SAI)
tarefas = [(n, "gado", camisa(c), dados["gado"]) for n, c in CAMISAS.items()]
tarefas.append(("rian", "gigante", rian, [a for a in dados["gigante"] if a.startswith(("morte", "pernas"))]))
for nome, de, regra, anims in tarefas:
    (SAI / nome).mkdir(parents=True); saida[nome] = {}
    for anim in anims:
        info = dict(dados[de][anim]); destino = f"{nome}/{anim}.png"
        pintar(Image.open(VEM / info["arquivo"]), regra).save(SAI / destino)
        saida[nome][anim] = {**info, "arquivo": destino}
(SAI / "sprites.json").write_text(json.dumps(saida, indent=1), encoding="utf8")
