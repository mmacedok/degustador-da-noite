"""Motor de pixel art limpa por código: formas chapadas, contorno preto, poucas cores, sem degradê.

Cada quadro tem uma origem (o centro do personagem) e mede em unidades de "humano"; esc > 1 amplia
tudo (o gigante). As formas são máscaras calculadas sobre o centro de cada pixel, em coordenadas
locais: u para a frente do ângulo do quadro local, v para a direita. Uma peça junta formas com cores;
ao compor, ganha contorno preto de 1 px por fora (e por cima do que já estava, separando as partes).
"""
from __future__ import annotations

import math

import numpy as np
from PIL import Image, ImageDraw

PALETA: list = [(0, 0, 0, 0)]
_INDICE: dict = {}


def cor(h: str) -> int:
    """Índice de uma cor 'rrggbb' ou 'rrggbbaa' na paleta global."""
    h = h.lstrip("#").lower()
    if h not in _INDICE:
        rgba = tuple(int(h[i:i + 2], 16) for i in range(0, len(h), 2))
        PALETA.append(rgba + (255,) if len(rgba) == 3 else rgba)
        _INDICE[h] = len(PALETA) - 1
    return _INDICE[h]


TINTA = cor("0b0910")


# ---------------------------------------------------------------- máscaras

def desloca(m: np.ndarray, dx: int, dy: int) -> np.ndarray:
    out = np.zeros_like(m)
    h, w = m.shape
    ys, yd = slice(max(-dy, 0), h - max(dy, 0)), slice(max(dy, 0), h - max(-dy, 0))
    xs, xd = slice(max(-dx, 0), w - max(dx, 0)), slice(max(dx, 0), w - max(-dx, 0))
    out[yd, xd] = m[ys, xs]
    return out


def dilata(m: np.ndarray, diag: bool = False) -> np.ndarray:
    r = m | desloca(m, 1, 0) | desloca(m, -1, 0) | desloca(m, 0, 1) | desloca(m, 0, -1)
    if diag:
        r |= desloca(m, 1, 1) | desloca(m, -1, -1) | desloca(m, 1, -1) | desloca(m, -1, 1)
    return r


def erode(m: np.ndarray) -> np.ndarray:
    return m & desloca(m, 1, 0) & desloca(m, -1, 0) & desloca(m, 0, 1) & desloca(m, 0, -1)


class Quadro:
    def __init__(self, w: int, h: int, esc: float = 1.0):
        self.w, self.h, self.esc = w, h, esc
        self.ox, self.oy = w / 2, h / 2
        self.idx = np.zeros((h, w), np.int16)
        ys, xs = np.mgrid[0:h, 0:w]
        self.X = (xs + 0.5 - self.ox) / esc
        self.Y = (ys + 0.5 - self.oy) / esc

    def uv(self, o=(0.0, 0.0), ang: float = 0.0):
        """Coordenadas locais de cada pixel num referencial com origem o e girado de ang."""
        dx = self.X - o[0]
        dy = self.Y - o[1]
        c, s = math.cos(ang), math.sin(ang)
        return dx * c + dy * s, -dx * s + dy * c

    def poli(self, pts, o=(0.0, 0.0), ang: float = 0.0) -> np.ndarray:
        c, s = math.cos(ang), math.sin(ang)
        glob = [(self.ox + (o[0] + u * c - v * s) * self.esc - 0.5, self.oy + (o[1] + u * s + v * c) * self.esc - 0.5)
                for u, v in pts]
        img = Image.new("1", (self.w, self.h), 0)
        ImageDraw.Draw(img).polygon(glob, fill=1)
        return np.array(img, bool)

    def peca(self) -> "Peca":
        return Peca(self)

    def compor(self, p: "Peca", contorno: str | None = "todo") -> None:
        """contorno: 'todo' (por cima de tudo, separa as partes), 'fora' (só no vazio) ou None."""
        m = p.m
        if contorno:
            borda = dilata(m) & ~m
            if contorno == "fora":
                borda &= self.idx == 0
            self.idx[borda] = TINTA
        self.idx[m] = p.c[m]

    def imagem(self) -> Image.Image:
        lut = np.array(PALETA, np.uint8)
        return Image.fromarray(lut[self.idx], "RGBA")


class Peca:
    def __init__(self, q: Quadro):
        self.q = q
        self.m = np.zeros((q.h, q.w), bool)
        self.c = np.zeros((q.h, q.w), np.int16)

    def add(self, m: np.ndarray, c: int) -> "Peca":
        self.m |= m
        self.c[m] = c
        return self

    def pinta(self, m: np.ndarray, c: int) -> "Peca":
        sel = m & self.m
        self.c[sel] = c
        return self

    def corta(self, m: np.ndarray) -> "Peca":
        self.m &= ~m
        return self

    def aro(self, c: int, onde: np.ndarray | None = None) -> "Peca":
        """Pinta a faixa de 1 px por dentro da borda (realce ou sombra de borda)."""
        anel = self.m & ~erode(self.m)
        if onde is not None:
            anel &= onde
        self.c[anel] = c
        return self


# ---------------------------------------------------------------- pixel art desenhada à mão

