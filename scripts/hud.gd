extends Control
## Placar, mensagens, telas e mira, desenhados por cima do jogo em unidades de 480x270.

const Mapas := preload("res://scripts/mapas.gd")
const Armas := preload("res://scripts/armas.gd")

const AMARELO := Color("ffd23f")
const CIANO := Color("4df3ff")
const MAGENTA := Color("ff2e88")
const VERMELHO := Color("e0203a")
const LILAS := Color("c9b2ff")
const NOITE := Color("12081f")
const TAM := Vector2(480, 270)
const FRASES_MORTE := ["MEU TIME É UM LIXO", "VOCÊ TÁ ME HUMILHANDO", "NÃO TEM NADA PARA COMER", "SÓ QUERIA UM MILK-SHAKE"]
## Um pixel da Jersey 10 vale esta fração do tamanho da fonte (14, 19, 23, 28... dão pixel inteiro em 1080p).
const PIXEL := 75.0 / 1400.0
const ESQUERDA := 0.0
const CENTRO := 0.5
const DIREITA := 1.0
const CONTORNO := [Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1),
	Vector2(0, 1), Vector2(1, 1)]
const CONTORNO_RELEVO := [Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0),
	Vector2(-1, 1), Vector2(0, 1), Vector2(2, 1), Vector2(3, 1), Vector2(1, 2), Vector2(3, 2),
	Vector2(1, 3), Vector2(2, 3), Vector2(3, 3)]
const LINHAS_TITULO := [
	"WASD ANDAR    MOUSE MIRAR    CLIQUE ATACAR / ATIRAR",
	"BOTÃO DIREITO PEGAR OU ARREMESSAR ARMA",
	"ESPAÇO EXECUTAR QUEM ESTÁ NO CHÃO",
	"TAB OU M MAPA    SHIFT OLHAR LONGE    R RECOMEÇAR    ESC PAUSA",
]
const DIRS_MIRA := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]

var jogo
var fonte := FontFile.new()
var frase_morte := ""
var _pontos_vistos := 0
var _combo_visto := 0
var _astra_visto := false
var _pulo_pontos := -9.0
var _pulo_combo := -9.0
var _troca_sprite := -9.0
var _morreu_em := -9.0
var _cache_linhas := {}  # "tam:texto" -> [TextLine, largura, ascent]
var _poly_faixa := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _ci: RID
var _oversampling := 0.0


func _ready() -> void:
	fonte.load_dynamic_font("res://arte/fontes/Jersey10-Regular.ttf")
	fonte.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	fonte.hinting = TextServer.HINTING_NONE
	fonte.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	_ci = get_canvas_item()


func _linha(s: String, tam: int) -> Array:
	var chave := str(tam) + ":" + s
	var entrada = _cache_linhas.get(chave)
	if entrada != null:
		return entrada
	if _cache_linhas.size() >= 256:
		_cache_linhas.clear()
	var tl := TextLine.new()
	tl.add_string(s, fonte, tam)
	entrada = [tl, tl.get_line_width(), tl.get_line_ascent()]
	_cache_linhas[chave] = entrada
	return entrada


func _largura(s: String, tam: int) -> float:
	return _linha(s, tam)[1]


## Texto com contorno em blocos; com "relevo", ganha uma segunda cor deslocada para baixo.
func _txt(p: Vector2, s: String, tam: int, cor: Color, alinha := ESQUERDA, relevo := Color.TRANSPARENT,
		ang := 0.0, escala := 1.0) -> void:
	var entrada := _linha(s, tam)
	var tl: TextLine = entrada[0]
	var u := tam * PIXEL
	var o := Vector2(-float(entrada[1]) * alinha, -float(entrada[2]))
	var preto := Color(0, 0, 0, cor.a)
	var usa_xf := ang != 0.0 or escala != 1.0
	if usa_xf:
		draw_set_transform(p, ang, Vector2.ONE * escala)
	else:
		o += p
	var ci := _ci
	var os := _oversampling
	var fundura := 2 if relevo.a > 0.0 else 0
	if fundura > 0 and cor.a >= 1.0:
		for d: Vector2 in CONTORNO_RELEVO:
			tl.draw(ci, o + d * u, preto, os)
	else:
		var desl := Vector2(u * fundura, u * fundura)
		for d: Vector2 in CONTORNO:
			var du := d * u
			if fundura > 0:
				tl.draw(ci, o + du + desl, preto, os)
			tl.draw(ci, o + du, preto, os)
	if fundura > 0:
		var cor_r := Color(relevo, cor.a)
		for k in range(fundura, 0, -1):
			var ku := u * k
			tl.draw(ci, o + Vector2(ku, ku), cor_r, os)
	tl.draw(ci, o, cor, os)
	if usa_xf:
		draw_set_transform_matrix(Transform2D.IDENTITY)


