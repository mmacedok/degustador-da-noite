"""O Degustador da Noite visto de cima: tronco por arma, pernas, execuções e mortes.

Capacete verde de orelhas com óculos de aviador, barba, traje cinza de morcego remendado, capa azul
escura rasgada, luvas compridas e botas marrons. Luz vinda do alto à esquerda. Cabeça, mãos, botas e
detalhes são desenhos à mão (Mapa); tronco, braços e capa são formas, para poderem se mexer.
"""
from __future__ import annotations

import math
import random
from dataclasses import dataclass, replace

import numpy as np

from claude_armas import ALCANCE, APOIO, CORPO, FOGO, arma_mao, ponta_arma
from pixel import (TINTA, Mapa, Quadro, capsula, carimbo, circulo, cor, elipse, gira, linha, mistura, ret,
                   soma, superelipse)


def _tons(*hexa: str) -> list:
    return [cor(h) for h in hexa]


# cada material: sombra, meio, luz, brilho
TRAJE = _tons("474c62", "737a90", "9ea6ba", "d4d9e6")
CAPA = _tons("121833", "22305c", "354a84", "6a88cc")
LUVA = _tons("23273a", "3f4766", "6c78a4", "c2ccea")
CALCA = _tons("2f3242", "474b5e", "666b80", "8a90a6")
BOTA = _tons("3a220e", "603a1a", "8c5c30", "c08e58")
CINTO = _tons("8a5a10", "d29622", "ffd253", "fff2b0")
FORRO = _tons("31184c", "4c2874", "6e3ea0", "9a66cc")

SANGUE_ESC = cor("76060f")
SANGUE = cor("c8101c")
SANGUE_LUZ = cor("f4343c")
CARNE = cor("e06a78")
OSSO = cor("f2e8d8")

LEG = {
    "k": TINTA,
    # capacete
    "H": cor("33481a"), "h": cor("577826"), "j": cor("80a638"), "J": cor("c0dc6c"),
    "e": cor("a8643c"), "E": cor("e2a878"),
    # óculos e correia
    "m": cor("6c2414"), "M": cor("b8432a"), "N": cor("ee7a4c"),
    "g": cor("4f8cb8"), "G": cor("a4d8f0"), "w": cor("ffffff"),
    "s": cor("3a2212"), "S": cor("6c4624"),
    # folhas no topo
    "f": cor("3d6a18"), "F": cor("6eb02c"), "z": cor("b8ec5c"),
    # pele, barba e cabelo
    "p": cor("d89c72"), "P": cor("a86a46"), "n": cor("442612"), "o": cor("74482a"),
    "1": cor("281810"), "2": cor("4e321e"), "r": cor("5c1416"),
    # luva
    "K": LUVA[0], "B": LUVA[1], "L": LUVA[2], "W": LUVA[3],
    # bota
    "3": BOTA[0], "4": BOTA[1], "5": BOTA[2], "6": BOTA[3], "7": cor("1c1208"),
    # remendo
    "t": cor("8a6844"), "T": cor("bd9a6a"),
    "x": cor("14141e"),
}


def _m(linhas: list, ancora: tuple | None = None) -> Mapa:
    return Mapa(linhas, LEG, ancora)


# ---------------------------------------------------------------- desenhos à mão (todos virados para +x)

ORELHA = _m([         # a de cima; a de baixo é o espelho
    "jj....",
    "jEj...",
    "hEEj..",
    ".hEEj.",
    "..hEej",
    "...hhh",
], (4.0, 5.0))
FOLHAS = _m([
    "..z..",
    "F.zF.",
    "fFFzz",
    ".fFF.",
    "f.f..",
], (2.5, 2.5))
OCULOS = _m([         # aro vermelho, lentes com brilho e a ponte no meio
    ".NNm",
    "NwGm",
    "MGgm",
    "Mggm",
    "smm.",
    "sNNm",
    "NwGm",
    "MGgm",
    "Mggm",
    ".mm.",
], (2.0, 5.0))
NARIZ = _m(["p.", "Pn", "Pn", "n."], (1.0, 2.0))


ROSTO = _m([          # de barriga para cima: barba perto do peito, cabelo no alto
    "...nnpp11..",
    "..nnnppp111",
    ".nnopkkk111",
    ".noppkgk211",
    "nnpppkkkp22",
    "nrrpPPpkp22",
    "nnpppkkkp21",
    ".noppkgk211",
    ".nnopkkk111",
    "..nnnppp111",
    "...nnpp11..",
], (5.5, 5.5))
NUCA = _m([           # de bruços: nuca, cabelo e orelhas
    "....pP.....",
    "...11111...",
    "..11122111.",
    ".P111222111",
    "pP111122211",
    "pP111111111",
    "pP111112211",
    ".P111222111",
    "..11122111.",
    "...11111...",
    "....pP.....",
], (5.5, 5.5))

MAO_PUNHO = _m([
    ".BLL.",
    "KBLLW",
    "KBBkk",
    "KBLLW",
    ".KBB.",
], (2.5, 2.5))
MAO_ALTA = _m([       # erguida, mais perto da câmera
    ".BLLL..",
    "KBBLLW.",
    "KBBkkkL",
    "KBBLLLW",
    "KBBkkkL",
    "KKBLLW.",
    ".KKKB..",
], (3.5, 3.5))
MAO_ABERTA = _m([     # dedos soltos e polegar de lado
    ".BLL..",
    "KBLLLW",
    "KBLLk.",
    "KBLLLW",
    "KBBLk.",
    ".KBLLW",
    "..BL..",
    "...BL.",
], (2.5, 3.5))

BOTA_PE = _m([
    ".4555.",
    "345566",
    "344556",
    ".3344.",
], (2.5, 2.0))
BOTA_NO_AR = _m([
    ".45555.",
    "3455666",
    "3445566",
    "3344556",
    ".33344.",
], (3.0, 2.5))
BOTA_CAIDA = _m([     # deitada de lado: sola à mostra
    ".44555...",
    "3445556..",
    "344555677",
    "334455677",
    ".33344677",
    "...333.7.",
], (2.0, 3.0))

REMENDO = _m(["tkT", "TTk", "kTt"])
REMENDO_CAPA = _m([
    "k.k",
    "ttt",
    "ktk",
])
MORCEGO = _m([        # emblema do peito, orelhas para o lado da cabeça
    "....x.",
    "...xx.",
    ".xxxx.",
    "xxxxx.",
    ".xxxxx",
    "xxxxx.",
    ".xxxxx",
    "xxxxx.",
    ".xxxx.",
    "...xx.",
    "....x.",
], (2.5, 5.5))


def sobre_o_corpo(q: Quadro, p) -> None:
    """Compõe sem contorno e só onde já há desenho (remendos, feridas, sangue)."""
    p.m &= (q.idx != 0) & (q.idx != TINTA)
    q.compor(p, None)


# ---------------------------------------------------------------- peças do tronco

def braco(q: Quadro, ombro, mao, lado: int) -> float:
    """Manga e luva comprida com aletas; o cotovelo abre para fora. Devolve o ângulo do antebraço."""
    dx, dy = mao[0] - ombro[0], mao[1] - ombro[1]
    comp = math.hypot(dx, dy) or 1.0
    nx, ny = -dy / comp, dx / comp
    if ny * lado < 0:
        nx, ny = -nx, -ny
    abre = max(0.0, 11.0 - comp) * 0.42 + 0.4
    cot = (ombro[0] + dx * 0.48 + nx * abre, ombro[1] + dy * 0.48 + ny * abre)
    U, V = q.uv()
    b = q.peca().add(capsula(U, V, ombro, cot, 2.2, 1.8) | capsula(U, V, cot, mao, 1.8, 1.5), TRAJE[1])
    b.pinta(capsula(U, V, soma(ombro, (0, -1.0)), soma(cot, (0, -0.9)), 0.6), TRAJE[2])
    b.pinta(circulo(U, V, ombro[0], ombro[1], 2.0), TRAJE[2])                  # ombreira
    b.pinta(circulo(U, V, ombro[0] + 0.3, ombro[1] - 0.8, 1.1), TRAJE[3])
    punho0 = mistura(cot, mao, 0.18)
    b.pinta(capsula(U, V, punho0, mao, 1.9), LUVA[1])
    b.pinta(capsula(U, V, soma(punho0, (0, -0.8)), soma(mao, (0, -0.8)), 0.55), LUVA[2])
    b.pinta(capsula(U, V, punho0, soma(punho0, (dx / comp * 0.8, dy / comp * 0.8)), 1.9)
            & ~capsula(U, V, punho0, mao, 0.5), LUVA[3])
    for k in (0.3, 0.62):       # aletas no lado de fora
        base = mistura(cot, mao, k)
        b.add(capsula(U, V, soma(base, (nx, ny), 1.2), soma(base, (nx - dx / comp, ny - dy / comp), 1.9), 0.5), LUVA[2])
    q.compor(b)
    return math.atan2(mao[1] - cot[1], mao[0] - cot[0])


