extends RefCounted
## Quem não é capanga no prédio. Clientes entram em pânico no primeiro tiro, caem e reclamam; jogadores
## de LoL só percebem o mundo se o telão quebrar; executivos oferecem cargo; RIAN caça desde o começo.

const CIVIS := ["cliente", "lol", "executivo"]
const FALAS_CLIENTE := ["VOU ABRIR UM TICKET", "EU SOU MOD EM 14 SERVIDORES",
	"ISSO É CONTRA AS DIRETRIZES DA COMUNIDADE", "PERDI MEU NITRO DE 3 ANOS", "CLIQUEI NO LINK DO STEAM GRÁTIS",
	"ALGUÉM CHAMA UM ADM", "TIREI PRINT DISSO"]
const FALAS_LOL := ["EU TAVA NA RANQUEADA!", "PERDI PDL!", "VOU TE REPORTAR!", "JG DIFF!", "ERA MINHA PROMO!",
	"QUEM DESLIGOU?", "15 MIN DE FILA!", "FF NÃO!"]
const FALAS_EXEC := ["QUER SER ADM?", "TOMA UM NITRO", "TE DOU UM CARGO AZUL", "QUANTO VOCÊ QUER?", "ACEITA BOOST?"]
const FALAS_EXEC_CAI := ["MEU BÔNUS!", "LIGA PRO MEU ADVOGADO", "VOCÊ TÁ DEMITIDO"]
const OUVE := 400.0

var jogo
var telao_quebrado := false
var _t_cheiro := 0.0
var _fila_falas: Array = []
var _quem_fala: Array = []   # caídos esperando a vez de reclamar
var _t_fala := 0.0


func _init(j) -> void:
	jogo = j


func preparar() -> void:
	telao_quebrado = false
	_t_cheiro = 2.0
	_fila_falas.clear()
	_quem_fala.clear()


## [tipo, variante, centro em ladrilhos, graus]
func criar(def: Array) -> void:
	var a = jogo.novo_ator()
	a.tipo = def[0]
	a.indice = def[1]
	a.pos = def[2] * 16.0
	a.ang = deg_to_rad(def[3])
	a.ang_pernas = a.ang
	a.giro_t = randf_range(1.0, 3.0)
	if a.tipo == "rian":
		a.r = 9.0
		a.hp = 2
		a.estado = "alerta"
	jogo.inimigos.append(a)


## Conta para limpar o andar?
func conta(a) -> bool:
	return a.tipo not in CIVIS or (a.tipo == "lol" and a.modo > 0.0)


## Cliente e executivo não morrem: caem no chão e falam.
func intocavel(a) -> bool:
	return a.tipo in ["cliente", "executivo"]


# ---------------------------------------------------------------- simulação

func passo(a, dt: float) -> void:
	match a.tipo:
		"cliente":
			_cliente(a, dt)
		"executivo":
			_executivo(a, dt)
		"rian":
			_rian(a, dt)
		"lol":
			if a.modo > 0.0:
				# a tela apagou: sabem quem foi e não desistem
				if not a.morto and a.caido <= 0.0:
					a.estado = "alerta"
					a.ultimo = jogo._alvo_de(a).pos
				jogo._ia(a, dt)
			elif a.morto:
				jogo._deslizar_corpo(a, dt)


func barulho(onde: Vector2) -> void:
	for a in jogo.inimigos:
		if a.tipo == "cliente" and a.modo < 1.0 and a.pos.distance_squared_to(onde) < OUVE * OUVE:
			a.modo = 1.0
			a.giro_t = randf_range(0.3, 1.5)
			a.ang = (a.pos - onde).angle() + randf_range(-1.4, 1.4)
			a.ang_pernas = a.ang


func cair(a, dir: Vector2) -> void:
	if a.modo > 1.0:
		return
	a.modo = 2.0
	a.caido = 99999.0
	a.t_chao = 0.0
	a.vel = dir * 110.0
	a.ang = dir.angle() + PI
	jogo._som("soco", -8.0)
	if a.tipo == "cliente":
		_quem_fala.append(a)
	else:
		jogo._texto(a.pos + Vector2(0, -14), FALAS_EXEC_CAI.pick_random(), Color("4df3ff"), 2.6, 14)


