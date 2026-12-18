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
## Distância (unidades do mundo) de uma passada completa: 16 quadros de pernas, 8 de tronco.
const PASSADA := 36.0

## Para onde cai a sombra de quem está em pé; corpos e armas no chão usam um terço.
const SOMBRA := Vector2(2.5, 3.5)
const ESCALA_ARMA_CHAO := 0.65


class Ator:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var r := 5.5
	var ang := 0.0
	var tipo := "capanga"   # jog, capanga, gado, gigante
	var arma := {}
	var estado := "parado"  # parado, patrulha, investigar, procura, alerta
	var base := "parado"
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


class Item:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var arma := {}
	var giro := 0.0
	var voando := false
	var dono = null


class Porta:
	var piv := Vector2.ZERO
	var a0 := 0.0
	var a := 0.0
	var w := 0.0
	var tam := 32.0


class Bala:
	var pos := Vector2.ZERO
	var ant := Vector2.ZERO
	var vel := Vector2.ZERO
	var dono := "j"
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
var abates_andar := 0
var combo := 0
var combo_t := 0.0
var combo_max := 0
var resumo: Array = []
var modo_teste := false
var personagem := "degustador"
var gatilho := 0.0

var w := 0
var h := 0
var grade: Array[String] = []
var piso: Array[String] = []
var saida := Vector2.ZERO
var jog: Ator
var inimigos: Array = []
var itens: Array = []
var portas: Array = []
var balas: Array = []
var parts: Array = []
var textos: Array = []
var execucao := {}
var astar := AStarGrid2D.new()

var congela := 0.0
var lento := 0.0
var tremor := 0.0
var flash := 0.0

var cam: Camera2D
var olhar_cam := Vector2.ZERO
var chao: Sprite2D
var manchas: Manchas
var sombras: Sprite2D
var paredes: Sprite2D
var arte_vidro: Texture2D  # janela do tema; null = desenhadas por código
var acabamento: ShaderMaterial
var na_sombra := false
var som: Node
var hud: Control

var ent := {}
var _clique_esq := false
var _clique_dir := false
var _tecla_ap := {}


func _ready() -> void:
	randomize()
	modo_teste = "--teste" in OS.get_cmdline_user_args()
	_ajustar_mouse()
	_tela_cheia_de(-1, SHADER_FUNDO)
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
	camada.add_child(hud)
	_carregar_sprites()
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
const SPRITE_DE := {"jog": "degustador", "capanga": "capanga", "gado": "gado", "gigante": "gigante"}
var sprites := {}  # "personagem/anim" -> {tex, w, h, quadros, fps, ox, oy, impacto?, batidas?}
var usar_astra := false  # F2 alterna o Degustador entre a versão do Claude e a do Astra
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


func _carregar_sprites() -> void:
	var base := ProjectSettings.globalize_path(PASTA_SPRITES)
	var texto := FileAccess.get_file_as_string(base + "sprites.json")
	if texto == "":
		push_error("sprites.json não encontrado em " + base)
		return
	var dados: Dictionary = JSON.parse_string(texto)
	for pers in dados:
		for anim in dados[pers]:
			var info: Dictionary = dados[pers][anim]
			var img := Image.load_from_file(base + info["arquivo"])
			var s := info.duplicate()
			s["tex"] = ImageTexture.create_from_image(img)
			sprites[pers + "/" + anim] = s
	var astra_base := ProjectSettings.globalize_path("res://arte/sprites/degustador/")
	var astra_txt := FileAccess.get_file_as_string(astra_base + "degustador.json")
	if astra_txt != "":
		var anims: Dictionary = JSON.parse_string(astra_txt)["animations"]
		for nosso in dados.get("degustador", {}):
			var info: Dictionary = anims.get(_nome_astra(nosso), {})
			if info.is_empty() or nosso.begins_with("pernas"):
				continue
			var img := Image.load_from_file(astra_base + info["file"])
			var w: float = info["frame_size"][0]
			var h: float = info["frame_size"][1]
			sprites["astra/" + nosso] = {"tex": ImageTexture.create_from_image(img), "w": w, "h": h,
				"quadros": info["frames"], "fps": 8.0, "ox": w / 2.0, "oy": h / 2.0}


## Desenha um quadro de uma animação. prender: para no último quadro em vez de repetir.
func _sprite(chave: String, quadro: int, pos: Vector2, ang: float, prender := false, escala := 1.0) -> void:
	if usar_astra and chave.begins_with("degustador/"):
		var alt := "astra/" + chave.get_slice("/", 1)
		if sprites.has(alt):
			chave = alt
	if not sprites.has(chave):
		return
	var s: Dictionary = sprites[chave]
	var w: float = s["w"]
	var h: float = s["h"]
	var n := int(s["quadros"])
	var q := clampi(quadro, 0, n - 1) if prender else posmod(quadro, n)
	draw_set_transform(pos, ang, Vector2.ONE * escala)
	draw_texture_rect_region(s["tex"], Rect2(-float(s["ox"]), -float(s["oy"]), w, h), Rect2(q * w, 0, w, h),
		Color(0, 0, 0, 0.42) if na_sombra else Color.WHITE)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _fps(chave: String) -> float:
	return float(sprites.get(chave, {}).get("fps", 10.0))


## Começa a animação de ataque/tiro: o swing dura o resto da animação a partir do impacto.
func _balancar(a: Ator, chave: String) -> void:
	var s: Dictionary = sprites.get(chave, {"quadros": 2, "fps": 14.0})
	var ini := maxi(0, int(s.get("impacto", 1)) - 1)
	a.swing_dur = maxf(0.05, (int(s["quadros"]) - ini) / float(s["fps"]))
	a.swing = a.swing_dur
	a.arremessando = chave.ends_with("/arremesso")


# ---------------------------------------------------------------- mapa