def torso(q: Quadro, o, giro: float, peito: float = 0.0) -> None:
    U, V = q.uv(o, giro)
    c = q.peca().add(superelipse(U, V, -0.4, 0, 4.8 + peito * 0.5, 10.2 + peito, 2.6), TRAJE[1])
    c.pinta(U < -2.4, TRAJE[0])
    for lado in (-1, 1):
        c.pinta(elipse(U, V, 0.6, 7.4 * lado, 3.0, 2.6), TRAJE[2])
    c.pinta(elipse(U, V, 1.4, -7.8, 1.6, 1.8), TRAJE[3])
    c.pinta(elipse(U, V, 2.0, 7.4, 0.8, 1.4), TRAJE[3])
    c.pinta(elipse(U, V, 1.6, 0, 5.4, 7.0) & ~elipse(U, V, 1.6, 0, 4.4, 6.2), TRAJE[0])
    c.aro(TRAJE[0], V > 4.0)
    q.compor(c)
    sobre_o_corpo(q, carimbo(q, REMENDO, gira((-1.4, 8.6 + peito), giro, o), giro))


def capa(q: Quadro, o, giro: float, fase: float = 0.0, vento: float = 0.0, abre: float = 0.0) -> None:
    """Capa presa na gola, com a barra rasgada ondulando (vento) e se abrindo nos golpes (abre)."""
    barra = [(-6.4, -8.2), (-8.8, -7.4), (-11.0, -5.4), (-9.4, -4.2), (-12.2, -2.8), (-10.0, -1.2), (-12.6, 1.0),
             (-10.4, 2.2), (-11.6, 4.4), (-9.8, 4.8), (-10.4, 7.0), (-7.8, 7.8), (-5.8, 8.2)]
    amp = 0.3 + vento * 0.9
    pts = [(-1.6, -3.6), (-3.0, -4.8), (-4.0, -6.6), (-4.8, -8.0)]
    for i, (u, v) in enumerate(barra):
        peso = min(1.0, -u / 12.0)
        pts.append((u * (1.0 - 0.08 * vento) - 1.6 * abre * peso + math.cos(fase + i * 0.7) * amp * 0.5 * peso,
                    v * (1.0 + 0.28 * abre * peso) + math.sin(fase + i * 1.2) * amp * peso))
    pts += [(-4.8, 8.0), (-4.0, 6.6), (-3.0, 4.8), (-1.6, 3.6), (-2.8, 0.0)]
    U, V = q.uv(o, giro)
    c = q.peca().add(q.poli(pts, o, giro), CAPA[1])
    b = math.sin(fase) * amp * 0.8
    # poucas massas grandes: ombro de cima na luz, lado de baixo na sombra e duas pregas
    c.pinta(q.poli([(-3.0, -5.4), (-5.6, -8.0), (-11.0, -6.0 + b), (-8.0, -4.2)], o, giro), CAPA[2])
    c.pinta(q.poli([(-3.0, 2.4), (-13.0, 3.4 + b), (-12.0, 9.0), (-3.0, 9.0)], o, giro), CAPA[0])
    for a, meio, fim in (((-5.0, -2.2), (-8.6, -2.8 + b * 0.5), (-13.4, -2.8 + b)),
                         ((-5.0, 1.8), (-8.0, 2.6 + b * 0.5), (-12.0, 4.2 + b))):
        c.pinta(linha(U, V, [soma(a, (0, 1.1)), soma(meio, (0, 1.1)), soma(fim, (0, 1.1))], 0.6), CAPA[0])
        c.pinta(linha(U, V, [a, meio, fim], 0.55), CAPA[2])
    c.aro(CAPA[3], (V < -3.0) | ((U > -4.0) & (V < 1.0)))
    q.compor(c)
    sobre_o_corpo(q, carimbo(q, REMENDO_CAPA, gira((-9.2, -2.4 + b * 0.5), giro, o), giro))


def cabeca(q: Quadro, pos, ang: float = 0.0, caido: bool = False) -> None:
    """Capacete de orelhas visto de cima. caido: rachado, com uma lente quebrada."""
    if abs(ang) < 0.06:
        ang = 0.0
        pos = (math.floor(pos[0] + 0.5), math.floor(pos[1] + 0.5))
    for lado in (-1, 1):
        q.compor(carimbo(q, ORELHA, gira((-2.6, 5.6 * lado), ang, pos), ang, espelha=lado > 0))
    q.compor(carimbo(q, NARIZ, gira((7.8, 0.0), ang, pos), ang))
    U, V = q.uv(pos, ang)
    c = q.peca().add(circulo(U, V, -0.5, 0.0, 6.0), LEG["h"])
    c.pinta(circulo(U, V, -1.4, -1.4, 3.8), LEG["j"])
    c.pinta(circulo(U, V, -1.6, -2.8, 1.4), LEG["J"])
    c.aro(LEG["H"])
    c.aro(LEG["j"], (U + V < -3.0))
    c.pinta(ret(U, V, 2.6, 4.0, -8, 8), LEG["s"])
    c.pinta(ret(U, V, 2.6, 4.0, -4.6, -1.0), LEG["S"])
    q.compor(c)
    sobre_o_corpo(q, carimbo(q, FOLHAS, gira((-2.0, 0.6), ang, pos), ang))
    q.compor(carimbo(q, OCULOS, gira((5.6, 0.0), ang, pos), ang))
    if caido:
        U, V = q.uv(pos, ang)
        racha = q.peca().add(linha(U, V, [(-4.6, -2.6), (-2.0, -1.0), (-1.6, 1.6), (1.4, 2.2), (2.8, 4.4)], 0.5), TINTA)
        racha.add(linha(U, V, [(-2.0, -2.0), (-0.8, -0.8), (-0.6, 0.8)], 0.45), LEG["J"])
        racha.add(circulo(U, V, 5.4, 2.6, 1.2), TINTA)
        sobre_o_corpo(q, racha)


def mao(q: Quadro, pos, ang: float, lado: int, mapa: Mapa = MAO_PUNHO, sujo: float = 0.0) -> None:
    q.compor(carimbo(q, mapa, pos, ang, espelha=lado < 0))
    if sujo > 0:
        U, V = q.uv(pos)
        sobre_o_corpo(q, q.peca().add(circulo(U, V, 1.2, 0.6 * lado, 0.9 * sujo) | circulo(U, V, -0.6, -lado, 0.7 * sujo),
                                      SANGUE))


# ---------------------------------------------------------------- efeitos

RASTRO = [cor("ffffff58"), cor("ffffffa0"), cor("fffffff0")]
CLARAO = [cor("ff7a10"), cor("ffc02a"), cor("fff29a"), cor("ffffff")]


def rastro(q: Quadro, centro, a0: float, a1: float, r0: float, r1: float) -> None:
    """Meia-lua do golpe: nasce fina no ângulo a0 e engrossa até a lâmina em a1."""
    U, V = q.uv(centro)
    giro = 1.0 if a1 >= a0 else -1.0
    total = abs(a1 - a0) or 1e-6
    t = (np.arctan2(V, U) - a0) * giro % math.tau / total
    d = np.hypot(U, V)
    dentro = (t >= 0) & (t <= 1) & (d <= r1) & (d >= r1 - (r1 - r0) * (0.15 + 0.85 * t))
    p = q.peca().add(dentro, RASTRO[0])
    p.pinta(d > r1 - (r1 - r0) * 0.6 * t, RASTRO[1])
    p.pinta((d > r1 - 2.4 * t) & (t > 0.3), RASTRO[2])
    q.compor(p, None)


