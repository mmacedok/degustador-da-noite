extends SceneTree
## Teste do coop com duas instâncias na mesma máquina, pelo Worker de salas de verdade:
##   godot --headless --path . --script res://test/coop.gd -- --anfitriao=/tmp/codigo.txt
##   godot --headless --path . --script res://test/coop.gd -- --convidado=/tmp/codigo.txt
## O anfitrião cria a sala e grava o código no arquivo; o convidado lê, entra e anda para a direita.
## Cada um confere o que vê e sai com 0 (certo) ou 1 (falhou).

var jogo
var arquivo := ""
var anfitriao := false


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--anfitriao="):
			anfitriao = true
			arquivo = arg.get_slice("=", 1)
		elif arg.begins_with("--convidado="):
			arquivo = arg.get_slice("=", 1)
	jogo = load("res://main.tscn").instantiate()
	root.add_child(jogo)
	await process_frame
	if anfitriao:
		await _anfitriao()
	else:
		await _convidado()


func _esperar(cond: Callable, segundos: float) -> bool:
	var fim := Time.get_ticks_msec() + int(segundos * 1000.0)
	while not cond.call():
		if Time.get_ticks_msec() > fim:
			return false
		await process_frame
	return true


func _segundos(s: float) -> void:
	await create_timer(s).timeout


func _fim(ok: bool, msg: String) -> void:
	print(("COOP OK: " if ok else "COOP FALHOU: ") + msg)
	jogo.rede.sair()
	await process_frame
	quit(0 if ok else 1)


func _anfitriao() -> void:
	jogo.rede.criar()
	if not await _esperar(func(): return jogo.rede.codigo != "", 15.0):
		return _fim(false, "sem código: " + jogo.rede.erro)
	print("código: ", jogo.rede.codigo)
	var f := FileAccess.open(arquivo, FileAccess.WRITE)
	f.store_string(jogo.rede.codigo)
	f.close()
	if not await _esperar(func(): return jogo.rede.pronto(), 60.0):
		return _fim(false, "o convidado não conectou: " + jogo.rede.erro)
	print("conectado; jogadores na sala: ", jogo.escolhidos)
	await _segundos(1.0)
	jogo.nova_partida()
	if not await _esperar(func(): return jogo.tela == "jogo", 5.0):
		return _fim(false, "não começou")
	var p2_ini: Vector2 = jogo.jogadores[1].pos
	await _segundos(4.0)
	var p2_fim: Vector2 = jogo.jogadores[1].pos
	print("P2 no anfitrião: %s -> %s" % [p2_ini, p2_fim])
	if p2_fim.x - p2_ini.x < 30.0:
		return _fim(false, "o P2 não andou no anfitrião")
	# fogo amigo: uma bala do P1 em cima do P2 tem de derrubá-lo e começar o resgate
	jogo.jogadores[0].pos = jogo.jogadores[1].pos + Vector2(-20, 0)
	jogo.jogadores[0].arma = {"id": "pistola", "mun": 5}
	jogo.jogadores[0].ang = 0.0
	jogo._atirar(jogo.jogadores[0])
	await _segundos(0.5)
	if jogo.jogadores[1].vivo or jogo.resgate_t <= 0.0:
		return _fim(false, "fogo amigo não derrubou o P2 (vivo=%s resgate=%.1f)" % [jogo.jogadores[1].vivo, jogo.resgate_t])
	print("P2 caiu com fogo amigo; resgate %.1fs, veias %.2f" % [jogo.resgate_t, jogo.veias])
	await _segundos(2.0)
	_fim(true, "anfitrião viu o convidado andar e cair")


func _convidado() -> void:
	if not await _esperar(func(): return FileAccess.file_exists(arquivo) and FileAccess.get_file_as_string(arquivo).length() == 5, 30.0):
		return _fim(false, "sem arquivo de código")
	var cod := FileAccess.get_file_as_string(arquivo)
	jogo.rede.entrar("  " + cod.to_lower() + " ")
	if not await _esperar(func(): return jogo.rede.pronto(), 60.0):
		return _fim(false, "não conectou: " + jogo.rede.erro)
	print("conectado como P%d" % (jogo.eu + 1))
	if not await _esperar(func(): return jogo.tela == "jogo", 15.0):
		return _fim(false, "a partida não chegou (tela=%s)" % jogo.tela)
	print("partida chegou: andar %d, %d inimigos, %d jogadores" % [jogo.andar, jogo.inimigos.size(), jogo.jogadores.size()])
	var ini: Vector2 = jogo.jog.pos
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_D
	tecla.pressed = true
	Input.parse_input_event(tecla)
	await _segundos(2.0)
	tecla = tecla.duplicate()
	tecla.pressed = false
	Input.parse_input_event(tecla)
	print("eu (P2) no convidado: %s -> %s" % [ini, jogo.jog.pos])
	if jogo.jog.pos.x - ini.x < 30.0:
		return _fim(false, "não andei")
	if not await _esperar(func(): return not jogo.jog.vivo, 8.0):
		return _fim(false, "não soube que caí")
	await _segundos(0.3)
	print("caí; resgate %.1fs, veias %.2f, efeitos ok" % [jogo.resgate_t, jogo.veias])
	if jogo.resgate_t <= 0.0:
		return _fim(false, "o resgate não chegou")
	await _segundos(3.0)  # o anfitrião ainda confere do lado dele
	_fim(true, "convidado andou, recebeu a partida e o resgate")
