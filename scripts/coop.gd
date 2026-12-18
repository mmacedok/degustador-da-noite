extends RefCounted
## Sincronia do coop online. O anfitrião simula tudo e manda um retrato 30 vezes por segundo, mais
## os efeitos (sons, sangue, textos, tiros) assim que acontecem. O convidado move o próprio
## personagem na hora (o anfitrião confere a posição) e só desenha o resto.

const Armas := preload("res://scripts/armas.gd")
const MORTES := ["tiro", "escopeta", "corte", "pancada"]
const TIPOS := ["jog", "capanga", "polvo", "braco", "rian", "cliente", "lol", "executivo"]
const EXECUCOES := ["soco", "arma", "tiro", "final"]
const PASSO_ATOR := 32
const PASSO_ITEM := 6
## O convidado volta para a posição do anfitrião quando se afasta mais que isso dela.
const CORRIGE := 32.0
const TECLAS := ["atira", "pegar", "executa", "reinicia"]

var jogo
var ids_arma: Array = Armas.LISTA.keys()
var pediu_reinicio := false
var _quadro := 0
# no anfitrião: última entrada do convidado e as teclas dele que já foram usadas
var _remota := {}
var _usadas := {"atira": 0, "pegar": 0, "executa": 0, "reinicia": 0}
# no convidado: teclas apertadas (contadores, para não perder um clique se um pacote se perder)
var _contas := {"atira": 0, "pegar": 0, "executa": 0, "reinicia": 0}
var _geracao_vista := -1
var _efeitos_pendentes: Array = []


func _init(j) -> void:
	jogo = j


func reiniciar_sessao() -> void:
	_remota = {}
	pediu_reinicio = false
	_geracao_vista = -1
	_efeitos_pendentes.clear()
	for k in TECLAS:
		_usadas[k] = 0
		_contas[k] = 0


## Jogadores viram -1, -2...; inimigos, o índice deles.
func ref_ator(a) -> int:
	var k: int = jogo.jogadores.find(a)
	return -1 - k if k >= 0 else jogo.inimigos.find(a)


func _ator_de(ref: int):
	var lista: Array = jogo.jogadores if ref < 0 else jogo.inimigos
	var k := -1 - ref if ref < 0 else ref
	return lista[k] if k < lista.size() else null


# ---------------------------------------------------------------- anfitrião

func enviar() -> void:
	if not jogo.rede.pronto():
		jogo.eventos.clear()
		return
	if not jogo.eventos.is_empty():
		jogo.rede.mandar_efeitos([jogo.geracao, jogo.eventos.duplicate()])
		jogo.eventos.clear()
	_quadro += 1
	if _quadro % 2 == 0:
		jogo.rede.mandar_retrato(retrato())


func receber_entrada(e: Dictionary) -> void:
	_remota = e


## Entrada do convidado para este quadro. Um clique conta uma vez só, e só quando o passo vai
## mesmo rodar o jogador (durante o congelamento do impacto ele fica guardado, como no solo).
func entradas_remotas() -> Array:
	if _remota.is_empty():
		return [{}]
	var r := _remota
	if int(r["n_reinicia"]) != _usadas["reinicia"]:
		_usadas["reinicia"] = int(r["n_reinicia"])
		pediu_reinicio = jogo.tela in ["jogo", "morto"]
	var e := {"mov": r["mov"], "mira": r["mira"], "atira": r["atira"], "pos": r["pos"], "vel": r["vel"],
		"olhar": false}
	var usa: bool = jogo.tela in ["jogo", "morto"] and jogo.congela <= 0.0
	for k in ["atira", "pegar", "executa"]:
		var n := int(r["n_" + k])
		e[k + "_ap" if k == "atira" else k] = usa and n != _usadas[k]
		if usa:
			_usadas[k] = n
	return [e]


