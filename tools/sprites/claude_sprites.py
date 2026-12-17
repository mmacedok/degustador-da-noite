"""Sprites vistos de cima, por código, no estilo limpo do gênero (versão 3 do Claude).

Rodar:  python tools/sprites/claude_sprites.py
Saída:  arte/sprites/claude/<personagem>/<animacao>.png  (tira horizontal de quadros)
        arte/sprites/claude/sprites.json  (arquivo, w, h, quadros, fps, origem ox/oy e marcas de golpe)
        arte/sprites/claude/previa.png    (tudo ampliado 4x)

Escala: 1 pixel de arte = 1 pixel do jogo = 1 unidade do mundo (piso de 16). O humano vivo cabe em
32x32 e a arma alarga o quadro para fora do corpo. As pernas são um sprite à parte (16 quadros de
passada) que o jogo desenha por baixo, girado para onde o personagem anda; o tronco gira para a mira.
Corpos (64x64) e execuções concentram o detalhe. Convenção: olhando para +x; u para a frente,
v para a direita do personagem.
"""
from __future__ import annotations

import json
import math
import random
import shutil
from dataclasses import dataclass, replace
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

from pixel import (TINTA, Quadro, capsula, circulo, cor, elipse, gira, linha, mistura, ret, setor, soma,
                   superelipse)

RAIZ = Path(__file__).resolve().parents[2]
SAIDA = RAIZ / "arte" / "sprites" / "claude"
RAD = math.pi / 180


def pal(**kw) -> dict:
    return {k: cor(v) for k, v in kw.items()}


# ---------------------------------------------------------------- paletas (poucas cores por personagem)

DEG = pal(roupa="8a8f9c", roupa_luz="c0c5d2", roupa_esc="575b66",
          capa="2f3d64", capa_luz="86a4e8", capa_esc="1a2340", forro="45256e",
          luva="3b3e48", luva_luz="6c7282", calca="3c3f4a", calca_luz="5a5f6c", bota="62401f", bota_luz="8e623a",
          pele="d49a72", pele_esc="a26a48", barba="5c3b20", barba_luz="80583a",
          cabeca="6f8c2c", cabeca_luz="a6c84c", cabeca_esc="44591a", orelha="d09868",
          lente="ff4f2e", lente_luz="ffe0b0", alca="4a2a14", cinto="e8ad2c", emblema="1b1e2a", folha="7ad04a")
CAP = pal(roupa="5c3fb6", roupa_luz="8a70e2", roupa_esc="38267c", luva="1d1d24", luva_luz="44444f",
          calca="2b3146", calca_luz="434c68", bota="d6d6e2", bota_luz="ffffff", sola="6a6a78",
          pele="c68b60", pele_esc="94603e", cabeca="22222a", cabeca_luz="45454f", cabeca_esc="131318",
          logo="e2dcff", cordao="eeeef4")
GADO = pal(roupa="ebe5da", roupa_luz="ffffff", roupa_esc="b2aa9e", coracao="ff3d7f", coracao_luz="ffa0c4",
           luva="d9a27a", luva_luz="f2c8a4", antebraco="d9a27a", pele="d9a27a", pele_esc="a8704c",
           calca="2f4b84", calca_luz="4b6cab", bota="4c2e1a", bota_luz="74482c",
           cabeca="3f2512", cabeca_luz="6e4526", cabeca_esc="26150a")
GIG = pal(roupa="4c2486", roupa_luz="7442bc", roupa_esc="2e1459", listra="e4daf2",
          luva="7b8967", luva_luz="a2b08c", pele="7b8967", pele_esc="56624a",
          calca="2a2238", calca_luz="40355a", bota="18181e", bota_luz="383844",
          cabeca="7b8967", cabeca_luz="a6b490", cabeca_esc="56624a", fone="17171d", fone_luz="c084ff")

PERS = {
    "degustador": {"pal": DEG, "cabeca": "capacete", "esc": 1.0, "capa": True},
    "capanga": {"pal": CAP, "cabeca": "balaclava", "esc": 1.0, "capuz": True},
    "gado": {"pal": GADO, "cabeca": "cabelo", "esc": 1.0},
    "gigante": {"pal": GIG, "cabeca": "careca", "esc": 1.5},
}

SANGUE = cor("d0141f")
SANGUE_ESC = cor("7e0812")
CARNE = cor("e4707c")
OSSO = cor("f2e8d8")
FURO = cor("3a0208")
RASTRO = cor("ffffff8c")
CLARAO = cor("ffb52a")
CLARAO_LUZ = cor("fff6c0")
POEIRA = cor("c9c2d8b0")
TONTO = cor("ffd23f")

METAL = cor("3a3d47")
METAL_LUZ = cor("6c7180")
METAL_ESC = cor("1f2127")
PISTOLA = cor("8c92a2")
PISTOLA_LUZ = cor("c8ccd8")
LARANJA = cor("ff7a1a")
LARANJA_LUZ = cor("ffb062")
LARANJA_ESC = cor("b84c08")
MADEIRA = cor("a8743e")
MADEIRA_LUZ = cor("d29e62")
MADEIRA_ESC = cor("6a4420")
TACO = cor("d9b07a")
TACO_LUZ = cor("f4d6a6")
TACO_ESC = cor("a07a4a")
FITA = cor("26222c")
CANO = cor("8ea2b0")
CANO_LUZ = cor("cfdde6")
CANO_ESC = cor("5a6c78")
LAMINA = cor("dfe3ee")
LAMINA_LUZ = cor("ffffff")
LAMINA_ESC = cor("8d94a6")
TSUKA = cor("3a2252")
TSUKA_LUZ = cor("6a4690")
OURO = cor("e8b030")
MARRETA = cor("4c4c5c")
MARRETA_LUZ = cor("8a8aa0")
MARRETA_ESC = cor("2a2a34")


# ---------------------------------------------------------------- armas na mão (vistas de cima; origem = mão do gatilho)

FOGO = ("pistola", "mp5k", "doze")
CORPO = ("taco", "cano", "katana", "marreta")
BOCA = {"pistola": 6.5, "mp5k": 12.5, "doze": 19.5}
APOIO = {"pistola": (-0.6, -1.3), "mp5k": (6.0, -0.3), "doze": (10.0, 0.0)}
COMP = {"taco": 17.0, "cano": 16.0, "katana": 21.0, "marreta": 17.0}


def arma_mao(q: Quadro, tipo: str, o, ang: float, bomba: float = 0.0, escorco: float = 1.0):
    """escorco < 1 encurta a arma ao longo do comprimento (apontada para cima ou para baixo)."""
    U, V = q.uv(o, ang)
    U = U / escorco
    p = q.peca()
    if tipo == "pistola":
        p.add(ret(U, V, -0.6, 6.5, -1.0, 1.0), PISTOLA)
        p.pinta(ret(U, V, 0.4, 6.0, -1.0, -0.2), PISTOLA_LUZ)
    elif tipo == "mp5k":
        p.add(ret(U, V, -3.5, 1.0, -0.8, 0.8), METAL_ESC)          # coronha recolhida
        p.add(ret(U, V, 0.0, 8.5, -1.5, 1.5), LARANJA)              # caixa laranja
        p.pinta(ret(U, V, 1.0, 8.0, -1.5, -0.5), LARANJA_LUZ)
        p.pinta(ret(U, V, 3.0, 5.0, 0.5, 1.5), LARANJA_ESC)
        p.add(ret(U, V, 8.5, 12.5, -0.6, 0.6), METAL)              # cano
        p.add(ret(U, V, 4.5, 6.5, 1.5, 3.0), METAL_ESC)            # carregador saindo de lado
    elif tipo == "doze":
        p.add(capsula(U, V, (-6.5, 0.0), (0.0, 0.0), 1.6, 1.1), MADEIRA)   # coronha
        p.pinta(ret(U, V, -6.0, 0.0, -1.6, -0.5), MADEIRA_LUZ)
        p.add(ret(U, V, 0.0, 4.5, -1.2, 1.2), METAL)
        p.add(ret(U, V, 4.5, 19.5, -0.7, 0.7), METAL_ESC)
        p.pinta(ret(U, V, 4.5, 19.5, -0.7, -0.1), METAL_LUZ)
        b0 = 7.5 + bomba
        p.add(ret(U, V, b0, b0 + 5.0, -1.4, 1.4), MADEIRA)       # telha da bomba
        p.pinta(ret(U, V, b0, b0 + 5.0, -1.4, -0.6), MADEIRA_LUZ)
    elif tipo == "taco":
        p.add(capsula(U, V, (-1.5, 0.0), (17.0, 0.0), 0.75, 1.65), TACO)
        p.pinta(capsula(U, V, (3.0, -0.5), (16.5, -0.7), 0.45), TACO_LUZ)
        p.pinta(ret(U, V, -2.5, 3.0, -2, 2), FITA)
        p.add(circulo(U, V, -1.8, 0.0, 1.05), FITA)
    elif tipo == "cano":
        p.add(ret(U, V, -1.5, 15.0, -0.8, 0.8), CANO)
        p.pinta(ret(U, V, -1.5, 15.0, -0.8, -0.2), CANO_LUZ)
        p.add(ret(U, V, 14.0, 16.5, -1.5, 1.5), CANO_ESC)          # luva de conexão na ponta
    elif tipo == "katana":
        p.add(capsula(U, V, (-3.5, 0.0), (1.5, 0.0), 0.8), TSUKA)
        p.pinta(ret(U, V, -3.0, 1.5, -0.3, 0.3) & ((np.floor(U) % 2) == 0), TSUKA_LUZ)
        lam = (U >= 2.2) & (U <= 21.0) & (np.abs(V - 0.15 * ((U - 2) / 19) ** 2 * 3) <= 0.75 - 0.5 * np.clip((U - 18) / 3, 0, 1))
        p.add(lam, LAMINA)
        p.pinta(lam & (V < 0.15 * ((U - 2) / 19) ** 2 * 3 - 0.1), LAMINA_LUZ)
        p.add(elipse(U, V, 1.9, 0.0, 0.7, 1.7), OURO)              # tsuba
    elif tipo == "marreta":
        p.add(ret(U, V, -2.0, 15.5, -0.75, 0.75), MADEIRA)
        p.pinta(ret(U, V, -2.0, 15.5, -0.75, -0.1), MADEIRA_LUZ)
        p.add(ret(U, V, 14.5, 19.5, -3.6, 3.6), MARRETA)
        p.pinta(ret(U, V, 14.5, 19.5, -3.6, -2.6) | ret(U, V, 14.5, 19.5, 2.6, 3.6), MARRETA_LUZ)
        p.pinta(ret(U, V, 18.5, 19.5, -2.6, 2.6), MARRETA_ESC)
    return p


