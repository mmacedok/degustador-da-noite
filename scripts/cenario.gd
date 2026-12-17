extends RefCounted
## Assa o cenário de um andar em imagens de 1 pixel por unidade do mundo (ladrilho de 16):
## "chao" (pisos e móveis), "sombras" (com MARGEM em volta) e "paredes".

const T := 16
const MARGEM := 16
const SOLIDOS := "#TRK"

## Cenários com arte própria; andar sem "tema" em mapas.gd é desenhado por código.
## "pisos" diz qual PNG cobre cada letra de piso, repetido em coordenadas do mundo.
const TEMAS := {
	"portaria": {
		"pasta": "res://arte/cenario/discord/andar1/",
		"pisos": {",": "carpete", ".": "granilite", "=": "calcada", ";": "asfalto", "-": "faixa"},
	},
}
## Objetos dos temas: "altura" é o comprimento da sombra (sem ela, fica rente ao chão);
## "solido" bloqueia a passagem (balas passam por cima).
const OBJETOS := {
	"onix-hatch-preto": {"altura": 5, "solido": true},
	"planta": {"altura": 5, "solido": true},
	"bebedouro": {"altura": 5, "solido": true},
	"mesa-servico": {"altura": 4, "solido": true},
	"sofa": {"altura": 4, "solido": true},
	"balcao-modulo": {"altura": 4, "solido": true},
	"maquina-senhas": {"altura": 4, "solido": true},
	"cadeira-espera": {"altura": 3},
	"lixeira": {"altura": 2},
	"fila-fita": {"altura": 2},
	"cartaz-hackeada": {"altura": 2},
	"cartaz-reclamacao": {"altura": 2},
	"cartaz-suporte": {"altura": 2},
	"painel-senha-001": {"altura": 2},
	"pasta-documentos": {"altura": 1},
	"campainha": {"altura": 1},
	"celular": {"altura": 1},
	"copo": {"altura": 1},
	"papel-amassado": {"altura": 1},
	"senha-pisada": {},
	"risco-piso": {},
	"capacho": {},
}

const COR_PISO := {
	".": [Color("2c2636"), Color("353042")], ",": [Color("3a3346"), Color("3d3649")],
	"~": [Color("8d8b99"), Color("96949f")], ":": [Color("2b3038"), Color("30363f")],
	";": [Color("1d1c22"), Color("201f26")], "=": [Color("47444f"), Color("4b4853")],
	"_": [Color("5a3d2a"), Color("61432e")], "\"": [Color("432a5a"), Color("4a2f63")],
	"+": [Color("4b4853"), Color("4b4853")],
}

const TOPO := Color("3d2a6b")
const SULCO := Color("241846")
const LUZ := Color("9a78e0")
const MEIA_LUZ := Color("6a4bb0")
const FACE := Color("1c1134")
const PREGO := Color("c9b2ff")


static func assar(w: int, h: int, grade: Array[String], piso: Array[String], tema := "",
		objetos: Array = []) -> Dictionary:
	var tam := Vector2i(w, h) * T
	var chao := Image.create(tam.x, tam.y, false, Image.FORMAT_RGBA8)
	var paredes := Image.create(tam.x, tam.y, false, Image.FORMAT_RGBA8)
	var artes := {}
	var trilhos: Array[Image] = []  # parede do tema: trecho deitado e trecho em pé
	if tema != "":
		var pisos: Dictionary = TEMAS[tema]["pisos"]
		for tipo in pisos:
			artes[tipo] = arte(tema, "pisos/" + pisos[tipo])
		trilhos = [arte(tema, "paredes/parede-h"), arte(tema, "paredes/parede-v")]
	var cheias := {}  # paredes visíveis (o miolo de blocos maciços fica vazio e mostra o fundo)
	for y in h:
		for x in w:
			if grade[y * w + x] == "#" and not _miolo(w, h, grade, x, y):
				cheias[Vector2i(x, y)] = true
	for y in h:
		for x in w:
			var c := grade[y * w + x]
			var r := Rect2i(x * T, y * T, T, T)
			if c == "#":
				if cheias.has(Vector2i(x, y)):
					if trilhos.is_empty():
						_parede(paredes, cheias, x, y)
					else:
						_parede_tema(paredes, trilhos, cheias, x, y)
				continue
			_piso(chao, artes, piso[y * w + x], r, (x + y) % 2)
			if c in ["T", "R", "K"]:
				_movel(chao, c, r)
	for o in objetos:
		var img: Image = o["arte"]
		chao.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), o["pos"])
	return {"chao": chao, "paredes": paredes, "sombras": _sombras(w, h, grade, cheias, objetos)}