func retrato() -> Dictionary:
	return {
		"g": jogo.geracao, "a": jogo.andar, "t": jogo.tela, "it": jogo.intro_t, "l": jogo.limpo,
		"lt": jogo.limpo_t, "pt": jogo.pontos_total, "pa": jogo.pontos_andar, "c": jogo.combo,
		"ct": jogo.combo_t, "cm": jogo.combo_max, "m": jogo.mortes_total, "tr": jogo.tremor,
		"rs": jogo.resgate_t, "v": jogo.veias, "esc": jogo.escolhidos, "r": jogo.resumo,
		"j": _atores(jogo.jogadores), "i": _atores(jogo.inimigos), "o": _itens(), "p": _portas(),
	}


func _atores(lista: Array) -> PackedFloat32Array:
	var f := PackedFloat32Array()
	f.resize(lista.size() * PASSO_ATOR)
	var k := 0
	for a in lista:
		var ex: Dictionary = a.execucao
		var v := [a.pos.x, a.pos.y, a.vel.x, a.vel.y, a.ang, a.ang_pernas, a.passo, a.swing, a.swing_dur,
			float(a.arremessando), a.ataque, a.ataque_dur, a.caido, float(a.derrotado), float(a.morto),
			float(a.vivo), a.t_chao, MORTES.find(a.morte), a.carga, a.tonto, ids_arma.find(a.arma.get("id", "")),
			a.arma.get("mun", 0), TIPOS.find(a.tipo), a.r, EXECUCOES.find(ex.get("tipo", "")), ex.get("t", 0.0),
			ex.get("fps", 0.0), ids_arma.find(ex.get("arma", "")), float(a.assado), a.hp, a.modo, a.indice]
		for x in v:
			f[k] = x
			k += 1
	return f


func _itens() -> PackedFloat32Array:
	var f := PackedFloat32Array()
	f.resize(jogo.itens.size() * PASSO_ITEM)
	var k := 0
	for it in jogo.itens:
		for x in [it.pos.x, it.pos.y, it.giro, ids_arma.find(it.arma["id"]), it.arma.get("mun", 0), float(it.voando)]:
			f[k] = x
			k += 1
	return f


func _portas() -> PackedFloat32Array:
	var f := PackedFloat32Array()
	for pt in jogo.portas:
		f.append(pt.a)
	return f


# ---------------------------------------------------------------- convidado

func aplicar_retrato(r: Dictionary) -> void:
	var g: int = r["g"]
	jogo.escolhidos = r["esc"]
	if g != _geracao_vista or jogo.andar != int(r["a"]) or jogo.jogadores.size() != jogo.escolhidos.size():
		_geracao_vista = g
		jogo.carregar_andar(int(r["a"]))
	jogo.tela = r["t"]
	jogo.intro_t = r["it"]
	jogo.limpo = r["l"]
	jogo.limpo_t = r["lt"]
	jogo.pontos_total = r["pt"]
	jogo.pontos_andar = r["pa"]
	jogo.combo = r["c"]
	jogo.combo_t = r["ct"]
	jogo.combo_max = r["cm"]
	jogo.mortes_total = r["m"]
	jogo.tremor = maxf(jogo.tremor, r["tr"])
	jogo.resgate_t = r["rs"]
	jogo.veias = r["v"]
	jogo.resumo = r["r"]
	_ler_atores(jogo.jogadores, r["j"])
	_ler_atores(jogo.inimigos, r["i"])
	_ler_itens(r["o"])
	var pa: PackedFloat32Array = r["p"]
	for k in mini(pa.size(), jogo.portas.size()):
		var pt = jogo.portas[k]
		pt.a = pa[k]
		pt.fim = pt.piv + Vector2.from_angle(pt.a) * pt.tam
	_aplicar_efeitos()