def _dobra(a: np.ndarray) -> np.ndarray:
    """EPX/Scale2x: dobra o tamanho sem inventar cor, arredondando as diagonais."""
    p = np.pad(a, 1, mode="edge")
    c, cima, baixo, esq, dir_ = a, p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]
    out = np.repeat(np.repeat(a, 2, 0), 2, 1)
    for dy, dx, v, h, ov, oh in ((0, 0, cima, esq, baixo, dir_), (0, 1, cima, dir_, baixo, esq),
                                 (1, 0, baixo, esq, cima, dir_), (1, 1, baixo, dir_, cima, esq)):
        troca = (v == h) & (h != ov) & (v != oh)
        out[dy::2, dx::2] = np.where(troca, v, c)
    return out


class Mapa:
    """Desenho em texto: cada letra é uma cor da legenda, '.' é vazio. A âncora (x, y) é o ponto do
    desenho (em pixels, contados das bordas) que vai parar na posição pedida."""

    def __init__(self, linhas: list, legenda: dict, ancora: tuple | None = None):
        w = max(len(ln) for ln in linhas)
        self.a = np.array([[0 if ch == "." else legenda[ch] for ch in ln.ljust(w, ".")] for ln in linhas], np.int16)
        self.h, self.w = self.a.shape
        self.ancora = ancora if ancora is not None else (self.w / 2, self.h / 2)
        self.oito = _dobra(_dobra(_dobra(self.a)))


def carimbo(q: "Quadro", mapa: Mapa, pos, ang: float = 0.0, escorco: float = 1.0, espelha: bool = False) -> "Peca":
    """Carimba um Mapa girado (rotação sem borrar, à moda RotSprite). Sem giro sai pixel a pixel.
    escorco < 1 encurta o desenho ao longo do eixo x."""
    ax, ay = mapa.ancora
    if espelha:
        ay = mapa.h - ay
    reto = abs(ang) < 0.06 and escorco == 1.0
    if reto:
        ang = 0.0
        pos = (math.floor(pos[0] - ax + 0.5) + ax, math.floor(pos[1] - ay + 0.5) + ay)
    U, V = q.uv(pos, ang)
    x = U / escorco + ax
    y = V + ay
    if espelha:
        y = mapa.h - y
    fonte, k = (mapa.a, 1) if reto else (mapa.oito, 8)
    i = np.floor(x * k + 1e-6).astype(int)
    j = np.floor(y * k + 1e-6).astype(int)
    dentro = (i >= 0) & (j >= 0) & (i < mapa.w * k) & (j < mapa.h * k)
    p = q.peca()
    p.c[dentro] = fonte[j[dentro], i[dentro]]
    p.m = p.c > 0
    return p

# ---------------------------------------------------------------- formas (coordenadas locais)

def elipse(U, V, cu, cv, ru, rv):
    return ((U - cu) / ru) ** 2 + ((V - cv) / rv) ** 2 <= 1.0


def circulo(U, V, cu, cv, r):
    return (U - cu) ** 2 + (V - cv) ** 2 <= r * r


def superelipse(U, V, cu, cv, ru, rv, p=2.6):
    return np.abs((U - cu) / ru) ** p + np.abs((V - cv) / rv) ** p <= 1.0


def dist_seg(U, V, a, b):
    ax, ay = a
    bx, by = b
    vx, vy = bx - ax, by - ay
    l2 = vx * vx + vy * vy
    t = np.clip(((U - ax) * vx + (V - ay) * vy) / l2, 0.0, 1.0) if l2 > 0 else np.zeros_like(U)
    return np.hypot(U - (ax + t * vx), V - (ay + t * vy)), t


def capsula(U, V, a, b, r, r2=None):
    """Bastão de a até b, raio r (ou afinando de r até r2)."""
    d, t = dist_seg(U, V, a, b)
    return d <= (r if r2 is None else r + (r2 - r) * t)


def linha(U, V, pts, r=0.5):
    m = np.zeros(U.shape, bool)
    for a, b in zip(pts, pts[1:]):
        m |= capsula(U, V, a, b, r)
    return m


def ret(U, V, u0, u1, v0, v1):
    return (U >= u0) & (U < u1) & (V >= v0) & (V < v1)


def setor(U, V, c, r0, r1, a0, a1):
    """Faixa de anel entre os ângulos a0 e a1 (rad, qualquer ordem)."""
    d = np.hypot(U - c[0], V - c[1])
    a = np.arctan2(V - c[1], U - c[0])
    lo, hi = min(a0, a1), max(a0, a1)
    meio = (lo + hi) / 2
    dif = np.abs((a - meio + math.pi) % math.tau - math.pi)
    return (d >= r0) & (d <= r1) & (dif <= (hi - lo) / 2)


def gira(p, ang: float, o=(0.0, 0.0)):
    c, s = math.cos(ang), math.sin(ang)
    return o[0] + p[0] * c - p[1] * s, o[1] + p[0] * s + p[1] * c


def soma(a, b, k: float = 1.0):
    return a[0] + b[0] * k, a[1] + b[1] * k


def mistura(a, b, k: float):
    return a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k
