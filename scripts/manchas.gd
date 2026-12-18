extends Sprite2D
## Sangue e cápsulas carimbados no chão, 1 pixel por unidade do mundo.

const BORDA := Color(0.5, 0.0, 0.06, 0.96)
const MEIO := Color(0.39, 0.0, 0.055, 0.96)
const FUNDO := Color(0.26, 0.0, 0.05, 0.97)
const BRILHO := Color(0.74, 0.17, 0.2)
const CORES_RESPINGO := [BORDA, MEIO, MEIO, FUNDO]
## Tinta do Polvo.
const TINTA_BORDA := Color(0.42, 0.06, 0.55, 0.97)
const TINTA_MEIO := Color(0.25, 0.02, 0.34, 0.97)
const TINTA_FUNDO := Color(0.1, 0.0, 0.15, 0.98)
const TINTA_BRILHO := Color(0.85, 0.45, 1.0)
const CORES_TINTA := [TINTA_BORDA, TINTA_MEIO, TINTA_MEIO, TINTA_FUNDO]

var img: Image
var _w := 0
var _h := 0
var _tem_mancha := false
var pocas: Array = []  # {pos, r, max, feito, aneis: PackedInt32Array de pares x,y já clippados}
var sujo := false


func limpar(tam: Vector2i) -> void:
	pocas.clear()
	sujo = false
	visible = false
	if img != null and _w == tam.x and _h == tam.y:
		if _tem_mancha:
			img.fill(Color(0, 0, 0, 0))
			(texture as ImageTexture).update(img)
			_tem_mancha = false
		return
	img = Image.create(tam.x, tam.y, false, Image.FORMAT_RGBA8)
	_w = tam.x
	_h = tam.y
	texture = ImageTexture.create_from_image(img)
	_tem_mancha = false


func ponto(p: Vector2, cor: Color) -> void:
	var x := floori(p.x)
	var y := floori(p.y)
	if x >= 0 and y >= 0 and x < _w and y < _h:
		img.set_pixel(x, y, cor)
		sujo = true
		_tem_mancha = true
		visible = true


## Borrão de contorno irregular; o miolo pode ter outra cor.
func borrao(p: Vector2, raio: float, borda := MEIO, miolo := FUNDO) -> void:
	var fx := randf() * TAU
	var fy := randf() * TAU
	var rmax := raio * 1.4
	var r := ceili(rmax)
	var rmax2 := rmax * rmax
	var rmin_m := raio * 0.36
	var rmin_m2 := rmin_m * rmin_m
	var px0 := floori(p.x)
	var py0 := floori(p.y)
	var y_ini := maxi(-r, -py0)
	var y_fim := mini(r, _h - 1 - py0)
	var x_ini := maxi(-r, -px0)
	var x_fim := mini(r, _w - 1 - px0)
	var pintou := false
	for yy in range(y_ini, y_fim + 1):
		var dy := float(yy)
		var dy2 := dy * dy
		var py := py0 + yy
		for xx in range(x_ini, x_fim + 1):
			var dx := float(xx)
			var d2 := dx * dx + dy2
			if d2 > rmax2:
				continue
			if d2 < rmin_m2:
				img.set_pixel(px0 + xx, py, miolo)
				pintou = true
				continue
			var ang := atan2(dy, dx)
			var limite := raio * (1.0 + 0.24 * sin(3.0 * ang + fx) + 0.16 * sin(5.0 * ang + fy))
			var d := sqrt(d2)
			if d <= limite:
				img.set_pixel(px0 + xx, py, miolo if d < limite * 0.6 else borda)
				pintou = true
	if pintou:
		sujo = true
		_tem_mancha = true
		visible = true