def ponta_arma(tipo: str, o, ang: float):
    return gira((BOCA[tipo], 0.0), ang, o)


def clarao(q: Quadro, pos, ang: float, tam: float) -> None:
    U, V = q.uv(pos, ang)
    fora = q.peca()
    fora.add(q.poli([(0, -1.6 * tam), (2.2 * tam, -2.4 * tam), (1.8 * tam, -0.6 * tam), (5.0 * tam, 0),
                     (1.8 * tam, 0.6 * tam), (2.2 * tam, 2.4 * tam), (0, 1.6 * tam), (-0.6 * tam, 0)], pos, ang), CLARAO)
    fora.pinta(elipse(U, V, 1.4 * tam, 0, 1.6 * tam, 0.9 * tam), CLARAO_LUZ)
    q.compor(fora, None)


def rastro(q: Quadro, centro, a0: float, a1: float, r0: float, r1: float) -> None:
    U, V = q.uv()
    p = q.peca().add(setor(U, V, centro, r0, r1, a0, a1), RASTRO)
    q.compor(p, None)


# ---------------------------------------------------------------- cabeças vistas de cima (vivo)

def cabeca_viva(q: Quadro, d: dict, c, ang: float = 0.0) -> None:
    p = d["pal"]
    U, V = q.uv(c, ang)
    tipo = d["cabeca"]
    if tipo == "capacete":
        cab = q.peca()
        for lado in (-1, 1):
            cab.add(q.poli([(-1.4, 2.0 * lado), (1.0, 2.9 * lado), (-2.6, 5.4 * lado)], c, ang), p["cabeca"])
            cab.pinta(q.poli([(-1.1, 3.0 * lado), (0.0, 3.2 * lado), (-2.0, 4.6 * lado)], c, ang), p["orelha"])
        cab.add(circulo(U, V, 0.0, 0, 3.6), p["cabeca_esc"])
        cab.add(circulo(U, V, -0.3, 0, 2.6), p["cabeca"])
        cab.pinta(circulo(U, V, -0.9, -0.8, 1.2), p["cabeca_luz"])
        cab.add(ret(U, V, -2.6, -1.6, 0.0, 1.0), p["folha"])
        cab.add(ret(U, V, 2.0, 3.6, -2.6, 2.6) & circulo(U, V, 0.0, 0, 3.9), p["lente"])
        cab.pinta(ret(U, V, 2.0, 3.6, -0.5, 0.5), p["alca"])
        cab.pinta(ret(U, V, 2.0, 3.0, -2.0, -1.0) | ret(U, V, 2.0, 3.0, 1.0, 2.0), p["lente_luz"])
        q.compor(cab, "fora")
    elif tipo == "balaclava":
        cab = q.peca().add(circulo(U, V, 0, 0, 3.2), p["cabeca"])
        cab.pinta(circulo(U, V, -0.8, -0.8, 1.3), p["cabeca_luz"])
        cab.pinta(ret(U, V, 2.0, 4, -1.6, 1.6), p["pele"])
        q.compor(cab, "fora")
    elif tipo == "cabelo":
        cab = q.peca()
        for lado in (-1, 1):
            cab.add(elipse(U, V, 0.6, 3.1 * lado, 0.9, 0.8), p["pele"])
        cab.add(circulo(U, V, 0, 0, 3.2), p["cabeca"])
        cab.pinta(ret(U, V, 2.2, 4, -1.8, 1.8), p["pele"])
        cab.pinta(linha(U, V, [(-2.0, -1.2), (0.8, -1.6)], 0.5), p["cabeca_luz"])
        q.compor(cab, "fora")
    elif tipo == "careca":
        cab = q.peca().add(circulo(U, V, 0, 0, 3.3), p["cabeca"])
        cab.pinta(circulo(U, V, -0.6, -0.9, 1.4), p["cabeca_luz"])
        cab.add(linha(U, V, [(-0.3, -3.2), (-0.6, 0.0), (-0.3, 3.2)], 0.5), p["fone"])
        fones = cab
        for lado in (-1, 1):
            fones.add(elipse(U, V, -0.3, 3.7 * lado, 1.6, 1.0), p["fone"])
            fones.pinta(elipse(U, V, -0.3, 3.9 * lado, 0.8, 0.45), p["fone_luz"])
        q.compor(cab, "fora")


# ---------------------------------------------------------------- tronco vivo

OMBRO_V = 5.4


@dataclass
class Pose:
    mao_e: tuple = (4.6, -5.4)
    mao_d: tuple = (4.6, 5.4)
    arma: str | None = None
    arma_o: tuple = (0.0, 0.0)
    arma_ang: float = 0.0
    apoio: bool = False        # mão esquerda no apoio da arma de fogo
    duas_maos: float = 0.0     # mão esquerda no cabo da arma de corpo, a esta distância atrás da direita
    giro: float = 0.0          # ombros girados (rad)
    capa: float = 0.0          # balanço da capa (-1..1)
    clarao: float = 0.0
    bomba: float = 0.0
    rastro: tuple | None = None  # (a0, a1, r0, r1) em torno do ombro
    recuo: float = 0.0
    cabeca_u: float = 0.0


def capa_viva(q: Quadro, p: dict, o, giro: float, balanco: float) -> None:
    b = balanco * 1.6
    pts = [(0.4, -6.4), (-2.2, -7.7), (-5.6, -7.6 + b * 0.3), (-8.4, -5.8 + b), (-9.6, -3.2 + b), (-8.3, -1.9 + b),
           (-9.9, 0.2 + b), (-8.5, 2.2 + b), (-9.3, 4.6 + b), (-6.0, 7.4 + b * 0.3), (-2.2, 7.7), (0.4, 6.4)]
    m = q.poli(pts, o, giro)
    U, V = q.uv(o, giro)
    c = q.peca().add(m, p["capa"])
    c.aro(p["capa_luz"])
    c.pinta(linha(U, V, [(-4.0, -3.4), (-7.6, -4.4 + b)], 0.5) | linha(U, V, [(-4.0, 3.2), (-7.8, 4.0 + b)], 0.5), p["capa_esc"])
    q.compor(c)


def braco(q: Quadro, p: dict, ombro, mao, d: dict) -> None:
    U, V = q.uv()
    b = q.peca().add(capsula(U, V, ombro, mao, 1.6, 1.3), p["roupa"])
    if "antebraco" in p:
        b.pinta(capsula(U, V, mistura(ombro, mao, 0.5), mao, 1.6), p["antebraco"])
    if "listra" in p:
        b.pinta(capsula(U, V, mistura(ombro, mao, 0.1), mistura(ombro, mao, 0.8), 0.45), p["listra"])
    q.compor(b, "fora")