## Um cliente reclama de cada vez, senão ninguém lê nada.
func conversar(dt: float) -> void:
	_t_fala -= dt
	if _t_fala > 0.0 or _quem_fala.is_empty():
		return
	_t_fala = 0.75
	if _fila_falas.is_empty():
		_fila_falas = FALAS_CLIENTE.duplicate()
		_fila_falas.shuffle()
	var a = _quem_fala.pop_front()
	jogo._texto(a.pos + Vector2(0, -14), _fila_falas.pop_back(), Color("4df3ff"), 2.4, 14)


func _caido(a, dt: float) -> void:
	a.vel *= exp(-dt * 6.0)
	a.pos = jogo._mover(a.pos, a.vel * dt, 4.0)


func _cliente(a, dt: float) -> void:
	if a.modo > 1.0:
		_caido(a, dt)
		return
	a.giro_t -= dt
	if a.modo < 1.0:
		if a.giro_t <= 0.0:
			a.giro_t = randf_range(1.5, 4.0)
			a.ang += randf_range(-0.5, 0.5)
		return
	a.vel = Vector2.from_angle(a.ang) * 120.0
	var ant: Vector2 = a.pos
	a.pos = jogo._mover(a.pos, a.vel * dt, a.r)
	a.passo += a.pos.distance_to(ant)
	if a.giro_t <= 0.0 or a.pos.distance_to(ant) < 30.0 * dt:
		cair(a, Vector2.from_angle(a.ang))


func _executivo(a, dt: float) -> void:
	if a.modo > 1.0:
		_caido(a, dt)
		return
	var j = jogo._jog_perto(a.pos)
	var d: Vector2 = j.pos - a.pos
	if not j.vivo or d.length() > 110.0 or not jogo.visao(a.pos, j.pos):
		return
	jogo._virar(a, d.angle(), 4.0, dt)
	a.giro_t -= dt
	if a.giro_t > 0.0:
		return
	a.giro_t = randf_range(3.0, 6.0)
	jogo._texto(a.pos + Vector2(0, -18), FALAS_EXEC.pick_random(), Color("8dff7a"), 1.4, 19)
	for k in 7:
		var pa = jogo.nova_particula()
		pa.pos = a.pos
		pa.vel = d.normalized().rotated(randf_range(-0.6, 0.6)) * randf_range(150, 420)
		pa.cor = Color("5fd85a") if k % 2 else Color("2f9a48")
		pa.vida = randf_range(0.3, 0.6)
		pa.tam = 3.0
		pa.gruda = true
		jogo.parts.append(pa)


## Lento, sente onde você está, derruba porta. O primeiro acerto leva o colete.
func _rian(a, dt: float) -> void:
	a.swing = maxf(0.0, a.swing - dt)
	if a.morto:
		jogo._deslizar_corpo(a, dt)
		return
	a.cd -= dt
	a.cd_inv -= dt
	var j = jogo._jog_perto(a.pos)
	if not j.vivo:
		a.vel = Vector2.ZERO
		return
	var d: Vector2 = j.pos - a.pos
	_t_cheiro -= dt
	if _t_cheiro <= 0.0 and d.length() < 300.0:
		_t_cheiro = 7.0
		jogo._texto(j.pos + Vector2(0, -18), "QUE CHEIRO É ESSE", Color("b6e63a"), 1.6, 19)
	if a.ataque > 0.0:
		a.vel = Vector2.ZERO
		a.ataque -= dt
		if a.ataque <= 0.0:
			a.swing = 0.25
			a.swing_dur = 0.25
			a.cd = 0.8
			jogo.tremor = maxf(jogo.tremor, 5.0)
			jogo._som("slam", -2.0)
			for x in jogo.jogadores:
				var dx: Vector2 = x.pos - a.pos
				if x.vivo and dx.length() < 40.0 and absf(angle_difference(a.ang, dx.angle())) < 1.2 \
						and jogo.visao(a.pos, x.pos):
					jogo._matar_jogador(x, dx.normalized(), "golpe", "marreta")
		return
	if d.length() < 32.0 and a.cd <= 0.0 and jogo.visao(a.pos, j.pos):
		a.ataque = 0.42
		a.ataque_dur = 0.42
		a.ang = d.angle()
		return
	jogo._andar_ate(a, j.pos, 54.0 if a.hp > 1 else 74.0, dt)
	var ant: Vector2 = a.pos
	a.pos = jogo._mover(a.pos, a.vel * dt, 7.0)
	a.passo += a.pos.distance_to(ant)
	jogo._virar(a, a.vel.angle() if a.vel.length_squared() > 4.0 else d.angle(), 5.0, dt)
	for k in jogo.portas.size():
		var pt = jogo.portas[k]
		if Geometry2D.get_closest_point_to_segment(a.pos, pt.piv, pt.fim).distance_to(a.pos) < 14.0:
			jogo.arrombar(k)
			jogo._texto(a.pos + Vector2(0, -26), "CRASH!", Color("ff5a3c"), 0.8, 33)
			break


