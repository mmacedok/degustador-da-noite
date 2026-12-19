extends RefCounted
## Assa o cenário de um andar em imagens de 1 pixel por unidade do mundo (ladrilho de 16):
## "chao" (pisos e móveis), "sombras" (com MARGEM em volta) e "paredes".

const T := 16
const MARGEM := 16
const SOLIDOS := "#TRK"

## Cenários com arte própria; andar sem "tema" em mapas.gd é desenhado por código.
## Toda arte é "andar/nome": qualquer andar pode usar peça de outro.
## "pisos" diz qual PNG cobre cada letra de piso, repetido em coordenadas do mundo.
const PASTA := "res://arte/cenario/discord/andar%s/%s/%s.png"
const PISOS_COMUNS := {".": "1/granilite", ",": "1/carpete", ":": "3/grade", "=": "1/calcada", ";": "1/asfalto", "-": "1/faixa"}
const TEMAS := {
	"portaria": {"parede": "1", "vidro": "1/porta-vidro", "pisos": {}},
	"voz": {"parede": "2", "vidro": "2/vidro", "pisos": {",": "2/indigo"}},
	"moderacao": {"parede": "3", "vidro": "2/vidro", "pisos": {",": "3/carpete"}},
	"nitro": {"parede": "4", "vidro": "2/vidro", "pisos": {".": "4/marmore", ",": "4/vinho"}},
	"cobertura": {"parede": "5", "vidro": "2/vidro", "pisos": {",": "5/laje"}, "fora": "5/cidade"},
}
## Objetos dos temas: "altura" é o comprimento da sombra (sem ela, fica rente ao chão);
## "solido" bloqueia a passagem (balas passam por cima); "opaco" também para bala e visão.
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
	"telao": {"altura": 4, "solido": true},
	"mesa": {"altura": 4, "solido": true},
	"mesa-dupla": {"altura": 4, "solido": true},
	"rack": {"altura": 6, "solido": true, "opaco": true},
	"antena": {"altura": 5, "solido": true},
	"pulpito": {"altura": 4, "solido": true},
	"cadeira": {"altura": 3},
	"poltrona": {"altura": 3},
	"maleta": {"altura": 2},
	"lol": {"altura": 2},
	"ban": {"altura": 2},
	"nitro": {"altura": 2},
	"pagar": {"altura": 2},
	"senha-002": {"altura": 2},
	"xingamento": {"altura": 2},
	"oferta": {"altura": 2},
	"lixo": {"altura": 2},
	"pizza": {"altura": 1},
	"lata": {"altura": 1},
	"colete": {"altura": 1},
	"teclado": {"altura": 1},
	"contrato": {"altura": 1},
	"grafico": {"altura": 1},
	"jarra": {"altura": 2},
	"nota": {"altura": 1},
	"recibos": {"altura": 1},
	"etiqueta": {"altura": 1},
	"decretos": {"altura": 1},
	"cabos": {},
	"voz": {},
	"mancha": {},
	"fedor": {},
	"imposto": {},
	"heliponto-grande": {},
	"palco": {"altura": 3},
	"painel-campanha": {"altura": 2},
	"bandeirinhas": {"altura": 3},
	"confete": {},
	"holofote": {},
	"urna": {"altura": 3},
	"caixa-som": {"altura": 5, "solido": true},
	"exaustor": {"altura": 4, "solido": true},
	"caixa-dagua": {"altura": 6, "solido": true, "opaco": true},
	"grade-comicio": {"altura": 2, "solido": true},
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
const QUINAS_DIAG := [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]

static var _cache_arte := {}
static var _cache_girado := {}


