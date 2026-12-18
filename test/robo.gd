extends SceneTree
## Teste automático: um robô invencível joga cada andar e confere que dá para limpar e sair.
## Cada rodada usa uma semente fixa, então uma falha se repete igual.
## godot --headless --path . --script res://test/robo.gd -- --teste
## Uma rodada só, para depurar: acrescente --semente=N

const DT := 1.0 / 60.0
const RODADAS := 30
var falhas := 0
var completos := 0


func _initialize() -> void:
	var cena: PackedScene = load("res://main.tscn")
	var jogo = cena.instantiate()
	root.add_child(jogo)
	await process_frame
	jogo.set_process(false)
	jogo.modo_teste = true
	var sementes: Array = range(1, RODADAS + 1)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--semente="):
			sementes = [int(arg.get_slice("=", 1))]
	var Mapas = load("res://scripts/mapas.gd")
	for semente in sementes:
		seed(semente)
		for i in Mapas.ANDARES.size():
			_testar_andar(jogo, i, semente)
	# erro de script interrompe o andar sem contar falha: confere se todos chegaram ao fim
	falhas = maxi(falhas, sementes.size() * Mapas.ANDARES.size() - completos)
	print("RESULTADO: %d rodada(s), %s" % [sementes.size(), "OK" if falhas == 0 else "%d FALHA(S)" % falhas])
	quit(1 if falhas > 0 else 0)


func _testar_andar(jogo, i: int, semente: int) -> void:
	jogo.carregar_andar(i)
	jogo.tela = "jogo"
	var total: int = jogo.vivos_restantes()
	var onde := "semente %d andar %d" % [semente, i + 1]
	# saída alcançável?
	var de := Vector2i(int(jogo.jog.pos.x / 16), int(jogo.jog.pos.y / 16))
	var ate := Vector2i(int(jogo.saida.x / 16), int(jogo.saida.y / 16))
	if jogo.astar.get_id_path(de, ate).is_empty():
		print("%s: SAÍDA INALCANÇÁVEL" % onde)
		falhas += 1
	var t := 0.0
	var caminho := PackedVector2Array()
	var recalc := 0.0
	while t < 180.0:
		t += DT
		var alvo = null
		var melhor := 1e9
		for e in jogo.inimigos:
			if not (jogo.falta(e) or e.tipo == "braco") or e.morto:
				continue
			if e.tipo == "polvo" and not e.derrotado and not jogo.polvo.exposto(e):
				continue
			var d: float = e.pos.distance_to(jogo.jog.pos)
			if d < melhor:
				melhor = d
				alvo = e
		var ent := {"mov": Vector2.ZERO, "mira": jogo.jog.pos + Vector2.RIGHT, "atira": false, "atira_ap": false,
			"pegar": false, "executa": false, "olhar": false}
		var destino: Vector2 = jogo.saida if alvo == null else alvo.pos
		if alvo != null:
			ent["mira"] = alvo.pos
			var vendo: bool = jogo.visao(jogo.jog.pos, alvo.pos)
			if alvo.caido > 0.0 or alvo.derrotado:
				ent["executa"] = melhor < (44.0 if alvo.derrotado else 16.0)
			elif vendo and melhor < 200.0:
				ent["atira"] = true
				ent["atira_ap"] = int(t * 60) % 6 == 0
		recalc -= DT
		if recalc <= 0.0:
			recalc = 0.25
			var a := Vector2i(int(jogo.jog.pos.x / 16), int(jogo.jog.pos.y / 16))
			var b := Vector2i(int(destino.x / 16), int(destino.y / 16))
			caminho = jogo.astar.get_point_path(a, b) if not jogo.astar.is_point_solid(b) else PackedVector2Array()
		while caminho.size() > 1 and jogo.jog.pos.distance_to(caminho[0]) < 6.0:
			caminho.remove_at(0)
		var prox: Vector2 = caminho[0] if caminho.size() > 0 else destino
		if alvo == null or melhor > 14.0:
			ent["mov"] = (prox - jogo.jog.pos).normalized()
		# armas: pega a que serve e joga fora a descarregada; como pegar tem prioridade sobre jogar,
		# primeiro se afasta da arma que não serve (senão fica trocando uma vazia pela outra)
		var vazia: bool = not jogo.jog.arma.is_empty() and jogo.jog.arma.get("mun", 1) == 0 \
			and jogo.Armas.info(jogo.jog.arma["id"])["tipo"] == "fogo"
		if vazia or jogo.jog.arma.is_empty():
			var item = jogo._item_perto(jogo.jog.pos, 16.0)
			if item != null and (jogo.Armas.info(item.arma["id"])["tipo"] == "corpo" or item.arma["mun"] > 0):
				ent["pegar"] = true
			elif vazia and item == null:
				ent["pegar"] = true
			elif vazia:
				ent["mov"] = Vector2.from_angle(floorf(t * 2.0) * 2.4)
		jogo.passo(DT, ent)
		if jogo.andar != i or jogo.tela == "resultado":
			completos += 1
			print("%s: OK  %d inimigos, limpo e saiu em %.1fs, %d pts" % [onde, total, t, jogo.resumo[-1]["pontos"]])
			return
	print("%s: NÃO TERMINOU em %.0fs, restam %d de %d, limpo=%s, robô em %s com %s" % [onde, t,
		jogo.vivos_restantes(), total, jogo.limpo, jogo.jog.pos / 16.0, jogo.jog.arma])
	for e in jogo.inimigos:
		if not e.morto:
			print("   vivo: %s em %s estado %s" % [e.tipo, e.pos / 16.0, e.estado])
	falhas += 1