func _ler_atores(lista: Array, f: PackedFloat32Array) -> void:
	var n := f.size() / PASSO_ATOR
	while lista.size() < n:
		lista.append(jogo.novo_ator())
	lista.resize(n)
	for idx in n:
		var a = lista[idx]
		var b := idx * PASSO_ATOR
		var p := Vector2(f[b], f[b + 1])
		var vivo := f[b + 15] > 0.5
		var ex_tipo := int(f[b + 24])
		if a == jogo.jog:
			# o meu personagem: fico com a minha posição, a não ser que o anfitrião discorde demais
			if not vivo or not a.vivo or ex_tipo >= 0 or a.pos.distance_to(p) > CORRIGE:
				a.pos = p
				a.vel = Vector2(f[b + 2], f[b + 3])
			if not vivo or ex_tipo >= 0:
				a.ang = f[b + 4]
		else:
			if a.rede_pos == null or a.pos.distance_to(p) > 64.0:
				a.pos = p
			a.rede_pos = p
			a.vel = Vector2(f[b + 2], f[b + 3])
			a.ang = f[b + 4]
			a.ang_pernas = f[b + 5]
			a.passo = f[b + 6]
		a.swing = f[b + 7]
		a.swing_dur = f[b + 8]
		a.arremessando = f[b + 9] > 0.5
		a.ataque = f[b + 10]
		a.ataque_dur = f[b + 11]
		a.caido = f[b + 12]
		a.derrotado = f[b + 13] > 0.5
		a.morto = f[b + 14] > 0.5
		a.vivo = vivo
		a.t_chao = f[b + 16]
		a.morte = MORTES[clampi(int(f[b + 17]), 0, MORTES.size() - 1)]
		a.carga = f[b + 18]
		a.tonto = f[b + 19]
		var arma := int(f[b + 20])
		a.arma = {} if arma < 0 else {"id": ids_arma[arma], "mun": int(f[b + 21])}
		a.tipo = TIPOS[clampi(int(f[b + 22]), 0, TIPOS.size() - 1)]
		a.r = f[b + 23]
		if ex_tipo < 0:
			a.execucao = {}
		else:
			var ex_arma := int(f[b + 27])
			var id: String = ids_arma[ex_arma] if ex_arma >= 0 else ""
			a.execucao = {"tipo": EXECUCOES[ex_tipo], "t": f[b + 25], "fps": f[b + 26], "arma": id,
				"anim": jogo._pers(a) + "/execucao_" + (id if id != "" else "sem")}
		a.assado = f[b + 28] > 0.5
		a.hp = int(f[b + 29])
		a.modo = f[b + 30]
		a.indice = int(f[b + 31])


func _ler_itens(f: PackedFloat32Array) -> void:
	var lista: Array = jogo.itens
	var n := f.size() / PASSO_ITEM
	while lista.size() < n:
		lista.append(jogo.novo_item())
	lista.resize(n)
	for idx in n:
		var it = lista[idx]
		var b := idx * PASSO_ITEM
		var p := Vector2(f[b], f[b + 1])
		var id: String = ids_arma[clampi(int(f[b + 3]), 0, ids_arma.size() - 1)]
		# a lista do anfitrião muda de ordem quando alguém pega ou larga uma arma: aí não desliza
		if it.rede_pos == null or it.arma.get("id", "") != id or it.pos.distance_to(p) > 48.0:
			it.pos = p
		it.rede_pos = p
		it.giro = f[b + 2]
		it.arma = {"id": id, "mun": int(f[b + 4])}
		it.voando = f[b + 5] > 0.5


func receber_efeitos(pacote: Array) -> void:
	_efeitos_pendentes.append(pacote)
	_aplicar_efeitos()


## Efeitos de uma subfase que o convidado ainda não carregou esperam o retrato dela.
func _aplicar_efeitos() -> void:
	var resto: Array = []
	for pacote in _efeitos_pendentes:
		var g: int = pacote[0]
		if g == _geracao_vista:
			for ev in pacote[1]:
				_efeito(ev)
		elif g > _geracao_vista:
			resto.append(pacote)
	_efeitos_pendentes = resto


