"""Armas desenhadas à mão: na mão (vistas de cima, apontando para +x) e no chão (de perfil).

Cada Mapa é um desenho em texto; a âncora é o ponto que a mão do gatilho segura. Quem carimba
(pixel.carimbo) gira sem borrar e o compositor põe o contorno preto por fora.
"""
from __future__ import annotations

from pixel import Mapa, Quadro, carimbo, cor, gira

LEGENDA = {
    "k": cor("0b0910"),
    # aço escuro -> brilho
    "a": cor("23252e"), "b": cor("404452"), "c": cor("6a7183"), "d": cor("a3abbd"), "e": cor("edf1fa"),
    # madeira escura -> clara (veio)
    "1": cor("4a2a14"), "2": cor("74441f"), "3": cor("a46a33"), "4": cor("d0974f"), "5": cor("eab976"),
    # laranja da MP5K
    "o": cor("a84208"), "O": cor("f26d12"), "P": cor("ffa23c"), "Q": cor("ffd089"),
    # taco claro
    "t": cor("94683a"), "T": cor("c99a5e"), "U": cor("e8c48a"), "V": cor("fde5b6"),
    # fita e empunhadura
    "q": cor("26222e"), "r": cor("4c4660"), "R": cor("7b7496"),
    # ouro e latão
    "y": cor("a9701a"), "Y": cor("f2c040"), "z": cor("fff0a0"),
    # cabo de katana e lâmina
    "v": cor("34204e"), "n": cor("7d54b0"), "l": cor("8991a6"), "L": cor("d5dbe9"), "W": cor("ffffff"),
    # cartucho
    "x": cor("8c1420"), "X": cor("e0313c"),
}


def _m(linhas: list, ancora: tuple) -> Mapa:
    return Mapa(linhas, LEGENDA, ancora)


# ---------------------------------------------------------------- na mão (vistas de cima)

PISTOLA = _m([
    "..ddddddddd..",
    ".kcdcdcccceck",
    "akckckkaaccca",
    "abbbbbbbbbbba",
    "..aa.........",
], (3, 2.5))

# a mesma com o ferrolho recuado: o cano aparece na frente
PISTOLA_COICE = _m([
    "ddddddddd....",
    "cdcdcccceck..",
    "kckckkaaccccd",
    "abbbbbbbbbaaa",
    "..aa.........",
], (3, 2.5))

MP5K = _m([
    "........aa......",
    "....PPPQQPPPPe..",
    "aabdOPkkkkPPkbcd",
    "abbcOOOOOOOOkbba",
    "aa..ooooooooo...",
    ".......baa......",
    "........bba.....",
], (3, 3))

DOZE = _m([
    "kk44........................",
    "q45554443.cddc..............",
    "q34444333bccccddddddddddddzk",
    "q22222222abbbbbbbbbbbbbbbbba",
    "kk22......aaaaaaaaaaaaaaa...",
    "..11........................",
], (9, 3.0))

BOMBA = _m([
    "455554",
    "343343",
    "232232",
    "122221",
], (0, 2))

TACO = _m([
    "qq............UVVVVVVU..",
    "qRqr.......TUUUVVUUUUUt.",
    "qrRrRrRTTTTTUUUUUtUUUUUt",
    "qqrqrqrtttttTTTTTTTTTTTt",
    "qq............tttttttt..",
], (4, 2.5))

CANO = _m([
    "..............cd........",
    "qRqrqRdeeddddeeeddddd...",
    "qrRrqrcddccccdddccccdd..",
    "qqqqqqbbbbbbbbccbbbccdd.",
    "..............bb...bccd.",
    "...................bccc.",
    "...................abbb.",
    "...................kkkk.",
], (3, 2.5))

KATANA = _m([
    ".......yY..................",
    "qvnvvnvzY.....WWWWWWWWWWW..",
    "vnvnnvnYyWWWWWLLLLLLLLLLLW.",
    "qvvnvvnyYlllllllllllll.....",
    ".......yy..................",
], (4, 2.5))

MARRETA = _m([
    "...............cdeeeedc.",
    "...............cddddddcb",
    "...............bccccccca",
    "qRqr55555554444abbbbbbba",
    "qrRr44444433333abkkaabaa",
    "qqrq33322222222abkkaabaa",
    "...............abbbbbbba",
    "...............bcccccccb",
    "...............aaaaaaaa.",
], (4, 4.5))

NA_MAO = {"pistola": PISTOLA, "mp5k": MP5K, "doze": DOZE, "taco": TACO, "cano": CANO, "katana": KATANA,
          "marreta": MARRETA}

