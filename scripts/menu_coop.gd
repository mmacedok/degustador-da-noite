extends Control
## Telas do coop online: criar sala (mostra o código e o botão Copiar), entrar com um código e a sala,
## onde cada um escolhe o personagem e o P1 começa. Também desenha a mira enquanto o título aparece.

const Hud := preload("res://scripts/hud.gd")
const Personagens := preload("res://scripts/personagens.gd")

var jogo
var pagina := ""  # "", inicio, criar, entrar, sala
var fonte := FontFile.new()
var _paginas := {}
var _botao_coop: Button
var _codigo: Label
var _situacao: Dictionary = {}  # página -> Label de situação
var _campo: LineEdit
var _linhas_p: Array = []       # [Label do nome, botão <, botão >] de P1 e P2
var _comecar: Button
var _espera_p1: Label
var _copiado_t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	fonte.load_dynamic_font("res://arte/fontes/Jersey10-Regular.ttf")
	fonte.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	fonte.hinting = TextServer.HINTING_NONE
	theme = _tema()
	_botao_coop = _botao("COOP ONLINE [C]", abrir)
	add_child(_botao_coop)
	_botao_coop.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 6)
	_botao_coop.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_botao_coop.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_montar_inicio()
	_montar_criar()
	_montar_entrar()
	_montar_sala()
	var mira := Control.new()
	mira.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mira.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mira.draw.connect(func() -> void: jogo.hud.desenhar_mira(mira))
	add_child(mira)
	jogo.rede.mudou.connect(_rede_mudou)
	_mostrar("")


func aberto() -> bool:
	return pagina != ""


func abrir() -> void:
	jogo.rede.erro = ""
	_mostrar("inicio")


func _tema() -> Theme:
	var t := Theme.new()
	t.default_font = fonte
	t.default_font_size = 19
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("2a0f4a")
	normal.border_color = Hud.MAGENTA
	normal.set_border_width_all(1)
	normal.set_content_margin_all(2)
	var em_cima := normal.duplicate()
	em_cima.bg_color = Color("4a1a7a")
	em_cima.border_color = Hud.CIANO
	var apertado := em_cima.duplicate()
	apertado.bg_color = Hud.MAGENTA
	for tipo in ["Button", "LineEdit"]:
		t.set_stylebox("normal", tipo, normal)
		t.set_stylebox("focus", tipo, em_cima)
		t.set_color("font_color", tipo, Color.WHITE)
	t.set_stylebox("hover", "Button", em_cima)
	t.set_stylebox("pressed", "Button", apertado)
	t.set_stylebox("disabled", "Button", normal)
	t.set_color("font_hover_color", "Button", Hud.AMARELO)
	t.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.3))
	t.set_color("font_color", "Label", Color.WHITE)
	t.set_color("font_outline_color", "Label", Color.BLACK)
	t.set_constant("outline_size", "Label", 2)
	t.set_font_size("font_size", "LineEdit", 37)
	return t


func _pagina(nome: String, titulo: String) -> VBoxContainer:
	var fundo := ColorRect.new()
	fundo.color = Color(Hud.NOITE, 0.92)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(fundo)
	var caixa := VBoxContainer.new()
	caixa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caixa.alignment = BoxContainer.ALIGNMENT_CENTER
	caixa.add_theme_constant_override("separation", 5)
	fundo.add_child(caixa)
	_rotulo(caixa, titulo, 42, Hud.AMARELO)
	var situacao := _rotulo(caixa, "", 19, Hud.LILAS)
	situacao.autowrap_mode = TextServer.AUTOWRAP_WORD
	situacao.custom_minimum_size.x = 440
	_situacao[nome] = situacao
	_paginas[nome] = fundo
	return caixa