static func arte(tema: String, nome: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(TEMAS[tema]["pasta"] + nome + ".png"))
	img.convert(Image.FORMAT_RGBA8)
	return img


## Lista de [nome, centro em ladrilhos, ângulo em graus] de um andar, pronta para colidir e desenhar.
static func objetos(tema: String, lista: Array) -> Array:
	var prontos: Array = []
	var artes := {}
	for item in lista:
		var nome: String = item[0]
		if not artes.has(nome):
			artes[nome] = arte(tema, "objetos/" + nome)
		var img := _girar(artes[nome], item[2] if item.size() > 2 else 0.0)
		var pos := Vector2i((Vector2(item[1]) * T - Vector2(img.get_size()) / 2.0).round())
		var info: Dictionary = OBJETOS[nome]
		prontos.append({"nome": nome, "arte": img, "pos": pos, "altura": info.get("altura", 0),
			"solido": info.get("solido", false)})
	return prontos


## Gira no sentido horário sem criar cores novas (vizinho mais próximo).
static func _girar(img: Image, graus: float) -> Image:
	if is_zero_approx(graus):
		return img
	var ang := deg_to_rad(graus)
	var de := Vector2(img.get_size())
	var cosa := absf(cos(ang))
	var sena := absf(sin(ang))
	var para := Vector2i(ceili(de.x * cosa + de.y * sena - 0.01), ceili(de.x * sena + de.y * cosa - 0.01))
	var novo := Image.create(para.x, para.y, false, Image.FORMAT_RGBA8)
	for y in para.y:
		for x in para.x:
			var p := (Vector2(x + 0.5, y + 0.5) - Vector2(para) / 2.0).rotated(-ang) + de / 2.0
			if p.x >= 0.0 and p.y >= 0.0 and p.x < de.x and p.y < de.y:
				novo.set_pixel(x, y, img.get_pixel(int(p.x), int(p.y)))
	return novo


static func _piso(img: Image, artes: Dictionary, tipo: String, r: Rect2i, alterna: int) -> void:
	if artes.has(tipo):
		_repetir(img, artes[tipo], r)
	else:
		img.fill_rect(r, COR_PISO.get(tipo, COR_PISO["."])[alterna])


static func _repetir(img: Image, padrao: Image, r: Rect2i) -> void:
	var origem := Vector2i(posmod(r.position.x, padrao.get_width()), posmod(r.position.y, padrao.get_height()))
	img.blend_rect(padrao, Rect2i(origem, r.size), r.position)


static func _movel(img: Image, tipo: String, r: Rect2i) -> void:
	match tipo:
		"T":
			img.fill_rect(r.grow(-1), Color("5b4232"))
		"R":
			img.fill_rect(r, Color("15161c"))
			img.fill_rect(r.grow(-2), Color("22242d"))
		"K":
			img.fill_rect(r, Color("101014"))


static func _miolo(w: int, h: int, grade: Array[String], x: int, y: int) -> bool:
	for yy in range(maxi(0, y - 1), mini(h, y + 2)):
		for xx in range(maxi(0, x - 1), mini(w, x + 2)):
			if grade[yy * w + xx] != "#":
				return false
	return true


## Parede do tema: um trilho de 8 px em cada lado exposto, em meia-esquadria nos cantos.
static func _parede_tema(img: Image, trilhos: Array[Image], cheias: Dictionary, x: int, y: int) -> void:
	var p := Vector2i(x, y) * T
	var n := not cheias.has(Vector2i(x, y - 1))
	var s := not cheias.has(Vector2i(x, y + 1))
	var o := not cheias.has(Vector2i(x - 1, y))
	var l := not cheias.has(Vector2i(x + 1, y))
	var deitado := trilhos[0]
	var em_pe := trilhos[1]
	var fundo := deitado.get_pixel(0, 0)
	for py in T:
		for px in T:
			var dh := mini(py if n else T, T - 1 - py if s else T)  # distância à beira exposta
			var dv := mini(px if o else T, T - 1 - px if l else T)
			var trecho_h := dh <= dv
			var cabe := mini(dh, dv) < 8
			if not cabe:
				# quina interna: os trilhos dos vizinhos fazem a curva
				var dx := -1 if px < 8 else 1
				var dy := -1 if py < 8 else 1
				if cheias.has(Vector2i(x + dx, y)) and cheias.has(Vector2i(x, y + dy)) \
						and not cheias.has(Vector2i(x + dx, y + dy)):
					cabe = true
					trecho_h = px % 8 < py % 8 if dx > 0 else px % 8 >= py % 8
			var cor := fundo
			if cabe:
				cor = deitado.get_pixel((p.x + px) % deitado.get_width(), py % 8) if trecho_h \
					else em_pe.get_pixel(px % 8, (p.y + py) % em_pe.get_height())
			img.set_pixel(p.x + px, p.y + py, cor)