static func assar(w: int, h: int, grade: Array[String], piso: Array[String], tema := "",
		objetos: Array = []) -> Dictionary:
	var tam := Vector2i(w, h) * T
	var chao := Image.create(tam.x, tam.y, false, Image.FORMAT_RGBA8)
	var artes := {}
	var trilhos: Array[Image] = []  # parede do tema: trecho deitado e trecho em pé
	if tema != "":
		var pisos: Dictionary = PISOS_COMUNS.merged(TEMAS[tema]["pisos"], true)
		for tipo in pisos:
			artes[tipo] = arte("pisos", pisos[tipo])
		var lado: String = TEMAS[tema]["parede"]
		trilhos = [arte("paredes", lado + "/parede-h"), arte("paredes", lado + ("/parede-v" if lado == "1" else "/parede-h-v"))]
	var cheias := PackedByteArray()  # paredes visíveis (o miolo de blocos maciços fica vazio e mostra o fundo)
	cheias.resize(w * h)
	for y in h:
		var row := y * w
		for x in w:
			if grade[row + x] == "#" and not _miolo(w, h, grade, x, y):
				cheias[row + x] = 1
	var paredes := Image.create(tam.x, tam.y, false, Image.FORMAT_RGBA8)
	var fundo_parede := trilhos[0].get_pixel(0, 0) if not trilhos.is_empty() else Color.TRANSPARENT
	for y in h:
		var row := y * w
		for x in w:
			var c := grade[row + x]
			if c == "#":
				if cheias[row + x] == 1:
					if trilhos.is_empty():
						_parede(paredes, w, h, cheias, x, y)
					elif trilhos[0].get_height() == T:
						_parede_grossa(paredes, trilhos, w, h, cheias, x, y)
					else:
						_parede_tema(paredes, trilhos, fundo_parede, w, h, cheias, x, y)
				continue
			var r := Rect2i(x * T, y * T, T, T)
			_piso(chao, artes, piso[row + x], r, (x + y) & 1)
			if c == "T" or c == "R" or c == "K":
				_movel(chao, c, r)
	for o in objetos:
		var img: Image = o["arte"]
		chao.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), o["pos"])
	return {"chao": chao, "paredes": paredes, "sombras": _sombras(w, h, grade, cheias, objetos)}


static func vidro(tema: String) -> Image:
	return arte("paredes", TEMAS[tema]["vidro"])


## Uma peça: tipo é "pisos", "paredes" ou "objetos"; nome é "andar/nome".
static func arte(tipo: String, nome: String) -> Image:
	var chave := tipo + "/" + nome
	if _cache_arte.has(chave):
		return _cache_arte[chave]
	var caminho := PASTA % [nome.get_slice("/", 0), tipo, nome.get_slice("/", 1)]
	var img := Image.new()
	var bytes := FileAccess.get_file_as_bytes(caminho)
	if not bytes.is_empty():
		img.load_png_from_buffer(bytes)
	else:
		push_error("Imagem não encontrada: " + caminho)
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	_cache_arte[chave] = img
	return img


## Lista de [nome, centro em ladrilhos, ângulo em graus] de um andar, pronta para colidir e desenhar.
static func objetos(lista: Array) -> Array:
	var prontos: Array = []
	for item in lista:
		var nome: String = item[0]
		var graus: float = item[2] if item.size() > 2 else 0.0
		var img: Image
		if is_zero_approx(graus):
			img = arte("objetos", nome)
		else:
			var gchave := nome + ":" + str(graus)
			if _cache_girado.has(gchave):
				img = _cache_girado[gchave]
			else:
				img = _girar(arte("objetos", nome), graus)
				_cache_girado[gchave] = img
		var pos := Vector2i((Vector2(item[1]) * T - Vector2(img.get_size()) / 2.0).round())
		var info: Dictionary = OBJETOS[nome.get_slice("/", 1)]
		prontos.append({"nome": nome, "arte": img, "pos": pos, "altura": info.get("altura", 0),
			"solido": info.get("solido", false), "opaco": info.get("opaco", false)})
	return prontos


