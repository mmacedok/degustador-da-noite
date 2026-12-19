extends Node2D
## Degustador da Noite: protótipo. Cenário e efeitos desenhados por código.
## Um golpe mata (os dois lados), reinício instantâneo com R.

const Mapas := preload("res://scripts/mapas.gd")
const Armas := preload("res://scripts/armas.gd")
const Personagens := preload("res://scripts/personagens.gd")
const Som := preload("res://scripts/som.gd")
const Hud := preload("res://scripts/hud.gd")
const Cenario := preload("res://scripts/cenario.gd")
const Manchas := preload("res://scripts/manchas.gd")
const Coop := preload("res://scripts/coop.gd")
const Rede := preload("res://scripts/rede.gd")
const MenuCoop := preload("res://scripts/menu_coop.gd")
const Polvo := preload("res://scripts/polvo.gd")
const Gente := preload("res://scripts/gente.gd")
const Mapa := preload("res://scripts/mapa.gd")
const SHADER_FUNDO := preload("res://shaders/fundo.gdshader")
const SHADER_TELA := preload("res://shaders/tela.gdshader")

const T := 16.0
## "O" não aparece nos mapas: marca os ladrilhos ocupados por um objeto sólido do tema.
const SOLIDO := "#vTRKO"
const OPACO := "#R"
const PISOS := ".,~:;=-_\"+"
const VEL_JOG := 138.0
const ACEL_JOG := 4200.0
const FREIO_JOG := 6000.0
## Quanto um clique fica guardado enquanto a arma ainda não pode atacar.
const GATILHO := 0.12
## Congelamento da simulação no impacto, em segundos (2 a 5 quadros a 60 Hz).
const HITSTOP := {"tiro": 0.032, "soco": 0.048, "golpe": 0.065, "porta": 0.065, "arremesso": 0.048,
	"batida": 0.032, "batida_final": 0.08}
## Animações de execução tocam mais rápido que o fps dos sprites.
const RITMO_EXECUCAO := 1.5
const INTRO_DUR := 1.2
const VEL_BALA := 820.0
const ALC_VISAO := 240.0
const COMBO_JANELA := 3.5
## A porta abre quase até a parede (150°): parada em 90°, a folha e um móvel vizinho fecham a
## passagem, que o A* continua achando livre.
const PORTA_LIM := 2.6
## Coop: segundos que o vivo tem para salvar o parceiro (próxima subfase, ou matar o chefe).
const RESGATE := 30.0
## Distância (unidades do mundo) de uma passada completa: 16 quadros de pernas, 8 de tronco.
const PASSADA := 36.0

## Para onde cai a sombra de quem está em pé; corpos e armas no chão usam um terço.
const SOMBRA := Vector2(2.5, 3.5)
const ESCALA_ARMA_CHAO := 0.65
## Não caem com soco nem com porta.
const PESADOS := ["polvo", "braco", "rian"]


class Ator:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var r := 5.5
	var ang := 0.0
	var tipo := "capanga"   # jog, capanga, polvo, braco, rian, cliente, lol, executivo
	var modo := 0.0         # etapa do comportamento (ver polvo.gd e gente.gd)
	var indice := 0         # qual braço, ou qual variante de roupa
	var arma := {}
	var estado := "parado"  # parado, patrulha, investigar, procura, alerta
	var reacao := 0.0
	var perdeu := 99.0
	var cd := 0.0
	var caido := 0.0
	var ataque := 0.0
	var rajada := 0
	var ultimo := Vector2.ZERO
	var morto := false
	var vivo := true
	var passo := 0.0
	var swing := 0.0
	var arremessando := false  # o swing em curso é o arremesso da arma
	var giro_t := 0.0
	var procura_t := 0.0
	var caminho := PackedVector2Array()
	var caminho_t := 0.0
	var alvo_item = null
	var hp := 1
	var carga := 0.0
	var investida := 0.0
	var dir_inv := Vector2.ZERO
	var tonto := 0.0
	var cd_inv := 0.0
	var derrotado := false
	var assado := false
	var ang_pernas := 0.0
	var swing_dur := 0.14
	var ataque_dur := 0.17
	var t_chao := 0.0       # tempo desde que caiu ou morreu (anima a queda)
	var morte := "tiro"     # tiro, escopeta, corte, pancada: escolhida pela arma que matou
	var personagem := "degustador"  # só jogadores
	var execucao := {}              # execução em curso (jogador)
	var gatilho := 0.0              # clique guardado (jogador)
	var alvo = null                 # jogador que o inimigo está caçando
	var rede_pos = null             # coop, no convidado: posição que chegou do anfitrião
	var _draw_chave := ""
	var _draw_q := 0
	var _draw_prender := false
	var _draw_ang := 0.0
	var _draw_anda := false
	var _draw_em_pe := false


class Item:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var arma := {}
	var giro := 0.0
	var voando := false
	var dono = null
	var rede_pos = null


class Porta:
	var piv := Vector2.ZERO
	var fim := Vector2.ZERO
	var a0 := 0.0
	var a := 0.0
	var w := 0.0
	var tam := 32.0


class Bala:
	var pos := Vector2.ZERO
	var ant := Vector2.ZERO
	var vel := Vector2.ZERO
	var dono := "j"
	var de = null        # Ator que atirou
	var arma := ""
	var letal := false   # mata qualquer um com um tiro, até o chefe
	var vida := 1.2
	var morta := false


class Part:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var cor := Color.WHITE
	var vida := 0.5
	var tam := 1.0
	var gruda := false


class Texto:
	var pos := Vector2.ZERO
	var txt := ""
	var vida := 0.8
	var vida0 := 0.8
	var cor := Color.WHITE
	var tam := 14
	var ang := 0.0


var tela := "titulo"  # titulo, intro, jogo, morto, resultado
var pausado := false
var andar := 0
var intro_t := 0.0
var morto_t := 0.0
var limpo := false
var limpo_t := 0.0
var tempo := 0.0
var tempo_andar := 0.0
var pontos_andar := 0
var pontos_total := 0
var mortes_total := 0
var combo := 0
var combo_t := 0.0
var combo_max := 0
var resumo: Array = []
var modo_teste := false
## Personagem de cada jogador (P1, P2); o tamanho define quantos jogam.
var escolhidos: Array = ["degustador"]
## Índice do jogador desta máquina em "jogadores" (0 no solo e no anfitrião).
var eu := 0
## Muda a cada carregar_andar, para quem estava no meio de um passo perceber a troca.
var geracao := 0

var w := 0
var h := 0
var grade: Array[String] = []
var piso: Array[String] = []
var _solido_grid := PackedByteArray()
var _opaco_grid := PackedByteArray()
var _vidros: Array[Vector2i] = []
var _vidros_quebrados: Array[Vector2i] = []
var _cache_andares := {}
var _andar_astar := -1
var _vivos_sep: Array = []
var _deitados: Array = []
var _em_pe: Array = []
var _pontas_estrela := PackedVector2Array()
var saida := Vector2.ZERO
var jog: Ator  # o jogador desta máquina
var jogadores: Array = []
var flash_de: Ator
var inimigos: Array = []
var itens: Array = []
var portas: Array = []
var balas: Array = []
var parts: Array = []
var textos: Array = []
var astar := AStarGrid2D.new()
var polvo: RefCounted
var gente: RefCounted
var mapa: RefCounted
var telao := Rect2()     # telão do andar 2, em unidades do mundo

var congela := 0.0
var lento := 0.0
var tremor := 0.0
var flash := 0.0

var cam: Camera2D
var olhar_cam := Vector2.ZERO
var fora: Sprite2D       # o que se vê além do prédio (cidade lá embaixo, na cobertura)
var chao: Sprite2D
var manchas: Manchas
var sombras: Sprite2D
var paredes: Sprite2D
var arte_vidro: Texture2D  # janela do tema; null = desenhadas por código
var acabamento: ShaderMaterial
var na_sombra := false
var som: Node
var hud: Control

## Coop: "" no solo; "anfitriao" manda no jogo; "convidado" só move o próprio personagem e desenha.
var rede_papel := ""
var rede: Node
var coop: RefCounted
var menu_coop: Control
var eventos: Array = []   # efeitos que o anfitrião ainda vai mandar ao convidado
var resgate_t := 0.0
var veias := 0.0          # 0..1: a tela avermelha e ganha veias enquanto o parceiro está caído

var ent := {}
var _clique_esq := false
var _clique_dir := false
var _tecla_ap := {}


func _ready() -> void:
	var pck_arte := OS.get_executable_path().get_base_dir().path_join("arte.pck")
	if FileAccess.file_exists(pck_arte):
		ProjectSettings.load_resource_pack(pck_arte)
	randomize()
	modo_teste = "--teste" in OS.get_cmdline_user_args()
	_ajustar_mouse()
	_tela_cheia_de(-1, SHADER_FUNDO)
	fora = Sprite2D.new()
	fora.z_index = -5
	fora.region_enabled = true
	fora.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(fora)
	chao = Sprite2D.new()
	manchas = Manchas.new()
	sombras = Sprite2D.new()
	paredes = Sprite2D.new()
	var z := -4
	for camada_mundo in [chao, manchas, sombras, paredes]:
		camada_mundo.centered = false
		camada_mundo.z_index = z
		z += 1
		add_child(camada_mundo)
	sombras.position = -Vector2.ONE * Cenario.MARGEM
	cam = Camera2D.new()
	cam.ignore_rotation = false
	add_child(cam)
	cam.make_current()
	som = Som.new()
	add_child(som)
	acabamento = _tela_cheia_de(1, SHADER_TELA)
	var camada := CanvasLayer.new()
	camada.layer = 2
	add_child(camada)
	hud = Hud.new()
	hud.jogo = self
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rede = Rede.new()
	rede.name = "Rede"
	add_child(rede)
	coop = Coop.new(self)
	camada.add_child(hud)
	menu_coop = MenuCoop.new()
	menu_coop.jogo = self
	camada.add_child(menu_coop)
	polvo = Polvo.new(self)
	gente = Gente.new(self)
	mapa = Mapa.new(self)
	_carregar_sprites(PASTA_SPRITES)
	_carregar_sprites(PASTA_CIVIS)
	var andar_ini := -1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--andar="):
			andar_ini = clampi(int(arg.substr(8)) - 1, 0, Mapas.ANDARES.size() - 1)
	if andar_ini >= 0:
		carregar_andar(andar_ini)
		_comecar_intro()
	else:
		carregar_andar(0)


## Retângulo do tamanho da tela, desenhado por um shader, na camada pedida.
func _tela_cheia_de(ordem: int, shader: Shader) -> ShaderMaterial:
	var camada := CanvasLayer.new()
	camada.layer = ordem
	add_child(camada)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = ShaderMaterial.new()
	r.material.shader = shader
	camada.add_child(r)
	return r.material


# ---------------------------------------------------------------- sprites

## 1 pixel de arte = 1 unidade do mundo (piso de 16). A tela mostra 480x270 unidades,
## desenhadas na resolução da janela (em 1080p, 4 pixels de tela por pixel de arte).
const PASTA_SPRITES := "res://arte/sprites/claude/"
const PASTA_CIVIS := "res://arte/sprites/civis/"
var sprites := {}  # "personagem/anim" -> {tex, w, h, quadros, fps, dest, impacto?, batidas?}
var usar_astra := false  # F2 alterna o Degustador entre a versão do Claude e a do Astra
var _astra_carregado := false
var _anims_degustador: Array[String] = []
const ASTRA_MORTE := {"morte_tiro": "costas", "morte_escopeta": "arremessado", "morte_corte": "lado",
	"morte_pancada": "brucos"}


## Nome da animação do Astra (arte/sprites/degustador) que faz o papel de uma animação nossa.
func _nome_astra(anim: String) -> String:
	if ASTRA_MORTE.has(anim):
		return ASTRA_MORTE[anim]
	if anim.begins_with("execucao_"):
		return "execucao"
	match anim:
		"parado_sem": return "punhos"
		"andar_sem": return "andar"
		"soco": return "soco"
		"arremesso": return "arremesso"
		"tiro_doze": return "atirar_escopeta"
		"tiro_mp5k", "tiro_pistola": return "atirar_mp5k"
	if anim.ends_with("_doze"):
		return "escopeta"
	if anim.ends_with("_mp5k") or anim.ends_with("_pistola"):
		return anim.get_slice("_", 0) + "_mp5k"
	return "taco"


