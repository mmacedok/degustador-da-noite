"""Plantas dos andares do prédio do Discord: confere, desenha em arte/_planejamento/plantas-discord.html
e escreve scripts/mapas.gd. Os móveis ficam em moveis.py.

Cada sala é a soma de formas em ladrilhos: r retângulo, c retângulo chanfrado, o elipse, l traço grosso.
Porta e vidro são dados pelas duas salas e um ponto; o lugar exato é o encaixe mais próximo.
Uso: python tools/fases/plantas.py [--ascii]
"""
import math, random, re, sys
from collections import deque
from pathlib import Path

from PIL import Image

from moveis import MOVEIS

C = 16
RAIZ = Path(__file__).resolve().parents[2]
ARTE = RAIZ / "arte/cenario/discord"
OBJETOS = dict(re.findall(r'^\t"([\w-]+)": \{([^{}]*)\}', (RAIZ / "scripts/cenario.gd").read_text(encoding="utf8"), re.M))
SOLIDOS = {n for n, info in OBJETOS.items() if '"solido": true' in info}
# peças que no jogo são gente: tipo, variante e para onde a arte olha
GENTE = {**{f"2/jogador-{k + 1}": ("lol", k, -90) for k in range(4)}, "4/diretor": ("executivo", 0, 90), "4/suborno": ("executivo", 1, 90), "3/rian": ("rian", 0, 90)}
ARMA = {"MP5K": "1", "PISTOLA": "2", "DOZE": "3", "TACO": "4", "CANO": "5", "KATANA": "6", "MARRETA": "7"}
CORES = ["#3a3560", "#37405a", "#4a3a58", "#2f4858", "#54344a", "#40452f", "#4a4038", "#2c4a4a"]
INIMIGO = {"p": "P", "s": "D", "u": "M", "m": "T"}

