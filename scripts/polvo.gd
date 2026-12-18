extends RefCounted
## Luta da cobertura: Polvo, o candidato do povo.
## Etapas (Ator.modo do corpo): DISCURSO até alguém chegar perto; COMICIO, disfarçado, perde a fantasia;
## RASGA, vira polvo e vai ao heliponto; BRACOS, oito tentáculos (o corpo só apanha sem nenhum);
## NU, sem braços, investe na raiva. No coop o anfitrião decide e o convidado só desenha.

const Cenario := preload("res://scripts/cenario.gd")

enum { DISCURSO, COMICIO, RASGA, BRACOS, NU }
## Estados de um braço (Ator.modo).
enum { SOLTO, MIRA, BATE, PRESO, GIRA_MIRA, GIRA }

const HP_COMICIO := 18
const HP_NU := 10
const HP_BRACO := 5
const COMPRIMENTO := 158.0
const GOMOS := 16
const CENTRO := Vector2(30.5, 22.5) * 16.0
## Metade da área em que ele anda durante o comício.
const PALCO := Vector2(120, 84)
const TINTA_DURA := 4.0
const ROXO := Color("a724c9")
const ESCURO := Color("21002c")
const FALAS_COMICIO := ["VOTA EM MIM QUE EU TE DOU CARGO", "PROMETO NITRO PARA TODOS", "QUEM CRITICAR TOMA BAN",
	"É TUDO PELO POVO"]
const FALAS_BRACOS := ["OITO BRAÇOS PARA ABRAÇAR O POVO", "UM CARGO EM CADA BRAÇO", "VOLTA AQUI ELEITOR",
	"ME DÁ UM ABRAÇO"]
const FALAS_CORTE := ["MEU BRAÇO DIREITO!", "ESSE ERA O DO TESOURO!", "ISSO É PERSEGUIÇÃO!", "EU TENHO MAIS!",
	"MEU VICE NÃO!", "CHAMA O RIAN!", "SÓ FALTA UM!", "FIQUEI SEM BASE!"]
const TRAPOS := ["terno", "gravata", "faixa", "sapato", "sapato", "microfone"]
const ALAS := [Vector2(9, 10), Vector2(51, 10), Vector2(6, 25), Vector2(55, 25), Vector2(9, 34), Vector2(51, 34)]

var jogo
var gotas: Array = []    # {pos, vel, vida}
var taxas: Array = []    # {pos, t}
var trapos: Array = []   # {tex, pos, vel, ang, giro} ou {pontos, t}: o que caiu no chão
var tinta := 0.0         # segundos de tinta que faltam na tela desta máquina
var legenda := ""       # o que ele está dizendo, escrito em cima da barra de vida
var legenda_t := 0.0
var marco := false       # já virou polvo neste andar: recomeça daqui
var _estica := PackedFloat32Array()
var _recua := PackedFloat32Array()
var _t_acao := 0.0
var _t_fala := 0.0
var _acao := 0
var _prepara := ""
var _aviso := 0.0
var _tex := {}
var _curvas: Array = []    # linha de cada braço neste quadro, para os acertos
var _caixas: Array = []    # e a caixa em volta dela


func _init(j) -> void:
	jogo = j
	_estica.resize(8)
	_recua.resize(8)
	_curvas.resize(8)
	_caixas.resize(8)


func textura(nome: String) -> ImageTexture:
	if not _tex.has(nome):
		_tex[nome] = ImageTexture.create_from_image(Cenario.arte("objetos", nome))
	return _tex[nome]


## Chamado a cada vez que o andar (re)começa.
func preparar() -> void:
	gotas.clear()
	taxas.clear()
	trapos.clear()
	tinta = 0.0
	legenda_t = 0.0
	_t_acao = 1.2
	_t_fala = 2.0
	_acao = 0
	_prepara = ""
	_estica.fill(0.0)
	_recua.fill(0.0)
	_caixas.fill(Rect2())
	var c = corpo()
	if c != null and marco:
		c.modo = RASGA
		c.carga = 1.0


func corpo():
	for a in jogo.inimigos:
		if a.tipo == "polvo":
			return a
	return null


func bracos() -> Array:
	return jogo.inimigos.filter(func(a): return a.tipo == "braco" and not a.morto)


## Dá para ferir agora? (o corpo é intocável enquanto tiver braço)
func exposto(a) -> bool:
	if a.tipo == "braco":
		return a.passo >= 1.0
	return int(a.modo) in [DISCURSO, COMICIO, NU] and not a.derrotado