## Gira no sentido horário sem criar cores novas (vizinho mais próximo).
static func _girar(img: Image, graus: float) -> Image:
	if is_zero_approx(graus):
		return img
	var ang := deg_to_rad(graus)
	var src_w := img.get_width()
	var src_h := img.get_height()
	var de := Vector2(src_w, src_h)
	var cosa := absf(cos(ang))
	var sena := absf(sin(ang))
	var para := Vector2i(ceili(de.x * cosa + de.y * sena - 0.01), ceili(de.x * sena + de.y * cosa - 0.01))
	var src := img.get_data()
	var dst := PackedByteArray()
	dst.resize(para.x * para.y * 4)
	var half_para := Vector2(para) / 2.0
	var half_de := de / 2.0
	for y in para.y:
		var row_dst := y * para.x * 4
		for x in para.x:
			var p := (Vector2(x + 0.5, y + 0.5) - half_para).rotated(-ang) + half_de
			if p.x >= 0.0 and p.y >= 0.0 and p.x < de.x and p.y < de.y:
				dst.encode_u32(row_dst + x * 4, src.decode_u32((int(p.y) * src_w + int(p.x)) * 4))
	return Image.create_from_data(para.x, para.y, false, Image.FORMAT_RGBA8, dst)


static func _piso(img: Image, artes: Dictionary, tipo: String, r: Rect2i, alterna: int) -> void:
	if artes.has(tipo):
		_repetir(img, artes[tipo], r)
	else:
		img.fill_rect(r, COR_PISO.get(tipo, COR_PISO["."])[alterna])


static func _repetir(img: Image, padrao: Image, r: Rect2i) -> void:
	var origem := Vector2i(posmod(r.position.x, padrao.get_width()), posmod(r.position.y, padrao.get_height()))
	img.blit_rect(padrao, Rect2i(origem, r.size), r.position)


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
	var y0 := maxi(0, y - 1)
	var y1 := mini(h, y + 2)
	var x0 := maxi(0, x - 1)
	var x1 := mini(w, x + 2)
	for yy in range(y0, y1):
		var row := yy * w
		for xx in range(x0, x1):
			if grade[row + xx] != "#":
				return false
	return true