func _carregar_img(caminho: String) -> Image:
	var img := Image.new()
	var bytes := FileAccess.get_file_as_bytes(caminho)
	if not bytes.is_empty():
		img.load_png_from_buffer(bytes)
	else:
		push_error("Imagem não encontrada: " + caminho)
	return img


func _carregar_sprites(pasta: String) -> void:
	var texto := FileAccess.get_file_as_string(pasta + "sprites.json")
	if texto == "":
		push_error("sprites.json não encontrado em " + pasta)
		return
	var dados: Dictionary = JSON.parse_string(texto)
	for pers in dados:
		for anim in dados[pers]:
			var info: Dictionary = dados[pers][anim]
			var img := _carregar_img(pasta + info["arquivo"])
			var sw := float(info["w"])
			var sh := float(info["h"])
			var ox := float(info["ox"])
			var oy := float(info["oy"])
			var s := {
				"tex": ImageTexture.create_from_image(img),
				"w": sw,
				"h": sh,
				"quadros": int(info["quadros"]),
				"fps": float(info["fps"]),
				"dest": Rect2(-ox, -oy, sw, sh),
				"impacto": int(info.get("impacto", 1)),
			}
			if info.has("batidas"):
				s["batidas"] = info["batidas"]
			sprites[pers + "/" + anim] = s
			if pers == "degustador" and not anim.begins_with("pernas"):
				_anims_degustador.append(anim)
	_astra_carregado = false


func _carregar_astra() -> void:
	if _astra_carregado:
		return
	_astra_carregado = true
	var astra_base := "res://arte/sprites/degustador/"
	var astra_txt := FileAccess.get_file_as_string(astra_base + "degustador.json")
	if astra_txt == "":
		return
	var anims: Dictionary = JSON.parse_string(astra_txt)["animations"]
	var tex_cache := {}
	for nosso in _anims_degustador:
		var info: Dictionary = anims.get(_nome_astra(nosso), {})
		if info.is_empty():
			continue
		var arq: String = info["file"]
		var tex: ImageTexture = tex_cache.get(arq)
		if tex == null:
			tex = ImageTexture.create_from_image(_carregar_img(astra_base + arq))
			tex_cache[arq] = tex
		var sw := float(info["frame_size"][0])
		var sh := float(info["frame_size"][1])
		sprites["astra/" + nosso] = {
			"tex": tex,
			"w": sw,
			"h": sh,
			"quadros": int(info["frames"]),
			"fps": 8.0,
			"dest": Rect2(-sw * 0.5, -sh * 0.5, sw, sh),
			"impacto": 1,
		}


## Desenha um quadro de uma animação. prender: para no último quadro em vez de repetir.
## Não restaura a matriz para identidade — quem chama um bloco de sprites restaura no fim.
func _sprite(chave: String, quadro: int, pos: Vector2, ang: float, prender := false, escala := 1.0) -> void:
	if usar_astra and chave.begins_with("degustador/"):
		if not _astra_carregado:
			_carregar_astra()
		var alt := "astra/" + chave.get_slice("/", 1)
		if sprites.has(alt):
			chave = alt
	var s = sprites.get(chave)
	if s == null:
		return
	var sw: float = s["w"]
	var sh: float = s["h"]
	var n: int = s["quadros"]
	var q := clampi(quadro, 0, n - 1) if prender else posmod(quadro, n)
	draw_set_transform(pos, ang, Vector2(escala, escala))
	draw_texture_rect_region(s["tex"], s["dest"], Rect2(q * sw, 0.0, sw, sh),
		Color(0, 0, 0, 0.42) if na_sombra else Color.WHITE)


func _fps(chave: String) -> float:
	var s = sprites.get(chave)
	return float(s["fps"]) if s != null else 10.0


## Começa a animação de ataque/tiro: o swing dura o resto da animação a partir do impacto.
func _balancar(a: Ator, chave: String) -> void:
	var s = sprites.get(chave)
	if s == null:
		a.swing_dur = maxf(0.05, 2.0 / 14.0)
	else:
		var ini := maxi(0, int(s["impacto"]) - 1)
		a.swing_dur = maxf(0.05, (int(s["quadros"]) - ini) / float(s["fps"]))
	a.swing = a.swing_dur
	a.arremessando = chave.ends_with("/arremesso")


# ---------------------------------------------------------------- mapa

func _preparar_andar(i: int) -> Dictionary:
	var def: Dictionary = Mapas.ANDARES[i]
	var linhas: Array = def["linhas"]
	var ah := linhas.size()
	var aw := (linhas[0] as String).length()
	for y in ah:
		if (linhas[y] as String).length() != aw:
			push_error("Andar %d linha %d tem %d colunas (esperado %d)" % [i + 1, y, (linhas[y] as String).length(), aw])
	var grade_b: Array[String] = []
	var piso_b: Array[String] = []
	grade_b.resize(aw * ah)
	piso_b.resize(aw * ah)
	var jog_pos := Vector2.ZERO
	var saida_pos := Vector2.ZERO
	var spawns: Array = []  # [eh_inimigo: bool, id_ou_char: String, centro: Vector2] na ordem (y, x)
	var vidros_b: Array[Vector2i] = []
	for y in ah:
		var linha: String = linhas[y]
		var llen := linha.length()
		var row := y * aw
		for x in aw:
			var c := linha[x] if x < llen else "#"
			var centro := Vector2(x * T + T / 2, y * T + T / 2)
			var k := row + x
			if PISOS.contains(c) or SOLIDO.contains(c) or c == "D":
				grade_b[k] = c
				if c == "v":
					vidros_b.append(Vector2i(x, y))
			else:
				grade_b[k] = "."
			if c == "@":
				jog_pos = centro
			elif c == "X":
				saida_pos = centro
			elif "pPsSuUmMB".contains(c):
				spawns.append([true, c, centro])
			elif Armas.DO_MAPA.has(c):
				spawns.append([false, Armas.DO_MAPA[c], centro])
	for y in ah:
		var linha: String = linhas[y]
		var llen := linha.length()
		var row := y * aw
		for x in aw:
			var c := linha[x] if x < llen else "#"
			piso_b[row + x] = c if PISOS.contains(c) else _piso_vizinho(linhas, x, y)
	var portas_b: Array = []
	for y in ah:
		var row := y * aw
		for x in aw:
			# "DD" lado a lado ou empilhado é uma porta só; a borda do mapa nunca tem porta
			if grade_b[row + x] == "D" and grade_b[row + x - 1] != "D" and grade_b[row + x - aw] != "D":
				if grade_b[row + x + 1] == "D":
					portas_b.append([Vector2(x * T, y * T + T / 2), 0.0])
				else:
					if grade_b[row + x + aw] != "D":
						push_error("Andar %d: porta de um ladrilho só em %d,%d" % [i + 1, x, y])
					portas_b.append([Vector2(x * T + T / 2, y * T), PI / 2])
	var tema: String = def.get("tema", "")
	var objetos: Array = []
	var vidro_tex: Texture2D = null
	var fora_tex: Texture2D = null
	var telao_b := Rect2()
	w = aw
	h = ah
	grade = grade_b
	if tema != "":
		objetos = Cenario.objetos(def["objetos"])
		vidro_tex = ImageTexture.create_from_image(Cenario.vidro(tema))
		_bloquear_objetos(linhas, objetos)
		if Cenario.TEMAS[tema].has("fora"):
			fora_tex = ImageTexture.create_from_image(Cenario.arte("pisos", Cenario.TEMAS[tema]["fora"]))
		for o in objetos:
			if o["nome"] == "2/telao":
				telao_b = Rect2(o["pos"], o["arte"].get_size())
	var sol_b := PackedByteArray()
	var opa_b := PackedByteArray()
	sol_b.resize(aw * ah)
	opa_b.resize(aw * ah)
	for k in aw * ah:
		var c := grade_b[k]
		if SOLIDO.contains(c):
			sol_b[k] = 1
		if OPACO.contains(c):
			opa_b[k] = 1
	var grid_astar := AStarGrid2D.new()
	grid_astar.region = Rect2i(0, 0, aw, ah)
	grid_astar.cell_size = Vector2(T, T)
	grid_astar.offset = Vector2(T / 2, T / 2)
	grid_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid_astar.update()
	for y in ah:
		var row := y * aw
		for x in aw:
			if sol_b[row + x] == 1:
				grid_astar.set_point_solid(Vector2i(x, y), true)
	var imagens := Cenario.assar(aw, ah, grade_b, piso_b, tema, objetos)
	var cache := {
		"w": aw,
		"h": ah,
		"grade": grade_b,
		"piso": piso_b,
		"solido": sol_b,
		"opaco": opa_b,
		"vidros": vidros_b,
		"portas": portas_b,
		"saida": saida_pos,
		"jog_pos": jog_pos,
		"spawns": spawns,
		"astar": grid_astar,
		"arte_vidro": vidro_tex,
		"fora_tex": fora_tex,
		"telao": telao_b,
		"gente": def["gente"],
		"chao_tex": ImageTexture.create_from_image(imagens["chao"]),
		"sombras_tex": ImageTexture.create_from_image(imagens["sombras"]),
		"paredes_tex": ImageTexture.create_from_image(imagens["paredes"]),
	}
	_cache_andares[i] = cache
	return cache


func carregar_andar(i: int) -> void:
	# Restaura vidros quebrados no AStar do andar anterior antes de trocar/reiniciar
	if not _vidros_quebrados.is_empty():
		for v in _vidros_quebrados:
			astar.set_point_solid(v, true)
			var idx := v.y * w + v.x
			grade[idx] = "v"
			_solido_grid[idx] = 1
		_vidros_quebrados.clear()
	var mesmo_andar := _andar_astar == i and _cache_andares.has(i)
	var cache: Dictionary = _cache_andares[i] if _cache_andares.has(i) else _preparar_andar(i)
	if andar != i:
		polvo.marco = false
	andar = i
	w = cache["w"]
	h = cache["h"]
	if not mesmo_andar:
		grade = (cache["grade"] as Array[String]).duplicate()
		piso = cache["piso"]
		_solido_grid = (cache["solido"] as PackedByteArray).duplicate()
		_opaco_grid = cache["opaco"]
		astar = cache["astar"]
		arte_vidro = cache["arte_vidro"]
		chao.texture = cache["chao_tex"]
		sombras.texture = cache["sombras_tex"]
		paredes.texture = cache["paredes_tex"]
		_andar_astar = i
	_vidros = (cache["vidros"] as Array[Vector2i]).duplicate()
	saida = cache["saida"]
	telao = cache["telao"]
	fora.texture = cache["fora_tex"]
	inimigos.clear()
	itens.clear()
	portas.clear()
	balas.clear()
	parts.clear()
	textos.clear()
	limpo = false
	limpo_t = 0.0
	tempo_andar = 0.0
	pontos_andar = 0
	combo = 0
	combo_t = 0.0
	congela = 0.0
	lento = 0.0
	tremor = 0.0
	flash = 0.0
	morto_t = 0.0
	geracao += 1
	eventos.clear()
	jogadores.clear()
	for k in escolhidos.size():
		var j := Ator.new()
		j.tipo = "jog"
		j.estado = "jog"
		j.personagem = escolhidos[k]
		j.pos = cache["jog_pos"] if k == 0 else _lugar_perto(cache["jog_pos"])
		jogadores.append(j)
	jog = jogadores[eu]
	resgate_t = 0.0
	veias = 0.0
	for sp in cache["spawns"]:
		if sp[0]:
			_criar_inimigo(sp[1], sp[2])
		else:
			var it := Item.new()
			it.pos = sp[2]
			it.arma = Armas.nova(sp[1])
			it.giro = randf() * TAU
			itens.append(it)
	for g in cache["gente"]:
		gente.criar(g)
	polvo.preparar()
	gente.preparar()
	mapa.preparar(i)
	for pd in cache["portas"]:
		var p := Porta.new()
		p.piv = pd[0]
		p.a0 = pd[1]
		p.a = p.a0
		p.fim = p.piv + Vector2.from_angle(p.a) * p.tam
		portas.append(p)
	manchas.limpar(Vector2i(w, h) * int(T))
	olhar_cam = Vector2.ZERO
	cam.position = jog.pos