## Título que ondula letra a letra.
func _ondulado(p: Vector2, s: String, tam: int, cor: Color, relevo: Color) -> void:
	var x := p.x - _largura(s, tam) / 2.0
	var t3: float = jogo.tempo * 3.0
	for i in s.length():
		var ch := s[i]
		var onda := sin(t3 - i * 0.5)
		_txt(Vector2(x, p.y + onda * 2.0), ch, tam, cor, ESQUERDA, relevo, onda * 0.04)
		x += _largura(ch, tam)


## Faixa inclinada que atravessa a tela.
func _faixa(y: float, altura: float, cor: Color, queda := 10.0) -> void:
	var meio := altura / 2.0
	var m := meio + 3.0
	_poly_faixa[0] = Vector2(-4.0, y + queda - m)
	_poly_faixa[1] = Vector2(TAM.x + 4.0, y - queda - m)
	_poly_faixa[2] = Vector2(TAM.x + 4.0, y - queda + m)
	_poly_faixa[3] = Vector2(-4.0, y + queda + m)
	draw_colored_polygon(_poly_faixa, Color.BLACK)
	_poly_faixa[0] = Vector2(-4.0, y + queda - meio)
	_poly_faixa[1] = Vector2(TAM.x + 4.0, y - queda - meio)
	_poly_faixa[2] = Vector2(TAM.x + 4.0, y - queda + meio)
	_poly_faixa[3] = Vector2(-4.0, y + queda + meio)
	draw_colored_polygon(_poly_faixa, cor)


func _draw() -> void:
	_oversampling = get_viewport().get_oversampling()
	if jogo.usar_astra != _astra_visto:
		_astra_visto = jogo.usar_astra
		_troca_sprite = jogo.tempo
	match jogo.tela:
		"titulo":
			_titulo()
		"intro":
			_intro()
		"resultado":
			_resultado()
		_:
			_partida()


func _titulo() -> void:
	var meio := TAM.x / 2.0
	draw_rect(Rect2(Vector2.ZERO, TAM), Color(NOITE, 0.82))
	_faixa(66, 96, Color("2a0f4a"))
	_faixa(118, 4, MAGENTA)
	_faixa(125, 2, CIANO)
	_ondulado(Vector2(meio, 62), "DEGUSTADOR", 56, AMARELO, VERMELHO)
	_ondulado(Vector2(meio, 98), "DA NOITE", 42, CIANO, MAGENTA)
	_txt(Vector2(meio, 148), "PRÉDIO DO DISCORD", 23, Color.WHITE, CENTRO, MAGENTA)
	for i in LINHAS_TITULO.size():
		_txt(Vector2(meio, 171 + i * 14), LINHAS_TITULO[i], 14, LILAS, CENTRO)
	if fmod(jogo.tempo, 1.0) < 0.7:
		_txt(Vector2(meio, 246), "CLIQUE PARA COMEÇAR", 28, AMARELO, CENTRO, VERMELHO)


func _intro() -> void:
	var def: Dictionary = Mapas.ANDARES[jogo.andar]
	var chega := 1.0 - pow(1.0 - clampf((jogo.INTRO_DUR - jogo.intro_t) / 0.3, 0.0, 1.0), 3.0)
	draw_rect(Rect2(Vector2.ZERO, TAM), NOITE)
	for k in 9:
		_faixa(-20.0 + k * 40.0 + fmod(jogo.tempo * 14.0, 40.0), 14, Color("1c0c33"))
	_faixa(108, 46, MAGENTA)
	_faixa(138, 4, CIANO)
	_txt(Vector2(TAM.x / 2.0 - (1.0 - chega) * 420.0, 119), def["nome"], 42, Color.WHITE, CENTRO, NOITE, -0.042)
	_txt(Vector2(TAM.x / 2.0 + (1.0 - chega) * 420.0, 190), "\"" + def["fala"] + "\"", 28, AMARELO, CENTRO, VERMELHO, -0.042)