def clarao(q: Quadro, pos, ang: float, tam: float, variante: int = 0) -> None:
    U, V = q.uv(pos, ang)
    a, b = (1.0, 0.7) if variante % 2 == 0 else (0.75, 1.0)
    tam *= 1.15
    fora = q.peca().add(q.poli([(-0.4 * tam, -1.3 * tam), (1.4 * tam, -3.6 * tam * b), (2.1 * tam, -1.3 * tam),
                                (7.4 * tam * a, -1.4 * tam), (3.6 * tam, 0), (7.4 * tam * b, 1.6 * tam),
                                (2.1 * tam, 1.3 * tam), (1.4 * tam, 3.6 * tam * a), (-0.4 * tam, 1.3 * tam)], pos, ang),
                        CLARAO[0])
    fora.pinta(elipse(U, V, 2.0 * tam, 0, 3.0 * tam, 1.6 * tam), CLARAO[1])
    fora.pinta(elipse(U, V, 1.6 * tam, 0, 2.2 * tam, 1.0 * tam), CLARAO[2])
    fora.pinta(elipse(U, V, 1.0 * tam, 0, 1.2 * tam, 0.7 * tam), CLARAO[3])
    for k, (du, dv) in enumerate(((8.4, -2.8), (6.6, 3.4), (9.6, 0.6))):
        if (k + variante) % 3:
            fora.add(circulo(U, V, du * tam, dv * tam, 0.6), CLARAO[2])
    q.compor(fora, None)


def estouro(q: Quadro, alvo, tam: float, semente: int) -> None:
    """Impacto: estrela de traços claros e sangue espirrando."""
    U, V = q.uv()
    rnd = random.Random(semente)
    e = q.peca()
    for k in range(9):
        a = math.tau * k / 9 + rnd.uniform(-0.2, 0.2)
        d = (math.cos(a), math.sin(a))
        r0, r1 = 4.2 * tam, rnd.uniform(6.5, 9.0) * tam
        e.add(capsula(U, V, soma(alvo, d, r0), soma(alvo, d, r1), 0.75, 0.3), CLARAO[2])
    q.compor(e, None)
    nucleo = q.peca().add(circulo(U, V, alvo[0], alvo[1], 2.4 * tam), CLARAO[1])
    nucleo.pinta(circulo(U, V, alvo[0], alvo[1], 1.4 * tam), CLARAO[3])
    q.compor(nucleo, None)
    salpicos(q, alvo, semente + 1, int(12 * tam), (4.0, 11.0 * tam))


def salpicos(q: Quadro, origem, semente: int, n: int, alcance: tuple, ang: float = 0.0, abertura: float = math.pi) -> None:
    """Gotas no ar, alongadas na direção do voo."""
    U, V = q.uv()
    rnd = random.Random(semente)
    p = q.peca()
    for _ in range(n):
        a = ang + rnd.uniform(-abertura, abertura)
        d = (math.cos(a), math.sin(a))
        c = soma(origem, d, rnd.uniform(*alcance))
        r = rnd.uniform(0.5, 1.2)
        p.add(capsula(U, V, c, soma(c, d, -rnd.uniform(0.5, 2.4)), r, 0.35), SANGUE if rnd.random() < 0.75 else SANGUE_LUZ)
    q.compor(p, "fora")


# ---------------------------------------------------------------- em pé

@dataclass
class Pose:
    d: tuple = (6.4, 7.0)          # mão direita
    e: tuple = (6.4, -7.0)         # mão esquerda
    arma: str | None = None
    arma_o: tuple = (0.0, 0.0)     # onde a direita segura
    arma_ang: float = 0.0
    apoio: bool = False            # esquerda no apoio da arma de fogo
    duas: float = 0.0              # esquerda no cabo da arma de corpo, a esta distância atrás
    giro: float = 0.0              # ombros
    peito: float = 0.0             # respiração
    fase: float = 0.0              # ondulação da capa
    vento: float = 0.0
    abre: float = 0.0
    recuo: float = 0.0
    cab: tuple = (0.0, 0.0)
    clarao: float = 0.0
    variante: int = 0
    coice: bool = False
    bomba: float = 0.0
    cartucho: tuple | None = None
    rastro: tuple | None = None    # (a0, a1, r0, r1) em torno do corpo


OMBRO_V = 7.2


def em_pe(ps: Pose) -> Quadro:
    q = Quadro(112, 112)
    o = (-ps.recuo * 0.6, 0.0)
    tranco = (-ps.recuo, 0.0)
    if ps.rastro:
        rastro(q, (1.0, 0.0), *ps.rastro)
    d, e = soma(ps.d, tranco), soma(ps.e, tranco)
    arma_o = soma(ps.arma_o, tranco)
    ang_d = ang_e = None
    if ps.arma in FOGO:
        d = arma_o
        ang_d = ps.arma_ang
        if ps.apoio:
            ax, ay = APOIO[ps.arma]
            e = gira((ax + (ps.bomba if ps.arma == "doze" else 0.0), ay), ps.arma_ang, arma_o)
            ang_e = ps.arma_ang
    elif ps.arma in CORPO:
        d = arma_o
        ang_d = ps.arma_ang
        if ps.duas:
            e = gira((-ps.duas, 0.0), ps.arma_ang, arma_o)
            ang_e = ps.arma_ang
    ombro_e = gira((0.0, -OMBRO_V), ps.giro, o)
    ombro_d = gira((0.0, OMBRO_V), ps.giro, o)
    torso(q, o, ps.giro, ps.peito)
    a_e = braco(q, ombro_e, e, -1)
    a_d = braco(q, ombro_d, d, 1)
    capa(q, o, ps.giro * 0.7, ps.fase, ps.vento, ps.abre)
    apoiada = ps.arma in FOGO and ps.apoio
    if apoiada:
        mao(q, e, ang_e, -1)
    if ps.arma:
        q.compor(arma_mao(q, ps.arma, arma_o, ps.arma_ang, ps.bomba, coice=ps.coice))
    if not apoiada:
        mao(q, e, ang_e if ang_e is not None else a_e * 0.5, -1)
    mao(q, d, ang_d if ang_d is not None else a_d * 0.5, 1, MAO_PUNHO)
    cabeca(q, soma(o, (1.5 + ps.cab[0], ps.cab[1])), ps.giro * 0.45)
    if ps.cartucho:
        U, V = q.uv(ps.cartucho)
        c = q.peca().add(ret(U, V, -1.5, 1.5, -1.0, 1.0), cor("e0313c"))
        c.pinta(ret(U, V, -1.5, -0.5, -1.0, 1.0), CINTO[2])
        q.compor(c)
    if ps.clarao and ps.arma in FOGO:
        clarao(q, ponta_arma(ps.arma, arma_o, ps.arma_ang), ps.arma_ang, ps.clarao, ps.variante)
    return q


PEGADA = {"pistola": ((11.0, 0.5), 0.0), "mp5k": ((8.5, 3.0), 0.1), "doze": ((6.0, 3.5), 0.18)}  # mão e ombros
DESCANSO = {  # mão direita, ângulo da arma, distância da segunda mão
    "taco": ((4.5, 8.0), 2.82, 0.0),
    "cano": ((4.5, 8.0), 2.82, 0.0),
    "katana": ((8.0, 4.0), 0.4, 3.0),
    "marreta": ((5.5, 7.6), -0.5, 5.0),
}
GOLPE = {  # ângulos da arma em graus, quadro do impacto, fps, raio da pegada, segunda mão
    "taco": ([98, 124, 142, 32, -48, -100, -124, -120, -108, -96], 3, 32, 8.0, 3.2),
    "cano": ([98, 124, 142, 32, -48, -100, -124, -120, -108, -96], 3, 32, 8.0, 3.2),
    "katana": ([115, 138, 0, -72, -116, -130, -124, -112], 2, 32, 8.0, 3.0),
    "marreta": ([-40, 16, 80, 122, 140, 152, 36, -34, -76, -100, -106, -96], 6, 22, 7.6, 6.0),
}