# ---------------------------------------------------------------- simulação (só quem manda no jogo)

func passo(c, dt: float) -> void:
	c.swing = maxf(0.0, c.swing - dt)
	if c.morto or c.derrotado:
		c.vel = Vector2.ZERO
		return
	_aviso -= dt
	for a in jogo.inimigos:
		if a.tipo == "capanga" and a.pos.distance_squared_to(c.pos) < 1764.0:
			a.pos = jogo._mover(a.pos, (a.pos - c.pos).normalized() * 160.0 * dt, a.r)
	var presa = jogo._jog_perto(c.pos)
	var d: Vector2 = presa.pos - c.pos
	match int(c.modo):
		DISCURSO:
			if presa.vivo and d.length() < 250.0 and jogo.visao(c.pos, presa.pos):
				_comecar(c)
		COMICIO:
			_comicio(c, presa, d, dt)
		RASGA:
			c.carga -= dt
			c.pos = c.pos.lerp(CENTRO, minf(1.0, dt * 3.0))
			c.ang = lerp_angle(c.ang, PI / 2, minf(1.0, dt * 4.0))
			jogo.tremor = maxf(jogo.tremor, 2.5)
			if c.carga <= 0.0:
				_brotar(c)
		BRACOS:
			jogo._virar(c, d.angle(), 0.8, dt)
			_com_bracos(c, presa, d, dt)
		NU:
			_nu(c, presa, d, dt)
	_gotas(dt)
	_taxas(dt)


func _comecar(c) -> void:
	c.modo = COMICIO
	_fala("MEU POVO! MAIS UM QUE VEIO PEDIR CARGO", 2.6)
	jogo._som("alerta")


func _fala(s: String, vida := 2.2) -> void:
	_t_fala = randf_range(4.5, 7.0)
	falar(s, vida)
	jogo._fx(["fala", s, vida])


func falar(s: String, vida: float) -> void:
	legenda = s
	legenda_t = vida


func _falar_de_vez_em_quando(dt: float, falas: Array) -> void:
	_t_fala -= dt
	if _t_fala <= 0.0:
		_fala(falas.pick_random())


## Anda pelo palanque, joga leques de tinta, carimba taxas no chão e cospe na tela.
func _comicio(c, presa, d: Vector2, dt: float) -> void:
	_falar_de_vez_em_quando(dt, FALAS_COMICIO)
	jogo._virar(c, d.angle(), 3.0, dt)
	if _preparando(c, presa, d, dt):
		return
	var quer: Vector2 = presa.pos - d.normalized() * 110.0
	quer = CENTRO + (quer - CENTRO).clamp(-PALCO, PALCO)
	var rumo: Vector2 = quer - c.pos
	c.vel = rumo.normalized() * 52.0 if rumo.length() > 8.0 else Vector2.ZERO
	c.pos = jogo._mover(c.pos, c.vel * dt, 14.0)
	_t_acao -= dt
	if _t_acao <= 0.0 and presa.vivo:
		_t_acao = 1.25
		_armar(c, ["leque", "taxa", "leque", "jato"][_acao % 4])
		_acao += 1


func _com_bracos(c, presa, d: Vector2, dt: float) -> void:
	var vivos := bracos()
	if vivos.is_empty():
		c.modo = NU
		c.hp = HP_NU
		c.r = 15.0
		c.carga = 0.0
		c.cd_inv = 1.2
		_prepara = ""
		jogo.tremor = 7.0
		jogo._som("slam")
		_fala("AGORA É PESSOAL!")
		return
	_falar_de_vez_em_quando(dt, FALAS_BRACOS)
	for a in vivos:
		_braco(c, a, presa, dt)
	if vivos[0].passo < 1.0 or not presa.vivo or _preparando(c, presa, d, dt):
		return
	_t_acao -= dt
	if _t_acao > 0.0:
		return
	_acao += 1
	# quanto menos braços, mais depressa ele bate
	_t_acao = lerpf(0.55, 1.15, vivos.size() / 8.0)
	if d.length() > COMPRIMENTO + 34.0:
		_armar(c, "jato" if _acao % 3 == 0 else "leque")
	elif _acao % 6 == 5:
		_armar(c, "jato")
	else:
		_mandar_braco(vivos, d.angle(), _acao % 4 == 3)