func _resultado() -> void:
	var meio := TAM.x / 2.0
	draw_rect(Rect2(Vector2.ZERO, TAM), NOITE)
	_faixa(30, 30, Color("2a0f4a"), 6)
	_txt(Vector2(meio, 39), "FIM DA AULA DE GRAMÁTICA", 28, AMARELO, CENTRO, VERMELHO)
	var y := 70
	for r in jogo.resumo:
		_txt(Vector2(84, y), r["nome"], 19, Color.WHITE)
		_txt(Vector2(344, y), "%d" % r["pontos"], 19, CIANO, DIREITA)
		_txt(Vector2(396, y), "%.0fs" % r["tempo"], 19, LILAS, DIREITA)
		y += 17
	_txt(Vector2(84, y + 8), "TOTAL", 28, AMARELO)
	_txt(Vector2(344, y + 8), "%d" % jogo.pontos_total, 28, AMARELO, DIREITA, VERMELHO)
	_txt(Vector2(84, y + 28), "MAIOR COMBO %dx    MORTES %d" % [jogo.combo_max, jogo.mortes_total], 19, Color.WHITE)
	_txt(Vector2(meio - 20, 240), "NOTA", 28, Color.WHITE, DIREITA, MAGENTA)
	_txt(Vector2(meio + 20, 252), jogo.nota(), 84, AMARELO, CENTRO, VERMELHO, sin(jogo.tempo * 2.0) * 0.1)


func _partida() -> void:
	var xf: Transform2D = jogo.get_viewport().get_canvas_transform()
	var coop: bool = jogo.jogadores.size() > 1
	if jogo.mapa.aberto:
		jogo.mapa.desenhar(self)
		_mira()
		return
	_tinta()
	if coop:
		_nomes_coop(xf)
	_textos_do_mundo(xf)
	_placar()
	if coop and jogo.resgate_t > 0.0 and jogo.tela == "jogo":
		_resgate()
	_arma()
	_chefe()
	if jogo.limpo:
		if jogo.limpo_t < 2.2:
			_faixa(58, 26, VERMELHO, 6)
			_txt(Vector2(TAM.x / 2.0, 65), "FIM DA AULA DE GRAMÁTICA", 28, AMARELO, CENTRO, NOITE, -0.025)
		else:
			_seta_saida(xf)
	if jogo.tela == "morto":
		_morte()
	else:
		frase_morte = ""
	if jogo.pausado:
		draw_rect(Rect2(Vector2.ZERO, TAM), Color(NOITE, 0.72))
		_faixa(128, 54, Color("2a0f4a"))
		_txt(Vector2(TAM.x / 2.0, 143), "PAUSA", 56, AMARELO, CENTRO, VERMELHO, -0.042)
		if jogo.rede_papel != "":
			_txt(Vector2(TAM.x / 2.0, 172), "O JOGO CONTINUA PARA O AMIGO", 19, LILAS, CENTRO)
			_txt(Vector2(TAM.x / 2.0, 188), "ESC VOLTAR    Q SAIR DA SALA", 19, Color.WHITE, CENTRO)
		else:
			_txt(Vector2(TAM.x / 2.0, 188), "F11 JANELA / TELA CHEIA    ALT+F4 SAIR", 19, Color.WHITE, CENTRO)
	_mira()


## Onomatopeias e pontos: nascem grandes, assentam e somem.
func _textos_do_mundo(xf: Transform2D) -> void:
	for t in jogo.textos:
		var cor: Color = t.cor
		var relevo := cor.darkened(0.62)
		if cor == Color.WHITE:
			cor = CIANO
			relevo = MAGENTA
		cor.a = clampf(t.vida / t.vida0 * 2.5, 0.0, 1.0)
		var pulo: float = 1.0 + 0.6 * exp(-(t.vida0 - t.vida) * 16.0)
		var p: Vector2 = xf * t.pos
		var meia := _largura(t.txt, t.tam) / 2.0 + 4.0
		p.x = clampf(p.x, meia, TAM.x - meia)
		_txt(p, t.txt, t.tam, cor, CENTRO, relevo, t.ang, pulo)


func _placar() -> void:
	var total: int = jogo.pontos_total + jogo.pontos_andar
	if total > _pontos_vistos:
		_pulo_pontos = jogo.tempo
	_pontos_vistos = total
	var pulo := exp(-(jogo.tempo - _pulo_pontos) * 9.0)
	_txt(Vector2(470, 27), "%d PTS" % total, 37, CIANO, DIREITA, MAGENTA,
		-0.035 + sin(jogo.tempo * 1.7) * 0.025 - pulo * 0.04, 1.0 + pulo * 0.2)
	if jogo.combo > _combo_visto:
		_pulo_combo = jogo.tempo
	_combo_visto = jogo.combo
	if jogo.combo > 1:
		var bate := exp(-(jogo.tempo - _pulo_combo) * 9.0)
		var ang := 0.04 - sin(jogo.tempo * 2.3) * 0.03 + bate * 0.08
		_txt(Vector2(466, 59), "%dx COMBO" % jogo.combo, 28, AMARELO, DIREITA, VERMELHO, ang, 1.0 + bate * 0.25)
		var cheio: float = 76.0 * jogo.combo_t / jogo.COMBO_JANELA
		draw_rect(Rect2(389, 65, 80, 6), Color.BLACK)
		draw_rect(Rect2(467 - cheio, 67, cheio, 2), AMARELO if cheio > 25.0 else VERMELHO)
	_txt(Vector2(9, 16), Mapas.ANDARES[jogo.andar]["nome"], 19, Color.WHITE, ESQUERDA, Color("5b2a9a"))
	_txt(Vector2(9, 31), "RESTAM %d" % jogo.vivos_restantes(), 19, AMARELO)
	if jogo.tempo - _troca_sprite < 2.0:
		_txt(Vector2(470, 262), "SPRITE: " + ("ASTRA" if jogo.usar_astra else "CLAUDE"), 19, LILAS, DIREITA)