## Marca como sólidos os ladrilhos cujo centro fica sob um móvel.
func _bloquear_objetos(linhas: Array, objetos: Array) -> void:
	for o in objetos:
		if not o["solido"]:
			continue
		var area := Rect2(o["pos"], o["arte"].get_size())
		var y0 := maxi(0, floori(area.position.y / T))
		var y1 := mini(h, ceili(area.end.y / T))
		var x0 := maxi(0, floori(area.position.x / T))
		var x1 := mini(w, ceili(area.end.x / T))
		for y in range(y0, y1):
			var linha: String = linhas[y]
			var row := y * w
			for x in range(x0, x1):
				if not area.has_point(Vector2(x * T + T * 0.5, y * T + T * 0.5)):
					continue
				var c := linha[x] if x < linha.length() else "#"
				if not PISOS.contains(c):
					push_error("%s cobre '%s' no ladrilho %d,%d" % [o["nome"], c, x, y])
				grade[row + x] = "R" if o["opaco"] else "O"


func _piso_vizinho(linhas: Array, x: int, y: int) -> String:
	for raio in range(1, 4):
		for d in [Vector2i(-raio, 0), Vector2i(raio, 0), Vector2i(0, -raio), Vector2i(0, raio)]:
			var xx: int = x + d.x
			var yy: int = y + d.y
			if yy >= 0 and yy < linhas.size() and xx >= 0 and xx < (linhas[yy] as String).length():
				var c := (linhas[yy] as String)[xx]
				if PISOS.contains(c):
					return c
	return "."


func _criar_inimigo(c: String, centro: Vector2) -> Ator:
	var e := Ator.new()
	e.pos = centro
	e.ang = snappedf(randf_range(-PI, PI), PI / 2)
	e.ang_pernas = e.ang
	var minus := c.to_lower()
	e.estado = "patrulha" if c != minus and c != "B" else "parado"
	match minus:
		"p": e.arma = Armas.nova("pistola")
		"s": e.arma = Armas.nova("doze")
		"u": e.arma = Armas.nova("mp5k")
		"m": e.arma = Armas.nova(["taco", "cano"].pick_random())
		"b":
			e.tipo = "polvo"
			e.r = 26.0
			e.ang = PI / 2
			e.hp = Polvo.HP_COMICIO
	inimigos.append(e)
	return e


func novo_ator() -> Ator:
	return Ator.new()


func novo_item() -> Item:
	return Item.new()


func nova_particula() -> Part:
	return Part.new()


func soltar_item(id: String, p: Vector2) -> void:
	var it := Item.new()
	it.pos = _sair_das_paredes(p, 6.0)
	it.arma = Armas.nova(id)
	it.giro = randf() * TAU
	itens.append(it)


## Ponto livre ao lado de "p" (onde nasce ou revive o segundo jogador).
func _lugar_perto(p: Vector2) -> Vector2:
	for d in [Vector2(14, 0), Vector2(-14, 0), Vector2(0, 14), Vector2(0, -14), Vector2(12, 12), Vector2(-12, -12)]:
		var q: Vector2 = p + d
		if not _eh_solido_em(q) and _caminho_livre(p, q, 5.5):
			return q
	return p


func _algum_vivo() -> bool:
	for j: Ator in jogadores:
		if j.vivo:
			return true
	return false


## Jogador vivo mais perto de "p" (se ninguém está vivo, o primeiro).
func _jog_perto(p: Vector2) -> Ator:
	if jogadores.size() == 1:
		return jogadores[0]
	var melhor: Ator = jogadores[0]
	var md := INF
	for j: Ator in jogadores:
		var d := p.distance_squared_to(j.pos)
		if j.vivo and d < md:
			md = d
			melhor = j
	return melhor


## Sprites do jogador vêm do personagem escolhido; os dos outros, do tipo.
func _pers(a: Ator) -> String:
	match a.tipo:
		"jog": return Personagens.LISTA[a.personagem]["sprite"]
		"cliente", "lol": return "civil-%d" % a.indice
	return a.tipo


func tile(x: int, y: int) -> String:
	if x < 0 or y < 0 or x >= w or y >= h:
		return "#"
	return grade[y * w + x]


func tile_em(p: Vector2) -> String:
	return tile(floori(p.x / T), floori(p.y / T))


func _eh_solido(x: int, y: int) -> bool:
	return x < 0 or y < 0 or x >= w or y >= h or _solido_grid[y * w + x] == 1


func opaco_em(p: Vector2) -> bool:
	var x := floori(p.x / T)
	var y := floori(p.y / T)
	return x < 0 or y < 0 or x >= w or y >= h or _opaco_grid[y * w + x] == 1


func _eh_solido_em(p: Vector2) -> bool:
	var x := floori(p.x / T)
	var y := floori(p.y / T)
	return x < 0 or y < 0 or x >= w or y >= h or _solido_grid[y * w + x] == 1


# ---------------------------------------------------------------- laço

func _process(dt: float) -> void:
	dt = minf(dt, 1.0 / 30.0)
	tempo += dt
	_ler_entrada()
	if ent["troca_sprite"]:
		usar_astra = not usar_astra
		if usar_astra and not _astra_carregado:
			_carregar_astra()
	if ent["mapa"] and tela == "jogo" and not pausado:
		mapa.aberto = not mapa.aberto
	elif mapa.aberto and (ent["pausa"] or tela != "jogo"):
		mapa.aberto = false
		ent["pausa"] = false
	if rede_papel == "convidado":
		coop.passo_convidado(dt, ent)
	else:
		var outras: Array = coop.entradas_remotas() if rede_papel == "anfitriao" else []
		match tela:
			"titulo":
				if menu_coop.aberto():
					pass
				elif ent["coop"]:
					menu_coop.abrir()
				elif ent["atira_ap"] or ent["confirma"]:
					nova_partida()
			"intro":
				intro_t -= dt
				if intro_t <= 0.0 or (intro_t < INTRO_DUR - 0.1 and ent["qualquer"]):
					tela = "jogo"
			"jogo", "morto":
				if tela == "jogo" and ent["pausa"]:
					pausado = not pausado
				if pausado and rede_papel != "" and ent["sair"]:
					sair_do_coop()
				elif (ent["reinicia"] or coop.pediu_reinicio) and not (rede_papel != "" and pausado):
					coop.pediu_reinicio = false
					_reiniciar()
				elif mapa.aberto and rede_papel == "":
					pass  # sozinho, o jogo espera enquanto você olha o mapa
				elif not pausado:
					passo(dt, ent, outras)
				elif rede_papel != "":
					# no coop a pausa só cobre a tela: o jogo segue e o meu personagem fica parado
					passo(dt, {"mov": Vector2.ZERO, "mira": ent["mira"], "atira": false, "atira_ap": false,
						"pegar": false, "executa": false}, outras)
			"resultado":
				morto_t += dt
				if morto_t > 0.3 and ent["qualquer"]:
					tela = "titulo"
		if rede_papel == "anfitriao":
			coop.enviar()
	_atualizar_camera(dt)
	queue_redraw()
	hud.queue_redraw()


func nova_partida() -> void:
	pontos_total = 0
	mortes_total = 0
	combo_max = 0
	resumo.clear()
	polvo.marco = false
	mapa.esquecer()
	carregar_andar(0)
	_comecar_intro()


func _comecar_intro() -> void:
	tela = "intro"
	intro_t = INTRO_DUR


func _reiniciar() -> void:
	for j: Ator in jogadores:
		if not j.vivo:
			mortes_total += 1
			break
	carregar_andar(andar)
	tela = "jogo"
	pausado = false


func _ler_entrada() -> void:
	var mov := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		mov.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		mov.y += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		mov.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		mov.x += 1
	ent = {
		"mov": mov.normalized(),
		"mira": get_global_mouse_position(),
		"atira": Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT),
		"atira_ap": _clique_esq,
		"pegar": _clique_dir,
		"executa": _tecla_ap.has(KEY_SPACE),
		"olhar": Input.is_physical_key_pressed(KEY_SHIFT),
		"reinicia": _tecla_ap.has(KEY_R),
		"pausa": _tecla_ap.has(KEY_ESCAPE),
		"confirma": _tecla_ap.has(KEY_ENTER),
		"troca_sprite": _tecla_ap.has(KEY_F2),
		"mapa": _tecla_ap.has(KEY_TAB) or _tecla_ap.has(KEY_M),
		"coop": _tecla_ap.has(KEY_C),
		"sair": _tecla_ap.has(KEY_Q),
		"qualquer": _clique_esq or _clique_dir or not _tecla_ap.is_empty(),
	}
	# cliques e execução feitos durante o hitstop valem no primeiro quadro depois dele
	if congela <= 0.0:
		_clique_esq = false
		_clique_dir = false
		_tecla_ap.clear()
	else:
		var espaco := _tecla_ap.has(KEY_SPACE)
		_tecla_ap.clear()
		if espaco:
			_tecla_ap[KEY_SPACE] = true


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			_clique_esq = true
		elif ev.button_index == MOUSE_BUTTON_RIGHT:
			_clique_dir = true
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.physical_keycode == KEY_F11 or (ev.physical_keycode == KEY_ENTER and ev.alt_pressed):
			_alternar_tela_cheia()
		else:
			_tecla_ap[ev.physical_keycode] = true


func _tela_cheia() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN,
		DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]


func _ajustar_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN if _tela_cheia() else Input.MOUSE_MODE_HIDDEN


func _alternar_tela_cheia() -> void:
	if _tela_cheia():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var area := DisplayServer.screen_get_usable_rect()
		var base := Vector2i(Hud.TAM)
		# maior múltiplo inteiro até 3x que cabe na área útil, com folga para a barra de título
		var n := clampi(mini(area.size.x / base.x, (area.size.y - 40) / base.y), 1, 3)
		DisplayServer.window_set_size(base * n)
		DisplayServer.window_set_position(area.position + (area.size - base * n) / 2)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	_ajustar_mouse()


## Um passo da simulação, separado da entrada para o teste automático chamar direto.
## "e" é a entrada do P1; "outras", a dos demais jogadores (coop).
func passo(dt: float, e: Dictionary, outras: Array = []) -> void:
	if congela > 0.0:
		congela -= dt
		return
	if lento > 0.0:
		lento -= dt
		dt *= 0.3
	tempo_andar += dt
	if combo_t > 0.0:
		combo_t -= dt
		if combo_t <= 0.0:
			combo = 0
	for k in jogadores.size():
		_jogador(jogadores[k], dt, e if k == 0 else (outras[k - 1] if k - 1 < outras.size() else {}))
	for k in inimigos.size():  # o Polvo chama reforço no meio da volta
		var ini: Ator = inimigos[k]
		match ini.tipo:
			"capanga": _ia(ini, dt)
			"polvo": polvo.passo(ini, dt)
			"braco": pass
			_: gente.passo(ini, dt)
	_separar()
	gente.conversar(dt)
	polvo.animar(dt)
	gente.animar(dt)
	mapa.descobrir()
	var lerp_p := minf(1.0, dt * 16.0)
	for j: Ator in jogadores:
		j.t_chao += dt
		if j.vel.length_squared() > 100.0:
			j.ang_pernas = lerp_angle(j.ang_pernas, j.vel.angle(), lerp_p)
	for a: Ator in inimigos:
		a.t_chao += dt
		if a.vel.length_squared() > 100.0:
			a.ang_pernas = lerp_angle(a.ang_pernas, a.vel.angle(), lerp_p)
	_portas(dt)
	_itens(dt)
	_balas(dt)
	_particulas(dt)
	envelhecer_textos(dt)
	_checar_limpo(dt)
	if jogadores.size() > 1:
		_regras_coop(dt)
	elif not jog.vivo:
		morto_t += dt
		if morto_t > 0.15:
			tela = "morto"


func envelhecer_textos(dt: float) -> void:
	if not textos.is_empty():
		var w_txt := 0
		var dy_txt := 10.0 * dt
		for i in textos.size():
			var t: Texto = textos[i]
			t.vida -= dt
			t.pos.y -= dy_txt
			if t.vida > 0.0:
				textos[w_txt] = t
				w_txt += 1
		if w_txt < textos.size():
			textos.resize(w_txt)


# ---------------------------------------------------------------- jogador