def pose_base(arma: str | None) -> Pose:
    if arma is None:
        return Pose()
    if arma in FOGO:
        o, giro = PEGADA[arma]
        return Pose(arma=arma, arma_o=o, apoio=True, giro=giro)
    o, ang, duas = DESCANSO[arma]
    return Pose(arma=arma, arma_o=o, arma_ang=ang, duas=duas, e=(6.2, -7.4))


def pose_parada(arma: str | None, k: int) -> Pose:
    base = pose_base(arma)
    r = (0.0, 0.0, 0.3, 0.6, 0.8, 0.6, 0.3, 0.0)[k]
    return replace(base, peito=r * 0.6, fase=math.tau * k / 8, d=soma(base.d, (-r * 0.6, r * 0.4)),
                   e=soma(base.e, (-r * 0.6, -r * 0.4)))


def pose_andando(arma: str | None, k: int) -> Pose:
    base = pose_base(arma)
    fase = math.tau * k / 8
    s = math.sin(fase)
    ps = replace(base, fase=fase * 1.0, vento=1.0, cab=(0.6 * abs(s) - 0.3, 0.5 * s))
    if arma is None:
        return replace(ps, d=(6.0 - 3.8 * s, 7.4), e=(6.0 + 3.8 * s, -7.4), giro=0.1 * s)
    if arma in FOGO:
        return replace(ps, arma_o=soma(base.arma_o, (0.5 * math.cos(fase * 2), 0.6 * s)), giro=base.giro + 0.05 * s)
    return replace(ps, arma_o=soma(base.arma_o, (0.8 * s, 0.0)), arma_ang=base.arma_ang + 0.07 * s, giro=0.07 * s,
                   e=soma(base.e, (2.6 * s, 0.0)))


def poses_soco() -> list:
    trilha = [  # direita, esquerda, ombros, avanço da cabeça
        ((6.4, 6.6), (7.6, -6.0), 0.04, 0.0),
        ((1.0, 9.2), (8.4, -5.2), 0.22, -0.4),
        ((-1.6, 9.6), (8.8, -5.0), 0.34, -0.6),
        ((16.0, 2.0), (4.6, -7.6), -0.46, 1.6),
        ((15.4, 2.2), (4.6, -7.6), -0.42, 1.3),
        ((11.5, 4.2), (5.4, -7.2), -0.24, 0.6),
        ((8.4, 6.0), (6.6, -6.8), -0.08, 0.2),
        ((6.4, 6.8), (7.0, -6.6), 0.0, 0.0),
    ]
    out = []
    for i, (d, e, giro, cab) in enumerate(trilha):
        out.append(Pose(d=d, e=e, giro=giro, cab=(cab, 0.0), vento=0.5, fase=i * 0.8, abre=0.7 if i in (3, 4) else 0.0,
                        rastro=(1.3, 0.04, 11.0, 18.5) if i == 3 else None))
    return out


def poses_arremesso() -> list:
    trilha = [((-3.0, 10.0), 0.36, -0.5, None), ((5.0, 11.4), 0.1, 0.0, (2.7, 1.2, 10.0, 17.0)),
              ((15.0, 3.6), -0.3, 1.4, (1.7, 0.2, 10.0, 19.0)), ((13.0, -3.0), -0.46, 1.2, (0.6, -0.3, 11.0, 16.0)),
              ((10.5, -2.0), -0.34, 0.6, None), ((8.0, 4.0), -0.14, 0.2, None), ((6.6, 7.0), 0.0, 0.0, None)]
    return [Pose(d=d, e=(7.4 if g > 0 else 4.6, -7.2), giro=g, cab=(cab, 0.0), fase=i * 0.9, vento=0.8,
                 abre=0.8 if i in (2, 3) else 0.0, rastro=r) for i, (d, g, cab, r) in enumerate(trilha)]


def poses_tiro(arma: str) -> list:
    base = pose_base(arma)
    if arma == "pistola":
        return [replace(base, clarao=1.0, recuo=1.8, coice=True), replace(base, clarao=0.55, recuo=1.3, coice=True, variante=1),
                replace(base, recuo=0.7), replace(base, recuo=0.25)]
    if arma == "mp5k":
        return [replace(base, clarao=1.1, recuo=1.4), replace(base, clarao=0.7, recuo=0.8, variante=1),
                replace(base, recuo=0.3)]
    out = [replace(base, clarao=1.55, recuo=2.8, cab=(-0.8, 0.0), abre=0.8),
           replace(base, clarao=0.9, recuo=2.4, cab=(-0.6, 0.0), abre=0.6, variante=1),
           replace(base, recuo=1.6, abre=0.3), replace(base, recuo=0.7)]
    for b, cartucho in ((-1.5, None), (-3.2, None), (-3.8, (5.0, 8.5)), (-2.4, (2.5, 11.5)), (-1.0, (0.0, 14.0))):
        out.append(replace(base, bomba=b, cartucho=cartucho, recuo=0.3))
    return out + [base] * 4


def poses_golpe(arma: str) -> list:
    angs, _, _, raio, duas = GOLPE[arma]
    out = []
    for i, a in enumerate(angs):
        ar = math.radians(a)
        pega = gira((raio, 0.0), ar, (1.0, 0.0))
        r = None
        if i and abs(angs[i - 1] - a) > 30:
            r = (math.radians(angs[i - 1]), ar, raio + ALCANCE[arma] * 0.4, raio + ALCANCE[arma] + 1.0)
        out.append(Pose(arma=arma, arma_o=pega, arma_ang=ar, duas=duas, giro=-ar * 0.2, fase=ar * 1.5, vento=0.8,
                        abre=0.9 if r else 0.2, e=(5.0, -7.4), rastro=r,
                        cab=(0.8 * math.cos(ar), 0.6 * math.sin(ar))))
    return out


# ---------------------------------------------------------------- pernas (sprite separado, por baixo)

def pernas(fase: float | None) -> Quadro:
    q = Quadro(64, 64)
    U, V = q.uv()
    for lado in (-1, 1):
        if fase is None:
            pe_u, no_ar = 0.8, False
        else:
            pe_u = 10.5 * math.sin(fase) * -lado
            no_ar = math.cos(fase) * -lado > 0.2
        pe = (pe_u, 5.0 * lado)
        joelho = (pe_u * 0.45 + 0.6, 4.6 * lado)
        perna = q.peca().add(capsula(U, V, (-0.5, 3.4 * lado), joelho, 2.3, 2.0)
                             | capsula(U, V, joelho, pe, 2.0, 1.6), CALCA[1])
        perna.pinta(capsula(U, V, (0.0, 3.0 * lado - 0.8), soma(pe, (0, -0.7)), 0.5), CALCA[2])
        perna.pinta(circulo(U, V, joelho[0] + 0.3, joelho[1], 1.1), LUVA[2])   # joelheira
        q.compor(perna)
        q.compor(carimbo(q, BOTA_NO_AR if no_ar else BOTA_PE, (pe_u + 1.2, 5.0 * lado), espelha=lado < 0))
    return q


# ---------------------------------------------------------------- execução (de joelhos sobre a vítima)

@dataclass
class Exec:
    e: tuple = (6.0, -4.6)
    d: tuple = (6.0, 4.6)
    alta_e: bool = False
    alta_d: bool = False
    arma_o: tuple | None = None
    arma_ang: float = 0.0
    escorco: float = 1.0
    sobre: bool = False        # mãos e arma acima da cabeça
    duas: float = 0.0
    curva: float = 0.0         # quanto o tronco se joga para a frente
    abre: float = 0.0
    impacto: float = 0.0       # tamanho do estouro
    clarao: float = 0.0
    sangue: float = 0.0        # sangue já nas luvas e na arma
    jorro: int = 0             # gotas voando depois do golpe


