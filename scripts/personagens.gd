extends RefCounted
## Personagens jogáveis e a habilidade de cada um.
## nome: como aparece na escolha do coop. sprite: pasta das animações (arte/sprites/claude/<sprite>).
## liberado: pode ser escolhido. tiro_letal: toda bala disparada por ele mata qualquer um com um
## tiro, até o chefe.

const LISTA := {
	"degustador": {"nome": "DEGUSTADOR", "sprite": "degustador", "liberado": true, "tiro_letal": true},
}


static func liberados() -> Array:
	return LISTA.keys().filter(func(id): return LISTA[id]["liberado"])