func _jogador(j: Ator, dt: float, e: Dictionary) -> void:
	if not j.vivo:
		j.vel *= exp(-dt * 6.0)
		j.pos = _mover(j.pos, j.vel * dt, j.r)
		return
	if e.is_empty():
		return
	j.cd -= dt
	j.swing = maxf(0.0, j.swing - dt)
	var mira: Vector2 = e["mira"]
	j.ang = (mira - j.pos).angle()
	if not j.execucao.is_empty():
		_execucao(j, dt)
		return
	var ant := j.pos
	if e.has("pos"):
		_conferir_posicao(j, e, dt)
	else:
		var alvo: Vector2 = e["mov"] * VEL_JOG
		j.vel = j.vel.move_toward(alvo, (FREIO_JOG if alvo == Vector2.ZERO else ACEL_JOG) * dt)
		j.pos = _mover(j.pos, j.vel * dt, j.r)
	_empurrar_portas(j, dt)
	j.passo += (j.pos - ant).length()
	if limpo and j.pos.distance_to(saida) < 10.0:
		_concluir_andar()
		return
	var arma := j.arma
	j.gatilho = GATILHO if e["atira_ap"] else j.gatilho - dt
	var clicou := j.gatilho > 0.0 and j.cd <= 0.0
	if arma.is_empty():
		if clicou:
			j.gatilho = 0.0
			_golpe(j, true)
	else:
		var inf := Armas.info(arma["id"])
		if inf["tipo"] == "fogo":
			var quer: bool = clicou or (inf["auto"] and e["atira"] and j.cd <= 0.0)
			if quer:
				j.gatilho = 0.0
				if arma["mun"] > 0:
					_atirar(j)
				elif clicou:
					_som("clique")
					_texto(j.pos + Vector2(0, -12), "SEM BALA", Color("ffd23f"), 0.6, 19)
					j.cd = 0.2
		elif clicou:
			j.gatilho = 0.0
			_golpe(j, false)
	if e["pegar"]:
		_pegar_ou_jogar(j)
	if e["executa"]:
		_tentar_execucao(j)


func _pegar_ou_jogar(j: Ator) -> void:
	var perto = _item_perto(j.pos, 16.0)
	if perto != null:
		if not j.arma.is_empty():
			var solta := Item.new()
			solta.pos = j.pos
			solta.arma = j.arma
			solta.vel = Vector2.from_angle(j.ang + PI) * 40.0
			solta.giro = j.ang
			itens.append(solta)
		j.arma = perto.arma
		itens.erase(perto)
		j.cd = 0.0
		j.swing = 0.0
		_som("pegar", -4.0)
		_texto(j.pos + Vector2(0, -12), Armas.info(j.arma["id"])["nome"], Color.WHITE, 0.7, 19)
	elif not j.arma.is_empty():
		var it := Item.new()
		it.pos = j.pos + Vector2.from_angle(j.ang) * 6.0
		it.arma = j.arma
		it.vel = Vector2.from_angle(j.ang) * 420.0 + j.vel * 0.5
		it.voando = true
		it.dono = j
		it.giro = j.ang
		itens.append(it)
		j.arma = {}
		j.cd = 0.0
		_balancar(j, _pers(j) + "/arremesso")
		_som("swing")


func _tentar_execucao(j: Ator) -> void:
	for ini in inimigos:
		if ini.morto:
			continue
		var indefeso: bool = (ini.caido > 0.0 and not gente.intocavel(ini)) or ini.derrotado
		if not indefeso or ini.pos.distance_to(j.pos) > (46.0 if ini.derrotado else 18.0) or _sendo_executado(ini):
			continue
		var tipo := "soco"
		var id := ""
		if ini.derrotado:
			tipo = "final"
		elif not j.arma.is_empty():
			var inf := Armas.info(j.arma["id"])
			if inf["tipo"] == "corpo":
				tipo = "arma"
				id = j.arma["id"]
			elif j.arma["mun"] > 0:
				tipo = "tiro"
				id = j.arma["id"]
		# a execução dura a animação da arma e as batidas caem nos quadros de impacto dela
		var anim := _pers(j) + "/execucao_" + (id if id != "" else "sem")
		var s: Dictionary = sprites[anim]
		var fps: float = float(s["fps"]) * RITMO_EXECUCAO
		var dur: float = int(s["quadros"]) / fps
		var batidas: Array = (s["batidas"] as Array).map(func(q): return q / fps)
		if tipo == "final":
			dur = 0.95
			batidas = [0.1, 0.23, 0.36, 0.49, 0.72]
		j.execucao = {"alvo": ini, "t": 0.0, "dur": dur, "fps": fps, "batidas": batidas, "feitas": 0,
			"tipo": tipo, "anim": anim, "arma": id}
		j.vel = Vector2.ZERO
		return


func _sendo_executado(ini: Ator) -> bool:
	for j: Ator in jogadores:
		if not j.execucao.is_empty() and j.execucao["alvo"] == ini:
			return true
	return false


func _execucao(j: Ator, dt: float) -> void:
	var ini: Ator = j.execucao["alvo"]
	if ini.morto:
		j.execucao = {}
		return
	j.execucao["t"] += dt
	var t: float = j.execucao["t"]
	j.pos = j.pos.lerp(ini.pos - Vector2.from_angle(j.ang) * (30.0 if ini.derrotado else 4.0), minf(1.0, dt * 20.0))
	if not ini.derrotado:
		ini.caido = maxf(ini.caido, 0.5)
	var batidas: Array = j.execucao["batidas"]
	var feitas: int = j.execucao["feitas"]
	if feitas < batidas.size() and t >= batidas[feitas]:
		j.execucao["feitas"] = feitas + 1
		var ultima := feitas == batidas.size() - 1
		tremor = maxf(tremor, 6.0 if ultima else 3.5)
		congela = maxf(congela, HITSTOP["batida_final" if ultima else "batida"])
		var tipo: String = j.execucao["tipo"]
		if tipo == "tiro":
			j.arma["mun"] = maxi(0, j.arma["mun"] - 1)
			_som(Armas.info(j.arma["id"])["som"])
			_ruido(j.pos, 280.0)
		elif tipo == "final":
			_som("slam" if ultima else "soco")
			var falas := ["BOMBAS DE PONTO!", "PONTO!", "PONTO!", "PONTO!", "BELEZA!"]
			_texto(ini.pos + Vector2(randf_range(-10, 10), -14), falas[feitas], Color("ffd23f"), 0.9, 23)
		else:
			_som("golpe" if tipo == "arma" else "soco")
		_sangue(ini.pos, Vector2.from_angle(randf() * TAU), 10, ini.tipo == "polvo")
	if t >= j.execucao["dur"]:
		var arma: String = j.execucao["arma"]
		j.execucao = {}
		_matar(ini, Vector2.from_angle(j.ang), "execucao", arma)


# ---------------------------------------------------------------- combate

func _atirar(a: Ator) -> void:
	var inf := Armas.info(a.arma["id"])
	var eh_jog := a.tipo == "jog"
	if eh_jog:
		a.arma["mun"] -= 1
		a.cd = inf["cad"]
		tremor = maxf(tremor, inf["tranco"])
		_ruido(a.pos, inf["ruido"])
		flash = 0.05
		flash_de = a
	var boca := a.pos + Vector2.from_angle(a.ang) * 9.0
	if _eh_solido_em(boca):
		boca = a.pos
	if rede_papel == "anfitriao":
		eventos.append(["tiro", coop.ref_ator(a), boca, a.ang, a.arma["id"]])
	disparo(a, a.arma["id"], boca, a.ang)
	gente.barulho(a.pos)
	_balancar(a, _pers(a) + "/tiro_" + a.arma["id"])


## Balas, som e cápsula de um tiro (no convidado do coop, só de enfeite).
func disparo(a: Ator, id: String, boca: Vector2, ang_base: float) -> void:
	var inf := Armas.info(id)
	var eh_jog := a.tipo == "jog"
	var disp: float = inf["disp"] + (0.0 if eh_jog else 0.05)
	var n_balas: int = inf["balas"]
	for i in n_balas:
		var b := Bala.new()
		b.pos = boca
		b.ant = boca
		var ang := ang_base + randf_range(-disp, disp)
		var vel := VEL_BALA * (randf_range(0.85, 1.05) if n_balas > 1 else 1.0)
		b.vel = Vector2.from_angle(ang) * vel
		b.dono = "j" if eh_jog else "i"
		b.de = a
		b.arma = id
		b.letal = eh_jog and Personagens.LISTA[a.personagem]["tiro_letal"]
		b.vida = 0.35 if n_balas > 1 else 1.2
		balas.append(b)
	som.tocar(inf["som"], 0.0 if eh_jog else -3.0)
	var cap := Part.new()
	cap.pos = a.pos
	cap.vel = Vector2.from_angle(ang_base + PI / 2 + randf_range(-0.4, 0.4)) * randf_range(50, 90)
	cap.cor = Color("d9b44a")
	cap.vida = 0.4
	cap.gruda = true
	parts.append(cap)


func _golpe(a: Ator, punho: bool) -> void:
	var alcance := 15.0
	var arco := 1.2
	var cad := 0.23
	if not punho:
		var inf := Armas.info(a.arma["id"])
		alcance = inf["alcance"]
		arco = inf["arco"]
		cad = inf["cad"]
	a.cd = cad
	_balancar(a, _pers(a) + ("/soco" if punho else "/golpe_" + a.arma["id"]))
	_som("swing", -6.0)
	var acertou := ""
	for ini in inimigos:
		if ini.morto or ini.derrotado or (gente.intocavel(ini) and ini.caido > 0.0):
			continue
		var onde: Vector2 = polvo.ponto_perto(ini, a.pos)
		var d: Vector2 = onde - a.pos
		if d.length() > alcance + ini.r:
			continue
		if absf(angle_difference(a.ang, d.angle())) > arco / 2.0 and d.length() > ini.r + 3.0:
			continue
		if not visao(a.pos, onde):
			continue
		var dir := d.normalized()
		if _acertar(ini, 1 if punho else 3, dir, "golpe", a.arma.get("id", ""), onde):
			acertou = "soco" if punho else "golpe"
			_som(acertou)
		elif punho:
			if ini.caido > 0.0:
				continue
			acertou = "soco"
			_derrubar(ini, dir, 170.0)
			_som("soco")
			_texto(ini.pos + Vector2(0, -10), "PÁF!", Color("ffd23f"), 0.5, 23)
			_pontuar(100, ini.pos, false)
		else:
			acertou = "golpe"
			_som("golpe")
			_matar(ini, dir, "golpe", a.arma["id"])
		if punho:
			break
	if telao.has_area() and not gente.telao_quebrado and telao.grow(alcance * 0.7).has_point(a.pos + Vector2.from_angle(a.ang) * 6.0):
		gente.quebrar_telao()
		acertou = "golpe"
	if not punho:
		for j: Ator in jogadores:
			if j == a or not j.vivo:
				continue
			var d: Vector2 = j.pos - a.pos
			if d.length() <= alcance + j.r and (absf(angle_difference(a.ang, d.angle())) <= arco / 2.0 \
					or d.length() <= j.r + 3.0) and visao(a.pos, j.pos):
				acertou = "golpe"
				_som("golpe")
				_matar_jogador(j, d.normalized(), "golpe", a.arma["id"])
	if acertou != "":
		var pesado: bool = not punho and a.arma["id"] == "marreta"
		congela = maxf(congela, HITSTOP[acertou])
		tremor = maxf(tremor, 6.0 if pesado else (2.0 if punho else 3.0))


## Quem não morre num golpe só tem regra própria; false = morre como qualquer capanga.
func _acertar(ini: Ator, dano: int, dir: Vector2, causa: String, arma: String, onde: Vector2, letal := false) -> bool:
	match ini.tipo:
		"polvo", "braco":
			polvo.ferir(ini, dano, dir, onde, letal)
		"rian":
			if arma == "" and causa == "golpe":
				_texto(ini.pos + Vector2(0, -26), "NEM SENTIU", Color.WHITE, 0.6, 19)
			else:
				gente.ferir_rian(ini, dir, causa, arma)
		"cliente", "executivo":
			gente.cair(ini, dir)
		_:
			return false
	return true


## Qual corpo fica no chão: depende da arma que matou (bala de doze, outra bala, lâmina ou pancada).
func _variante_morte(causa: String, arma: String) -> String:
	var inf := Armas.info(arma)
	if inf.get("tipo", "") == "fogo" and causa in ["bala", "execucao"]:
		return "escopeta" if arma == "doze" else "tiro"
	if inf.get("corta", false):
		return "corte"
	return "pancada"