def exec_soco() -> list:
    return [
        Exec(e=(9.0, -2.6), d=(2.0, 8.0), alta_d=True),
        Exec(e=(9.0, -2.6), d=(-1.0, 7.4), alta_d=True, curva=-0.8),
        Exec(e=(9.0, -3.2), d=(13.0, 0.4), curva=2.2, abre=1.0, impacto=0.85),
        Exec(e=(9.0, -3.2), d=(11.0, 1.4), curva=1.4, abre=0.6, sangue=0.6, jorro=6),
        Exec(e=(2.0, -8.0), d=(9.0, 3.0), alta_e=True, sangue=0.6),
        Exec(e=(-1.0, -7.4), d=(9.0, 3.0), alta_e=True, curva=-0.8, sangue=0.6),
        Exec(e=(13.0, -0.4), d=(9.0, 3.2), curva=2.2, abre=1.0, impacto=0.95, sangue=0.6),
        Exec(e=(11.0, -1.4), d=(9.0, 3.2), curva=1.4, abre=0.6, sangue=0.9, jorro=7),
        Exec(e=(3.0, -3.0), d=(3.0, 3.0), alta_e=True, alta_d=True, sangue=0.9),
        Exec(e=(-0.6, -2.6), d=(-0.6, 2.6), alta_e=True, alta_d=True, sobre=True, curva=-1.4, sangue=0.9),
        Exec(e=(12.6, -1.8), d=(12.6, 1.8), curva=3.0, abre=1.5, impacto=1.25, sangue=1.0),
        Exec(e=(10.6, -2.2), d=(10.6, 2.2), curva=2.0, abre=0.8, sangue=1.2, jorro=10),
    ]


def _exec_arma(quadros: list, duas: float) -> list:
    return [Exec(arma_o=o, arma_ang=a, escorco=esc, sobre=sob, duas=duas, **extra) for o, a, esc, sob, extra in quadros]


def exec_taco() -> list:
    return _exec_arma([
        ((5.0, 3.0), 0.5, 1, False, {}), ((3.5, 3.0), 1.6, 0.85, False, {}),
        ((1.5, 2.0), 2.8, 0.6, True, {"curva": -0.6}), ((0.0, 1.4), 3.05, 0.45, True, {"curva": -1.4}),
        ((0.0, 1.4), 3.1, 0.5, True, {"curva": -1.6}), ((4.5, 0.8), 0.3, 0.35, True, {"curva": 0.8, "abre": 0.6}),
        ((8.0, 0.4), 0.05, 0.72, False, {"curva": 2.6, "abre": 1.4, "impacto": 1.15}),
        ((7.6, 0.6), 0.12, 0.78, False, {"curva": 2.0, "abre": 0.9, "sangue": 1.0, "jorro": 9}),
        ((5.5, 1.4), 0.7, 0.75, False, {"curva": 0.8, "sangue": 1.0, "jorro": 3}),
        ((5.5, 2.4), 0.45, 0.9, False, {"sangue": 1.0}), ((5.0, 3.0), 0.5, 1, False, {"sangue": 1.0}),
    ], 3.2)


def exec_katana() -> list:
    return _exec_arma([
        ((5.0, 3.0), 0.5, 1, False, {}), ((3.5, 2.2), 0.3, 0.7, True, {}),
        ((2.0, 1.4), -0.22, 0.62, True, {"curva": -0.8}), ((1.0, 1.2), -0.3, 0.6, True, {"curva": -1.4}),
        ((4.5, 0.6), -0.1, 0.55, True, {"curva": 0.6, "abre": 0.5}),
        ((9.0, 0.0), 0.0, 0.36, False, {"curva": 2.6, "abre": 1.3, "impacto": 0.9}),
        ((8.8, 0.3), 0.22, 0.36, False, {"curva": 2.6, "abre": 0.9, "sangue": 0.8, "jorro": 8}),
        ((6.0, 0.6), 0.0, 0.55, False, {"curva": 1.0, "sangue": 1.0, "jorro": 5}),
        ((4.0, 3.2), 0.95, 0.92, False, {"abre": 0.6, "sangue": 1.0, "jorro": 7}),
        ((4.8, 3.2), 0.55, 1, False, {"sangue": 1.0}), ((5.0, 3.0), 0.5, 1, False, {"sangue": 0.7}),
    ], 3.4)


def exec_marreta() -> list:
    return _exec_arma([
        ((3.0, 5.4), -0.6, 1, False, {}), ((2.0, 3.6), 0.6, 0.95, False, {}),
        ((1.0, 2.2), 2.2, 0.75, False, {"curva": -0.4}), ((0.0, 1.2), 3.0, 0.6, True, {"curva": -1.0}),
        ((-1.0, 0.6), 3.1, 0.55, True, {"curva": -1.6}), ((-1.0, 0.6), 3.14, 0.5, True, {"curva": -1.9}),
        ((1.0, 0.3), 3.1, 0.3, True, {"curva": -0.6}), ((4.5, 0.0), 0.0, 0.36, True, {"curva": 1.2, "abre": 1.0}),
        ((7.0, 0.0), 0.0, 0.66, False, {"curva": 3.2, "abre": 1.6, "impacto": 1.4}),
        ((7.0, 0.0), 0.0, 0.66, False, {"curva": 3.0, "abre": 1.2, "sangue": 1.0, "jorro": 14}),
        ((5.8, 0.4), 0.0, 0.62, False, {"curva": 1.6, "abre": 0.5, "sangue": 1.2, "jorro": 6}),
        ((4.0, 3.2), -0.35, 0.9, False, {"sangue": 1.2}), ((3.0, 5.4), -0.6, 1, False, {"sangue": 1.2}),
    ], 5.4)


def exec_fogo() -> list:
    quadros = [((7.0, 1.0), 0.0, {}), ((8.2, 0.6), 0.0, {"curva": 1.2}),
               ((7.6, 0.8), 0.0, {"curva": 1.4, "clarao": 1.1, "impacto": 0.7, "abre": 0.8}),
               ((5.2, 1.0), -0.16, {"curva": -0.6, "clarao": 0.6, "abre": 0.9, "sangue": 0.6, "jorro": 8}),
               ((5.8, 1.0), -0.08, {"sangue": 0.6, "jorro": 3}), ((7.0, 1.0), 0.0, {"sangue": 0.6})]
    return [Exec(arma_o=o, arma_ang=a, escorco=0.82, **extra) for o, a, extra in quadros]


EXECUCAO = {  # quadros, quadros de batida, fps (o jogo ainda acelera: RITMO_EXECUCAO)
    "sem": (exec_soco, [2, 6, 10], 19),
    "taco": (exec_taco, [6], 24),
    "cano": (exec_taco, [6], 24),
    "katana": (exec_katana, [5], 24),
    "marreta": (exec_marreta, [8], 20),
    "fogo": (exec_fogo, [2], 18),
}

ALVO = (16.0, 0.0)  # onde a batida cai (cabeça da vítima)
AVANCO = 4.0        # o tronco fica recuado e os braços se esticam: senão o capacete tapa as mãos