func carregar_andar(i: int) -> void:
	andar = i
	var def: Dictionary = Mapas.ANDARES[i]
	var linhas: Array = def["linhas"]
	h = linhas.size()
	w = (linhas[0] as String).length()
	for y in h:
		if (linhas[y] as String).length() != w:
			push_error("Andar %d linha %d tem %d colunas (esperado %d)" % [i + 1, y, (linhas[y] as String).length(), w])
	grade.clear()
	piso.clear()
	grade.resize(w * h)
	piso.resize(w * h)
	inimigos.clear()
	itens.clear()
	portas.clear()
	balas.clear()
	parts.clear()
	textos.clear()
	execucao = {}
	limpo = false
	limpo_t = 0.0
	tempo_andar = 0.0
	pontos_andar = 0
	abates_andar = 0
	combo = 0
	combo_t = 0.0
	congela = 0.0
	lento = 0.0
	tremor = 0.0
	morto_t = 0.0
	gatilho = 0.0
	jog = Ator.new()
	jog.tipo = "jog"
	jog.estado = "jog"
	for y in h:
		var linha: String = linhas[y]
		for x in w:
			var c := linha[x] if x < linha.length() else "#"
			var centro := Vector2(x * T + T / 2, y * T + T / 2)
			var k := y * w + x
			if PISOS.contains(c) or SOLIDO.contains(c) or c == "D":
				grade[k] = c
			else:
				grade[k] = "."
			if c == "@":
				jog.pos = centro
			elif c == "X":
				saida = centro
			elif "pPsSuUmMgGB".contains(c):
				_criar_inimigo(c, centro)
			elif Armas.DO_MAPA.has(c):
				var it := Item.new()
				it.pos = centro
				it.arma = Armas.nova(Armas.DO_MAPA[c])
				it.giro = randf() * TAU
				itens.append(it)
	for y in h:
		for x in w:
			var c := (linhas[y] as String)[x]
			piso[y * w + x] = c if PISOS.contains(c) else _piso_vizinho(linhas, x, y)
	for y in h:
		for x in w:
			if grade[y * w + x] == "D" and tile(x - 1, y) != "D" and tile(x, y - 1) != "D":
				var p := Porta.new()
				if tile(x + 1, y) == "D":
					p.piv = Vector2(x * T, y * T + T / 2)
					p.a0 = 0.0
				else:
					if tile(x, y + 1) != "D":
						push_error("Andar %d: porta de um ladrilho só em %d,%d" % [i + 1, x, y])
					p.piv = Vector2(x * T + T / 2, y * T)
					p.a0 = PI / 2
				p.a = p.a0
				portas.append(p)
	var tema: String = def.get("tema", "")
	var objetos: Array = []
	arte_vidro = null
	if tema != "":
		objetos = Cenario.objetos(tema, def["objetos"])
		arte_vidro = ImageTexture.create_from_image(Cenario.arte(tema, "paredes/porta-vidro"))
		_bloquear_objetos(linhas, objetos)
	_montar_astar()
	var imagens := Cenario.assar(w, h, grade, piso, tema, objetos)
	chao.texture = ImageTexture.create_from_image(imagens["chao"])
	sombras.texture = ImageTexture.create_from_image(imagens["sombras"])
	paredes.texture = ImageTexture.create_from_image(imagens["paredes"])
	manchas.limpar(Vector2i(w, h) * int(T))
	olhar_cam = Vector2.ZERO
	cam.position = jog.pos


## Marca como sólidos os ladrilhos cujo centro fica sob um móvel.
func _bloquear_objetos(linhas: Array, objetos: Array) -> void:
	for o in objetos:
		if not o["solido"]:
			continue
		var area := Rect2(o["pos"], o["arte"].get_size())
		for y in range(int(area.position.y / T), ceili(area.end.y / T)):
			for x in range(int(area.position.x / T), ceili(area.end.x / T)):
				if not area.has_point(Vector2(x, y) * T + Vector2.ONE * (T / 2)):
					continue
				var c := (linhas[y] as String)[x]
				if not PISOS.contains(c):
					push_error("%s cobre '%s' no ladrilho %d,%d" % [o["nome"], c, x, y])
				grade[y * w + x] = "O"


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


func _criar_inimigo(c: String, centro: Vector2) -> void:
	var e := Ator.new()
	e.pos = centro
	e.ang = snappedf(randf_range(-PI, PI), PI / 2)
	e.ang_pernas = e.ang
	var minus := c.to_lower()
	e.base = "patrulha" if c != minus and c != "B" else "parado"
	e.estado = e.base
	match minus:
		"p": e.arma = Armas.nova("pistola")
		"s": e.arma = Armas.nova("doze")
		"u": e.arma = Armas.nova("mp5k")
		"m": e.arma = Armas.nova(["taco", "cano"].pick_random())
		"g":
			e.tipo = "gado"
			e.r = 5.0
		"b":
			e.tipo = "gigante"
			e.r = 10.0
			e.hp = 16
			e.arma = Armas.nova("marreta")
	inimigos.append(e)


func tile(x: int, y: int) -> String:
	if x < 0 or y < 0 or x >= w or y >= h:
		return "#"
	return grade[y * w + x]


func tile_em(p: Vector2) -> String:
	return tile(int(floor(p.x / T)), int(floor(p.y / T)))


func _montar_astar() -> void:
	astar = AStarGrid2D.new()
	astar.region = Rect2i(0, 0, w, h)
	astar.cell_size = Vector2(T, T)
	astar.offset = Vector2(T / 2, T / 2)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for y in h:
		for x in w:
			if SOLIDO.contains(tile(x, y)):
				astar.set_point_solid(Vector2i(x, y), true)


# ---------------------------------------------------------------- laço

func _process(dt: float) -> void:
	dt = minf(dt, 1.0 / 30.0)
	tempo += dt
	_ler_entrada()
	if ent["troca_sprite"]:
		usar_astra = not usar_astra
	match tela:
		"titulo":
			if ent["atira_ap"] or ent["confirma"]:
				pontos_total = 0
				mortes_total = 0
				combo_max = 0
				resumo.clear()
				carregar_andar(0)
				_comecar_intro()
		"intro":
			intro_t -= dt
			if intro_t <= 0.0 or (intro_t < INTRO_DUR - 0.1 and ent["qualquer"]):
				tela = "jogo"
		"jogo", "morto":
			if ent["pausa"]:
				pausado = not pausado
			if ent["reinicia"]:
				_reiniciar()
			elif not pausado:
				passo(dt, ent)
		"resultado":
			morto_t += dt
			if morto_t > 0.3 and ent["qualquer"]:
				tela = "titulo"
	_atualizar_camera(dt)
	queue_redraw()
	hud.queue_redraw()


func _comecar_intro() -> void:
	tela = "intro"
	intro_t = INTRO_DUR


func _reiniciar() -> void:
	if not jog.vivo:
		mortes_total += 1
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
func passo(dt: float, e: Dictionary) -> void:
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
	_jogador(dt, e)
	for ini in inimigos:
		if ini.tipo == "gigante":
			_ia_gigante(ini, dt)
		else:
			_ia(ini, dt)
	_separar()
	for a in [jog] + inimigos:
		a.t_chao += dt
		if a.vel.length() > 10.0:
			a.ang_pernas = lerp_angle(a.ang_pernas, a.vel.angle(), minf(1.0, dt * 16.0))
	_portas(dt)
	_itens(dt)
	_balas(dt)
	_particulas(dt)
	for t in textos:
		t.vida -= dt
		t.pos.y -= 10.0 * dt
	textos = textos.filter(func(t): return t.vida > 0.0)
	_checar_limpo(dt)
	if not jog.vivo:
		morto_t += dt
		if morto_t > 0.15:
			tela = "morto"