func ferir_rian(a, dir: Vector2, causa: String, arma: String) -> void:
	if a.cd_inv > 0.0:
		return
	a.hp -= 1
	if a.hp <= 0:
		jogo._matar(a, dir, causa, arma)
		return
	a.cd_inv = 0.35
	a.ataque = 0.0
	jogo._som("golpe")
	jogo._faiscas(a.pos, 14)
	jogo._texto(a.pos + Vector2(0, -26), "MEU COLETE!", Color("ffd23f"), 1.2, 28)
	var onde: Vector2 = a.pos + dir * 16.0
	cair_colete(onde)
	jogo._fx(["colete", onde])


func cair_colete(p: Vector2) -> void:
	jogo.polvo.trapos.append({"tex": jogo.polvo.textura("3/colete"), "pos": p, "vel": Vector2.ZERO,
		"ang": randf() * TAU, "giro": 0.0})


## O telão apagou: todo mundo levanta da mesa.
func quebrar_telao() -> void:
	if telao_quebrado:
		return
	telao_quebrado = true
	jogo._fx(["telao"])
	jogo._som("vidro")
	jogo._som("slam")
	jogo.tremor = 7.0
	jogo._faiscas(jogo.telao.get_center(), 40)
	var n := 0
	for a in jogo.inimigos:
		if a.tipo == "lol" and not a.morto:
			a.modo = 1.0
			a.estado = "alerta"
			a.ultimo = jogo._jog_perto(a.pos).pos
			a.cd = 0.6 + n * 0.1
			jogo._texto(a.pos + Vector2(0, -14), FALAS_LOL[n % FALAS_LOL.size()], Color("ff5a3c"), 1.8, 14)
			n += 1


# ---------------------------------------------------------------- animação e desenho

func animar(dt: float) -> void:
	for a in jogo.inimigos:
		if a.tipo == "rian" and not a.morto and randf() < dt * 9.0:
			var pa = jogo.nova_particula()
			pa.pos = a.pos + Vector2.from_angle(randf() * TAU) * randf_range(8, 26)
			pa.vel = Vector2(randf_range(-8, 8), -60)
			pa.cor = Color(0.62, 0.85, 0.2, 0.8)
			pa.vida = 0.8
			pa.tam = 2.0
			jogo.parts.append(pa)


func desenhar_chao() -> void:
	if telao_quebrado:
		jogo.draw_rect(jogo.telao, Color(0.02, 0.01, 0.06, 0.82))
		var tex: Texture2D = jogo.polvo.textura("2/derrota")
		jogo.draw_texture(tex, jogo.telao.get_center() - tex.get_size() / 2.0)


## Quem tem arte própria de pé (sentado no PC, executivo, RIAN). Devolve false se usa as animações comuns.
func desenhar(a, sombra: bool) -> bool:
	var tex: Texture2D
	var ang: float = a.ang
	var pos: Vector2 = a.pos
	if a.tipo == "lol" and a.modo < 1.0:
		tex = jogo.polvo.textura("2/jogador-%d" % (a.indice + 1))
		ang += PI / 2
	elif a.tipo == "executivo":
		tex = jogo.polvo.textura("4/suborno" if a.indice == 1 else "4/diretor")
		ang -= PI / 2
	elif a.tipo == "rian":
		tex = jogo.polvo.textura("3/rian")
		ang += sin(a.passo * 0.16) * 0.1 - PI / 2
		if a.ataque > 0.0:
			pos -= Vector2.from_angle(a.ang) * 5.0 * (1.0 - a.ataque / a.ataque_dur)
		elif a.swing > 0.0:
			pos += Vector2.from_angle(a.ang) * 11.0 * a.swing / a.swing_dur
	else:
		return false
	if sombra:
		pos += jogo.SOMBRA
	elif a.tipo == "rian":
		jogo._sprite("rian/pernas", int(a.passo / 54.0 * 16.0), pos, a.ang_pernas)
	jogo.draw_set_transform(pos, ang)
	jogo.draw_texture(tex, -tex.get_size() / 2.0, Color(0, 0, 0, 0.42) if sombra else Color.WHITE)
	return true
