"""Prancha de comparação: cada animação do Degustador lado a lado nas versões
(gerador de imagem v2, Claude v1 32px, Claude v2 64px, Claude v3 limpa, Astra), depois inimigos e
armas no chão (Claude v1, v2 e v3). Tudo no mesmo tamanho de mundo: densidade 1 em 6x, densidade 2
em 3x. Na v3 as pernas são um sprite à parte; aqui elas aparecem por baixo do tronco.

Rodar: python tools/sprites/comparar.py  ->  arte/sprites/comparacao.png
"""
import json
from pathlib import Path

from PIL import Image, ImageDraw

RAIZ = Path(__file__).resolve().parents[2]
ARTE = RAIZ / "arte"
SPR = ARTE / "sprites"
ESC = 6  # pixels de prancha por unidade de mundo
FUNDO = (34, 29, 43, 255)
XADREZ = (42, 36, 54, 255)
AMARELO = (255, 210, 63, 255)
CINZA = (201, 194, 216, 255)
APAGADO = (120, 110, 140, 255)
LINHA = (70, 60, 90, 255)
ROTULO_W = 150
GAP = 40

v1 = json.loads((SPR / "claude_v1/sprites.json").read_text(encoding="utf-8"))
v2_64 = json.loads((SPR / "claude_v2/sprites.json").read_text(encoding="utf-8"))
v3 = json.loads((SPR / "claude/sprites.json").read_text(encoding="utf-8"))
astra = json.loads((SPR / "degustador/degustador.json").read_text(encoding="utf-8"))["animations"]
v2 = Image.open(ARTE / "estilo/degustador-cima-v2.png").convert("RGBA")

# (rótulo, anim v1, anim v2 64px, anim v3, anim do Astra, células da folha v2 [(coluna, linha, largura_em_células)])
DEGUSTADOR = [
    ("andar_mp5k", "andar_fogo", "andar_mp5k", "andar_mp5k", "andar_mp5k", [(0, 0, 1), (1, 0, 1), (2, 0, 1), (3, 0, 1)]),
    ("parado_mp5k", "parado_fogo", "parado_mp5k", "parado_mp5k", "parado_mp5k", [(4, 0, 1)]),
    ("tiro_mp5k", "tiro_fogo", "tiro_mp5k", "tiro_mp5k", "atirar_mp5k", [(5, 0, 1)]),
    ("andar_pistola", "andar_pistola", "andar_pistola", "andar_pistola", None, []),
    ("tiro_pistola", "tiro_pistola", "tiro_pistola", "tiro_pistola", None, []),
    ("andar_doze", None, "andar_doze", "andar_doze", None, []),
    ("parado_doze", "parado_doze", "parado_doze", "parado_doze", "escopeta", [(5, 1, 1)]),
    ("tiro_doze", "tiro_doze", "tiro_doze", "tiro_doze", "atirar_escopeta", []),
    ("parado_sem", "parado_sem", "parado_sem", "parado_sem", "punhos", [(0, 1, 1)]),
    ("andar_sem", "andar_sem", "andar_sem", "andar_sem", "andar", []),
    ("pernas (v3)", None, None, "pernas", None, []),
    ("soco", "soco", "soco", "soco", "soco", [(1, 1, 1)]),
    ("golpe_taco", "golpe", "golpe_taco", "golpe_taco", "taco", [(2, 1, 1), (3, 1, 1)]),
    ("golpe_cano", None, "golpe_cano", "golpe_cano", None, []),
    ("golpe_katana", None, "golpe_katana", "golpe_katana", None, []),
    ("golpe_marreta", None, "golpe_marreta", "golpe_marreta", None, []),
    ("arremesso", "arremesso", "arremesso", None, "arremesso", [(4, 1, 1)]),
    ("execucao (soco)", "execucao", "execucao", "execucao_sem", "execucao", []),
    ("execucao taco", None, None, "execucao_taco", None, []),
    ("execucao katana", None, None, "execucao_katana", None, []),
    ("execucao marreta", None, None, "execucao_marreta", None, []),
    ("execucao mp5k", None, None, "execucao_mp5k", None, []),
    ("morte tiro / costas", "morto0", "morto0", "morte_tiro", "costas", [(0, 2, 2)]),
    ("morte pancada / brucos", "morto1", "morto1", "morte_pancada", "brucos", [(2, 2, 2)]),
    ("morte escopeta / arremessado", "morto2", "morto2", "morte_escopeta", "arremessado", [(0, 3, 2)]),
    ("morte corte / lado", "morto3", "morto3", "morte_corte", "lado", [(2, 3, 2)]),
]