# ---------------------------------------------------------------- jogador

func _jogador(dt: float, e: Dictionary) -> void:
	if not jog.vivo:
		jog.vel *= exp(-dt * 6.0)
		jog.pos = _mover(jog.pos, jog.vel * dt, jog.r)
		return
	jog.cd -= dt
	jog.swing = maxf(0.0, jog.swing - dt)
	var mira: Vector2 = e["mira"]
	jog.ang = (mira - jog.pos).angle()
	if not execucao.is_empty():
		_execucao(dt)
		return
	var alvo: Vector2 = e["mov"] * VEL_JOG
	jog.vel = jog.vel.move_toward(alvo, (FREIO_JOG if alvo == Vector2.ZERO else ACEL_JOG) * dt)
	var ant := jog.pos
	jog.pos = _mover(jog.pos, jog.vel * dt, jog.r)
	_empurrar_portas(jog, dt)
	jog.passo += (jog.pos - ant).length()
	if limpo and jog.pos.distance_to(saida) < 10.0:
		_concluir_andar()
		return
	var arma := jog.arma
	gatilho = GATILHO if e["atira_ap"] else gatilho - dt
	var clicou := gatilho > 0.0 and jog.cd <= 0.0
	if arma.is_empty():
		if clicou:
			gatilho = 0.0
			_golpe(jog, true)
	else:
		var inf := Armas.info(arma["id"])
		if inf["tipo"] == "fogo":
			var quer: bool = clicou or (inf["auto"] and e["atira"] and jog.cd <= 0.0)
			if quer:
				gatilho = 0.0
				if arma["mun"] > 0:
					_atirar(jog)
				elif clicou:
					som.tocar("clique")
					_texto(jog.pos + Vector2(0, -12), "SEM BALA", Color("ffd23f"), 0.6, 19)
					jog.cd = 0.2
		elif clicou:
			gatilho = 0.0
			_golpe(jog, false)
	if e["pegar"]:
		_pegar_ou_jogar()
	if e["executa"]:
		_tentar_execucao()


func _pegar_ou_jogar() -> void:
	var perto = null
	var melhor := 16.0
	for it in itens:
		if it.voando:
			continue
		var d: float = it.pos.distance_to(jog.pos)
		if d < melhor:
			melhor = d
			perto = it
	if perto != null:
		if not jog.arma.is_empty():
			var solta := Item.new()
			solta.pos = jog.pos
			solta.arma = jog.arma
			solta.vel = Vector2.from_angle(jog.ang + PI) * 40.0
			solta.giro = jog.ang
			itens.append(solta)
		jog.arma = perto.arma
		itens.erase(perto)
		jog.cd = 0.0
		jog.swing = 0.0
		som.tocar("pegar", -4.0)
		_texto(jog.pos + Vector2(0, -12), Armas.info(jog.arma["id"])["nome"], Color.WHITE, 0.7, 19)
	elif not jog.arma.is_empty():
		var it := Item.new()
		it.pos = jog.pos + Vector2.from_angle(jog.ang) * 6.0
		it.arma = jog.arma
		it.vel = Vector2.from_angle(jog.ang) * 420.0 + jog.vel * 0.5
		it.voando = true
		it.dono = jog
		it.giro = jog.ang
		itens.append(it)
		jog.arma = {}
		jog.cd = 0.0
		_balancar(jog, SPRITE_DE[jog.tipo] + "/arremesso")
		som.tocar("swing")


func _tentar_execucao() -> void:
	for ini in inimigos:
		if ini.morto:
			continue
		var indefeso: bool = (ini.caido > 0.0) or (ini.tipo == "gigante" and ini.derrotado)
		if not indefeso or ini.pos.distance_to(jog.pos) > 18.0:
			continue
		var tipo := "soco"
		var id := ""
		if ini.tipo == "gigante":
			tipo = "final"
		elif not jog.arma.is_empty():
			var inf := Armas.info(jog.arma["id"])
			if inf["tipo"] == "corpo":
				tipo = "arma"
				id = jog.arma["id"]
			elif jog.arma["mun"] > 0:
				tipo = "tiro"
				id = jog.arma["id"]
		# a execução dura a animação da arma e as batidas caem nos quadros de impacto dela
		var anim := "degustador/execucao_" + (id if id != "" else "sem")
		var s: Dictionary = sprites[anim]
		var fps: float = float(s["fps"]) * RITMO_EXECUCAO
		var dur: float = int(s["quadros"]) / fps
		var batidas: Array = (s["batidas"] as Array).map(func(q): return q / fps)
		if tipo == "final":
			dur = 0.95
			batidas = [0.1, 0.23, 0.36, 0.49, 0.72]
		execucao = {"alvo": ini, "t": 0.0, "dur": dur, "fps": fps, "batidas": batidas, "feitas": 0,
			"tipo": tipo, "anim": anim, "arma": id}
		jog.vel = Vector2.ZERO
		return


func _execucao(dt: float) -> void:
	var ini: Ator = execucao["alvo"]
	execucao["t"] += dt
	var t: float = execucao["t"]
	jog.pos = jog.pos.lerp(ini.pos - Vector2.from_angle(jog.ang) * 4.0, minf(1.0, dt * 20.0))
	if ini.tipo != "gigante":
		ini.caido = maxf(ini.caido, 0.5)
	var batidas: Array = execucao["batidas"]
	var feitas: int = execucao["feitas"]
	if feitas < batidas.size() and t >= batidas[feitas]:
		execucao["feitas"] = feitas + 1
		var ultima := feitas == batidas.size() - 1
		tremor = maxf(tremor, 6.0 if ultima else 3.5)
		congela = maxf(congela, HITSTOP["batida_final" if ultima else "batida"])
		var tipo: String = execucao["tipo"]
		if tipo == "tiro":
			jog.arma["mun"] -= 1
			som.tocar(Armas.info(jog.arma["id"])["som"])
			_ruido(jog.pos, 280.0)
		elif tipo == "final":
			som.tocar("slam" if ultima else "soco")
			var falas := ["BOMBAS DE PONTO!", "PONTO!", "PONTO!", "PONTO!", "BELEZA!"]
			_texto(ini.pos + Vector2(randf_range(-10, 10), -14), falas[feitas], Color("ffd23f"), 0.9, 23)
		else:
			som.tocar("golpe" if tipo == "arma" else "soco")
		_sangue(ini.pos, Vector2.from_angle(randf() * TAU), 10)
	if t >= execucao["dur"]:
		var arma: String = execucao["arma"]
		execucao = {}
		_matar(ini, Vector2.from_angle(jog.ang), "execucao", arma)


# ---------------------------------------------------------------- combate