def mao(q: Quadro, p: dict, pos) -> None:
    U, V = q.uv()
    m = q.peca().add(circulo(U, V, pos[0], pos[1], 1.55), p["luva"])
    m.pinta(circulo(U, V, pos[0] - 0.5, pos[1] - 0.5, 0.7), p["luva_luz"])
    q.compor(m, "fora")


def corpo(q: Quadro, d: dict, o, giro: float) -> None:
    p = d["pal"]
    U, V = q.uv(o, giro)
    c = q.peca().add(superelipse(U, V, -0.6, 0, 4.2, 7.6, 2.2), p["roupa"])
    if d.get("capuz"):
        c.add(elipse(U, V, -3.2, 0, 2.0, 3.2), p["roupa_esc"])
    c.pinta(U < -2.9, p["roupa_esc"])
    for lado in (-1, 1):
        c.pinta(elipse(U, V, 0.6, 5.0 * lado, 1.4, 1.8), p["roupa_luz"])
    if "listra" in p:
        c.pinta(linha(U, V, [(1.5, -5.5), (-2.0, -6.4)], 0.5) | linha(U, V, [(1.5, 5.5), (-2.0, 6.4)], 0.5), p["listra"])
    q.compor(c)


def em_pe(nome: str, pose: Pose) -> Quadro:
    d = PERS[nome]
    p = d["pal"]
    q = Quadro(112, 112, d["esc"])
    o = (-pose.recuo, 0.0)
    if d.get("capa"):
        capa_viva(q, p, o, pose.giro * 0.6, pose.capa)
    if pose.rastro:
        rastro(q, soma(o, (0.5, 0)), *pose.rastro)
    oe = gira((0.0, -OMBRO_V), pose.giro, o)
    od = gira((0.0, OMBRO_V), pose.giro, o)
    mao_d = soma(pose.mao_d, o)
    mao_e = soma(pose.mao_e, o)
    arma_o = soma(pose.arma_o, o)
    if pose.arma in FOGO and pose.apoio:
        mao_e = gira(APOIO[pose.arma], pose.arma_ang, arma_o)
        if pose.arma == "doze":
            mao_e = gira((APOIO["doze"][0] + pose.bomba + 2.5, 0.0), pose.arma_ang, arma_o)
    if pose.arma in CORPO:
        mao_d = arma_o
        if pose.duas_maos:
            mao_e = gira((-pose.duas_maos, 0.0), pose.arma_ang, arma_o)
    braco(q, p, oe, mao_e, d)
    braco(q, p, od, mao_d, d)
    corpo(q, d, o, pose.giro)
    if pose.arma:
        q.compor(arma_mao(q, pose.arma, arma_o, pose.arma_ang, pose.bomba))
    mao(q, p, mao_e)
    mao(q, p, mao_d)
    cabeca_viva(q, d, soma(o, (0.6 + pose.cabeca_u, 0.0)), pose.giro * 0.5)
    if pose.clarao and pose.arma in FOGO:
        clarao(q, ponta_arma(pose.arma, arma_o, pose.arma_ang), pose.arma_ang, pose.clarao)
    return q


# ---------------------------------------------------------------- pernas (sprite separado, por baixo)

def pernas(nome: str, fase: float | None) -> Quadro:
    d = PERS[nome]
    p = d["pal"]
    q = Quadro(64, 64, d["esc"])
    U, V = q.uv()
    for lado in (-1, 1):
        if fase is None:
            pe_u, no_ar = 1.2, False
        else:
            s = math.sin(fase) * -lado
            pe_u, no_ar = 5.0 * s, math.cos(fase) * -lado > 0
        pe = (pe_u, 2.8 * lado)
        perna = q.peca().add(capsula(U, V, (0.0, 2.5 * lado), pe, 1.7), p["calca"])
        perna.pinta(capsula(U, V, (0.0, 2.2 * lado), pe, 0.5), p["calca_luz"])
        q.compor(perna)
        b = q.peca().add(elipse(U, V, pe_u + 0.8, 2.8 * lado, 2.5 if no_ar else 2.2, 1.6), p["bota"])
        b.pinta(elipse(U, V, pe_u + 1.7, 2.8 * lado - 0.3, 0.9, 0.7), p["bota_luz"])
        q.compor(b)
    return q


# ---------------------------------------------------------------- poses das animações em pé

PEGADA = {  # mão do gatilho e ângulo de cada arma de fogo
    "pistola": ((8.2, 1.4), -0.08),
    "mp5k": ((6.0, 1.9), -0.12),
    "doze": ((4.2, 2.6), -0.13),
}
DESCANSO = {  # arma de corpo parada: mão direita, ângulo, segunda mão
    "taco": ((4.8, 6.0), 2.45, 0.0),
    "cano": ((4.8, 6.0), 2.45, 0.0),
    "katana": ((5.2, 4.4), 0.55, 2.4),
    "marreta": ((2.6, 5.6), -0.78, 6.0),
}
GOLPE = {  # ângulos da arma em graus, quadro do impacto, fps, raio da pegada, segunda mão
    "taco": ([100, 128, 132, 70, 8, -52, -96, -112, -100], 3, 32, 5.2, 0.0),
    "cano": ([100, 128, 132, 70, 8, -52, -96, -112, -100], 3, 32, 5.2, 0.0),
    "katana": ([112, 132, 60, -12, -76, -116, -122, -110], 2, 32, 5.4, 2.4),
    "marreta": ([-45, 10, 80, 128, 140, 140, 70, -8, -70, -96, -90], 6, 22, 4.6, 6.0),
}


def balanco(k: int, n: int = 8) -> float:
    return math.sin(math.tau * k / n)


def pose_parada(arma: str | None, k: int = 0, andando: bool = False) -> Pose:
    s = balanco(k) if andando else 0.0
    if arma is None:
        return Pose(mao_e=(4.4 + 2.4 * s, -5.6), mao_d=(4.4 - 2.4 * s, 5.6), giro=0.07 * s, capa=s)
    if arma in FOGO:
        o, ang = PEGADA[arma]
        return Pose(arma=arma, arma_o=(o[0], o[1] + 0.3 * s), arma_ang=ang, apoio=True, capa=s, giro=0.03 * s)
    o, ang, duas = DESCANSO[arma]
    return Pose(arma=arma, arma_o=(o[0] + 0.5 * s, o[1]), arma_ang=ang + 0.06 * s, duas_maos=duas,
                mao_e=(4.0 + 2.0 * s, -5.8), capa=s, giro=0.05 * s)


def poses_tiro(arma: str) -> list:
    base = pose_parada(arma)
    if arma != "doze":
        return [replace(base, clarao=1.0, recuo=0.9), replace(base, recuo=0.4)]
    out = [replace(base, clarao=1.4, recuo=1.8, cabeca_u=-0.4), replace(base, clarao=0.7, recuo=1.3),
           replace(base, recuo=0.8), replace(base, recuo=0.3)]
    for b in (-1.5, -3.0, -3.6, -2.4, -1.0):
        out.append(replace(base, bomba=b))
    out += [base] * 4
    return out


def poses_soco() -> list:
    trilha = [((4.0, 5.8), 0.0), ((1.8, 6.2), 0.18), ((7.0, 4.2), -0.18), ((10.8, 2.2), -0.42),
              ((11.0, 2.0), -0.42), ((8.0, 3.6), -0.22), ((5.0, 5.4), -0.05)]
    out = []
    for i, (m, g) in enumerate(trilha):
        guarda = (5.2 - (1.6 if i in (3, 4) else 0.0), -4.6)
        out.append(Pose(mao_d=m, mao_e=guarda, giro=g, capa=-g * 1.5))
    return out


def poses_golpe(arma: str) -> list:
    angs, imp, _, raio, duas = GOLPE[arma]
    out = []
    for i, a in enumerate(angs):
        ar = a * RAD
        pega = gira((raio, 0.0), ar, (0.5, 0.0))
        r = None
        if i > 0 and abs(angs[i - 1] - a) > 40:
            r0 = raio + COMP[arma] * 0.72
            r = (angs[i - 1] * RAD, ar, r0, raio + COMP[arma] + 1.0)
        out.append(Pose(arma=arma, arma_o=pega, arma_ang=ar, duas_maos=duas, giro=-ar * 0.22, capa=ar * 0.4,
                        mao_e=(4.0, -5.8), rastro=r))
    return out


# ---------------------------------------------------------------- saída