func _efeito(ev: Array) -> void:
	match ev[0]:
		"som":
			jogo.som.tocar(ev[1], ev[2])
		"poca":
			jogo.manchas.poca(ev[1], ev[2], ev[3])
		"borrao":
			jogo._pintar_borrao(ev[1], ev[2], ev[3])
		"texto":
			jogo._texto(ev[1], ev[2], ev[3], ev[4], ev[5])
		"sangue":
			jogo._sangue(ev[1], ev[2], ev[3], ev[4])
		"faiscas":
			jogo._faiscas(ev[1], ev[2])
		"vidro":
			jogo._quebrar_vidro(ev[1])
		"porta":
			jogo.arrombar(ev[1])
		"telao":
			jogo.gente.telao_quebrado = true
		"colete":
			jogo.gente.cair_colete(ev[1])
		"gota":
			jogo.polvo.nova_gota(ev[1], ev[2])
		"taxa":
			jogo.polvo.nova_taxa(ev[1])
		"jato":
			jogo.polvo.respingar_jato(ev[1], ev[2])
		"cega":
			if ev[1] == jogo.eu:
				jogo.polvo.tinta = jogo.Polvo.TINTA_DURA
		"fala":
			jogo.polvo.falar(ev[1], ev[2])
		"roupa":
			jogo.polvo.rasgar_roupa(ev[1])
		"pedaco":
			jogo.polvo.soltar_pedaco(ev[1])
		"estouro":
			jogo.polvo.estourar(ev[1])
		"tiro":
			var a = _ator_de(ev[1])
			if a == null:
				return
			jogo.disparo(a, ev[4], ev[2], ev[3])
			if a.tipo == "jog":
				jogo.flash = 0.05
				jogo.flash_de = a


## Um quadro no convidado: move o próprio personagem, manda a entrada e anima o resto.
func passo_convidado(dt: float, e: Dictionary) -> void:
	if e["atira_ap"]:
		_contas["atira"] += 1
	if e["pegar"]:
		_contas["pegar"] += 1
	if e["executa"]:
		_contas["executa"] += 1
	if e["reinicia"]:
		_contas["reinicia"] += 1
	if jogo.tela == "jogo" and e["pausa"]:
		jogo.pausado = not jogo.pausado
	elif jogo.tela != "jogo" and jogo.tela != "morto":
		jogo.pausado = false
	if jogo.pausado and e["sair"]:
		jogo.sair_do_coop()
		return
	var eu = jogo.jog
	if eu == null:
		return
	var mov: Vector2 = Vector2.ZERO if jogo.pausado else e["mov"]
	if jogo.tela == "jogo" and eu.vivo and eu.execucao.is_empty():
		eu.ang = (e["mira"] - eu.pos).angle()
		var alvo: Vector2 = mov * jogo.VEL_JOG
		eu.vel = eu.vel.move_toward(alvo, (jogo.FREIO_JOG if alvo == Vector2.ZERO else jogo.ACEL_JOG) * dt)
		var ant: Vector2 = eu.pos
		eu.pos = jogo._mover(eu.pos, eu.vel * dt, eu.r)
		eu.passo += (eu.pos - ant).length()
	if jogo.rede.pronto():
		jogo.rede.mandar_entrada({"mov": mov, "mira": e["mira"], "atira": e["atira"] and not jogo.pausado,
			"n_atira": _contas["atira"], "n_pegar": _contas["pegar"], "n_executa": _contas["executa"],
			"n_reinicia": _contas["reinicia"], "pos": eu.pos, "vel": eu.vel})
	if jogo.tela != "jogo" and jogo.tela != "morto":
		return
	# entre um retrato e outro: desliza até a posição recebida e deixa os relógios das animações correrem
	var suave := 1.0 - exp(-dt * 20.0)
	var lerp_p := minf(1.0, dt * 16.0)
	for lista in [jogo.jogadores, jogo.inimigos]:
		for a in lista:
			if a.rede_pos != null and a != eu:
				a.pos = a.pos.lerp(a.rede_pos, suave)
			a.swing = maxf(0.0, a.swing - dt)
			a.ataque = maxf(0.0, a.ataque - dt)
			a.t_chao += dt
			if not a.execucao.is_empty():
				a.execucao["t"] += dt
	if eu.vel.length_squared() > 100.0:
		eu.ang_pernas = lerp_angle(eu.ang_pernas, eu.vel.angle(), lerp_p)
	for it in jogo.itens:
		if it.rede_pos != null:
			it.pos = it.pos.lerp(it.rede_pos, suave)
	jogo.polvo.animar(dt)
	jogo.polvo.animar_convidado(dt)
	jogo.gente.animar(dt)
	jogo.mapa.descobrir()
	jogo._balas(dt, true)
	jogo._particulas(dt)
	jogo.envelhecer_textos(dt)