func _atirar(a: Ator) -> void:
	var inf := Armas.info(a.arma["id"])
	var eh_jog := a == jog
	if eh_jog:
		a.arma["mun"] -= 1
		jog.cd = inf["cad"]
		tremor = maxf(tremor, inf["tranco"])
		_ruido(a.pos, inf["ruido"])
		flash = 0.05
	var boca := a.pos + Vector2.from_angle(a.ang) * 9.0
	if SOLIDO.contains(tile_em(boca)):
		boca = a.pos
	var disp: float = inf["disp"] + (0.0 if eh_jog else 0.05)
	var n_balas: int = inf["balas"]
	for i in n_balas:
		var b := Bala.new()
		b.pos = boca
		b.ant = boca
		var ang := a.ang + randf_range(-disp, disp)
		var vel := VEL_BALA * (randf_range(0.85, 1.05) if n_balas > 1 else 1.0)
		b.vel = Vector2.from_angle(ang) * vel
		b.dono = "j" if eh_jog else "i"
		b.arma = a.arma["id"]
		b.letal = eh_jog and Personagens.LISTA[personagem]["tiro_letal"]
		b.vida = 0.35 if n_balas > 1 else 1.2
		balas.append(b)
	som.tocar(inf["som"], 0.0 if eh_jog else -3.0)
	var cap := Part.new()
	cap.pos = a.pos
	cap.vel = Vector2.from_angle(a.ang + PI / 2 + randf_range(-0.4, 0.4)) * randf_range(50, 90)
	cap.cor = Color("d9b44a")
	cap.vida = 0.4
	cap.gruda = true
	parts.append(cap)
	_balancar(a, SPRITE_DE[a.tipo] + "/tiro_" + a.arma["id"])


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
	_balancar(a, SPRITE_DE[a.tipo] + ("/soco" if punho else "/golpe_" + a.arma["id"]))
	som.tocar("swing", -6.0)
	var acertou := ""
	for ini in inimigos:
		if ini.morto or ini.derrotado:
			continue
		var d: Vector2 = ini.pos - a.pos
		if d.length() > alcance + ini.r:
			continue
		if absf(angle_difference(a.ang, d.angle())) > arco / 2.0 and d.length() > ini.r + 3.0:
			continue
		if not visao(a.pos, ini.pos):
			continue
		var dir := d.normalized()
		if ini.tipo == "gigante":
			acertou = "golpe"
			_ferir_gigante(ini, 1 if punho else 3, dir)
		elif punho:
			if ini.caido > 0.0:
				continue
			acertou = "soco"
			_derrubar(ini, dir, 170.0)
			som.tocar("soco")
			_texto(ini.pos + Vector2(0, -10), "PÁF!", Color("ffd23f"), 0.5, 23)
			_pontuar(100, ini.pos, false)
		else:
			acertou = "golpe"
			som.tocar("golpe")
			_matar(ini, dir, "golpe", a.arma["id"])
		if punho:
			break
	if acertou != "":
		var pesado: bool = not punho and a.arma["id"] == "marreta"
		congela = maxf(congela, HITSTOP[acertou])
		tremor = maxf(tremor, 6.0 if pesado else (2.0 if punho else 3.0))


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
	_sangue(ini.pos, dir, 22 if causa != "bala" else 16)
	som.tocar("splat", -2.0)
	abates_andar += 1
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
	if ini.tipo == "gigante":
		base = 3000
		rot = "GIGANTE"
	_pontuar(base, ini.pos, true, rot)
	_texto(ini.pos + Vector2(0, -15), ["POW!", "BLAM!", "TUM!", "CRACK!", "SPLAT!"].pick_random(), Color("ff5a3c"), 0.5, 28)


func _derrubar(ini: Ator, dir: Vector2, forca: float) -> void:
	if ini.morto or ini.tipo == "gigante":
		return
	ini.caido = 2.6
	ini.t_chao = 0.0
	ini.vel = dir * forca
	ini.ataque = 0.0
	ini.estado = "alerta"
	ini.ultimo = jog.pos
	_soltar_arma(ini, dir)


func _soltar_arma(ini: Ator, dir: Vector2) -> void:
	if ini.arma.is_empty() or ini.tipo == "gigante":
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


func _ferir_gigante(g: Ator, dano: int, dir: Vector2) -> void:
	if g.derrotado or g.morto:
		return
	if g.tonto > 0.0:
		dano *= 2
	g.hp -= dano
	_sangue(g.pos, dir, 6)
	tremor = maxf(tremor, 1.5)
	g.estado = "alerta"
	g.ultimo = jog.pos
	if g.hp <= 0:
		g.derrotado = true
		g.t_chao = 0.0
		g.investida = 0.0
		g.carga = 0.0
		g.ataque = 0.0
		g.tonto = 0.0
		_texto(g.pos + Vector2(0, -18), "TÁ TONTO! [ESPAÇO]", Color("ffd23f"), 3.0, 23)
		som.tocar("slam")


func _matar_jogador(dir: Vector2, causa: String, arma: String) -> void:
	if not jog.vivo or modo_teste:
		return
	jog.vivo = false
	jog.morte = _variante_morte(causa, arma)
	jog.t_chao = 0.0
	jog.ang = dir.angle()
	jog.vel = dir * 160.0
	execucao = {}
	_sangue(jog.pos, dir, 26)
	manchas.poca(jog.pos + dir * 10.0, 15.0)
	som.tocar("splat")
	som.tocar("morte", -4.0)
	lento = 0.25
	tremor = 6.0
	morto_t = 0.0
	combo = 0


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
	for ini in inimigos:
		if ini.morto or ini.caido > 0.0 or ini.estado == "alerta":
			continue
		if ini.pos.distance_to(onde) < raio:
			ini.estado = "investigar"
			ini.ultimo = onde
			ini.caminho_t = 0.0


# ---------------------------------------------------------------- inimigos