func _matar(ini: Ator, dir: Vector2, causa: String, arma: String) -> void:
	if ini.morto:
		return
	ini.morto = true
	ini.morte = _variante_morte(causa, arma)
	ini.t_chao = 0.0
	ini.caido = 0.0
	ini.derrotado = false
	ini.vel = dir * (140.0 if causa == "bala" else 90.0)
	ini.ang = dir.angle()
	_soltar_arma(ini, dir)
	_sangue(ini.pos, dir, 22 if causa != "bala" else 16, ini.tipo == "polvo")
	_som("splat", -2.0)
	var base := 300
	var rot := ""
	match causa:
		"bala":
			congela = maxf(congela, HITSTOP["tiro"])
			tremor = maxf(tremor, 1.5)
		"golpe":
			base = 400
		"execucao":
			base = 600
			rot = "EXECUÇÃO"
		"arremesso":
			base = 500
			congela = maxf(congela, HITSTOP["arremesso"])
			tremor = maxf(tremor, 2.5)
	if ini.tipo == "polvo":
		base = 5000
		rot = "POLVO"
		polvo.morreu(ini)
	elif ini.tipo == "rian":
		base = 1500
		rot = "RIAN BANIDO"
	_pontuar(base, ini.pos, true, rot)
	_texto(ini.pos + Vector2(0, -15), ["POW!", "BLAM!", "TUM!", "CRACK!", "SPLAT!"].pick_random(), Color("ff5a3c"), 0.5, 28)


func _derrubar(ini: Ator, dir: Vector2, forca: float) -> void:
	if ini.morto or ini.tipo in PESADOS:
		return
	if ini.tipo == "lol":
		ini.modo = 1.0
	ini.caido = 2.6
	ini.t_chao = 0.0
	ini.vel = dir * forca
	ini.ataque = 0.0
	ini.estado = "alerta"
	ini.ultimo = _jog_perto(ini.pos).pos
	_soltar_arma(ini, dir)


func _soltar_arma(ini: Ator, dir: Vector2) -> void:
	if ini.arma.is_empty():
		return
	var it := Item.new()
	it.pos = ini.pos
	it.arma = ini.arma
	var inf := Armas.info(it.arma["id"])
	if inf["tipo"] == "fogo":
		var cheio: int = inf["mun"]
		it.arma["mun"] = randi_range(int(cheio * 0.4), cheio)
	it.vel = dir.rotated(randf_range(-0.8, 0.8)) * randf_range(40, 90)
	it.giro = randf() * TAU
	itens.append(it)
	ini.arma = {}


func _matar_jogador(j: Ator, dir: Vector2, causa: String, arma: String) -> void:
	if not j.vivo or modo_teste:
		return
	j.vivo = false
	j.morte = _variante_morte(causa, arma)
	j.t_chao = 0.0
	j.ang = dir.angle()
	j.vel = dir * 160.0
	j.execucao = {}
	_sangue(j.pos, dir, 26)
	_poca(j.pos + dir * 10.0, 15.0)
	_som("splat")
	_som("morte", -4.0)
	lento = 0.25
	tremor = 6.0
	morto_t = 0.0
	combo = 0
	if jogadores.size() > 1:
		_jogador_caiu(j)


func _pontuar(base: int, onde: Vector2, abate: bool, rotulo := "") -> void:
	var valor := base
	if abate:
		combo = combo + 1 if combo_t > 0.0 else 1
		combo_t = COMBO_JANELA
		combo_max = maxi(combo_max, combo)
		valor = base + (combo - 1) * 150
	pontos_andar += valor
	var txt := "+%d" % valor
	if rotulo != "":
		txt = rotulo + " " + txt
	_texto(onde + Vector2(0, 9), txt, Color.WHITE, 0.9, 19)


func _ruido(onde: Vector2, raio: float) -> void:
	var r2 := raio * raio
	for ini: Ator in inimigos:
		if ini.tipo != "capanga" or ini.morto or ini.caido > 0.0 or ini.estado == "alerta":
			continue
		if ini.pos.distance_squared_to(onde) < r2:
			ini.estado = "investigar"
			ini.ultimo = onde
			ini.caminho_t = 0.0


# ---------------------------------------------------------------- inimigos

func _pode_ver(ini: Ator, j: Ator) -> bool:
	if not j.vivo:
		return false
	var d := j.pos - ini.pos
	var d2 := d.length_squared()
	if d2 > ALC_VISAO * ALC_VISAO:
		return false
	if ini.estado != "alerta" and d2 > 784.0 and absf(angle_difference(ini.ang, d.angle())) > 1.2:
		return false
	return visao(ini.pos, j.pos)


## O jogador que o inimigo enxerga (o mais perto, se vê os dois), ou null.
func _quem_ve(ini: Ator) -> Ator:
	var visto: Ator = null
	var md := INF
	for j: Ator in jogadores:
		var d := ini.pos.distance_squared_to(j.pos)
		if d < md and _pode_ver(ini, j):
			md = d
			visto = j
	return visto


## Quem o inimigo persegue: o último que viu, se ainda vivo; senão o vivo mais perto.
func _alvo_de(ini: Ator) -> Ator:
	if ini.alvo != null and ini.alvo.vivo and jogadores.has(ini.alvo):
		return ini.alvo
	return _jog_perto(ini.pos)


func _ia(ini: Ator, dt: float) -> void:
	ini.swing = maxf(0.0, ini.swing - dt)
	if ini.morto:
		_deslizar_corpo(ini, dt)
		return
	if ini.caido > 0.0:
		ini.caido -= dt
		ini.vel *= exp(-dt * 7.0)
		ini.pos = _mover(ini.pos, ini.vel * dt, ini.r)
		if ini.caido <= 0.0:
			ini.estado = "alerta"
			ini.ultimo = _alvo_de(ini).pos
			ini.reacao = 0.45
			ini.alvo_item = _item_perto(ini.pos, 110.0) if ini.tipo == "capanga" else null
		return
	ini.cd -= dt
	var visto := _quem_ve(ini)
	var ve := visto != null
	if ve:
		ini.alvo = visto
		if ini.estado != "alerta":
			ini.reacao = randf_range(0.2, 0.28) if ini.tipo == "lol" else randf_range(0.45, 0.65)
			_texto(ini.pos + Vector2(0, -12), "!", Color("ff3c3c"), 0.5, 23)
			_som("alerta", -10.0)
		elif ini.perdeu > 0.5:
			ini.reacao = maxf(ini.reacao, 0.16)
		ini.estado = "alerta"
		ini.ultimo = visto.pos
		ini.perdeu = 0.0
	else:
		ini.perdeu += dt
	match ini.estado:
		"parado":
			ini.giro_t -= dt
			if ini.giro_t <= 0.0:
				ini.giro_t = randf_range(2.5, 5.0)
				ini.ang += randf_range(-1.2, 1.2)
			ini.vel = Vector2.ZERO
		"patrulha":
			var frente := ini.pos + Vector2.from_angle(ini.ang) * 12.0
			if _eh_solido_em(frente) or tile_em(frente) == "D":
				ini.ang = snappedf(ini.ang + [PI / 2, -PI / 2, PI].pick_random(), PI / 2)
			ini.vel = Vector2.from_angle(ini.ang) * 38.0
		"investigar":
			if _andar_ate(ini, ini.ultimo, 85.0, dt):
				ini.estado = "procura"
				ini.procura_t = 2.5
		"procura":
			ini.vel = Vector2.ZERO
			ini.procura_t -= dt
			ini.ang += dt * 2.2
			if ini.procura_t <= 0.0:
				ini.estado = "patrulha"
		"alerta":
			_combate(ini, ve, dt)
	var ant := ini.pos
	ini.pos = _mover(ini.pos, ini.vel * dt, ini.r)
	_empurrar_portas(ini, dt)
	ini.passo += (ini.pos - ant).length()


func _combate(ini: Ator, ve: bool, dt: float) -> void:
	var presa := _alvo_de(ini)
	var d := presa.pos - ini.pos
	var dist := d.length()
	var de_fogo: bool = not ini.arma.is_empty() and Armas.info(ini.arma["id"])["tipo"] == "fogo"
	if ini.arma.is_empty() and ini.alvo_item != null:
		if not itens.has(ini.alvo_item) or ini.alvo_item.voando:
			ini.alvo_item = null
		else:
			if _andar_ate(ini, ini.alvo_item.pos, 100.0, dt) or ini.pos.distance_to(ini.alvo_item.pos) < 8.0:
				ini.arma = ini.alvo_item.arma
				itens.erase(ini.alvo_item)
				ini.alvo_item = null
				ini.reacao = maxf(ini.reacao, 0.3)
			return
	if de_fogo:
		if ve:
			_virar(ini, d.angle(), 9.0, dt)
			ini.reacao -= dt
			ini.vel = d.normalized() * 40.0 if dist > 130.0 else Vector2.ZERO
			if ini.reacao <= 0.0 and ini.cd <= 0.0 and absf(angle_difference(ini.ang, d.angle())) < 0.25:
				var inf := Armas.info(ini.arma["id"])
				_atirar(ini)
				if inf["auto"]:
					ini.rajada += 1
					if ini.rajada >= 4:
						ini.rajada = 0
						ini.cd = 0.65
					else:
						ini.cd = inf["cad"] * 1.6
				else:
					ini.cd = inf["cad"] * 2.6 + 0.15
		elif _andar_ate(ini, ini.ultimo, 95.0, dt) and ini.perdeu > 1.5:
			ini.estado = "procura"
			ini.procura_t = 2.0
		return
	var vel := 108.0
	if ini.tipo == "lol":
		vel = 122.0
	elif ini.arma.is_empty():
		vel = 100.0
	var alcance := ini.r + presa.r + 10.0
	if ini.ataque > 0.0:
		ini.ataque -= dt
		ini.vel = ini.vel.lerp(Vector2.ZERO, minf(1.0, dt * 10.0))
		_virar(ini, d.angle(), 6.0, dt)
		if ini.ataque <= 0.0:
			var id: String = ini.arma.get("id", "")
			_balancar(ini, _pers(ini) + ("/golpe_" + id if id != "" else "/soco"))
			ini.cd = 0.5
			_som("swing", -6.0)
			if dist < alcance + 4.0 and absf(angle_difference(ini.ang, d.angle())) < 1.3 and visao(ini.pos, presa.pos):
				_som("golpe")
				_matar_jogador(presa, d.normalized(), "golpe", id)
		return
	if ve and dist < alcance and ini.cd <= 0.0:
		ini.ataque = 0.2 if ini.tipo == "lol" else 0.17
		ini.ataque_dur = ini.ataque
		return
	var alvo := presa.pos if ve else ini.ultimo
	if _andar_ate(ini, alvo, vel, dt) and not ve and ini.perdeu > 1.5:
		ini.estado = "procura"
		ini.procura_t = 2.0


func _deslizar_corpo(ini: Ator, dt: float) -> void:
	if ini.assado and ini.vel.length_squared() < 0.01:
		ini.vel = Vector2.ZERO
		return
	ini.vel *= exp(-dt * 6.0)
	ini.pos = _mover(ini.pos, ini.vel * dt, 4.0)
	var v2 := ini.vel.length_squared()
	if v2 > 900.0:
		_borrao(ini.pos + Vector2(randf_range(-2, 2), randf_range(-2, 2)), randf_range(1.5, 3.0))
	elif v2 < 25.0 and not ini.assado:
		ini.assado = true
		var rumo := Vector2.from_angle(ini.ang)
		_poca(ini.pos + rumo * randf_range(9.0, 13.0), randf_range(14.0, 19.0) + ini.r - 5.5)
		for k in 2:
			_poca(ini.pos + rumo.rotated(randf_range(-1.6, 1.6)) * randf_range(17.0, 25.0), randf_range(4.0, 8.0))


func _virar(a: Ator, alvo: float, vel: float, dt: float) -> void:
	var dif := angle_difference(a.ang, alvo)
	a.ang += clampf(dif, -vel * dt, vel * dt)