def execucao(arma: str | None, x: Exec, k: int) -> Quadro:
    q = Quadro(112, 112)
    U, V = q.uv()
    for lado in (-1, 1):
        quadril, joelho, pe = (-4.0, 3.4 * lado), (0.0, 8.4 * lado), (-8.8, 10.4 * lado)
        perna = q.peca().add(capsula(U, V, quadril, joelho, 2.5, 2.1) | capsula(U, V, joelho, pe, 2.0, 1.6), CALCA[1])
        perna.pinta(capsula(U, V, quadril, joelho, 0.6), CALCA[2])
        perna.pinta(circulo(U, V, joelho[0], joelho[1], 1.4), LUVA[2])
        q.compor(perna)
        q.compor(carimbo(q, BOTA_NO_AR, (-10.4, 10.8 * lado), math.pi - 0.2 * lado))
    o = (-2.6 + x.curva * 0.6, 0.0)
    mao_e, mao_d = soma(x.e, (AVANCO, 0.0)), soma(x.d, (AVANCO, 0.0))
    tipo = arma if arma in CORPO or arma in FOGO else None
    arma_o = None if x.arma_o is None else soma(x.arma_o, (AVANCO, 0.0))
    if arma_o is not None:
        mao_d = arma_o
        if tipo in FOGO:
            mao_e = gira((APOIO[tipo][0] * x.escorco, APOIO[tipo][1]), x.arma_ang, arma_o)
        else:
            mao_e = gira((-x.duas * x.escorco, 0.0), x.arma_ang, arma_o)
    torso(q, o, 0.0, max(0.0, -x.curva) * 0.4)
    a_e = braco(q, soma(o, (0.4, -OMBRO_V)), mao_e, -1)
    a_d = braco(q, soma(o, (0.4, OMBRO_V)), mao_d, 1)
    capa(q, soma(o, (-0.4, 0.0)), 0.0, k * 0.9, 0.5, x.abre)
    cab = (-0.8 + x.curva * 1.0, 0.0)

    maos = [(mao_e, a_e, -1, x.alta_e), (mao_d, a_d, 1, x.alta_d)]

    def maos_e_arma():
        if tipo in FOGO:       # a mão de apoio vai por baixo da arma
            mao(q, mao_e, x.arma_ang, -1, MAO_PUNHO, x.sangue)
            del maos[0]
        if arma_o is not None:
            q.compor(arma_mao(q, tipo, arma_o, x.arma_ang, 0.0, x.escorco))
            if x.sangue and tipo in CORPO:
                ponta = gira(((ALCANCE[tipo] - 4.0) * x.escorco, 0.0), x.arma_ang, arma_o)
                Ub, Vb = q.uv(ponta, x.arma_ang)
                sobre_o_corpo(q, q.peca().add(elipse(Ub, Vb, 0, 0, 3.2 * x.sangue * x.escorco, 1.4)
                                              | circulo(Ub, Vb, -3.4 * x.escorco, -0.6, 0.8), SANGUE))
        for pos, ang, lado, alta in maos:
            angulo = x.arma_ang if arma_o is not None else ang * 0.6
            mapa = MAO_ALTA if alta else (MAO_ABERTA if arma_o is None and lado < 0 and k < 4 else MAO_PUNHO)
            mao(q, pos, angulo, lado, mapa, x.sangue)

    if x.sobre:
        cabeca(q, cab)
        maos_e_arma()
    else:
        maos_e_arma()
        cabeca(q, cab)
    if x.clarao and tipo in FOGO:
        clarao(q, ponta_arma(tipo, arma_o, x.arma_ang, x.escorco), x.arma_ang, x.clarao, k)
    if x.impacto:
        estouro(q, ALVO, x.impacto, k * 31 + 5)
    if x.jorro:
        salpicos(q, ALVO, k * 17 + 3, x.jorro, (2.0, 9.0))
    return q


# ---------------------------------------------------------------- mortes (64x64, cabeça para +x)

@dataclass
class Corpo:
    costas: bool          # True = de barriga para cima
    cab: tuple
    cot_e: tuple
    mao_e: tuple
    cot_d: tuple
    mao_d: tuple
    joe_e: tuple
    pe_e: tuple
    joe_d: tuple
    pe_d: tuple
    elmo: tuple           # para onde o capacete rola, a partir da cabeça, e quanto gira


CORPOS = {
    "tiro": Corpo(True, (13.0, 0.6), (4.0, -12.8), (8.6, -18.0), (2.4, 12.8), (-3.6, 17.0), (-11.5, -6.0),
                  (-19.0, -9.0), (-11.8, 5.6), (-19.5, 10.0), (9.0, -11.0, -0.9)),
    "escopeta": Corpo(True, (12.6, -0.8), (12.0, -12.6), (18.0, -16.8), (11.6, 12.8), (17.4, 18.0), (-10.8, -7.8),
                      (-17.6, -12.6), (-11.0, 6.8), (-18.4, 11.4), (5.0, 14.0, 1.7)),
    "corte": Corpo(True, (12.0, 0.6), (5.2, -13.0), (0.6, -18.0), (6.2, 12.6), (11.8, 16.6), (-11.4, -5.0),
                   (-19.6, -6.8), (-10.6, 6.6), (-17.4, 12.0), (4.5, 11.0, 1.1)),
    "pancada": Corpo(False, (12.0, 1.4), (8.0, -13.2), (15.0, -10.6), (1.6, 13.0), (-5.0, 12.4), (-9.8, -9.4),
                     (-17.0, -6.0), (-11.8, 4.6), (-19.8, 6.6), (8.0, -12.0, -1.4)),
}
EM_PE = {"cot_e": (6.0, -8.0), "mao_e": (10.0, -5.6), "cot_d": (6.0, 8.0), "mao_d": (10.0, 5.6),
         "joe_e": (-8.0, -3.2), "pe_e": (-11.0, -3.0), "joe_d": (-8.0, 3.2), "pe_d": (-11.0, 3.0)}
QUEDA = [  # encurtamento, abertura dos membros, caminho do capacete, sangue
    (0.5, 0.1, 0.0, 0.2), (0.7, 0.5, 0.2, 0.35), (0.9, 0.9, 0.45, 0.5), (1.0, 1.08, 0.7, 0.65),
    (1.0, 1.0, 0.9, 0.85), (1.0, 1.0, 1.0, 1.0),
]
MORTES = tuple(CORPOS)


def capa_chao(q: Quadro, o_u: float, por_cima: bool, abre: float, corte: bool = False) -> None:
    """A capa esparramada: barra rasgada, pregas saindo dos ombros e o forro roxo virado. De bruços
    ela cai torta por cima das costas, deixando pernas e cinto à mostra."""
    U, V = q.uv()
    if por_cima:
        barra = [(o_u - 3, -7.4), (1.6, -6.4), (-1.0, -5.0), (0.4, -3.2), (-2.8, -2.2), (-0.8, -0.2), (-3.8, 1.8),
                 (-2.0, 3.4), (-6.0, 6.2), (-4.4, 8.6), (-7.0, 13.0), (-1.6, 12.4), (1.6, 14.6), (o_u - 3, 9.6)]
        pregas = (((o_u - 1.5, -3.0), (3.0, -1.6), (0.0, -0.6)), ((o_u - 1.5, 3.0), (1.0, 6.4), (-4.4, 10.6)))
    else:
        barra = [(o_u - 5, -12.6), (-5.0, -14.6), (-9.0, -11.8), (-12.0, -13.4), (-12.6, -8.6), (-17.0, -7.2),
                 (-13.4, -3.6), (-16.4, -0.6), (-12.6, 1.6), (-17.4, 4.8), (-13.0, 6.8), (-14.8, 11.2),
                 (-9.0, 11.8), (-6.6, 14.8), (-2.0, 13.2), (o_u - 5, 12.4)]
        pregas = (((o_u - 1.0, -6.4), (-3.0, -9.6), (-10.0, -11.0)), ((o_u - 1.0, -0.6), (-7.0, -1.6), (-14.6, -0.4)),
                  ((o_u - 1.0, 5.4), (-4.0, 9.0), (-10.6, 9.8)))
    estica = lambda u, v: (u * (0.55 + 0.45 * abre) if u < 0 else u, v * (0.6 + 0.4 * abre))
    pts = [(o_u + 1.4, -7.4)] + [estica(u, v) for u, v in barra] + [(o_u + 1.4, 7.4)]
    c = q.peca().add(q.poli(pts), CAPA[1])
    c.pinta(q.poli([estica(*p) for p in ((o_u, 3.0), (-18.0, 4.0), (-14.0, 17.0), (o_u, 17.0))]), CAPA[0])
    for prega in pregas:
        a, meio, fim = (estica(*p) for p in prega)
        c.pinta(linha(U, V, [soma(a, (0, 1.4)), soma(meio, (0, 1.4)), soma(fim, (0, 1.4))], 0.7), CAPA[0])
        c.pinta(linha(U, V, [a, meio, fim], 0.7), CAPA[2])
    if not por_cima:
        for s in (-1, 1):      # pontas viradas mostrando o forro
            vira = q.poli([(o_u - 1.0, 9.6 * s), (-3.0, 14.2 * s), (-6.6, 12.6 * s), (-4.0, 9.6 * s)])
            c.pinta(vira, FORRO[1])
            c.pinta(vira & linha(U, V, [(o_u - 2.0, 9.8 * s), (-4.4, 12.6 * s)], 0.6), FORRO[2])
    furo = (-2.0, 8.0) if por_cima else (-11.0, 8.0)
    c.corta(elipse(U, V, *estica(*furo), 1.3, 0.8))
    if corte:
        c.corta(linha(U, V, [(2.6, -16.0), (-1.4, -4.0), (0.4, 4.0), (-2.6, 16.0)], 0.9))
    c.aro(CAPA[2])
    c.aro(CAPA[3], V < -5.0)
    q.compor(c)
    sobre_o_corpo(q, carimbo(q, REMENDO_CAPA, estica(-1.4 if por_cima else -9.0, 6.6 if por_cima else -9.6), 0.5))


