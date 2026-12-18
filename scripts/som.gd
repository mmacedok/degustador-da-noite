extends Node
## Efeitos sonoros sintetizados na hora (sem arquivos). Provisórios até a fase de assets.

const TAXA := 22050
const TAXA_INV := 1.0 / TAXA
var sons := {}
var tocadores: Array[AudioStreamPlayer] = []
var proximo := 0


func _ready() -> void:
	_gerar()
	for i in 16:
		var p := AudioStreamPlayer.new()
		add_child(p)
		tocadores.append(p)


func tocar(nome: String, vol_db := 0.0, tom := 1.0) -> void:
	if not sons.has(nome) or tocadores.is_empty():
		return
	var p: AudioStreamPlayer = null
	for t in tocadores:
		if not t.playing:
			p = t
			break
	if p == null:
		p = tocadores[proximo]
		proximo = (proximo + 1) % tocadores.size()
		if p.playing:
			p.stop()
	p.stream = sons[nome]
	p.volume_db = vol_db
	p.pitch_scale = tom * randf_range(0.93, 1.07)
	p.play()


func _criar_wav(dados: PackedByteArray) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = TAXA
	w.stereo = false
	w.data = dados
	return w


## Ruído com envelope exponencial, passado por um filtro passa-baixa simples (0..1, menor = mais grave),
## somado a um seno que desliza de f0 a f1 (o "corpo" do som).
func _tiro(dur: float, queda: float, filtro: float, f0: float, f1: float, corpo: float, ruido := 1.0) -> AudioStreamWAV:
	var n := int(dur * TAXA)
	var dados := PackedByteArray()
	dados.resize(n * 2)
	var lp := 0.0
	var fase := 0.0
	var env := 1.0
	var env_c := 1.0
	var dec := exp(-queda * TAXA_INV)
	var dec_c := exp(-queda * 0.7 * TAXA_INV)
	var passo_t := 3.0 / (dur * TAXA)
	var df := f1 - f0
	var k_fase := TAXA_INV * TAU
	var r_mul := ruido * 0.9
	var c_mul := corpo * 0.9
	var tem_corpo := corpo > 0.0
	for i in n:
		lp += (randf_range(-1.0, 1.0) - lp) * filtro
		var v := lp * r_mul * env
		if tem_corpo:
			var frac := i * passo_t
			var f := f1 if frac >= 1.0 else f0 + df * frac
			fase += k_fase * f
			v += sin(fase) * c_mul * env_c
			env_c *= dec_c
		env *= dec
		dados.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	return _criar_wav(dados)


func _tons(notas: Array, dur_nota: float, onda := "quadrada", vol := 0.35) -> AudioStreamWAV:
	var n_por := int(dur_nota * TAXA)
	var dados := PackedByteArray()
	dados.resize(n_por * notas.size() * 2)
	var dec := exp(-6.0 * TAXA_INV)
	var tipo := 0
	if onda == "quadrada":
		tipo = 1
	elif onda == "serra":
		tipo = 2
	for k in notas.size():
		var f: float = notas[k]
		var base := k * n_por
		var env := 1.0
		var passo_fase := TAU * f * TAXA_INV
		var passo_serra := f * TAXA_INV
		var fase := 0.0
		var serra := 0.0
		for i in n_por:
			var v: float
			if tipo == 1:
				v = signf(sin(fase))
				fase += passo_fase
			elif tipo == 2:
				v = serra * 2.0 - 1.0
				serra += passo_serra
				if serra >= 1.0:
					serra -= 1.0
			else:
				v = sin(fase)
				fase += passo_fase
			dados.encode_s16((base + i) * 2, int(clampf(v * vol * env, -1.0, 1.0) * 32000.0))
			env *= dec
	return _criar_wav(dados)


func _gerar() -> void:
	sons["pistola"] = _tiro(0.22, 26.0, 0.55, 170.0, 45.0, 0.8)
	sons["smg"] = _tiro(0.12, 38.0, 0.7, 210.0, 70.0, 0.55)
	sons["doze"] = _tiro(0.45, 12.0, 0.35, 120.0, 35.0, 1.0)
	sons["soco"] = _tiro(0.12, 40.0, 0.25, 140.0, 55.0, 0.9, 0.5)
	sons["golpe"] = _tiro(0.2, 22.0, 0.3, 110.0, 40.0, 1.0, 0.9)
	sons["swing"] = _tiro(0.14, 18.0, 0.08, 300.0, 300.0, 0.0, 0.5)
	sons["splat"] = _tiro(0.28, 14.0, 0.12, 80.0, 40.0, 0.4, 1.0)
	sons["porta"] = _tiro(0.12, 35.0, 0.2, 220.0, 160.0, 0.7, 0.4)
	sons["clique"] = _tiro(0.03, 120.0, 0.9, 1800.0, 1800.0, 0.3, 0.6)
	sons["pegar"] = _tons([1400.0, 2100.0], 0.04, "seno", 0.4)
	sons["alerta"] = _tons([880.0], 0.07, "quadrada", 0.18)
	sons["morte"] = _tons([392.0, 330.0, 262.0, 196.0], 0.16, "serra", 0.3)
	sons["limpo"] = _tons([523.0, 659.0, 784.0, 1046.0], 0.09, "quadrada", 0.22)
	sons["impacto_parede"] = _tiro(0.05, 80.0, 0.8, 900.0, 600.0, 0.15, 0.5)
	sons["slam"] = _tiro(0.6, 7.0, 0.15, 70.0, 28.0, 1.0, 1.0)
	sons["vidro"] = _tiro(0.4, 9.0, 0.95, 2400.0, 3300.0, 0.25, 0.7)