def recorte(quadros: list, minimo: tuple) -> tuple:
    """Corta todos os quadros na mesma caixa (a que cobre tudo e o mínimo em volta da origem)."""
    q0 = quadros[0]
    vis = np.zeros((q0.h, q0.w), bool)
    for q in quadros:
        vis |= q.idx > 0
    ys, xs = np.nonzero(vis)
    mw, mh = minimo[0] * q0.esc / 2, minimo[1] * q0.esc / 2
    x0 = int(min(xs.min() if len(xs) else q0.ox, q0.ox - mw))
    x1 = int(max(xs.max() + 1 if len(xs) else q0.ox, q0.ox + mw))
    y0 = int(min(ys.min() if len(ys) else q0.oy, q0.oy - mh))
    y1 = int(max(ys.max() + 1 if len(ys) else q0.oy, q0.oy + mh))
    imgs = [q.imagem().crop((x0, y0, x1, y1)) for q in quadros]
    return imgs, q0.ox - x0, q0.oy - y0


TABELA: dict = {}


def tira(pers: str, anim: str, quadros: list, fps: float = 10, minimo: tuple = (32, 32), **extra) -> None:
    imgs, ox, oy = recorte(quadros, minimo)
    w, h = imgs[0].size
    folha = Image.new("RGBA", (w * len(imgs), h))
    for i, im in enumerate(imgs):
        folha.paste(im, (i * w, 0))
    (SAIDA / pers).mkdir(parents=True, exist_ok=True)
    folha.save(SAIDA / pers / f"{anim}.png")
    TABELA.setdefault(pers, {})[anim] = {"arquivo": f"{pers}/{anim}.png", "w": w, "h": h, "quadros": len(imgs),
                                         "fps": fps, "ox": ox, "oy": oy, **extra}


def vivo(nome: str, armas: tuple, punhos: bool = True) -> None:
    tira(nome, "pernas", [pernas(nome, math.tau * i / 16) for i in range(16)])
    tira(nome, "pernas_parado", [pernas(nome, None)])
    for arma in ((None,) if punhos else ()) + armas:
        sufixo = arma or "sem"
        tira(nome, f"parado_{sufixo}", [em_pe(nome, pose_parada(arma))])
        tira(nome, f"andar_{sufixo}", [em_pe(nome, pose_parada(arma, k, True)) for k in range(8)])
        if arma is None:
            tira(nome, "soco", [em_pe(nome, ps) for ps in poses_soco()], 30, impacto=3)
        elif arma in FOGO:
            tira(nome, f"tiro_{arma}", [em_pe(nome, ps) for ps in poses_tiro(arma)], 24 if arma == "doze" else 30)
        else:
            _, imp, fps, _, _ = GOLPE[arma]
            tira(nome, f"golpe_{arma}", [em_pe(nome, ps) for ps in poses_golpe(arma)], fps, impacto=imp)


# ---------------------------------------------------------------- corpos no chão (64x64, o detalhe fica aqui)

ESQUELETOS = {  # cabeça para +u (para onde o corpo foi jogado); costas=True é de barriga para cima
    "tiro": dict(costas=True, cab=(12.0, 0.4), cot_e=(4.0, -10.6), mao_e=(6.8, -15.0), cot_d=(2.4, 10.8),
                 mao_d=(-2.6, 13.8), joe_e=(-10.5, -4.6), pe_e=(-16.4, -6.6), joe_d=(-10.8, 4.2), pe_d=(-16.8, 7.8)),
    "escopeta": dict(costas=True, cab=(12.8, -0.6), cot_e=(12.0, -10.4), mao_e=(16.6, -13.4), cot_d=(11.6, 10.6),
                     mao_d=(16.2, 14.6), joe_e=(-10.2, -6.2), pe_e=(-15.6, -10.0), joe_d=(-10.6, 5.0), pe_d=(-16.6, 8.4)),
    "corte": dict(costas=True, cab=(12.0, 0.6), cot_e=(5.2, -11.0), mao_e=(1.6, -14.8), cot_d=(6.2, 10.4),
                  mao_d=(10.4, 13.6), joe_e=(-10.8, -3.6), pe_e=(-17.0, -4.8), joe_d=(-10.0, 5.0), pe_d=(-15.4, 9.2)),
    "pancada": dict(costas=False, cab=(12.0, 1.2), cot_e=(7.6, -11.2), mao_e=(12.6, -9.2), cot_d=(2.0, 10.6),
                    mao_d=(-3.2, 9.4), joe_e=(-9.2, -7.6), pe_e=(-14.4, -4.4), joe_d=(-11.0, 3.4), pe_d=(-17.2, 4.6)),
    "caido": dict(costas=True, cab=(12.0, 0.0), cot_e=(5.0, -10.6), mao_e=(9.2, -13.2), cot_d=(4.2, 10.6),
                  mao_d=(8.4, 13.6), joe_e=(-10.6, -4.0), pe_e=(-17.0, -5.6), joe_d=(-10.6, 4.0), pe_d=(-17.0, 5.6)),
}
OMBRO_D = (7.6, 6.2)
QUADRIL = (-4.6, 3.0)
MORTES = {  # quadros: (encurtamento da queda, crescimento do sangue)
    "tiro": [(0.55, 0.15), (0.85, 0.4), (1.0, 0.7), (1.0, 1.0)],
    "escopeta": [(0.75, 0.25), (1.0, 0.5), (1.0, 0.7), (1.0, 0.85), (1.0, 1.0)],
    "corte": [(1.0, 0.15), (1.0, 0.35), (1.0, 0.6), (1.0, 0.85), (1.0, 1.0)],
    "pancada": [(0.6, 0.2), (0.9, 0.5), (1.0, 0.8), (1.0, 1.0)],
    "caido": [(0.45, 0.0), (0.7, 0.0), (0.9, 0.0), (1.0, 0.0)],
}


def esqueleto(variante: str, encolhe: float) -> dict:
    e = dict(ESQUELETOS[variante])
    e["omb_e"], e["omb_d"] = (OMBRO_D[0], -OMBRO_D[1]), OMBRO_D
    e["qua_e"], e["qua_d"] = (QUADRIL[0], -QUADRIL[1]), QUADRIL
    for k, v in list(e.items()):
        if isinstance(v, tuple):
            e[k] = (v[0] * encolhe, v[1])
    return e


def metade_de_cima(e: dict, abre: float) -> dict:
    """Corte de katana: a parte de cima do corpo se separa da cintura."""
    out = dict(e)
    o, ang = (0.5 + 6.0 * abre, 1.6 * abre), 0.16 * abre
    for k in ("cab", "omb_e", "omb_d", "cot_e", "cot_d", "mao_e", "mao_d", "qua_e", "qua_d"):
        out[k] = gira(soma(e[k], (-0.5, 0)), ang, o)
    out["corte"] = (o, ang)
    return out


def respingos(q: Quadro, rnd: random.Random, origem, ang: float, abertura: float, n: int, alcance: tuple,
              voando: bool = False) -> None:
    """Gotas soltas no ar (voando) ou só sobre o que já está desenhado, como a roupa."""
    U, V = q.uv()
    p = q.peca()
    for _ in range(n):
        a = ang + rnd.uniform(-abertura, abertura)
        dist = rnd.uniform(*alcance)
        c = soma(origem, (math.cos(a), math.sin(a)), dist)
        r = rnd.uniform(0.45, 1.1) * (1.3 if voando else 1.0)
        p.add(circulo(U, V, c[0], c[1], r), SANGUE)
        if not voando and rnd.random() < 0.4:
            p.add(capsula(U, V, c, soma(c, (math.cos(a), math.sin(a)), rnd.uniform(1.2, 2.6)), 0.4), SANGUE)
    if not voando:
        p.corta((q.idx == 0) | (q.idx == TINTA))
    q.compor(p, "fora" if voando else None)


def mao_aberta(q: Quadro, p: dict, punho, mao_c, cor_mao: int, cor_luz: int) -> None:
    U, V = q.uv()
    a = math.atan2(mao_c[1] - punho[1], mao_c[0] - punho[0])
    m = q.peca().add(circulo(U, V, mao_c[0], mao_c[1], 1.55), cor_mao)
    for da in (-0.55, -0.15, 0.25, 0.62):
        base = soma(mao_c, (math.cos(a + da), math.sin(a + da)), 1.1)
        m.add(capsula(U, V, base, soma(base, (math.cos(a + da * 1.3), math.sin(a + da * 1.3)), 1.5), 0.5), cor_mao)
    ap = a - 1.35
    base = soma(mao_c, (math.cos(ap), math.sin(ap)), 1.2)
    m.add(capsula(U, V, base, soma(base, (math.cos(ap + 0.4), math.sin(ap + 0.4)), 1.3), 0.5), cor_mao)
    m.pinta(circulo(U, V, mao_c[0] - 0.4, mao_c[1] - 0.4, 0.7), cor_luz)
    q.compor(m)