## Escolhe o braço solto mais virado para o jogador: bate de cima para baixo ou varre o chão.
func _mandar_braco(vivos: Array, ang: float, varre: bool) -> void:
	var melhor = null
	var md := 99.0
	for a in vivos:
		var dif := absf(angle_difference(a.ang, ang))
		if int(a.modo) == SOLTO and dif < md:
			md = dif
			melhor = a
	if melhor == null:
		return
	if varre:
		var lado := 1.0 if randf() < 0.5 else -1.0
		melhor.modo = GIRA_MIRA
		melhor.carga = 0.85
		melhor.ang = ang - lado * 0.85
		melhor.ang_pernas = ang + lado * 0.85
	else:
		melhor.modo = MIRA
		melhor.carga = 0.7


func _braco(c, a, presa, dt: float) -> void:
	a.swing = maxf(0.0, a.swing - dt)
	a.passo = minf(1.0, a.passo + dt * 1.3)
	a.pos = curva(c, a)[9]
	match int(a.modo):
		SOLTO:
			var casa: float = a.indice * TAU / 8.0 + sin(jogo.tempo * 0.4) * 0.3
			a.ang = lerp_angle(a.ang, casa, minf(1.0, dt * 2.5))
		MIRA:
			a.carga -= dt
			if a.carga > 0.25:
				jogo._virar(a, (presa.pos - c.pos).angle(), 5.0, dt)
			if a.carga <= 0.0:
				a.modo = BATE
				a.ataque = 0.16
				_estica[a.indice] = 1.0
				_recua[a.indice] = 0.0
				jogo.tremor = maxf(jogo.tremor, 4.5)
				jogo._som("slam", -3.0)
				var rumo := Vector2.from_angle(a.ang)
				for k in 4:
					jogo._faiscas(c.pos + rumo * (50.0 + k * 38.0), 3)
		BATE:
			_esmagar(c, a, 13.0)
			a.ataque -= dt
			if a.ataque <= 0.0:
				a.modo = PRESO
				a.tonto = 1.3
		PRESO:
			a.tonto -= dt
			if a.tonto <= 0.0:
				a.modo = SOLTO
		GIRA_MIRA:
			a.carga -= dt
			if a.carga <= 0.0:
				a.modo = GIRA
				jogo._som("swing")
		GIRA:
			var falta := angle_difference(a.ang, a.ang_pernas)
			a.ang += clampf(falta, -1.75 * dt, 1.75 * dt)
			if absf(falta) < 0.03:
				a.modo = PRESO
				a.tonto = 0.8
			else:
				_esmagar(c, a, 9.0)


func _esmagar(c, a, folga: float) -> void:
	var pontos := curva(c, a)
	for j in jogo.jogadores:
		if j.vivo and _dist2_curva(pontos, j.pos) < pow(folga + j.r, 2.0):
			jogo._matar_jogador(j, Vector2.from_angle(a.ang + PI / 2), "golpe", "marreta")


## Sem braço nenhum: investe em linha reta e fica tonto quando bate na mureta.
func _nu(c, presa, d: Vector2, dt: float) -> void:
	if c.tonto > 0.0:
		c.tonto -= dt
		return
	if c.investida > 0.0:
		c.investida -= dt
		var ant: Vector2 = c.pos
		c.pos = jogo._mover(c.pos, c.dir_inv * 310.0 * dt, c.r)
		if randf() < 0.5:
			jogo._borrao(c.pos, randf_range(4.0, 8.0), true)
		for j in jogo.jogadores:
			if j.vivo and j.pos.distance_to(c.pos) < c.r + j.r + 3.0:
				jogo._matar_jogador(j, c.dir_inv, "golpe", "")
		if c.pos.distance_to(ant) < 155.0 * dt or c.investida <= 0.0:
			c.investida = 0.0
			c.tonto = 1.7
			c.cd_inv = 0.7
			jogo.tremor = 7.0
			jogo._som("slam")
			jogo._texto(c.pos + Vector2(0, -34), "SPLOSH!", Color("f096ff"), 1.0, 33)
			for k in 8:
				_gota(c.pos, k * TAU / 8.0 + 0.2, 120.0)
		return
	if c.carga > 0.0 and _prepara == "":
		c.carga -= dt
		if c.carga > 0.2:
			jogo._virar(c, d.angle(), 5.0, dt)
		if c.carga <= 0.0:
			c.investida = 1.1
			c.dir_inv = Vector2.from_angle(c.ang)
		return
	jogo._virar(c, d.angle(), 5.0, dt)
	if _preparando(c, presa, d, dt):
		return
	c.cd_inv -= dt
	if c.cd_inv <= 0.0 and presa.vivo:
		_acao += 1
		if _acao % 3 == 0:
			c.cd_inv = 0.6
			_armar(c, "leque")
		else:
			c.carga = 0.65
			jogo._som("alerta", -4.0)