FOGO = ("pistola", "mp5k", "doze")
CORPO = ("taco", "cano", "katana", "marreta")
BOCA = {"pistola": 10.0, "mp5k": 13.0, "doze": 19.5}    # distância da mão até a boca do cano
ALCANCE = {"taco": 19.5, "cano": 19.0, "katana": 22.5, "marreta": 19.5}  # da mão à ponta (corpo a corpo)
APOIO = {"pistola": (-0.5, -1.8), "mp5k": (7.0, -1.0), "doze": (9.0, -1.0)}  # mão esquerda
BOMBA_X = 6.5                                             # início da telha, à frente do gatilho


def arma_mao(q: Quadro, tipo: str, o, ang: float, bomba: float = 0.0, escorco: float = 1.0, coice: bool = False):
    """Peça da arma com a mão do gatilho em o. escorco < 1 encurta a arma (apontada para cima ou
    para baixo); bomba desloca a telha da doze; coice recua o ferrolho da pistola."""
    mapa = PISTOLA_COICE if coice and tipo == "pistola" else NA_MAO[tipo]
    p = carimbo(q, mapa, o, ang, escorco)
    if tipo == "doze":
        telha = carimbo(q, BOMBA, gira(((BOMBA_X + bomba) * escorco, 0.0), ang, o), ang, escorco)
        p.add(telha.m, 0)
        p.c[telha.m] = telha.c[telha.m]
    return p


def ponta_arma(tipo: str, o, ang: float, escorco: float = 1.0):
    return gira((BOCA[tipo] * escorco, 0.0), ang, o)


# ---------------------------------------------------------------- no chão (de perfil)

CHAO = {
    "pistola": [
        ".kk........kk.",
        "deeeeeeeeeeed.",
        "cdkckcddddddca",
        "cckckccaaccccb",
        "bbbbbbbbbbbbbk",
        ".acbbacaak....",
        ".aqRqa..a.....",
        "aqRqqaaaa.....",
        "aqqRqa........",
        "aqRqqa........",
        "aaaaaa........",
    ],
    "mp5k": [
        "........kk...........aa.....",
        ".....ddddddddddddddddddd....",
        "aa..PQQQQQQQQQQQPPPPPPPccc..",
        "abbbOPPPkkkkPPPPPPPPPOOcbccd",
        "abbbOOOOOOOOOOOOkkOkkOOaaaaa",
        "a...ooooooooooooooooooo.....",
        "a....aqRqa..bbcaaa..oOo.....",
        "aa...aqRqak..bbca...oOo.....",
        ".....aqqa.k..abbca..ooo.....",
        ".....aaaakk..abbca..........",
        "..............abbba.........",
        "...............aaaa.........",
    ],
    "doze": [
        "............................kk..y.",
        "kk..........cddddddddddddddddddddd",
        "q4555555543cccddcbbbbbbbbbbbbbbbbb",
        "q4444444433bccccbaaaaaaaaaaaaaaaaa",
        "q333333333abbbbbb455554455554cccc.",
        "q33332222.aaakkaa343434343434.....",
        "q222222...4a..k...232323232323....",
        "k2222....343......................",
        "kk.......33.......................",
    ],
    "taco": [
        "......................VVVVVVV...",
        "kk..............TTUUUUUUUUUUUUU.",
        "qRqRqRqRqTTTTTTTUUUtUUUUUtUUUUUt",
        "qrqrqrqrqtttttttTTTTTTtTTTTTTTTt",
        "kk..............ttttttttttttttt.",
        "......................ttttttt...",
    ],
    "cano": [
        "........................cdd....",
        "cqRqRqRqRddddeeeeeedddddeeedd..",
        "bqrqrqrqrccccdddddcccccccddcdd.",
        "aqqqqqqqqbbbbccccbbbbbbbbccbccd",
        "........................bbb.ccd",
        "............................bcd",
        "...........................aaaa",
        "...........................kkkk",
    ],
    "katana": [
        ".........Y.........................",
        ".........Y.................WWWWWWW.",
        "qvnvnvnvnYWWWWWWWWWWWWWWWWWLLLLLLLW",
        "qnvvnvvnvYLLLLLLLLLLLLLLLLLllllll..",
        "vvvvvvvvvylllllllllllll............",
        ".........y.........................",
    ],
    "marreta": [
        "..........................cdeeeedc",
        "..........................cddddddc",
        "..........................bccccccb",
        "qRqRqRqr555555555555555444abbbbbba",
        "qrqrqrqr444444444444444333abkaakba",
        "qqqqqqqq333322223333222222abbbbbba",
        "..........................aaaaaaaa",
        "..........................bcccccca",
        "..........................aaaaaaaa",
    ],
}


def arma_chao(tipo: str) -> Quadro:
    q = Quadro(48, 24)
    q.compor(carimbo(q, _m(CHAO[tipo], (len(CHAO[tipo][0]) // 2, len(CHAO[tipo]) // 2)), (0.0, 0.0)))
    return q