func _andar_ate(a: Ator, alvo: Vector2, vel: float, dt: float) -> bool:
	if a.pos.distance_squared_to(alvo) < 36.0:
		a.vel = Vector2.ZERO
		return true
	var prox := alvo
	if not _caminho_livre(a.pos, alvo, a.r):
		a.caminho_t -= dt
		if a.caminho_t <= 0.0 or a.caminho.is_empty():
			a.caminho_t = 0.3
			var de := Vector2i(floori(a.pos.x / T), floori(a.pos.y / T))
			var ate := Vector2i(floori(alvo.x / T), floori(alvo.y / T))
			if astar.is_in_boundsv(de) and astar.is_in_boundsv(ate) and not astar.is_point_solid(ate):
				a.caminho = astar.get_point_path(de, ate, true)
			else:
				a.caminho = PackedVector2Array()
		while a.caminho.size() > 1 and a.pos.distance_squared_to(a.caminho[0]) < 49.0:
			a.caminho.remove_at(0)
		if a.caminho.size() > 0:
			prox = a.caminho[0]
	var dir := (prox - a.pos).normalized()
	a.vel = a.vel.lerp(dir * vel, 0.5)
	_virar(a, dir.angle(), 10.0, dt)
	return false


func _caminho_livre(a: Vector2, b: Vector2, r: float) -> bool:
	var dx := b.x - a.x
	var dy := b.y - a.y
	var dist := sqrt(dx * dx + dy * dy)
	var n := int(dist / 6.0) + 1
	var inv_n := 1.0 / n
	var sx := dx * inv_n
	var sy := dy * inv_n
	var lx := 0.0
	var ly := 0.0
	if dist > 0.0:
		var k := r / dist
		lx = -dy * k
		ly = dx * k
	var px := a.x
	var py := a.y
	var inv_t := 1.0 / T
	var gw := w
	var gh := h
	var sol := _solido_grid
	for i in n:
		px += sx
		py += sy
		var x1 := floori((px + lx) * inv_t)
		var y1 := floori((py + ly) * inv_t)
		if x1 < 0 or y1 < 0 or x1 >= gw or y1 >= gh or sol[y1 * gw + x1] == 1:
			return false
		var x2 := floori((px - lx) * inv_t)
		var y2 := floori((py - ly) * inv_t)
		if x2 < 0 or y2 < 0 or x2 >= gw or y2 >= gh or sol[y2 * gw + x2] == 1:
			return false
	return true


func _item_perto(onde: Vector2, raio: float):
	var melhor = null
	var md2 := raio * raio
	for it: Item in itens:
		if it.voando:
			continue
		var d2 := it.pos.distance_squared_to(onde)
		if d2 < md2:
			md2 = d2
			melhor = it
	return melhor


func _separar() -> void:
	_vivos_sep.clear()
	for ini: Ator in inimigos:
		if not ini.morto and ini.caido <= 0.0 and not (ini.tipo in ["polvo", "braco"]):
			_vivos_sep.append(ini)
	var nv := _vivos_sep.size()
	for i in nv:
		var a: Ator = _vivos_sep[i]
		for j in range(i + 1, nv):
			var b: Ator = _vivos_sep[j]
			var d := b.pos - a.pos
			var lim := a.r + b.r
			var d2 := d.length_squared()
			if d2 < lim * lim and d2 > 0.0001:
				var dl := sqrt(d2)
				var emp := d * ((lim - dl) * 0.5 / dl)
				a.pos = _mover(a.pos, -emp, a.r)
				b.pos = _mover(b.pos, emp, b.r)


# ---------------------------------------------------------------- física simples

func _mover(p: Vector2, delta: Vector2, r: float) -> Vector2:
	var d2 := delta.length_squared()
	if d2 <= 16.0:
		return _sair_das_paredes(p + delta, r)
	var n := int(sqrt(d2) / 4.0) + 1
	var passo_d := delta / n
	for i in n:
		p = _sair_das_paredes(p + passo_d, r)
	return p


func _sair_das_paredes(p: Vector2, r: float) -> Vector2:
	var r2 := r * r
	var inv_t := 1.0 / T
	var gw := w
	var gh := h
	var sol := _solido_grid
	for _volta in 2:
		var x0 := floori((p.x - r) * inv_t)
		var x1 := floori((p.x + r) * inv_t)
		var y0 := floori((p.y - r) * inv_t)
		var y1 := floori((p.y + r) * inv_t)
		var moveu := false
		for cy in range(y0, y1 + 1):
			var fora_y := cy < 0 or cy >= gh
			var row := cy * gw
			var ty0 := cy * T
			var ty1 := ty0 + T
			for cx in range(x0, x1 + 1):
				if not (fora_y or cx < 0 or cx >= gw or sol[row + cx] == 1):
					continue
				var tx0 := cx * T
				var qx := clampf(p.x, tx0, tx0 + T)
				var qy := clampf(p.y, ty0, ty1)
				var dx := p.x - qx
				var dy := p.y - qy
				var d2 := dx * dx + dy * dy
				if d2 < r2:
					moveu = true
					if d2 < 0.000001:
						p.y -= r
					else:
						var dl := sqrt(d2)
						var k := (r - dl) / dl
						p.x += dx * k
						p.y += dy * k
		if not moveu:
			break
	return p


func _empurrar_portas(a: Ator, dt: float) -> void:
	var lim := a.r + 1.5
	var lim2 := lim * lim
	var alcance_piv := 16.0 + lim + 1.0
	var alcance_piv2 := alcance_piv * alcance_piv
	for pt: Porta in portas:
		if a.pos.distance_squared_to(pt.piv) > alcance_piv2:
			continue
		var e := pt.fim
		var q := Geometry2D.get_closest_point_to_segment(a.pos, pt.piv, e)
		var d := a.pos - q
		var d2 := d.length_squared()
		if d2 >= lim2:
			continue
		var dl := sqrt(d2)
		var lado := signf((e - pt.piv).cross(a.pos - pt.piv))
		if lado == 0.0:
			lado = 1.0
		var braco := maxf(4.0, (q - pt.piv).length())
		var quer := -lado * (lim - dl) / braco * 1.2
		var novo: float = clampf(pt.a + quer, pt.a0 - PORTA_LIM, pt.a0 + PORTA_LIM)
		var feito: float = novo - pt.a
		pt.a = novo
		pt.fim = pt.piv + Vector2.from_angle(pt.a) * pt.tam
		if dt > 0.0 and a.vel.length_squared() > 400.0:
			var w_novo: float = feito / dt
			if absf(w_novo) > absf(pt.w):
				pt.w = w_novo
		var sobra := 1.0 - (absf(feito) / maxf(absf(quer), 0.0001))
		if dl > 0.001:
			a.pos += d / dl * (lim - dl) * clampf(0.25 + sobra, 0.0, 1.0)
			a.pos = _sair_das_paredes(a.pos, a.r)


func _portas(dt: float) -> void:
	var dec := exp(-dt * 4.5)
	for pt: Porta in portas:
		if absf(pt.w) < 0.05:
			pt.w = 0.0
			continue
		var ant_fim := pt.fim
		pt.a += pt.w * dt
		if pt.a > pt.a0 + PORTA_LIM or pt.a < pt.a0 - PORTA_LIM:
			pt.a = clampf(pt.a, pt.a0 - PORTA_LIM, pt.a0 + PORTA_LIM)
			pt.w = -pt.w * 0.3
			_som("porta", -10.0)
		pt.fim = pt.piv + Vector2.from_angle(pt.a) * pt.tam
		pt.w *= dec
		if absf(pt.w) * pt.tam > 80.0:  # velocidade da ponta da folha
			var fim := pt.fim
			for ini: Ator in inimigos:
				if ini.morto or ini.caido > 0.0 or ini.tipo in PESADOS:
					continue
				var q := Geometry2D.get_closest_point_to_segment(ini.pos, pt.piv, fim)
				var lim_i := ini.r + 2.0
				if ini.pos.distance_squared_to(q) < lim_i * lim_i:
					if gente.intocavel(ini):
						gente.cair(ini, (fim - ant_fim).normalized())
						continue
					_derrubar(ini, (fim - ant_fim).normalized(), 200.0)
					_som("porta")
					_som("soco")
					_texto(ini.pos + Vector2(0, -10), "PORTADA!", Color("ffd23f"), 0.7, 28)
					_pontuar(200, ini.pos, false)
					pt.w *= 0.4
					congela = maxf(congela, HITSTOP["porta"])
					tremor = maxf(tremor, 3.0)


# ---------------------------------------------------------------- itens, balas, partículas

func _itens(dt: float) -> void:
	var dec_voo := exp(-dt * 1.5)
	var dec_chao := exp(-dt * 6.0)
	for it: Item in itens:
		var v2 := it.vel.length_squared()
		if v2 < 1.0:
			it.vel = Vector2.ZERO
			it.voando = false
			continue
		var ant: Vector2 = it.pos
		it.pos += it.vel * dt
		if it.voando and not gente.telao_quebrado and telao.has_point(it.pos):
			gente.quebrar_telao()
		if _eh_solido_em(it.pos):
			it.pos = ant
			if _eh_solido_em(Vector2(ant.x + it.vel.x * dt, ant.y)):
				it.vel.x = -it.vel.x
			else:
				it.vel.y = -it.vel.y
			it.vel *= 0.35
			if it.voando:
				_som("impacto_parede", -6.0)
			it.voando = false
		v2 = it.vel.length_squared()
		it.giro += sqrt(v2) * dt * 0.12
		if it.voando:
			if v2 < 22500.0:
				it.voando = false
			else:
				for ini: Ator in inimigos:
					if ini.morto or ini == it.dono or (gente.intocavel(ini) and ini.caido > 0.0):
						continue
					var lim := ini.r + 3.0
					var onde: Vector2 = polvo.ponto_perto(ini, it.pos)
					if onde.distance_squared_to(it.pos) < lim * lim:
						var dir: Vector2 = it.vel.normalized()
						if _acertar(ini, 2, dir, "arremesso", it.arma["id"], onde):
							_som("soco")
						elif Armas.info(it.arma["id"]).get("corta", false):
							_matar(ini, dir, "arremesso", it.arma["id"])
						elif ini.caido <= 0.0:
							_derrubar(ini, dir, 160.0)
							_som("soco")
							_texto(ini.pos + Vector2(0, -10), "TOMA!", Color("ffd23f"), 0.5, 23)
							_pontuar(150, ini.pos, false)
						it.vel *= -0.25
						it.voando = false
						break
		it.vel *= dec_voo if it.voando else dec_chao


## Jogador atingido pela bala: inimiga acerta qualquer um; a de um jogador, só o parceiro (fogo amigo).
func _bala_em_jogador(b: Bala) -> Ator:
	for j: Ator in jogadores:
		if j.vivo and j != b.de and j.pos.distance_squared_to(b.pos) < j.r * j.r:
			return j
	return null


## cosmetico: no convidado do coop as balas só aparecem e param onde batem; quem acerta é o anfitrião.
func _balas(dt: float, cosmetico := false) -> void:
	if balas.is_empty():
		return
	var inv_t := 1.0 / T
	var gw := w
	var gh := h
	var opa := _opaco_grid
	var w_b := 0
	for bi in balas.size():
		var b: Bala = balas[bi]
		b.vida -= dt
		b.ant = b.pos
		var passo_b: Vector2 = b.vel * dt
		var n := int(passo_b.length() / 4.0) + 1
		var inc := passo_b / n
		for i in n:
			var ant: Vector2 = b.pos
			b.pos += inc
			var cx := floori(b.pos.x * inv_t)
			var cy := floori(b.pos.y * inv_t)
			if cx < 0 or cy < 0 or cx >= gw or cy >= gh or opa[cy * gw + cx] == 1:
				_faiscas(ant, 4)
				_som("impacto_parede", -14.0)
				b.morta = true
				break
			if grade[cy * gw + cx] == "v":
				_quebrar_vidro(b.pos)
			var bateu_porta := false
			for pt: Porta in portas:
				var dpx := b.pos.x - pt.piv.x
				var dpy := b.pos.y - pt.piv.y
				if dpx * dpx + dpy * dpy > 484.0:
					continue
				if Geometry2D.segment_intersects_segment(ant, b.pos, pt.piv, pt.fim) != null:
					bateu_porta = true
					break
			if bateu_porta:
				_faiscas(ant, 3)
				b.morta = true
				break
			var no_jog := _bala_em_jogador(b)
			if no_jog != null:
				if not cosmetico:
					_matar_jogador(no_jog, b.vel.normalized(), "bala", b.arma)
				b.morta = true
				break
			if b.dono == "j":
				if not cosmetico and not gente.telao_quebrado and telao.has_point(b.pos):
					gente.quebrar_telao()
					b.morta = true
					break
				var acertou := false
				for ini: Ator in inimigos:
					if ini.morto or (ini.derrotado and not b.letal) or (gente.intocavel(ini) and ini.caido > 0.0):
						continue
					var lim := ini.r + 1.0
					var onde: Vector2 = polvo.ponto_perto(ini, b.pos)
					if onde.distance_squared_to(b.pos) < lim * lim:
						var rumo := b.vel.normalized()
						if not cosmetico and not _acertar(ini, 1, rumo, "bala", b.arma, b.pos, b.letal):
							_matar(ini, rumo, "bala", b.arma)
						acertou = true
						break
				if acertou:
					b.morta = true
					break
		if b.vida <= 0.0:
			b.morta = true
		if not b.morta:
			balas[w_b] = b
			w_b += 1
	if w_b < balas.size():
		balas.resize(w_b)