## Leque de gotas e riscos na direção do golpe.
func respingo(p: Vector2, dir: Vector2, gotas: int, alcance: float, roxo := false) -> void:
	var pintou := false
	for i in gotas:
		var longe := pow(randf(), 0.7)
		var rumo := dir.rotated(randfn(0.0, 0.32))
		var q := p + rumo * (4.0 + longe * alcance)
		var cor: Color = (CORES_TINTA if roxo else CORES_RESPINGO).pick_random()
		if longe < 0.65 and randf() < 0.3:
			borrao(q, randf_range(1.5, 4.2) * (1.0 - longe * 0.7), cor, cor)
		var n := randi_range(1, 3 + int((1.0 - longe) * 8.0))
		var ort := rumo.orthogonal()
		var largo := longe < 0.5
		for k in n:
			var qx := q.x + rumo.x * k
			var qy := q.y + rumo.y * k
			var ix := floori(qx)
			var iy := floori(qy)
			if ix >= 0 and iy >= 0 and ix < _w and iy < _h:
				img.set_pixel(ix, iy, cor)
				pintou = true
			if largo:
				var ox := floori(qx + ort.x)
				var oy := floori(qy + ort.y)
				if ox >= 0 and oy >= 0 and ox < _w and oy < _h:
					img.set_pixel(ox, oy, cor)
					pintou = true
	if pintou:
		sujo = true
		_tem_mancha = true
		visible = true


## Poça que se espalha aos poucos sob um corpo.
func poca(p: Vector2, raio: float, roxo := false) -> void:
	var fx := randf() * TAU
	var fy := randf() * TAU
	var n_aneis := int(raio) + 1
	var aneis: Array = []
	aneis.resize(n_aneis)
	for i in n_aneis:
		aneis[i] = []
	var rmax := raio * 1.4
	var r := ceili(rmax)
	var rmax2 := rmax * rmax
	var px0 := floori(p.x)
	var py0 := floori(p.y)
	var y_ini := maxi(-r, -py0)
	var y_fim := mini(r, _h - 1 - py0)
	var x_ini := maxi(-r, -px0)
	var x_fim := mini(r, _w - 1 - px0)
	for yy in range(y_ini, y_fim + 1):
		var dy := float(yy)
		var dy2 := dy * dy
		var py := py0 + yy
		for xx in range(x_ini, x_fim + 1):
			var dx := float(xx)
			var d2 := dx * dx + dy2
			if d2 > rmax2:
				continue
			var ang := atan2(dy, dx)
			var cont := 1.0 + 0.24 * sin(3.0 * ang + fx) + 0.16 * sin(5.0 * ang + fy)
			var precisa := sqrt(d2) / cont
			if precisa <= raio:
				var anel: Array = aneis[int(precisa)]
				anel.append(px0 + xx)
				anel.append(py)
	pocas.append({"pos": p, "r": 2.0, "max": raio, "feito": 0, "aneis": aneis, "roxo": roxo})


func avancar(dt: float) -> void:
	if pocas.is_empty():
		return
	var escreve := 0
	var pintou := false
	for i in pocas.size():
		var pc: Dictionary = pocas[i]
		var raio: float = pc["max"]
		var r_novo: float = minf(raio, pc["r"] + (raio - pc["r"] + 2.0) * dt * 1.4)
		pc["r"] = r_novo
		var feito: int = pc["feito"]
		var alvo_r := int(r_novo)
		var aneis: Array = pc["aneis"]
		var lim_fundo := raio * 0.6
		while feito <= alvo_r:
			var cor := FUNDO if feito < lim_fundo else BORDA
			if pc["roxo"]:
				cor = TINTA_FUNDO if feito < lim_fundo else TINTA_BORDA
			var coords: Array = aneis[feito]
			var sz := coords.size()
			var j := 0
			while j < sz:
				img.set_pixel(coords[j], coords[j + 1], cor)
				j += 2
			if sz > 0:
				pintou = true
			feito += 1
		pc["feito"] = feito
		if r_novo >= raio:
			var pos: Vector2 = pc["pos"]
			var r_brilho := raio * 0.66
			for k in int(raio * 0.7):
				var ang := PI * 1.05 + k / raio
				var bx := floori(pos.x + cos(ang) * r_brilho)
				var by := floori(pos.y + sin(ang) * r_brilho)
				if bx >= 0 and by >= 0 and bx < _w and by < _h:
					img.set_pixel(bx, by, TINTA_BRILHO if pc["roxo"] else BRILHO)
					pintou = true
		else:
			pocas[escreve] = pc
			escreve += 1
	if escreve < pocas.size():
		pocas.resize(escreve)
	if pintou:
		sujo = true
		_tem_mancha = true
		visible = true


func _process(_dt: float) -> void:
	if sujo:
		(texture as ImageTexture).update(img)
		sujo = false
