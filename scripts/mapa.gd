extends RefCounted
## Mapa do andar (Tab ou M): mostra as salas em que você já entrou e quem ainda falta nelas.
## Com poucos inimigos restando, mostra onde estão mesmo em sala desconhecida.

const Mapas := preload("res://scripts/mapas.gd")
const PX := 4          # pixels da imagem por ladrilho
const ULTIMOS := 3
const PISO := {".": "3d4a78", ",": "47336e", ":": "2c4a5c", "=": "565a78", ";": "262a44", "-": "5a5236"}
const PAREDE := Color("c9b2ff")
const MOVEL := Color("6f5aa8")

var jogo
var aberto := false
var _salas := PackedInt32Array()   # número da sala de cada ladrilho; 0 = parede, porta ou vidro
var _vistas := {}
var _andar := -1
var _tex: ImageTexture
var _suja := true


func _init(j) -> void:
	jogo = j


func esquecer() -> void:
	_andar = -1


## Chamado a cada vez que o andar (re)começa: morrer não apaga o que já foi descoberto.
func preparar(andar: int) -> void:
	aberto = false
	if andar == _andar:
		return
	_andar = andar
	_vistas.clear()
	_suja = true
	_salas = PackedInt32Array()
	_salas.resize(jogo.w * jogo.h)
	var n := 0
	for k in _salas.size():
		if _salas[k] == 0 and not _divide(k):
			n += 1
			_encher(k, n)


func _divide(k: int) -> bool:
	return "#vD".contains(jogo.grade[k])


func _encher(ini: int, n: int) -> void:
	var pilha := [ini]
	_salas[ini] = n
	while not pilha.is_empty():
		var k: int = pilha.pop_back()
		for q in [k - 1, k + 1, k - jogo.w, k + jogo.w]:
			if q >= 0 and q < _salas.size() and _salas[q] == 0 and not _divide(q):
				_salas[q] = n
				pilha.append(q)


func sala(p: Vector2) -> int:
	var x := floori(p.x / 16.0)
	var y := floori(p.y / 16.0)
	return _salas[y * jogo.w + x] if x >= 0 and y >= 0 and x < jogo.w and y < jogo.h else 0


func descobrir() -> void:
	for j in jogo.jogadores:
		var s := sala(j.pos)
		if s > 0 and not _vistas.has(s):
			_vistas[s] = true
			_suja = true


func _pintar() -> void:
	_suja = false
	var img := Image.create(jogo.w * PX, jogo.h * PX, false, Image.FORMAT_RGBA8)
	for y in jogo.h:
		for x in jogo.w:
			var k: int = y * jogo.w + x
			var r := Rect2i(x * PX, y * PX, PX, PX)
			var c: String = jogo.grade[k]
			if _vistas.has(_salas[k]):
				var cor := Color(PISO.get(jogo.piso[k], "3d4a78"))
				img.fill_rect(r, cor.lightened(0.04) if (x + y) % 2 == 0 else cor)
				if "ORTK".contains(c):
					img.fill_rect(r, MOVEL)
					img.fill_rect(Rect2i(r.position, Vector2i(PX, 1)), MOVEL.lightened(0.3))
			elif _salas[k] == 0 and _encosta(x, y):
				var cor := PAREDE
				if c == "D":
					cor = Color("e8832f")
				elif c == "v":
					cor = Color("4df3ff")
				img.fill_rect(r, cor)
	_tex = ImageTexture.create_from_image(img)


func _encosta(x: int, y: int) -> bool:
	for yy in range(maxi(0, y - 1), mini(jogo.h, y + 2)):
		for xx in range(maxi(0, x - 1), mini(jogo.w, x + 2)):
			if _vistas.has(_salas[yy * jogo.w + xx]):
				return true
	return false