# ---------------------------------------------------------------- ataques do corpo

func _armar(c, qual: String) -> void:
	_prepara = qual
	c.carga = {"leque": 0.45, "taxa": 0.3, "jato": 0.75}[qual]
	if qual == "jato":
		jogo._texto(c.pos + Vector2(0, -36), "GLUB GLUB", Color("f096ff"), 0.7, 23)


## Conta o tempo do ataque armado e solta no fim; true enquanto o corpo está ocupado com ele.
func _preparando(c, presa, d: Vector2, dt: float) -> bool:
	if _prepara == "":
		return false
	c.carga -= dt
	if c.carga > 0.0:
		return true
	var qual := _prepara
	_prepara = ""
	c.carga = 0.0
	match qual:
		"leque":
			jogo._som("splat", -4.0)
			for k in range(-2, 3):
				_gota(c.pos + d.normalized() * 24.0, d.angle() + k * 0.26, 165.0)
		"taxa":
			for k in 3:
				var onde: Vector2 = presa.pos + presa.vel * 0.35 * k + Vector2.from_angle(randf() * TAU) * 18.0 * k
				if not jogo._eh_solido_em(onde):
					nova_taxa(onde)
					jogo._som("clique")
					jogo._fx(["taxa", onde])
		"jato":
			_jato(c, d.angle())
	return true


func _gota(p: Vector2, ang: float, vel: float) -> void:
	var v := Vector2.from_angle(ang) * vel
	nova_gota(p, v)
	jogo._fx(["gota", p, v])


func nova_gota(p: Vector2, v: Vector2) -> void:
	gotas.append({"pos": p, "vel": v, "vida": 2.6})


func nova_taxa(p: Vector2) -> void:
	taxas.append({"pos": p, "t": 0.95})


## Jato de tinta: não machuca, mas suja a tela de quem estiver na frente.
func _jato(c, ang: float) -> void:
	jogo._som("splat")
	respingar_jato(c.pos, ang)
	jogo._fx(["jato", c.pos, ang])
	for k in jogo.jogadores.size():
		var j = jogo.jogadores[k]
		var d: Vector2 = j.pos - c.pos
		if j.vivo and d.length() < 250.0 and absf(angle_difference(ang, d.angle())) < 0.42 \
				and jogo.visao(c.pos, j.pos):
			if k == jogo.eu:
				tinta = TINTA_DURA
			jogo._fx(["cega", k])
			jogo._texto(j.pos + Vector2(0, -16), "ECA!", Color("f096ff"), 0.8, 28)


func respingar_jato(p: Vector2, ang: float) -> void:
	for i in 70:
		var pa = jogo.nova_particula()
		pa.pos = p + Vector2.from_angle(ang) * 22.0
		pa.vel = Vector2.from_angle(ang + randf_range(-0.4, 0.4)) * randf_range(200, 1700)
		pa.cor = [ROXO, Color("3a0048"), Color("680880")].pick_random()
		pa.vida = randf_range(0.2, 0.5)
		pa.tam = randf_range(1.5, 4.0)
		pa.gruda = true
		jogo.parts.append(pa)


func _gotas(dt: float, cosmetico := false) -> void:
	var resto: Array = []
	for g in gotas:
		var ant: Vector2 = g["pos"]
		g["vida"] -= dt
		g["pos"] += g["vel"] * dt
		var p: Vector2 = g["pos"]
		var fim: bool = g["vida"] <= 0.0 or jogo.opaco_em(p)
		if not fim and not cosmetico:
			for j in jogo.jogadores:
				if j.vivo and j.pos.distance_squared_to(p) < pow(j.r + 4.0, 2.0):
					jogo._matar_jogador(j, g["vel"].normalized(), "golpe", "")
					fim = true
					break
		if fim:
			jogo.manchas.borrao(ant, randf_range(4.0, 7.0), ROXO.darkened(0.55), ESCURO)
		else:
			resto.append(g)
	gotas = resto


func _taxas(dt: float, cosmetico := false) -> void:
	var resto: Array = []
	for x in taxas:
		x["t"] -= dt
		if x["t"] > 0.0:
			resto.append(x)
			continue
		jogo.tremor = maxf(jogo.tremor, 3.0)
		if cosmetico:
			continue
		jogo._som("slam", -6.0)
		jogo._faiscas(x["pos"], 14)
		for j in jogo.jogadores:
			if j.vivo and j.pos.distance_to(x["pos"]) < 22.0 + j.r:
				jogo._matar_jogador(j, (j.pos - x["pos"]).normalized(), "golpe", "marreta")
	taxas = resto