# (personagem, rótulo, anim v1, anim v2 64px, anim v3)
INIMIGOS = [
    ("capanga", "andar_mp5k", "andar_fogo", "andar_mp5k", "andar_mp5k"),
    ("capanga", "golpe_taco", "golpe", "golpe_taco", "golpe_taco"),
    ("capanga", "caido", "caido", "caido", "caido"),
    ("capanga", "morte tiro", "morto0", "morto0", "morte_tiro"),
    ("capanga", "morte escopeta", "morto2", "morto2", "morte_escopeta"),
    ("gado", "andar_sem", "andar_sem", "andar_sem", "andar_sem"),
    ("gado", "soco", "soco", "soco", "soco"),
    ("gado", "morte corte", "morto3", "morto3", "morte_corte"),
    ("gado", "morte pancada", "morto1", "morto1", "morte_pancada"),
    ("gigante", "parado_marreta", "parado_corpo", "parado_marreta", "parado_marreta"),
    ("gigante", "golpe_marreta", "golpe", "golpe_marreta", "golpe_marreta"),
    ("gigante", "morte tiro", "morto0", "morto0", "morte_tiro"),
    ("gigante", "morte pancada", "morto1", "morto1", "morte_pancada"),
]
ARMAS = ("pistola", "mp5k", "doze", "taco", "cano", "katana", "marreta")


def quadros(caminho: Path, w: int, h: int, n: int) -> list:
    img = Image.open(caminho).convert("RGBA")
    return [img.crop((i * w, 0, (i + 1) * w, h)) for i in range(n)]


def de_claude(pasta: str, tabela: dict, pers: str, anim) -> list:
    if anim is None:
        return []
    info = tabela[pers][anim]
    return quadros(SPR / pasta / info["arquivo"], info["w"], info["h"], info["quadros"])


def de_v3(pers: str, anim) -> list:
    """Quadros da v3; nas animações de tronco, as pernas entram por baixo (como no jogo)."""
    if anim is None:
        return []
    info = v3[pers][anim]
    tronco = quadros(SPR / "claude" / info["arquivo"], info["w"], info["h"], info["quadros"])
    em_pe = anim.split("_")[0] in ("parado", "andar", "tiro", "golpe") or anim == "soco"
    if not em_pe:
        return tronco
    perna_anim = "pernas" if anim.startswith("andar") else "pernas_parado"
    pi = v3[pers][perna_anim]
    pernas = quadros(SPR / "claude" / pi["arquivo"], pi["w"], pi["h"], pi["quadros"])
    out = []
    for k, t in enumerate(tronco):
        p = pernas[(2 * k) % len(pernas)]
        x0 = int(min(-info["ox"], -pi["ox"]))
        y0 = int(min(-info["oy"], -pi["oy"]))
        x1 = int(max(info["w"] - info["ox"], pi["w"] - pi["ox"]))
        y1 = int(max(info["h"] - info["oy"], pi["h"] - pi["oy"]))
        c = Image.new("RGBA", (x1 - x0, y1 - y0), (0, 0, 0, 0))
        c.alpha_composite(p, (int(-pi["ox"] - x0), int(-pi["oy"] - y0)))
        c.alpha_composite(t, (int(-info["ox"] - x0), int(-info["oy"] - y0)))
        out.append(c)
    return out


def de_astra(anim) -> list:
    if anim is None:
        return []
    info = astra[anim]
    return quadros(SPR / "degustador" / info["file"], *info["frame_size"], info["frames"])


def de_v2(celulas) -> list:
    out = []
    for col, lin, larg in celulas:
        cel = v2.crop((col * 256, lin * 256, (col + larg) * 256, (lin + 1) * 256))
        # a folha v2 tem fundo magenta: vira transparente
        px = cel.load()
        for y in range(cel.height):
            for x in range(cel.width):
                r, g, b, a = px[x, y]
                if r > 200 and b > 200 and g < 90:
                    px[x, y] = (0, 0, 0, 0)
        out.append(cel.resize((32 * larg, 32), Image.NEAREST))
    return out