func _pode_ver(ini: Ator) -> bool:
	if not jog.vivo:
		return false
	var d := jog.pos - ini.pos
	var dist := d.length()
	if dist > ALC_VISAO:
		return false
	if ini.estado != "alerta" and dist > 28.0 and absf(angle_difference(ini.ang, d.angle())) > 1.2:
		return false
	return visao(ini.pos, jog.pos)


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
			ini.ultimo = jog.pos
			ini.reacao = 0.45
			ini.alvo_item = _item_perto(ini.pos, 110.0) if ini.tipo == "capanga" else null
		return
	ini.cd -= dt
	var ve := _pode_ver(ini)
	if ve:
		if ini.estado != "alerta":
			ini.reacao = randf_range(0.2, 0.28) if ini.tipo == "gado" else randf_range(0.45, 0.65)
			_texto(ini.pos + Vector2(0, -12), "!", Color("ff3c3c"), 0.5, 23)
			som.tocar("alerta", -10.0)
		elif ini.perdeu > 0.5:
			ini.reacao = maxf(ini.reacao, 0.16)
		ini.estado = "alerta"
		ini.ultimo = jog.pos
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
			if SOLIDO.contains(tile_em(frente)) or tile_em(frente) == "D":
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
	var d := jog.pos - ini.pos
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
	if ini.tipo == "gado":
		vel = 140.0
	elif ini.arma.is_empty():
		vel = 100.0
	var alcance := ini.r + jog.r + 10.0
	if ini.ataque > 0.0:
		ini.ataque -= dt
		ini.vel = ini.vel.lerp(Vector2.ZERO, minf(1.0, dt * 10.0))
		_virar(ini, d.angle(), 6.0, dt)
		if ini.ataque <= 0.0:
			var id: String = ini.arma.get("id", "")
			_balancar(ini, SPRITE_DE[ini.tipo] + ("/golpe_" + id if id != "" else "/soco"))
			ini.cd = 0.5
			som.tocar("swing", -6.0)
			if dist < alcance + 4.0 and absf(angle_difference(ini.ang, d.angle())) < 1.3 and visao(ini.pos, jog.pos):
				som.tocar("golpe")
				_matar_jogador(d.normalized(), "golpe", id)
		return
	if ve and dist < alcance and ini.cd <= 0.0:
		ini.ataque = 0.12 if ini.tipo == "gado" else 0.17
		ini.ataque_dur = ini.ataque
		return
	var alvo := jog.pos if ve else ini.ultimo
	if _andar_ate(ini, alvo, vel, dt) and not ve and ini.perdeu > 1.5:
		ini.estado = "procura"
		ini.procura_t = 2.0


func _ia_gigante(g: Ator, dt: float) -> void:
	g.swing = maxf(0.0, g.swing - dt)
	if g.morto:
		_deslizar_corpo(g, dt)
		return
	if g.derrotado:
		g.vel = Vector2.ZERO
		return
	g.cd -= dt
	g.cd_inv -= dt
	var d := jog.pos - g.pos
	var dist := d.length()
	var ve := _pode_ver(g)
	if ve:
		if g.estado != "alerta":
			_texto(g.pos + Vector2(0, -20), "HMPH...", Color("c9a0ff"), 1.2, 23)
		g.estado = "alerta"
		g.ultimo = jog.pos
	if g.estado != "alerta":
		return
	if g.tonto > 0.0:
		g.tonto -= dt
		return
	if g.investida > 0.0:
		g.investida -= dt
		var ant := g.pos
		g.pos = _mover(g.pos, g.dir_inv * 300.0 * dt, g.r)
		if g.pos.distance_to(ant) < 300.0 * dt * 0.5:
			g.investida = 0.0
			g.tonto = 1.8
			tremor = 7.0
			som.tocar("slam")
			_texto(g.pos + Vector2(0, -18), "TONK!", Color("ffd23f"), 1.0, 33)
		if jog.pos.distance_to(g.pos) < g.r + jog.r + 2.0:
			_matar_jogador(g.dir_inv, "golpe", "")
		return
	if g.carga > 0.0:
		g.carga -= dt
		_virar(g, d.angle(), 3.0, dt)
		if g.carga <= 0.0:
			g.investida = 0.9
			g.dir_inv = Vector2.from_angle(g.ang)
		return
	if g.ataque > 0.0:
		g.ataque -= dt
		if g.ataque <= 0.0:
			_balancar(g, "gigante/golpe_marreta")
			g.cd = 1.0
			tremor = 5.0
			som.tocar("slam", -2.0)
			if dist < 42.0 and absf(angle_difference(g.ang, d.angle())) < 1.4:
				_matar_jogador(d.normalized(), "golpe", "marreta")
		return
	_virar(g, d.angle(), 4.0, dt)
	if dist < 36.0 and g.cd <= 0.0:
		g.ataque = 0.5
		g.ataque_dur = 0.5
	elif ve and dist < 220.0 and dist > 60.0 and g.cd_inv <= 0.0:
		g.carga = 0.7
		g.cd_inv = 3.2
		_texto(g.pos + Vector2(0, -20), "HMPH!", Color("c9a0ff"), 0.7, 23)
	else:
		_andar_ate(g, g.ultimo, 62.0, dt)
		var ant := g.pos
		g.pos = _mover(g.pos, g.vel * dt, g.r)
		g.passo += (g.pos - ant).length()


func _deslizar_corpo(ini: Ator, dt: float) -> void:
	ini.vel *= exp(-dt * 6.0)
	ini.pos = _mover(ini.pos, ini.vel * dt, 4.0)
	if ini.vel.length() > 30.0:
		manchas.borrao(ini.pos + Vector2(randf_range(-2, 2), randf_range(-2, 2)), randf_range(1.5, 3.0))
	elif ini.vel.length() < 5.0 and not ini.assado:
		ini.assado = true
		var rumo := Vector2.from_angle(ini.ang)
		manchas.poca(ini.pos + rumo * randf_range(9.0, 13.0), randf_range(14.0, 19.0) + ini.r - 5.5)
		for k in 2:
			manchas.poca(ini.pos + rumo.rotated(randf_range(-1.6, 1.6)) * randf_range(17.0, 25.0), randf_range(4.0, 8.0))


func _virar(a: Ator, alvo: float, vel: float, dt: float) -> void:
	var dif := angle_difference(a.ang, alvo)
	a.ang += clampf(dif, -vel * dt, vel * dt)


func _andar_ate(a: Ator, alvo: Vector2, vel: float, dt: float) -> bool:
	if a.pos.distance_to(alvo) < 6.0:
		a.vel = Vector2.ZERO
		return true
	var prox := alvo
	if not _caminho_livre(a.pos, alvo, a.r):
		a.caminho_t -= dt
		if a.caminho_t <= 0.0 or a.caminho.is_empty():
			a.caminho_t = 0.3
			var de := Vector2i(int(a.pos.x / T), int(a.pos.y / T))
			var ate := Vector2i(int(alvo.x / T), int(alvo.y / T))
			if astar.is_in_boundsv(de) and astar.is_in_boundsv(ate) and not astar.is_point_solid(ate):
				a.caminho = astar.get_point_path(de, ate, true)
			else:
				a.caminho = PackedVector2Array()
		while a.caminho.size() > 1 and a.pos.distance_to(a.caminho[0]) < 7.0:
			a.caminho.remove_at(0)
		if a.caminho.size() > 0:
			prox = a.caminho[0]
	var dir := (prox - a.pos).normalized()
	a.vel = a.vel.lerp(dir * vel, 0.5)
	_virar(a, dir.angle(), 10.0, dt)
	return false


