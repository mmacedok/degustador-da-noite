extends Sprite2D
## Sangue e cápsulas carimbados no chão, 1 pixel por unidade do mundo.

const BORDA := Color(0.5, 0.0, 0.06, 0.96)
const MEIO := Color(0.39, 0.0, 0.055, 0.96)
const FUNDO := Color(0.26, 0.0, 0.05, 0.97)
const BRILHO := Color(0.74, 0.17, 0.2)

var img: Image
var pocas: Array = []  # {pos, r, max, feito, aneis: pixels agrupados pelo raio que os alcança}
var sujo := false


func limpar(tam: Vector2i) -> void:
	img = Image.create(tam.x, tam.y, false, Image.FORMAT_RGBA8)
	texture = ImageTexture.create_from_image(img)
	pocas.clear()
	sujo = false


func ponto(p: Vector2, cor: Color) -> void:
	var x := int(p.x)
	var y := int(p.y)
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, cor)
		sujo = true


## Quanto o contorno irregular se afasta do raio em cada direção.
func _contorno(angulo: float, fases: Vector2) -> float:
	return 1.0 + 0.24 * sin(3.0 * angulo + fases.x) + 0.16 * sin(5.0 * angulo + fases.y)


## Borrão de contorno irregular; o miolo pode ter outra cor.
func borrao(p: Vector2, raio: float, borda := MEIO, miolo := FUNDO) -> void:
	var fases := Vector2(randf(), randf()) * TAU
	var r := int(ceil(raio * 1.4))
	for yy in range(-r, r + 1):
		for xx in range(-r, r + 1):
			var v := Vector2(xx, yy)
			var limite := raio * _contorno(v.angle(), fases)
			var d := v.length()
			if d <= limite:
				ponto(p + v, miolo if d < limite * 0.6 else borda)


## Leque de gotas e riscos na direção do golpe.
func respingo(p: Vector2, dir: Vector2, gotas: int, alcance: float) -> void:
	for i in gotas:
		var longe := pow(randf(), 0.7)
		var rumo := dir.rotated(randfn(0.0, 0.32))
		var q := p + rumo * (4.0 + longe * alcance)
		var cor: Color = [BORDA, MEIO, MEIO, FUNDO].pick_random()
		if longe < 0.65 and randf() < 0.3:
			borrao(q, randf_range(1.5, 4.2) * (1.0 - longe * 0.7), cor, cor)
		for k in randi_range(1, 3 + int((1.0 - longe) * 8.0)):
			ponto(q + rumo * k, cor)
			if longe < 0.5:
				ponto(q + rumo * k + rumo.orthogonal(), cor)


## Poça que se espalha aos poucos sob um corpo.
func poca(p: Vector2, raio: float) -> void:
	var fases := Vector2(randf(), randf()) * TAU
	var aneis: Array = []
	for i in int(raio) + 1:
		aneis.append(PackedVector2Array())
	var r := int(ceil(raio * 1.4))
	for yy in range(-r, r + 1):
		for xx in range(-r, r + 1):
			var v := Vector2(xx, yy)
			var precisa := v.length() / _contorno(v.angle(), fases)
			if precisa <= raio:
				aneis[int(precisa)].append(v)
	pocas.append({"pos": p, "r": 2.0, "max": raio, "feito": 0, "aneis": aneis})


func avancar(dt: float) -> void:
	for pc in pocas:
		var raio: float = pc["max"]
		pc["r"] = minf(raio, pc["r"] + (raio - pc["r"] + 2.0) * dt * 1.4)
		while pc["feito"] <= int(pc["r"]):
			var cor := FUNDO if pc["feito"] < raio * 0.6 else BORDA
			for v in pc["aneis"][pc["feito"]]:
				ponto(pc["pos"] + v, cor)
			pc["feito"] += 1
		if pc["r"] >= raio:
			for k in int(raio * 0.7):
				var ang := PI * 1.05 + k / raio
				ponto(pc["pos"] + Vector2.from_angle(ang) * raio * 0.66, BRILHO)
	pocas = pocas.filter(func(pc): return pc["r"] < pc["max"])


func _process(_dt: float) -> void:
	if sujo:
		(texture as ImageTexture).update(img)
		sujo = false