func _arma() -> void:
	var arma: Dictionary = jogo.jog.arma
	if arma.is_empty():
		_txt(Vector2(10, 260), "PUNHOS", 37, Color.WHITE, ESQUERDA, Color("5b2a9a"), -0.035)
		return
	var inf := Armas.info(arma["id"])
	if inf["tipo"] != "fogo":
		_txt(Vector2(10, 260), inf["nome"], 37, Color.WHITE, ESQUERDA, Color("5b2a9a"), -0.035)
		return
	var mun := str(arma["mun"])
	_txt(Vector2(10, 260), mun, 42, AMARELO if arma["mun"] > 0 else MAGENTA, ESQUERDA, VERMELHO, -0.035)
	var x := 15.0 + _largura(mun, 42)
	_txt(Vector2(x, 248), inf["nome"], 19, Color.WHITE)
	_txt(Vector2(x, 261), "/ %d" % inf["mun"], 19, LILAS)


## Vida do Polvo: barra no comício e no fim, um tentáculo por braço no meio.
func _chefe() -> void:
	var c = jogo.polvo.corpo()
	if c == null or c.morto or int(c.modo) == jogo.Polvo.DISCURSO:
		return
	var meio := TAM.x / 2.0
	_txt(Vector2(meio, 247), "POLVO, O CANDIDATO DO POVO", 19, Color.WHITE, CENTRO, Color("5b2a9a"))
	if jogo.polvo.legenda_t > 0.0 and jogo.tela == "jogo":
		_txt(Vector2(meio, 226), jogo.polvo.legenda, 23, AMARELO, CENTRO, VERMELHO)
	if int(c.modo) == jogo.Polvo.BRACOS:
		var tex: Texture2D = jogo.polvo.textura("5/coto")
		var vivos: int = jogo.polvo.bracos().size()
		for k in 8:
			draw_texture_rect(tex, Rect2(meio - 92 + k * 23, 252, 21, 15), false, Color.WHITE if k < vivos else Color(0.1, 0.05, 0.15, 0.8))
		return
	var cheio: float = float(c.hp) / (jogo.Polvo.HP_NU if int(c.modo) == jogo.Polvo.NU else jogo.Polvo.HP_COMICIO)
	draw_rect(Rect2(meio - 92, 255, 184, 8), Color.BLACK)
	draw_rect(Rect2(meio - 90, 257, 180.0 * clampf(cheio, 0.0, 1.0), 4), MAGENTA)


## Tinta do Polvo na tela: grossa no começo, depois escorre e some.
func _tinta() -> void:
	var t: float = jogo.polvo.tinta
	if t <= 0.0:
		return
	var cantos := [Vector2(-30, -24), Vector2(236, -34), Vector2(24, 96), Vector2(256, 104)]
	for k in 4:
		var rala := t < 1.6 + k * 0.3
		var tex: Texture2D = jogo.polvo.textura("5/tinta-%d%s" % [k + 1, "-rala" if rala else ""])
		var chega := clampf((jogo.Polvo.TINTA_DURA - t) * 9.0 - k, 0.0, 1.0)
		var lado: Vector2 = tex.get_size() * 1.15 * chega
		var p: Vector2 = cantos[k] + Vector2(0, (jogo.Polvo.TINTA_DURA - t) * 5.0) + tex.get_size() * 0.575 - lado / 2.0
		draw_texture_rect(tex, Rect2(p, lado), false, Color(1, 1, 1, clampf(t, 0.0, 1.0)))