def grupo(imgs: list, densidade: int):
    if not imgs:
        return None
    esc = ESC // densidade
    w = sum(i.width * esc + 8 for i in imgs) - 8
    h = max(i.height for i in imgs) * esc
    g = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    x = 0
    for i in imgs:
        g.alpha_composite(i.resize((i.width * esc, i.height * esc), Image.NEAREST), (x, 0))
        x += i.width * esc + 8
    return g


def secao(titulo: str, colunas: list, linhas: list) -> Image.Image:
    """linhas: [(rótulo, [grupo por coluna])] -> bloco com cabeçalho e linhas alinhadas."""
    larg = [max((gs[c].width for _, gs in linhas if gs[c]), default=120) for c in range(len(colunas))]
    xs = [ROTULO_W]
    for lw in larg[:-1]:
        xs.append(xs[-1] + lw + GAP)
    alturas = [max((g.height for g in gs if g), default=60) for _, gs in linhas]
    w = xs[-1] + larg[-1] + 20
    h = 64 + sum(a + 28 for a in alturas)
    sec = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(sec)
    d.text((10, 10), titulo, fill=AMARELO)
    for x, nome in zip(xs, colunas):
        d.text((x, 36), nome, fill=AMARELO)
    y = 60
    for (rotulo, gs), a in zip(linhas, alturas):
        d.line([(0, y - 8), (w, y - 8)], fill=LINHA)
        d.text((10, y + a // 2), rotulo, fill=CINZA)
        for x, g in zip(xs, gs):
            if g is None:
                d.text((x, y + a // 2), "(nao tem)", fill=APAGADO)
            else:
                sec.alpha_composite(g, (x, y))
        y += a + 28
    return sec


blocos = [
    secao("DEGUSTADOR", ["CODEX IMAGEM (v2)", "CLAUDE v1 (codigo, 32px)", "CLAUDE v2 (codigo, 64px)",
                         "CLAUDE v3 (limpa, 32px)", "ASTRA (codigo)"], [
        (rot, [grupo(de_v2(cels), 1),
               grupo(de_claude("claude_v1", v1, "degustador", a1), 1),
               grupo(de_claude("claude_v2", v2_64, "degustador", a2), 2),
               grupo(de_v3("degustador", a3), 1),
               grupo(de_astra(aa), 1)])
        for rot, a1, a2, a3, aa, cels in DEGUSTADOR
    ]),
    secao("INIMIGOS", ["CLAUDE v1 (codigo, 32px)", "CLAUDE v2 (codigo, 64px)", "CLAUDE v3 (limpa, 32px)"], [
        (f"{pers}/{rot}", [grupo(de_claude("claude_v1", v1, pers, a1), 1),
                           grupo(de_claude("claude_v2", v2_64, pers, a2), 2),
                           grupo(de_v3(pers, a3), 1)])
        for pers, rot, a1, a2, a3 in INIMIGOS
    ]),
    secao("ARMAS NO CHAO", ["CLAUDE v1 (codigo, 32px)", "CLAUDE v2 (codigo, 64px)", "CLAUDE v3 (limpa, 32px)"], [
        (arma, [grupo(de_claude("claude_v1", v1, "armas", arma), 1),
                grupo(de_claude("claude_v2", v2_64, "armas", arma), 2),
                grupo(de_v3("armas", arma), 1)])
        for arma in ARMAS
    ]),
]

LARG = max(b.width for b in blocos)
tela = Image.new("RGBA", (LARG, sum(b.height + 20 for b in blocos)), FUNDO)
d = ImageDraw.Draw(tela)
q = 8 * ESC
for yy in range(0, tela.height, q):
    for xx in range(0, LARG, q):
        if (xx // q + yy // q) % 2:
            d.rectangle([xx, yy, xx + q - 1, yy + q - 1], fill=XADREZ)
y = 0
for b in blocos:
    tela.alpha_composite(b, (0, y))
    y += b.height + 20
tela.save(SPR / "comparacao.png")
print("ok", tela.size)