# ---------------------------------------------------------------- dano

func ferir(a, dano: int, dir: Vector2, onde: Vector2, letal := false) -> void:
	if a.morto:
		return
	if a.derrotado:
		if letal:
			jogo._matar(a, dir, "bala", "pistola")
		return
	if not exposto(a):
		if a.tipo == "polvo" and _aviso <= 0.0 and int(a.modo) == BRACOS:
			_aviso = 1.6
			jogo._texto(a.pos + Vector2(0, -36), "CORTA OS BRAÇOS!", Color("4df3ff"), 1.2, 23)
		return
	a.swing = 0.12
	jogo._sangue(onde, dir, 5, true)
	if a.tipo == "braco":
		a.hp -= dano * (2 if a.tonto > 0.0 else 1)
		if a.hp <= 0:
			_cortar(a)
		return
	if int(a.modo) == NU:
		if letal:
			jogo._matar(a, dir, "bala", "pistola")
			jogo.lento = 0.3
			jogo._texto(a.pos + Vector2(0, -22), "UMA BALA SÓ!", Color("ffd23f"), 1.6, 42)
			return
		a.hp -= dano * (2 if a.tonto > 0.0 else 1)
		if a.hp <= 0:
			a.derrotado = true
			a.investida = 0.0
			a.carga = 0.0
			a.tonto = 0.0
			_prepara = ""
			jogo._texto(a.pos + Vector2(0, -30), "TÁ TONTO! [ESPAÇO]", Color("ffd23f"), 3.0, 23)
			jogo._som("slam")
		return
	if int(a.modo) == DISCURSO:
		_comecar(a)
	var antes: int = a.hp
	a.hp -= dano
	if a.hp <= 0:
		a.modo = RASGA
		a.carga = 2.4
		marco = true
		_prepara = ""
		_fala("QUER VER O CANDIDATO DE BRAÇOS ABERTOS?", 2.4)
		rasgar_roupa(a.pos)
		jogo._fx(["roupa", a.pos])
		jogo._som("slam")
	elif antes > 12 and a.hp <= 12:
		_fala("MEU TERNO!", 1.4)
		jogo._som("golpe")
	elif antes > 6 and a.hp <= 6:
		_fala("TÁ RASGANDO!", 1.4)
		jogo._som("golpe")


func _brotar(c) -> void:
	c.modo = BRACOS
	c.carga = 0.0
	c.pos = CENTRO
	_t_acao = 1.4
	jogo.tremor = 8.0
	jogo._som("slam")
	for k in 8:
		var a = jogo.novo_ator()
		a.tipo = "braco"
		a.indice = k
		a.ang = k * TAU / 8.0
		a.hp = HP_BRACO
		a.r = 9.0
		a.estado = "alerta"
		a.pos = c.pos
		jogo.inimigos.append(a)


func _cortar(a) -> void:
	var c = corpo()
	var pontos := curva(c, a)
	a.morto = true
	a.assado = true
	soltar_pedaco(pontos)
	jogo._fx(["pedaco", pontos])
	jogo._som("splat")
	jogo._som("golpe")
	jogo.tremor = maxf(jogo.tremor, 5.0)
	jogo.congela = maxf(jogo.congela, 0.065)
	for k in [3, 6, 10]:
		jogo._sangue(pontos[k], Vector2.from_angle(randf() * TAU), 14, true)
	jogo._poca(pontos[4], 16.0, true)
	jogo._pontuar(500, pontos[8], true, "BRAÇO")
	var restam := bracos().size()
	_fala(FALAS_CORTE[7 - restam], 1.6)
	if restam % 2 == 1:
		jogo.soltar_item(["pistola", "mp5k", "doze", "katana"].pick_random(), pontos[9])
	elif restam > 0:
		_reforco(c)


## Seguranças entram pela ala mais longe do jogador.
func _reforco(c) -> void:
	var vivos: Array = jogo.inimigos.filter(func(x): return x.tipo == "capanga" and not x.morto)
	if vivos.size() >= 3:
		return
	var longe := Vector2.ZERO
	var md := -1.0
	for ponta in ALAS:
		var p: Vector2 = (ponta + Vector2.ONE * 0.5) * 16.0
		var d: float = p.distance_to(jogo._jog_perto(p).pos)
		if d > md:
			md = d
			longe = p
	for k in 2:
		var a = jogo._criar_inimigo(["p", "m", "s"].pick_random(), jogo._lugar_perto(longe) if k == 1 else longe)
		a.estado = "investigar"
		a.ultimo = jogo._jog_perto(longe).pos
	jogo._texto(c.pos + Vector2(0, -60), "SEGURANÇA!", Color("ff5a3c"), 1.2, 23)