def membro(q: Quadro, a, b, c, r0: float, r1: float, r2: float, cor_a: int, cor_b: int, luz: int | None = None):
    U, V = q.uv()
    m = q.peca().add(capsula(U, V, a, b, r0, r1), cor_a)
    m.add(capsula(U, V, b, c, r1, r2), cor_b)
    if luz is not None:
        m.pinta(capsula(U, V, mistura(a, b, 0.2), mistura(a, b, 0.85), 0.45), luz)
    q.compor(m)


def bota_deitada(q: Quadro, p: dict, joe, pe, costas: bool) -> None:
    U, V = q.uv()
    a = math.atan2(pe[1] - joe[1], pe[0] - joe[0])
    lado = 1 if pe[1] >= 0 else -1
    dir_pe = a + (0.9 * lado if costas else -0.5 * lado)
    ponta = soma(pe, (math.cos(dir_pe), math.sin(dir_pe)), 2.2)
    b = q.peca().add(capsula(U, V, pe, ponta, 1.6, 1.8), p["bota"])
    b.pinta(circulo(U, V, ponta[0], ponta[1], 1.0), p["bota_luz"])
    if "sola" in p:
        b.pinta(capsula(U, V, soma(pe, (math.cos(dir_pe), math.sin(dir_pe)), 0.3), ponta, 0.45), p["sola"])
    q.compor(b)


def tronco_deitado(q: Quadro, d: dict, e: dict, rnd: random.Random, so: str | None = None) -> None:
    """so='cima' ou 'baixo' desenha só uma metade (corte)."""
    p = d["pal"]
    U, V = q.uv()
    costas = e["costas"]
    ombros = capsula(U, V, e["omb_e"], e["omb_d"], 2.4)
    meio_e = mistura(e["omb_e"], e["qua_e"], 0.55)
    meio_d = mistura(e["omb_d"], e["qua_d"], 0.55)
    peito = q.poli([soma(e["omb_e"], (0.6, 0)), soma(e["omb_d"], (0.6, 0)), soma(meio_d, (0, -0.8)),
                    soma(e["qua_d"], (0, 1.4)), soma(e["qua_e"], (0, -1.4)), soma(meio_e, (0, 0.8))])
    quadris = capsula(U, V, e["qua_e"], e["qua_d"], 2.2)
    cintura_u = e["qua_e"][0] + 2.2
    t = q.peca().add(ombros | peito, p["roupa"]).add(quadris, p["calca"])
    t.pinta(U < cintura_u - 0.6, p["calca"])
    eixo_c = mistura(e["omb_e"], e["omb_d"], 0.5)
    eixo_b = mistura(e["qua_e"], e["qua_d"], 0.5)
    t.aro(p["roupa_esc"], U > cintura_u)
    if d["cabeca"] == "capacete":
        t.pinta(ret(U, V, cintura_u - 1.4, cintura_u, -9, 9), p["cinto"])
        t.pinta(ret(U, V, cintura_u - 1.6, cintura_u + 0.2, eixo_b[1] - 1.0, eixo_b[1] + 1.0), p["roupa_luz"] if costas else p["cinto"])
        if costas:
            c = mistura(eixo_c, eixo_b, 0.38)
            t.pinta(q.poli([(c[0] + 1.6, c[1] - 3.2), (c[0] + 0.4, c[1] - 1.0), (c[0] + 1.4, c[1]), (c[0] + 0.4, c[1] + 1.0),
                            (c[0] + 1.6, c[1] + 3.2), (c[0] - 1.0, c[1] + 1.6), (c[0] - 1.6, c[1]), (c[0] - 1.0, c[1] - 1.6)]),
                    p["emblema"])
            for lado in (-1, 1):
                t.pinta(elipse(U, V, eixo_c[0] - 0.4, eixo_c[1] + 3.6 * lado, 1.4, 1.8), p["roupa_luz"])
    elif d["cabeca"] == "balaclava":
        if costas:
            t.pinta(ret(U, V, cintura_u + 0.4, cintura_u + 3.4, eixo_b[1] - 3.2, eixo_b[1] + 3.2), p["roupa_esc"])
            c = mistura(eixo_c, eixo_b, 0.3)
            t.pinta(elipse(U, V, c[0], c[1], 1.8, 2.4), p["logo"])
            t.pinta(circulo(U, V, c[0] + 0.2, c[1] - 0.9, 0.5) | circulo(U, V, c[0] + 0.2, c[1] + 0.9, 0.5), p["roupa_esc"])
            for lado in (-1, 1):
                t.pinta(linha(U, V, [(eixo_c[0] - 1.0, eixo_c[1] + 1.4 * lado), (eixo_c[0] - 4.0, eixo_c[1] + 1.6 * lado)], 0.45),
                        p["cordao"])
        else:
            t.pinta(elipse(U, V, eixo_c[0] - 1.6, eixo_c[1], 2.6, 4.2), p["roupa_esc"])
        t.pinta(linha(U, V, [(cintura_u + 1.4, eixo_b[1] - 4.0), (cintura_u + 1.0, eixo_b[1] + 4.0)], 0.45), p["roupa_esc"])
    elif d["cabeca"] == "cabelo":
        t.pinta(ret(U, V, cintura_u - 1.2, cintura_u, -9, 9), p["bota"])
        if costas:
            t.pinta(q.poli([(eixo_c[0] + 2.4, eixo_c[1] - 1.8), (eixo_c[0] + 2.4, eixo_c[1] + 1.8), (eixo_c[0] - 0.8, eixo_c[1])]), p["pele"])
            c = mistura(eixo_c, eixo_b, 0.3)
            cc = (c[0], c[1] - 2.8)
            t.pinta(circulo(U, V, cc[0] + 0.5, cc[1] - 0.8, 1.0) | circulo(U, V, cc[0] + 0.5, cc[1] + 0.8, 1.0)
                    | q.poli([(cc[0] + 0.8, cc[1] - 1.8), (cc[0] + 0.8, cc[1] + 1.8), (cc[0] - 1.7, cc[1])]), p["coracao"])
            t.pinta(circulo(U, V, cc[0] + 0.8, cc[1] - 1.0, 0.45), p["coracao_luz"])
        t.pinta(linha(U, V, [(eixo_c[0] - 3, eixo_c[1] - 3.5), (eixo_b[0] + 4, eixo_b[1] - 2.0)], 0.45), p["roupa_esc"])
    elif d["cabeca"] == "careca":
        t.pinta(linha(U, V, [eixo_c, (cintura_u, eixo_b[1])], 0.5), p["listra"])
        for lado in (-1, 1):
            t.pinta(linha(U, V, [soma(e["omb_e" if lado < 0 else "omb_d"], (0, -1.6 * lado)),
                                 soma(e["qua_e" if lado < 0 else "qua_d"], (2.4, -0.8 * lado))], 0.5), p["listra"])
    if so:
        uc, vc = q.uv(*e["corte"]) if so == "cima" else (U - 0.5, V)
        fora = uc < 0 if so == "cima" else uc >= 0
        t.corta(fora)
        q.compor(t)
        ferida = q.peca().add(t.m & (np.abs(uc) < 1.2), SANGUE)
        ferida.pinta(t.m & (np.abs(uc) < 0.6), CARNE)
        ferida.pinta(t.m & (np.abs(uc) < 1.2) & (np.abs(vc) < 0.8), OSSO)
        q.compor(ferida, None)
    else:
        q.compor(t)