def perna_chao(q: Quadro, quadril, joelho, pe, lado: int, costas: bool) -> None:
    U, V = q.uv()
    m = q.peca().add(capsula(U, V, quadril, joelho, 2.6, 2.1) | capsula(U, V, joelho, pe, 2.1, 1.6), CALCA[1])
    m.pinta(capsula(U, V, soma(quadril, (0, -0.9)), soma(joelho, (0, -0.9)), 0.6)
            | capsula(U, V, soma(joelho, (0, -0.8)), soma(pe, (0, -0.8)), 0.5), CALCA[2])
    m.pinta(capsula(U, V, soma(quadril, (0, 1.4)), soma(joelho, (0, 1.4)), 0.6), CALCA[0])
    if costas:
        m.pinta(circulo(U, V, joelho[0], joelho[1], 1.5), LUVA[2])
        m.pinta(circulo(U, V, joelho[0] - 0.4, joelho[1] - 0.5, 0.6), LUVA[3])
    else:
        m.pinta(linha(U, V, [soma(joelho, (0.6, -2.0)), soma(joelho, (-0.6, 2.0))], 0.5), CALCA[0])
    q.compor(m)
    a = math.atan2(pe[1] - joelho[1], pe[0] - joelho[0])
    vira = 0.8 * lado if costas else -0.45 * lado
    q.compor(carimbo(q, BOTA_CAIDA, pe, a + vira, espelha=lado < 0))


def braco_chao(q: Quadro, ombro, cot, mao_c, lado: int) -> None:
    U, V = q.uv()
    punho = mistura(cot, mao_c, 0.74)
    m = q.peca().add(capsula(U, V, ombro, cot, 2.3, 1.9) | capsula(U, V, cot, punho, 1.9, 1.6), TRAJE[1])
    m.pinta(capsula(U, V, soma(ombro, (0, -0.9)), soma(cot, (0, -0.9)), 0.6), TRAJE[2])
    luva0 = mistura(cot, punho, 0.2)
    m.pinta(capsula(U, V, luva0, punho, 2.0), LUVA[1])
    m.pinta(capsula(U, V, soma(luva0, (0, -0.8)), soma(punho, (0, -0.8)), 0.55), LUVA[2])
    m.pinta(circulo(U, V, luva0[0], luva0[1], 1.0), LUVA[3])
    m.pinta(circulo(U, V, cot[0], cot[1], 0.7), TRAJE[0])
    q.compor(m)
    q.compor(carimbo(q, MAO_ABERTA, mao_c, math.atan2(mao_c[1] - cot[1], mao_c[0] - cot[0]), espelha=lado < 0))


def tronco_chao(q: Quadro, e: dict, costas: bool, corte: tuple | None = None, metade: str | None = None) -> None:
    U, V = q.uv()
    meio_e = mistura(e["omb_e"], e["qua_e"], 0.55)
    meio_d = mistura(e["omb_d"], e["qua_d"], 0.55)
    forma = capsula(U, V, e["omb_e"], e["omb_d"], 2.7) | q.poli(
        [soma(e["omb_e"], (0.8, 0)), soma(e["omb_d"], (0.8, 0)), soma(meio_d, (0, -0.6)), soma(e["qua_d"], (0, 1.6)),
         soma(e["qua_e"], (0, -1.6)), soma(meio_e, (0, 0.6))])
    quadris = capsula(U, V, e["qua_e"], e["qua_d"], 2.4)
    cintura = e["qua_e"][0] + 2.4
    eixo_c = mistura(e["omb_e"], e["omb_d"], 0.5)
    eixo_b = mistura(e["qua_e"], e["qua_d"], 0.5)
    t = q.peca().add(forma, TRAJE[1]).add(quadris, CALCA[1])
    t.pinta(U < cintura - 0.6, CALCA[1])
    acima = U > cintura
    t.pinta(acima & (V > eixo_c[1] + 4.0), TRAJE[0])
    t.pinta(acima & (V < eixo_c[1] - 4.6), TRAJE[2])
    for lado in (-1, 1):
        t.pinta(elipse(U, V, eixo_c[0], eixo_c[1] + 5.4 * lado, 2.0, 2.0), TRAJE[2])
    t.pinta(elipse(U, V, eixo_c[0] + 0.6, eixo_c[1] - 5.8, 0.9, 1.2), TRAJE[3])
    t.aro(TRAJE[0], acima)
    if costas:  # peitorais, vinco do abdômen e costuras
        t.pinta(linha(U, V, [(eixo_c[0] - 2.8, eixo_c[1] - 4.6), (eixo_c[0] - 3.4, eixo_c[1])], 0.5)
                | linha(U, V, [(eixo_c[0] - 3.4, eixo_c[1]), (eixo_c[0] - 2.8, eixo_c[1] + 4.6)], 0.5), TRAJE[0])
        t.pinta(linha(U, V, [(cintura + 0.4, eixo_b[1]), (cintura + 4.0, eixo_b[1])], 0.45), TRAJE[0])
    t.pinta(ret(U, V, cintura - 2.0, cintura, -30, 30), CINTO[1])
    t.pinta(ret(U, V, cintura - 0.8, cintura, -30, 30), CINTO[2])
    for dv in (-4.4, -2.2, 2.6, 4.8):   # bolsas do cinto
        t.pinta(ret(U, V, cintura - 2.6, cintura - 0.2, eixo_b[1] + dv - 0.8, eixo_b[1] + dv + 0.8), CINTO[0])
        t.pinta(ret(U, V, cintura - 1.0, cintura - 0.2, eixo_b[1] + dv - 0.8, eixo_b[1] + dv + 0.8), CINTO[1])
    if costas:
        t.pinta(ret(U, V, cintura - 2.2, cintura + 0.2, eixo_b[1] - 1.1, eixo_b[1] + 1.1), CINTO[3])
    if metade:
        uc, vc = q.uv(*corte) if metade == "cima" else (U - 0.5, V)
        fora = uc < 0 if metade == "cima" else uc >= 0
        t.corta(fora)
    q.compor(t)
    if costas and metade != "baixo":
        sobre_o_corpo(q, carimbo(q, MORCEGO, mistura(eixo_c, eixo_b, 0.45), math.atan2(eixo_c[1] - eixo_b[1], eixo_c[0] - eixo_b[0])))
    sobre_o_corpo(q, carimbo(q, REMENDO, soma(eixo_c, (-0.6, 5.4)), 0.3))
    if metade:
        ferida = q.peca().add(t.m & (abs(uc) < 1.8), SANGUE_ESC)
        ferida.pinta(abs(uc) < 1.1, SANGUE)
        ferida.pinta((abs(uc) < 0.7) & (abs(vc) < 4.6), CARNE)
        ferida.pinta((abs(uc) < 1.2) & (abs(vc) < 0.8), OSSO)
        q.compor(ferida, None)


