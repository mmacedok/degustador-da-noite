extends RefCounted
## Assa o cenário de um andar em imagens de 1 pixel por unidade do mundo (ladrilho de 16):
## "chao" (pisos e móveis), "sombras" (com MARGEM em volta) e "paredes".

const T := 16
const MARGEM := 16
const SOLIDOS := "#TRK"

## Arte por tipo de ladrilho (piso, parede ou móvel), ex.: {"_": "res://arte/cenario/madeira.png"}.
## O PNG se repete em coordenadas do mundo. Tipo sem entrada aqui é desenhado por código.
const TEXTURAS := {}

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


static func assar(w: int, h: int, grade: Array[String], piso: Array[String]) -> Dictionary:
	var tam := Vector2i(w, h) * T
	var chao := Image.create(tam.x, tam.y, false, Image.FORMAT_RGBA8)
	var paredes := Image.create(tam.x, tam.y, false, Image.FORMAT_RGBA8)
	var artes := {}
	for tipo in TEXTURAS:
		var arte: Image = load(TEXTURAS[tipo]).get_image()
		arte.convert(Image.FORMAT_RGBA8)
		artes[tipo] = arte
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
					if artes.has("#"):
						_repetir(paredes, artes["#"], r)
					_parede(paredes, cheias, x, y, not artes.has("#"))
				continue
			_piso(chao, artes, piso[y * w + x], r, (x + y) % 2)
			match c:
				"T", "R", "K":
					if artes.has(c):
						_repetir(chao, artes[c], r)
					else:
						_movel(chao, c, r)
	return {"chao": chao, "paredes": paredes, "sombras": _sombras(w, h, grade, cheias)}


static func _piso(img: Image, artes: Dictionary, tipo: String, r: Rect2i, alterna: int) -> void:
	if artes.has(tipo):
		_repetir(img, artes[tipo], r)
	else:
		img.fill_rect(r, COR_PISO.get(tipo, COR_PISO["."])[alterna])


static func _repetir(img: Image, arte: Image, r: Rect2i) -> void:
	var origem := Vector2i(posmod(r.position.x, arte.get_width()), posmod(r.position.y, arte.get_height()))
	img.blend_rect(arte, Rect2i(origem, r.size), r.position)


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


## Volume visto de cima: topo com borda clara, contorno preto e a face da frente nas paredes viradas para o sul.
static func _parede(img: Image, cheias: Dictionary, x: int, y: int, corpo: bool) -> void:
	var p := Vector2i(x, y) * T
	var n := not cheias.has(Vector2i(x, y - 1))
	var s := not cheias.has(Vector2i(x, y + 1))
	var o := not cheias.has(Vector2i(x - 1, y))
	var l := not cheias.has(Vector2i(x + 1, y))
	var ret := func(rx: int, ry: int, rw: int, rh: int, cor: Color) -> void:
		img.fill_rect(Rect2i(p.x + rx, p.y + ry, rw, rh), cor)
	if corpo:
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
static func _sombras(w: int, h: int, grade: Array[String], cheias: Dictionary) -> Image:
	var img := Image.create(w * T + MARGEM * 2, h * T + MARGEM * 2, false, Image.FORMAT_RGBA8)
	var pecas: Array = []  # [retângulo, altura]
	for y in h:
		for x in w:
			var c := grade[y * w + x]
			if not SOLIDOS.contains(c) or (c == "#" and not cheias.has(Vector2i(x, y))):
				continue
			var r := Rect2i(x * T + MARGEM, y * T + MARGEM, T, T)
			pecas.append([r.grow(-1), 3] if c == "T" else [r, 6])
	for faixa in [[1.0, 0.22], [0.5, 0.45]]:
		for peca in pecas:
			var r: Rect2i = peca[0]
			var desce := Vector2i.ONE * int(peca[1] * faixa[0])
			img.fill_rect(Rect2i(r.position + desce, r.size), Color(0, 0, 0, faixa[1]))
	for peca in pecas:
		img.fill_rect(peca[0], Color(0, 0, 0, 0))
	return img