## O corpo morreu: os braços que sobraram vão junto e ele estoura em tinta.
func morreu(c) -> void:
	for a in bracos():
		a.morto = true
		a.assado = true
	estourar(c.pos)
	jogo._fx(["estouro", c.pos])


func estourar(p: Vector2) -> void:
	gotas.clear()
	taxas.clear()
	tinta = 0.0
	jogo.tremor = 10.0
	for k in 10:
		var dir := Vector2.from_angle(k * TAU / 10.0)
		jogo.manchas.respingo(p, dir, 16, 90.0, true)
		if k % 2 == 0:
			respingar_jato(p - dir * 20.0, dir.angle())
	for k in 5:
		jogo.manchas.poca(p + Vector2.from_angle(k * TAU / 5.0) * 16.0, randf_range(15.0, 26.0), true)
	_jogar_trapo("5/faixa", p)


func rasgar_roupa(p: Vector2) -> void:
	for nome in TRAPOS:
		_jogar_trapo("5/" + nome, p)


func _jogar_trapo(nome: String, p: Vector2) -> void:
	trapos.append({"tex": textura(nome), "pos": p, "vel": Vector2.from_angle(randf() * TAU) * randf_range(120, 260),
		"ang": randf() * TAU, "giro": randf_range(-9.0, 9.0)})


func soltar_pedaco(pontos: PackedVector2Array) -> void:
	# pula para longe do toco, para não parecer inteiro
	var pulo := (pontos[5] - pontos[2]).normalized() * 16.0
	var pts := pontos.slice(4)
	for i in pts.size():
		pts[i] += pulo
	trapos.append({"pontos": pts, "t": 0.0})


# ---------------------------------------------------------------- animação (as duas máquinas)

func animar(dt: float) -> void:
	tinta = maxf(0.0, tinta - dt)
	legenda_t -= dt
	var c = corpo()
	for a in jogo.inimigos:
		if a.tipo == "braco" and not a.morto:
			var m := int(a.modo)
			var veloz := 30.0 if m == BATE else 8.0
			var quer_e := 1.0 if m in [BATE, PRESO, GIRA] else (0.75 if m == GIRA_MIRA else 0.0)
			_estica[a.indice] = lerpf(_estica[a.indice], quer_e, minf(1.0, dt * veloz))
			_recua[a.indice] = lerpf(_recua[a.indice], 1.0 if m == MIRA else 0.0, minf(1.0, dt * veloz))
			var pontos := curva(c, a)
			var caixa := Rect2(pontos[0], Vector2.ZERO)
			for q in pontos:
				caixa = caixa.expand(q)
			_curvas[a.indice] = pontos
			_caixas[a.indice] = caixa.grow(16.0)
	for x in trapos:
		if x.has("pontos"):
			x["t"] += dt
			if x["t"] < 2.5:
				var pts: PackedVector2Array = x["pontos"]
				var forca: float = (2.5 - x["t"]) * 14.0 * dt
				for i in pts.size():
					pts[i] += Vector2.from_angle(x["t"] * 17.0 + i * 0.9) * forca * i / pts.size()
				x["pontos"] = pts
		elif x["vel"].length_squared() > 4.0:
			x["pos"] += x["vel"] * dt
			x["ang"] += x["giro"] * dt
			x["vel"] *= exp(-dt * 4.0)
			x["giro"] *= exp(-dt * 4.0)


## No convidado: tinta e carimbos andam sozinhos entre um retrato e outro.
func animar_convidado(dt: float) -> void:
	_gotas(dt, true)
	_taxas(dt, true)


## Linha do meio do braço, da raiz à ponta.
func curva(c, a) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.resize(GOMOS)
	var k: int = a.indice
	var e := _estica[k]
	var r := _recua[k]
	var lado := 1.0 if k % 2 == 0 else -1.0
	var gomo: float = COMPRIMENTO * a.passo * (1.0 - 0.3 * r) / (GOMOS - 1)
	var p: Vector2 = c.pos + Vector2.from_angle(a.ang) * 20.0
	for i in GOMOS:
		pts[i] = p
		var s := float(i) / (GOMOS - 1)
		var onda: float = (1.0 - e) * (0.75 * sin(jogo.tempo * 2.2 + k * 1.7 - s * 4.4) * s + 1.9 * lado * s * s * s)
		onda += r * 2.0 * lado * s * s + e * 0.12 * sin(jogo.tempo * 9.0 - s * 8.0) * s
		p += Vector2.from_angle(a.ang + onda) * gomo
	return pts