def capa_chao(q: Quadro, p: dict, e: dict, rnd: random.Random, por_cima: bool) -> None:
    U, V = q.uv()
    ou = e["omb_e"][0]
    if por_cima:
        pts = [(ou + 1.2, -7.2), (ou - 4, -9.4), (-4, -10.2), (-9.5, -9.0), (-12.0, -6.4), (-10.6, -4.6), (-12.8, -2.0),
               (-11.0, 0.0), (-13.2, 2.6), (-11.6, 5.0), (-12.4, 7.6), (-8.0, 9.8), (-3, 10.0), (ou - 4, 9.2), (ou + 1.2, 7.2)]
    else:
        pts = [(ou + 1.0, -7.0), (ou - 5, -12.0), (-6, -14.4), (-12.4, -12.6), (-15.2, -8.0), (-13.4, -6.2),
               (-15.6, -2.4), (-13.8, 0.4), (-16.0, 3.6), (-14.2, 6.0), (-15.0, 9.8), (-10.6, 13.8), (-4, 14.4),
               (ou - 5, 12.0), (ou + 1.0, 7.0)]
    c = q.peca().add(q.poli(pts), p["capa"])
    c.aro(p["capa_luz"])
    for v0 in (-6.0, -2.4, 1.6, 5.4):
        pe = (-14.5 if not por_cima else -11.4, v0 * (1.9 if not por_cima else 1.45))
        topo = (ou - 1.0, v0 * 0.85)
        c.pinta(linha(U, V, [topo, mistura(topo, pe, 0.5), pe], 0.45), p["capa_esc"])
        c.pinta(linha(U, V, [soma(topo, (-1.5, 0.9)), soma(mistura(topo, pe, 0.6), (0, 0.9))], 0.4), p["capa_luz"])
    if not por_cima:
        c.pinta(q.poli([(ou + 0.5, -6.6), (ou - 4, -10.4), (-3, -12.0), (-2, -9.0), (ou - 2, -6.2)]), p["forro"])
        c.pinta(q.poli([(ou + 0.5, 6.6), (ou - 4, 10.4), (-3, 12.0), (-2, 9.0), (ou - 2, 6.2)]), p["forro"])
    q.compor(c)


def cabeca_deitada(q: Quadro, d: dict, c, costas: bool) -> None:
    p = d["pal"]
    U, V = q.uv(c)
    tipo = d["cabeca"]
    h = q.peca()
    if tipo == "capacete":
        for lado in (-1, 1):
            h.add(q.poli([(1.6, 2.6 * lado), (2.8, 3.8 * lado), (5.6, 6.0 * lado), (0.6, 4.0 * lado)], c), p["cabeca"])
            h.pinta(q.poli([(2.0, 3.6 * lado), (4.4, 5.4 * lado), (1.6, 4.1 * lado)], c), p["orelha"])
        if costas:
            h.add(circulo(U, V, 0, 0, 3.6), p["pele"])
            h.pinta(U < -0.4, p["barba"])
            h.pinta(linha(U, V, [(-2.6, -1.4), (-1.4, 0), (-2.6, 1.4)], 0.45), p["barba_luz"])
            h.pinta(circulo(U, V, -1.6, 0, 0.6), FURO)
            h.pinta(circulo(U, V, -0.2, 0, 0.55), p["pele_esc"])
            h.add(circulo(U, V, 0.6, 0, 4.1) & (U > 0.9), p["cabeca"])
            h.pinta(circulo(U, V, 0.6, 0, 4.1) & (U > 0.9) & (U < 1.9), p["cabeca_esc"])
            h.pinta(circulo(U, V, 3.2, -1.0, 0.9), p["cabeca_luz"])
            for lado in (-1, 1):
                h.add(circulo(U, V, 1.5, 1.7 * lado, 1.2), p["lente"])
                h.pinta(circulo(U, V, 1.8, 1.7 * lado - 0.4, 0.45), p["lente_luz"])
                h.pinta(linha(U, V, [(0.1, 1.0 * lado), (0.1, 2.2 * lado)], 0.4), TINTA)
        else:
            h.add(circulo(U, V, 0, 0, 4.0), p["cabeca_esc"])
            h.add(circulo(U, V, 0.2, 0, 3.0), p["cabeca"])
            h.pinta(circulo(U, V, 1.0, -0.9, 1.1), p["cabeca_luz"])
            h.pinta(ret(U, V, -0.6, 0.4, -4, 4), p["alca"])
    elif tipo == "balaclava":
        h.add(circulo(U, V, 0, 0, 3.5), p["cabeca"])
        if costas:
            h.pinta(ret(U, V, -0.4, 1.3, -2.5, 2.5), p["pele"])
            h.pinta(ret(U, V, 0.0, 1.0, -1.9, -0.6) | ret(U, V, 0.0, 1.0, 0.6, 1.9), OSSO)
            h.pinta(circulo(U, V, 0.4, -1.2, 0.35) | circulo(U, V, 0.4, 1.2, 0.35), TINTA)
            h.pinta(circulo(U, V, -1.9, 0, 0.75), p["pele"])
        h.pinta(circulo(U, V, 1.4, -1.2, 1.0), p["cabeca_luz"])
    elif tipo == "cabelo":
        h.add(circulo(U, V, 0, 0, 3.7), p["cabeca"])
        for lado in (-1, 1):
            h.add(elipse(U, V, -0.4, 3.6 * lado, 1.0, 0.8), p["pele"])
        if costas:
            h.add(circulo(U, V, -0.6, 0, 3.1), p["pele"])
            h.add(q.poli([(3.6, -3.2), (1.0, -2.4), (2.0, -0.6), (0.8, 0.8), (1.8, 2.6), (3.6, 3.0)], c), p["cabeca"])
            h.pinta(linha(U, V, [(0.0, -2.0), (0.0, -0.8)], 0.4) | linha(U, V, [(0.0, 0.8), (0.0, 2.0)], 0.4), TINTA)
            h.pinta(elipse(U, V, -2.0, 0, 0.8, 1.0), FURO)
        else:
            h.pinta(linha(U, V, [(2.4, -1.6), (-1.6, -2.2)], 0.45) | linha(U, V, [(2.6, 0.8), (-1.2, 1.2)], 0.45), p["cabeca_luz"])
    elif tipo == "careca":
        h.add(circulo(U, V, 0, 0, 3.6), p["pele"])
        h.pinta(circulo(U, V, 1.2, -1.0, 1.2), p["cabeca_luz"])
        if costas:
            h.pinta(linha(U, V, [(0.2, -2.0), (0.2, -0.8)], 0.4) | linha(U, V, [(0.2, 0.8), (0.2, 2.0)], 0.4), TINTA)
            h.pinta(linha(U, V, [(-2.0, -1.0), (-2.0, 1.0)], 0.4), TINTA)
        h.add(linha(U, V, [(0.6, -3.6), (3.2, 0.0), (0.6, 3.6)] if costas else [(-0.4, -3.6), (-0.8, 0.0), (-0.4, 3.6)], 0.5), p["fone"])
        for lado in (-1, 1):
            h.add(elipse(U, V, 0.2, 3.9 * lado, 1.7, 1.1), p["fone"])
            h.pinta(elipse(U, V, 0.2, 4.1 * lado, 0.8, 0.45), p["fone_luz"])
    q.compor(h)


def furos(q: Quadro, pontos: list, grande: bool = False) -> None:
    U, V = q.uv()
    f = q.peca()
    for c in pontos:
        f.add(circulo(U, V, c[0], c[1], 1.3 if grande else 1.0), SANGUE)
    for c in pontos:
        f.pinta(circulo(U, V, c[0], c[1], 0.6), FURO)
    q.compor(f, None)