func _quebrar_vidro(p: Vector2) -> void:
	var cx := floori(p.x / T)
	var cy := floori(p.y / T)
	if tile(cx, cy) != "v":
		return
	var idx := cy * w + cx
	grade[idx] = "."
	_solido_grid[idx] = 0
	var coord := Vector2i(cx, cy)
	astar.set_point_solid(coord, false)
	_vidros.erase(coord)
	_vidros_quebrados.append(coord)
	som.tocar("vidro", -4.0)
	_fx(["vidro", p])
	_ruido(p, 200.0)
	for i in 14:
		var pa := Part.new()
		pa.pos = Vector2(cx * T + randf() * T, cy * T + randf() * T)
		pa.vel = Vector2.from_angle(randf() * TAU) * randf_range(20, 90)
		pa.cor = Color("bfe6ff")
		pa.vida = randf_range(0.3, 0.6)
		pa.gruda = true
		parts.append(pa)


## roxo: tinta do Polvo em vez de sangue.
func _sangue(p: Vector2, dir: Vector2, n: int, roxo := false) -> void:
	_fx(["sangue", p, dir, n, roxo])
	for i in n:
		var pa := Part.new()
		pa.pos = p
		pa.vel = dir.rotated(randf_range(-0.7, 0.7)) * randf_range(30, 200)
		pa.cor = Color(randf_range(0.25, 0.6), 0.04, 0.7) if roxo else Color(randf_range(0.45, 0.7), 0.02, 0.05)
		pa.vida = randf_range(0.15, 0.45)
		pa.tam = randf_range(1.0, 2.0)
		pa.gruda = true
		parts.append(pa)
	_pintar_borrao(p, randf_range(4.0, 6.0), roxo)
	manchas.respingo(p, dir, n * 2, 52.0, roxo)


func _faiscas(p: Vector2, n: int) -> void:
	_fx(["faiscas", p, n])
	for i in n:
		var pa := Part.new()
		pa.pos = p
		pa.vel = Vector2.from_angle(randf() * TAU) * randf_range(40, 120)
		pa.cor = Color("ffe08a")
		pa.vida = randf_range(0.08, 0.2)
		parts.append(pa)


func _particulas(dt: float) -> void:
	if not parts.is_empty():
		var dec := exp(-dt * 8.0)
		var w_p := 0
		for i in parts.size():
			var pa: Part = parts[i]
			pa.vida -= dt
			pa.pos += pa.vel * dt
			pa.vel *= dec
			if pa.vida <= 0.0:
				if pa.gruda and not _eh_solido_em(pa.pos):
					manchas.ponto(pa.pos, pa.cor)
					if pa.tam > 1.4:
						manchas.ponto(pa.pos + Vector2.RIGHT, pa.cor)
						manchas.ponto(pa.pos + Vector2.DOWN, pa.cor)
			else:
				parts[w_p] = pa
				w_p += 1
		if w_p < parts.size():
			parts.resize(w_p)
	manchas.avancar(dt)


## Coop: o anfitrião guarda cada efeito visível para o convidado repetir.
func _fx(ev: Array) -> void:
	if rede_papel == "anfitriao":
		eventos.append(ev)


func _som(nome: String, vol := 0.0) -> void:
	som.tocar(nome, vol)
	_fx(["som", nome, vol])


func _poca(p: Vector2, raio: float, roxo := false) -> void:
	manchas.poca(p, raio, roxo)
	_fx(["poca", p, raio, roxo])


func _borrao(p: Vector2, raio: float, roxo := false) -> void:
	_pintar_borrao(p, raio, roxo)
	_fx(["borrao", p, raio, roxo])


func _pintar_borrao(p: Vector2, raio: float, roxo: bool) -> void:
	if roxo:
		manchas.borrao(p, raio, Manchas.TINTA_MEIO, Manchas.TINTA_FUNDO)
	else:
		manchas.borrao(p, raio)


## RIAN passa por cima da porta: a folha vira lasca.
func arrombar(k: int) -> void:
	var pt: Porta = portas[k]
	for i in 26:
		var pa := Part.new()
		pa.pos = pt.piv.lerp(pt.fim, randf())
		pa.vel = Vector2.from_angle(randf() * TAU) * randf_range(60, 320)
		pa.cor = Color(["b5622a", "7a3a1a", "f0a458"].pick_random())
		pa.vida = randf_range(0.3, 0.7)
		pa.tam = randf_range(1.5, 3.0)
		pa.gruda = true
		parts.append(pa)
	portas.remove_at(k)
	tremor = maxf(tremor, 5.0)
	_som("slam")
	_fx(["porta", k])


func _texto(p: Vector2, txt: String, cor: Color, vida: float, tam: int) -> void:
	_fx(["texto", p, txt, cor, vida, tam])
	var t := Texto.new()
	t.pos = p
	t.txt = txt
	t.cor = cor
	t.vida = vida
	t.vida0 = vida
	t.tam = tam
	t.ang = randf_range(-0.14, 0.14)
	textos.append(t)


# ---------------------------------------------------------------- coop

func _jogador_caiu(j: Ator) -> void:
	if _algum_vivo() and resgate_t <= 0.0:
		resgate_t = RESGATE
	_texto(j.pos + Vector2(0, -16), "P%d CAIU!" % (jogadores.find(j) + 1), Color("ff5a3c"), 1.5, 28)


## Um caído: o vivo tem RESGATE segundos para chegar à próxima subfase (no chefe, para matá-lo) e o
## parceiro revive; se o tempo acaba, ataque cardíaco. Os dois caídos: recomeça a subfase.
func _regras_coop(dt: float) -> void:
	var vivo: Ator = null
	var caido: Ator = null
	for j: Ator in jogadores:
		if j.vivo:
			vivo = j
		else:
			caido = j
	if vivo == null:
		if tela != "morto":
			tela = "morto"
			morto_t = 0.0
		morto_t += dt
		if morto_t > 2.5:
			_reiniciar()
		return
	if caido == null:
		resgate_t = 0.0
		veias = move_toward(veias, 0.0, dt * 2.0)
		return
	if _chefe_morto():
		_reviver(caido, vivo)
		return
	resgate_t -= dt
	veias = clampf(1.0 - resgate_t / RESGATE, 0.0, 1.0)
	if resgate_t <= 0.0:
		_texto(vivo.pos + Vector2(0, -18), "ATAQUE CARDÍACO!", Color("ff2e88"), 2.5, 33)
		_matar_jogador(vivo, Vector2.from_angle(vivo.ang + PI), "coracao", "")


func _chefe_morto() -> bool:
	for ini: Ator in inimigos:
		if ini.tipo == "polvo":
			return ini.morto
	return false


func _reviver(j: Ator, perto_de: Ator) -> void:
	j.vivo = true
	j.pos = _lugar_perto(perto_de.pos)
	j.vel = Vector2.ZERO
	j.arma = {}
	j.execucao = {}
	j.cd = 0.0
	j.swing = 0.0
	j.t_chao = 0.0
	resgate_t = 0.0
	_som("pegar")
	_texto(j.pos + Vector2(0, -16), "DE VOLTA!", Color("4df3ff"), 1.5, 28)


## O anfitrião confere a posição que o convidado diz ter: aceita se é perto e sem parede no meio;
## senão anda com a entrada dele e o próximo retrato corrige o convidado.
func _conferir_posicao(j: Ator, e: Dictionary, dt: float) -> void:
	var quer: Vector2 = e["pos"]
	if j.pos.distance_to(quer) < 48.0 and _caminho_livre(j.pos, quer, 2.0):
		j.vel = e["vel"]
		j.pos = _sair_das_paredes(quer, j.r)
	else:
		var alvo: Vector2 = e["mov"] * VEL_JOG
		j.vel = j.vel.move_toward(alvo, (FREIO_JOG if alvo == Vector2.ZERO else ACEL_JOG) * dt)
		j.pos = _mover(j.pos, j.vel * dt, j.r)


## Volta ao jogo solo (fim da sala ou queda da conexão).
func sair_do_coop() -> void:
	rede.sair()
	rede_papel = ""
	eu = 0
	escolhidos = ["degustador"]
	eventos.clear()
	pausado = false
	carregar_andar(0)
	tela = "titulo"


# ---------------------------------------------------------------- andar

## Ainda precisa cair para o andar ficar limpo? (os braços contam junto com o Polvo)
func falta(ini: Ator) -> bool:
	return not ini.morto and ini.tipo != "braco" and gente.conta(ini)


func vivos_restantes() -> int:
	var n := 0
	for ini in inimigos:
		if falta(ini):
			n += 1
	return n


func _checar_limpo(dt: float) -> void:
	if limpo:
		limpo_t += dt
		return
	if vivos_restantes() == 0 and _algum_vivo():
		limpo = true
		limpo_t = 0.0
		_som("limpo")


func _concluir_andar() -> void:
	pontos_total += pontos_andar
	resumo.append({"nome": Mapas.ANDARES[andar]["nome"], "pontos": pontos_andar, "tempo": tempo_andar})
	if andar + 1 < Mapas.ANDARES.size():
		carregar_andar(andar + 1)
		_comecar_intro()
	else:
		tela = "resultado"
		morto_t = 0.0


func nota() -> String:
	var p := pontos_total
	if p >= 90000:
		return "S"
	if p >= 70000:
		return "A"
	if p >= 50000:
		return "B"
	if p >= 30000:
		return "C"
	return "D"


# ---------------------------------------------------------------- visão

func visao(a: Vector2, b: Vector2) -> bool:
	var dx := b.x - a.x
	var dy := b.y - a.y
	var n := int(sqrt(dx * dx + dy * dy) / 4.0) + 1
	var inv_n := 1.0 / n
	var sx := dx * inv_n
	var sy := dy * inv_n
	var px := a.x
	var py := a.y
	var inv_t := 1.0 / T
	var gw := w
	var gh := h
	var opa := _opaco_grid
	for i in range(1, n):
		px += sx
		py += sy
		var cx := floori(px * inv_t)
		var cy := floori(py * inv_t)
		if cx < 0 or cy < 0 or cx >= gw or cy >= gh or opa[cy * gw + cx] == 1:
			return false
	var min_x := minf(a.x, b.x) - 16.0
	var max_x := maxf(a.x, b.x) + 16.0
	var min_y := minf(a.y, b.y) - 16.0
	var max_y := maxf(a.y, b.y) + 16.0
	for pt: Porta in portas:
		var piv := pt.piv
		if piv.x < min_x or piv.x > max_x or piv.y < min_y or piv.y > max_y:
			continue
		if Geometry2D.segment_intersects_segment(a, b, piv, pt.fim) != null:
			return false
	return true


# ---------------------------------------------------------------- câmera e desenho

func _atualizar_camera(dt: float) -> void:
	if jog == null:
		return
	var foco := jog
	if not jog.vivo:  # coop: caído, acompanho o parceiro
		for j: Ator in jogadores:
			if j.vivo:
				foco = j
	var mira := get_global_mouse_position()
	var olhar: bool = ent.get("olhar", false)
	var fator := 0.42 if olhar else 0.12
	var desvio := ((mira - foco.pos) * fator).limit_length(160.0 if olhar else 56.0)
	olhar_cam = olhar_cam.lerp(desvio, 1.0 - exp(-dt * 18.0))
	cam.position = foco.pos + olhar_cam
	if fora.texture != null:
		# a cidade fica longe: anda menos que o prédio
		fora.position = cam.position
		fora.region_rect = Rect2((cam.position * 0.35).round() - Vector2(320, 200), Vector2(640, 400))
	var lateral := foco.vel.x / VEL_JOG
	cam.rotation = lerpf(cam.rotation, sin(tempo * 0.55) * 0.025 + lateral * 0.012, 1.0 - exp(-dt * 3.0))
	cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * tremor
	tremor *= exp(-dt * 18.0)
	flash = maxf(0.0, flash - dt)
	var na_tela := get_viewport().get_canvas_transform() * foco.pos
	acabamento.set_shader_parameter("luz", na_tela / get_viewport_rect().size)
	acabamento.set_shader_parameter("veias", veias)