func _caminho_livre(a: Vector2, b: Vector2, r: float) -> bool:
	var d := b - a
	var n := int(d.length() / 6.0) + 1
	var lado := d.orthogonal().normalized() * r
	for i in range(1, n + 1):
		var p := a + d * (float(i) / n)
		if SOLIDO.contains(tile_em(p + lado)) or SOLIDO.contains(tile_em(p - lado)):
			return false
	return true


func _item_perto(onde: Vector2, raio: float):
	var melhor = null
	var md := raio
	for it in itens:
		var d: float = it.pos.distance_to(onde)
		if d < md and not it.voando:
			md = d
			melhor = it
	return melhor


func _separar() -> void:
	var vivos: Array = inimigos.filter(func(i): return not i.morto and i.caido <= 0.0)
	for i in vivos.size():
		for j in range(i + 1, vivos.size()):
			var a: Ator = vivos[i]
			var b: Ator = vivos[j]
			var d := b.pos - a.pos
			var lim := a.r + b.r
			if d.length() < lim and d.length() > 0.01:
				var emp := d.normalized() * (lim - d.length()) * 0.5
				a.pos = _mover(a.pos, -emp, a.r)
				b.pos = _mover(b.pos, emp, b.r)


# ---------------------------------------------------------------- física simples

func _mover(p: Vector2, delta: Vector2, r: float) -> Vector2:
	var n := int(delta.length() / 4.0) + 1
	for i in n:
		p += delta / n
		p = _sair_das_paredes(p, r)
	return p


func _sair_das_paredes(p: Vector2, r: float) -> Vector2:
	for _volta in 2:
		var x0 := int(floor((p.x - r) / T))
		var x1 := int(floor((p.x + r) / T))
		var y0 := int(floor((p.y - r) / T))
		var y1 := int(floor((p.y + r) / T))
		for cy in range(y0, y1 + 1):
			for cx in range(x0, x1 + 1):
				if not SOLIDO.contains(tile(cx, cy)):
					continue
				var q := Vector2(clampf(p.x, cx * T, cx * T + T), clampf(p.y, cy * T, cy * T + T))
				var d := p - q
				var dl := d.length()
				if dl < r:
					if dl < 0.001:
						p.y -= r
					else:
						p += d / dl * (r - dl)
	return p


func porta_fim(pt: Porta) -> Vector2:
	return pt.piv + Vector2.from_angle(pt.a) * pt.tam


func _empurrar_portas(a: Ator, dt: float) -> void:
	for pt in portas:
		var e := porta_fim(pt)
		var q := Geometry2D.get_closest_point_to_segment(a.pos, pt.piv, e)
		var d := a.pos - q
		var dl := d.length()
		var lim := a.r + 1.5
		if dl >= lim:
			continue
		var lado := signf((e - pt.piv).cross(a.pos - pt.piv))
		if lado == 0.0:
			lado = 1.0
		var braco := maxf(4.0, (q - pt.piv).length())
		var quer := -lado * (lim - dl) / braco * 1.2
		var novo: float = clampf(pt.a + quer, pt.a0 - PORTA_LIM, pt.a0 + PORTA_LIM)
		var feito: float = novo - pt.a
		pt.a = novo
		if dt > 0.0 and a.vel.length() > 20.0:
			var w_novo: float = feito / dt
			if absf(w_novo) > absf(pt.w):
				pt.w = w_novo
		var sobra := 1.0 - (absf(feito) / maxf(absf(quer), 0.0001))
		if dl > 0.001:
			a.pos += d / dl * (lim - dl) * clampf(0.25 + sobra, 0.0, 1.0)
			a.pos = _sair_das_paredes(a.pos, a.r)


func _portas(dt: float) -> void:
	for pt in portas:
		if absf(pt.w) < 0.05:
			pt.w = 0.0
			continue
		var ant_fim := porta_fim(pt)
		pt.a += pt.w * dt
		if pt.a > pt.a0 + PORTA_LIM or pt.a < pt.a0 - PORTA_LIM:
			pt.a = clampf(pt.a, pt.a0 - PORTA_LIM, pt.a0 + PORTA_LIM)
			pt.w = -pt.w * 0.3
			som.tocar("porta", -10.0)
		pt.w *= exp(-dt * 4.5)
		if absf(pt.w) * pt.tam > 80.0:  # velocidade da ponta da folha
			var fim := porta_fim(pt)
			for ini in inimigos:
				if ini.morto or ini.caido > 0.0 or ini.tipo == "gigante":
					continue
				var q := Geometry2D.get_closest_point_to_segment(ini.pos, pt.piv, fim)
				if ini.pos.distance_to(q) < ini.r + 2.0:
					_derrubar(ini, (fim - ant_fim).normalized(), 200.0)
					som.tocar("porta")
					som.tocar("soco")
					_texto(ini.pos + Vector2(0, -10), "PORTADA!", Color("ffd23f"), 0.7, 28)
					_pontuar(200, ini.pos, false)
					pt.w *= 0.4
					congela = maxf(congela, HITSTOP["porta"])
					tremor = maxf(tremor, 3.0)


# ---------------------------------------------------------------- itens, balas, partículas

func _itens(dt: float) -> void:
	for it in itens:
		if it.vel.length() < 1.0:
			it.vel = Vector2.ZERO
			it.voando = false
			continue
		var ant: Vector2 = it.pos
		it.pos += it.vel * dt
		if SOLIDO.contains(tile_em(it.pos)):
			it.pos = ant
			if SOLIDO.contains(tile_em(Vector2(ant.x + it.vel.x * dt, ant.y))):
				it.vel.x = -it.vel.x
			else:
				it.vel.y = -it.vel.y
			it.vel *= 0.35
			if it.voando:
				som.tocar("impacto_parede", -6.0)
			it.voando = false
		it.giro += it.vel.length() * dt * 0.12
		if it.voando:
			if it.vel.length() < 150.0:
				it.voando = false
			else:
				for ini in inimigos:
					if ini.morto or ini == it.dono:
						continue
					if ini.pos.distance_to(it.pos) < ini.r + 3.0:
						var dir: Vector2 = it.vel.normalized()
						if ini.tipo == "gigante":
							_ferir_gigante(ini, 2, dir)
						elif Armas.info(it.arma["id"]).get("corta", false):
							_matar(ini, dir, "arremesso", it.arma["id"])
						elif ini.caido <= 0.0:
							_derrubar(ini, dir, 160.0)
							som.tocar("soco")
							_texto(ini.pos + Vector2(0, -10), "TOMA!", Color("ffd23f"), 0.5, 23)
							_pontuar(150, ini.pos, false)
						it.vel *= -0.25
						it.voando = false
						break
		it.vel *= exp(-dt * (1.5 if it.voando else 6.0))