func _morte() -> void:
	if frase_morte == "":
		frase_morte = FRASES_MORTE.pick_random()
		_morreu_em = jogo.tempo
	var bate := exp(-(jogo.tempo - _morreu_em) * 7.0)
	draw_rect(Rect2(Vector2.ZERO, TAM), Color(0.3, 0.0, 0.08, 0.42))
	_faixa(130, 40, Color(NOITE, 0.92))
	var tremor := Vector2(sin(jogo.tempo * 47.0), cos(jogo.tempo * 53.0)) * bate * 4.0
	_txt(Vector2(TAM.x / 2.0, 140) + tremor, frase_morte, 37, Color.WHITE, CENTRO, VERMELHO, -0.042, 1.0 + bate * 0.3)
	var dica := "RECOMEÇANDO..." if jogo.jogadores.size() > 1 else "[R] TENTAR DE NOVO"
	_txt(Vector2(TAM.x / 2.0, 178), dica, 23, AMARELO, CENTRO, MAGENTA)


## Coop: P1 e P2 em cima de cada personagem.
func _nomes_coop(xf: Transform2D) -> void:
	for k in jogo.jogadores.size():
		var j = jogo.jogadores[k]
		var cor := AMARELO if k == 0 else CIANO
		if not j.vivo:
			cor = Color(cor, 0.5)
		_txt(xf * j.pos + Vector2(0, -15), "P%d" % (k + 1), 14, cor, CENTRO)


## Coop: quanto tempo o vivo ainda tem para salvar o parceiro.
func _resgate() -> void:
	var caido := 1
	for k in jogo.jogadores.size():
		if not jogo.jogadores[k].vivo:
			caido = k + 1
	var tem_chefe := false
	for ini in jogo.inimigos:
		if ini.tipo == "polvo":
			tem_chefe = true
	var falta: float = jogo.resgate_t
	var bate := exp(-fmod(jogo.tempo, 1.0 if falta > 10.0 else 0.5) * 8.0)
	var cor := VERMELHO if falta < 10.0 else Color.WHITE
	_txt(Vector2(TAM.x / 2.0, 46), "%d" % ceili(falta), 42, cor, CENTRO, NOITE, 0.0, 1.0 + bate * 0.15)
	var pedido := "MATE O CHEFE" if tem_chefe else "CHEGUE NA SAÍDA"
	_txt(Vector2(TAM.x / 2.0, 62), "P%d CAIU! %s PARA ELE VOLTAR" % [caido, pedido], 19, AMARELO, CENTRO)


func _seta_saida(xf: Transform2D) -> void:
	var p: Vector2 = xf * jogo.saida
	var margem := 26.0
	if Rect2(Vector2.ONE * margem, TAM - Vector2.ONE * margem * 2).has_point(p):
		_txt(p + Vector2(0, -16 - absf(sin(jogo.tempo * 5.0)) * 4.0), "SAÍDA", 23, AMARELO, CENTRO, VERMELHO)
		return
	var meio := TAM / 2.0
	var dir := (p - meio).normalized()
	var borda := minf(absf((meio.x - margem) / maxf(absf(dir.x), 0.001)), absf((meio.y - margem) / maxf(absf(dir.y), 0.001)))
	var ponta := meio + dir * (borda + sin(jogo.tempo * 6.0) * 3.0)
	var lado := dir.orthogonal()
	var seta := PackedVector2Array([ponta + dir * 8, ponta - dir * 6 + lado * 12, ponta - dir * 6 + lado * 5,
		ponta - dir * 20 + lado * 5, ponta - dir * 20 - lado * 5, ponta - dir * 6 - lado * 5, ponta - dir * 6 - lado * 12])
	draw_colored_polygon(seta, VERMELHO)
	seta.append(seta[0])
	draw_polyline(seta, Color.BLACK, 2.0)
	_txt(ponta - dir * 30 + Vector2(0, 5), "SAÍDA", 19, AMARELO, CENTRO)


func _mira() -> void:
	desenhar_mira(self)


## Mira no lugar do mouse; a tela de coop usa a mesma por cima dos botões.
func desenhar_mira(alvo: CanvasItem) -> void:
	var m := alvo.get_viewport().get_mouse_position()
	var c := AMARELO if fmod(jogo.tempo * 3.0, 1.0) < 0.5 else Color.WHITE
	for d: Vector2 in DIRS_MIRA:
		var braco := Rect2(m + d * 5.0, Vector2.ZERO).expand(m + d * 8.0).grow(0.75)
		alvo.draw_rect(braco.grow(0.75), Color.BLACK)
		alvo.draw_rect(braco, c)
	alvo.draw_rect(Rect2(m - Vector2.ONE, Vector2.ONE * 2.0), Color.BLACK)
	alvo.draw_rect(Rect2(m - Vector2.ONE * 0.5, Vector2.ONE), c)
