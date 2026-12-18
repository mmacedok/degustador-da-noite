extends SceneTree
## Regras do coop sem rede: resgate de 30 s, ataque cardíaco, recomeço com os dois caídos,
## volta ao matar o chefe e arma arremessada que não fere o parceiro.
## godot --headless --path . --script res://test/regras_coop.gd

const DT := 1.0 / 60.0
var jogo
var falhas := 0


func _initialize() -> void:
	jogo = load("res://main.tscn").instantiate()
	root.add_child(jogo)
	await process_frame
	jogo.set_process(false)
	jogo.escolhidos = ["degustador", "degustador"]
	_resgate_e_ataque_cardiaco()
	_chefe_revive()
	_arremesso_no_parceiro()
	print("REGRAS COOP: %s" % ("OK" if falhas == 0 else "%d FALHA(S)" % falhas))
	quit(1 if falhas > 0 else 0)


func _conferir(ok: bool, msg: String) -> void:
	print(("  ok    " if ok else "  FALHA ") + msg)
	if not ok:
		falhas += 1


func _parado() -> Dictionary:
	return {"mov": Vector2.ZERO, "mira": Vector2.ZERO, "atira": false, "atira_ap": false, "pegar": false,
		"executa": false}


func _rodar(segundos: float) -> void:
	for i in int(segundos / DT):
		jogo.passo(DT, _parado(), [_parado()])


func _resgate_e_ataque_cardiaco() -> void:
	jogo.carregar_andar(0)
	jogo.tela = "jogo"
	jogo.inimigos.clear()
	var p1 = jogo.jogadores[0]
	var p2 = jogo.jogadores[1]
	_conferir(p1.pos.distance_to(p2.pos) > 5.0, "P2 nasce ao lado do P1")
	jogo._matar_jogador(p2, Vector2.RIGHT, "bala", "pistola")
	_rodar(10.0)
	_conferir(p1.vivo and absf(jogo.resgate_t - 20.0) < 0.2, "10 s depois: P1 vivo, faltam 20 s (%.1f)" % jogo.resgate_t)
	_conferir(absf(jogo.veias - 1.0 / 3.0) < 0.02, "veias a um terço (%.2f)" % jogo.veias)
	_rodar(20.5)
	_conferir(not p1.vivo, "tempo acabou: ataque cardíaco no P1")
	_conferir(jogo.tela == "morto", "os dois caídos: tela de morte")
	var g: int = jogo.geracao
	_rodar(3.0)
	_conferir(jogo.geracao != g and jogo.tela == "jogo", "recomeçou a subfase")
	_conferir(jogo.jogadores[0].vivo and jogo.jogadores[1].vivo, "os dois voltaram vivos")
	_conferir(jogo.mortes_total == 1, "conta uma morte (%d)" % jogo.mortes_total)


func _chefe_revive() -> void:
	var Mapas = load("res://scripts/mapas.gd")
	jogo.carregar_andar(Mapas.ANDARES.size() - 1)
	jogo.tela = "jogo"
	var chefe = null
	for ini in jogo.inimigos:
		if ini.tipo == "gigante":
			chefe = ini
	_conferir(chefe != null, "último andar tem chefe")
	if chefe == null:
		return
	jogo.inimigos = [chefe]
	var p2 = jogo.jogadores[1]
	jogo._matar_jogador(p2, Vector2.RIGHT, "golpe", "")
	chefe.pos = Vector2(-9999, -9999)  # longe, para não atacar
	_rodar(1.0)
	_conferir(not p2.vivo, "P2 caído enquanto o chefe vive")
	jogo._matar(chefe, Vector2.RIGHT, "bala", "pistola")
	_rodar(0.1)
	_conferir(p2.vivo and jogo.resgate_t == 0.0, "chefe morto: P2 volta")


func _arremesso_no_parceiro() -> void:
	jogo.carregar_andar(0)
	jogo.tela = "jogo"
	jogo.inimigos.clear()
	var p1 = jogo.jogadores[0]
	var p2 = jogo.jogadores[1]
	p2.pos = p1.pos + Vector2(14, 0)
	p1.arma = {"id": "katana", "mun": 0}
	var e := _parado()
	e["mira"] = p2.pos
	e["pegar"] = true
	jogo.passo(DT, e, [_parado()])
	_rodar(0.5)
	_conferir(p2.vivo, "katana arremessada no parceiro não faz nada")
	p1.arma = {"id": "taco", "mun": 0}
	e = _parado()
	e["mira"] = p2.pos
	e["atira_ap"] = true
	jogo.passo(DT, e, [_parado()])
	_conferir(not p2.vivo, "golpe de taco no parceiro mata (fogo amigo)")