ANDARES = [
    dict(nome="Andar 1: Contas hackeadas", tema="portaria", titulo="ANDAR 1  CONTAS HACKEADAS", fala="CHEGA DE CONVERSA", forma="saguão de oito lados, com alas tortas em volta", tam=(56, 40),
        salas={
            "RUA": [("r", 1, 33, 54, 38)], "SAGUÃO": [("c", 17, 16, 38, 31, 5)],
            "ESPERA": [("c", 5, 20, 15, 31, 2)], "RECLAMAÇÕES": [("r", 40, 20, 50, 26), ("r", 40, 26, 45, 31)],
            "ATENDIMENTO": [("r", 20, 7, 35, 14), ("r", 20, 11, 35, 14)], "ARQUIVO": [("r", 9, 11, 18, 18), ("r", 3, 14, 18, 18)],
            "T.I.": [("c", 37, 5, 45, 18, 2)], "BANHEIRO": [("r", 47, 12, 52, 18)], "ESCADA": [("c", 23, 1, 32, 5, 2)]},
        portas=[("RUA", "SAGUÃO", 28, 32), ("RUA", "RECLAMAÇÕES", 43, 32), ("SAGUÃO", "ESPERA", 16, 26), ("SAGUÃO", "RECLAMAÇÕES", 39, 22),
            ("ESPERA", "ARQUIVO", 8, 19), ("ARQUIVO", "ATENDIMENTO", 19, 12), ("SAGUÃO", "ATENDIMENTO", 31, 15), ("RECLAMAÇÕES", "T.I.", 42, 19),
            ("RECLAMAÇÕES", "BANHEIRO", 49, 19), ("T.I.", "BANHEIRO", 46, 14), ("T.I.", "ATENDIMENTO", 36, 9), ("ATENDIMENTO", "ESCADA", 27, 6)],
        vidros=[("SAGUÃO", "ATENDIMENTO", 25, 15, 4), ("RUA", "SAGUÃO", 23, 32, 3), ("RUA", "SAGUÃO", 32, 32, 3), ("SAGUÃO", "ESPERA", 16, 21, 2)],
       
        inimigos=[("p", 34, 27, 0), ("m", 33, 20, 1), ("s", 12, 24, 0), ("m", 42, 29, 0), ("p", 48, 22, 1), ("m", 15, 16, 1), ("u", 41, 15, 0), ("p", 24, 12, 0), ("m", 30, 8, 1), ("m", 45, 36, 1)],
        armas=[("PISTOLA", 12, 35), ("TACO", 44, 30), ("DOZE", 8, 17), ("KATANA", 50, 17)], inicio=(8, 35), saida=(28, 2),
        rotas=[("pela esquerda", "#ff3b8d", ["RUA", "SAGUÃO", "ESPERA", "ARQUIVO", "ATENDIMENTO", "ESCADA"]), ("pelo meio", "#ffd23f", ["RUA", "SAGUÃO", "ATENDIMENTO", "ESCADA"]), ("pela direita", "#37e6ff", ["RUA", "RECLAMAÇÕES", "T.I.", "ATENDIMENTO", "ESCADA"])]),
    dict(nome="Andar 2: Chamada de voz", tema="voz", titulo="ANDAR 2  CHAMADA DE VOZ", fala="QUEM TA COM O MICROFONE ABERTO", forma="um headset com microfone", tam=(60, 42),
        salas={
            "SALÃO DO LOL": [("o", 29, 22, 12, 9)], "CANAL AFK": [("c", 5, 23, 15, 31, 3), ("r", 10, 23, 15, 27)], "CABINE": [("c", 5, 12, 15, 21, 3), ("r", 10, 17, 15, 21)],
            "CANAL MÚSICA": [("c", 43, 23, 53, 31, 3), ("r", 43, 23, 48, 27)], "DEPÓSITO": [("c", 43, 12, 53, 21, 3), ("r", 43, 17, 48, 21)],
            "ESCADA": [("c", 7, 3, 20, 10, 5), ("r", 10, 5, 20, 10)], "NARRAÇÃO": [("r", 22, 2, 36, 8), ("r", 24, 8, 34, 11)], "CAPITÃO": [("c", 38, 3, 51, 10, 5), ("r", 38, 5, 48, 10)],
            "RECEPÇÃO": [("c", 9, 33, 40, 37, 2), ("r", 20, 33, 40, 37)], "ELEVADOR": [("o", 47, 36, 5, 3.4), ("r", 42, 34, 47, 38)]},
        portas=[("ELEVADOR", "RECEPÇÃO", 41, 35), ("ELEVADOR", "CANAL MÚSICA", 47, 32), ("RECEPÇÃO", "CANAL AFK", 12, 32), ("RECEPÇÃO", "SALÃO DO LOL", 28, 32),
            ("CANAL AFK", "CABINE", 10, 22), ("CANAL MÚSICA", "DEPÓSITO", 49, 22), ("CABINE", "ESCADA", 12, 11), ("DEPÓSITO", "CAPITÃO", 47, 11),
            ("ESCADA", "NARRAÇÃO", 21, 7), ("NARRAÇÃO", "CAPITÃO", 37, 6), ("SALÃO DO LOL", "CANAL AFK", 16, 23), ("SALÃO DO LOL", "DEPÓSITO", 42, 20)],
        vidros=[("SALÃO DO LOL", "CANAL MÚSICA", 42, 24, 2), ("SALÃO DO LOL", "CABINE", 16, 20, 2)],
       
        inimigos=[("p", 26, 35, 1), ("m", 12, 28, 0), ("s", 12, 14, 0), ("u", 45, 8, 0), ("p", 29, 9, 1), ("p", 24, 6, 0), ("s", 17, 8, 0), ("m", 45, 15, 0), ("p", 51, 26, 0), ("m", 14, 35, 1)],
        armas=[("TACO", 45, 37), ("PISTOLA", 46, 29), ("MP5K", 46, 13), ("KATANA", 41, 8)], inicio=(49, 36), saida=(13, 8),
        rotas=[("pela esquerda", "#ff3b8d", ["ELEVADOR", "RECEPÇÃO", "CANAL AFK", "CABINE", "ESCADA"]), ("pelo salão", "#ffd23f", ["ELEVADOR", "CANAL MÚSICA", "DEPÓSITO", "SALÃO DO LOL", "CANAL AFK", "CABINE", "ESCADA"]), ("pela direita", "#37e6ff", ["ELEVADOR", "CANAL MÚSICA", "DEPÓSITO", "CAPITÃO", "NARRAÇÃO", "ESCADA"])]),
    dict(nome="Andar 3: Moderação", tema="moderacao", titulo="ANDAR 3  MODERAÇÃO", fala="QUE CHEIRO É ESSE", forma="o martelo de BAN, e você entra pelo cabo", tam=(58, 45),
        salas={
            "ENTRADA": [("c", 20, 38, 36, 43, 2)], "PLANTÃO": [("r", 21, 24, 27, 36)], "ALMOXARIFADO": [("r", 29, 24, 35, 36)],
            "SERVIDORES": [("c", 3, 4, 23, 22, 4), ("r", 14, 14, 23, 22), ("r", 16, 4, 23, 10)], "MODERAÇÃO": [("r", 25, 13, 35, 22)],
            "SALA DO RIAN": [("c", 25, 2, 35, 11, 3), ("r", 25, 6, 35, 9)], "BANIDOS": [("r", 37, 4, 50, 11), ("c", 44, 4, 55, 11, 3)], "REFEITÓRIO": [("c", 37, 13, 54, 22, 4), ("r", 37, 13, 45, 22)]},
        portas=[("ENTRADA", "PLANTÃO", 23, 37), ("ENTRADA", "ALMOXARIFADO", 33, 37), ("PLANTÃO", "ALMOXARIFADO", 28, 29), ("PLANTÃO", "SERVIDORES", 21, 23),
            ("PLANTÃO", "MODERAÇÃO", 26, 23), ("ALMOXARIFADO", "MODERAÇÃO", 33, 23), ("SERVIDORES", "MODERAÇÃO", 24, 18), ("MODERAÇÃO", "REFEITÓRIO", 36, 19),
            ("MODERAÇÃO", "SALA DO RIAN", 30, 12), ("SERVIDORES", "SALA DO RIAN", 24, 7), ("SALA DO RIAN", "BANIDOS", 36, 8), ("REFEITÓRIO", "BANIDOS", 41, 12), ("REFEITÓRIO", "BANIDOS", 49, 12)],
        vidros=[("MODERAÇÃO", "REFEITÓRIO", 36, 15, 3), ("ENTRADA", "PLANTÃO", 26, 37, 2)],
        inimigos=[("p", 25, 30, 1), ("m", 33, 34, 0), ("m", 12, 5, 1), ("p", 7, 20, 0), ("u", 22, 12, 1), ("p", 27, 15, 1), ("s", 27, 21, 0), ("m", 44, 18, 1), ("s", 50, 19, 0), ("p", 41, 9, 0), ("m", 50, 8, 1)],
        especiais=[("RIAN", 30, 6, "#b04dff")], armas=[("PISTOLA", 31, 41), ("DOZE", 6, 6), ("TACO", 34, 30), ("MARRETA", 38, 21)], inicio=(24, 41), saida=(53, 7),
        rotas=[("pelos servidores", "#ff3b8d", ["ENTRADA", "PLANTÃO", "SERVIDORES", "SALA DO RIAN", "BANIDOS"]), ("pelo meio", "#ffd23f", ["ENTRADA", "PLANTÃO", "MODERAÇÃO", "SALA DO RIAN", "BANIDOS"]), ("pelo refeitório", "#37e6ff", ["ENTRADA", "ALMOXARIFADO", "MODERAÇÃO", "REFEITÓRIO", "BANIDOS"])]),
    dict(nome="Andar 4: Nitro", tema="nitro", titulo="ANDAR 4  NITRO", fala="EU NÃO VOU PAGAR NADA", forma="um diamante, com a mesa de reunião no centro", tam=(60, 46),
        salas={
            "REUNIÃO": [("o", 29, 21, 11, 7)], "HALL": [("c", 22, 36, 36, 43, 5)], "GALERIA": [("r", 24, 30, 34, 34)],
            "SECRETARIA": [("c", 3, 16, 16, 27, 5), ("r", 10, 16, 16, 27)], "COFRE": [("c", 42, 16, 55, 27, 5), ("r", 42, 16, 48, 27)], "DONO DO NITRO": [("c", 20, 2, 38, 12, 5), ("r", 20, 7, 38, 11), ("r", 22, 8, 36, 12)],
            "JURÍDICO": [("c", 9, 7, 18, 14, 4), ("r", 13, 9, 18, 14)], "MARKETING": [("c", 40, 7, 49, 14, 4), ("r", 40, 9, 45, 14)],
            "SEGURANÇA": [("c", 10, 29, 22, 35, 4), ("r", 14, 29, 22, 33)], "ADEGA": [("c", 36, 29, 48, 35, 4), ("r", 36, 29, 44, 33)]},
        portas=[("HALL", "GALERIA", 29, 35), ("GALERIA", "REUNIÃO", 29, 29), ("GALERIA", "SEGURANÇA", 23, 31), ("GALERIA", "ADEGA", 35, 31), ("SEGURANÇA", "SECRETARIA", 13, 28),
            ("ADEGA", "COFRE", 45, 28), ("SECRETARIA", "REUNIÃO", 17, 21), ("COFRE", "REUNIÃO", 41, 21), ("SECRETARIA", "JURÍDICO", 14, 15), ("COFRE", "MARKETING", 44, 15), ("JURÍDICO", "DONO DO NITRO", 19, 10), ("MARKETING", "DONO DO NITRO", 39, 10)],
        vidros=[("REUNIÃO", "DONO DO NITRO", 29, 13, 5), ("GALERIA", "REUNIÃO", 33, 29, 2)],
       
        inimigos=[("p", 27, 32, 1), ("s", 13, 33, 0), ("m", 20, 30, 0), ("m", 42, 30, 1), ("p", 12, 19, 0), ("u", 49, 17, 0), ("p", 45, 26, 1), ("m", 16, 13, 0), ("p", 46, 12, 1), ("u", 23, 9, 0), ("s", 35, 9, 0)],
        armas=[("PISTOLA", 33, 40), ("TACO", 37, 33), ("MP5K", 53, 22), ("KATANA", 12, 12)], inicio=(29, 41), saida=(29, 8),
        rotas=[("pela esquerda", "#ff3b8d", ["HALL", "GALERIA", "SEGURANÇA", "SECRETARIA", "JURÍDICO", "DONO DO NITRO"]), ("pela reunião", "#ffd23f", ["HALL", "GALERIA", "REUNIÃO", "COFRE", "MARKETING", "DONO DO NITRO"]), ("pela direita", "#37e6ff", ["HALL", "GALERIA", "ADEGA", "COFRE", "MARKETING", "DONO DO NITRO"])]),
    dict(nome="Andar 5: Polvo", tema="cobertura", titulo="COBERTURA  POLVO", fala="O CANDIDATO DO POVO", forma="um polvo: cada corredor é por onde entra um braço", tam=(62, 48),
        salas={
            "ARENA": [("o", 30, 22, 13, 10), ("l", 30, 22, 30, 8, 4), ("l", 30, 8, 33, 3, 4), ("l", 36, 16, 46, 9, 4), ("l", 46, 9, 53, 10, 4), ("l", 38, 22, 49, 20, 4), ("l", 49, 20, 57, 25, 4),
                ("l", 36, 28, 46, 35, 4), ("l", 46, 35, 54, 34, 4), ("l", 24, 28, 14, 35, 4), ("l", 14, 35, 6, 34, 4), ("l", 22, 22, 11, 20, 4), ("l", 11, 20, 4, 25, 4), ("l", 24, 16, 14, 9, 4), ("l", 14, 9, 7, 10, 4), ("r", 28, 30, 32, 36)],
            "ANTESSALA": [("c", 22, 38, 38, 45, 3)]},
        portas=[("ANTESSALA", "ARENA", 29, 37)], vidros=[],
        inimigos=[("p", 12, 11, 0), ("m", 48, 11, 1), ("s", 9, 33, 0), ("u", 51, 34, 0), ("m", 12, 22, 1), ("p", 48, 22, 1)], especiais=[("POLVO", 30, 18, "#ff4d6d")], bracos=[(30, 11), (39, 14), (44, 21), (40, 31), (30, 33), (20, 31), (16, 21), (21, 14)],
        armas=[("PISTOLA", 28, 42), ("DOZE", 53, 10), ("KATANA", 6, 10), ("MP5K", 54, 34), ("MARRETA", 6, 34)], inicio=(25, 43), saida=(33, 3), chefe=(30, 15), rotas=[]),
]


