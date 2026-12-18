"""Peças da cobertura e o tentáculo do Polvo, desenhados por código na paleta do andar 5.

Uso: python tools/cenario/cobertura.py
"""
import math, random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

RAIZ = Path(__file__).resolve().parents[2]
SAI = RAIZ / "arte/cenario/discord/andar5/objetos"
FONTE = str(RAIZ / "arte/fontes/Jersey10-Regular.ttf")
PRETO = (8, 4, 18, 255)
ROXO = [(58, 0, 72), (104, 8, 128), (167, 36, 201), (204, 84, 232), (240, 150, 255)]
AMARELO, CIANO, MAGENTA = (255, 210, 63, 255), (77, 243, 255, 255), (255, 46, 136, 255)
ACO = [(26, 34, 58), (48, 62, 96), (84, 106, 148), (136, 164, 204), (200, 222, 244)]


def nova(w, h): return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def texto(img, x, y, s, cor, tam=14, borda=PRETO):
    d = ImageDraw.Draw(img); d.fontmode = "1"
    f = ImageFont.truetype(FONTE, tam)
    d.text((x, y), s, font=f, fill=cor, anchor="mm", stroke_width=1 if borda else 0, stroke_fill=borda)


def tentaculo():
    """Reto, da base (esquerda) à ponta; o jogo dobra a imagem ao longo de uma curva."""
    W, H = 192, 40
    img = nova(W, H); px = img.load()
    raio = lambda x: 3.2 + 14.8 * max(0, 1 - x / (W - 6)) ** 0.8
    for x in range(W - 4):
        r = raio(x)
        if x > W - 10: r *= math.sqrt(max(0, 1 - ((x - (W - 10)) / 6) ** 2))
        for y in range(H):
            v = (y - H / 2 + .5) / r if r > .6 else 9
            if abs(v) > 1: continue
            if abs(v) * r > r - 1.2: px[x, y] = PRETO; continue
            faixa = v + .10 * math.sin(x * .35)
            k = 3 if faixa < -.45 else 2 if faixa < .15 else 1 if faixa < .62 else 0
            px[x, y] = (*ROXO[k], 255)
            if -.66 < v < -.46 and (x // 5) % 4 != 3 and r > 4: px[x, y] = (*ROXO[4], 255)
            if v < .1 and (x * 7 + y * 13) % 53 == 0: px[x, y] = (*ROXO[1], 255)
    d = ImageDraw.Draw(img); x = 9.0
    while x < W - 14:
        r = raio(x); s = max(1.6, r * .36); cy = H / 2 + r * .52
        d.ellipse((x - s, cy - s * .8, x + s, cy + s * .8), fill=(122, 32, 24, 255))
        d.ellipse((x - s + 1, cy - s * .8, x + s - 1, cy + s * .8 - 1), fill=(255, 168, 96, 255))
        if s > 2.4: d.ellipse((x - s * .45, cy - s * .35, x + s * .45, cy + s * .35), fill=(176, 52, 20, 255))
        x += s * 2 + 2
    img.save(SAI / "tentaculo.png")


def heliponto():
    n = 192; img = nova(n, n); d = ImageDraw.Draw(img); c = n / 2 - .5; rnd = random.Random(5)
    claro, gasto = (168, 196, 226, 255), (104, 132, 172, 255)
    d.ellipse((2, 2, n - 3, n - 3), fill=(28, 40, 74, 190))
    for k in range(48):
        if k % 2 == 0: d.arc((6, 6, n - 7, n - 7), k * 7.5, k * 7.5 + 7.5, fill=AMARELO, width=5)
    d.ellipse((18, 18, n - 19, n - 19), outline=claro, width=7)
    for x in (62, 112): d.rectangle((x, 54, x + 17, 137), fill=claro)
    d.rectangle((62, 87, 129, 104), fill=claro)
    px = img.load()
    for _ in range(420):
        x, y = rnd.randrange(n), rnd.randrange(n)
        for i in range(rnd.randint(1, 6)):
            for j in range(rnd.randint(1, 2)):
                if x + i < n and y + j < n and px[x + i, y + j] == claro: px[x + i, y + j] = gasto if rnd.random() < .6 else (40, 56, 96, 255)
    for k in range(16):
        a = k * math.tau / 16 + .2; x, y = c + math.cos(a) * 81.5, c + math.sin(a) * 81.5
        d.ellipse((x - 5, y - 5, x + 5, y + 5), fill=(255, 46, 136, 70)); d.ellipse((x - 3, y - 3, x + 3, y + 3), fill=PRETO); d.ellipse((x - 2, y - 2, x + 2, y + 2), fill=MAGENTA); d.point((x - 1, y - 1), fill=(255, 220, 240, 255))
    img.save(SAI / "heliponto-grande.png")


def palco():
    w, h = 208, 72; img = nova(w, h); d = ImageDraw.Draw(img)
    d.rectangle((0, 0, w - 1, h - 1), fill=PRETO); d.rectangle((2, 2, w - 3, h - 9), fill=(110, 56, 34, 255))
    for y in range(2, h - 9, 7):
        d.line((2, y, w - 3, y), fill=(70, 32, 26, 255)); d.line((2, y + 1, w - 3, y + 1), fill=(150, 84, 48, 255))
        for x in range((y * 13) % 46, w, 46): d.line((x, y, x, y + 6), fill=(70, 32, 26, 255))
    d.rectangle((76, 2, 131, h - 9), fill=(150, 16, 40, 255)); d.rectangle((79, 2, 128, h - 9), fill=(196, 28, 52, 255))
    for x in (77, 130): d.line((x, 2, x, h - 9), fill=AMARELO)
    d.rectangle((2, h - 8, w - 3, h - 3), fill=(40, 22, 60, 255))
    for x in range(7, w - 4, 12): d.rectangle((x, h - 7, x + 3, h - 4), fill=AMARELO if (x // 12) % 2 else CIANO)
    img.save(SAI / "palco.png")


def painel():
    """Faixa do comício: o retrato do Polvo disfarçado e o número dele."""
    w, h = 176, 64; img = nova(w, h); d = ImageDraw.Draw(img)
    d.rectangle((0, 0, w - 1, h - 1), fill=PRETO); d.rectangle((1, 1, w - 2, h - 2), outline=(*ACO[3], 255)); d.rectangle((3, 3, w - 4, h - 4), fill=(24, 60, 168, 255))
    for k in range(-h, w, 14): d.line((k, h - 4, k + h, 3), fill=(34, 80, 204, 255), width=5)
    d.rectangle((0, 0, w - 1, 2), fill=PRETO); d.rectangle((0, h - 3, w - 1, h - 1), fill=PRETO)
    rosto = Image.open(RAIZ / "arte/retratos/polvo/inteiro-aberta.png").convert("RGBA"); rosto = rosto.crop(rosto.getbbox())
    lado = 56; f = lado / max(rosto.size); rosto = rosto.resize((round(rosto.width * f), round(rosto.height * f)), Image.BOX)
    rosto.putalpha(rosto.getchannel("A").point(lambda a: 255 if a > 127 else 0)); img.alpha_composite(rosto, (6, h - 4 - rosto.height))
    texto(img, 117, 17, "POLVO 88", AMARELO, 28); texto(img, 117, 37, "O CANDIDATO", (255, 255, 255, 255), 14); texto(img, 117, 49, "DO POVO", (255, 255, 255, 255), 14)
    img.save(SAI / "painel-campanha.png")


def caixa_som():
    img = nova(24, 32); d = ImageDraw.Draw(img); d.rectangle((0, 0, 23, 31), fill=PRETO); d.rectangle((1, 1, 22, 30), fill=(40, 36, 58, 255)); d.line((1, 1, 22, 1), fill=(92, 84, 128, 255)); d.line((1, 1, 1, 30), fill=(92, 84, 128, 255))
    for cx, cy, r in ((11.5, 8, 5), (11.5, 21, 8)):
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=PRETO); d.ellipse((cx - r + 1, cy - r + 1, cx + r - 1, cy + r - 1), fill=(74, 68, 104, 255)); d.ellipse((cx - r / 2, cy - r / 2, cx + r / 2, cy + r / 2), fill=(22, 18, 36, 255)); d.point((cx - 1, cy - 2), fill=MAGENTA)
    img.save(SAI / "caixa-som.png")


def exaustor():
    img = nova(32, 32); d = ImageDraw.Draw(img); d.rectangle((0, 0, 31, 31), fill=PRETO); d.rectangle((1, 1, 30, 30), fill=(*ACO[2], 255)); d.line((1, 1, 30, 1), fill=(*ACO[4], 255)); d.line((1, 1, 1, 30), fill=(*ACO[3], 255)); d.line((2, 30, 30, 30), fill=(*ACO[1], 255)); d.line((30, 2, 30, 30), fill=(*ACO[1], 255))
    d.ellipse((4, 4, 27, 27), fill=PRETO); d.ellipse((5, 5, 26, 26), fill=(*ACO[0], 255))
    for k in range(4): d.pieslice((6, 6, 25, 25), k * 90 + 10, k * 90 + 52, fill=(*ACO[3], 255))
    for r in (10, 6): d.ellipse((15.5 - r, 15.5 - r, 15.5 + r, 15.5 + r), outline=(*ACO[1], 255))
    d.ellipse((13, 13, 18, 18), fill=(*ACO[4], 255), outline=PRETO)
    for p in ((3, 3), (28, 3), (3, 28), (28, 28)): d.point(p, fill=PRETO)
    img.save(SAI / "exaustor.png")


def caixa_dagua():
    n = 44; img = nova(n, n); d = ImageDraw.Draw(img); d.ellipse((0, 0, n - 1, n - 1), fill=PRETO); d.ellipse((1, 1, n - 2, n - 2), fill=(20, 72, 176, 255)); d.ellipse((2, 2, n - 6, n - 6), fill=(36, 110, 224, 255)); d.ellipse((6, 6, n - 9, n - 9), fill=(28, 92, 204, 255))
    for k in range(12):
        a = k * math.tau / 12; d.line((21 + math.cos(a) * 9, 21 + math.sin(a) * 9, 21 + math.cos(a) * 18, 21 + math.sin(a) * 18), fill=(20, 72, 176, 255))
    d.ellipse((14, 14, 28, 28), fill=PRETO); d.ellipse((15, 15, 27, 27), fill=(96, 168, 255, 255)); d.arc((4, 4, n - 8, n - 8), 190, 260, fill=(190, 226, 255, 255), width=2)
    img.save(SAI / "caixa-dagua.png")


def grade():
    img = nova(32, 10); d = ImageDraw.Draw(img); d.rectangle((0, 2, 31, 7), fill=PRETO); d.rectangle((1, 3, 30, 4), fill=(*ACO[4], 255)); d.rectangle((1, 5, 30, 6), fill=(*ACO[2], 255))
    for x in (1, 11, 20, 29): d.rectangle((x - 1, 0, x + 1, 9), fill=PRETO); d.point((x, 1), fill=(*ACO[4], 255)); d.line((x, 2, x, 8), fill=(*ACO[3], 255))
    img.save(SAI / "grade-comicio.png")


def holofote():
    """Refletor com o facho de luz já pintado no chão (aponta para a direita)."""
    w, h = 120, 64; img = nova(w, h); d = ImageDraw.Draw(img)
    for x in range(14, w):
        meia = 4 + (x - 14) * .25; a = int(58 * (1 - (x - 14) / (w - 14)) // 10 * 10)
        d.line((x, 31 - meia, x, 32 + meia), fill=(255, 240, 160, a))
    d.ellipse((0, 22, 19, 41), fill=PRETO); d.ellipse((1, 23, 18, 40), fill=(60, 54, 84, 255)); d.rectangle((11, 24, 18, 39), fill=PRETO); d.rectangle((13, 26, 17, 37), fill=(255, 250, 206, 255)); d.arc((2, 24, 17, 39), 120, 240, fill=(150, 140, 190, 255))
    img.save(SAI / "holofote.png")


def urna():
    img = nova(24, 20); d = ImageDraw.Draw(img); d.rectangle((0, 0, 23, 19), fill=PRETO); d.rectangle((1, 1, 22, 18), fill=(206, 210, 222, 255)); d.rectangle((1, 15, 22, 18), fill=(140, 148, 172, 255)); d.rectangle((3, 3, 12, 12), fill=PRETO); d.rectangle((4, 4, 11, 11), fill=(70, 220, 120, 255))
    for i in range(3):
        for j in range(3): d.point((15 + i * 2, 4 + j * 2), fill=PRETO)
    for x, c in ((14, (255, 255, 255, 255)), (17, (255, 120, 40, 255)), (20, (40, 200, 90, 255))): d.rectangle((x, 11, x + 1, 12), fill=c)
    img.save(SAI / "urna.png")


def bandeirinhas():
    w = 128; img = nova(w, 14); d = ImageDraw.Draw(img); cores = [AMARELO, (40, 190, 90, 255), CIANO, (255, 255, 255, 255), MAGENTA]
    d.line((0, 1, w, 1), fill=PRETO)
    for k in range(16): x = k * 8 + 1; d.polygon(((x, 1), (x + 6, 1), (x + 3, 11)), fill=PRETO); d.polygon(((x + 1, 2), (x + 5, 2), (x + 3, 8)), fill=cores[k % 5])
    img.save(SAI / "bandeirinhas.png")


def confete():
    img = nova(72, 56); rnd = random.Random(8); d = ImageDraw.Draw(img)
    for _ in range(70):
        x, y = rnd.gauss(36, 14), rnd.gauss(28, 11); c = rnd.choice([AMARELO, (40, 190, 90, 255), CIANO, (255, 255, 255, 255), MAGENTA]); d.rectangle((x, y, x + rnd.randint(0, 2), y + rnd.randint(0, 1)), fill=c)
    img.save(SAI / "confete.png")


def cidade():
    """Cidade à noite vista do alto, repetível nos quatro lados."""
    n = 512; img = Image.new("RGB", (n, n), (9, 7, 24)); d = ImageDraw.Draw(img); rnd = random.Random(21)
    ruas = [0, 112, 216, 336, 432]
    for r in ruas:
        for ret in ((0, r, n, r + 15), (r, 0, r + 15, n)): d.rectangle(ret, fill=(20, 15, 42))
    for r in ruas:
        for k in range(0, n, 12): d.rectangle((k, r + 7, k + 5, r + 7), fill=(92, 70, 60)); d.rectangle((r + 7, k, r + 7, k + 5), fill=(92, 70, 60))
        for _ in range(15):
            k = rnd.randrange(n); c = rnd.choice([(255, 232, 170), (255, 40, 60)])
            for vert in (0, 1):
                k = rnd.randrange(n - 4); lado = rnd.choice((3, 11)); p = (r + lado, k) if vert else (k, r + lado)
                d.rectangle((p[0], p[1], p[0] + (1 if vert else 4), p[1] + (4 if vert else 1)), fill=c if lado == 3 else (255, 232, 170))
    for i, x in enumerate(ruas):
        for j, y in enumerate(ruas):
            x1 = (ruas + [n])[i + 1] - 1; y1 = (ruas + [n])[j + 1] - 1; px = x + 18
            while px < x1 - 12:
                larg = min(rnd.randint(24, 46), x1 - px); larg = x1 - px if x1 - px - larg < 18 else larg; py = y + 18
                while py < y1 - 12:
                    alt = min(rnd.randint(22, 44), y1 - py); alt = y1 - py if y1 - py - alt < 18 else alt
                    t = rnd.choice([(26, 20, 58), (18, 28, 62), (34, 18, 56), (16, 22, 46)]); c = tuple(v + 16 for v in t); q = (px, py, px + larg - 3, py + alt - 3)
                    d.rectangle(q, fill=t, outline=c); d.rectangle((q[0] + 3, q[1] + 3, q[2] - 3, q[3] - 3), outline=tuple(v - 6 for v in t))
                    for _ in range(rnd.randint(1, 4)): a, b = rnd.randint(q[0] + 4, q[2] - 7), rnd.randint(q[1] + 4, q[3] - 7); d.rectangle((a, b, a + 4, b + 3), fill=c, outline=(10, 8, 26))
                    for k in range(q[0] + 2, q[2] - 2, 4):
                        if rnd.random() < .5: d.rectangle((k, q[3] + 1, k + 1, q[3] + 2), fill=rnd.choice([(250, 200, 110), (110, 190, 255), (250, 200, 110), (120, 80, 60)]))
                    if rnd.random() < .16: cor = rnd.choice([(255, 46, 136), (77, 243, 255), (150, 90, 255)]); d.rectangle((q[0] + 5, q[1] + 5, q[0] + 16, q[1] + 8), fill=cor)
                    py += alt
                px += larg
    img.save(SAI.parent / "pisos/cidade.png")


for f in (tentaculo, heliponto, palco, painel, caixa_som, exaustor, caixa_dagua, grade, holofote, urna, bandeirinhas, confete, cidade): f()