static func _tem_cheia(w: int, h: int, cheias: PackedByteArray, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < w and y < h and cheias[y * w + x] == 1


## Parede do tema com arte da largura do ladrilho (16 px), em meia-esquadria nos cantos.
static func _parede_grossa(img: Image, trilhos: Array[Image], w: int, h: int, cheias: PackedByteArray, x: int, y: int) -> void:
	var n := not _tem_cheia(w, h, cheias, x, y - 1)
	var s := not _tem_cheia(w, h, cheias, x, y + 1)
	var o := not _tem_cheia(w, h, cheias, x - 1, y)
	var l := not _tem_cheia(w, h, cheias, x + 1, y)
	var deitado := trilhos[0]
	var em_pe := trilhos[1]
	var origem := Vector2i(x, y) * T
	var sx := origem.x % deitado.get_width()
	var sy := origem.y % em_pe.get_height()
	if not (o or l):
		img.blit_rect(deitado, Rect2i(sx, 0, T, T), origem)
		return
	if not (n or s):
		img.blit_rect(em_pe, Rect2i(0, sy, T, T), origem)
		return
	for py in T:
		var dh := mini(py if n else T, T - 1 - py if s else T)
		for px in T:
			var dv := mini(px if o else T, T - 1 - px if l else T)
			img.set_pixel(origem.x + px, origem.y + py,
				deitado.get_pixel(sx + px, py) if dh <= dv else em_pe.get_pixel(px, sy + py))


## Parede do tema: um trilho de 8 px em cada lado exposto, em meia-esquadria nos cantos.
static func _parede_tema(img: Image, trilhos: Array[Image], fundo: Color,
		w: int, h: int, cheias: PackedByteArray, x: int, y: int) -> void:
	var px0 := x * T
	var py0 := y * T
	var tem_n := _tem_cheia(w, h, cheias, x, y - 1)
	var tem_s := _tem_cheia(w, h, cheias, x, y + 1)
	var tem_o := _tem_cheia(w, h, cheias, x - 1, y)
	var tem_l := _tem_cheia(w, h, cheias, x + 1, y)
	var n := not tem_n
	var s := not tem_s
	var o := not tem_o
	var l := not tem_l
	var q_no := tem_o and tem_n and not _tem_cheia(w, h, cheias, x - 1, y - 1)
	var q_nl := tem_l and tem_n and not _tem_cheia(w, h, cheias, x + 1, y - 1)
	var q_so := tem_o and tem_s and not _tem_cheia(w, h, cheias, x - 1, y + 1)
	var q_sl := tem_l and tem_s and not _tem_cheia(w, h, cheias, x + 1, y + 1)
	var deitado := trilhos[0]
	var em_pe := trilhos[1]
	var dw := deitado.get_width()
	var vh := em_pe.get_height()
	var sem_quina := not (q_no or q_nl or q_so or q_sl)
	# Trechos retos (grande maioria das paredes): cópia direta em blocos sem loop por pixel
	if sem_quina and not o and not l and (px0 % dw) + T <= dw:
		var sx := px0 % dw
		if n:
			img.blit_rect(deitado, Rect2i(sx, 0, T, 8), Vector2i(px0, py0))
		else:
			img.fill_rect(Rect2i(px0, py0, T, 8), fundo)
		if s:
			img.blit_rect(deitado, Rect2i(sx, 0, T, 8), Vector2i(px0, py0 + 8))
		else:
			img.fill_rect(Rect2i(px0, py0 + 8, T, 8), fundo)
		return
	if sem_quina and not n and not s and (py0 % vh) + T <= vh:
		var sy := py0 % vh
		if o:
			img.blit_rect(em_pe, Rect2i(0, sy, 8, T), Vector2i(px0, py0))
		else:
			img.fill_rect(Rect2i(px0, py0, 8, T), fundo)
		if l:
			img.blit_rect(em_pe, Rect2i(0, sy, 8, T), Vector2i(px0 + 8, py0))
		else:
			img.fill_rect(Rect2i(px0 + 8, py0, 8, T), fundo)
		return
	for py in T:
		var dh := mini(py if n else T, T - 1 - py if s else T)
		var py8 := py & 7
		var q_esq := q_no if py < 8 else q_so
		var q_dir := q_nl if py < 8 else q_sl
		for px in T:
			var dv := mini(px if o else T, T - 1 - px if l else T)
			var trecho_h := dh <= dv
			var cabe := mini(dh, dv) < 8
			if not cabe:
				if px < 8:
					if q_esq:
						cabe = true
						trecho_h = (px & 7) >= py8
				elif q_dir:
					cabe = true
					trecho_h = (px & 7) < py8
			var cor := fundo
			if cabe:
				cor = deitado.get_pixel((px0 + px) % dw, py8) if trecho_h \
					else em_pe.get_pixel(px & 7, (py0 + py) % vh)
			img.set_pixel(px0 + px, py0 + py, cor)


## Volume visto de cima: topo com borda clara, contorno preto e a face da frente nas paredes viradas para o sul.
static func _parede(img: Image, w: int, h: int, cheias: PackedByteArray, x: int, y: int) -> void:
	var px := x * T
	var py := y * T
	var n := not _tem_cheia(w, h, cheias, x, y - 1)
	var s := not _tem_cheia(w, h, cheias, x, y + 1)
	var o := not _tem_cheia(w, h, cheias, x - 1, y)
	var l := not _tem_cheia(w, h, cheias, x + 1, y)
	img.fill_rect(Rect2i(px, py, T, T), TOPO)
	# friso com rebite ao longo do sentido da parede
	if not o or not l:
		var de := 4 if o else 0
		img.fill_rect(Rect2i(px + de, py + 6, (12 if l else 16) - de, 3), SULCO)
	if not n or not s:
		var de := 4 if n else 0
		img.fill_rect(Rect2i(px + 6, py + de, 3, (9 if s else 16) - de), SULCO)
	img.fill_rect(Rect2i(px + 6, py + 6, 2, 2), PREGO)
	if o:
		img.fill_rect(Rect2i(px, py, 1, T), Color.BLACK)
		img.fill_rect(Rect2i(px + 1, py, 2, T), LUZ)
	if l:
		img.fill_rect(Rect2i(px + 13, py, 2, T), MEIA_LUZ)
		img.fill_rect(Rect2i(px + 15, py, 1, T), Color.BLACK)
	if n:
		img.fill_rect(Rect2i(px, py, T, 1), Color.BLACK)
		img.fill_rect(Rect2i(px + (1 if o else 0), py + 1, T - int(o) - int(l), 2), LUZ)
	if s:
		img.fill_rect(Rect2i(px, py + 10, T, 1), LUZ)
		img.fill_rect(Rect2i(px, py + 11, T, 4), FACE)
		img.fill_rect(Rect2i(px, py + 15, T, 1), Color.BLACK)
		if o:
			img.fill_rect(Rect2i(px, py + 10, 1, 6), Color.BLACK)
		if l:
			img.fill_rect(Rect2i(px + 15, py + 10, 1, 6), Color.BLACK)
	# quinas internas
	for d: Vector2i in QUINAS_DIAG:
		if _tem_cheia(w, h, cheias, x + d.x, y) and _tem_cheia(w, h, cheias, x, y + d.y) \
				and not _tem_cheia(w, h, cheias, x + d.x, y + d.y):
			var cx: int = 0 if d.x < 0 else 13
			var cy: int = 0 if d.y < 0 else 13
			img.fill_rect(Rect2i(px + cx, py + cy, 3, 3), LUZ)
			img.fill_rect(Rect2i(px + (cx if d.x < 0 else cx + 2), py + (cy if d.y < 0 else cy + 2), 1, 1), Color.BLACK)


## Sombra projetada para sudeste, em duas faixas (dura junto da peça, fraca mais longe).
static func _sombras(w: int, h: int, grade: Array[String], cheias: PackedByteArray, objetos: Array) -> Image:
	var img := Image.create(w * T + MARGEM * 2, h * T + MARGEM * 2, false, Image.FORMAT_RGBA8)
	var pecas: Array = []  # [retângulo, altura]
	for y in h:
		var row := y * w
		for x in w:
			var c := grade[row + x]
			if not SOLIDOS.contains(c) or (c == "#" and cheias[row + x] == 0):
				continue
			var r := Rect2i(x * T + MARGEM, y * T + MARGEM, T, T)
			pecas.append([r.grow(-1), 3] if c == "T" else [r, 6])
	var altos: Array = []
	var tintas := {}  # Vector2i -> Image reutilizável do mesmo tamanho da máscara
	for o in objetos:
		var sz: Vector2i = (o["arte"] as Image).get_size()
		if not tintas.has(sz):
			tintas[sz] = Image.create(sz.x, sz.y, false, Image.FORMAT_RGBA8)
		if o["altura"] > 0:
			altos.append(o)
	for faixa in [[1.0, 0.22], [0.5, 0.45]]:
		var cor := Color(0, 0, 0, faixa[1])
		for peca in pecas:
			var r: Rect2i = peca[0]
			var desce := Vector2i.ONE * int(peca[1] * faixa[0])
			img.fill_rect(Rect2i(r.position + desce, r.size), cor)
		if not altos.is_empty():
			for t_img: Image in tintas.values():
				t_img.fill(cor)
			for o in altos:
				var forma: Image = o["arte"]
				var sz := forma.get_size()
				img.blit_rect_mask(tintas[sz], forma, Rect2i(Vector2i.ZERO, sz),
					o["pos"] + Vector2i.ONE * (MARGEM + ceili(o["altura"] * faixa[0])))
	for peca in pecas:
		img.fill_rect(peca[0], Color(0, 0, 0, 0))
	if not objetos.is_empty():
		var transp := Color(0, 0, 0, 0)
		for t_img: Image in tintas.values():
			t_img.fill(transp)
		for o in objetos:
			var forma: Image = o["arte"]
			var sz := forma.get_size()
			img.blit_rect_mask(tintas[sz], forma, Rect2i(Vector2i.ZERO, sz),
				o["pos"] + Vector2i.ONE * MARGEM)
	return img