## Volume visto de cima: topo com borda clara, contorno preto e a face da frente nas paredes viradas para o sul.
static func _parede(img: Image, cheias: Dictionary, x: int, y: int) -> void:
	var p := Vector2i(x, y) * T
	var n := not cheias.has(Vector2i(x, y - 1))
	var s := not cheias.has(Vector2i(x, y + 1))
	var o := not cheias.has(Vector2i(x - 1, y))
	var l := not cheias.has(Vector2i(x + 1, y))
	var ret := func(rx: int, ry: int, rw: int, rh: int, cor: Color) -> void:
		img.fill_rect(Rect2i(p.x + rx, p.y + ry, rw, rh), cor)
	ret.call(0, 0, T, T, TOPO)
	# friso com rebite ao longo do sentido da parede
	if not o or not l:
		var de := 4 if o else 0
		ret.call(de, 6, (12 if l else 16) - de, 3, SULCO)
	if not n or not s:
		var de := 4 if n else 0
		ret.call(6, de, 3, (9 if s else 16) - de, SULCO)
	ret.call(6, 6, 2, 2, PREGO)
	if o:
		ret.call(0, 0, 1, T, Color.BLACK)
		ret.call(1, 0, 2, T, LUZ)
	if l:
		ret.call(13, 0, 2, T, MEIA_LUZ)
		ret.call(15, 0, 1, T, Color.BLACK)
	if n:
		ret.call(0, 0, T, 1, Color.BLACK)
		ret.call(1 if o else 0, 1, T - int(o) - int(l), 2, LUZ)
	if s:
		ret.call(0, 10, T, 1, LUZ)
		ret.call(0, 11, T, 4, FACE)
		ret.call(0, 15, T, 1, Color.BLACK)
		if o:
			ret.call(0, 10, 1, 6, Color.BLACK)
		if l:
			ret.call(15, 10, 1, 6, Color.BLACK)
	# quinas internas
	for d in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		if cheias.has(Vector2i(x + d.x, y)) and cheias.has(Vector2i(x, y + d.y)) and not cheias.has(Vector2i(x, y) + d):
			var cx: int = 0 if d.x < 0 else 13
			var cy: int = 0 if d.y < 0 else 13
			ret.call(cx, cy, 3, 3, LUZ)
			ret.call(cx if d.x < 0 else cx + 2, cy if d.y < 0 else cy + 2, 1, 1, Color.BLACK)


## Sombra projetada para sudeste, em duas faixas (dura junto da peça, fraca mais longe).
static func _sombras(w: int, h: int, grade: Array[String], cheias: Dictionary, objetos: Array) -> Image:
	var img := Image.create(w * T + MARGEM * 2, h * T + MARGEM * 2, false, Image.FORMAT_RGBA8)
	var pecas: Array = []  # [retângulo, altura]
	for y in h:
		for x in w:
			var c := grade[y * w + x]
			if not SOLIDOS.contains(c) or (c == "#" and not cheias.has(Vector2i(x, y))):
				continue
			var r := Rect2i(x * T + MARGEM, y * T + MARGEM, T, T)
			pecas.append([r.grow(-1), 3] if c == "T" else [r, 6])
	var altos := objetos.filter(func(o): return o["altura"] > 0)
	for faixa in [[1.0, 0.22], [0.5, 0.45]]:
		for peca in pecas:
			var r: Rect2i = peca[0]
			var desce := Vector2i.ONE * int(peca[1] * faixa[0])
			img.fill_rect(Rect2i(r.position + desce, r.size), Color(0, 0, 0, faixa[1]))
		for o in altos:
			_silhueta(img, o, Color(0, 0, 0, faixa[1]), MARGEM + ceili(o["altura"] * faixa[0]))
	for peca in pecas:
		img.fill_rect(peca[0], Color(0, 0, 0, 0))
	for o in objetos:
		_silhueta(img, o, Color(0, 0, 0, 0), MARGEM)
	return img


## Pinta a forma do objeto com uma cor só, deslocada na diagonal.
static func _silhueta(img: Image, objeto: Dictionary, cor: Color, desvio: int) -> void:
	var forma: Image = objeto["arte"]
	var tinta := Image.create(forma.get_width(), forma.get_height(), false, Image.FORMAT_RGBA8)
	tinta.fill(cor)
	img.blit_rect_mask(tinta, forma, Rect2i(Vector2i.ZERO, forma.get_size()), objeto["pos"] + Vector2i.ONE * desvio)