func _balas(dt: float) -> void:
	for b in balas:
		b.vida -= dt
		b.ant = b.pos
		var passo_b: Vector2 = b.vel * dt
		var n := int(passo_b.length() / 4.0) + 1
		for i in n:
			var ant: Vector2 = b.pos
			b.pos += passo_b / n
			var c := tile_em(b.pos)
			if OPACO.contains(c):
				_faiscas(ant, 4)
				som.tocar("impacto_parede", -14.0)
				b.morta = true
				break
			if c == "v":
				_quebrar_vidro(b.pos)
			var bateu_porta := false
			for pt in portas:
				if Geometry2D.segment_intersects_segment(ant, b.pos, pt.piv, porta_fim(pt)) != null:
					bateu_porta = true
					break
			if bateu_porta:
				_faiscas(ant, 3)
				b.morta = true
				break
			if b.dono == "j":
				var acertou := false
				for ini in inimigos:
					if ini.morto or (ini.derrotado and not b.letal):
						continue
					if ini.pos.distance_to(b.pos) < ini.r + 1.0:
						if ini.tipo != "gigante":
							_matar(ini, b.vel.normalized(), "bala", b.arma)
						elif b.letal:
							_abater_chefe(ini, b)
						else:
							_ferir_gigante(ini, 1, b.vel.normalized())
						acertou = true
						break
				if acertou:
					b.morta = true
					break
			elif jog.vivo and jog.pos.distance_to(b.pos) < jog.r:
				_matar_jogador(b.vel.normalized(), "bala", b.arma)
				b.morta = true
				break
		if b.vida <= 0.0:
			b.morta = true
	balas = balas.filter(func(b): return not b.morta)


func _abater_chefe(chefe: Ator, b: Bala) -> void:
	_matar(chefe, b.vel.normalized(), "bala", b.arma)
	congela = HITSTOP["batida_final"]
	tremor = 7.0
	som.tocar("slam")
	_texto(chefe.pos + Vector2(0, -22), "UMA BALA SÓ!", Color("ffd23f"), 1.6, 42)
	_faiscas(chefe.pos, 24)


func _quebrar_vidro(p: Vector2) -> void:
	var cx := int(p.x / T)
	var cy := int(p.y / T)
	if tile(cx, cy) != "v":
		return
	grade[cy * w + cx] = "."
	astar.set_point_solid(Vector2i(cx, cy), false)
	som.tocar("vidro", -4.0)
	_ruido(p, 200.0)
	for i in 14:
		var pa := Part.new()
		pa.pos = Vector2(cx * T + randf() * T, cy * T + randf() * T)
		pa.vel = Vector2.from_angle(randf() * TAU) * randf_range(20, 90)
		pa.cor = Color("bfe6ff")
		pa.vida = randf_range(0.3, 0.6)
		pa.gruda = true
		parts.append(pa)


func _sangue(p: Vector2, dir: Vector2, n: int) -> void:
	for i in n:
		var pa := Part.new()
		pa.pos = p
		pa.vel = dir.rotated(randf_range(-0.7, 0.7)) * randf_range(30, 200)
		pa.cor = Color(randf_range(0.45, 0.7), 0.02, 0.05)
		pa.vida = randf_range(0.15, 0.45)
		pa.tam = randf_range(1.0, 2.0)
		pa.gruda = true
		parts.append(pa)
	manchas.borrao(p, randf_range(4.0, 6.0))
	manchas.respingo(p, dir, n * 2, 52.0)


func _faiscas(p: Vector2, n: int) -> void:
	for i in n:
		var pa := Part.new()
		pa.pos = p
		pa.vel = Vector2.from_angle(randf() * TAU) * randf_range(40, 120)
		pa.cor = Color("ffe08a")
		pa.vida = randf_range(0.08, 0.2)
		parts.append(pa)


func _particulas(dt: float) -> void:
	for pa in parts:
		pa.vida -= dt
		pa.pos += pa.vel * dt
		pa.vel *= exp(-dt * 8.0)
		if pa.vida <= 0.0 and pa.gruda and not SOLIDO.contains(tile_em(pa.pos)):
			manchas.ponto(pa.pos, pa.cor)
			if pa.tam > 1.4:
				manchas.ponto(pa.pos + Vector2.RIGHT, pa.cor)
				manchas.ponto(pa.pos + Vector2.DOWN, pa.cor)
	parts = parts.filter(func(pa): return pa.vida > 0.0)
	manchas.avancar(dt)


func _texto(p: Vector2, txt: String, cor: Color, vida: float, tam: int) -> void:
	var t := Texto.new()
	t.pos = p
	t.txt = txt
	t.cor = cor
	t.vida = vida
	t.vida0 = vida
	t.tam = tam
	t.ang = randf_range(-0.14, 0.14)
	textos.append(t)


# ---------------------------------------------------------------- andar

func vivos_restantes() -> int:
	var n := 0
	for ini in inimigos:
		if not ini.morto:
			n += 1
	return n


func _checar_limpo(dt: float) -> void:
	if limpo:
		limpo_t += dt
		return
	if vivos_restantes() == 0 and jog.vivo:
		limpo = true
		limpo_t = 0.0
		som.tocar("limpo")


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
	if p >= 60000:
		return "S"
	if p >= 45000:
		return "A"
	if p >= 32000:
		return "B"
	if p >= 20000:
		return "C"
	return "D"


# ---------------------------------------------------------------- visão

func visao(a: Vector2, b: Vector2) -> bool:
	var d := b - a
	var n := int(d.length() / 4.0) + 1
	for i in range(1, n):
		if OPACO.contains(tile_em(a + d * (float(i) / n))):
			return false
	for pt in portas:
		if Geometry2D.segment_intersects_segment(a, b, pt.piv, porta_fim(pt)) != null:
			return false
	return true


# ---------------------------------------------------------------- câmera e desenho

func _atualizar_camera(dt: float) -> void:
	if jog == null:
		return
	var mira := get_global_mouse_position()
	var fator := 0.42 if ent.get("olhar", false) else 0.12
	var desvio := ((mira - jog.pos) * fator).limit_length(160.0 if ent.get("olhar", false) else 56.0)
	olhar_cam = olhar_cam.lerp(desvio, 1.0 - exp(-dt * 18.0))
	cam.position = jog.pos + olhar_cam
	var lateral := jog.vel.x / VEL_JOG
	cam.rotation = lerpf(cam.rotation, sin(tempo * 0.55) * 0.025 + lateral * 0.012, 1.0 - exp(-dt * 3.0))
	cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * tremor
	tremor *= exp(-dt * 18.0)
	flash = maxf(0.0, flash - dt)
	var na_tela := get_viewport().get_canvas_transform() * jog.pos
	acabamento.set_shader_parameter("luz", na_tela / get_viewport_rect().size)