def dentro(f, x, y):
    t, *p = f
    if t == "r": return p[0] <= x <= p[2] and p[1] <= y <= p[3]
    if t == "c":
        a, b, c, d, k = p
        dx, dy = min(x - a, c - x), min(y - b, d - y)
        return dx >= 0 and dy >= 0 and dx + dy >= k
    if t == "o": return ((x - p[0]) / (p[2] + .4)) ** 2 + ((y - p[1]) / (p[3] + .4)) ** 2 <= 1
    a, b, c, d, g = p
    u = max(0, min(1, ((x - a) * (c - a) + (y - b) * (d - b)) / ((c - a) ** 2 + (d - b) ** 2)))
    return math.hypot(x - a - u * (c - a), y - b - u * (d - b)) <= g / 2


def tamanho(nome, ang):
    n, peca = nome.split("/")
    w, h = Image.open(ARTE / f"andar{n}/objetos/{peca}.png").size
    c, s = abs(math.cos(math.radians(ang))), abs(math.sin(math.radians(ang)))
    return math.ceil(w * c + h * s - .01), math.ceil(w * s + h * c - .01)


def montar(d):
    d.update(MOVEIS[d["tema"]])
    W, H = d["tam"]; g = {}; dono = {}; erros = []
    for n, fs in d["salas"].items():
        for y in range(1, H - 1):
            for x in range(1, W - 1):
                if any(dentro(f, x, y) for f in fs):
                    if dono.get((x, y), n) != n: erros.append(f"{n} invade {dono[x, y]} em {x},{y}")
                    dono[x, y] = n; g[x, y] = "."
    for (x, y), n in list(dono.items()):
        for q in ((x + 1, y), (x, y + 1)):
            if q in dono and dono[q] != n: erros.append(f"sem parede entre {n} e {dono[q]} em {q}"); break

    def encaixe(a, b, hx, hy, tam):
        op = []
        for x in range(W):
            for y in range(H):
                for dx, dy in ((1, 0), (0, 1)):
                    ok = all((x + dx * k, y + dy * k) not in g and {dono.get((x + dx * k - dy, y + dy * k - dx)), dono.get((x + dx * k + dy, y + dy * k + dx))} == {a, b} for k in range(tam))
                    if ok and (x - dx, y - dy) not in g and (x + dx * tam, y + dy * tam) not in g:
                        op.append((math.hypot(x + dx * (tam - 1) / 2 - hx, y + dy * (tam - 1) / 2 - hy), x, y, dx, dy))
        if not op: erros.append(f"sem encaixe {a} / {b} ({tam})"); return None
        _, x, y, dx, dy = min(op); return x, y, dx, dy, tam
    d["_p"], d["_v"] = [], []
    portal = {}  # ladrilho de porta: as duas salas que ela liga
    for lista, chave, letra in ((d["portas"], "_p", "D"), (d["vidros"], "_v", "v")):
        for a, b, x, y, *t in lista:
            e = encaixe(a, b, x, y, t[0] if t else 2)
            if e:
                d[chave].append(e)
                if letra == "D": portal.update({(e[0] + e[2] * k, e[1] + e[3] * k): {a, b} for k in range(e[4])})
                for k in range(e[4]): g[e[0] + e[2] * k, e[1] + e[3] * k] = letra
    d["_gente"] = [("cliente", k % 4, x, y, -90) for k, (x, y) in enumerate(d.get("clientes", []))]
    for o in d["pecas"]:
        if o[0] in GENTE: d["_gente"].append((*GENTE[o[0]][:2], o[1], o[2], GENTE[o[0]][2] + (o[3] if len(o) > 3 else 0)))
    d["pecas"] = [o for o in d["pecas"] if o[0] not in GENTE]
    for t, _, x, y, _ in d["_gente"]:
        if g.get((int(x), int(y))) != ".": erros.append(f"{t} em {x},{y} fora do piso")
    d["_solidos"] = []
    for o in d["pecas"]:
        nome, x, y, ang = (*o, 0)[:4]
        w, h = tamanho(nome, ang)
        x0, y0 = round(x * 16 - w / 2), round(y * 16 - h / 2)
        if g.get((int(x), int(y)), "#") not in ".T": erros.append(f"{nome} em {x},{y} fora do piso")
        if nome.split("/")[1] not in SOLIDOS: continue
        d["_solidos"].append((x0 / 16, y0 / 16, w / 16, h / 16))
        for i in range(x0 // 16, math.ceil((x0 + w) / 16)):
            for j in range(y0 // 16, math.ceil((y0 + h) / 16)):
                if x0 <= i * 16 + 8 < x0 + w and y0 <= j * 16 + 8 < y0 + h:
                    if g.get((i, j)) not in (".", "T"): erros.append(f"{nome} em {x},{y} cobre {g.get((i, j), 'parede')} em {i},{j}"); break
                    g[i, j] = "T"
    nomes = {o[0] for o in d["pecas"]} | {p for *_, pecas in d["lixo"] for p in pecas}
    erros += [f"{n} não está em OBJETOS (cenario.gd)" for n in sorted(nomes) if n.split("/")[1] not in OBJETOS]
    livres = sorted(p for p, c in g.items() if c == ".")
    sorte = random.Random(d["nome"])
    d["_lixo"] = []
    for x, y, pecas in d["lixo"]:
        perto = [p for p in livres if math.dist(p, (x, y)) < 2.6]
        for peca in pecas:
            if perto:
                q = sorte.choice(perto)
                d["_lixo"].append((peca, round(q[0] + sorte.uniform(.2, .8), 2), round(q[1] + sorte.uniform(.2, .8), 2), sorte.randrange(0, 360, 15)))
    pts = [(e[0], e[1], e[2]) for e in d["inimigos"]] + d["armas"] + [("início", *d["inicio"]), ("saída", *d["saida"])]

    def caminho(a, b, salas=None):
        pares = [set(p) for p in zip(salas, salas[1:])] if salas else []
        q, p = deque([a]), {a: None}
        while q:
            c = q.popleft()
            if c == b:
                r = []
                while c: r.append(c); c = p[c]
                return r[::-1]
            for i, j in ((1, 0), (0, 1), (-1, 0), (0, -1)):
                n = c[0] + i, c[1] + j
                if n not in p and g.get(n, "#") in ".D" and (not salas or (portal[n] in pares if n in portal else dono[n] in salas)): p[n] = c; q.append(n)
    faltam = [p for p, c in g.items() if c == "." and not caminho(d["inicio"], p)] if not erros else []
    if faltam: erros.append(f"{len(faltam)} ladrilhos isolados, como {faltam[0]}")
    for n, x, y in pts:
        if g.get((x, y)) != ".": erros.append(f"{n} em {x},{y} não está no piso livre")
        elif not caminho(d["inicio"], (x, y)): erros.append(f"{n} em {x},{y} inalcançável")
    for e in d["inimigos"]:
        a, b = d["inicio"], e[1:3]; n = 300
        if all(g.get((int(a[0] + .5 + (b[0] - a[0]) * i / n), int(a[1] + .5 + (b[1] - a[1]) * i / n)), "#") in ".Tv" for i in range(n + 1)) and math.dist(a, b) * 16 < 240: erros.append(f"{e} vê o início")
    d["_r"] = []
    for n, cor, salas in d["rotas"]:
        r = caminho(d["inicio"], d["saida"], salas)
        if r: d["_r"].append((n, cor, r))
        else: erros.append(f"rota {n} fechada")
    d["_g"], d["_dono"] = g, dono
    return erros


def desenhar(d):
    W, H = d["tam"]; g, dono = d["_g"], d["_dono"]; o = []; a = o.append; nomes = list(d["salas"])
    ys = [y for _, y in g]; y0, y1 = min(ys) - 1, max(ys) + 2
    a(f'<svg viewBox="0 {y0*C} {W*C} {(y1-y0)*C}" role="img" aria-label="{d["nome"]}">')
    parede = {(x + i, y + j) for x, y in g for i in (-1, 0, 1) for j in (-1, 0, 1)} - set(g)
    for x, y in parede: a(f'<rect x="{x*C}" y="{y*C}" width="{C+.5}" height="{C+.5}" fill="#a77bff"/>')
    for (x, y), c in g.items():
        if c in ".T": a(f'<rect x="{x*C}" y="{y*C}" width="{C+.5}" height="{C+.5}" fill="{CORES[nomes.index(dono[x, y]) % len(CORES)]}"/>')
    for chave, cor, risco in (("_v", "#7df3ff", "#1a7f95"), ("_p", "#e8832f", "#3a1c0a")):
        for x, y, dx, dy, t in d[chave]: a(f'<rect x="{x*C}" y="{y*C}" width="{C*(t if dx else 1)}" height="{C*(t if dy else 1)}" fill="{cor}" stroke="{risco}" stroke-width="2"/>')
    for x, y, w, h in d["_solidos"]: a(f'<rect x="{x*C}" y="{y*C}" width="{w*C}" height="{h*C}" rx="3" fill="#8a6a4a" stroke="#2a1d12" stroke-width="2"/>')

    def t(x, y, s, f, c): a(f'<text x="{x}" y="{y}" font-size="{f}" fill="{c}">{s}</text>')
    for k, (_, cor, r) in enumerate(d["_r"]):
        v = (k - 1) * 4; a(f'<polyline points="{" ".join(f"{x*C+8+v},{y*C+8+v}" for x, y in r)}" fill="none" stroke="{cor}" stroke-width="3.5" stroke-dasharray="9 6" stroke-linejoin="round"/>')
    for n in nomes:
        cs = [p for p, q in dono.items() if q == n]; b = max(y for _, y in cs)
        linha = [x for x, y in cs if y == b]
        t((min(linha) + max(linha) + 1) / 2 * C, b * C + 12, n, 15, "#fff")
    for t_, _, x, y, _ in d["_gente"]: a(f'<circle cx="{x*C}" cy="{y*C}" r="7.5" fill="#4aa3ff" stroke="#120b22" stroke-width="2"/>')
    for x, y in d.get("bracos", []): a(f'<circle cx="{x*C+8}" cy="{y*C+8}" r="15" fill="#b04dff" stroke="#fff" stroke-width="2" stroke-dasharray="4 3"/>'); t(x * C + 8, y * C + 13, "B", 14, "#fff")
    for k, x, y, p in d["inimigos"]: a(f'<circle cx="{x*C+8}" cy="{y*C+8}" r="9.5" fill="#e0203f" stroke="{"#fff" if p else "#120b22"}" stroke-width="2.5"/>'); t(x * C + 8, y * C + 13, INIMIGO[k], 13, "#fff")
    for n, x, y, cor in d.get("especiais", []): a(f'<circle cx="{x*C+8}" cy="{y*C+8}" r="20" fill="{cor}" stroke="#fff" stroke-width="3"/>'); t(x * C + 8, y * C + 40, n, 17, "#fff")
    for n, x, y in d["armas"]: a(f'<rect x="{x*C+2}" y="{y*C+2}" width="12" height="12" fill="#fff" stroke="#120b22" stroke-width="2" transform="rotate(45 {x*C+8} {y*C+8})"/>'); t(x * C + 8, y * C - 4, n, 12, "#fff")
    x, y = d["inicio"]; a(f'<circle cx="{x*C+8}" cy="{y*C+8}" r="11" fill="#7bd12e" stroke="#120b22" stroke-width="3"/>'); t(x * C + 8, y * C - 8, "INÍCIO", 14, "#b8ff6a")
    x, y = d["saida"]; a(f'<rect x="{x*C-3}" y="{y*C-3}" width="22" height="22" fill="none" stroke="#ffd23f" stroke-width="4"/>'); t(x * C + 8, y * C + 34, "SAÍDA", 14, "#ffd23f")
    a("</svg>"); leg = []
    if d["_gente"]: leg.append(("#4aa3ff", "Gente que não é capanga"))
    if d.get("bracos"): leg.append(("#b04dff", "Braço do Polvo (8)"))
    leg += [(c, f"Rota {n}: {len(r)} passos") for n, c, r in d["_r"]]
    itens = "".join(f'<span><i style="background:{c}"></i>{n}</span>' for c, n in leg)
    return f'<section><h2>{d["nome"]}</h2><p>Forma: {d["forma"]}.</p>{"".join(o)}<div class="leg">{itens}</div></section>'


def linhas(d):
    W, H = d["tam"]; g, dono = d["_g"], d["_dono"]; m = {}
    for p, c in g.items(): m[p] = c if c in "Dv" else d["piso"].get(dono[p], d["piso"]["*"])
    for x0, y0, x1, y1, c in d.get("faixas", []):
        m.update({(x, y): c for x in range(x0, x1 + 1) for y in range(y0, y1 + 1) if (x, y) in g})
    for k, x, y, patrulha in d["inimigos"]: m[x, y] = k.upper() if patrulha else k
    for n, x, y in d["armas"]: m[x, y] = ARMA[n]
    if "chefe" in d: m[d["chefe"]] = "B"
    m[d["inicio"]], m[d["saida"]] = "@", "X"
    return ["".join(m.get((x, y), "#") for x in range(W)) for y in range(H)]


def escrever_mapas():
    o = [(RAIZ / "tools/fases/cabecalho.gd").read_text(encoding="utf8").rstrip(), "const ANDARES := ["]
    for d in ANDARES:
        o += ["\t{", f'\t\t"nome": "{d["titulo"]}",', f'\t\t"fala": "{d["fala"]}",', f'\t\t"tema": "{d["tema"]}",', '\t\t"linhas": [']
        o += [f'\t\t\t"{l}",' for l in linhas(d)] + ["\t\t],", '\t\t"objetos": [']
        for nome, x, y, *ang in d["_lixo"] + d["pecas"]:
            o.append(f'\t\t\t["{nome}", Vector2({x}, {y})' + (f", {ang[0]}" if ang and ang[0] else "") + "],")
        o += ["\t\t],", '\t\t"gente": [']
        o += [f'\t\t\t["{t}", {v}, Vector2({x}, {y}), {a}],' for t, v, x, y, a in d["_gente"]] + ["\t\t],", '\t\t"salas": [']
        for n in d["salas"]:
            cs = [p for p, q in d["_dono"].items() if q == n]; mx, my = (sum(c) / len(cs) for c in zip(*cs))
            x, y = min(cs, key=lambda p: math.dist(p, (mx, my))); o.append(f'\t\t\t["{n}", Vector2({x + .5}, {y + .5})],')
        o += ["\t\t],", "\t},"]
    (RAIZ / "scripts/mapas.gd").write_text("\n".join(o + ["]", ""]), encoding="utf8", newline="\n")


falhou = False
for d in ANDARES:
    for e in montar(d): falhou = True; print(d["nome"], "|", e)
    print(d["nome"], "| rotas", [(n, len(r)) for n, _, r in d["_r"]], "| inimigos", len(d["inimigos"]))
    if "--ascii" in sys.argv:
        print("\n".join("".join(d["_g"].get((x, y), "#") for x in range(d["tam"][0])) for y in range(d["tam"][1])))
geral = "".join(f'<span><i style="background:{c}"></i>{n}</span>' for c, n in (("#e0203f", "Inimigo: P pistola, D doze, M MP5K, T taco; borda branca patrulha"), ("#e8832f", "Porta"), ("#7df3ff", "Vidro"), ("#8a6a4a", "Móvel"), ("#fff", "Arma no chão")))
css = "section{margin:0 0 28px}h2{font-size:18px;margin:0}p{margin:2px 0 8px;color:var(--muted-foreground)}svg{width:100%;height:auto;display:block}text{font:800 14px system-ui,sans-serif;text-anchor:middle;stroke:#120b22;stroke-width:4px;paint-order:stroke}.leg{font-size:14px;display:flex;flex-wrap:wrap;gap:4px 16px;margin-top:8px}.leg span{display:inline-flex;align-items:center;gap:6px}.leg i{width:12px;height:12px;border-radius:3px;flex:none;border:1px solid #0006}"
css = css.replace("font:800 14px system-ui,sans-serif", "font-family:system-ui,sans-serif;font-weight:800")
destino = RAIZ / "arte/_planejamento/plantas-discord.html"
destino.write_text(f'<!DOCTYPE html><html lang="pt-BR"><head><meta charset="utf-8"><title>Plantas do prédio do Discord</title><style>{css}</style></head><body><div class="leg" style="margin:0 0 20px">{geral}</div>{"".join(map(desenhar, ANDARES))}</body></html>', encoding="utf8")
if not falhou: escrever_mapas()
sys.exit(falhou)
