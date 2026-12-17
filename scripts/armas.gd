extends RefCounted
## Armas. "fogo" atira balas; "corpo" mata no golpe. Sem arma = punhos (derrubam).

const LISTA := {
	"mp5k": {"nome": "MP5K LARANJA", "tipo": "fogo", "mun": 30, "cad": 0.075, "auto": true,
		"disp": 0.07, "balas": 1, "ruido": 300.0, "tranco": 0.8, "cor": Color("ff6d00"), "som": "smg"},
	"pistola": {"nome": "PISTOLA", "tipo": "fogo", "mun": 13, "cad": 0.2, "auto": false,
		"disp": 0.03, "balas": 1, "ruido": 280.0, "tranco": 1.2, "cor": Color("9a9aa6"), "som": "pistola"},
	"doze": {"nome": "DOZE", "tipo": "fogo", "mun": 6, "cad": 0.55, "auto": false,
		"disp": 0.32, "balas": 7, "ruido": 340.0, "tranco": 5.5, "cor": Color("a0703a"), "som": "doze"},
	"taco": {"nome": "TACO", "tipo": "corpo", "alcance": 20.0, "arco": 1.7, "cad": 0.3,
		"cor": Color("d8b07a")},
	"cano": {"nome": "CANO", "tipo": "corpo", "alcance": 19.0, "arco": 1.6, "cad": 0.28,
		"cor": Color("8fa3b0")},
	"katana": {"nome": "KATANA 6", "tipo": "corpo", "alcance": 22.0, "arco": 1.8, "cad": 0.23,
		"cor": Color("e8e8f0"), "corta": true},
	"marreta": {"nome": "MARRETA", "tipo": "corpo", "alcance": 25.0, "arco": 2.0, "cad": 0.5,
		"cor": Color("6a5a8a")},
}

const DO_MAPA := {"1": "mp5k", "2": "pistola", "3": "doze", "4": "taco", "5": "cano", "6": "katana", "7": "marreta"}

static func info(id: String) -> Dictionary:
	return LISTA.get(id, {})

static func nova(id: String) -> Dictionary:
	var a: Dictionary = LISTA[id]
	return {"id": id, "mun": int(a.get("mun", 0))}