def deitado(nome: str, variante: str, k: int) -> Quadro:
    d = PERS[nome]
    p = d["pal"]
    encolhe, g = MORTES[variante][k]
    n = len(MORTES[variante])
    q = Quadro(64, 64, d["esc"])
    rnd = random.Random(sum(map(ord, nome + variante)))
    e = esqueleto(variante, encolhe)
    costas = e["costas"]
    cima = metade_de_cima(e, min(1.0, (k + 1) / (n - 1))) if variante == "corte" else e
    # capa por baixo
    if d.get("capa") and costas:
        capa_chao(q, p, cima, rnd, False)
    # pernas
    for lado in ("e", "d"):
        qua, joe, pe = e["qua_" + lado], e["joe_" + lado], e["pe_" + lado]
        membro(q, qua, joe, pe, 2.1, 1.8, 1.5, p["calca"], p["calca"], p["calca_luz"])
        bota_deitada(q, p, joe, pe, costas)
    # braços (no chão, por baixo do tronco)
    for lado in ("e", "d"):
        omb, cot, mao_c = cima["omb_" + lado], cima["cot_" + lado], cima["mao_" + lado]
        punho = mistura(cot, mao_c, 0.72)
        membro(q, omb, cot, punho, 1.8, 1.6, 1.4, p["roupa"], p.get("antebraco", p["roupa"]),
               p.get("listra"))
        mao_aberta(q, p, punho, mao_c, p["luva"], p["luva_luz"])
    if variante == "corte":
        U, V = q.uv()
        abre = min(1.0, (k + 1) / (n - 1))
        tripa = q.peca()
        for i in range(5):
            c = (0.8 + abre * 5.6 * (i + 0.5) / 5, 1.6 * abre * (i / 5) + rnd.uniform(-2.5, 2.5))
            tripa.add(circulo(U, V, c[0], c[1], rnd.uniform(1.0, 1.7)), CARNE if i % 2 else SANGUE_ESC)
        q.compor(tripa, None)
        tronco_deitado(q, d, e, rnd, "baixo")
        tronco_deitado(q, d, cima, rnd, "cima")
    else:
        tronco_deitado(q, d, e, rnd)
    if d.get("capa") and not costas:
        capa_chao(q, p, e, rnd, True)
    cabeca_deitada(q, d, cima["cab"], costas)
    # sangue na roupa e feridas (poças e respingos no chão são do jogo: manchas.gd)
    if variante == "tiro":
        respingos(q, random.Random(2), (4.0, 0.0), 0.0, math.pi, int(14 * g), (1, 7))
    elif variante == "escopeta":
        respingos(q, random.Random(7), (4.0, 0.0), 0.0, math.pi, int(36 * g), (1, 9))
    elif variante == "corte":
        respingos(q, random.Random(3), (1.0, 0.0), 0.0, math.pi, int(18 * g), (2, 8))
    elif variante == "pancada":
        respingos(q, random.Random(5), cima["cab"], math.pi, 1.3, int(14 * g), (3, 9))
    if variante == "tiro" and g > 0.2:
        furos(q, [(4.0, -2.2), (2.2, 1.8), (5.4, 2.4)])
    elif variante == "escopeta":
        furos(q, [(3.0 + rnd.uniform(-2, 3), rnd.uniform(-4, 4)) for _ in range(9)] + [(cima["cab"][0] + 1.5, -1.6)], True)
    elif variante == "pancada":
        U, V = q.uv(cima["cab"])
        s = q.peca().add(circulo(U, V, 1.2, -0.6, 1.8) | circulo(U, V, -0.6, 1.4, 1.1), SANGUE)
        s.pinta(circulo(U, V, 1.0, -0.8, 0.6), FURO)
        q.compor(s, None)
    if g and k < 2 and variante != "caido":
        respingos(q, random.Random(k + 11), (6.0, 0.0), 0.0, 1.0, 6, (6, 14), voando=True)
    return q


# ---------------------------------------------------------------- execução do Degustador (de joelhos sobre a vítima)

@dataclass
class Golpe:
    mao_e: tuple = (4.6, -4.4)
    mao_d: tuple = (4.6, 4.4)
    alta_e: bool = False
    alta_d: bool = False
    arma_o: tuple | None = None
    arma_ang: float = 0.0
    escorco: float = 1.0
    sobre: bool = False        # arma acima da cabeça (desenhada por cima)
    duas: float = 0.0
    impacto: bool = False
    clarao: bool = False


def g_soco() -> list:
    out = []
    ordem = ["d", "e", "d"]
    for lado in ordem:
        s = 1 if lado == "d" else -1
        for fase in range(3):
            pos = [(2.4, 4.6 * s), (6.4, 2.4 * s), (10.0, 0.8 * s)][fase]
            guarda = (4.0, -4.0 * s)
            gp = Golpe(impacto=fase == 2)
            if lado == "d":
                gp.mao_d, gp.mao_e, gp.alta_d = pos, guarda, fase == 0
            else:
                gp.mao_e, gp.mao_d, gp.alta_e = pos, guarda, fase == 0
            out.append(gp)
    out.append(Golpe(mao_e=(5.0, -4.0), mao_d=(5.0, 4.0)))
    return out


def g_arma(quadros: list, duas: float) -> list:
    return [Golpe(arma_o=o, arma_ang=a, escorco=esc, sobre=sob, duas=duas, impacto=imp) for o, a, esc, sob, imp in quadros]


EXECUCAO = {  # quadros, quadros de batida, fps
    "sem": (g_soco, [2, 5, 8], 16),
    "taco": (lambda: g_arma([((5, 3), 0.5, 1, False, False), ((3.5, 2.5), 1.6, 0.8, False, False),
                             ((1.5, 1.5), 2.8, 0.55, True, False), ((1.0, 1.0), 3.0, 0.45, True, False),
                             ((3.0, 0.8), 0.2, 0.3, True, False), ((6.5, 0.5), 0.05, 0.72, False, True),
                             ((6.0, 0.5), 0.1, 0.8, False, False), ((5.0, 1.5), 0.3, 0.9, False, False),
                             ((5, 3), 0.5, 1, False, False)], 2.0), [5], 20),
    "katana": (lambda: g_arma([((5, 3), 0.5, 1, False, False), ((3.0, 1.5), 0.2, 0.5, True, False),
                               ((2.0, 0.5), 0.0, 0.22, True, False), ((2.0, 0.3), 0.0, 0.18, True, False),
                               ((4.0, 0.3), 0.0, 0.25, True, False), ((7.0, 0.0), 0.0, 0.38, False, True),
                               ((7.0, 0.0), 0.0, 0.38, False, False), ((6.0, 0.5), 0.0, 0.55, False, False),
                               ((5, 3), 0.5, 1, False, False)], 2.4), [5], 20),
    "marreta": (lambda: g_arma([((2.5, 4.5), -0.6, 1, False, False), ((2.0, 3.0), 0.8, 0.9, False, False),
                                ((1.0, 2.0), 2.2, 0.7, False, False), ((0.0, 1.0), 3.0, 0.55, True, False),
                                ((-0.5, 0.5), 3.1, 0.5, True, False), ((-0.5, 0.5), 3.1, 0.5, True, False),
                                ((1.0, 0.3), 3.1, 0.3, True, False), ((4.0, 0.0), 0.0, 0.35, True, False),
                                ((6.0, 0.0), 0.0, 0.62, False, True), ((6.0, 0.0), 0.0, 0.62, False, False),
                                ((5.0, 0.5), 0.0, 0.5, False, False), ((2.5, 4.5), -0.6, 1, False, False)], 6.0), [8], 18),
    "fogo": (lambda: [Golpe(arma_o=(7.0, 1.0), escorco=0.62), Golpe(arma_o=(7.0, 1.0), escorco=0.62),
                      Golpe(arma_o=(7.0, 1.0), escorco=0.62, impacto=True, clarao=True),
                      Golpe(arma_o=(6.0, 1.0), arma_ang=-0.1, escorco=0.62)], [2], 12),
}
EXECUCAO["cano"] = EXECUCAO["taco"]


def execucao(arma: str | None, gp: Golpe, k: int) -> Quadro:
    d = PERS["degustador"]
    p = d["pal"]
    q = Quadro(112, 112)
    U, V = q.uv()
    for lado in (-1, 1):
        membro(q, (-0.5, 3.0 * lado), (2.6, 7.4 * lado), (-5.6, 9.0 * lado), 2.0, 1.8, 1.5, p["calca"], p["calca"], p["calca_luz"])
        b = q.peca().add(capsula(U, V, (-5.6, 9.0 * lado), (-8.4, 9.6 * lado), 1.6, 1.8), p["bota"])
        b.pinta(circulo(U, V, -8.4, 9.6 * lado, 0.9), p["bota_luz"])
        q.compor(b)
    s = math.sin(k * 0.9) * 0.4
    pts = [(2.0, -6.4), (-1.4, -7.4), (-5.0, -7.4 + s), (-7.8, -5.8 + s), (-8.8, -3.4 + s), (-7.8, -2.0 + s),
           (-9.4, 0.4 + s), (-8.0, 2.4 + s), (-8.6, 4.6 + s), (-6.0, 7.2 + s), (-1.4, 7.4), (2.0, 6.4)]
    capa = q.peca().add(q.poli(pts), p["capa"])
    capa.aro(p["capa_luz"])
    capa.pinta(linha(U, V, [(-2.4, -4.0), (-8.8, -5.2)], 0.45) | linha(U, V, [(-2.4, 3.6), (-9.0, 4.8)], 0.45)
               | linha(U, V, [(-3.4, 0.0), (-9.8, 0.8)], 0.45), p["capa_esc"])
    q.compor(capa)
    ombro_e, ombro_d = (1.6, -5.4), (1.6, 5.4)
    mao_e, mao_d = gp.mao_e, gp.mao_d
    tipo = arma if arma in CORPO else (arma if arma in FOGO else None)
    if gp.arma_o is not None and tipo:
        mao_d = gp.arma_o
        if tipo in FOGO:
            mao_e = gira((APOIO[tipo][0] * gp.escorco, APOIO[tipo][1]), gp.arma_ang, gp.arma_o)
        elif gp.duas:
            mao_e = gira((-gp.duas * gp.escorco, 0.0), gp.arma_ang, gp.arma_o)
    braco(q, p, ombro_e, mao_e, d)
    braco(q, p, ombro_d, mao_d, d)
    corpo(q, d, (1.6, 0.0), 0.0)

    def desenha_arma():
        if gp.arma_o is not None and tipo:
            q.compor(arma_mao(q, tipo, gp.arma_o, gp.arma_ang, 0.0, gp.escorco))
            for m_ in (mao_e, mao_d):
                mao(q, p, m_)

    if gp.sobre:
        cabeca_viva(q, d, (3.4, 0.0))
        desenha_arma()
    else:
        desenha_arma()
        cabeca_viva(q, d, (3.4, 0.0))
    if gp.arma_o is None or not tipo:
        for m_, alta in ((mao_e, gp.alta_e), (mao_d, gp.alta_d)):
            mm = q.peca().add(circulo(U, V, m_[0], m_[1], 2.0 if alta else 1.6), p["luva"])
            mm.pinta(circulo(U, V, m_[0] - 0.5, m_[1] - 0.5, 0.8), p["luva_luz"])
            q.compor(mm)
    if gp.clarao and tipo in FOGO:
        clarao(q, ponta_arma(tipo, gp.arma_o, gp.arma_ang) if gp.escorco == 1 else
               gira((BOCA[tipo] * gp.escorco, 0.0), gp.arma_ang, gp.arma_o), gp.arma_ang, 0.8)
    if gp.impacto:
        alvo = (11.0, 0.0)
        respingos(q, random.Random(k * 31 + 1), alvo, 0.0, math.pi, 9, (1.5, 6.0), voando=True)
        if tipo not in ("katana",) and tipo not in FOGO:
            est = q.peca()
            for a in (-1.2, -0.4, 0.4, 1.2):
                est.add(linha(U, V, [soma(alvo, (math.cos(a), math.sin(a)), 4.0), soma(alvo, (math.cos(a), math.sin(a)), 6.0)], 0.45),
                        CLARAO_LUZ)
            q.compor(est, None)
    return q