func _dist2_curva(pts: PackedVector2Array, p: Vector2) -> float:
	var melhor := INF
	for i in pts.size() - 1:
		melhor = minf(melhor, Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1]).distance_squared_to(p))
	return melhor


## Ponto do ator mais perto de "p", contando o braço inteiro.
func ponto_perto(a, p: Vector2) -> Vector2:
	if a.tipo != "braco" or not _caixas[a.indice].has_point(p):
		return a.pos
	var pts: PackedVector2Array = _curvas[a.indice]
	var melhor: Vector2 = pts[0]
	for i in GOMOS - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])
		if q.distance_squared_to(p) < melhor.distance_squared_to(p):
			melhor = q
	return melhor


# ---------------------------------------------------------------- desenho (no nó do jogo, embaixo de quem está em pé)

func desenhar() -> void:
	for x in trapos:
		if x.has("pontos"):
			# murcha, escurece e some; a poça fica
			var vai := clampf((x["t"] - 1.2) / 2.8, 0.0, 1.0)
			if vai < 1.0:
				_desenhar_fita(x["pontos"], 0.26, 1.0, Color(0.6, 0.5, 0.65, 1.0 - vai * vai), Vector2.ZERO, 0.85 - 0.4 * vai)
		else:
			jogo.draw_set_transform(x["pos"], x["ang"])
			jogo.draw_texture(x["tex"], -x["tex"].get_size() / 2.0)
	var carimbo := textura("5/imposto")
	for x in taxas:
		var t: float = 1.0 - x["t"] / 0.95
		jogo.draw_set_transform(x["pos"], 0.0)
		jogo.draw_circle(Vector2.ZERO, 24.0, Color(1.0, 0.1, 0.15, 0.12 + 0.3 * t))
		jogo.draw_arc(Vector2.ZERO, 24.0, 0, TAU, 28, Color("ff3c3c"), 1.5)
		jogo.draw_arc(Vector2.ZERO, 24.0 * t, 0, TAU, 28, Color("ffd23f"), 1.0)
		jogo.draw_set_transform(x["pos"], -0.2, Vector2.ONE * (1.9 - 0.4 * t))
		jogo.draw_texture(carimbo, -carimbo.get_size() / 2.0)
	var c = corpo()
	if c != null and not c.morto:
		_desenhar_avisos(c)
		for sombra in [true, false]:
			for a in jogo.inimigos:
				if a.tipo == "braco":
					_desenhar_braco(c, a, sombra)
		_desenhar_corpo(c)
	var tex := textura("5/projetil")
	for g in gotas:
		jogo.draw_set_transform(g["pos"] + jogo.SOMBRA, g["vel"].angle())
		jogo.draw_texture(tex, -tex.get_size() / 2.0, Color(0, 0, 0, 0.4))
		jogo.draw_set_transform(g["pos"], g["vel"].angle())
		jogo.draw_texture(tex, -tex.get_size() / 2.0)
	jogo.draw_set_transform_matrix(Transform2D.IDENTITY)


## Onde o próximo golpe vai cair, pintado no chão.
func _desenhar_avisos(c) -> void:
	var fundo := Color(1.0, 0.1, 0.2, 0.2)
	var linha := Color("ff3c5c")
	for a in jogo.inimigos:
		if a.tipo != "braco" or a.morto:
			continue
		if int(a.modo) == MIRA:
			var t: float = 1.0 - clampf(a.carga / 0.7, 0.0, 1.0)
			jogo.draw_set_transform(c.pos, a.ang)
			jogo.draw_rect(Rect2(24, -14, COMPRIMENTO, 28), fundo)
			jogo.draw_rect(Rect2(24, -14, COMPRIMENTO * t, 28), fundo)
			jogo.draw_rect(Rect2(24, -14, COMPRIMENTO, 28), linha, false, 1.0)
		elif int(a.modo) in [GIRA_MIRA, GIRA]:
			var arco := angle_difference(a.ang, a.ang_pernas)
			if absf(arco) < 0.05:
				continue
			var leque := PackedVector2Array([c.pos])
			for k in 17:
				leque.append(c.pos + Vector2.from_angle(a.ang + arco * k / 16.0) * (COMPRIMENTO + 20.0))
			jogo.draw_set_transform_matrix(Transform2D.IDENTITY)
			jogo.draw_colored_polygon(leque, fundo)
			leque.append(c.pos)
			jogo.draw_polyline(leque, linha, 1.0)
	if int(c.modo) == NU and c.carga > 0.0:
		jogo.draw_set_transform(c.pos, c.ang)
		jogo.draw_rect(Rect2(0, -17, 260, 34), fundo)
		jogo.draw_rect(Rect2(0, -17, 260, 34), linha, false, 1.0)