## Lugar para o nome da sala sem ficar embaixo de um marcador.
func _vaga(hud, o: Vector2, k: float, s: Array) -> Vector2:
	var meio: Vector2 = o + s[1] * 16.0 * k + Vector2(0, 3)
	var meia: float = hud._largura(s[0], 14) / 2.0 + 5.0
	for dy in [0.0, -11.0, 11.0, -20.0, 20.0]:
		var caixa := Rect2(meio + Vector2(-meia, dy - 13.0), Vector2(meia * 2.0, 19.0))
		if not (jogo.inimigos + jogo.jogadores).any(func(a): return not a.morto and caixa.has_point(o + a.pos * k)):
			return meio + Vector2(0, dy)
	return meio


func desenhar(hud) -> void:
	if _suja:
		_pintar()
	var tam: Vector2 = hud.TAM
	hud.draw_rect(Rect2(Vector2.ZERO, tam), Color(hud.NOITE, 0.9))
	var lado := Vector2(_tex.get_size())
	var esc := minf(minf(440.0 / lado.x, 208.0 / lado.y), 1.0)
	lado *= esc
	var o := Vector2((tam.x - lado.x) / 2.0, 34.0 + (208.0 - lado.y) / 2.0)
	var k := esc * PX / 16.0
	hud.draw_texture_rect(_tex, Rect2(o, lado), false)
	for s in Mapas.ANDARES[jogo.andar]["salas"]:
		if _vistas.has(sala(s[1] * 16.0)):
			hud._txt(_vaga(hud, o, k, s), s[0], 14, Color(1, 1, 1, 0.8), hud.CENTRO)
	var restam: int = jogo.vivos_restantes()
	var pisca: float = 0.5 + 0.5 * sin(jogo.tempo * 8.0)
	var escondidos := 0
	for a in jogo.inimigos:
		if not jogo.falta(a):
			continue
		var conhecida := _vistas.has(sala(a.pos))
		if not conhecida and restam > ULTIMOS:
			escondidos += 1
			continue
		var p: Vector2 = o + a.pos * k
		var raio := 4.0 if a.tipo in ["polvo", "rian"] else 2.5
		hud.draw_circle(p, raio + 1.0, Color.BLACK)
		hud.draw_circle(p, raio, Color("ff2e4a").lerp(Color("ffb0b8"), pisca))
		if not conhecida:
			hud.draw_arc(p, 6.0 + pisca * 3.0, 0, TAU, 16, Color("ff2e4a"), 1.0)
	if jogo.limpo or _vistas.has(sala(jogo.saida)):
		var p: Vector2 = o + jogo.saida * k
		hud.draw_rect(Rect2(p - Vector2.ONE * 4.0, Vector2.ONE * 8.0), hud.AMARELO, false, 1.5)
		hud._txt(p + Vector2(0, -7), "SAÍDA", 14, hud.AMARELO, hud.CENTRO)
	for n in jogo.jogadores.size():
		var j = jogo.jogadores[n]
		if not j.vivo:
			continue
		var p: Vector2 = o + j.pos * k
		var f := Vector2.from_angle(j.ang)
		var q := f.orthogonal()
		hud.draw_colored_polygon([p + f * 8.0, p - f * 5.5 + q * 6.0, p - f * 5.5 - q * 6.0], Color.BLACK)
		hud.draw_colored_polygon([p + f * 5.5, p - f * 4.0 + q * 4.0, p - f * 4.0 - q * 4.0],
			Color("7bff4a") if n == 0 else hud.CIANO)
	hud._txt(Vector2(tam.x / 2.0, 24), Mapas.ANDARES[jogo.andar]["nome"], 28, hud.AMARELO, hud.CENTRO, hud.VERMELHO)
	var conta := "TUDO LIMPO: VÁ PARA A SAÍDA" if jogo.limpo else "RESTAM %d" % restam
	if escondidos > 0:
		conta += "   (%d EM SALAS QUE VOCÊ NÃO VIU)" % escondidos
	hud._txt(Vector2(14, 262), conta, 19, Color.WHITE)
	hud._txt(Vector2(466, 262), "TAB OU M FECHAR", 19, hud.LILAS, hud.DIREITA)