# ---------------------------------------------------------------- armas no chão (de perfil, pequenas)

def arma_chao(tipo: str) -> Quadro:
    q = Quadro(40, 20)
    U, V = q.uv()
    p = q.peca()
    if tipo == "pistola":
        p.add(ret(U, V, -5, 5, -2, 0), PISTOLA)
        p.pinta(ret(U, V, -4, 5, -2, -1), PISTOLA_LUZ)
        p.add(q.poli([(-4.5, 0), (-1.5, 0), (-2.2, 4), (-5.2, 4)]), METAL_ESC)
        p.add(linha(U, V, [(-1.5, 0.5), (0.2, 1.6), (0.6, 0.3)], 0.45), METAL_ESC)
    elif tipo == "mp5k":
        p.add(ret(U, V, -8, -6.5, -1.6, 0.6), METAL_ESC)
        p.add(ret(U, V, -6.5, 6, -2.2, 1.0), LARANJA)
        p.pinta(ret(U, V, -6.5, 6, -2.2, -1.2), LARANJA_LUZ)
        p.add(ret(U, V, 6, 10, -1.4, -0.2), METAL)
        p.add(q.poli([(0.0, 1.0), (2.6, 1.0), (3.8, 5.6), (1.4, 5.8)]), METAL_ESC)
        p.add(q.poli([(-4.6, 1.0), (-2.4, 1.0), (-3.0, 4.4), (-5.0, 4.4)]), METAL_ESC)
        p.add(ret(U, V, 4.4, 5.6, 1.0, 3.4), LARANJA_ESC)
    elif tipo == "doze":
        p.add(q.poli([(-14, -1.2), (-8, -1.8), (-8, 1.2), (-14, 2.6)]), MADEIRA)
        p.pinta(ret(U, V, -14, -8, -1.8, -0.8), MADEIRA_LUZ)
        p.add(ret(U, V, -8, -3, -1.8, 1.0), METAL)
        p.add(ret(U, V, -3, 14, -1.4, -0.2), METAL_ESC)
        p.pinta(ret(U, V, -3, 14, -1.4, -0.8), METAL_LUZ)
        p.add(ret(U, V, 1, 6.5, -0.2, 1.8), MADEIRA)
        p.add(q.poli([(-7.5, 1.0), (-5.5, 1.0), (-6.4, 3.4), (-8.0, 3.2)]), MADEIRA_ESC)
    elif tipo == "taco":
        p.add(capsula(U, V, (-10, 0), (10, 0), 0.8, 1.9), TACO)
        p.pinta(capsula(U, V, (-6, -0.5), (9.5, -0.9), 0.45), TACO_LUZ)
        p.pinta(ret(U, V, -11, -5, -3, 3), FITA)
        p.add(elipse(U, V, -10.4, 0, 0.6, 1.3), FITA)
    elif tipo == "cano":
        p.add(ret(U, V, -10, 8.5, -1, 1), CANO)
        p.pinta(ret(U, V, -10, 8.5, -1, -0.2), CANO_LUZ)
        p.add(ret(U, V, 8, 10.5, -1.8, 1.8), CANO_ESC)
        p.pinta(ret(U, V, -10, -9, -1, 1), CANO_ESC)
    elif tipo == "katana":
        p.add(ret(U, V, -13, -6.5, -1, 1), TSUKA)
        p.pinta(ret(U, V, -13, -6.5, -0.4, 0.4) & ((np.floor(U) % 2) == 0), TSUKA_LUZ)
        curva = 0.012 * (U + 6) ** 2
        lam = (U >= -6) & (U <= 13.5) & (V >= -1.0 - curva + 0.4 * np.clip(U - 11, 0, 3)) & (V <= 0.2 - curva)
        p.add(lam, LAMINA)
        p.pinta(lam & (V < -0.4 - curva), LAMINA_LUZ)
        p.add(elipse(U, V, -6.3, -0.2, 0.7, 2.2), OURO)
    elif tipo == "marreta":
        p.add(ret(U, V, -11, 7, -0.8, 0.8), MADEIRA)
        p.pinta(ret(U, V, -11, 7, -0.8, -0.1), MADEIRA_LUZ)
        p.add(ret(U, V, 6, 11, -3.8, 3.8), MARRETA)
        p.pinta(ret(U, V, 6, 11, -3.8, -2.8), MARRETA_LUZ)
        p.pinta(ret(U, V, 6, 7, -2.8, 3.8), MARRETA_ESC)
    q.compor(p)
    return q


# ---------------------------------------------------------------- tudo

def previa() -> None:
    esc, linhas = 3, []
    for pers, anims in TABELA.items():
        for anim, info in anims.items():
            linhas.append((f"{pers}/{anim}", Image.open(SAIDA / info["arquivo"])))
    larg = max(im.width for _, im in linhas) * esc + 8
    alt = sum(im.height * esc + 14 for _, im in linhas)
    tela = Image.new("RGBA", (min(larg, 4000), alt), (44, 38, 54, 255))
    d = ImageDraw.Draw(tela)
    y = 0
    for nome, im in linhas:
        d.text((4, y), nome, fill=(255, 210, 63, 255))
        tela.alpha_composite(im.resize((im.width * esc, im.height * esc), Image.NEAREST), (4, y + 12))
        y += im.height * esc + 14
    tela.save(SAIDA / "previa.png")


def main() -> None:
    if SAIDA.exists():
        shutil.rmtree(SAIDA)
    vivo("degustador", FOGO + CORPO)
    vivo("capanga", FOGO + CORPO)
    vivo("gado", ())
    vivo("gigante", ("marreta",), punhos=False)
    for nome in PERS:
        for causa in ("tiro", "escopeta", "corte", "pancada"):
            tira(nome, f"morte_{causa}", [deitado(nome, causa, k) for k in range(len(MORTES[causa]))], 12, (64, 64))
        if nome != "degustador":
            tira(nome, "caido", [deitado(nome, "caido", k) for k in range(len(MORTES["caido"]))], 12, (64, 64))
    for arma in (None,) + FOGO + CORPO:
        chave = "fogo" if arma in FOGO else (arma or "sem")
        poses, batidas, fps = EXECUCAO[chave]
        tira("degustador", f"execucao_{arma or 'sem'}", [execucao(arma, gp, k) for k, gp in enumerate(poses())], fps,
             batidas=batidas)
    for arma in FOGO + CORPO:
        tira("armas", arma, [arma_chao(arma)], minimo=(1, 1))
    (SAIDA / "sprites.json").write_text(json.dumps(TABELA, indent=1, ensure_ascii=False), encoding="utf-8")
    previa()
    print("ok:", sum(len(v) for v in TABELA.values()), "animações")


if __name__ == "__main__":
    main()