func _desenhar_braco(c, a, sombra: bool) -> void:
	var pts := curva(c, a)
	var preto := Color(0, 0, 0, 0.36)
	if a.morto:
		_desenhar_fita(pts.slice(0, 4), 0.0, 0.19, preto if sombra else Color.WHITE,
			jogo.SOMBRA if sombra else Vector2.ZERO)
		return
	if sombra:
		# encolhido para bater, o braço sobe: a sombra se afasta
		_desenhar_fita(pts, 0.0, 1.0, preto, jogo.SOMBRA * (1.6 + _recua[a.indice] * 4.0 - _estica[a.indice]))
		return
	var cor := Color.WHITE
	if a.swing > 0.0:
		cor = Color(1.0, 0.55, 0.55)
	elif int(a.modo) == PRESO:
		cor = Color.WHITE.lerp(Color(1.0, 0.85, 0.5), 0.5 + 0.5 * sin(jogo.tempo * 18.0))
	_desenhar_fita(pts, 0.0, 1.0, cor)


## Dobra a arte reta do tentáculo ao longo dos pontos; s0 e s1 dizem que trecho dela usar.
func _desenhar_fita(pts: PackedVector2Array, s0: float, s1: float, cor: Color, desvio := Vector2.ZERO, grossura := 1.0) -> void:
	var fita := textura("5/tentaculo")
	var n := pts.size()
	var v := PackedVector2Array()
	var uv := PackedVector2Array()
	var cores := PackedColorArray()
	var idx := PackedInt32Array()
	var meia := fita.get_height() / 2.0 * grossura
	for i in n:
		var tang := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var lado := Vector2(-tang.y, tang.x) * meia
		var s := lerpf(s0, s1, float(i) / (n - 1))
		v.append(pts[i] - lado + desvio)
		v.append(pts[i] + lado + desvio)
		uv.append(Vector2(s, 0.0))
		uv.append(Vector2(s, 1.0))
		cores.append(cor)
		cores.append(cor)
		if i > 0:
			var b := i * 2
			idx.append_array([b - 2, b - 1, b, b - 1, b + 1, b])
	jogo.draw_set_transform_matrix(Transform2D.IDENTITY)
	RenderingServer.canvas_item_add_triangle_array(jogo.get_canvas_item(), idx, v, cores, uv,
		PackedInt32Array(), PackedFloat32Array(), fita.get_rid())


func _desenhar_corpo(c) -> void:
	var nome := "5/polvo-corpo"
	match int(c.modo):
		DISCURSO, COMICIO:
			nome = "5/polvo-inteiro" if c.hp > 12 else ("5/polvo-rasgado" if c.hp > 6 else "5/polvo-meio")
		RASGA:
			nome = "5/polvo-meio"
	var tex := textura(nome)
	var meio := -tex.get_size() / 2.0
	var pulso: float = 1.0 + 0.025 * sin(jogo.tempo * 4.0)
	if int(c.modo) == RASGA:
		pulso += 0.07 * sin(jogo.tempo * 40.0)
	elif c.carga > 0.0:
		pulso += 0.12
	var ang: float = c.ang - PI / 2
	var zonzo: bool = c.tonto > 0.0 or c.derrotado
	if zonzo:
		ang += sin(jogo.tempo * 9.0) * 0.18
	jogo.draw_set_transform(c.pos + jogo.SOMBRA * 2.0, ang, Vector2.ONE * pulso)
	jogo.draw_texture(tex, meio, Color(0, 0, 0, 0.42))
	jogo.draw_set_transform(c.pos, ang, Vector2.ONE * pulso)
	jogo.draw_texture(tex, meio, Color(1.0, 0.55, 0.55) if c.swing > 0.0 else Color.WHITE)
	jogo.draw_set_transform_matrix(Transform2D.IDENTITY)
	if zonzo:
		for k in 4:
			var q: Vector2 = c.pos + Vector2.from_angle(jogo.tempo * 5.0 + k * TAU / 4.0) * 34.0
			jogo.draw_rect(Rect2(q - Vector2.ONE * 2.0, Vector2.ONE * 4.0), Color("ffd23f"))