func _draw() -> void:
	for pt in portas:
		_desenhar_batente(pt)
	for y in h:
		for x in w:
			if grade[y * w + x] == "v":
				_desenhar_vidro(x, y)
	if limpo:
		var pulso := 0.5 + 0.5 * sin(tempo * 6.0)
		for k in 2:
			var lado := 8.0 + pulso * 3.0 + k * 4.0
			draw_set_transform(saida, tempo * (1.5 - k * 2.6))
			draw_rect(Rect2(-lado, -lado, lado * 2.0, lado * 2.0), Color(1.0, 0.82, 0.25, 0.75 - k * 0.35), false, 1.5)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	var deitados: Array = inimigos.filter(func(i): return i.morto or i.caido > 0.0 or i.derrotado)
	var em_pe: Array = inimigos.filter(func(i): return not (i.morto or i.caido > 0.0 or i.derrotado))
	if jog.vivo:
		em_pe.append(jog)
	else:
		deitados.append(jog)
	na_sombra = true
	for it in itens:
		_desenhar_arma_chao(it, SOMBRA / 3.0)
	for a in deitados:
		_desenhar_ator(a, SOMBRA / 3.0)
	for a in em_pe:
		_desenhar_ator(a, SOMBRA)
	na_sombra = false
	for it in itens:
		_desenhar_arma_chao(it)
	for a in deitados + em_pe:
		_desenhar_ator(a)
	for pt in portas:
		_desenhar_folha(pt)
	for b in balas:
		var rumo: Vector2 = b.vel.normalized()
		draw_line(b.ant - rumo * 8.0, b.pos, Color(1.0, 0.5, 0.1, 0.4), 2.5)
		draw_line(b.ant, b.pos, Color(1.0, 0.97, 0.75), 1.0)
	for pa in parts:
		draw_line(pa.pos - pa.vel * 0.025 - Vector2(pa.tam, 0) * 0.5, pa.pos + Vector2(pa.tam, 0) * 0.5, pa.cor, pa.tam)
	if flash > 0.0 and jog.vivo:
		var boca := jog.pos + Vector2.from_angle(jog.ang) * 15.0
		_estrela(boca, 9.0, Color(1.0, 0.55, 0.1, 0.9))
		_estrela(boca, 5.0, Color(1.0, 0.95, 0.7))


## Clarão do cano: estrela mais comprida para a frente.
func _estrela(centro: Vector2, raio: float, cor: Color) -> void:
	var pontas := PackedVector2Array()
	for k in 12:
		var r := raio * (1.0 if k % 2 == 0 else 0.35) * (1.6 if k == 0 else 1.0)
		pontas.append(centro + Vector2.from_angle(jog.ang + k * TAU / 12.0) * r)
	draw_colored_polygon(pontas, cor)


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
	var regiao := Rect2(trecho * T, 0, T, 8)
	draw_set_transform(de + SOMBRA, ang)
	draw_texture_rect_region(arte_vidro, Rect2(0, -4, T, 8), regiao, Color(0, 0, 0, 0.4))
	draw_set_transform(de, ang)
	draw_texture_rect_region(arte_vidro, Rect2(0, -4, T, 8), regiao)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _desenhar_vidro(x: int, y: int) -> void:
	var horiz := SOLIDO.contains(tile(x - 1, y)) or SOLIDO.contains(tile(x + 1, y))
	if arte_vidro != null:
		if horiz:
			_folha_de_vidro(Vector2(x * T, y * T + T / 2), 0.0, x % 2)
		else:
			_folha_de_vidro(Vector2(x * T + T / 2, y * T), PI / 2, y % 2)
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


func _desenhar_ator(a: Ator, desvio := Vector2.ZERO) -> void:
	var pers: String = SPRITE_DE[a.tipo]
	var pos := a.pos + desvio
	if a.morto or (a.tipo == "jog" and not a.vivo):
		var chave := pers + "/morte_" + a.morte
		_sprite(chave, int(a.t_chao * _fps(chave)), pos, a.ang, true)
		return
	if a.caido > 0.0 or a.derrotado:
		var chave := pers + "/caido"
		var q := int(a.t_chao * _fps(chave))
		if a.caido > 0.0 and a.caido < 0.3:
			q = int(a.caido * _fps(chave))  # levantando: a queda ao contrário
		_sprite(chave, q, pos, a.ang + PI, true)
		if a.derrotado and not na_sombra:
			draw_arc(a.pos, a.r + 6.0, 0, TAU, 24, Color("ffd23f"), 1.0)
		return
	var anda := a.vel.length() > 10.0
	var passada := PASSADA * (1.5 if a.tipo == "gigante" else 1.0)
	var executando := a == jog and not execucao.is_empty()
	if not na_sombra and not executando and not (usar_astra and a == jog):
		if anda:
			_sprite(pers + "/pernas", int(a.passo / passada * 16.0), a.pos, a.ang_pernas)
		else:
			_sprite(pers + "/pernas_parado", 0, a.pos, a.ang_pernas)
	var chave := pers + "/parado_sem"
	var quadro := 0
	var prender := false
	var id: String = a.arma.get("id", "")
	var golpe := pers + ("/golpe_" + id if id != "" else ("/arremesso" if a.arremessando else "/soco"))
	if executando:
		chave = execucao["anim"]
		quadro = int(execucao["t"] * execucao["fps"])
		prender = execucao["tipo"] != "final"
	elif id != "" and Armas.info(id)["tipo"] == "fogo" and a.swing > 0.0:
		chave = pers + "/tiro_" + id
		quadro = int((a.swing_dur - a.swing) * _fps(chave))
		prender = true
	elif a.ataque > 0.0 and sprites.has(golpe):
		# preparação do golpe (inimigos): quadros antes do impacto
		chave = golpe
		quadro = int((1.0 - a.ataque / a.ataque_dur) * (int(sprites[golpe].get("impacto", 1)) - 1))
	elif a.swing > 0.0 and sprites.has(golpe):
		chave = golpe
		quadro = int(sprites[golpe].get("impacto", 1)) - 1 + int((a.swing_dur - a.swing) * _fps(golpe))
		prender = true
	else:
		chave = pers + ("/andar_" if anda else "/parado_") + (id if id != "" else "sem")
		quadro = int(a.passo / passada * 8.0) if anda else int(tempo * _fps(chave))
	_sprite(chave, quadro, pos, a.ang, prender)
	if a.tipo != "jog" and not na_sombra:
		if a.carga > 0.0:
			draw_arc(a.pos, a.r + 4.0, 0, TAU, 20, Color(1, 0.2, 0.2, 0.8), 1.0)
		if a.tonto > 0.0:
			for k in 3:
				var ang := tempo * 5.0 + k * TAU / 3.0
				draw_rect(Rect2(a.pos + Vector2.from_angle(ang) * (a.r + 4.0) - Vector2.ONE * 1.5, Vector2.ONE * 3.0), Color("ffd23f"))
