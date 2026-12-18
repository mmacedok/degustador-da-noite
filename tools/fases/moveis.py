"""Peças de arte de cada andar. Peça: ("andar/nome", x, y[, graus]), com o centro em ladrilhos.

"piso" dá a letra do piso por sala ("*" é o resto); "lixo" espalha peças soltas em volta de um ponto.
"""
PAPEL, LATA, COPO, CEL, LIXO = "1/papel-amassado", "2/lata", "1/copo", "1/celular", "1/lixeira"
SENHA, PASTA, RISCO = "1/senha-pisada", "1/pasta-documentos", "1/risco-piso"
MESA, CADEIRA, PLANTA, SOFA = "1/mesa-servico", "1/cadeira-espera", "1/planta", "1/sofa"
FILA, BALCAO = "1/fila-fita", "1/balcao-modulo"


MOVEIS = {
    "portaria": dict(
        clientes=[(21.5, 22.2), (23.2, 22.2), (25, 22.2), (26.8, 22.2), (26.6, 24.1), (24.8, 24.1), (22.8, 24.1), (21.2, 26.3), (22.4, 28.3),
            (33, 24.6), (35.6, 24.6), (7.5, 25), (10, 28.8), (44.5, 25), (47.5, 23.5)],
        piso={"*": ",", "SAGUÃO": ".", "BANHEIRO": ".", "ESCADA": "."},
        faixas=[(1, 33, 54, 34, "="), (1, 35, 54, 38, ";"), (1, 36, 54, 36, "-")],
        pecas=[
            # rua
            ("1/onix-hatch-preto", 4.5, 36), (LIXO, 20.5, 33.6), (LIXO, 48.5, 33.6),
            # saguão: balcão, fila que dá voltas e cadeiras
            *[(BALCAO, x, 19) for x in (24, 26, 28, 30, 32)], ("1/campainha", 27.2, 19), (PASTA, 30.6, 19, 12), (CEL, 24.6, 19, 60),
            ("1/painel-senha-001", 25.5, 17.3), ("1/capacho", 28, 30.3),
            *[(FILA, x, 21.3) for x in (21, 23, 25, 27)], *[(FILA, x, 23.2) for x in (23, 25, 27)], *[(FILA, x, 25.1) for x in (21, 23, 25)],
            (FILA, 28, 22.2, 90), (FILA, 20, 24.1, 90), (FILA, 26.6, 27, 24), ("1/maquina-senhas", 20.5, 27.5),
            *[(CADEIRA, x, 23.5, a) for x, a in ((33, 0), (34.3, 0), (35.6, 10))], (CADEIRA, 33.2, 26, -8), (CADEIRA, 35.4, 26.3, 95), (CADEIRA, 31.4, 27.6, 200),
            (PLANTA, 36.2, 20.9), (PLANTA, 23, 29.8), (PLANTA, 33.2, 29.8),
            # espera
            (SOFA, 6.1, 25.5, 90), (SOFA, 10, 30.2), ("1/cartaz-hackeada", 10.3, 23, -3), ("1/bebedouro", 13.5, 20.6), (PLANTA, 13.3, 29.6), (CADEIRA, 10.5, 26.2, 115),
            # reclamações
            ("1/cartaz-reclamacao", 46, 24.4, 5), (MESA, 43.5, 21.9), (CADEIRA, 43.4, 23.4, 190), (SOFA, 49.9, 24.6, 90), (PLANTA, 40.9, 30.9), (SOFA, 45, 28.5, 90),
            # atendimento
            ("1/cartaz-suporte", 26, 10.6), (MESA, 22.5, 8), (CADEIRA, 22.5, 9.5), (MESA, 33.5, 11, 90), (CADEIRA, 31.8, 11, 265), (MESA, 25, 14), (CADEIRA, 22.8, 13.8, 80), (PLANTA, 34.9, 13.9), (PLANTA, 29.5, 13.9),
            # arquivo
            (MESA, 12.5, 12), (CADEIRA, 12.8, 13.5, 170), (MESA, 6.5, 14.9), (CADEIRA, 6.2, 16.4, 12), (MESA, 14.5, 17.9), (PLANTA, 3.9, 17.9), (PLANTA, 9.9, 11.9),
            # T.I.
            (MESA, 41.5, 7), (CADEIRA, 41.5, 8.5), (MESA, 41.5, 11.5), (CADEIRA, 41.2, 10), ("3/rack", 38.5, 9), ("3/rack", 38.5, 11), ("3/rack", 44.5, 8), ("2/cabos", 39, 15.5, 20), ("2/cabos", 43.5, 13.2, 160),
            # banheiro
            ("1/bebedouro", 51.5, 13.5), ("1/bebedouro", 51.5, 15.5), ("3/mancha", 49.5, 16.5), (LIXO, 47.8, 12.8),
            # escada
            (PLANTA, 23.8, 3.5), (PLANTA, 32.2, 3.5),
        ],
        lixo=[(21, 28, [SENHA, SENHA, SENHA, PAPEL, PAPEL]), (25, 24, [SENHA, SENHA, PAPEL, CEL, RISCO]), (28, 29, [SENHA, PAPEL]), (34, 25, [COPO, PAPEL, SENHA, CEL]),
            (10, 27, [PAPEL, COPO, CEL, SENHA]), (44, 23, [PAPEL, PAPEL, PASTA]), (42, 28, [PAPEL, SENHA]), (23, 10, [PAPEL, PAPEL, PASTA]), (32, 12, [PAPEL, COPO]),
            (12, 14, [PASTA, PASTA, PAPEL, PAPEL, PAPEL]), (6, 16, [PASTA, PAPEL, PAPEL]), (41, 10, [LATA, LATA, PAPEL]), (41, 16, [RISCO, LATA]), (49, 14, [PAPEL, PAPEL]), (20, 34, [PAPEL, SENHA, SENHA]), (38, 34, [PAPEL, LATA])]),
    "voz": dict(
        piso={"*": ",", "RECEPÇÃO": ".", "ELEVADOR": ":", "ESCADA": ".", "DEPÓSITO": ":"},
        pecas=[
            # salão: telão e oito jogadores virados para ele
            ("2/cabos", 25, 17.4, 10), ("2/cabos", 33.4, 17.5, 170), ("2/telao", 29.5, 15.5), ("2/lol", 29.5, 17.8),
            *[s for n, x, y in ((1, 22, 21), (2, 26, 22), (3, 33, 22), (4, 37, 21), (3, 21, 26.5), (4, 25, 28.5), (1, 33, 28.5), (2, 37, 26.5)) for s in (("2/mesa", x, y - 1.4), (f"2/jogador-{n}", x, y))],
            ("2/xingamento", 23.4, 18.2), ("2/xingamento", 35.6, 18.3, -4), ("2/xingamento", 29.3, 27.8, 4), ("2/pizza", 29.4, 22.5, 20), ("2/pizza", 35.2, 27.2, 70), ("2/cabos", 29.5, 25.5, 35),
            # canal AFK: cadeiras vazias
            ("2/mesa", 8, 26), ("2/cadeira", 8, 27.3, 160), ("2/mesa", 12, 25.5), ("2/cadeira", 12.2, 26.8, 30), ("2/mesa", 9, 29.5), ("2/cadeira", 11, 29.6, 260), (PLANTA, 14.9, 26.9), (LIXO, 6.6, 28),
            # cabine
            ("2/mesa", 9, 14), ("2/cadeira", 9, 15.3), ("2/mesa", 7, 18.5, 90), ("2/cadeira", 8.4, 18.5, 270), (PLANTA, 14, 18), ("2/voz", 12, 17), ("2/cabos", 11, 19.5),
            # canal música
            ("2/mesa", 46.5, 25), ("2/cadeira", 46.5, 26.4), ("2/mesa", 51, 28, 90), ("2/cadeira", 49.5, 28, 80), (SOFA, 47, 30.4), ("2/voz", 45, 27.5), ("2/voz", 48.8, 25), (PLANTA, 44, 23.9),
            # depósito
            *[("3/rack", x, y) for x, y in ((48.5, 14), (48.5, 16), (51.5, 15), (51.5, 17), (45.5, 19))], ("2/cabos", 47, 17.6, 15), ("2/cabos", 50, 19.5, 100),
            # capitão
            (MESA, 43.5, 6.2), (CADEIRA, 43.4, 4.7, 180), (PLANTA, 39, 9.9), (SOFA, 45.4, 9.4), ("2/pizza", 41, 6.5),
            # narração
            (BALCAO, 26, 3.5), (BALCAO, 28, 3.5), (BALCAO, 30, 3.5), (BALCAO, 32, 3.5), ("2/voz", 27, 5), ("2/voz", 31, 5), (CADEIRA, 27.5, 5.2), (CADEIRA, 30.5, 5.2, 14), (PLANTA, 23, 3), (PLANTA, 35.9, 3),
            # escada
            (PLANTA, 13, 4.1), (SOFA, 17.5, 5.5),
            # recepção
            (BALCAO, 18, 35.5), (BALCAO, 20, 35.5), (BALCAO, 22, 35.5), (SOFA, 33, 37.2), (PLANTA, 38, 33.9), (PLANTA, 10, 35.5), ("1/capacho", 28.5, 34),
            # elevador
            (PLANTA, 42.9, 37.9),
        ],
        lixo=[(22, 22, [LATA, LATA, COPO]), (26, 23, [LATA, PAPEL]), (33, 23, [LATA, LATA, PAPEL]), (37, 22, [CEL, LATA]), (21, 28, [LATA, COPO]), (25, 30, [LATA, PAPEL, PAPEL]), (33, 30, [LATA, LATA]), (37, 28, [PAPEL, LATA]),
            (9, 27, [PAPEL, COPO, CEL]), (8, 16, [LATA, LATA, PAPEL]), (47, 27, [CEL, LATA, COPO]), (49, 18, [PAPEL, LATA]), (43, 8, [PAPEL, LATA, LATA]), (29, 6, [PAPEL, PAPEL, COPO]), (16, 35, [PAPEL, COPO]), (32, 35, [PAPEL, CEL])]),
    "moderacao": dict(
        piso={"*": ",", "SERVIDORES": ":", "ALMOXARIFADO": ":", "ENTRADA": "."},
        pecas=[
            # labirinto de servidores: fileiras com falhas, que tapam bala e visão
            *[("3/rack", x + .5, y) for x, ys in ((6, (10, 12, 14, 18)), (9, (7, 9, 13, 15, 19)), (12, (7, 11, 13, 17, 19)), (15, (7, 9, 13, 15, 19)), (18, (7, 11, 13, 17)), (21, (9, 13, 15, 19))) for y in ys],
            ("2/cabos", 8, 11.5, 90), ("2/cabos", 14, 11, 20), ("2/cabos", 20.4, 16, 80), ("2/cabos", 11, 20.8),
            # moderação
            ("3/mesa-dupla", 30.5, 16), ("3/poltrona", 29.5, 17.8), ("3/poltrona", 31.8, 17.9, 14), ("3/mesa-dupla", 30.5, 20.5), ("3/teclado", 27.3, 18.6, 30), ("3/ban", 33.8, 14),
            # sala do RIAN
            ("3/mancha", 28, 8), ("3/mancha", 33, 9.6, 40), ("3/lixo", 27, 9.8), ("3/lixo", 33.6, 5.6, 80), ("3/poltrona", 30.5, 3.6), ("3/fedor", 28.4, 6), ("3/fedor", 33, 7.6), ("3/fedor", 30.5, 9.6), ("3/ban", 30.5, 10.8), ("3/colete", 28.4, 4.6, 25),
            # banidos: baias separadas por bancos
            *[(SOFA, x, 6, 90) for x in (39.5, 43.5, 47.5)], ("3/ban", 41.6, 5), ("3/ban", 45.6, 5), ("3/ban", 49.6, 5), ("3/mancha", 44, 10),
            # refeitório
            ("3/mesa-dupla", 42, 15.5), ("3/mesa-dupla", 48, 17.5), ("3/mesa-dupla", 42, 20), ("2/pizza", 41, 15.4), ("2/pizza", 48.8, 17.3, 30), (CADEIRA, 41, 17.2), (CADEIRA, 43, 17.3, 190), (CADEIRA, 47, 19.3, 20), (CADEIRA, 49.4, 15.6, 180), ("3/lixo", 52, 19), ("3/lixo", 39.3, 18.3), ("3/mancha", 46, 21),
            # cabo do martelo
            ("3/mesa-dupla", 25, 26.5), ("3/poltrona", 25, 28.4), (MESA, 23, 33), (CADEIRA, 23, 34.6), ("3/mancha", 22.4, 30.5),
            ("3/rack", 34.5, 26), ("3/rack", 34.5, 28), ("3/rack", 31.5, 31), ("3/rack", 31.5, 33), ("2/cabos", 32.8, 29.6, 60), ("3/lixo", 30.6, 25.5),
            (PLANTA, 35, 40), (SOFA, 28.5, 42.8), ("1/capacho", 24, 39.4),
        ],
        especiais_parados=[("3/rian", 30.5, 6.7)],
        lixo=[(30, 18, [PAPEL, LATA, LATA, COPO]), (28, 21, [LATA, PAPEL]), (30, 6, [LATA, LATA, LATA, PAPEL, "2/pizza"]), (42, 17, [LATA, COPO, PAPEL]), (48, 19, [LATA, LATA, COPO, PAPEL]), (41, 9, [PAPEL, PAPEL]), (49, 8, [PAPEL, CEL]),
            (24, 29, [LATA, PAPEL, "3/teclado"]), (33, 31, [LATA, PAPEL]), (10, 11, [LATA, PAPEL]), (16, 17, [LATA, COPO]), (28, 40, [PAPEL, LATA])]),
    "nitro": dict(
        piso={"*": ".", "REUNIÃO": ",", "DONO DO NITRO": ",", "COFRE": ":", "SEGURANÇA": ":"},
        pecas=[
            # reunião
            ("4/mesa", 29.5, 22), ("4/grafico", 29.5, 22), ("4/contrato", 26, 21.6, 8), ("4/jarra", 33, 21.6), ("4/contrato", 32, 22.8, 190), ("1/copo", 27.4, 22.8),
            ("4/diretor", 26, 19), ("4/suborno", 30, 19), ("4/diretor", 34, 19), ("4/diretor", 26, 25, 180), ("4/diretor", 30, 25, 180), ("4/suborno", 34, 25, 180), ("4/oferta", 23, 17.6),
            # dono do Nitro
            (MESA, 29.5, 5), ("4/diretor", 29, 3, 0), ("4/nitro", 29.5, 11.3), ("4/maleta", 25, 6), ("4/maleta", 34, 5.6, 20), (PLANTA, 21.6, 8), (PLANTA, 37.4, 8), (SOFA, 23.9, 11.6), (SOFA, 35, 11.6), ("4/recibos", 32.6, 3.6),
            # hall e galeria
            ("4/pagar", 29.5, 38.6), (PLANTA, 25, 39.9), (PLANTA, 34.4, 39.9), (PLANTA, 25, 33.9), (PLANTA, 33.9, 33.9), ("4/etiqueta", 25.8, 41), ("4/etiqueta", 33.6, 34.4),
            # secretaria
            (MESA, 8, 20), ("4/poltrona", 8, 21.6), (MESA, 12.5, 24), (CADEIRA, 12.5, 25.4), (PLANTA, 15.9, 17.1), ("4/etiqueta", 9.4, 20.2), (SOFA, 15.9, 25, 90), ("4/suborno", 6, 23),
            # cofre
            *[("4/maleta", x, y, a) for x, y, a in ((50, 18.5, 0), (52.2, 20, 15), (50.4, 20.6, -8), (52, 23, 90), (49.6, 24.6, 10))], *[("4/recibos", x, y) for x, y in ((46, 24.8), (48, 25.4), (51, 22))], ("3/rack", 46.5, 18), ("3/rack", 46.5, 20), ("4/suborno", 49, 22),
            # jurídico e marketing
            (MESA, 14.5, 10.5), ("4/poltrona", 14.5, 12), (PASTA, 12.4, 9.8, 30), (PLANTA, 17.9, 13.6), (MESA, 43.5, 10.2), ("4/poltrona", 43.5, 11.8), ("4/grafico", 47, 11, 10), (PLANTA, 41, 13.7), ("4/etiqueta", 45, 13),
            # segurança e adega
            (MESA, 18, 31.9), (CADEIRA, 18, 33.4), ("3/rack", 13.5, 32), (SOFA, 20.5, 29.9), (BALCAO, 39.5, 31, 90), (BALCAO, 42, 32, 90), (BALCAO, 44.5, 31, 90), ("4/jarra", 39.5, 30.4), ("4/jarra", 42, 31.6), ("4/jarra", 44.5, 31.2), ("4/etiqueta", 40.8, 33.4),
        ],
        lixo=[(22, 20, ["4/nota"] * 5), (36, 23, ["4/nota"] * 5), (29, 8, ["4/nota"] * 4), (50, 21, ["4/nota"] * 8), (8, 23, ["4/nota", "4/nota", PAPEL]), (14, 11, ["4/contrato", PAPEL, PAPEL]), (44, 12, ["4/etiqueta", PAPEL]), (12, 22, [PAPEL, "4/recibos"]),
            (18, 33, [COPO, PAPEL]), (42, 33, ["4/jarra", "4/nota"]), (29, 32, ["4/nota", "4/nota"]), (30, 41, ["4/nota", PAPEL])]),
    "cobertura": dict(
        piso={"*": ",", "ANTESSALA": ":"},
        pecas=[
            # comício: palco ao norte, heliponto no meio, plateia vazia atrás das grades
            ("5/heliponto-grande", 30.5, 23), ("5/palco", 30.5, 15.3), ("5/bandeirinhas", 26.5, 18), ("5/bandeirinhas", 34.5, 18),
            *[("5/caixa-som", x, y) for x, y in ((22.8, 14.5), (22.8, 16.6), (38.2, 14.5), (38.2, 16.6))],
            ("5/urna", 25.8, 16.6), ("5/urna", 35.2, 16.6), ("5/senha-002", 30.5, 19.2),
            ("5/holofote", 21.5, 19.5, 45), ("5/holofote", 39.5, 19.5, 135), ("5/holofote", 21.5, 28.5, 315), ("5/holofote", 39.5, 28.5, 225),
            *[("5/grade-comicio", x, 30.2) for x in (24.5, 26.5, 34.5, 36.5)], ("5/confete", 26, 28), ("5/confete", 35.5, 27.5), ("5/confete", 30.5, 32),
            ("5/imposto", 23.5, 25.5), ("5/imposto", 37.5, 20.5),
            # alas: cobertura para se esconder da tinta
            ("5/caixa-dagua", 6, 25), ("5/caixa-dagua", 55, 25), ("5/antena", 10, 22), ("5/antena", 51, 22),
            *[("5/exaustor", x, y) for x, y in ((17, 11), (44, 11), (15, 21.5), (46, 21.5), (14, 34), (47, 34), (9, 11), (52, 11))],
            ("5/antena", 11, 34.3), ("5/antena", 50, 34.3), ("4/maleta", 7, 22.8, 30), ("4/maleta", 54.5, 22.8, 200), ("5/antena", 33.5, 5),
            # antessala: camarim do candidato
            ("5/painel-campanha", 30.5, 40.2), (PLANTA, 23.6, 43), (PLANTA, 37.4, 41), (SOFA, 30.5, 44.6), (MESA, 35, 43.4), ("4/maleta", 27, 44, 80),
        ],
        lixo=[(30, 18, ["5/decretos"] * 4), (25, 27, ["5/decretos", "5/decretos", PAPEL]), (37, 25, ["5/decretos", "5/decretos", PAPEL]), (30, 34, ["5/decretos", PAPEL, "5/confete"]), (10, 10, [LATA, PAPEL, "4/nota"]),
            (50, 10, [LATA, PAPEL, "4/nota"]), (50, 34, [LATA, PAPEL, "4/nota"]), (10, 34, [PAPEL, LATA, "4/nota"]), (28, 43, [PAPEL, LATA, COPO, "5/decretos"])]),
}
for andar in MOVEIS.values():
    andar["pecas"] += andar.pop("especiais_parados", [])
