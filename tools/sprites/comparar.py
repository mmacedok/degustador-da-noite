"""Prancha antes × depois do Degustador e das armas. O "antes" é lido do git (HEAD ou o commit
dado); o "depois" é o que está em arte/sprites/claude. As pernas entram por baixo do tronco, como
no jogo.

Rodar: python tools/sprites/comparar.py [commit]  ->  arte/prints/degustador-antes-depois.png
"""
import io
import json
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

RAIZ = Path(__file__).resolve().parents[2]
SPRITES = "arte/sprites/claude"
REF = sys.argv[1] if len(sys.argv) > 1 else "HEAD"
ESC = 3
VAO = 6
ROTULO_W = 230
FUNDO = (58, 36, 52, 255)
LINHA = (96, 66, 90, 255)
AMARELO = (255, 210, 63, 255)
CINZA = (222, 214, 230, 255)

ARMAS = ("pistola", "mp5k", "doze", "taco", "cano", "katana", "marreta")
ANIMS = ("andar_mp5k", "andar_sem", "pernas", "soco", "arremesso",
         "golpe_taco", "golpe_cano", "golpe_katana", "golpe_marreta",
         "tiro_pistola", "tiro_mp5k", "tiro_doze",
         "execucao_sem", "execucao_taco", "execucao_katana", "execucao_marreta", "execucao_mp5k",
         "morte_tiro", "morte_escopeta", "morte_corte", "morte_pancada")
COM_PERNAS = ("parado", "andar", "tiro", "golpe", "soco", "arremesso")


def antigo(arquivo: str) -> bytes:
    return subprocess.run(["git", "show", f"{REF}:{SPRITES}/{arquivo}"], cwd=RAIZ,
                          capture_output=True, check=True).stdout


def novo(arquivo: str) -> bytes:
    return (RAIZ / SPRITES / arquivo).read_bytes()


def quadros(ler, info: dict) -> list:
    """[(imagem, âncora x, âncora y)] de uma animação."""
    img = Image.open(io.BytesIO(ler(info["arquivo"]))).convert("RGBA")
    w, h = info["w"], info["h"]
    return [(img.crop((i * w, 0, (i + 1) * w, h)), info["ox"], info["oy"])
            for i in range(info["quadros"])]


def animacao(ler, tabela: dict, nome: str) -> list:
    """Quadros como camadas, de baixo para cima; lista vazia se a animação não existia."""
    anims = tabela["degustador"]
    if nome not in anims:
        return []
    tronco = quadros(ler, anims[nome])
    if nome.split("_")[0] not in COM_PERNAS:
        return [[t] for t in tronco]
    pernas = quadros(ler, anims["pernas" if nome.startswith("andar") else "pernas_parado"])
    return [[pernas[(2 * k) % len(pernas)], t] for k, t in enumerate(tronco)]


def tira(antes: list, depois: list) -> list:
    """Duas tiras de quadros com a mesma caixa, para antes e depois ficarem alinhados."""
    camadas = [c for q in antes + depois for c in q]
    x0 = min(-ox for _, ox, _ in camadas)
    y0 = min(-oy for _, _, oy in camadas)
    w = int(max(img.width - ox for img, ox, _ in camadas) - x0)
    h = int(max(img.height - oy for img, _, oy in camadas) - y0)
    saida = []
    for versao in (antes, depois):
        if not versao:
            saida.append(None)
            continue
        faixa = Image.new("RGBA", (len(versao) * (w + VAO), h), (0, 0, 0, 0))
        for k, quadro in enumerate(versao):
            tela = Image.new("RGBA", (w, h), (0, 0, 0, 0))
            for img, ox, oy in quadro:
                tela.alpha_composite(img, (int(-ox - x0), int(-oy - y0)))
            faixa.paste(tela, (k * (w + VAO), 0))
        saida.append(faixa.resize((faixa.width * ESC, h * ESC), Image.NEAREST))
    return saida


def main():
    t_antes = json.loads(antigo("sprites.json"))
    t_depois = json.loads(novo("sprites.json"))

    def parados(ler, tabela):
        return [animacao(ler, tabela, f"parado_{a}")[0] for a in ("sem",) + ARMAS]

    def chao(ler, tabela):
        return [[quadros(ler, tabela["armas"][a])[0]] for a in ARMAS]

    linhas = [("armas na mão", tira(parados(antigo, t_antes), parados(novo, t_depois))),
              ("armas no chão", tira(chao(antigo, t_antes), chao(novo, t_depois)))]
    linhas += [(n, tira(animacao(antigo, t_antes, n), animacao(novo, t_depois, n))) for n in ANIMS]

    largura = ROTULO_W + max(i.width for _, par in linhas for i in par if i) + 20
    altura = sum(2 * next(i.height for i in par if i) + 40 for _, par in linhas)
    tela = Image.new("RGBA", (largura, altura), FUNDO)
    d = ImageDraw.Draw(tela)
    fonte = ImageFont.truetype("arial.ttf", 20)
    y = 0
    for nome, par in linhas:
        h = next(i.height for i in par if i)
        d.line([(0, y), (largura, y)], fill=LINHA, width=2)
        d.text((14, y + 12), nome, fill=AMARELO, font=fonte)
        for k, (versao, img) in enumerate(zip(("antes", "depois"), par)):
            yy = y + 20 + k * (h + 8)
            d.text((130, yy + h // 2 - 10), versao, fill=CINZA, font=fonte)
            if img is None:
                d.text((ROTULO_W, yy + h // 2 - 10), "(não existia)", fill=CINZA, font=fonte)
            else:
                tela.alpha_composite(img, (ROTULO_W, yy))
        y += 2 * h + 40
    saida = RAIZ / "arte/prints/degustador-antes-depois.png"
    tela.convert("RGB").save(saida)
    print("ok", tela.size, saida)


if __name__ == "__main__":
    main()
