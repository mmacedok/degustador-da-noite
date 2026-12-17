extends Node
## Efeitos sonoros sintetizados na hora (sem arquivos). Provisórios até a fase de assets.

const TAXA := 22050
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
	p.stream = sons[nome]
	p.volume_db = vol_db
	p.pitch_scale = tom * randf_range(0.93, 1.07)
	p.play()


func _wav(s: PackedFloat32Array) -> AudioStreamWAV:
	var dados := PackedByteArray()
	dados.resize(s.size() * 2)
	for i in s.size():
		dados.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = TAXA
	w.stereo = false
	w.data = dados
	return w


## Ruído com envelope exponencial, passado por um filtro passa-baixa simples (0..1, menor = mais grave),
## somado a um seno que desliza de f0 a f1 (o "corpo" do som).
func _tiro(dur: float, queda: float, filtro: float, f0: float, f1: float, corpo: float, ruido := 1.0) -> PackedFloat32Array:
	var n := int(dur * TAXA)
	var s := PackedFloat32Array()
	s.resize(n)
	var lp := 0.0
	var fase := 0.0
	for i in n:
		var t := float(i) / TAXA
		var env := exp(-t * queda)
		lp += (randf_range(-1.0, 1.0) - lp) * filtro
		var f := lerpf(f0, f1, minf(1.0, t / dur * 3.0))
		fase += TAXA_INV * f * TAU
		s[i] = (lp * ruido * env + sin(fase) * corpo * exp(-t * queda * 0.7)) * 0.9
	return s

const TAXA_INV := 1.0 / TAXA


func _tons(notas: Array, dur_nota: float, onda := "quadrada", vol := 0.35) -> PackedFloat32Array:
	var n_por := int(dur_nota * TAXA)
	var s := PackedFloat32Array()
	s.resize(n_por * notas.size())
	for k in notas.size():
		var f: float = notas[k]
		for i in n_por:
			var t := float(i) / TAXA
			var v := sin(TAU * f * t)
			if onda == "quadrada":
				v = signf(v)
			elif onda == "serra":
				v = fposmod(f * t, 1.0) * 2.0 - 1.0
			s[k * n_por + i] = v * vol * exp(-t * 6.0)
	return s


func _gerar() -> void:
	sons["pistola"] = _wav(_tiro(0.22, 26.0, 0.55, 170.0, 45.0, 0.8))
	sons["smg"] = _wav(_tiro(0.12, 38.0, 0.7, 210.0, 70.0, 0.55))
	sons["doze"] = _wav(_tiro(0.45, 12.0, 0.35, 120.0, 35.0, 1.0))
	sons["soco"] = _wav(_tiro(0.12, 40.0, 0.25, 140.0, 55.0, 0.9, 0.5))
	sons["golpe"] = _wav(_tiro(0.2, 22.0, 0.3, 110.0, 40.0, 1.0, 0.9))
	sons["swing"] = _wav(_tiro(0.14, 18.0, 0.08, 300.0, 300.0, 0.0, 0.5))
	sons["splat"] = _wav(_tiro(0.28, 14.0, 0.12, 80.0, 40.0, 0.4, 1.0))
	sons["porta"] = _wav(_tiro(0.12, 35.0, 0.2, 220.0, 160.0, 0.7, 0.4))
	sons["clique"] = _wav(_tiro(0.03, 120.0, 0.9, 1800.0, 1800.0, 0.3, 0.6))
	sons["pegar"] = _wav(_tons([1400.0, 2100.0], 0.04, "seno", 0.4))
	sons["alerta"] = _wav(_tons([880.0], 0.07, "quadrada", 0.18))
	sons["morte"] = _wav(_tons([392.0, 330.0, 262.0, 196.0], 0.16, "serra", 0.3))
	sons["limpo"] = _wav(_tons([523.0, 659.0, 784.0, 1046.0], 0.09, "quadrada", 0.22))
	sons["impacto_parede"] = _wav(_tiro(0.05, 80.0, 0.8, 900.0, 600.0, 0.15, 0.5))
	sons["slam"] = _wav(_tiro(0.6, 7.0, 0.15, 70.0, 28.0, 1.0, 1.0))
	var vidro := _tiro(0.4, 9.0, 0.95, 2400.0, 3300.0, 0.25, 0.7)
	sons["vidro"] = _wav(vidro)