func _rotulo(pai: Control, texto: String, tam: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	pai.add_child(l)
	return l


func _botao(texto: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(acao)
	return b


func _botoes(pai: Control, lista: Array) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 8)
	for par in lista:
		var b := _botao(par[0], par[1])
		b.custom_minimum_size = Vector2(110, 20)
		fila.add_child(b)
	pai.add_child(fila)
	return fila


func _montar_inicio() -> void:
	var c := _pagina("inicio", "COOP ONLINE")
	_rotulo(c, "JOGUE COM UM AMIGO PELA INTERNET", 19, Color.WHITE)
	_botoes(c, [["CRIAR SALA", _criar], ["ENTRAR NA SALA", func() -> void: _mostrar("entrar")]])
	_botoes(c, [["VOLTAR", func() -> void: _mostrar("")]])


func _montar_criar() -> void:
	var c := _pagina("criar", "CRIAR SALA")
	_rotulo(c, "CÓDIGO DA SALA", 19, Color.WHITE)
	_codigo = _rotulo(c, "-----", 56, Hud.CIANO)
	_botoes(c, [["COPIAR", _copiar], ["CANCELAR", _cancelar]])
	_rotulo(c, "MANDE O CÓDIGO PARA O AMIGO. ELE ESCOLHE COOP > ENTRAR NA SALA E COLA.", 14, Hud.LILAS)


func _montar_entrar() -> void:
	var c := _pagina("entrar", "ENTRAR NA SALA")
	_rotulo(c, "COLE O CÓDIGO QUE O AMIGO MANDOU", 19, Color.WHITE)
	_campo = LineEdit.new()
	_campo.max_length = 8
	_campo.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_campo.placeholder_text = "ABCDE"
	_campo.custom_minimum_size = Vector2(150, 34)
	_campo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_campo.text_changed.connect(func(t: String) -> void:
		var col := _campo.caret_column
		_campo.text = t.to_upper()
		_campo.caret_column = col)
	_campo.text_submitted.connect(func(_t: String) -> void: _entrar())
	c.add_child(_campo)
	_botoes(c, [["COLAR", _colar], ["ENTRAR", _entrar], ["VOLTAR", _cancelar]])


func _montar_sala() -> void:
	var c := _pagina("sala", "SALA PRONTA")
	for k in 2:
		var fila := HBoxContainer.new()
		fila.alignment = BoxContainer.ALIGNMENT_CENTER
		fila.add_theme_constant_override("separation", 6)
		var rot := Label.new()
		rot.text = "P%d" % (k + 1)
		rot.add_theme_font_size_override("font_size", 28)
		rot.add_theme_color_override("font_color", Hud.AMARELO if k == 0 else Hud.CIANO)
		fila.add_child(rot)
		var menos := _botao("<", func() -> void: _trocar(k, -1))
		var nome := Label.new()
		nome.custom_minimum_size.x = 150
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nome.add_theme_font_size_override("font_size", 28)
		var mais := _botao(">", func() -> void: _trocar(k, 1))
		for b in [menos, mais]:
			b.custom_minimum_size = Vector2(20, 20)
		fila.add_child(menos)
		fila.add_child(nome)
		fila.add_child(mais)
		c.add_child(fila)
		_linhas_p.append([nome, menos, mais])
	_espera_p1 = _rotulo(c, "ESPERANDO O P1 COMEÇAR", 19, Hud.LILAS)
	var fila := _botoes(c, [["COMEÇAR", _comecar_partida], ["SAIR DA SALA", _cancelar]])
	_comecar = fila.get_child(0)


func _mostrar(nome: String) -> void:
	pagina = nome
	for p in _paginas:
		_paginas[p].visible = p == nome
	if nome == "entrar":
		_campo.text = ""
		_campo.grab_focus()
	_atualizar()


func _process(dt: float) -> void:
	var no_titulo: bool = jogo.tela == "titulo"
	visible = no_titulo
	if not no_titulo:
		return
	if jogo.rede.pronto() and pagina != "sala":
		_mostrar("sala")
	elif not jogo.rede.pronto() and pagina == "sala":
		_mostrar("inicio")
	_botao_coop.visible = pagina == ""
	if jogo.ent.get("pausa", false) and pagina != "":
		_cancelar() if pagina != "inicio" else _mostrar("")
	_copiado_t -= dt
	_atualizar()
	get_child(get_child_count() - 1).queue_redraw()


func _atualizar() -> void:
	var rede: Node = jogo.rede
	if pagina == "":
		return
	var texto := ""
	var cor := Hud.LILAS
	if rede.erro != "":
		texto = rede.erro
		cor = Hud.VERMELHO
	elif pagina == "criar":
		match rede.estado:
			"sinal": texto = "CRIANDO SALA..."
			"esperando": texto = "COPIADO! ESPERANDO O AMIGO ENTRAR..." if _copiado_t > 0.0 else "ESPERANDO O AMIGO ENTRAR..."
			"conectando": texto = "O AMIGO ENTROU. CONECTANDO..."
	elif pagina == "entrar" and rede.estado in ["sinal", "conectando"]:
		texto = "CONECTANDO..."
	var sit: Label = _situacao[pagina]
	sit.text = texto
	sit.add_theme_color_override("font_color", cor)
	if pagina == "criar":
		_codigo.text = rede.codigo if rede.codigo != "" else "-----"
	elif pagina == "sala":
		var anfitriao: bool = rede.papel == "anfitriao"
		for k in 2:
			var linha: Array = _linhas_p[k]
			var id: String = jogo.escolhidos[k] if k < jogo.escolhidos.size() else "degustador"
			linha[0].text = Personagens.LISTA[id]["nome"]
			var meu: bool = k == jogo.eu
			linha[1].visible = meu
			linha[2].visible = meu
		_comecar.visible = anfitriao
		_espera_p1.visible = not anfitriao


func _rede_mudou() -> void:
	if jogo.rede.erro != "" and pagina == "":
		_mostrar("inicio")
	_atualizar()


func _criar() -> void:
	_mostrar("criar")
	jogo.rede.criar()


func _entrar() -> void:
	jogo.rede.entrar(_campo.text)


func _copiar() -> void:
	if jogo.rede.codigo != "":
		DisplayServer.clipboard_set(jogo.rede.codigo)
		_copiado_t = 2.0


func _colar() -> void:
	_campo.text = DisplayServer.clipboard_get().strip_edges().to_upper().left(8)


func _cancelar() -> void:
	if jogo.rede_papel != "":
		jogo.sair_do_coop()
	else:
		jogo.rede.sair()
	jogo.rede.erro = ""
	_mostrar("inicio")


func _trocar(k: int, passo: int) -> void:
	var lista := Personagens.liberados()
	var atual: int = lista.find(jogo.escolhidos[k])
	var novo: String = lista[posmod(atual + passo, lista.size())]
	if jogo.rede_papel == "anfitriao":
		jogo.escolhidos[k] = novo
	else:
		jogo.rede.mandar_aviso({"escolha": novo})


func _comecar_partida() -> void:
	if jogo.rede_papel == "anfitriao":
		_mostrar("")
		jogo.nova_partida()


## Aviso que chegou do outro jogador.
func aviso(a: Dictionary) -> void:
	if jogo.rede_papel == "anfitriao" and a.has("escolha") and Personagens.liberados().has(a["escolha"]):
		jogo.escolhidos[1] = a["escolha"]