def ferida(q: Quadro, c, raio: float, semente: int) -> None:
    """Buraco com a roupa encharcada em volta e um fio escorrendo."""
    U, V = q.uv()
    rnd = random.Random(semente)
    mancha = circulo(U, V, c[0], c[1], raio)
    for _ in range(4):
        a = rnd.uniform(0, math.tau)
        mancha |= circulo(U, V, c[0] + math.cos(a) * raio * 0.8, c[1] + math.sin(a) * raio * 0.8, raio * 0.55)
    p = q.peca().add(mancha | capsula(U, V, c, (c[0] - raio * 2.2, c[1] + rnd.uniform(-1.5, 1.5)), 0.55), SANGUE_ESC)
    p.pinta(circulo(U, V, c[0], c[1], raio * 0.72), SANGUE)
    p.pinta(circulo(U, V, c[0] - 0.7, c[1] - 0.7, raio * 0.25), SANGUE_LUZ)
    p.pinta(circulo(U, V, c[0] + 0.2, c[1] + 0.2, max(0.55, raio * 0.3)), TINTA)
    sobre_o_corpo(q, p)


def gotas(q: Quadro, semente: int, n: int, centro, espalha: float) -> None:
    U, V = q.uv()
    rnd = random.Random(semente)
    p = q.peca()
    for _ in range(n):
        p.add(circulo(U, V, centro[0] + rnd.gauss(0, espalha), centro[1] + rnd.gauss(0, espalha),
                      rnd.uniform(0.45, 1.0)), SANGUE if rnd.random() < 0.7 else SANGUE_ESC)
    sobre_o_corpo(q, p)


def morte(causa: str, k: int) -> Quadro:
    c = CORPOS[causa]
    encolhe, abre, rola, g = QUEDA[k]
    q = Quadro(64, 64)
    esc = lambda p: (p[0] * encolhe, p[1])
    e = {n: esc(mistura(p, getattr(c, n), abre)) for n, p in EM_PE.items()}
    e.update(omb_e=esc((7.4, -7.6)), omb_d=esc((7.4, 7.6)), qua_e=esc((-4.8, -3.6)), qua_d=esc((-4.8, 3.6)))
    cab = esc(c.cab)
    corte = None
    cima = e
    if causa == "corte":
        afasta = min(1.0, (k + 1) / (len(QUEDA) - 1))
        corte = ((0.5 + 6.6 * afasta, 1.8 * afasta), 0.17 * afasta)
        cima = dict(e)
        for n in ("omb_e", "omb_d", "cot_e", "cot_d", "mao_e", "mao_d", "qua_e", "qua_d"):
            cima[n] = gira(soma(e[n], (-0.5, 0)), corte[1], corte[0])
        cab = gira(soma(cab, (-0.5, 0)), corte[1], corte[0])
    o_u = cima["omb_e"][0]
    if c.costas:
        capa_chao(q, o_u, False, min(1.0, abre), causa == "corte")
    for n, lado in (("e", -1), ("d", 1)):
        perna_chao(q, e["qua_" + n], e["joe_" + n], e["pe_" + n], lado, c.costas)

    def bracos():
        for n, lado in (("e", -1), ("d", 1)):
            braco_chao(q, cima["omb_" + n], cima["cot_" + n], cima["mao_" + n], lado)

    if c.costas:
        bracos()
    if causa == "corte":
        U, V = q.uv()
        rnd = random.Random(3)
        tripa = q.peca()
        for i in range(8):
            p = (0.6 + 6.4 * afasta * (i + 0.5) / 8, 1.8 * afasta * i / 8 + rnd.uniform(-3.0, 3.0))
            tripa.add(circulo(U, V, p[0], p[1], rnd.uniform(1.0, 1.7)), CARNE if i % 3 == 0 else (SANGUE if i % 3 == 1 else SANGUE_ESC))
        q.compor(tripa, None)
        tronco_chao(q, e, c.costas, corte, "baixo")
        tronco_chao(q, cima, c.costas, corte, "cima")
    else:
        tronco_chao(q, e, c.costas)
    if not c.costas:
        capa_chao(q, o_u, True, min(1.0, abre))
        bracos()
    q.compor(carimbo(q, ROSTO if c.costas else NUCA, cab, 0.12 if c.costas else -0.18))

    peito = (3.0 * encolhe, 0.0)
    if causa == "tiro":
        for i, (u, v) in enumerate(((5.6, -4.6), (0.2, 2.8), (4.0, 5.2))):
            ferida(q, (u * encolhe, v), 0.8 + 1.1 * g, 11 + i)
        gotas(q, 2, int(9 * g), peito, 4.0)
    elif causa == "escopeta":
        ferida(q, peito, 2.0 + 2.6 * g, 7)
        U, V = q.uv(peito)
        rombo = q.peca().add(circulo(U, V, 0, 0, 2.6) | circulo(U, V, 1.6, 1.6, 1.6) | circulo(U, V, -1.4, -1.8, 1.4), SANGUE_ESC)
        rombo.pinta(circulo(U, V, 0.2, 0.2, 1.8), CARNE)
        rombo.pinta(circulo(U, V, -0.2, -0.2, 0.9), SANGUE)
        rombo.pinta(ret(U, V, 0.4, 2.4, -0.5, 0.5), OSSO)
        sobre_o_corpo(q, rombo)
        rnd = random.Random(8)
        for i in range(7):
            ferida(q, soma(peito, (rnd.uniform(-5, 4), rnd.uniform(-6.5, 6.5))), 0.8, 20 + i)
        gotas(q, 7, int(40 * g), (6.0 * encolhe, 0.0), 4.6)
        gotas(q, 9, int(6 * g), cab, 2.2)
    elif causa == "corte":
        gotas(q, 3, int(26 * g), (1.0, 0.0), 4.0)
        gotas(q, 4, int(5 * g), cima["mao_e"], 1.2)
    else:  # pancada: a nuca aberta
        U, V = q.uv(cab)
        s = q.peca().add(circulo(U, V, 0.8, -0.8, 0.8 + 1.2 * g) | circulo(U, V, -1.2, 1.4, 0.4 + 0.7 * g)
                         | capsula(U, V, (0.8, -0.8), (-4.6, -2.4), 0.6), SANGUE_ESC)
        s.pinta(circulo(U, V, 0.8, -0.8, 0.4 + 1.0 * g), SANGUE)
        s.pinta(circulo(U, V, 1.0, -1.0, 0.9), CARNE)
        s.pinta(circulo(U, V, 0.6, -0.6, 0.45), TINTA)
        sobre_o_corpo(q, s)
        gotas(q, 5, int(20 * g), soma(cab, (-4.0, 0.0)), 2.8)
    du, dv, giro = c.elmo
    pos = soma(cab, (du * rola, dv * rola))
    cabeca(q, pos, giro * rola, rola > 0.3)
    if causa in ("escopeta", "pancada"):
        gotas(q, 13, int(9 * g), soma(pos, (1.5, 0.0)), 1.8)
    return q


# ---------------------------------------------------------------- saída

def gerar(tira) -> None:
    nome = "degustador"
    tira(nome, "pernas", [pernas(math.tau * i / 16) for i in range(16)])
    tira(nome, "pernas_parado", [pernas(None)])
    for arma in (None,) + FOGO + CORPO:
        sufixo = arma or "sem"
        tira(nome, f"parado_{sufixo}", [em_pe(pose_parada(arma, k)) for k in range(8)], 6)
        tira(nome, f"andar_{sufixo}", [em_pe(pose_andando(arma, k)) for k in range(8)])
    tira(nome, "soco", [em_pe(ps) for ps in poses_soco()], 30, impacto=3)
    tira(nome, "arremesso", [em_pe(ps) for ps in poses_arremesso()], 24)
    for arma in FOGO:
        tira(nome, f"tiro_{arma}", [em_pe(ps) for ps in poses_tiro(arma)], 24 if arma == "doze" else 30)
    for arma in CORPO:
        _, imp, fps, _, _ = GOLPE[arma]
        tira(nome, f"golpe_{arma}", [em_pe(ps) for ps in poses_golpe(arma)], fps, impacto=imp)
    for causa in MORTES:
        tira(nome, f"morte_{causa}", [morte(causa, k) for k in range(len(QUEDA))], 14, (64, 64))
    for arma in (None,) + FOGO + CORPO:
        poses, batidas, fps = EXECUCAO["fogo" if arma in FOGO else (arma or "sem")]
        tira(nome, f"execucao_{arma or 'sem'}", [execucao(arma, x, k) for k, x in enumerate(poses())], fps,
             batidas=batidas)