func _draw() -> void:
	var cx := cam.position.x
	var cy := cam.position.y
	const MARGEM_X := 340.0
	const MARGEM_Y := 240.0
	for pt: Porta in portas:
		if absf(pt.piv.x - cx) <= MARGEM_X and absf(pt.piv.y - cy) <= MARGEM_Y:
			_desenhar_batente(pt)
	var desenhou_vidro_tema := false
	for v: Vector2i in _vidros:
		if absf(v.x * T - cx) > MARGEM_X or absf(v.y * T - cy) > MARGEM_Y:
			continue
		_desenhar_vidro(v.x, v.y)
		if arte_vidro != null:
			desenhou_vidro_tema = true
	if desenhou_vidro_tema:
		draw_set_transform_matrix(Transform2D.IDENTITY)
	if limpo and absf(saida.x - cx) <= MARGEM_X and absf(saida.y - cy) <= MARGEM_Y:
		var pulso := 0.5 + 0.5 * sin(tempo * 6.0)
		for k in 2:
			var lado := 8.0 + pulso * 3.0 + k * 4.0
			draw_set_transform(saida, tempo * (1.5 - k * 2.6))
			draw_rect(Rect2(-lado, -lado, lado * 2.0, lado * 2.0), Color(1.0, 0.82, 0.25, 0.75 - k * 0.35), false, 1.5)
	gente.desenhar_chao()
	polvo.desenhar()
	_deitados.clear()
	_em_pe.clear()
	for ini: Ator in inimigos:
		if ini.tipo in ["polvo", "braco"]:
			continue
		if absf(ini.pos.x - cx) > MARGEM_X or absf(ini.pos.y - cy) > MARGEM_Y:
			continue
		_preparar_draw_ator(ini)
		if ini._draw_em_pe:
			_em_pe.append(ini)
		else:
			_deitados.append(ini)
	for j: Ator in jogadores:
		_preparar_draw_ator(j)
		if j.vivo:
			_em_pe.append(j)
		else:
			_deitados.append(j)
	var sombra_chao := SOMBRA / 3.0
	na_sombra = true
	for it: Item in itens:
		if absf(it.pos.x - cx) > MARGEM_X or absf(it.pos.y - cy) > MARGEM_Y:
			continue
		_desenhar_arma_chao(it, sombra_chao)
	for a: Ator in _deitados:
		_sprite(a._draw_chave, a._draw_q, a.pos + sombra_chao, a._draw_ang, a._draw_prender)
	for a: Ator in _em_pe:
		if not gente.desenhar(a, true):
			_sprite(a._draw_chave, a._draw_q, a.pos + SOMBRA, a._draw_ang, a._draw_prender)
	na_sombra = false
	for it: Item in itens:
		if absf(it.pos.x - cx) > MARGEM_X or absf(it.pos.y - cy) > MARGEM_Y:
			continue
		_desenhar_arma_chao(it)
	for a: Ator in _deitados:
		_desenhar_ator_corpo(a)
	for a: Ator in _em_pe:
		if not gente.desenhar(a, false):
			_desenhar_ator_corpo(a)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for pt: Porta in portas:
		if absf(pt.piv.x - cx) <= MARGEM_X and absf(pt.piv.y - cy) <= MARGEM_Y:
			_desenhar_folha(pt)
	for b: Bala in balas:
		if absf(b.pos.x - cx) > MARGEM_X or absf(b.pos.y - cy) > MARGEM_Y:
			continue
		var rumo: Vector2 = b.vel.normalized()
		draw_line(b.ant - rumo * 8.0, b.pos, Color(1.0, 0.5, 0.1, 0.4), 2.5)
		draw_line(b.ant, b.pos, Color(1.0, 0.97, 0.75), 1.0)
	for pa: Part in parts:
		if absf(pa.pos.x - cx) > MARGEM_X or absf(pa.pos.y - cy) > MARGEM_Y:
			continue
		var meio_t := Vector2(pa.tam * 0.5, 0.0)
		draw_line(pa.pos - pa.vel * 0.025 - meio_t, pa.pos + meio_t, pa.cor, pa.tam)
	if flash > 0.0 and flash_de != null and flash_de.vivo:
		var boca := flash_de.pos + Vector2.from_angle(flash_de.ang) * 15.0
		_estrela(boca, flash_de.ang, 9.0, Color(1.0, 0.55, 0.1, 0.9))
		_estrela(boca, flash_de.ang, 5.0, Color(1.0, 0.95, 0.7))


## Clarão do cano: estrela mais comprida para a frente.
func _estrela(centro: Vector2, ang: float, raio: float, cor: Color) -> void:
	if _pontas_estrela.size() != 12:
		_pontas_estrela.resize(12)
	for k in 12:
		var r := raio * (1.0 if (k & 1) == 0 else 0.35) * (1.6 if k == 0 else 1.0)
		_pontas_estrela[k] = centro + Vector2.from_angle(ang + k * TAU / 12.0) * r
	draw_colored_polygon(_pontas_estrela, cor)


## Soleira e os dois batentes; ficam parados enquanto a folha gira.
func _desenhar_batente(pt: Porta) -> void:
	draw_set_transform(pt.piv, pt.a0)
	draw_rect(Rect2(0, -8, pt.tam, 16), Color("2a1a14"))
	draw_rect(Rect2(0, -7, pt.tam, 14), Color("4a2f20"))
	for y in [-3, 2]:
		draw_rect(Rect2(0, y, pt.tam, 1), Color("2a1a14"))
	for x in [-4.0, pt.tam - 1.0]:
		draw_rect(Rect2(x, -10, 5, 20), Color.BLACK)
		draw_rect(Rect2(x + 1, -9, 3, 18), Color("e9dcc0"))
		draw_rect(Rect2(x + 3, -9, 1, 18), Color("a8916c"))
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Folha de madeira vista de cima, com almofadas, dobradiça e maçaneta dos dois lados.
func _desenhar_folha(pt: Porta) -> void:
	var l := pt.tam - 1.0
	draw_set_transform(pt.piv + SOMBRA, pt.a)
	draw_rect(Rect2(0, -3, l, 6), Color(0, 0, 0, 0.4))
	draw_set_transform(pt.piv, pt.a)
	draw_rect(Rect2(l - 7, -6, 4, 12), Color.BLACK)
	draw_rect(Rect2(l - 6, -5, 2, 10), Color("ffd23f"))
	draw_rect(Rect2(0, -3.5, l, 7), Color.BLACK)
	draw_rect(Rect2(1, -2.5, l - 2, 5), Color("b5622a"))
	draw_rect(Rect2(1, -2.5, l - 2, 1), Color("f0a458"))
	draw_rect(Rect2(1, 1.5, l - 2, 1), Color("7a3a1a"))
	for x in [4.0, 14.0]:
		draw_rect(Rect2(x, -0.5, 8, 1), Color("7a3a1a"))
	draw_rect(Rect2(-2, -3, 5, 6), Color.BLACK)
	draw_rect(Rect2(-1, -2, 3, 4), Color("c9ced8"))
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Meia porta-vidro do tema (16x8), saindo de "de" no rumo "ang"; "trecho" escolhe a metade.
func _folha_de_vidro(de: Vector2, ang: float, trecho: float) -> void:
	var alt := float(arte_vidro.get_height())
	var regiao := Rect2(trecho * T, 0, T, alt)
	var destino := Rect2(0, -alt / 2.0, T, alt)
	draw_set_transform(de + SOMBRA, ang)
	draw_texture_rect_region(arte_vidro, destino, regiao, Color(0, 0, 0, 0.4))
	draw_set_transform(de, ang)
	draw_texture_rect_region(arte_vidro, destino, regiao)


func _desenhar_vidro(x: int, y: int) -> void:
	var horiz := _eh_solido(x - 1, y) or _eh_solido(x + 1, y)
	if arte_vidro != null:
		if horiz:
			_folha_de_vidro(Vector2(x * T, y * T + T / 2), 0.0, x & 1)
		else:
			_folha_de_vidro(Vector2(x * T + T / 2, y * T), PI / 2, y & 1)
		return
	var r := Rect2(x * T, y * T + 5, T, 6) if horiz else Rect2(x * T + 5, y * T, 6, T)
	var meio := Vector2(0, 1) if horiz else Vector2(1, 0)
	var ao_longo := Vector2(1, 0) if horiz else Vector2(0, 1)
	draw_rect(Rect2(r.position + SOMBRA, r.size), Color(0, 0, 0, 0.3))
	draw_rect(r, Color.BLACK)
	draw_rect(Rect2(r.position + meio, r.size - meio * 2.0), Color(0.35, 0.72, 0.9, 0.85))
	draw_line(r.position + meio * 2.0 + ao_longo * 3.0, r.position + meio * 2.0 + ao_longo * 9.0, Color(0.9, 1.0, 1.0), 1.0)


func _desenhar_arma_chao(it: Item, desvio := Vector2.ZERO) -> void:
	_sprite("armas/" + it.arma["id"], 0, it.pos + desvio, it.giro, false, ESCALA_ARMA_CHAO)


func _preparar_draw_ator(a: Ator) -> void:
	var pers := _pers(a)
	if a.morto or (a.tipo == "jog" and not a.vivo):
		var chave := pers + "/morte_" + a.morte
		a._draw_chave = chave
		a._draw_q = int(a.t_chao * _fps(chave))
		a._draw_prender = true
		a._draw_ang = a.ang
		a._draw_em_pe = false
		return
	if a.caido > 0.0:
		var chave := pers + "/caido"
		var fps := _fps(chave)
		a._draw_chave = chave
		a._draw_q = int(a.caido * fps) if (a.caido > 0.0 and a.caido < 0.3) else int(a.t_chao * fps)
		a._draw_prender = true
		a._draw_ang = a.ang + PI
		a._draw_em_pe = false
		return
	a._draw_em_pe = true
	a._draw_ang = a.ang
	var anda := a.vel.length_squared() > 100.0
	a._draw_anda = anda
	var executando := not a.execucao.is_empty()
	var chave := pers + "/parado_sem"
	var quadro := 0
	var prender := false
	var id: String = a.arma.get("id", "")
	var golpe := pers + ("/golpe_" + id if id != "" else ("/arremesso" if a.arremessando else "/soco"))
	if executando:
		chave = a.execucao["anim"]
		quadro = int(a.execucao["t"] * a.execucao["fps"])
		prender = a.execucao["tipo"] != "final"
	elif id != "" and Armas.info(id)["tipo"] == "fogo" and a.swing > 0.0:
		chave = pers + "/tiro_" + id
		quadro = int((a.swing_dur - a.swing) * _fps(chave))
		prender = true
	elif a.ataque > 0.0 and sprites.has(golpe):
		chave = golpe
		quadro = int((1.0 - a.ataque / a.ataque_dur) * (int(sprites[golpe]["impacto"]) - 1))
	elif a.swing > 0.0 and sprites.has(golpe):
		chave = golpe
		quadro = int(sprites[golpe]["impacto"]) - 1 + int((a.swing_dur - a.swing) * float(sprites[golpe]["fps"]))
		prender = true
	else:
		chave = pers + ("/andar_" if anda else "/parado_") + (id if id != "" else "sem")
		quadro = int(a.passo / PASSADA * 8.0) if anda else int(tempo * _fps(chave))
	a._draw_chave = chave
	a._draw_q = quadro
	a._draw_prender = prender


func _desenhar_ator_corpo(a: Ator) -> void:
	if not a._draw_em_pe:
		_sprite(a._draw_chave, a._draw_q, a.pos, a._draw_ang, a._draw_prender)
		return
	var pers := _pers(a)
	var executando := not a.execucao.is_empty()
	if not executando and not (usar_astra and pers == "degustador"):
		if a._draw_anda:
			_sprite(pers + "/pernas", int(a.passo / PASSADA * 16.0), a.pos, a.ang_pernas)
		else:
			_sprite(pers + "/pernas_parado", 0, a.pos, a.ang_pernas)
	_sprite(a._draw_chave, a._draw_q, a.pos, a._draw_ang, a._draw_prender)
